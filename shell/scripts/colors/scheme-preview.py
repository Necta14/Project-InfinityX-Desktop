#!/usr/bin/env python3
"""
Read-only colour preview for the Settings "Colors" page: what each Material scheme type looks like
for a wallpaper or for a seed colour, in dark and light mode. Writes nothing and changes nothing.

  scheme-preview.py [--image PATH] [--seed HEX:TYPE ...]

Prints JSON: {"seed": "#rrggbb" | null, "auto": "scheme-...", "wallpaper": {type: {dark|light: roles}},
              "seeds": {"HEX:TYPE": {dark|light: roles}}}  where roles = {primary, secondary, tertiary}.
Run it with the shell's python venv (it needs materialyoucolor; --image also needs Pillow).
"""
import argparse
import warnings
warnings.filterwarnings("ignore")
import json
import os
import subprocess
import sys

from materialyoucolor.hct import Hct
from materialyoucolor.dynamiccolor.material_dynamic_colors import MaterialDynamicColors as M
from materialyoucolor.utils.color_utils import argb_from_rgb, rgba_from_argb

TYPES = ["scheme-tonal-spot", "scheme-neutral", "scheme-vibrant", "scheme-expressive",
         "scheme-monochrome", "scheme-fruit-salad", "scheme-rainbow", "scheme-content", "scheme-fidelity"]


def scheme_class(name):
    # Same mapping as generate_colors_material.py (unknown types fall back to tonal spot)
    from importlib import import_module
    modules = {
        "scheme-fruit-salad": ("scheme_fruit_salad", "SchemeFruitSalad"),
        "scheme-expressive": ("scheme_expressive", "SchemeExpressive"),
        "scheme-monochrome": ("scheme_monochrome", "SchemeMonochrome"),
        "scheme-rainbow": ("scheme_rainbow", "SchemeRainbow"),
        "scheme-neutral": ("scheme_neutral", "SchemeNeutral"),
        "scheme-fidelity": ("scheme_fidelity", "SchemeFidelity"),
        "scheme-content": ("scheme_content", "SchemeContent"),
        "scheme-vibrant": ("scheme_vibrant", "SchemeVibrant"),
    }
    mod, cls = modules.get(name, ("scheme_tonal_spot", "SchemeTonalSpot"))
    return getattr(import_module(f"materialyoucolor.scheme.{mod}"), cls)


def hexof(hct):
    r, g, b, _ = hct.to_rgba()
    return "#{:02X}{:02X}{:02X}".format(r, g, b)


def roles(seed_argb, type_name):
    out = {}
    Scheme = scheme_class(type_name)
    for mode in ("dark", "light"):
        scheme = Scheme(Hct.from_int(seed_argb), mode == "dark", 0.0)
        out[mode] = {
            "primary": hexof(M.primary.get_hct(scheme)),
            "secondary": hexof(M.secondary.get_hct(scheme)),
            "tertiary": hexof(M.tertiary.get_hct(scheme)),
        }
    return out


def image_seed(path):
    # Same extraction as generate_colors_material.py
    from PIL import Image
    from materialyoucolor.quantize import QuantizeCelebi
    from materialyoucolor.score.score import Score
    image = Image.open(path)
    if image.mode in ("L", "P"):
        image = image.convert("RGB")
    image.thumbnail((128, 128))
    colors = QuantizeCelebi(list(image.convert("RGB").getdata()), 128)
    return Score.score(colors)[0]


def auto_type(path):
    # What the shell's "auto" picks for this picture (scheme_for_image.py)
    helper = os.path.join(os.path.dirname(os.path.abspath(__file__)), "scheme_for_image.py")
    try:
        picked = subprocess.run([sys.executable, helper, path], capture_output=True, text=True, timeout=20).stdout.strip()
    except Exception:
        picked = ""
    return picked if picked in TYPES else "scheme-tonal-spot"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--image")
    parser.add_argument("--seed", action="append", default=[])
    args = parser.parse_args()
    result = {"seed": None, "auto": "scheme-tonal-spot", "wallpaper": {}, "seeds": {}}
    if args.image and os.path.isfile(args.image):
        try:
            seed = image_seed(args.image)
            result["seed"] = "#{:02X}{:02X}{:02X}".format(*rgba_from_argb(seed)[:3])
            result["auto"] = auto_type(args.image)
            for type_name in TYPES:
                result["wallpaper"][type_name] = roles(seed, type_name)
        except Exception as error:
            print(f"scheme-preview: {error}", file=sys.stderr)
    for item in args.seed:
        hexcolor, _, type_name = item.partition(":")
        h = hexcolor.lstrip("#")
        if len(h) != 6:
            continue
        argb = argb_from_rgb(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))
        result["seeds"][item] = roles(argb, type_name)
    print(json.dumps(result))


main()
