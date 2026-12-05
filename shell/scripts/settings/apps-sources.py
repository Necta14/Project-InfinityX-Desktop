#!/usr/bin/env python3
"""Where apps come from on this machine, for the Settings app (read-only). `--brief`: names only.
Output (JSON): repos[{name, installed}], foreign, helper, flatpakRemotes[{name, scope, apps}],
appimages[{name, folder}], android{present, apps}"""
import glob
import json
import os
import re
import sys
import _apps as A

if "--brief" in sys.argv:  # only the names of the sources present, for the Apps page summary
    names = ["pacman"] if A.have("pacman") else []
    if A.have("paru") or A.have("yay"):
        names.append("AUR")
    if A.have("flatpak") and A.flatpak_apps():
        names.append("Flatpak")
    if any(glob.glob(d + "/*.[Aa]pp[Ii]mage") for d in A.APPIMAGE_DIRS):
        names.append("AppImage")
    if A.have("waydroid"):
        names.append("Android (Waydroid)")
    print(json.dumps({"names": names}))
    sys.exit(0)

repos = []
try:
    with open("/etc/pacman.conf", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = re.match(r"\s*\[([^\]]+)\]", line)
            if m and m.group(1) != "options":
                repos.append(m.group(1))
except OSError:
    pass
counts = {}
for line in A.run(["pacman", "-Sl"], 60).splitlines():
    parts = line.split()
    if len(parts) >= 4 and parts[-1].startswith("[installed"):
        counts[parts[0]] = counts.get(parts[0], 0) + 1

out = {"repos": [{"name": r, "installed": counts.get(r, 0)} for r in repos],
       "foreign": len(A.foreign_packages()),
       "helper": next((h for h in ("paru", "yay") if A.have(h)), ""),
       "flatpakRemotes": [], "appimages": [], "android": {"present": A.have("waydroid"), "apps": 0}}

if A.have("flatpak"):
    per_remote = {}
    for f in A.flatpak_apps().values():
        per_remote[f["origin"]] = per_remote.get(f["origin"], 0) + 1
    for line in A.run(["flatpak", "remotes", "--columns=name,options"]).splitlines():
        f = line.split("\t")
        if f and f[0]:
            scope = "user" if len(f) > 1 and "user" in f[1] else "system"
            out["flatpakRemotes"].append({"name": f[0], "scope": scope, "apps": per_remote.get(f[0], 0)})

for folder in A.APPIMAGE_DIRS:
    for path in sorted(glob.glob(folder + "/*.AppImage") + glob.glob(folder + "/*.appimage")):
        out["appimages"].append({"name": os.path.basename(path), "folder": folder.replace(A.HOME, "~")})

out["android"]["apps"] = len(glob.glob(A.HOME + "/.local/share/applications/waydroid.*.desktop"))
print(json.dumps(out))
