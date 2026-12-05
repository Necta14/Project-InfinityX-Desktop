#!/usr/bin/env python3
"""
Generates a subject mask for the iOS 26-style depth effect on the lock screen.

Usage: depth-mask.py <wallpaper> <mask_out.png> <source_marker_out> [model]
- The mask is a PNG whose alpha channel is the subject (wallpaper's aspect ratio).
- <source_marker_out> receives the wallpaper path once the mask is ready, so the shell
  knows which wallpaper the mask belongs to, and on a second line how much of the lock
  clock area the subject covers ("<top> <center>", 0..1), so the shell can skip the effect
  when the subject would hide the clock (like iOS does).
Needs `rembg` in the illogical-impulse virtualenv (~/.local/state/quickshell/.venv):
  uv pip install --python ~/.local/state/quickshell/.venv/bin/python "rembg[cpu]"
Exit codes: 0 ok, 2 bad arguments, 3 rembg missing, 4 processing error.
"""
import fcntl
import os
import sys
from pathlib import Path


def coverage(alpha, top: float, bottom: float) -> float:
    """Share of the clock area (middle 20% of the width, given height band) covered by the subject."""
    w, h = alpha.size
    region = alpha.crop((int(w * 0.4), int(h * top), int(w * 0.6), int(h * bottom)))
    hist = region.histogram()
    total = sum(hist) or 1
    return sum(hist[129:]) / total


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__, file=sys.stderr)
        return 2
    wallpaper, mask_out, marker_out = map(Path, sys.argv[1:4])
    model = sys.argv[4] if len(sys.argv) > 4 else "u2netp"
    if not wallpaper.is_file():
        print(f"[depth-mask] Wallpaper not found: {wallpaper}", file=sys.stderr)
        return 2

    try:
        from PIL import Image
        from rembg import new_session, remove
    except ImportError:
        print("[depth-mask] rembg is not installed in the ii virtualenv", file=sys.stderr)
        return 3

    mask_out.parent.mkdir(parents=True, exist_ok=True)
    lock_path = mask_out.with_suffix(".lock")
    with open(lock_path, "w") as lock:
        # Several monitors may ask at once; only one does the work
        fcntl.flock(lock, fcntl.LOCK_EX)
        lines = marker_out.read_text().splitlines() if marker_out.exists() else []
        if mask_out.exists() and lines[:1] == [str(wallpaper)] and lines[2:3] == [model]:
            return 0
        try:
            img = Image.open(wallpaper).convert("RGB")
            # Work at a moderate size: plenty for a screen-sized mask, cheap on CPU
            img.thumbnail((1920, 1920))
            session = new_session(model)
            mask = remove(img, session=session, only_mask=True, post_process_mask=True)
            tmp = mask_out.with_name(mask_out.stem + ".tmp.png")
            # The shell uses the alpha channel as the mask (OpacityMask)
            alpha = mask.convert("L")
            Image.merge("LA", (alpha, alpha)).save(tmp)
            os.replace(tmp, mask_out)
            marker_out.write_text(f"{wallpaper}\n{coverage(alpha, 0.12, 0.5):.3f} {coverage(alpha, 0.3, 0.7):.3f}\n{model}\n")
        except Exception as e:  # noqa: BLE001 - report any failure to the shell log
            print(f"[depth-mask] Failed: {e}", file=sys.stderr)
            return 4
    return 0


if __name__ == "__main__":
    sys.exit(main())
