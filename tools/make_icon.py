"""Draws mod/icon.png, the mod's 64x64 icon: a map sheet with a square grid
and an arrow out of its corner (export). Our own drawing, no Wonderdraft art.

    python tools/make_icon.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 64
SCALE = 4  # drawn large, then scaled down for smooth edges
OUT = Path(__file__).resolve().parent.parent / "mod" / "icon.png"

PAPER = (233, 218, 186, 255)
EDGE = (92, 70, 48, 255)
GRID = (92, 70, 48, 150)
ARROW = (46, 125, 120, 255)


def main():
    s = SCALE
    img = Image.new("RGBA", (SIZE * s, SIZE * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # The sheet, with three by three grid cells.
    x0, y0, x1, y1 = 6 * s, 10 * s, 48 * s, 52 * s
    d.rounded_rectangle((x0, y0, x1, y1), radius=4 * s, fill=PAPER, outline=EDGE, width=3 * s)
    cell = (x1 - x0) / 3
    for k in (1, 2):
        d.line((x0 + k * cell, y0 + 2 * s, x0 + k * cell, y1 - 2 * s), fill=GRID, width=2 * s)
        d.line((x0 + 2 * s, y0 + k * cell, x1 - 2 * s, y0 + k * cell), fill=GRID, width=2 * s)
    # The arrow, out of the top-right corner.
    w = 6 * s
    d.line((34 * s, 26 * s, 56 * s, 6 * s), fill=ARROW, width=w)
    d.polygon([(58 * s, 4 * s), (40 * s, 6 * s), (56 * s, 22 * s)], fill=ARROW)
    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    img.save(OUT, optimize=True)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
