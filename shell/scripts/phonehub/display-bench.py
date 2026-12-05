#!/usr/bin/env python3
"""Phone Hub: automatic fluidity comparison for the second screen.

The same 2400x1080 test video (120 fps, HEVC) goes through each path:
  local   decoded on the laptop itself (baseline: no link, no phone)
  cable   phone over the USB cable
  network phone over Wi-Fi ADB (only if that route really is wireless)
For every frame: time from being sent until the receiver confirms it is on screen.
(Screen capture and encoding on the laptop are not included: they are the same for both links.)
No virtual monitor is created; the phone shows the test pattern for ~10 s per path.

Usage: display-bench.py [--seconds 8] [--only local|cable|network]
Writes ~/.cache/phonehub/bench.json and prints a table.
"""
import argparse
import json
import os
import re
import socket
import struct
import subprocess
import sys
import threading
import time
import warnings

warnings.filterwarnings("ignore")

ap = argparse.ArgumentParser()
ap.add_argument("--seconds", type=int, default=8)
ap.add_argument("--only", choices=["local", "cable", "network"])
args = ap.parse_args()
WIDTH, HEIGHT, FPS, PORT, WARMUP = 2400, 1080, 120, 17330, 2
ACTIVITY = "ro.necta.phonehub/org.kde.kdeconnect.phonehub.DisplayActivity"
AUD = b"\x00\x00\x00\x01\x46\x01\x50"  # "frame ends here", so receivers do not wait for the next one


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=20).stdout


def test_video():
    """The test clip as a list of frames (access units), encoded once and cached."""
    path = os.path.expanduser(f"~/.cache/phonehub/bench-{args.seconds + WARMUP}s.hevc")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        print("   preparing the test video (once)…", file=sys.stderr, flush=True)
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-vaapi_device", "/dev/dri/renderD128",
             "-f", "lavfi", "-i", f"testsrc2=size={WIDTH}x{HEIGHT}:rate={FPS}", "-t", str(args.seconds + WARMUP),
             "-vf", "format=nv12,hwupload", "-c:v", "hevc_vaapi", "-low_power", "1", "-rc_mode", "CQP",
             "-qp", "27", "-bf", "0", "-g", str(FPS), "-f", "hevc", path], check=True, timeout=300)
    data = open(path, "rb").read()
    frames, begin, has_picture = [], 0, False
    for m in re.finditer(rb"\x00\x00\x01", data):
        i = m.start()
        if i + 6 > len(data):
            break
        kind = (data[i + 3] >> 1) & 0x3F
        picture = kind < 32
        starts = (picture and data[i + 5] & 0x80) or 32 <= kind <= 35 or kind == 39
        if starts and has_picture:
            end = i - 1 if i and data[i - 1] == 0 else i
            frames.append(data[begin:end] + AUD)
            begin, has_picture = end, False
        has_picture = has_picture or picture
    frames.append(data[begin:] + AUD)
    return frames


def pump(write, sent):
    """Video -> receiver, one frame every 1/120 s; sent[i] = time frame i was handed over."""
    frames = test_video()
    start = time.monotonic()
    try:
        for i, frame in enumerate(frames):
            delay = start + i / FPS - time.monotonic()
            if delay > 0:
                time.sleep(delay)
            sent.append(time.monotonic())
            write(frame)
    except OSError:
        pass


def summary(sent, shown):
    """shown = [(frame index, time on screen)]"""
    if not sent:
        return {"error": "the encoder produced no frames"}
    start = sent[0] + WARMUP
    pairs = [(i, t) for i, t in shown if i < len(sent) and sent[i] >= start]
    total = sum(1 for t in sent if t >= start)
    if len(pairs) < 10:
        return {"error": f"too few confirmed frames ({len(pairs)})"}
    lat = sorted((t - sent[i]) * 1000 for i, t in pairs)
    gaps = sorted((b[1] - a[1]) * 1000 for a, b in zip(pairs, pairs[1:]))
    span = pairs[-1][1] - pairs[0][1]
    pick = lambda v, q: round(v[min(len(v) - 1, int(q * len(v)))], 1)
    return {"fps": round((len(pairs) - 1) / span, 1), "latency_ms": pick(lat, .5), "latency_p95_ms": pick(lat, .95),
            "gap_p95_ms": pick(gaps, .95), "lost_pct": round(100 * max(0, total - len(pairs)) / total, 1)}


def local():
    """Hardware decode on the laptop itself (GStreamer VA-API): the reference without link or phone."""
    try:
        import gi
        gi.require_version("Gst", "1.0")
        from gi.repository import Gst
        Gst.init(None)
        pipeline = Gst.parse_launch(
            "appsrc name=src is-live=true format=time "
            "caps=video/x-h265,stream-format=byte-stream,alignment=au,framerate=120/1 "
            "! h265parse ! vah265dec ! fakesink name=out sync=false signal-handoffs=true")
    except Exception as ex:
        return {"error": f"GStreamer with VA-API decoding is not available: {ex}"}
    shown, sent = [], []
    pipeline.get_by_name("out").connect(
        "handoff", lambda _sink, buf, _pad: shown.append((len(shown), time.monotonic())))
    src = pipeline.get_by_name("src")
    test_video()
    pipeline.set_state(Gst.State.PLAYING)
    pump(lambda data: src.emit("push-buffer", Gst.Buffer.new_wrapped(data[:-len(AUD)])), sent)
    src.emit("end-of-stream")
    time.sleep(0.5)
    pipeline.set_state(Gst.State.NULL)
    return summary(sent, shown)


