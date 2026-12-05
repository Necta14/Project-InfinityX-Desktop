#!/usr/bin/env python3
"""
Theme packs for Project InfinityX (see docs/theme-packs.md).

A theme pack is a .zip (or folder) with a theme.json and the pictures it uses. Installing one
changes nothing by itself: `plan` prints the validated list of changes the shell then applies
when the user presses "Apply". Everything in a pack is validated: no path traversal, size
limits, picture formats only, and `settings` may only name look-related options of a whitelist.

  theme-pack.py make --config <config.json> -o pack.zip --name N [--author A] [--id ID]
        [--description D] [--license L] [--tags a,b] [--version V] [--mode dark|light|keep]
        [--wallpaper PICTURE]     Export the current look (the whitelisted options of the config
                                  file, its wallpaper and colours) into a pack.
  theme-pack.py check <pack.zip | folder>            Validate a pack and say what is wrong.
  theme-pack.py install <pack.zip> [--dest D] [--sha256 H] [--expect-id ID]
        Validate and unpack into <dest>/<id>/; prints the theme as JSON.
  theme-pack.py list [--dest D]                      Installed themes, as JSON.
  theme-pack.py remove <id> [--dest D]               Delete an installed theme.
  theme-pack.py plan <id> [--dest D]                 The validated changes of an installed theme, as JSON.
  theme-pack.py index <folder of packs> -o index.json --base-url URL [--zips DIR]
        Build the store catalog. Sub-folders of <folder> are packs too: they are zipped
        (deterministically) into --zips (default: "packs" next to index.json).

Only the Python standard library is needed.
Exit status: 0 ok, 2 invalid pack (or failed verification), 64 wrong usage.
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import struct
import sys
import tempfile
import zipfile

FORMAT = 1
MAX_FILES = 200
MAX_UNPACKED = 64 * 1024 * 1024
MAX_PICTURE = 16 * 1024 * 1024
MAX_JSON = 256 * 1024
MAX_SIDE = 8192
MAX_PREVIEWS = 6
ID_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,47}$")
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")
VERSION_RE = re.compile(r"^[0-9A-Za-z][0-9A-Za-z.+-]{0,23}$")
TAG_RE = re.compile(r"^[a-z0-9][a-z0-9 -]{0,23}$")
COLOR_RE = re.compile(r"^#[0-9a-fA-F]{6}$")
FONT_RE = re.compile(r"^[A-Za-z][A-Za-z0-9 ._+-]{0,63}$")
ICON_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,31}$")
STYLE_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,31}$")
PICTURES = (".png", ".jpg", ".jpeg", ".webp")
SCHEMES = ["auto", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad",
           "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-tonal-spot"]
CATEGORIES = ["dark", "light", "colorful", "minimal", "animated"]
PACK_PREFIX = "@pack/"


class PackError(Exception):
    pass


# ---------------------------------------------------------------------------------------
# The whitelist: look-related options only. Never commands, paths outside the pack,
# services or anything behavioural. (path -> spec); groups are derived from the prefix.

def _build_whitelist():
    w = {}
    def add(path, *spec):
        w[path] = spec
    for p in ("extraBackgroundTint", "settingsBadges", "settingsRowIcons", "themedIcons.enable",
              "transparency.enable", "transparency.automatic", "settingsStyle.greetings",
              "settingsStyle.header", "settingsStyle.headerBlur", "settingsStyle.iconRandomColors",
              "settingsStyle.motion"):
        add("appearance." + p, "bool")
    add("appearance.fakeScreenRounding", "int", 0, 2)
    for f in ("main", "numbers", "title", "iconNerd", "monospace", "reading", "expressive"):
        add("appearance.fonts." + f, "str", FONT_RE)
    add("appearance.transparency.backgroundTransparency", "real", 0, 1)
    add("appearance.transparency.contentTransparency", "real", 0, 1)
    add("appearance.themedIcons.shape", "enum", ["circle", "squircle"])
    add("appearance.settingsStyle.iconStyle", "int", 0, 6)
    add("appearance.settingsStyle.iconCorner", "int", 0, 1)

    for p in ("showActiveWindow", "bottom", "floatStyleShadow", "borderless", "showBackground",
              "verbose", "vertical", "workspaces.monochromeIcons", "workspaces.showAppIcons",
              "workspaces.alwaysShowNumbers", "utilButtons.showScreenSnip",
              "utilButtons.showColorPicker", "utilButtons.showMicToggle",
              "utilButtons.showKeyboardToggle", "utilButtons.showDarkModeToggle",
              "utilButtons.showPerformanceProfileToggle", "utilButtons.showScreenRecord"):
        add("bar." + p, "bool")
    add("bar.cornerStyle", "int", 0, 2)
    add("bar.topLeftIcon", "str", ICON_RE)
    add("bar.workspaces.shown", "int", 1, 20)

    c = "background.widgets.clock."
    add(c + "style", "str", STYLE_RE)
    add(c + "styleLocked", "str", STYLE_RE)
    add(c + "cookie.sides", "int", 3, 30)
    add(c + "cookie.dialNumberStyle", "enum", ["dots", "numbers", "full", "none"])
    add(c + "cookie.hourHandStyle", "enum", ["classic", "fill", "hollow", "hide"])
    add(c + "cookie.minuteHandStyle", "enum", ["classic", "thin", "medium", "bold", "hide"])
    add(c + "cookie.secondHandStyle", "enum", ["dot", "line", "classic", "hide"])
    add(c + "cookie.dateStyle", "enum", ["border", "rect", "bubble", "hide"])
    for p in ("timeIndicators", "hourMarks", "dateInClock", "constantlyRotate", "useSineCookie"):
        add(c + "cookie." + p, "bool")
    for p in ("adaptiveAlignment", "showDate", "animateChange", "vertical"):
        add(c + "digital." + p, "bool")
    add(c + "digital.font.family", "str", FONT_RE)
    add(c + "digital.font.weight", "real", 1, 1000)
    add(c + "digital.font.width", "real", 25, 151)
    add(c + "digital.font.size", "real", 20, 400)
    add(c + "digital.font.roundness", "real", 0, 100)
    add(c + "custom.color", "enum", ["primary", "secondary", "tertiary", "neutral"])
    add(c + "custom.twoTone", "bool")
    add(c + "custom.size", "real", 0.5, 3)
    add("background.animatedLayers.speed", "int", 10, 300)
    add("background.animatedLayers.amount", "int", 20, 300)

    for p in ("centerClock", "showLockedText", "blur.enable", "clock.twoTone", "clock.showDate",
              "widgets.weather", "widgets.battery", "widgets.media", "widgets.agenda",
              "materialShapeChars"):
        add("lock." + p, "bool")
    add("lock.blur.radius", "real", 0, 200)
    add("lock.blur.extraZoom", "real", 1, 2)
    add("lock.clock.layout", "enum", ["stacked", "inline"])
    add("lock.clock.color", "enum", ["primary", "secondary", "tertiary", "neutral"])
    add("lock.clock.size", "real", 0.5, 2)
    add("lock.clock.weight", "int", 100, 1000)
    add("lock.clock.position", "enum", ["top", "center"])

    add("sidebar.quickToggles.style", "enum", ["classic", "android"])
    add("sidebar.quickToggles.android.columns", "int", 3, 6)
    add("sidebar.quickToggles.android.maxRowsPerPage", "int", 1, 8)
    add("sidebar.quickToggles.android.tileColumns", "int", 3, 5)
    add("sidebar.quickToggles.android.tileShape", "enum", ["pill", "rounded", "square"])
    q = "sidebar.quickPanel.background."
    add(q + "enable", "bool")
    add(q + "fullPanel", "bool")
    add(q + "headerHeight", "int", 80, 400)
    add(q + "dim", "int", 0, 100)
    add(q + "imagePath", "image")  # only "@pack/<picture inside the pack>"

    add("dock.enable", "bool")
    add("dock.monochromeIcons", "bool")
    add("dock.height", "real", 30, 120)
    add("tray.monochromeIcons", "bool")
    add("windows.showTitlebar", "bool")
    add("windows.centerTitle", "bool")
    return w


WHITELIST = _build_whitelist()

GROUPS = [  # (prefix, group id)
    ("appearance.fonts.", "fonts"), ("appearance.transparency.", "transparency"),
    ("appearance.themedIcons.", "icons"), ("appearance.settingsStyle.", "settingsApp"),
    ("appearance.settingsBadges", "settingsApp"), ("appearance.settingsRowIcons", "settingsApp"),
    ("appearance.", "appearance"), ("bar.", "bar"), ("background.widgets.clock.", "desktopClock"),
    ("background.animatedLayers.", "wallpaper"), ("lock.", "lockScreen"),
    ("sidebar.quickToggles.", "quickSettings"), ("sidebar.quickPanel.", "quickSettings"),
    ("dock.", "dock"), ("tray.", "bar"), ("windows.", "windows"),
]


def group_of(path):
    for prefix, group in GROUPS:
        if path.startswith(prefix):
            return group
    return "other"


def check_value(path, value, in_pack=None):
    """Returns the value (normalised) or raises PackError."""
    spec = WHITELIST.get(path)
    if spec is None:
        raise PackError(f"settings: '{path}' is not an option a theme may change")
    kind = spec[0]
    if kind == "bool":
        if not isinstance(value, bool):
            raise PackError(f"settings: '{path}' must be true or false")
    elif kind == "int":
        if isinstance(value, bool) or not isinstance(value, int) or not spec[1] <= value <= spec[2]:
            raise PackError(f"settings: '{path}' must be a whole number from {spec[1]} to {spec[2]}")
    elif kind == "real":
        if isinstance(value, bool) or not isinstance(value, (int, float)) or not spec[1] <= value <= spec[2]:
            raise PackError(f"settings: '{path}' must be a number from {spec[1]} to {spec[2]}")
    elif kind == "enum":
        if value not in spec[1]:
            raise PackError(f"settings: '{path}' must be one of {', '.join(spec[1])}")
    elif kind == "str":
        if not isinstance(value, str) or not spec[1].match(value):
            raise PackError(f"settings: '{path}' is not an acceptable name")
    elif kind == "image":
        if not isinstance(value, str) or not value.startswith(PACK_PREFIX):
            raise PackError(f"settings: '{path}' must be a picture inside the pack ('{PACK_PREFIX}<file>')")
        rel = value[len(PACK_PREFIX):]
        check_rel_path(rel, f"settings '{path}'")
        if not rel.lower().endswith(PICTURES):
            raise PackError(f"settings: '{path}' must be a picture ({', '.join(PICTURES)})")
        if in_pack is not None and rel not in in_pack:
            raise PackError(f"settings: '{path}' names a picture that is not in the pack: {rel}")
    return value


def check_rel_path(rel, what):
    if not isinstance(rel, str) or not rel:
        raise PackError(f"{what}: empty path")
    if rel.startswith("/") or "\\" in rel or "\x00" in rel:
        raise PackError(f"{what}: unsafe path '{rel}'")
    parts = rel.split("/")
    if ".." in parts:
        raise PackError(f"{what}: path traversal '{rel}'")
    if len(parts) > 3:
        raise PackError(f"{what}: folders nested too deeply '{rel}'")
    for part in parts:
        if part in ("", ".", "..") or not NAME_RE.match(part):
            raise PackError(f"{what}: unsafe path '{rel}'")


# ---------------------------------------------------------------------------------------
# Reading packs (zip or folder) with every limit enforced before anything is unpacked

class Pack:
    """names: {relative name: size}; read(name) -> bytes."""

    def __init__(self, names, reader):
        self.names = names
        self._read = reader

    def read(self, name, limit=MAX_PICTURE):
        data = self._read(name)
        if len(data) > limit:
            raise PackError(f"'{name}' is too large")
        return data


def strip_root(entries):
    """Pack files may sit in one top-level folder; returns (prefix, entries) with it removed."""
    if "theme.json" in entries:
        return ""
    tops = {n.split("/", 1)[0] for n in entries if "/" in n}
    if len(tops) == 1 and all("/" in n for n in entries):
        return next(iter(tops)) + "/"
    return ""


def open_zip(path):
    try:
        z = zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError) as e:
        raise PackError(f"not a zip file: {e}")
    infos = [i for i in z.infolist() if not i.is_dir()]
    if len(infos) > MAX_FILES:
        raise PackError(f"too many files ({len(infos)}, at most {MAX_FILES})")
    total = 0
    raw = {}
    for i in infos:
        n = i.filename
        if n.startswith("/") or "\\" in n or "\x00" in n or ".." in n.split("/"):
            raise PackError(f"unsafe path in the zip: {n!r}")
        if (i.external_attr >> 16) & 0o170000 == 0o120000:
            raise PackError(f"links are not allowed: {n}")
        if i.flag_bits & 0x1:
            raise PackError(f"encrypted file: {n}")
        if n in raw:
            raise PackError(f"duplicate file: {n}")
        if i.file_size > MAX_PICTURE:
            raise PackError(f"'{n}' is too large ({i.file_size} bytes)")
        total += i.file_size
        if total > MAX_UNPACKED:
            raise PackError(f"unpacks to more than {MAX_UNPACKED // (1024 * 1024)} MB")
        raw[n] = i
    prefix = strip_root(raw)
    names = {}
    for n, i in raw.items():
        if prefix and not n.startswith(prefix):
            raise PackError(f"file outside the pack folder: {n}")
        names[n[len(prefix):]] = i.file_size

    def reader(name):
        info = raw[prefix + name]
        with z.open(info) as f:
            data = f.read(info.file_size + 1)  # never trust the header size
        if len(data) != info.file_size:
            raise PackError(f"'{name}' does not match its size")
        return data
    return Pack(names, reader)


def open_folder(path):
    if not os.path.isdir(path):
        raise PackError("not a folder")
    names = {}
    total = 0
    for root, dirs, files in os.walk(path):
        for f in files:
            full = os.path.join(root, f)
            if os.path.islink(full):
                raise PackError(f"links are not allowed: {f}")
            rel = os.path.relpath(full, path).replace(os.sep, "/")
            size = os.path.getsize(full)
            total += size
            names[rel] = size
        for d in dirs:
            if os.path.islink(os.path.join(root, d)):
                raise PackError(f"links are not allowed: {d}")
    if len(names) > MAX_FILES:
        raise PackError(f"too many files ({len(names)}, at most {MAX_FILES})")
    if total > MAX_UNPACKED:
        raise PackError(f"more than {MAX_UNPACKED // (1024 * 1024)} MB")
    prefix = strip_root(names)
    out = {n[len(prefix):]: s for n, s in names.items() if n.startswith(prefix)}

    def reader(name):
        with open(os.path.join(path, prefix + name), "rb") as f:
            return f.read(MAX_PICTURE + 1)
    return Pack(out, reader)


def open_pack(path):
    return open_folder(path) if os.path.isdir(path) else open_zip(path)


def picture_size(data, name):
    """(width, height) of a PNG, JPEG or WebP, checking its signature."""
    if data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR":
        return struct.unpack(">II", data[16:24])
    if data[:3] == b"\xff\xd8\xff":
        i = 2
        while i + 9 < len(data):
            if data[i] != 0xFF:
                i += 1
                continue
            marker = data[i + 1]
            if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
                i += 2
                continue
            length = struct.unpack(">H", data[i + 2:i + 4])[0]
            if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
                h, w = struct.unpack(">HH", data[i + 5:i + 9])
                return w, h
            i += 2 + length
        raise PackError(f"'{name}' is not a readable JPEG")
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        chunk = data[12:16]
        if chunk == b"VP8X":
            return 1 + int.from_bytes(data[24:27], "little"), 1 + int.from_bytes(data[27:30], "little")
        if chunk == b"VP8 ":
            return struct.unpack("<HH", data[26:30])[0] & 0x3FFF, struct.unpack("<HH", data[26:30])[1] & 0x3FFF
        if chunk == b"VP8L":
            bits = int.from_bytes(data[21:25], "little")
            return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
        raise PackError(f"'{name}' is not a readable WebP")
    raise PackError(f"'{name}' is not a PNG, JPEG or WebP picture")


def check_picture(pack, name):
    data = pack.read(name)
    w, h = picture_size(data, name)
    if not (16 <= w <= MAX_SIDE and 16 <= h <= MAX_SIDE):
        raise PackError(f"'{name}' has an unsupported size ({w}x{h}; 16 to {MAX_SIDE} px per side)")
    return w, h


def text_field(m, key, required, max_len):
    v = m.get(key, "")
    if v == "" and not required:
        return ""
    if not isinstance(v, str) or not v.strip() or len(v) > max_len or re.search(r"[\x00-\x08\x0b-\x1f\x7f]", v):
        raise PackError(f"'{key}' must be text of 1 to {max_len} characters")
    return v.strip()


def check_animated(pack, folder):
    """The animated wallpaper pack inside a theme (docs/animated-wallpapers.md); returns its still."""
    check_rel_path(folder, "apply.animated")
    if "/" in folder:
        raise PackError("apply.animated must be a folder at the top of the pack")
    mname = f"{folder}/manifest.json"
    if mname not in pack.names:
        raise PackError(f"apply.animated: {mname} is missing")
    try:
        am = json.loads(pack.read(mname, MAX_JSON))
    except ValueError:
        raise PackError(f"{mname} is not valid JSON")
    if not isinstance(am, dict) or am.get("format") != 1 or am.get("type") != "layers":
        raise PackError(f"{mname}: needs format 1 and type \"layers\"")
    still = am.get("still")
    layers = am.get("layers")
    colors = am.get("colors")
    if not isinstance(still, str) or not NAME_RE.match(still) or not still.lower().endswith(PICTURES):
        raise PackError(f"{mname}: 'still' must be a picture file in the same folder")
    if not isinstance(layers, list) or not 1 <= len(layers) <= 2 or not all(isinstance(x, str) and NAME_RE.match(x) and x.lower().endswith(".png") for x in layers):
        raise PackError(f"{mname}: 'layers' must name one or two PNG files in the same folder")
    if not isinstance(colors, list) or not 2 <= len(colors) <= 7 or not all(isinstance(x, str) and COLOR_RE.match(x) for x in colors):
        raise PackError(f"{mname}: 'colors' must be 2 to 7 colours like #aabbcc")
    for f in [still] + layers:
        if f"{folder}/{f}" not in pack.names:
            raise PackError(f"{mname}: {f} is missing")
        check_picture(pack, f"{folder}/{f}")
    return f"{folder}/{still}"


def validate(pack):
    """Validates a whole pack; returns the normalised manifest. Raises PackError."""
    if "theme.json" not in pack.names:
        raise PackError("theme.json is missing")
    try:
        m = json.loads(pack.read("theme.json", MAX_JSON))
    except ValueError:
        raise PackError("theme.json is not valid JSON")
    if not isinstance(m, dict):
        raise PackError("theme.json must be an object")
    if m.get("format") != FORMAT:
        raise PackError(f"theme.json: 'format' must be {FORMAT}")
    tid = m.get("id")
    if not isinstance(tid, str) or not ID_RE.match(tid):
        raise PackError("'id' must be lowercase letters, digits and dashes, at most 48")
    out = {"format": FORMAT, "id": tid,
           "name": text_field(m, "name", True, 60),
           "author": text_field(m, "author", True, 60),
           "version": m.get("version", "1.0"),
           "description": text_field(m, "description", False, 400),
           "license": text_field(m, "license", False, 40)}
    if not isinstance(out["version"], str) or not VERSION_RE.match(out["version"]):
        raise PackError("'version' must look like 1.0 or 2.3.1")
    tags = m.get("tags", [])
    if not isinstance(tags, list) or len(tags) > 8 or not all(isinstance(t, str) and TAG_RE.match(t) for t in tags):
        raise PackError("'tags' must be up to 8 short lowercase words")
    out["tags"] = tags
    previews = m.get("previews", [])
    if not isinstance(previews, list) or len(previews) > MAX_PREVIEWS:
        raise PackError(f"'previews' must be a list of at most {MAX_PREVIEWS} pictures")
    for p in previews:
        check_rel_path(p, "previews")
        if not p.lower().endswith(PICTURES) or p not in pack.names:
            raise PackError(f"previews: '{p}' is not a picture in the pack")
    out["previews"] = previews

    apply_ = m.get("apply", {})
    if not isinstance(apply_, dict):
        raise PackError("'apply' must be an object")
    unknown = set(apply_) - {"wallpaper", "animated", "colors", "settings"}
    if unknown:
        raise PackError(f"apply: unknown field {sorted(unknown)[0]}")
    out_apply = {}
    wp = apply_.get("wallpaper")
    if wp is not None:
        check_rel_path(wp, "apply.wallpaper")
        if not wp.lower().endswith(PICTURES) or wp not in pack.names:
            raise PackError(f"apply.wallpaper: '{wp}' is not a picture in the pack")
        out_apply["wallpaper"] = wp
    an = apply_.get("animated")
    if an is not None:
        if not isinstance(an, str):
            raise PackError("apply.animated must be a folder name")
        check_animated(pack, an)
        out_apply["animated"] = an
    colors = apply_.get("colors", {})
    if not isinstance(colors, dict) or set(colors) - {"mode", "scheme", "accent"}:
        raise PackError("apply.colors: only mode, scheme and accent are allowed")
    mode = colors.get("mode", "keep")
    scheme = colors.get("scheme", "keep")
    if mode not in ("dark", "light", "keep"):
        raise PackError("apply.colors.mode must be dark, light or keep")
    if scheme != "keep" and scheme not in SCHEMES:
        raise PackError("apply.colors.scheme must be keep or one of " + ", ".join(SCHEMES))
    accent = colors.get("accent")
    if accent is not None and (not isinstance(accent, str) or not COLOR_RE.match(accent)):
        raise PackError("apply.colors.accent must look like #aabbcc")
    out_apply["colors"] = {"mode": mode, "scheme": scheme}
    if accent:
        out_apply["colors"]["accent"] = accent.lower()
    settings = apply_.get("settings", {})
    if not isinstance(settings, dict):
        raise PackError("apply.settings must be an object")
    clean = {}
    for key, value in settings.items():
        clean[key] = check_value(key, value, pack.names)
    out_apply["settings"] = clean
    out["apply"] = out_apply
    cat = m.get("category")
    if cat is None:
        cat = "animated" if "animated" in out_apply else {"dark": "dark", "light": "light"}.get(mode, "colorful")
    if cat not in CATEGORIES:
        raise PackError("'category' must be one of " + ", ".join(CATEGORIES))
    out["category"] = cat

    allowed_json = {"theme.json"} | ({f"{an}/manifest.json"} if an else set())
    for name in pack.names:
        check_rel_path(name, "file")
        low = name.lower()
        if low.endswith(".json"):
            if name not in allowed_json:
                raise PackError(f"'{name}' is not allowed (only theme.json and the animated pack's manifest.json)")
        elif low.endswith(PICTURES):
            check_picture(pack, name)
        else:
            raise PackError(f"'{name}' is not allowed (pictures only)")
    return out


# ---------------------------------------------------------------------------------------
# Installing and describing

def default_dest():
    data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return os.path.join(data, "infinityx", "themes")


def describe(folder, manifest):
    folder = os.path.abspath(folder)
    a = manifest["apply"]
    return {"id": manifest["id"], "name": manifest["name"], "author": manifest["author"],
            "version": manifest["version"], "description": manifest["description"],
            "license": manifest["license"], "tags": manifest["tags"], "category": manifest["category"],
            "previews": [os.path.join(folder, p) for p in manifest["previews"]],
            "animated": "animated" in a, "wallpaper": "wallpaper" in a or "animated" in a,
            "settingsCount": len(a["settings"]), "path": folder}


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def install_pack(src, dest, sha256=None, expect_id=None):
    if sha256 is not None and sha256_file(src).lower() != sha256.lower():
        raise PackError("the download does not match its checksum (sha256)")
    pack = open_pack(src)
    manifest = validate(pack)
    if expect_id is not None and manifest["id"] != expect_id:
        raise PackError(f"the pack is '{manifest['id']}', not '{expect_id}'")
    os.makedirs(dest, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix=".install-", dir=dest)
    try:
        for name in pack.names:
            target = os.path.join(tmp, *name.split("/"))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(target, "wb") as f:
                f.write(pack.read(name))
        final = os.path.join(dest, manifest["id"])
        if os.path.isdir(final):
            shutil.rmtree(final)
        os.rename(tmp, final)
    except BaseException:
        shutil.rmtree(tmp, ignore_errors=True)
        raise
    return describe(final, manifest)


def installed(dest):
    out = []
    if not os.path.isdir(dest):
        return out
    for entry in sorted(os.listdir(dest)):
        folder = os.path.join(dest, entry)
        if entry.startswith(".") or not ID_RE.match(entry) or not os.path.isdir(folder):
            continue
        try:
            manifest = validate(open_folder(folder))
        except (PackError, OSError):
            continue
        if manifest["id"] == entry:
            out.append((folder, manifest))
    return out


def build_plan(folder, manifest):
    a = manifest["apply"]
    folder = os.path.abspath(folder)
    settings = []
    for key, value in a["settings"].items():
        if isinstance(value, str) and value.startswith(PACK_PREFIX):
            value = os.path.join(folder, *value[len(PACK_PREFIX):].split("/"))
        settings.append({"key": key, "value": value, "group": group_of(key)})
    colors = dict(a["colors"])
    wallpaper = None
    if "animated" in a:
        with open(os.path.join(folder, a["animated"], "manifest.json")) as f:
            still = json.load(f)["still"]
        wallpaper = os.path.join(folder, a["animated"], still)
        settings.append({"key": "background.animatedLayers.enable", "value": True, "group": "wallpaper"})
    elif "wallpaper" in a:
        wallpaper = os.path.join(folder, *a["wallpaper"].split("/"))
        settings.append({"key": "background.animatedLayers.enable", "value": False, "group": "wallpaper"})
    if colors["scheme"] != "keep":
        settings.append({"key": "appearance.palette.type", "value": colors["scheme"], "group": "colors"})
    if "accent" in colors:
        settings.append({"key": "appearance.palette.accentColor", "value": colors["accent"], "group": "colors"})
    return {"id": manifest["id"], "name": manifest["name"], "version": manifest["version"],
            "settings": settings, "wallpaper": wallpaper, "colors": colors}


# ---------------------------------------------------------------------------------------
# Zips, make, index

def build_zip(folder, out):
    """Deterministic zip (sorted, fixed dates, stored): the same folder always gives the same bytes."""
    names = []
    for root, _dirs, files in os.walk(folder):
        for f in files:
            names.append(os.path.relpath(os.path.join(root, f), folder).replace(os.sep, "/"))
    names.sort()
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_STORED) as z:
        for n in names:
            info = zipfile.ZipInfo(n, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_STORED
            info.external_attr = 0o644 << 16
            with open(os.path.join(folder, *n.split("/")), "rb") as f:
                z.writestr(info, f.read())


def slugify(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:48] or "theme"


def cmd_make(args):
    with open(args.config) as f:
        config = json.load(f)
    tmp = tempfile.mkdtemp(prefix="theme-make-")
    try:
        settings = {}
        for path in WHITELIST:
            node = config
            for part in path.split("."):
                node = node.get(part) if isinstance(node, dict) else None
            if node is None:
                continue
            try:
                if WHITELIST[path][0] == "image":
                    if isinstance(node, str) and node and os.path.isfile(node) and node.lower().endswith(PICTURES):
                        name = "quick-header" + os.path.splitext(node)[1].lower()
                        shutil.copy(node, os.path.join(tmp, name))
                        node = PACK_PREFIX + name
                    else:
                        continue
                settings[path] = check_value(path, node)
            except PackError as e:
                print(f"skipped: {e}", file=sys.stderr)
        apply_ = {"settings": settings}
        previews = []
        wp = args.wallpaper or (config.get("background") or {}).get("wallpaperPath") or ""
        animated = bool(((config.get("background") or {}).get("animatedLayers") or {}).get("enable"))
        if wp and os.path.isfile(wp) and wp.lower().endswith(PICTURES):
            wdir, wfile = os.path.split(wp)
            sidecar = os.path.join(wdir, os.path.splitext(wfile)[0] + ".animated")
            if animated and os.path.isfile(os.path.join(sidecar, "manifest.json")):
                os.makedirs(os.path.join(tmp, "animated"))
                with open(os.path.join(sidecar, "manifest.json")) as f:
                    am = json.load(f)
                for layer in am.get("layers", []):
                    shutil.copy(os.path.join(sidecar, layer), os.path.join(tmp, "animated", layer))
                shutil.copy(wp, os.path.join(tmp, "animated", "still" + os.path.splitext(wfile)[1].lower()))
                am["still"] = "still" + os.path.splitext(wfile)[1].lower()
                with open(os.path.join(tmp, "animated", "manifest.json"), "w") as f:
                    json.dump(am, f, indent=2)
                apply_["animated"] = "animated"
            elif animated and os.path.isfile(os.path.join(wdir, "manifest.json")):
                os.makedirs(os.path.join(tmp, "animated"))
                with open(os.path.join(wdir, "manifest.json")) as f:
                    am = json.load(f)
                for fname in am.get("layers", []) + [am.get("still", "")]:
                    shutil.copy(os.path.join(wdir, fname), os.path.join(tmp, "animated", fname))
                with open(os.path.join(tmp, "animated", "manifest.json"), "w") as f:
                    json.dump(am, f, indent=2)
                apply_["animated"] = "animated"
            else:
                name = "wallpaper" + os.path.splitext(wfile)[1].lower()
                shutil.copy(wp, os.path.join(tmp, name))
                apply_["wallpaper"] = name
            src = os.path.join(tmp, apply_.get("wallpaper") or "animated/" + json.load(open(os.path.join(tmp, "animated", "manifest.json")))["still"])
            os.makedirs(os.path.join(tmp, "previews"), exist_ok=True)
            pv = os.path.join("previews", "wallpaper" + os.path.splitext(src)[1])
            shutil.copy(src, os.path.join(tmp, pv))
            previews.append(pv.replace(os.sep, "/"))
        palette = (config.get("appearance") or {}).get("palette") or {}
        scheme = palette.get("type", "keep")
        colors = {"mode": args.mode, "scheme": scheme if scheme in SCHEMES else "keep"}
        accent = palette.get("accentColor", "")
        if isinstance(accent, str) and COLOR_RE.match(accent):
            colors["accent"] = accent.lower()
        apply_["colors"] = colors
        manifest = {"format": FORMAT, "id": args.id or slugify(args.name), "name": args.name,
                    "author": args.author, "version": args.version, "description": args.description,
                    "license": args.license, "tags": [t.strip() for t in args.tags.split(",") if t.strip()],
                    "previews": previews, "apply": apply_}
        manifest = {k: v for k, v in manifest.items() if v not in ("", None)}
        with open(os.path.join(tmp, "theme.json"), "w") as f:
            json.dump(manifest, f, indent=2)
        validate(open_folder(tmp))  # never write a pack that would not pass `check`
        build_zip(tmp, args.output)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(json.dumps({"output": os.path.abspath(args.output), "id": manifest["id"], "settings": len(settings)}))


def cmd_check(args):
    manifest = validate(open_pack(args.pack))
    print(f"ok: {manifest['name']} ({manifest['id']} {manifest['version']}), "
          f"{len(manifest['apply']['settings'])} options")


def cmd_install(args):
    print(json.dumps(install_pack(args.pack, args.dest or default_dest(), args.sha256, args.expect_id)))


def cmd_list(args):
    print(json.dumps([describe(f, m) for f, m in installed(args.dest or default_dest())]))


def cmd_remove(args):
    if not ID_RE.match(args.id):
        raise PackError("not a theme id")
    folder = os.path.join(args.dest or default_dest(), args.id)
    if not os.path.isdir(folder):
        raise PackError(f"'{args.id}' is not installed")
    shutil.rmtree(folder)
    print(json.dumps({"removed": args.id}))


def cmd_plan(args):
    if not ID_RE.match(args.id):
        raise PackError("not a theme id")
    folder = os.path.join(args.dest or default_dest(), args.id)
    manifest = validate(open_folder(folder))  # re-validated: the folder may have been edited since
    print(json.dumps(build_plan(folder, manifest)))


def cmd_index(args):
    out = os.path.abspath(args.output)
    base = args.base_url.rstrip("/")
    root = os.path.dirname(out)
    zips = os.path.abspath(args.zips or os.path.join(root, "packs"))
    themes = []
    seen = set()
    for entry in sorted(os.listdir(args.folder)):
        path = os.path.join(args.folder, entry)
        if entry.startswith("."):
            continue
        if os.path.isdir(path):
            manifest = validate(open_folder(path))
            zpath = os.path.join(zips, manifest["id"] + ".zip")
            build_zip(path, zpath)
            source_dir = path
        elif entry.endswith(".zip"):
            manifest = validate(open_zip(path))
            zpath = path
            source_dir = None
        else:
            continue
        if manifest["id"] in seen:
            raise PackError(f"duplicate theme id: {manifest['id']}")
        seen.add(manifest["id"])

        def url(file):
            return base + "/" + os.path.relpath(file, root).replace(os.sep, "/")
        if source_dir is not None:
            prefix = strip_root(open_folder(source_dir).names)
            previews = [url(os.path.join(source_dir, prefix + p)) for p in manifest["previews"]]
        else:
            # previews of a zip are published next to it, extracted by the maintainer
            previews = []
        themes.append({"id": manifest["id"], "name": manifest["name"], "author": manifest["author"],
                       "version": manifest["version"], "description": manifest["description"],
                       "tags": manifest["tags"], "category": manifest["category"], "previews": previews,
                       "download": url(zpath), "sha256": sha256_file(zpath), "size": os.path.getsize(zpath)})
    updated = args.updated or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    index = {"format": 1, "updated": updated, "themes": themes}
    with open(out, "w") as f:
        json.dump(index, f, indent=2)
        f.write("\n")
    print(f"{len(themes)} themes -> {out}")


class Parser(argparse.ArgumentParser):
    def error(self, message):
        self.print_usage(sys.stderr)
        print(message, file=sys.stderr)
        sys.exit(64)


def main():
    p = Parser(description="Theme packs for Project InfinityX")
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("make")
    s.add_argument("--config", required=True)
    s.add_argument("-o", "--output", required=True)
    s.add_argument("--name", required=True)
    s.add_argument("--author", default="Anonymous")
    s.add_argument("--id")
    s.add_argument("--description", default="")
    s.add_argument("--license", default="")
    s.add_argument("--tags", default="")
    s.add_argument("--version", default="1.0")
    s.add_argument("--mode", choices=["dark", "light", "keep"], default="keep")
    s.add_argument("--wallpaper")
    s.set_defaults(fn=cmd_make)
    s = sub.add_parser("check")
    s.add_argument("pack")
    s.set_defaults(fn=cmd_check)
    s = sub.add_parser("install")
    s.add_argument("pack")
    s.add_argument("--dest")
    s.add_argument("--sha256")
    s.add_argument("--expect-id")
    s.set_defaults(fn=cmd_install)
    s = sub.add_parser("list")
    s.add_argument("--dest")
    s.set_defaults(fn=cmd_list)
    s = sub.add_parser("remove")
    s.add_argument("id")
    s.add_argument("--dest")
    s.set_defaults(fn=cmd_remove)
    s = sub.add_parser("plan")
    s.add_argument("id")
    s.add_argument("--dest")
    s.set_defaults(fn=cmd_plan)
    s = sub.add_parser("index")
    s.add_argument("folder")
    s.add_argument("-o", "--output", required=True)
    s.add_argument("--base-url", required=True)
    s.add_argument("--zips")
    s.add_argument("--updated")
    s.set_defaults(fn=cmd_index)
    args = p.parse_args()
    try:
        args.fn(args)
    except PackError as e:
        print(f"invalid: {e}", file=sys.stderr)
        sys.exit(2)
    except (OSError, ValueError) as e:
        print(f"error: {e}", file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    main()
