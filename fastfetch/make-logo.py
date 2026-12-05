#!/usr/bin/env python3
"""
Draws the infinity mark used as the fastfetch logo (logo.png, transparent background):
a ribbon made of two parallel lines, indigo on the lobes and cyan where the strands cross,
after the Project Infinity X mark. Re-run to regenerate:  python3 make-logo.py
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).with_name("logo.png")
W, H = 1200, 620          # final size
SS = 3                    # supersampling
INDIGO = (72, 70, 168)
BLUE = (64, 110, 205)
CYAN = (96, 214, 240)


def centerline(n=1400):
    """A figure eight with round lobes: two circles opened and joined through the centre."""
    a = W * SS * 0.40      # half width
    pts = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        # Lemniscate of Bernoulli, lobes rounded out a little
        d = 1 + math.sin(t) ** 2
        x = a * math.cos(t) / d
        y = a * 1.18 * math.sin(t) * math.cos(t) / d
        pts.append((W * SS / 2 + x, H * SS / 2 + y))
    return pts


def stroke(mask, pts, width, fill):
    d = ImageDraw.Draw(mask)
    d.line(pts, fill=fill, width=int(width), joint="curve")
    r = width / 2
    for x, y in pts[::2]:  # round the joints of the thick line
        d.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def lerp(a, b, k):
    return tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3))


def main():
    pts = centerline()
    size = (W * SS, H * SS)
    outer, gap, = 0.078 * H * SS * 2, 0.030 * H * SS * 2
    line = 0.026 * H * SS * 2

    # Ribbon = thick stroke minus a thinner one, leaving two parallel lines
    mask = Image.new("L", size, 0)
    stroke(mask, pts, outer, 255)
    stroke(mask, pts, outer - 2 * line, 0)
    # A thin centre line would make three strands; the mark has two, so stop here.

    # Colour: indigo at the far ends, cyan through the crossing
    grad = Image.new("RGB", size)
    px = grad.load()
    cx = size[0] / 2
    half = W * SS * 0.40
    for x in range(size[0]):
        k = min(1.0, abs(x - cx) / half)          # 0 at the crossing, 1 at the ends
        col = lerp(CYAN, BLUE, min(1.0, k / 0.55)) if k < 0.55 else lerp(BLUE, INDIGO, (k - 0.55) / 0.45)
        for y in range(size[1]):
            px[x, y] = col

    img = Image.new("RGBA", size, (0, 0, 0, 0))
    img.paste(grad, (0, 0), mask)
    img = img.resize((W, H), Image.LANCZOS)

    # Soft glow behind the mark, as on the original artwork
    glow = img.filter(ImageFilter.GaussianBlur(18))
    alpha = glow.getchannel("A").point(lambda v: int(v * 0.35))
    glow.putalpha(alpha)
    out = Image.alpha_composite(glow, img)
    out.save(OUT)
    print(f"{OUT} {out.size}")
    write_text_logo(img)


def write_text_logo(img, cols=40):
    """logo.txt: the same mark in braille, for terminals without image support.
    $1 indigo, $2 blue, $3 cyan are fastfetch colour placeholders (see config-ascii.jsonc)."""
    dots_w = cols * 2
    dots_h = round(dots_w * img.height / img.width / 4) * 4
    small = img.getchannel("A").resize((dots_w, dots_h), Image.LANCZOS)
    px = small.load()
    bits = [[0x01, 0x08], [0x02, 0x10], [0x04, 0x20], [0x40, 0x80]]  # braille dot numbering
    lines = []
    for row in range(dots_h // 4):
        line, last = "", None
        for col in range(cols):
            code = 0
            for dy in range(4):
                for dx in range(2):
                    if px[col * 2 + dx, row * 4 + dy] > 70:
                        code |= bits[dy][dx]
            k = abs(col + 0.5 - cols / 2) / (cols / 2)   # 0 at the crossing, 1 at the ends
            colour = "$3" if k < 0.28 else "$2" if k < 0.62 else "$1"
            if code and colour != last:
                line += colour
                last = colour
            line += chr(0x2800 + code) if code else " "
        lines.append(line.rstrip())
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    OUT.with_name("logo.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"logo.txt {cols}x{len(lines)}")


if __name__ == "__main__":
    main()
