#!/usr/bin/env python3
"""Where every desktop entry comes from, for the Settings app (read-only).
Output (JSON): {"apps": {desktop id: {"s": source, "p": package, "z": bytes, "d": install epoch}},
                "sources": [source ids present]}
source: pacman | aur | flatpak | appimage | android | local"""
import json
import os
import _apps as A

desktops = A.find_desktops()
fp = A.flatpak_apps()
foreign = A.foreign_packages()

# A user override in ~/.local still belongs to the system package of the same id
owner_paths = {}
for did, path in desktops.items():
    if path.startswith(A.HOME + "/.local/share/applications"):
        for base in ("/usr/local/share/applications", "/usr/share/applications"):
            if os.path.exists(f"{base}/{did}.desktop"):
                path = f"{base}/{did}.desktop"
                break
    if path.startswith(("/usr/", "/etc/")):
        owner_paths[did] = path
own = A.owners(sorted(set(owner_paths.values())))
stats = A.package_stats({p for p, _ in own.values()})

apps = {}
for did, path in desktops.items():
    if did in fp:
        info = fp[did]
        apps[did] = {"s": "flatpak", "p": did, "z": info["size"],
                     "d": A.flatpak_installed_epoch(did, info["installation"])}
        continue
    if "/flatpak/exports/" in path:
        continue
    pkg = own.get(owner_paths.get(did, ""))
    if pkg:
        size, date = stats.get(pkg[0], (0, 0))
        apps[did] = {"s": "aur" if pkg[0] in foreign else "pacman", "p": pkg[0], "z": size, "d": date}
        continue
    keys = A.parse_desktop(path)
    if "X-WayDroid-App" in keys.get("Categories", ""):
        src = "android"
    elif A.is_appimage_entry(keys):
        src = "appimage"
    else:
        src = "local"
    try:
        date = int(os.stat(path).st_mtime)
    except OSError:
        date = 0
    apps[did] = {"s": src, "p": "", "z": 0, "d": date}

print(json.dumps({"apps": apps, "sources": sorted({a["s"] for a in apps.values()})}))
