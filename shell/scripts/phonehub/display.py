#!/usr/bin/env python3
"""Phone Hub: the phone as a second screen of the laptop, over the USB cable only.

Creates a Hyprland headless output, records it with wf-recorder (VAAPI HEVC on the Intel GPU),
streams it to DisplayActivity through `adb reverse`, and turns the touches coming back into a
virtual touchscreen (uinput) mapped to that output. Everything is removed on exit: stop button,
Back on the phone, cable unplugged, or any error.

Usage: display.py <usb serial> [--scale 1.5] [--fps 120]
       display.py <usb serial> --test-source   (test pattern from ffmpeg: no monitor, touches only printed)
"""
import argparse
import json
import os
import select
import signal
import socket
import struct
import subprocess
import sys
import threading
import time

from evdev import AbsInfo, UInput, ecodes as e

ap = argparse.ArgumentParser()
ap.add_argument("serial")
ap.add_argument("--scale", type=float, default=1.5)
ap.add_argument("--fps", type=int, default=120)
ap.add_argument("--test-source", action="store_true")
args = ap.parse_args()

WIDTH, HEIGHT, PORT = 2400, 1080, 17330
OUTPUT, TOUCH = "PHONE-1", "phonehub-touch"
ACTIVITY = "ro.necta.phonehub/org.kde.kdeconnect.phonehub.DisplayActivity"


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=15)


def adb(*cmd):
    return run("adb", "-s", args.serial, *cmd)


def note(text):
    subprocess.Popen(["notify-send", "-a", "Phone Hub", "-i", "phonehub", "Phone Hub", text])


def die(text):
    note(text)
    print(text, file=sys.stderr)
    sys.exit(1)


if ":" in args.serial or "usb:" not in run("adb", "devices", "-l").stdout:
    die("The second screen works over a USB cable only")
if "isKeyguardShowing=true" in adb("shell", "dumpsys", "window").stdout:
    adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
    die("Unlock the phone, then start the second screen again")

cleanups = []
done = threading.Event()


def cleanup():
    while cleanups:
        try:
            cleanups.pop()()
        except Exception as ex:  # keep undoing the rest
            print("cleanup:", ex, file=sys.stderr)


signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
signal.signal(signal.SIGINT, lambda *_: sys.exit(0))


def hypr(lua):
    r = run("hyprctl", "eval", lua)
    if r.stdout.strip() != "ok":
        raise RuntimeError(f"hyprctl eval: {r.stdout.strip() or r.stderr.strip()}")


def create_output():
    monitors = json.loads(run("hyprctl", "monitors", "-j").stdout)
    if any(m["name"] == OUTPUT for m in monitors):
        run("hyprctl", "output", "remove", OUTPUT)
        monitors = [m for m in monitors if m["name"] != OUTPUT]
    right = max(int(m["x"] + m["width"] / m["scale"]) for m in monitors)
    top = min(m["y"] for m in monitors)
    # the mode rule goes in first, so the output starts with it
    hypr(f'hl.monitor({{ output = "{OUTPUT}", mode = "{WIDTH}x{HEIGHT}@{args.fps}", '
         f'position = "{right}x{top}", scale = {args.scale} }})')
    r = run("hyprctl", "output", "create", "headless", OUTPUT)
    if "ok" not in r.stdout:
        raise RuntimeError(f"output create: {r.stdout.strip()}")
    cleanups.append(lambda: run("hyprctl", "output", "remove", OUTPUT))
    time.sleep(0.5)


def create_touchscreen():
    hypr(f'hl.device({{ name = "{TOUCH}", output = "{OUTPUT}" }})')

    def axis(maximum):  # 16 units/mm: about the phone panel's real size
        return AbsInfo(value=0, min=0, max=maximum, fuzz=0, flat=0, resolution=16)

    ui = UInput({
        e.EV_KEY: [e.BTN_TOUCH],
        e.EV_ABS: [
            (e.ABS_X, axis(WIDTH - 1)), (e.ABS_Y, axis(HEIGHT - 1)),
            (e.ABS_MT_SLOT, AbsInfo(0, 0, 9, 0, 0, 0)),
            (e.ABS_MT_TRACKING_ID, AbsInfo(0, 0, 65535, 0, 0, 0)),
            (e.ABS_MT_POSITION_X, axis(WIDTH - 1)), (e.ABS_MT_POSITION_Y, axis(HEIGHT - 1)),
        ],
    }, name=TOUCH, input_props=[e.INPUT_PROP_DIRECT])
    cleanups.append(ui.close)
    return ui


