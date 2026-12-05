#!/usr/bin/env python3
"""Composite the brisk-marmot held-pictures review sheets from per-layer renders made by tools/svg-preview.sh.

usage: review.py RENDER_DIR OUT_DIR [VERSION]

RENDER_DIR holds <name>@<scale>x.png for every source SVG at scales 2, 4 and 8 (README.md beside this
file lists them). Writes, with VERSION (default v1) in each name:
  pairs-VERSION@2x.png, @4x.png  every view (rows: front, front diagonal, side, back diagonal, back) of
                                 the policeman and the guardsman walking back with a held passer-by, in
                                 both frames, beside an ordinary walker in the same coat facing the way
                                 the held passer-by faces
  figures-VERSION@4x.png         every picture alone, per view: the held passer-by in two coats and both
                                 frames, then each man's gripping frames beside his lunging picture
  order-VERSION@4x.png           the two drawing orders for the front and back views, lettered
  alert-VERSION@2x.png, @4x.png  each man's raised-hand alert picture beside his front and front diagonal
                                 pairs (rows: the policeman, the guardsman; columns: alert front, front
                                 pair in both frames, alert front diagonal, front diagonal pair in both frames)
Write into a fresh directory: a delivered picture is never overwritten."""
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ASPHALT = (0x46, 0x46, 0x4F)
SIDEWALK = (0x8B, 0x84, 0x78)
SHADOW = (0, 0, 0, 56)  # Palette.SHADOW, 0.22 alpha
COAT_A = (0x6B, 0x7A, 0x8C)  # Palette.COATS[0]
COAT_B = (0x94, 0x80, 0x6A)  # Palette.COATS[6]
VIEWS = ["front", "front_diagonal", "side", "back_diagonal", "back"]
# Where the held passer-by stands from the man in each east-authored view (screen y grows south): 12 px
# behind him along his heading (the design's TakeSpec.held_offset()), except in the front view, where the
# orchestrator's amendment gives it a sideways part to his near-hand side, (-10, -6.6), still 12 px long.
_D = 12 / math.sqrt(2)
HELD_AT = {"front": (-10.0, -6.6), "front_diagonal": (-_D, -_D), "side": (-12.0, 0.0),
           "back_diagonal": (-_D, _D), "back": (0.0, 12.0)}
LUNGE_HAS_B = {"policeman"}
LUNGE_DIR = {"policeman": "policeman_lunging", "guard": "guard_lunging"}


def load(rdir, name, s):
    return Image.open(rdir / f"{name}@{s}x.png").convert("RGBA")


