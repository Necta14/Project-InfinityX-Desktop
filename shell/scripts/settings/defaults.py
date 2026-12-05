#!/usr/bin/env python3
"""Current default app and installed candidates per MIME type, plus terminal emulators (read-only).
Usage: defaults.py <mime> [<mime> ...]
Output (JSON): {"mimes": {mime: {"current": id, "candidates": [ids]}},
                "terminals": {"current": id, "candidates": [ids]}}"""
import json
import os
import sys
import _apps as A

desktops = A.find_desktops()
visible = set()
terminals = []
for did, path in desktops.items():
    keys = A.parse_desktop(path)
    if keys.get("Hidden", "").lower() == "true":
        continue
    visible.add(did)
    if "TerminalEmulator" in keys.get("Categories", "").split(";"):
        terminals.append(did)

defaults, assoc = A.mime_maps()
mimes = {}
for mime in sys.argv[1:]:
    mimes[mime] = {"current": A.default_for(mime, defaults, assoc, visible),
                   "candidates": A.handlers(mime, assoc, visible)}

# xdg-terminal-exec: first usable line of <desktop>-xdg-terminals.list, else xdg-terminals.list
config = os.environ.get("XDG_CONFIG_HOME", A.HOME + "/.config")
desktop = os.environ.get("XDG_CURRENT_DESKTOP", "").split(":")[0].lower()
current = ""
for name in ([f"{desktop}-xdg-terminals.list"] if desktop else []) + ["xdg-terminals.list"]:
    try:
        with open(f"{config}/{name}", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and line.endswith(".desktop") and line[:-8] in terminals:
                    current = line[:-8]
                    break
    except OSError:
        pass
    if current:
        break

print(json.dumps({"mimes": mimes, "terminals": {"current": current, "candidates": sorted(terminals)}}))
