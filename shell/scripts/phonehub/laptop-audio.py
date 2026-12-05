#!/usr/bin/env python3
"""Phone Hub: the laptop's sound on the phone (e.g. in the phone's Bluetooth headphones).

While running: a virtual output "Phone (Phone Hub)" becomes the default sink, so every app plays
into it (the laptop's speakers go quiet); its monitor is streamed as raw PCM (48 kHz s16le stereo)
to the Phone Hub Android app (LaptopAudioService) through `adb reverse` on 127.0.0.1:PORT.
On exit (SIGTERM, or the phone gone for 6 s) the previous default sink and the streams come back.

Usage: laptop-audio.py <adb serial> [port]
"""
import os
import signal
import socket
import subprocess
import sys
import time

serial = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 17320
SINK = "phonehub_phone"
SERVICE = "ro.necta.phonehub/org.kde.kdeconnect.phonehub.LaptopAudioService"


def sh(*cmd, check=False):
    return subprocess.run(cmd, capture_output=True, text=True, check=check)


def sink_inputs():
    return [l.split()[0] for l in sh("pactl", "list", "short", "sink-inputs").stdout.splitlines() if l.strip()]


previous = sh("pactl", "get-default-sink").stdout.strip()
module = sh("pactl", "load-module", "module-null-sink", f"sink_name={SINK}",
            "sink_properties=device.description=Phone\\ (Phone\\ Hub)").stdout.strip()
sh("pactl", "set-default-sink", SINK)
for i in sink_inputs():
    sh("pactl", "move-sink-input", i, SINK)

stopping = False


def restore(*_):
    global stopping
    if stopping:
        return
    stopping = True
    sh("adb", "-s", serial, "shell", "am", "stopservice", "-n", SERVICE)
    sh("adb", "-s", serial, "reverse", "--remove", f"tcp:{port}")
    if previous:
        sh("pactl", "set-default-sink", previous)
        for i in sink_inputs():
            sh("pactl", "move-sink-input", i, previous)
    if module:
        sh("pactl", "unload-module", module)
    sys.exit(0)


signal.signal(signal.SIGTERM, restore)
signal.signal(signal.SIGINT, restore)

try:
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", port))
    srv.listen(1)
    sh("adb", "-s", serial, "reverse", f"tcp:{port}", f"tcp:{port}")
    sh("adb", "-s", serial, "shell", "am", "start-foreground-service", "-n", SERVICE, "--ei", "port", str(port))

    srv.settimeout(10)  # first connection
    while True:
        try:
            conn, _ = srv.accept()
        except socket.timeout:
            break  # the phone did not (re)connect: give the sound back to the laptop
        conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        rec = subprocess.Popen(["parec", "-d", f"{SINK}.monitor", "--raw", "--format=s16le",
                                "--rate=48000", "--channels=2", "--latency-msec=20"],
                               stdout=subprocess.PIPE)
        try:
            while chunk := rec.stdout.read(3840):
                conn.sendall(chunk)
        except OSError:
            pass  # phone stopped (notification button, app closed, link lost)
        finally:
            rec.kill()
            conn.close()
        srv.settimeout(6)  # short grace period for a reconnect
finally:
    restore()
