"""Probe 1: what a person, a door, a window, a storey, a shop front and a sidewalk measure today.

Run:  <repo venv>/bin/python -I p1_sizes_today.py --tree <scratch export of main>

People are measured on the rendered PNGs (the box of every pixel with alpha over 32, standing
views).  The buildings' parts are read from the SVGs' own paths: the canvas, the dark opening, the
door leaf.  Nothing is drawn or changed.
"""
import argparse
import re
from pathlib import Path

from PIL import Image


def box(path):
    alpha = Image.open(path).convert("RGBA").getchannel("A").point(lambda a: 255 if a > 32 else 0)
    left, top, right, bottom = alpha.getbbox()
    return right - left, bottom - top, Image.open(path).size


def canvas(svg):
    text = svg.read_text()
    w = float(re.search(r'<svg[^>]*\swidth="([\d.]+)"', text).group(1))
    h = float(re.search(r'<svg[^>]*\sheight="([\d.]+)"', text).group(1))
    return w, h


def rect_of(svg, fill, nth=0):
    """Bounding box (w, h, x0, y0) of the nth path/rect with this fill, from H/V/M/L coordinates."""
    text = svg.read_text()
    hits = re.findall(r'<(?:path|rect)[^>]*fill="%s"[^>]*>' % fill, text)
    tag = hits[nth]
    if tag.startswith("<rect"):
        g = lambda k, d=0.0: float(m.group(1)) if (m := re.search(r'\b%s="([\d.]+)"' % k, tag)) else d
        return g("width"), g("height"), g("x"), g("y")
    d = re.search(r'\bd="([^"]+)"', tag).group(1)
    xs, ys, x, y = [], [], 0.0, 0.0
    for cmd, args in re.findall(r"([MLHVZ])\s*([-\d.\s,]*)", d):
        nums = [float(n) for n in re.findall(r"-?[\d.]+", args)]
        if cmd in "ML":
            for i in range(0, len(nums), 2):
                x, y = nums[i], nums[i + 1]
                xs.append(x); ys.append(y)
        elif cmd == "H":
            x = nums[-1]; xs.append(x); ys.append(y)
        elif cmd == "V":
            y = nums[-1]; xs.append(x); ys.append(y)
    return max(xs) - min(xs), max(ys) - min(ys), min(xs), min(ys)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tree", required=True)
    tree = Path(ap.parse_args().tree)
    ill = tree / "art/illustrated"
    print("== people, standing, alpha box in px (wide x high) and canvas ==")
    for fam, pattern in (("mother", "stand_%s.png"), ("father", "stand_%s.png")):
        for view in ("south", "east", "north"):
            w, h, size = box(ill / fam / (pattern % view))
            print(f"{fam:10s} {view:6s} {w:3d} x {h:3d}   canvas {size}")
    for view in ("front", "side", "back"):
        body = Image.open(ill / "crowd-walkers" / f"walker_{view}_body_stand.png").convert("RGBA")
        trim = Image.open(ill / "crowd-walkers" / f"walker_{view}_trim_stand.png").convert("RGBA")
        whole = Image.alpha_composite(body, trim)
        a = whole.getchannel("A").point(lambda v: 255 if v > 32 else 0).getbbox()
        print(f"{'walker':10s} {view:6s} {a[2]-a[0]:3d} x {a[3]-a[1]:3d}   canvas {whole.size}")
    for view in ("south", "east"):
        p = ill / "policeman" / f"alert_{view}.png"
        if p.exists():
            w, h, size = box(p)
            print(f"{'policeman':10s} {view:6s} {w:3d} x {h:3d}   canvas {size}")
    for view in ("south", "east", "north"):
        p = ill / "stroller" / f"{view}.png"
        w, h, size = box(p)
        print(f"{'stroller':10s} {view:6s} {w:3d} x {h:3d}   canvas {size}")

    b = tree / "art/buildings"
    print("\n== the buildings' parts, from the SVGs (px) ==")
    print("storey (a wall tile)        ", canvas(b / "wall.svg"))
    print("entrance door canvas        ", canvas(b / "entrance_door.svg"))
    print("  stone surround  w,h,x,y   ", rect_of(b / "entrance_door.svg", "#bdb4a3"))
    print("  dark opening    w,h,x,y   ", rect_of(b / "entrance_door.svg", "#2c2830"))
    print("  fanlight        w,h,x,y   ", rect_of(b / "entrance_door.svg", "#3c4a55"))
    print("  the pair of leaves w,h,x,y", rect_of(b / "entrance_door.svg", "#3f5c4e"), "(two leaves, each half the width)")
    print("window canvas               ", canvas(b / "window_lit.svg"))
    print("  opening         w,h,x,y   ", rect_of(b / "window_lit.svg", "#2a2630"))
    print("tall window opening         ", rect_of(b / "window_tall_lit.svg", "#2a2630"))
    print("storefront canvas           ", canvas(b / "storefront_a.svg"))
    print("  door frame      w,h,x,y   ", rect_of(b / "storefront_a.svg", "#3a5139", 0))
    print("  door opening    w,h,x,y   ", rect_of(b / "storefront_a.svg", "#2a2630"))
    print("  door leaf       w,h,x,y   ", rect_of(b / "storefront_a.svg", "#4d6a4b", 1))
    print("  display window  w,h,x,y   ", rect_of(b / "storefront_a.svg", "#3d3531"))
    print("home door (props/door.svg)  ", canvas(tree / "art/props/door.svg"))
    print("water tank PNG              ", box(ill / "roof-equipment/water_tank.png"))
    print("tree_a                      ", canvas(tree / "art/props/tree_a.svg"))
    print("sidewalk tile, road tile    ", canvas(tree / "art/tiles/sidewalk.svg"), canvas(tree / "art/tiles/road.svg"))


main()
