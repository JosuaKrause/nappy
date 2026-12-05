#!/usr/bin/env python3
"""Composite the brisk-marmot first picture from per-layer renders made by tools/svg-preview.sh.

usage: composite.py RENDER_DIR OUT_DIR

RENDER_DIR holds <name>@<scale>x.png for every source SVG at scales 2, 4 and 8. Writes
first-picture-v1@2x.png and @4x.png, painter-order-v1@4x.png and figure-v1@8x.png."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ASPHALT = (0x46, 0x46, 0x4F)
SIDEWALK = (0x8B, 0x84, 0x78)
SHADOW = (0, 0, 0, 56)  # Palette.SHADOW, 0.22 alpha
COAT_A = (0x6B, 0x7A, 0x8C)  # Palette.COATS[0]
COAT_B = (0x94, 0x80, 0x6A)  # Palette.COATS[6]
W, H, ROAD, FEET = 220, 92, 40, 82

def load(rdir, name, s):
    return Image.open(rdir / f"{name}@{s}x.png").convert("RGBA")

def tint(img, rgb):
    r, g, b, a = img.split()
    r = r.point(lambda v: v * rgb[0] // 255)
    g = g.point(lambda v: v * rgb[1] // 255)
    b = b.point(lambda v: v * rgb[2] // 255)
    return Image.merge("RGBA", (r, g, b, a))

def stand(canvas, img, x, y, s, flip=False):
    if flip:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    canvas.alpha_composite(img, (round(x * s - img.width / 2), round(y * s - img.height)))

def shadow(canvas, x, y, rx, ry, s):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse([(x - rx) * s, (y - ry) * s, (x + rx) * s, (y + ry) * s], fill=SHADOW)
    canvas.alpha_composite(layer)

def scene(rdir, s, man, coat, frame, held_over=True):
    c = Image.new("RGBA", (W * s, H * s), SIDEWALK + (255,))
    ImageDraw.Draw(c).rectangle([0, 0, W * s, ROAD * s], fill=ASPHALT + (255,))
    # The van in the lane beside the sidewalk, side view as authored (west-facing); its open side door
    # (x 26 to 41 of its 50 px canvas) is where the man is walking.
    vx = 160
    shadow(c, vx, ROAD + 1, 25, 4, s)
    stand(c, load(rdir, "unmarked_van", s), vx, ROAD + 2, s)
    stand(c, load(rdir, "unmarked_van_wheels", s), vx, ROAD + 2, s)
    suffix = "_b" if frame == "b" else ""
    # An ordinary walker in the same coat, walking east, for comparison.
    wx = 40
    shadow(c, wx, FEET, 7, 2.5, s)
    stand(c, tint(load(rdir, f"walker_side_body{suffix}", s), coat), wx, FEET, s)
    stand(c, load(rdir, f"walker_side_trim{suffix}", s), wx, FEET, s)
    # The man walking back east to the door, the held passer-by 12 px behind him (TakeSpec.held_offset()).
    mx = 132
    hx = mx - 12
    man_pic = load(rdir, man + (suffix if man == "policeman_lunging_side" else ""), s)
    held_body = tint(load(rdir, f"held_passer_by_side_body{suffix}", s), coat)
    held_trim = load(rdir, f"held_passer_by_side_trim{suffix}", s)
    shadow(c, hx, FEET, 7, 2.5, s)
    shadow(c, mx, FEET, 9, 3, s)
    if not held_over:
        stand(c, held_body, hx, FEET, s)
        stand(c, held_trim, hx, FEET, s)
    stand(c, man_pic, mx, FEET, s)
    if held_over:
        stand(c, held_body, hx, FEET, s)
        stand(c, held_trim, hx, FEET, s)
    return c

def sheet(rdir, s, panels, gap=4):
    w = max(len(row) for row in panels) * (W * s + gap * s) - gap * s
    h = len(panels) * (H * s + gap * s) - gap * s
    out = Image.new("RGBA", (w, h), (40, 40, 44, 255))
    for j, row in enumerate(panels):
        for i, args in enumerate(row):
            out.alpha_composite(scene(rdir, s, *args), (i * (W * s + gap * s), j * (H * s + gap * s)))
    return out

def figures(rdir, s):
    """The figure alone, close: per coat, a walker, the held passer-by and its scrabbling frame."""
    cw, ch = 26, 42
    cells = [("walker", COAT_A, ""), ("held_passer_by", COAT_A, ""), ("held_passer_by", COAT_A, "_b"),
             ("walker", COAT_B, ""), ("held_passer_by", COAT_B, ""), ("held_passer_by", COAT_B, "_b")]
    out = Image.new("RGBA", (cw * len(cells) * s, ch * s), SIDEWALK + (255,))
    for i, (who, coat, sfx) in enumerate(cells):
        x = cw * i + cw / 2
        shadow(out, x, ch - 2, 7, 2.5, s)
        stand(out, tint(load(rdir, f"{who}_side_body{sfx}", s), coat), x, ch - 2, s)
        stand(out, load(rdir, f"{who}_side_trim{sfx}", s), x, ch - 2, s)
    return out

def main():
    if len(sys.argv) != 3 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        sys.exit(0 if len(sys.argv) == 2 else 2)
    rdir, odir = Path(sys.argv[1]), Path(sys.argv[2])
    odir.mkdir(parents=True, exist_ok=True)
    rows = [
        [("policeman_lunging_side", COAT_A, "a"), ("policeman_lunging_side", COAT_A, "b")],
        [("guard_lunging_side", COAT_B, "a"), ("guard_lunging_side", COAT_B, "b")],
    ]
    for s in (2, 4):
        sheet(rdir, s, rows).save(odir / f"first-picture-v1@{s}x.png")
    order = [[("policeman_lunging_side", COAT_A, "a", True), ("policeman_lunging_side", COAT_A, "a", False)],
             [("guard_lunging_side", COAT_B, "a", True), ("guard_lunging_side", COAT_B, "a", False)]]
    sheet(rdir, 4, order).save(odir / "painter-order-v1@4x.png")
    figures(rdir, 8).save(odir / "figure-v1@8x.png")

if __name__ == "__main__":
    main()
