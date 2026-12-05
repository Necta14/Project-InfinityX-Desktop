#!/usr/bin/env python3
"""Details of one app for the Settings app-info page (read-only). Usage: apps-info.py <desktop id>
Output (JSON): source, package, version, size, date, repo, url, path, permissions[], types[], schemes[]"""
import json
import os
import sys
import _apps as A

did = sys.argv[1] if len(sys.argv) > 1 else ""
desktops = A.find_desktops()
path = desktops.get(did, "")
keys = A.parse_desktop(path) if path else {}
out = {"id": did, "path": path, "source": "local", "package": "", "version": "", "size": 0,
       "date": 0, "repo": "", "url": "", "permissions": [], "types": [], "schemes": []}

PERMS = {
    ("shared", "network"): "Network", ("sockets", "pulseaudio"): "Audio", ("sockets", "ssh-auth"): "SSH keys",
    ("sockets", "pcsc"): "Smart cards", ("sockets", "cups"): "Printing", ("sockets", "gpg-agent"): "GPG keys",
    ("sockets", "x11"): "X11 windowing", ("devices", "all"): "All devices", ("devices", "kvm"): "Virtualization",
    ("devices", "dri"): "Graphics acceleration", ("features", "bluetooth"): "Bluetooth",
    ("filesystems", "home"): "Home folder", ("filesystems", "host"): "All files",
    ("filesystems", "host-os"): "System files", ("filesystems", "xdg-documents"): "Documents",
    ("filesystems", "xdg-download"): "Downloads", ("filesystems", "xdg-pictures"): "Pictures",
    ("filesystems", "xdg-music"): "Music", ("filesystems", "xdg-videos"): "Videos",
    ("filesystems", "xdg-desktop"): "Desktop", ("filesystems", "xdg-config"): "Configuration files",
}

if path:
    if "/flatpak/exports/" in path or did in A.flatpak_apps():
        info = {}
        for line in A.run(["flatpak", "info", did]).splitlines():
            if ":" in line:
                k, v = line.split(":", 1)
                info.setdefault(k.strip(), v.strip())
        if info:
            out.update(source="flatpak", package=did, version=info.get("Version", ""),
                       size=A.parse_size(info.get("Installed Size", "")), repo=info.get("Origin", ""))
            out["date"] = A.flatpak_installed_epoch(did, info.get("Installation", "system"))
            group, seen = "", set()
            for line in A.run(["flatpak", "info", "--show-permissions", did]).splitlines():
                line = line.strip()
                if line.startswith("["):
                    group = line.strip("[]")
                elif "=" in line:
                    k, v = line.split("=", 1)
                    for item in v.split(";"):
                        item = item.strip().lstrip("!")
                        label = PERMS.get((k, item.split(":")[0].rstrip("/") if k == "filesystems" else item))
                        if group == "Session Bus Policy" and v.strip() in ("talk", "own"):
                            label = None
                        if label and label not in seen:
                            seen.add(label)
                            out["permissions"].append(label)
    else:
        check = path
        if path.startswith(A.HOME + "/.local/share/applications"):
            for base in ("/usr/local/share/applications", "/usr/share/applications"):
                if os.path.exists(f"{base}/{did}.desktop"):
                    check = f"{base}/{did}.desktop"
                    break
        pkg = A.owners([check]).get(check) if check.startswith(("/usr/", "/etc/")) else None
        if pkg:
            name = pkg[0]
            info = {}
            for line in A.run(["pacman", "-Qi", name]).splitlines():
                if " : " in line:
                    k, v = line.split(" : ", 1)
                    info.setdefault(k.strip(), v.strip())
            size, date = A.package_stats({name}).get(name, (0, 0))
            aur = name in A.foreign_packages()
            out.update(source="aur" if aur else "pacman", package=name, version=pkg[1], size=size, date=date,
                       url=info.get("URL", "") if info.get("URL", "") != "None" else "",
                       repo="AUR" if aur else info.get("Installed From", ""))
        else:
            out["source"] = "android" if "X-WayDroid-App" in keys.get("Categories", "") else \
                "appimage" if A.is_appimage_entry(keys) else "local"
            out["version"] = keys.get("X-AppImage-Version", "")
            try:
                out["date"] = int(os.stat(path).st_mtime)
            except OSError:
                pass
    out["url"] = out["url"] or keys.get("X-AppImage-Homepage", "")

    defaults, assoc = A.mime_maps()
    known = set(desktops)
    for mime in [m for m in keys.get("MimeType", "").split(";") if m][:300]:
        entry = {"type": mime, "isDefault": A.default_for(mime, defaults, assoc, known) == did}
        if mime.startswith("x-scheme-handler/"):
            entry["type"] = mime.split("/", 1)[1]
            out["schemes"].append(entry)
        else:
            out["types"].append(entry)

print(json.dumps(out))
