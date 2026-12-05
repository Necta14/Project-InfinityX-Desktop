#!/usr/bin/env python3
"""
Builds the "reveal map" for the theme change transition (assets/shaders/theme-reveal.frag):
the new wallpaper first gets the outline of its subject drawn in thin lines, the lines thicken
into strokes that show the new picture, the subject fills in, and the rest floods outwards from
it with an organic edge.

Usage: reveal-map.py <wallpaper> <map_out.png> [model]

The map has the wallpaper's aspect ratio (at most 960 px wide) and stores, per pixel:
  R  time at which the new picture appears there (0..1 of the transition)
  G  time at which the outline line is drawn there (255 = no line)
  B  line strength (0..255)
The subject comes from rembg (same virtualenv and model as the lock screen depth effect); without
rembg, or when no clear subject is found, the strongest edges of the picture stand in for it.
Exit codes: 0 ok, 2 bad arguments, 4 processing error.
"""
import os
import sys
from collections import deque
from pathlib import Path

import numpy as np

MAX_W = 960


def log(msg: str) -> None:
    print(f"[reveal-map] {msg}", file=sys.stderr)


def blur(a, sigma):
    import cv2
    k = int(sigma * 3) * 2 + 1
    return cv2.GaussianBlur(a, (k, k), sigma)


