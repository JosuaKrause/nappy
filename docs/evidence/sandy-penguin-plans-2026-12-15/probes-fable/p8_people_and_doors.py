"""Probe 8 (round 2, the Fable side's critique of plan-opus.md): the people beside the two doors.

Run:  <repo venv>/bin/python -I p8_people_and_doors.py --tree <scratch export of main> --out <folder>

Each standing figure is measured on its rendered PNG: the whole picture (the box of every pixel
with alpha over 32) and the height of its top above its ground point, the row the game stands it
on (the parents' and the policeman's from their renders' own records, the crowd's walker from
`WalkerFigure.BELOW_THE_GROUND_POINT`).  Then each is stood at two doors on a front of 64 px a
storey: plan-opus.md's (a door of 2.1 m at K = 25 px a metre, 25 by 40 px, in a frame 28 by 42) and
design-fable.md's (an opening 32 by 54 px).  Twice: in the doorway, the ground point on the wall's
foot line (a figure going in at a door), and on the sidewalk, as near as the game lets her body
come to a wall (`Tuning.PLAYER_BODY_RADIUS`, 14 px).  The picture is in the game's pixels and
enlarged four times in hard ones.  Nothing of the kit is drawn: the wall and the doors are flat
rectangles, so the sheet shows sizes and nothing of a style.
"""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

STOREY = 64
BODY_RADIUS = 14
DOORS = (
    ("plan-opus.md: K = 25, opening 25 x 40, frame 28 x 42", 25, 40, 28, 42),
    ("design-fable.md: opening 32 x 54, frame 36 x 56", 32, 54, 36, 56),
)
WALL = (196, 178, 150, 255)
FRAME = (120, 104, 84, 255)
HOLE = (58, 46, 40, 255)
WALK = (176, 176, 170, 255)
LINE = (90, 90, 90, 255)


def opaque(image):
    return image.getchannel("A").point(lambda a: 255 if a > 32 else 0).getbbox()


def walker(ill, view):
    body = Image.open(ill / "crowd-walkers" / f"walker_{view}_body_stand.png").convert("RGBA")
    trim = Image.open(ill / "crowd-walkers" / f"walker_{view}_trim_stand.png").convert("RGBA")
    return Image.alpha_composite(body, trim)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tree", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    tree = Path(args.tree)
    ill = tree / "art/illustrated"
    out = Path(args.out)
    parents = json.loads((tree / "docs/evidence/golden-magpie-parents-in-game-2026-12-14/pictures.json").read_text())
    police = json.loads((tree / "docs/evidence/quiet-puffin-blender-policeman-2026-12-14/renders.json").read_text())

    figures = []  # name, image, ground row
    figures.append(("mother, from the front", Image.open(ill / "mother/stand_south.png").convert("RGBA"),
                    parents["mother"]["south"]["ground"][1]))
    figures.append(("mother, from behind", Image.open(ill / "mother/stand_north.png").convert("RGBA"),
                    parents["mother"]["north"]["ground"][1]))
    figures.append(("father, from the front", Image.open(ill / "father/stand_south.png").convert("RGBA"),
                    parents["father"]["south"]["ground"][1]))
    figures.append(("father, from behind", Image.open(ill / "father/stand_north.png").convert("RGBA"),
                    parents["father"]["north"]["ground"][1]))
    # The policeman's game pictures are 44 by 50 with the ground at row 43 (`ModelledFigure.policeman()`).
    for view, word in (("south", "front"), ("north", "behind")):
        figures.append((f"policeman on foot, from {'the front' if word == 'front' else 'behind'}",
                        Image.open(ill / f"policeman/stand_{view}.png").convert("RGBA"), 43))
    for view in ("front", "back"):
        image = walker(ill, view)
        figures.append((f"crowd walker, from the {view}", image, image.size[1] - 7))

    lines = ["== every figure standing: its picture, and its top above its ground point (px) =="]
    lines.append(f"the camera each is rendered from, degrees down: the parents 25 (mother.py), the policeman {police['pitch']:.0f} "
                 "(policeman.py; the guard and the robber are built on him), the crowd's walker and every vehicle 40 (walker.py, car.py)")
    measured = []
    for name, image, ground in figures:
        left, top, right, bottom = opaque(image)
        above = ground - top
        measured.append((name, image, ground, above, bottom - top, right - left))
        lines.append(f"{name:36s} picture {right - left:2d} x {bottom - top:2d}, top {above:2d} above the ground point, "
                     f"{bottom - ground:d} rows below it")

    lines.append("")
    lines.append("== at each door: how far the figure's top is under (+) or over (-) the opening's top ==")
    for label, ow, oh, fw, fh in DOORS:
        lines.append(label)
        for name, image, ground, above, high, wide in measured:
            in_doorway = oh - above
            on_walk = oh - (above - BODY_RADIUS)
            lines.append(f"  {name:36s} in the doorway {in_doorway:+3d} (the door is {oh / above:.2f} of the figure); "
                         f"on the sidewalk {BODY_RADIUS} px out {on_walk:+3d}")
    lines.append("")
    lines.append("a real door of 2.03 m over a person of 1.68 m is 1.21 of the person; over one of 1.75 m, 1.16")

    # The sheet: one row a door, two bands (in the doorway, on the sidewalk); a bay of 64 a figure.
    bay = 64
    cols = len(measured)
    pad = 8
    band = STOREY + 40
    width = pad * 2 + cols * bay
    height = pad + len(DOORS) * 2 * (band + pad)
    sheet = Image.new("RGBA", (width, height), (240, 240, 236, 255))
    draw = ImageDraw.Draw(sheet)
    y = pad
    for label, ow, oh, fw, fh in DOORS:
        for out_on_walk in (False, True):
            foot = y + STOREY
            draw.rectangle([pad, y, width - pad - 1, foot - 1], fill=WALL)
            draw.rectangle([pad, foot, width - pad - 1, y + band - 1], fill=WALK)
            draw.line([pad, foot, width - pad - 1, foot], fill=LINE)
            for index, (name, image, ground, above, high, wide) in enumerate(measured):
                cx = pad + index * bay + bay // 2
                draw.rectangle([cx - fw // 2, foot - fh, cx - fw // 2 + fw - 1, foot - 1], fill=FRAME)
                draw.rectangle([cx - ow // 2, foot - oh, cx - ow // 2 + ow - 1, foot - 1], fill=HOLE)
                stand = foot + (BODY_RADIUS if out_on_walk else 0)
                sheet.alpha_composite(image, (cx - image.size[0] // 2, stand - ground))
            y += band + pad
    sheet.save(out / "p8_people_and_doors.png")
    sheet.resize((width * 4, height * 4), Image.NEAREST).save(out / "p8_people_and_doors-x4.png")
    lines.append("")
    lines.append("sheet p8_people_and_doors.png (the game's pixels) and -x4.png (hard pixels): rows from the top are")
    lines.append("  plan-opus.md's door with each figure in the doorway, then 14 px out on the sidewalk;")
    lines.append("  design-fable.md's door the same two ways. Columns: " + "; ".join(m[0] for m in measured))
    (out / "p8_people_and_doors.out.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
