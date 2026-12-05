#!/usr/bin/env python3
"""Applies a default app chosen in Settings > Apps > Default apps (runs only on a click).
  set-default-app.py browser <desktop id>          xdg-settings set default-web-browser
  set-default-app.py mime <desktop id> <mime>...   xdg-mime default
  set-default-app.py terminal <desktop id>         puts the id first in xdg-terminals.list (xdg-terminal-exec)"""
import os
import subprocess
import sys

kind, did = sys.argv[1], sys.argv[2]
if not did or "/" in did or did.startswith("."):
    sys.exit(2)
desktop = did + ".desktop"
if kind == "browser":
    sys.exit(subprocess.call(["xdg-settings", "set", "default-web-browser", desktop]))
elif kind == "mime" and len(sys.argv) > 3:
    sys.exit(subprocess.call(["xdg-mime", "default", desktop] + sys.argv[3:]))
elif kind == "terminal":
    path = os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")) + "/xdg-terminals.list"
    try:
        with open(path, encoding="utf-8") as f:
            rest = [l.rstrip("\n") for l in f if l.strip() and l.strip() != desktop]
    except OSError:
        rest = []
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join([desktop] + rest) + "\n")
else:
    sys.exit(2)
