#!/usr/bin/env python3
"""Phone Hub cast helper: follows a scrcpy log for one app window.

1. When the virtual display appears ("New display: WxH/DPI (id=N)"), tells Android to ignore the
   app's orientation lock on that display only (wm set-ignore-orientation-request -d N true),
   so a landscape window gives a landscape app, even for portrait-only apps.
2. Flex mode only (--flex): touches dropped while the window is being resized are normal (the
   client still sends the old size for a moment). If touches keep being dropped well after the
   last resize (6 drops within 5 s, at least 2.5 s after the last size change), writes <log>.dropped
   and stops scrcpy, so cast.sh reopens the window at a fixed size.

Usage: cast-watch.py <log> <scrcpy pid> <adb serial> [--flex]
"""
import os
import re
import signal
import subprocess
import sys
import time

log, pid, serial = sys.argv[1], int(sys.argv[2]), sys.argv[3]
flex = "--flex" in sys.argv[4:]


def alive():
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


# wait for the log file
for _ in range(50):
    if os.path.exists(log):
        break
    time.sleep(0.1)
f = open(log, "r", errors="replace")
last_change = time.monotonic()
drops = []
display = None
while alive():
    line = f.readline()
    if not line:
        time.sleep(0.1)
        continue
    now = time.monotonic()
    if display is None:
        m = re.search(r"New display: \S+ \(id=(\d+)\)", line)
        if m:
            display = m.group(1)
            subprocess.run(["adb", "-s", serial, "shell", "wm", "set-ignore-orientation-request", "-d", display, "true"],
                           capture_output=True, timeout=10)
            continue
    if not flex:
        continue
    if "requestResize" in line or "Texture" in line:
        last_change = now
        drops.clear()
    elif "Ignore positional event" in line and now - last_change > 2.5:
        drops = [t for t in drops if now - t < 5] + [now]
        if len(drops) >= 6:
            open(log + ".dropped", "w").close()
            os.kill(pid, signal.SIGTERM)
            break