def wait_screen_closed(serial):
    """The previous test screen must be gone, or Android hands the start to the dying one."""
    for _ in range(40):
        if "DisplayActivity" not in run("adb", "-s", serial, "shell", "dumpsys", "activity", "activities"):
            return
        time.sleep(0.25)


def phone(serial):
    if "isKeyguardShowing=true" in run("adb", "-s", serial, "shell", "dumpsys", "window"):
        return {"error": "the phone is locked"}
    test_video()
    server = socket.socket()
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("127.0.0.1", PORT))
    server.listen(1)
    server.settimeout(10)
    shown, sent = [], []
    try:
        wait_screen_closed(serial)
        run("adb", "-s", serial, "reverse", f"tcp:{PORT}", f"tcp:{PORT}")
        run("adb", "-s", serial, "shell", "am", "start", "-n", ACTIVITY, "--ei", "port", str(PORT),
            "--ei", "w", str(WIDTH), "--ei", "h", str(HEIGHT), "--ez", "ack", "true")
        conn, _ = server.accept()
        conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        conn.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 262144)

        def read():
            buffer = b""
            try:
                while chunk := conn.recv(4096):
                    now = time.monotonic()
                    buffer += chunk
                    while len(buffer) >= 8:
                        if buffer[0] == 9:
                            shown.append((struct.unpack(">I", buffer[2:6])[0], now))
                        buffer = buffer[8:]
            except OSError:
                pass

        threading.Thread(target=read, daemon=True).start()
        time.sleep(0.7)  # let the decoder start
        pump(conn.sendall, sent)
        time.sleep(0.5)
        # shutdown, not just close: the reader thread still holds the socket, so close() alone sends
        # nothing and the phone would keep the test screen open (the next path then times out)
        conn.shutdown(socket.SHUT_RDWR)
        conn.close()
    except OSError as ex:
        return {"error": f"connection to the phone: {ex}"}
    finally:
        server.close()
        run("adb", "-s", serial, "reverse", "--remove", f"tcp:{PORT}")
    time.sleep(1.5)
    result = summary(sent, shown)
    if "error" in result and not shown:
        result["error"] += " (is the Phone Hub app on the phone up to date?)"
    return result


def wifi_serial(devices):
    """A network ADB serial whose route really is wireless (USB tethering is the cable again)."""
    candidates = [d.split()[0] for d in devices if re.match(r"[\d.]+:\d+\s+device", d)]
    existing = set(candidates)
    gateway = re.search(r"default via ([\d.]+) dev (\S+)", run("ip", "route"))
    if not candidates and gateway:
        run("timeout", "4", "adb", "connect", f"{gateway.group(1)}:5555")
        candidates = [d.split()[0] for d in run("adb", "devices").splitlines() if re.match(r"[\d.]+:\d+\s+device", d)]
    for serial in candidates:
        dev = re.search(r"dev (\S+)", run("ip", "route", "get", serial.split(":")[0]))
        if dev and os.path.isdir(f"/sys/class/net/{dev.group(1)}/wireless"):
            return serial, ""
    for serial in set(candidates) - existing:
        run("adb", "disconnect", serial)
    return None, ("the network link to the phone still goes over the cable (USB tethering); "
                  "connect the laptop over Wi-Fi" if candidates else "the phone is not reachable over Wi-Fi")


pidfile = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "phonehub-display.pid")
try:
    os.kill(int(open(pidfile).read()), 0)
    sys.exit("Stop the second screen first: the test uses the same link.")
except (OSError, ValueError):
    pass

devices = run("adb", "devices", "-l").splitlines()[1:]
usb = next((d.split()[0] for d in devices if " usb:" in d and " device " in d), None)
results = {}
for name in [args.only] if args.only else ["local", "cable", "network"]:
    print(f"-- {name}…", file=sys.stderr, flush=True)
    if name == "local":
        results[name] = local()
    elif name == "cable":
        results[name] = phone(usb) if usb else {"error": "the USB cable is not connected"}
    else:
        serial, why = wifi_serial(devices)
        results[name] = phone(serial) if serial else {"error": why}

now = time.strftime("%Y-%m-%d %H:%M")
path = os.path.expanduser("~/.cache/phonehub/bench.json")
try:
    previous = json.load(open(path))["results"]
except (OSError, ValueError, KeyError):
    previous = {}
for name, r in results.items():
    if "error" not in r:
        r["when"] = now
# A path that cannot be tested now keeps its last good measurement (e.g. cable unplugged for Wi-Fi)
stored = dict(previous)
for name, r in results.items():
    if "error" not in r or "error" in stored.get(name, {"error": ""}):
        stored[name] = r
out = {"when": now, "results": stored}
os.makedirs(os.path.expanduser("~/.cache/phonehub"), exist_ok=True)
with open(path, "w") as f:
    json.dump(out, f, ensure_ascii=False, indent=1)
print(f"{'path':8} {'frames/s':>8} {'latency':>9} {'p95':>7} {'gap p95':>8} {'lost':>9}")
for name, r in results.items():
    if "error" in r:
        print(f"{name:8} {r['error']}")
    else:
        print(f"{name:8} {r['fps']:>8} {r['latency_ms']:>7} ms {r['latency_p95_ms']:>7} {r['gap_p95_ms']:>8} {r['lost_pct']:>8}%")
