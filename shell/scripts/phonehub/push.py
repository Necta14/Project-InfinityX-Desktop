#!/usr/bin/env python3
"""Phone Hub fast transfer: laptop -> phone over ADB (USB or Wi-Fi), with live progress.

Usage: push.py <adb serial> <local file> [remote dir]
Prints one JSON object per line: {"p": 0..1, "bytes": n, "total": n, "speed": MB/s}
then {"done": true, "ok": bool, "remote": path, "error": "..."}.
Streams through `adb exec-in` in 1 MiB chunks, then checks the size on the phone and asks
the media scanner to index the file (so photos show up in the gallery right away).
"""
import json
import os
import shlex
import subprocess
import sys
import time

serial, local = sys.argv[1], sys.argv[2]
remote_dir = sys.argv[3] if len(sys.argv) > 3 else "/sdcard/Download"
name = os.path.basename(local)
remote = f"{remote_dir.rstrip('/')}/{name}"
total = os.path.getsize(local)


def out(**kw):
    print(json.dumps(kw), flush=True)


def adb(*args, **kw):
    return subprocess.run(["adb", "-s", serial, *args], capture_output=True, text=True, timeout=60, **kw)


# Do not overwrite: "photo.jpg" -> "photo (1).jpg"
stem, ext = os.path.splitext(name)
for i in range(1, 100):
    if adb("shell", f"test -e {shlex.quote(remote)} && echo y").stdout.strip() != "y":
        break
    remote = f"{remote_dir.rstrip('/')}/{stem} ({i}){ext}"

proc = subprocess.Popen(["adb", "-s", serial, "exec-in", f"cat > {shlex.quote(remote)}"],
                        stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
sent, start, last = 0, time.monotonic(), 0.0
try:
    with open(local, "rb") as f:
        while chunk := f.read(1 << 20):
            proc.stdin.write(chunk)
            sent += len(chunk)
            now = time.monotonic()
            if now - last > 0.25:
                last = now
                out(p=sent / total if total else 1, bytes=sent, total=total,
                    speed=round(sent / max(now - start, 1e-3) / 1e6, 1))
    proc.stdin.close()
    proc.wait(timeout=120)
except (BrokenPipeError, OSError, subprocess.TimeoutExpired) as e:
    out(done=True, ok=False, remote=remote, error=str(e))
    sys.exit(1)

# The phone may still be flushing the last megabytes when the adb client exits: wait for them
size = ""
for _ in range(40):
    size = adb("shell", f"stat -c %s {shlex.quote(remote)}").stdout.strip()
    if size == str(total):
        break
    time.sleep(0.25)
ok = proc.returncode == 0 and size == str(total)
if ok:
    adb("shell", "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d " + shlex.quote("file://" + remote))
elapsed = max(time.monotonic() - start, 1e-3)
out(p=1, bytes=sent, total=total, speed=round(sent / elapsed / 1e6, 1))
out(done=True, ok=ok, remote=remote, error="" if ok else f"size on phone {size or '?'} != {total}")