def tint(img, rgb):
    r, g, b, a = img.split()
    r = r.point(lambda v: v * rgb[0] // 255)
    g = g.point(lambda v: v * rgb[1] // 255)
    b = b.point(lambda v: v * rgb[2] // 255)
    return Image.merge("RGBA", (r, g, b, a))


def stand(canvas, img, x, y, s):
    canvas.alpha_composite(img, (round(x * s - img.width / 2), round(y * s - img.height)))


def shadow(canvas, x, y, rx, ry, s):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse([(x - rx) * s, (y - ry) * s, (x + rx) * s, (y + ry) * s], fill=SHADOW)
    canvas.alpha_composite(layer)


def held_over(view):
    """The figure nearer the viewer (further south) is drawn over; in the side view, where neither is, the man."""
    return HELD_AT[view][1] > 0


# The held passer-by faces against its travel, so the walker it is compared with faces the same way:
# the walker view that looks where the held figure looks, mirrored where that view is east-authored.
FACING = {"front": ("back", False), "front_diagonal": ("back_diagonal", True), "side": ("side", True),
          "back_diagonal": ("front_diagonal", True), "back": ("front", False)}


def walker(canvas, rdir, s, view, coat, frame, x, y):
    sfx = "_b" if frame == "b" else ""
    wview, flip = FACING[view]
    body = tint(load(rdir, f"walker_{wview}_body{sfx}", s), coat)
    trim = load(rdir, f"walker_{wview}_trim{sfx}", s)
    if flip:
        body, trim = body.transpose(Image.FLIP_LEFT_RIGHT), trim.transpose(Image.FLIP_LEFT_RIGHT)
    shadow(canvas, x, y, 7, 2.5, s)
    stand(canvas, body, x, y, s)
    stand(canvas, trim, x, y, s)


def held(canvas, rdir, s, view, coat, frame, x, y):
    sfx = "_b" if frame == "b" else ""
    stand(canvas, tint(load(rdir, f"held_passer_by_{view}_body{sfx}", s), coat), x, y, s)
    stand(canvas, load(rdir, f"held_passer_by_{view}_trim{sfx}", s), x, y, s)


def pair(canvas, rdir, s, man, view, coat, frame, cx, cy, over=None):
    ox, oy = HELD_AT[view]
    mx, my = cx - ox / 2, cy - oy / 2
    hx, hy = cx + ox / 2, cy + oy / 2
    sfx = "_b" if frame == "b" else ""
    man_pic = load(rdir, f"{man}_gripping_{view}{sfx}", s)
    shadow(canvas, hx, hy, 7, 2.5, s)
    shadow(canvas, mx, my, 9, 3, s)
    over = held_over(view) if over is None else over
    if not over:
        held(canvas, rdir, s, view, coat, frame, hx, hy)
    stand(canvas, man_pic, mx, my, s)
    if over:
        held(canvas, rdir, s, view, coat, frame, hx, hy)


def panel(w, h, s):
    return Image.new("RGBA", (w * s, h * s), SIDEWALK + (255,))


def pairs_sheet(rdir, s):
    pw, ph, gap = 64, 76, 3
    cols = [("walker", COAT_A, "a"), ("policeman", COAT_A, "a"), ("policeman", COAT_A, "b"),
            ("walker", COAT_B, "a"), ("guard", COAT_B, "a"), ("guard", COAT_B, "b")]
    out = Image.new("RGBA", (len(cols) * (pw + gap) * s - gap * s, len(VIEWS) * (ph + gap) * s - gap * s),
                    (40, 40, 44, 255))
    for j, view in enumerate(VIEWS):
        for i, (who, coat, frame) in enumerate(cols):
            c = panel(pw, ph, s)
            if who == "walker":
                walker(c, rdir, s, view, coat, frame, pw / 2, ph - 18)
            else:
                pair(c, rdir, s, who, view, coat, frame, pw / 2, ph - 18)
            out.alpha_composite(c, (i * (pw + gap) * s, j * (ph + gap) * s))
    return out


def figures_sheet(rdir, s):
    cw, ch, gap = 40, 50, 2
    cells = []
    for view in VIEWS:
        row = [("held", COAT_A, "a"), ("held", COAT_A, "b"), ("held", COAT_B, "a"), ("held", COAT_B, "b"),
               ("policeman_lunging", None, "a"), ("policeman", None, "a"), ("policeman", None, "b"),
               ("guard_lunging", None, "a"), ("guard", None, "a"), ("guard", None, "b")]
        cells.append((view, row))
    out = Image.new("RGBA", (10 * (cw + gap) * s - gap * s, len(VIEWS) * (ch + gap) * s - gap * s),
                    (40, 40, 44, 255))
    for j, (view, row) in enumerate(cells):
        for i, (who, coat, frame) in enumerate(row):
            c = panel(cw, ch, s)
            x, y = cw / 2, ch - 3
            sfx = "_b" if frame == "b" else ""
            if who == "held":
                shadow(c, x, y, 7, 2.5, s)
                held(c, rdir, s, view, coat, frame, x, y)
            elif who.endswith("_lunging"):
                shadow(c, x, y, 9, 3, s)
                stand(c, load(rdir, f"{who}_{view}", s), x, y, s)
            else:
                shadow(c, x, y, 9, 3, s)
                stand(c, load(rdir, f"{who}_gripping_{view}{sfx}", s), x, y, s)
            out.alpha_composite(c, (i * (cw + gap) * s, j * (ch + gap) * s))
    return out


def order_sheet(rdir, s):
    """A and B for the front view, C and D for the back view: the held passer-by under the man, then over him."""
    pw, ph, gap = 64, 76, 3
    cells = [("front", False), ("front", True), ("back", False), ("back", True)]
    out = Image.new("RGBA", (len(cells) * (pw + gap) * s - gap * s, 2 * (ph + gap) * s - gap * s), (40, 40, 44, 255))
    for j, (man, coat) in enumerate([("policeman", COAT_A), ("guard", COAT_B)]):
        for i, (view, over) in enumerate(cells):
            c = panel(pw, ph, s)
            pair(c, rdir, s, man, view, coat, "a", pw / 2, ph - 18, over=over)
            d = ImageDraw.Draw(c)
            d.text((3 * s, 2 * s), "ABCD"[i], fill=(255, 255, 255, 255), font_size=8 * s)
            out.alpha_composite(c, (i * (pw + gap) * s, j * (ph + gap) * s))
    return out


def alert_sheet(rdir, s):
    pw, ph, gap = 64, 76, 3
    alert_dir = {"policeman": "policeman_alert", "guard": "guard_alert"}
    out = Image.new("RGBA", (6 * (pw + gap) * s - gap * s, 2 * (ph + gap) * s - gap * s), (40, 40, 44, 255))
    for j, (man, coat) in enumerate([("policeman", COAT_A), ("guard", COAT_B)]):
        cells = [("alert", "front"), ("a", "front"), ("b", "front"),
                 ("alert", "front_diagonal"), ("a", "front_diagonal"), ("b", "front_diagonal")]
        for i, (what, view) in enumerate(cells):
            c = panel(pw, ph, s)
            if what == "alert":
                shadow(c, pw / 2, ph - 18, 9, 3, s)
                stand(c, load(rdir, f"{alert_dir[man]}_{view}", s), pw / 2, ph - 18, s)
            else:
                pair(c, rdir, s, man, view, coat, what, pw / 2, ph - 18)
            out.alpha_composite(c, (i * (pw + gap) * s, j * (ph + gap) * s))
    return out


def main():
    if len(sys.argv) not in (3, 4) or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        sys.exit(0 if len(sys.argv) == 2 and sys.argv[1] in ("-h", "--help") else 2)
    rdir, odir = Path(sys.argv[1]), Path(sys.argv[2])
    version = sys.argv[3] if len(sys.argv) == 4 else "v1"
    odir.mkdir(parents=True, exist_ok=True)
    for s in (2, 4):
        pairs_sheet(rdir, s).save(odir / f"pairs-{version}@{s}x.png")
    figures_sheet(rdir, 4).save(odir / f"figures-{version}@4x.png")
    order_sheet(rdir, 4).save(odir / f"order-{version}@4x.png")
    for s in (2, 4):
        alert_sheet(rdir, s).save(odir / f"alert-{version}@{s}x.png")


if __name__ == "__main__":
    main()
