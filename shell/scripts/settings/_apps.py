"""Shared helpers of the Settings apps scripts: desktop entries, package owners, MIME defaults.
Read-only: nothing here changes the system (writes live in autostart.py)."""
import os
import subprocess

HOME = os.path.expanduser("~")
ENV = dict(os.environ, LC_ALL="C")
# Highest precedence first
DESKTOP_DIRS = [
    HOME + "/.local/share/applications",
    HOME + "/.local/share/flatpak/exports/share/applications",
    "/var/lib/flatpak/exports/share/applications",
    "/usr/local/share/applications",
    "/usr/share/applications",
]
APPIMAGE_DIRS = [HOME + "/Applications", HOME + "/AppImages", HOME + "/Apps",
                 HOME + "/.local/bin", HOME + "/.local/share/AppImages", HOME + "/bin"]


def run(cmd, timeout=20):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, env=ENV, timeout=timeout)
        return r.stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def have(tool):
    return any(os.access(os.path.join(p, tool), os.X_OK) for p in os.environ.get("PATH", "").split(":"))


def parse_desktop(path):
    """Keys of the [Desktop Entry] group (first value wins, no localisation)."""
    out = {}
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            inside = False
            for line in f:
                line = line.strip()
                if line.startswith("["):
                    if inside:
                        break
                    inside = line == "[Desktop Entry]"
                elif inside and "=" in line and not line.startswith("#"):
                    k, v = line.split("=", 1)
                    out.setdefault(k.strip(), v.strip())
    except OSError:
        pass
    return out


def find_desktops():
    """{desktop id: path} following the XDG precedence (subfolders become `a-b.desktop`)."""
    found = {}
    for base in DESKTOP_DIRS:
        for root, _dirs, files in os.walk(base):
            rel = os.path.relpath(root, base)
            prefix = "" if rel == "." else rel.replace(os.sep, "-") + "-"
            for name in files:
                if name.endswith(".desktop"):
                    found.setdefault(prefix + name[:-8], os.path.join(root, name))
    return found


def owners(paths):
    """{path: (package, version)} for the files a pacman package owns (one call for all)."""
    result = {}
    for i in range(0, len(paths), 150):
        for line in run(["pacman", "-Qo"] + paths[i:i + 150]).splitlines():
            if " is owned by " in line:
                path, rest = line.split(" is owned by ", 1)
                parts = rest.split()
                if len(parts) >= 2:
                    result[path.strip()] = (parts[0], parts[1])
    return result


def foreign_packages():
    return set(run(["pacman", "-Qmq"]).split())


def package_stats(names):
    """{package: (installed size in bytes, install epoch)} through expac."""
    stats = {}
    if names and have("expac"):
        out = run(["expac", "-Q", "-t", "%s", "%n\t%m\t%l"] + sorted(names))
        for line in out.splitlines():
            f = line.split("\t")
            if len(f) == 3 and f[1].isdigit() and f[2].isdigit():
                stats[f[0]] = (int(f[1]), int(f[2]))
    return stats


def parse_size(text):
    """'213.5 MB' (flatpak, powers of 1000) -> bytes."""
    try:
        num, unit = text.replace(" ", " ").replace(",", ".").split()[:2]
        mult = {"bytes": 1, "kB": 1e3, "MB": 1e6, "GB": 1e9, "KB": 1e3}.get(unit, 1)
        return int(float(num) * mult)
    except (ValueError, IndexError):
        return 0


def flatpak_apps():
    """{app id: {origin, installation, size, version, name}}"""
    apps = {}
    if have("flatpak"):
        out = run(["flatpak", "list", "--app", "--columns=application,origin,installation,size,version,name"])
        for line in out.splitlines():
            f = line.split("\t")
            if len(f) >= 6:
                apps[f[0]] = {"origin": f[1], "installation": f[2], "size": parse_size(f[3]),
                              "version": f[4], "name": f[5]}
    return apps


def flatpak_installed_epoch(app_id, installation):
    base = HOME + "/.local/share/flatpak" if installation == "user" else "/var/lib/flatpak"
    try:
        return int(os.stat(f"{base}/app/{app_id}").st_mtime)
    except OSError:
        return 0


def is_appimage_entry(keys):
    exe = keys.get("Exec", "") + keys.get("TryExec", "")
    return ".AppImage" in exe or "appimage" in exe.lower() or any(k.startswith("X-AppImage") for k in keys)


def mime_maps():
    """(defaults, associations): {mime: [desktop ids]} from mimeapps.list files and the caches."""
    defaults, assoc = {}, {}

    def read_list(path):
        group = ""
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                for line in f:
                    line = line.strip()
                    if line.startswith("["):
                        group = line
                    elif "=" in line and not line.startswith("#"):
                        mime, ids = line.split("=", 1)
                        items = [x[:-8] for x in ids.split(";") if x.endswith(".desktop")]
                        if group == "[Default Applications]":
                            defaults.setdefault(mime, []).extend(items)
                        elif group == "[Added Associations]":
                            assoc.setdefault(mime, []).extend(items)
        except OSError:
            pass

    desktop = os.environ.get("XDG_CURRENT_DESKTOP", "").split(":")[0].lower()
    config = os.environ.get("XDG_CONFIG_HOME", HOME + "/.config")
    for p in ([f"{config}/{desktop}-mimeapps.list"] if desktop else []) + [
            config + "/mimeapps.list", HOME + "/.local/share/applications/mimeapps.list",
            "/usr/share/applications/mimeapps.list"]:
        read_list(p)
    for base in DESKTOP_DIRS:
        try:
            with open(base + "/mimeinfo.cache", encoding="utf-8", errors="replace") as f:
                for line in f:
                    if "=" in line and not line.startswith("["):
                        mime, ids = line.strip().split("=", 1)
                        items = [x[:-8] for x in ids.split(";") if x.endswith(".desktop")]
                        assoc.setdefault(mime, []).extend(items)
        except OSError:
            pass
    return defaults, assoc


def handlers(mime, assoc, known):
    seen, out = set(), []
    for h in assoc.get(mime, []):
        if h in known and h not in seen:
            seen.add(h)
            out.append(h)
    return out


def default_for(mime, defaults, assoc, known):
    for h in defaults.get(mime, []):
        if h in known:
            return h
    hs = handlers(mime, assoc, known)
    return hs[0] if hs else ""
