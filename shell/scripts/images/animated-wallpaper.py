#!/usr/bin/env python3
"""
Animated wallpaper packs for Project InfinityX (see docs/animated-wallpapers.md).

A pack is a folder or .zip with a manifest.json, the wallpaper as a still picture and one or
two "level" pictures; the shell redraws the levels from back to front and lets each drift
(modules/ii/background/LayeredWallpaper.qml).

  animated-wallpaper.py make <picture> -o pack.zip [--name N] [--author A] [--license L] [--id ID]
        Build a pack from a flat, layered picture (a few solid tones stacked like contour levels).
        --dir <folder> writes the pack as a folder instead; --sidecar writes
        <picture without extension>.animated/ next to the picture (no copy of the still).
  animated-wallpaper.py check <pack.zip | folder>     Validate a pack and say what is wrong.
  animated-wallpaper.py install <pack.zip> [--dest D] Validate and unpack; prints the pack as JSON.
  animated-wallpaper.py list [--dest D]               Installed packs, as JSON.
  animated-wallpaper.py remove <id> [--dest D]        Delete an installed pack.

`make` needs numpy and Pillow; the other commands only need Python.
Exit status: 0 ok, 2 not a usable picture/pack, 64 wrong usage.
"""
import argparse
import json
import os
import re
import shutil
import struct
import sys
import tempfile
import zipfile

FORMAT = 1
MAX_LEVELS = 7          # background + 6 levels
MIN_COVERAGE = 0.97     # share of pixels the solid tones must cover (the rest is edge smoothing)
MIN_SHARE = 0.01        # a tone must cover at least this much to count as a level
MASK_HEIGHT = 1440      # level pictures are stored at this height; the shader keeps edges crisp
MAX_UNPACKED = 96 * 1024 * 1024
ID_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,47}$")
COLOR_RE = re.compile(r"^#[0-9a-fA-F]{6}$")
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")


class PackError(Exception):
    pass


def default_dest():
    data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return os.path.join(data, "infinityx", "animated-wallpapers")


def slugify(text):
    slug = re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:48]
    return slug or "pack"


# ---------------------------------------------------------------------------------------
# make: split a flat picture into levels