def start_video():
    r, w = os.pipe()
    if args.test_source:
        cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-re", "-vaapi_device", "/dev/dri/renderD128",
               "-f", "lavfi", "-i", f"testsrc2=size={WIDTH}x{HEIGHT}:rate={args.fps}",
               "-vf", "format=nv12,hwupload", "-c:v", "hevc_vaapi", "-bf", "0", "-g", str(args.fps),
               "-low_power", "1", "-rc_mode", "CQP", "-qp", "27", "-async_depth", "1", "-f", "hevc", f"pipe:{w}"]
    else:
        # low_power (Intel VDEnc, CQP only) encodes this size ~4x faster than the default HEVC
        # encoder (~290 vs ~64 fps), which could not keep up with 120 Hz and piled up delay.
        # No -r: the fps filter would hold every frame until the next one arrives.
        cmd = ["wf-recorder", "-y", "-D", "-o", OUTPUT, "-c", "hevc_vaapi", "-d", "/dev/dri/renderD128",
               "-b", "0", "-p", "low_power=1", "-p", "rc_mode=CQP", "-p", "qp=27", "-p", f"g={args.fps}",
               "-p", "async_depth=1", "-m", "hevc", "-f", f"/dev/fd/{w}"]
    proc = subprocess.Popen(cmd, pass_fds=[w], stdin=subprocess.DEVNULL, stdout=sys.stderr, stderr=sys.stderr)
    os.close(w)

    def stop():
        proc.send_signal(signal.SIGINT)
        try:
            proc.wait(3)
        except subprocess.TimeoutExpired:
            proc.kill()

    cleanups.append(stop)
    return r


def touches(conn, ui):
    slots = {}  # android pointer id -> slot
    tracking = 0
    buffer = b""
    while not done.is_set():
        try:
            chunk = conn.recv(4096)
        except OSError:
            break
        if not chunk:
            break
        buffer += chunk
        while len(buffer) >= 8:
            action, pointer, x, y, _pressure = struct.unpack(">BBHHH", buffer[:8])
            buffer = buffer[8:]
            x, y = x * (WIDTH - 1) // 65535, y * (HEIGHT - 1) // 65535
            if ui is None:
                print(f"touch action={action} id={pointer} x={x} y={y}", file=sys.stderr, flush=True)
                continue
            if action == 9:  # frame acknowledgement (fluidity test only)
                continue
            if action == 0:
                slot = next((s for s in range(10) if s not in slots.values()), None)
                if slot is None:
                    continue
                slots[pointer] = slot
                tracking = (tracking + 1) % 65535
                ui.write(e.EV_ABS, e.ABS_MT_SLOT, slot)
                ui.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, tracking)
            if pointer not in slots:
                continue
            ui.write(e.EV_ABS, e.ABS_MT_SLOT, slots[pointer])
            if action == 2:
                ui.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, -1)
                del slots[pointer]
                if not slots:
                    ui.write(e.EV_KEY, e.BTN_TOUCH, 0)
            else:
                ui.write(e.EV_ABS, e.ABS_MT_POSITION_X, x)
                ui.write(e.EV_ABS, e.ABS_MT_POSITION_Y, y)
                ui.write(e.EV_ABS, e.ABS_X, x)
                ui.write(e.EV_ABS, e.ABS_Y, y)
                if action == 0:
                    ui.write(e.EV_KEY, e.BTN_TOUCH, 1)
            ui.syn()
    done.set()


try:
    server = socket.socket()
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(("127.0.0.1", PORT))
    server.listen(1)
    cleanups.append(server.close)
    if adb("reverse", f"tcp:{PORT}", f"tcp:{PORT}").returncode:
        die("adb reverse failed")
    cleanups.append(lambda: adb("reverse", "--remove", f"tcp:{PORT}"))

    started = adb("shell", "am", "start", "-n", ACTIVITY, "--ei", "port", str(PORT),
                  "--ei", "w", str(WIDTH), "--ei", "h", str(HEIGHT))
    if started.returncode or "Error" in started.stdout + started.stderr:
        die("Cannot open the screen on the phone (is the Phone Hub app up to date?)")
    cleanups.append(lambda: adb("shell", "input", "keyevent", "KEYCODE_BACK") if not done.is_set() else None)
    server.settimeout(10)
    conn, _ = server.accept()
    conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    conn.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 262144)
    cleanups.append(conn.close)

    ui = None
    if not args.test_source:
        create_output()
        ui = create_touchscreen()
    video = start_video()
    threading.Thread(target=touches, args=(conn, ui), daemon=True).start()
    note("The phone is now a second screen (Back on the phone closes it)")

    total, since = 0, time.monotonic()
    while not done.is_set():
        chunk = os.read(video, 65536)
        if not chunk:
            break
        # "frame ends here" (access unit delimiter), so the phone does not wait for the next frame.
        # A frame may come in several writes (32 KiB blocks): mark it only after the last one.
        if len(chunk) % 32768 and not select.select([video], [], [], 0.002)[0]:
            chunk += b"\x00\x00\x00\x01\x46\x01\x50"
        conn.sendall(chunk)  # raises when the phone leaves or the cable is pulled
        total += len(chunk)
        if time.monotonic() - since >= 5:
            print(f"{total * 8 / (time.monotonic() - since) / 1e6:.1f} Mbit/s", file=sys.stderr, flush=True)
            total, since = 0, time.monotonic()
except (OSError, RuntimeError, subprocess.TimeoutExpired) as ex:
    print("display:", ex, file=sys.stderr)
    if not done.is_set() and not isinstance(ex, (BrokenPipeError, ConnectionResetError)):
        note(f"The second screen stopped: {ex}")
finally:
    cleanup()
