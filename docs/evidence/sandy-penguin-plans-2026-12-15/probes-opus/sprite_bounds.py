"""Opaque bounding box (alpha > 32) of the game's pictures: people, vehicles, city parts.
Run: <venv python> -I sprite_bounds.py <scratch root>"""
import sys, glob, os
from PIL import Image
root = sys.argv[1]
pats = [
 "art/illustrated/crowd-walkers/walker_side_*_0.png",
 "art/illustrated/crowd-walkers/walker_front_*_0.png",
 "art/illustrated/mother/walk_south_0.png", "art/illustrated/mother/walk_east_0.png",
 "art/illustrated/father/walk_south_0.png", "art/illustrated/father/walk_east_0.png",
 "art/illustrated/stroller/*south_0.png", "art/illustrated/stroller/*east_0.png",
 "art/illustrated/policeman/*south*_0.png",
 "art/illustrated/event-vehicles/police_car_east.png", "art/illustrated/event-vehicles/police_car_south.png",
 "art/illustrated/svg-transfer/crowd/*.png",
 "art/illustrated/roof-equipment/*.png",
]
for p in pats:
    for f in sorted(glob.glob(os.path.join(root, p)))[:4]:
        im = Image.open(f).convert("RGBA")
        a = im.getchannel("A").point(lambda v: 255 if v > 32 else 0)
        bb = a.getbbox()
        w = bb[2]-bb[0] if bb else 0; h = bb[3]-bb[1] if bb else 0
        print(f"{os.path.relpath(f, root)}: canvas {im.size}, opaque {w}x{h} at {bb}")