def fbm(h, w, seed=7):
    """Smooth multi-scale noise in 0..1 (blobby flood edge)."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for sigma in (40, 18, 8, 3):
        n = blur(rng.random((h, w)).astype(np.float32), sigma)
        n = (n - n.min()) / max(1e-6, n.max() - n.min())
        out += amp * n
        total += amp
        amp *= 0.55
    return out / total


def subject_mask(img_rgb, model):
    """Subject probability 0..1 from rembg, or None."""
    try:
        from PIL import Image
        from rembg import new_session, remove
    except ImportError:
        log("rembg not installed: falling back to edges")
        return None
    try:
        mask = remove(Image.fromarray(img_rgb), session=new_session(model), only_mask=True, post_process_mask=True)
        return np.asarray(mask.convert("L"), np.float32) / 255.0
    except Exception as e:  # noqa: BLE001
        log(f"rembg failed ({e}): falling back to edges")
        return None


def edge_fallback_mask(gray):
    """No subject: the busiest region (edge density) plays the subject."""
    import cv2
    edges = cv2.Canny(gray, 60, 160).astype(np.float32) / 255.0
    dens = blur(edges, 25)
    thr = np.quantile(dens, 0.82)
    return (dens >= thr).astype(np.float32)


def geodesic_order(line, seeds_time):
    """BFS along the line pixels: time grows with the path length from each piece's top point,
    so every stroke is drawn like a pen moving along it."""
    h, w = line.shape
    dist = np.full((h, w), -1.0, np.float32)
    q = deque()
    for (y, x), t in seeds_time:
        dist[y, x] = t
        q.append((y, x))
    nbrs = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    while q:
        y, x = q.popleft()
        d = dist[y, x] + 1.0
        for dy, dx in nbrs:
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and line[ny, nx] and dist[ny, nx] < 0:
                dist[ny, nx] = d
                q.append((ny, nx))
    return dist


def build(wallpaper: Path, out: Path, model: str) -> None:
    import cv2
    from PIL import Image
    from scipy import ndimage

    img = Image.open(wallpaper).convert("RGB")
    if img.width > MAX_W:
        img = img.resize((MAX_W, round(img.height * MAX_W / img.width)), Image.LANCZOS)
    rgb = np.asarray(img)
    h, w = rgb.shape[:2]
    gray = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)
    diag = float(np.hypot(w, h))

    prob = subject_mask(rgb, model)
    subj = (prob > 0.5) if prob is not None else None
    if subj is None or not (0.01 < subj.mean() < 0.9):
        subj = edge_fallback_mask(gray) > 0.5
    # Tidy: close small gaps, keep the largest pieces
    subj = cv2.morphologyEx(subj.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)) > 0
    lab, n = ndimage.label(subj)
    if n > 1:
        sizes = ndimage.sum(subj, lab, range(1, n + 1))
        keep = [i + 1 for i, s in enumerate(sizes) if s >= max(sizes) * 0.08]
        subj = np.isin(lab, keep)

    # ---- lines: subject outline + the strong lines inside it (hair, folds, faces)
    outline = cv2.morphologyEx(subj.astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8)) > 0
    inner = cv2.Canny(cv2.GaussianBlur(gray, (5, 5), 1.4), 80, 200) > 0
    inner &= cv2.erode(subj.astype(np.uint8), np.ones((7, 7), np.uint8)) > 0
    # drop tiny edge crumbs
    lab, n = ndimage.label(inner, structure=np.ones((3, 3)))
    if n:
        sizes = ndimage.sum(inner, lab, range(1, n + 1))
        inner = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= 25])
    line = outline | inner

    # draw order: each connected stroke starts at its top-most pixel, earlier strokes start
    # earlier (top to bottom), and the pen moves along the stroke
    lab, n = ndimage.label(line, structure=np.ones((3, 3)))
    seeds = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        if sl is None:
            continue
        ys, xs = np.nonzero(lab[sl] == i + 1)
        k = int(np.argmin(ys))
        y0, x0 = ys[k] + sl[0].start, xs[k] + sl[1].start
        seeds.append(((y0, x0), (y0 / h) * diag * 0.35))
    gdist = geodesic_order(line, seeds) if seeds else np.full((h, w), -1.0, np.float32)
    has = gdist >= 0
    if has.any():
        gmax = max(1.0, float(gdist[has].max()))
        g = np.where(has, 0.02 + 0.30 * gdist / gmax, 1.0).astype(np.float32)
    else:
        g = np.ones((h, w), np.float32)

    # ---- fill time
    noise = fbm(h, w)
    # distance to the nearest line pixel, and that pixel's draw time
    if has.any():
        d_line, (iy, ix) = ndimage.distance_transform_edt(~line, return_indices=True)
        g_near = g[iy, ix]
    else:
        d_line = np.full((h, w), diag, np.float32)
        g_near = np.full((h, w), 0.3, np.float32)
    band_w = max(6.0, w / 70.0)
    # strokes thicken after the pen has gone by, in the same order (0.24 .. ~0.48)
    t_band = np.where(d_line <= band_w, 0.24 + 0.55 * (g_near - 0.02) + 0.08 * (d_line / band_w), 1.0)

    d_in = ndimage.distance_transform_edt(subj)  # inside: distance to the outline
    d_in_n = d_in / max(1.0, float(d_in.max()))
    t_inside = 0.40 + 0.14 * d_in_n + 0.05 * noise

    d_out = ndimage.distance_transform_edt(~subj)  # outside: distance to the subject
    d_out_n = d_out / max(1.0, float(d_out.max()))
    t_outside = 0.54 + 0.40 * np.power(d_out_n, 0.85) + 0.10 * (noise - 0.5)

    t = np.where(subj, t_inside, t_outside)
    t = np.minimum(t, t_band)
    t = np.clip(t, 0.0, 0.985)

    strength = blur(line.astype(np.float32), 0.6)
    strength = np.clip(strength / max(1e-6, strength.max()) * 1.6, 0, 1)

    rgba = np.dstack([
        (t * 255).round().astype(np.uint8),
        (np.clip(g, 0, 1) * 255).round().astype(np.uint8),
        (strength * 255).round().astype(np.uint8),
        np.full((h, w), 255, np.uint8),
    ])
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_name(out.stem + ".tmp.png")
    Image.fromarray(rgba, "RGBA").save(tmp)
    os.replace(tmp, out)


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    wallpaper, out = Path(sys.argv[1]), Path(sys.argv[2])
    model = sys.argv[3] if len(sys.argv) > 3 else "u2netp"
    if not wallpaper.is_file():
        log(f"wallpaper not found: {wallpaper}")
        return 2
    # Cached: a map newer than its wallpaper is reused (the picker prepares maps ahead of time)
    if out.exists() and out.stat().st_mtime >= wallpaper.stat().st_mtime:
        return 0
    import fcntl
    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out.with_suffix(".lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)  # several monitors may ask at once; one does the work
        if out.exists() and out.stat().st_mtime >= wallpaper.stat().st_mtime:
            return 0
        try:
            build(wallpaper, out, model)
        except Exception as e:  # noqa: BLE001
            log(f"failed: {e}")
            return 4
    return 0


if __name__ == "__main__":
    sys.exit(main())