def split_levels(src):
    """Returns (level pictures as PIL "L" images, tones back to front as (r, g, b), (width, height))."""
    import numpy as np
    from PIL import Image

    im = Image.open(src).convert("RGB")
    a = np.asarray(im)
    h, w, _ = a.shape

    # Solid tones: the most frequent exact colours
    packed = (a[..., 0].astype(np.uint32) << 16) | (a[..., 1].astype(np.uint32) << 8) | a[..., 2]
    values, counts = np.unique(packed, return_counts=True)
    order = np.argsort(-counts)
    total = counts.sum()
    tones = [int(values[i]) for i in order[:MAX_LEVELS] if counts[i] / total >= MIN_SHARE]
    covered = sum(counts[i] for i in order[:MAX_LEVELS] if counts[i] / total >= MIN_SHARE) / total
    if len(tones) < 3 or covered < MIN_COVERAGE:
        raise PackError(f"not a flat layered picture: {len(tones)} solid tones cover {covered:.1%} of it "
                        f"(needs 3 to {MAX_LEVELS} solid tones covering at least {MIN_COVERAGE:.0%})")

    rgb = np.array([[(t >> 16) & 255, (t >> 8) & 255, t & 255] for t in tones], dtype=np.int32)
    lum = rgb @ np.array([299, 587, 114])
    # Back to front: the tone that owns most of the picture's border is the background side
    border = np.concatenate([packed[0], packed[-1], packed[:, 0], packed[:, -1]])
    border_lum = np.mean([lum[tones.index(int(v))] for v in border[:: max(1, len(border) // 2000)] if int(v) in tones] or [lum.min()])
    darker_is_back = abs(border_lum - lum.min()) <= abs(border_lum - lum.max())
    rgb = rgb[np.argsort(lum if darker_is_back else -lum)]

    # Level of every pixel. Only pixels well inside an area of one solid tone are certain.
    # Edge smoothing blends two tones, and on an even tonal ramp such a blend can be exactly
    # the tone in between: around a shape that sits two levels above its surroundings that
    # would leave a hairline ring of the middle level. So the outermost pixels of every area
    # are set aside as well and, like the blended ones, take the level of a certain neighbour.
    def inner(hit, radius=2):
        keep = hit.copy()
        for r in range(1, radius + 1):
            keep[r:, :] &= hit[:-r, :]
            keep[:-r, :] &= hit[r:, :]
            keep[:, r:] &= hit[:, :-r]
            keep[:, :-r] &= hit[:, r:]
        return keep

    index = np.zeros((h, w), dtype=np.uint8)
    certain = np.zeros((h, w), dtype=bool)
    for level, tone in enumerate(rgb):
        hit = inner(packed == ((int(tone[0]) << 16) | (int(tone[1]) << 8) | int(tone[2])))
        index[hit] = level
        certain |= hit
    for _ in range(16):
        if certain.all():
            break
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            src_ok = np.zeros_like(certain)
            src_val = np.zeros_like(index)
            ys, yd = (slice(dy, None), slice(None, h - dy)) if dy >= 0 else (slice(None, h + dy), slice(-dy, None))
            xs, xd = (slice(dx, None), slice(None, w - dx)) if dx >= 0 else (slice(None, w + dx), slice(-dx, None))
            src_ok[yd, xd] = certain[ys, xs]
            src_val[yd, xd] = index[ys, xs]
            take = ~certain & src_ok
            index[take] = src_val[take]
            certain |= take
    if not certain.all():  # anything still unresolved: nearest tone
        rest = a[~certain].astype(np.int32)
        index[~certain] = ((rest[:, None, :] - rgb[None, :, :]) ** 2).sum(axis=2).argmin(axis=1)

    size = (round(w * MASK_HEIGHT / h), MASK_HEIGHT) if h > MASK_HEIGHT else (w, h)

    # Hidden parts are worked out on a smaller copy (they are only ever seen as thin strips)
    small_step = max(1, round(h / 1080))
    small_index = index[::small_step, ::small_step]

    def nearest_known(known):
        """For every pixel, the level of the nearest pixel where `known` is true (jump flooding)."""
        sh, sw = known.shape
        yy, xx = np.mgrid[0:sh, 0:sw].astype(np.int32)
        far = np.int32(1 << 20)
        seed_y = np.where(known, yy, far)
        seed_x = np.where(known, xx, far)
        dist = np.where(known, 0, np.iinfo(np.int64).max // 4).astype(np.int64)
        step = 1
        while step * 2 < max(sh, sw):
            step *= 2
        while step >= 1:
            for dy in (-step, 0, step):
                for dx in (-step, 0, step):
                    if dy == 0 and dx == 0:
                        continue
                    # this pixel looks at its neighbour (y + dy, x + dx)
                    y0, y1 = max(0, -dy), min(sh, sh - dy)
                    x0, x1 = max(0, -dx), min(sw, sw - dx)
                    if y0 >= y1 or x0 >= x1:
                        continue
                    cy = seed_y[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
                    cx = seed_x[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
                    d = (cy.astype(np.int64) - yy[y0:y1, x0:x1]) ** 2 + (cx.astype(np.int64) - xx[y0:y1, x0:x1]) ** 2
                    better = (cy < far) & (d < dist[y0:y1, x0:x1])
                    if better.any():
                        seed_y[y0:y1, x0:x1] = np.where(better, cy, seed_y[y0:y1, x0:x1])
                        seed_x[y0:y1, x0:x1] = np.where(better, cx, seed_x[y0:y1, x0:x1])
                        dist[y0:y1, x0:x1] = np.where(better, d, dist[y0:y1, x0:x1])
            step //= 2
        return small_index[np.clip(seed_y, 0, sh - 1), np.clip(seed_x, 0, sw - 1)]

    def mask(level):
        """Where level `level` lies, with the higher levels lifted off the picture.
        What is under a higher shape is unknown, so each hidden pixel takes the level of the
        nearest visible pixel: the contours of the lower levels simply continue under the
        shape. (Reusing the shape's own outline for the levels below it would show as a
        ghost rim as soon as the layers move apart.)"""
        if level >= len(rgb):
            return Image.new("L", size, 0)
        known = index <= level
        if known.all():
            lifted = index
        else:
            under = nearest_known(small_index <= level)
            under = np.repeat(np.repeat(under, small_step, axis=0), small_step, axis=1)[:h, :w]
            lifted = np.where(known, index, under)
        return Image.fromarray(((lifted == level) * 255).astype(np.uint8), "L").resize(size, Image.LANCZOS)

    return [mask(level) for level in range(1, MAX_LEVELS)], [tuple(int(c) for c in tone) for tone in rgb], (w, h)


def write_pack_folder(src, out_dir, name, author, license_text, pack_id, still_ref=None):
    """Writes manifest.json and the level pictures into out_dir. With still_ref the pack points at
    an existing picture (sidecar packs); otherwise the picture is copied in as the still."""
    from PIL import Image

    masks, tones, (w, h) = split_levels(src)
    os.makedirs(out_dir, exist_ok=True)
    layers = ["layers-a.png"]
    Image.merge("RGB", masks[0:3]).save(os.path.join(out_dir, "layers-a.png"))
    if len(tones) > 4:
        Image.merge("RGB", masks[3:6]).save(os.path.join(out_dir, "layers-b.png"))
        layers.append("layers-b.png")
    if still_ref is None:
        ext = os.path.splitext(src)[1].lower() or ".png"
        still_ref = "still" + ext
        shutil.copyfile(src, os.path.join(out_dir, still_ref))
    manifest = {
        "format": FORMAT,
        "id": pack_id,
        "name": name,
        "author": author,
        "license": license_text,
        "type": "layers",
        "still": still_ref,
        "layers": layers,
        "colors": ["#%02x%02x%02x" % tone for tone in tones],
        "motion": {"speed": 1.0, "amount": 1.0},
    }
    tmp = os.path.join(out_dir, "manifest.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, os.path.join(out_dir, "manifest.json"))  # written last: marks the pack complete
    return manifest


def cmd_make(args):
    name = args.name or os.path.splitext(os.path.basename(args.picture))[0]
    pack_id = args.id or slugify(name)
    if not ID_RE.match(pack_id):
        raise PackError(f"id {pack_id!r}: use lowercase letters, digits and dashes (at most 48)")
    if args.sidecar:
        out_dir = os.path.splitext(args.picture)[0] + ".animated"
        write_pack_folder(args.picture, out_dir, name, args.author, args.license, pack_id,
                          still_ref="../" + os.path.basename(args.picture))
        print(out_dir)
    elif args.dir:
        write_pack_folder(args.picture, args.dir, name, args.author, args.license, pack_id)
        print(args.dir)
    else:
        out = args.output or (pack_id + ".zip")
        with tempfile.TemporaryDirectory() as tmp:
            manifest = write_pack_folder(args.picture, tmp, name, args.author, args.license, pack_id)
            with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
                for fname in ["manifest.json", manifest["still"], *manifest["layers"]]:
                    z.write(os.path.join(tmp, fname), fname)
        print(out)
    return 0


# ---------------------------------------------------------------------------------------
# check / install / list / remove

def png_size(data):
    if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
        return None
    return struct.unpack(">II", data[16:24])


def validate_manifest(manifest, sidecar_ok=False):
    """Checks the manifest and returns the list of files the pack must contain."""
    if not isinstance(manifest, dict):
        raise PackError("manifest.json must be a JSON object")
    if manifest.get("format") != FORMAT:
        raise PackError(f"format must be {FORMAT} (this shell does not know format {manifest.get('format')!r})")
    if manifest.get("type") != "layers":
        raise PackError('type must be "layers"')
    name = manifest.get("name")
    if not isinstance(name, str) or not 1 <= len(name.strip()) <= 80:
        raise PackError("name must be a text of 1 to 80 characters")
    pack_id = manifest.get("id", slugify(name))
    if not isinstance(pack_id, str) or not ID_RE.match(pack_id):
        raise PackError("id must be lowercase letters, digits and dashes (at most 48)")
    colors = manifest.get("colors")
    if not isinstance(colors, list) or not 2 <= len(colors) <= MAX_LEVELS or not all(isinstance(c, str) and COLOR_RE.match(c) for c in colors):
        raise PackError(f"colors must be 2 to {MAX_LEVELS} colours like \"#1d191e\", from back to front")
    layers = manifest.get("layers")
    if not isinstance(layers, list) or not 1 <= len(layers) <= 2 or not all(isinstance(n, str) and NAME_RE.match(n) and n.lower().endswith(".png") for n in layers):
        raise PackError("layers must name one or two .png files that sit next to manifest.json")
    if len(colors) - 1 > 3 * len(layers):
        raise PackError(f"{len(colors)} colours need {len(colors) - 1} levels, but {len(layers)} level picture(s) hold only {3 * len(layers)}")
    still = manifest.get("still")
    still_inside = isinstance(still, str) and NAME_RE.match(still) and still.lower().endswith((".png", ".jpg", ".jpeg", ".webp"))
    still_sidecar = sidecar_ok and isinstance(still, str) and still.startswith("../") and NAME_RE.match(still[3:])
    if not (still_inside or still_sidecar):
        raise PackError("still must name a .png, .jpg or .webp picture that sits next to manifest.json")
    for key in ("author", "license"):
        if key in manifest and not isinstance(manifest[key], str):
            raise PackError(f"{key} must be text")
    motion = manifest.get("motion", {})
    if not isinstance(motion, dict):
        raise PackError("motion must be an object")
    for key in ("speed", "amount"):
        value = motion.get(key, 1.0)
        if not isinstance(value, (int, float)) or isinstance(value, bool) or not 0.1 <= value <= 4:
            raise PackError(f"motion.{key} must be a number from 0.1 to 4")
    preview = manifest.get("preview")
    if preview is not None and not (isinstance(preview, str) and NAME_RE.match(preview) and preview.lower().endswith((".png", ".jpg", ".jpeg", ".webp"))):
        raise PackError("preview must name a picture that sits next to manifest.json")
    files = list(layers) + ([still] if still_inside else []) + ([preview] if preview else [])
    return pack_id, files


def check_level_pictures(read, layers):
    sizes = []
    for fname in layers:
        size = png_size(read(fname, 32))
        if size is None:
            raise PackError(f"{fname} is not a PNG picture")
        if not (64 <= size[0] <= 8192 and 64 <= size[1] <= 8192):
            raise PackError(f"{fname} is {size[0]}x{size[1]}; level pictures must be 64 to 8192 pixels on each side")
        sizes.append(size)
    if len(set(sizes)) > 1:
        raise PackError("the level pictures must all have the same size")


def read_zip_pack(path):
    """Opens a pack .zip and returns (zip, prefix, manifest, id, files). Files may sit at the root
    of the archive or all inside one folder."""
    try:
        z = zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError) as e:
        raise PackError(f"cannot open the archive: {e}")
    infos = [i for i in z.infolist() if not i.is_dir()]
    if len(infos) > 32:
        raise PackError("too many files in the archive (a pack has a handful)")
    if sum(i.file_size for i in infos) > MAX_UNPACKED:
        raise PackError("the archive unpacks to more than 96 MB")
    names = [i.filename for i in infos]
    for n in names:
        if n.startswith("/") or "\\" in n or ".." in n.split("/"):
            raise PackError(f"unsafe path in the archive: {n!r}")
    manifests = [n for n in names if n == "manifest.json" or (n.count("/") == 1 and n.endswith("/manifest.json"))]
    if len(manifests) != 1:
        raise PackError("the archive must hold exactly one manifest.json, at its root or inside a single folder")
    prefix = manifests[0][:-len("manifest.json")]
    try:
        manifest = json.loads(z.read(manifests[0]).decode("utf-8"))
    except (ValueError, UnicodeDecodeError) as e:
        raise PackError(f"manifest.json is not valid JSON: {e}")
    pack_id, files = validate_manifest(manifest)
    for fname in files:
        if prefix + fname not in names:
            raise PackError(f"{fname} is named in manifest.json but missing from the archive")
    check_level_pictures(lambda fname, n: z.open(prefix + fname).read(n), manifest["layers"])
    return z, prefix, manifest, pack_id, files


def read_folder_pack(folder, sidecar_ok=True):
    try:
        with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as f:
            manifest = json.load(f)
    except OSError as e:
        raise PackError(f"cannot read manifest.json: {e}")
    except ValueError as e:
        raise PackError(f"manifest.json is not valid JSON: {e}")
    pack_id, files = validate_manifest(manifest, sidecar_ok=sidecar_ok)
    for fname in files:
        if not os.path.isfile(os.path.join(folder, fname)):
            raise PackError(f"{fname} is named in manifest.json but missing")

    def read(fname, n):
        with open(os.path.join(folder, fname), "rb") as f:
            return f.read(n)
    check_level_pictures(read, manifest["layers"])
    return manifest, pack_id, files


def describe(folder, manifest, pack_id):
    return {
        "id": pack_id,
        "name": manifest["name"],
        "author": manifest.get("author", ""),
        "license": manifest.get("license", ""),
        "dir": folder,
        "still": os.path.normpath(os.path.join(folder, manifest["still"])),
        "preview": os.path.join(folder, manifest.get("preview") or manifest["still"]),
        "levels": len(manifest["colors"]),
    }


def cmd_check(args):
    if os.path.isdir(args.pack):
        manifest, pack_id, _ = read_folder_pack(args.pack)
    else:
        _, _, manifest, pack_id, _ = read_zip_pack(args.pack)
    print(f"ok: {manifest['name']} ({pack_id}), {len(manifest['colors'])} tones")
    return 0


def cmd_install(args):
    z, prefix, manifest, pack_id, files = read_zip_pack(args.zip)
    dest = args.dest or default_dest()
    os.makedirs(dest, exist_ok=True)
    target = os.path.join(dest, pack_id)
    staging = tempfile.mkdtemp(prefix=".incoming-", dir=dest)
    try:
        for fname in ["manifest.json", *files]:
            with z.open(prefix + fname) as src, open(os.path.join(staging, fname), "wb") as dst:
                shutil.copyfileobj(src, dst)
        manifest["id"] = pack_id
        with open(os.path.join(staging, "manifest.json"), "w", encoding="utf-8") as f:
            json.dump(manifest, f, indent=2, ensure_ascii=False)
        if os.path.isdir(target):  # same id: this is an update of that pack
            shutil.rmtree(target)
        os.replace(staging, target)
    except BaseException:
        shutil.rmtree(staging, ignore_errors=True)
        raise
    print(json.dumps(describe(target, manifest, pack_id), ensure_ascii=False))
    return 0


def cmd_list(args):
    dest = args.dest or default_dest()
    packs = []
    if os.path.isdir(dest):
        for entry in sorted(os.listdir(dest)):
            folder = os.path.join(dest, entry)
            if entry.startswith(".") or not os.path.isdir(folder):
                continue
            try:
                manifest, pack_id, _ = read_folder_pack(folder, sidecar_ok=False)
            except PackError:
                continue
            packs.append(describe(folder, manifest, pack_id))
    print(json.dumps(packs, ensure_ascii=False))
    return 0


def cmd_remove(args):
    dest = args.dest or default_dest()
    if not ID_RE.match(args.id):
        raise PackError("not a pack id")
    target = os.path.join(dest, args.id)
    if not os.path.isfile(os.path.join(target, "manifest.json")):
        raise PackError(f"no installed pack with the id {args.id!r}")
    shutil.rmtree(target)
    return 0


def main():
    parser = argparse.ArgumentParser(description="Animated wallpaper packs for Project InfinityX")
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("make")
    p.add_argument("picture")
    p.add_argument("-o", "--output")
    p.add_argument("--dir")
    p.add_argument("--sidecar", action="store_true")
    p.add_argument("--name")
    p.add_argument("--author", default="")
    p.add_argument("--license", default="")
    p.add_argument("--id")
    p.set_defaults(func=cmd_make)
    p = sub.add_parser("check")
    p.add_argument("pack")
    p.set_defaults(func=cmd_check)
    p = sub.add_parser("install")
    p.add_argument("zip")
    p.add_argument("--dest")
    p.set_defaults(func=cmd_install)
    p = sub.add_parser("list")
    p.add_argument("--dest")
    p.set_defaults(func=cmd_list)
    p = sub.add_parser("remove")
    p.add_argument("id")
    p.add_argument("--dest")
    p.set_defaults(func=cmd_remove)
    try:
        args = parser.parse_args()
    except SystemExit as e:
        return 64 if e.code not in (0, None) else 0
    try:
        return args.func(args)
    except PackError as e:
        print(str(e), file=sys.stderr)
        return 2
    except OSError as e:
        print(str(e), file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
