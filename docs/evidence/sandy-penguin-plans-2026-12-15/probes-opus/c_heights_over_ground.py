"""Critique probe: how far each person's picture reaches above the ground point the game stands it on.

Run: python -I c_heights_over_ground.py --tree <scratch export of main>
The parents' pictures end PushingFigure.PARENT_BELOW_THE_GROUND (6 px) below their ground point; the
walker's anchor is walker.py's ANCHOR (13, 35), its ground point. Opaque = alpha over 32.
"""
import argparse
from pathlib import Path
from PIL import Image

ap = argparse.ArgumentParser(description=__doc__)
ap.add_argument("--tree", required=True)
tree = Path(ap.parse_args().tree)
ill = tree / "art/illustrated"

def top_row(img):
    a = img.getchannel("A").point(lambda v: 255 if v > 32 else 0)
    return a.getbbox()

for fam in ("mother", "father"):
    for name in ("stand_south", "stand_north", "stand_east", "walk_south_0", "walk_north_0"):
        p = ill / fam / f"{name}.png"
        if not p.exists():
            continue
        img = Image.open(p).convert("RGBA")
        l, t, r, b = top_row(img)
        ground = img.size[1] - 6
        print(f"{fam:7s} {name:13s} canvas {img.size} opaque rows {t}..{b}: head top {ground - t} px over the ground point, feet {b - ground} below it")
for view in ("front", "side", "back"):
    body = Image.open(ill / "crowd-walkers" / f"walker_{view}_body_stand.png").convert("RGBA")
    trim = Image.open(ill / "crowd-walkers" / f"walker_{view}_trim_stand.png").convert("RGBA")
    whole = Image.alpha_composite(body, trim)
    l, t, r, b = top_row(whole)
    print(f"walker  {view:13s} canvas {whole.size} opaque rows {t}..{b}: head top {35 - t} px over the anchor row 35, lowest row {b}")
