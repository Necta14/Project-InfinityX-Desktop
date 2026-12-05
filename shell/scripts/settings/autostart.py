#!/usr/bin/env python3
"""XDG autostart for the Settings app. The only script of the Apps pages that writes, and only
on `set`, `add` and `remove` (explicit clicks), always inside ~/.config/autostart.
  autostart.py list              JSON: user entries + commands started by the Hyprland config
  autostart.py set <file> on|off enable (drop Hidden=true) / disable (Hidden=true) an entry
  autostart.py add <desktop id>  copy that app's entry into the autostart folder
  autostart.py remove <file>     delete an entry of the folder
"""
import json
import os
import re
import shutil
import sys
import _apps as A

CONFIG = os.environ.get("XDG_CONFIG_HOME", A.HOME + "/.config")
DIR = CONFIG + "/autostart"


def safe_name(name):
    return os.path.basename(name) == name and name.endswith(".desktop") and not name.startswith(".")


def enabled(keys):
    return keys.get("Hidden", "false").lower() != "true" and \
        keys.get("X-GNOME-Autostart-enabled", "true").lower() != "false"


def set_key(text, key, value):
    """Sets key in the [Desktop Entry] group, or removes it when value is None."""
    out, inside, done = [], False, False
    for line in text.split("\n"):
        if line.startswith("["):
            if inside and not done and value is not None:
                out.append(f"{key}={value}")
                done = True
            inside = line.strip() == "[Desktop Entry]"
        if inside and re.match(rf"{re.escape(key)}\s*=", line):
            if value is not None and not done:
                out.append(f"{key}={value}")
                done = True
            continue
        out.append(line)
    if not done and value is not None:
        idx = next((i for i, l in enumerate(out) if l.strip() == "[Desktop Entry]"), -1)
        out.insert(idx + 1, f"{key}={value}")
    return "\n".join(out)


def hypr_commands():
    cmds = []
    for root, _d, files in os.walk(CONFIG + "/hypr"):
        for f in sorted(files):
            if not f.startswith("execs.") or not f.endswith((".lua", ".conf")):
                continue
            try:
                with open(os.path.join(root, f), encoding="utf-8", errors="replace") as fh:
                    for line in fh:
                        if line.lstrip().startswith(("--", "#")):
                            continue
                        m = re.match(r'\s*(?:hl\.exec_cmd\(|exec(?:-once)?\s*=\s*)(.*)', line)
                        if m:
                            cmd = re.sub(r"\)\s*(--.*)?$", "", m.group(1).strip()).replace('os.getenv("HOME") .. "', "~")
                            cmd = cmd.replace('"', "").replace("'", "")
                            if cmd and cmd not in cmds:
                                cmds.append(cmd)
            except OSError:
                pass
    return cmds


cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
if cmd == "list":
    entries = []
    for name in sorted(os.listdir(DIR)) if os.path.isdir(DIR) else []:
        if not name.endswith(".desktop"):
            continue
        keys = A.parse_desktop(os.path.join(DIR, name))
        entries.append({"file": name, "id": name[:-8], "name": keys.get("Name", name[:-8]),
                        "icon": keys.get("Icon", ""), "exec": keys.get("Exec", ""), "enabled": enabled(keys)})
    print(json.dumps({"entries": entries, "hypr": hypr_commands()}))
elif cmd == "set" and len(sys.argv) == 4 and safe_name(sys.argv[2]):
    path = f"{DIR}/{sys.argv[2]}"
    with open(path, encoding="utf-8") as f:
        text = f.read()
    text = set_key(set_key(text, "Hidden", None if sys.argv[3] == "on" else "true"), "X-GNOME-Autostart-enabled", None)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
elif cmd == "add" and len(sys.argv) == 3 and safe_name(sys.argv[2] + ".desktop"):
    src = A.find_desktops().get(sys.argv[2])
    if src:
        os.makedirs(DIR, exist_ok=True)
        dst = f"{DIR}/{sys.argv[2]}.desktop"
        if not os.path.exists(dst):
            shutil.copyfile(src, dst)
        else:  # already there: just make sure it is switched on
            with open(dst, encoding="utf-8") as f:
                text = f.read()
            with open(dst, "w", encoding="utf-8") as f:
                f.write(set_key(set_key(text, "Hidden", None), "X-GNOME-Autostart-enabled", None))
elif cmd == "remove" and len(sys.argv) == 3 and safe_name(sys.argv[2]):
    path = f"{DIR}/{sys.argv[2]}"
    if os.path.isfile(path):
        os.remove(path)
else:
    sys.exit(2)
