"""Shows the mother looking at the baby (A) and straight ahead (B) beside today's, at the game's size.

    uv run python show_ahead.py --baby DIR --ahead DIR --angles DIR... --out DIR

Run from the repository root. `--baby` holds what `mother.py` wrote, `--ahead` what `ahead.py` wrote, and
`--angles` the same standing with her head at other angles (`ahead.py --gait stand --head-down N`). The reduction
to the game's size, the sheets and the clips are `compose.py`'s, of the mother's folder beside this one.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "golden-magpie-blender-mother-2026-12-13"))
import compose

HEADS = {d: ((20, 19), (10 if d in ("south", "north") else 8 if "east" in d else 12, 48)) for d in compose.STAND}
PIXELS = "Every picture is the game's own,"


def same_stroller(one, other):
    """Stops unless both have the same stroller to the last pixel, so that only she differs."""
    for file in sorted(one.folder.glob("stroller_*.png")):
        pair = [Image.open(each.folder / file.name).convert("RGBA") for each in (one, other)]
        if ImageChops.difference(*pair).getbbox(alpha_only=False):
            raise SystemExit(f"{file.name} is not the same in both")
    print("the stroller is the same in both, to the last pixel")


def heights(pair):
    """How many pixels high she stands in each view, of the pixels that are at least half covered."""
    found = {view: compose.alone(pair, view, 1).height for view in compose.EASTWARD}
    for view in ("side_west", "front_diagonal_west", "back_diagonal_west"):
        picture = pair.picture(f"mother_stand_{view}_0", tuple(pair.report["her canvas"][view][0]))
        low, high = picture.getchannel("A").point([0] * 128 + [255] * 128).getbbox()[1::2]
        found[view] = high - low
    print(f"{pair.name}: she stands so many pixels high: {found}")


class OnTheStreet:
    """One pair in the two places `compose.street_still()` has for each set, facing another way in the second two."""

    def __init__(self, pair, ways):
        self.pair, self.ways = pair, ways

    def draw(self, scene, at, direction, gait, gone):
        self.pair.draw(scene, at, self.ways.get(direction, direction), gait, gone)


def street(pair, evidence):
    """The street of `compose.street_still()` at the size on screen, with one pair only, in four directions."""
    pages, keep = [], compose.keep
    compose.keep = lambda page, _path: pages.append(page)
    try:
        compose.street_still(None, OnTheStreet(pair, {}), OnTheStreet(pair, {"east": "west", "south-east": "south"}), evidence)
    finally:
        compose.keep = keep
    wide, high = 300 * compose.ZOOM, 7 * compose.TILE * compose.ZOOM
    below = pages[0].height - 24 - high
    return pages[0].crop((24, below, 24 + wide, below + high))


def streets(path, pairs, evidence):
    """The same street once with each pair."""
    scenes = [street(pair, evidence) for pair in pairs]
    wide, high = scenes[0].size
    page = Image.new("RGB", (48 + len(pairs) * (wide + 12) - 12, 72 + high + 24), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(22)(pen, (24, 8), "One street at the size on screen")
    for n, (pair, scene) in enumerate(zip(pairs, scenes, strict=True)):
        compose.writer(16)(pen, (24 + n * (wide + 12), 46), pair.name)
        page.paste(scene, (24 + n * (wide + 12), 72))
    compose.keep(page, path)


def clips(out, baby, ahead):
    """Both walking and running, A beside B in each direction, enlarged twice in hard pixels."""
    words = {"walk": "Walking at 92 pixels a second", "run": "Running at 168 pixels a second"}
    halves = {"straight": (("east", "west"), ("south", "north")), "diagonal": (("south-east", "south-west"), ("north-east", "north-west"))}
    for gait, word in words.items():
        for half, rows in halves.items():
            lanes = [[(pair, way) for way in row for pair in (baby, ahead)] for row in rows]
            compose.following(out / f"{gait}-{half}.webp", lanes, gait, 2, f"{word}, enlarged twice. A looks at the baby, B straight ahead")


def keep_frames(out, ahead):
    """Every picture of her looking ahead at the game's size, a row a view; her stroller's are in the mother's folder."""
    compose.keep_frames(out, ahead)
    (out / "frames-stroller.png").unlink()
    (out / "frames-mother.png").rename(out / "frames-ahead.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--baby", type=Path, required=True, help="the folder mother.py wrote to")
    parser.add_argument("--ahead", type=Path, required=True, help="the folder ahead.py wrote to")
    parser.add_argument("--angles", type=Path, nargs="+", required=True, help="renders of her standing with her head at other angles (ahead.py --head-down)")
    parser.add_argument("--evidence", type=Path, default=HERE.parent, help="where the folder of the modelled car is")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, baby, ahead = compose.Today(), compose.Modelled(options.baby, "A"), compose.Modelled(options.ahead, "B")
    same_stroller(baby, ahead)
    for pair in (baby, ahead):
        heights(pair)
        compose.check_faces(pair)
    rows = (("Today", today, compose.in_the_game), ("A", baby, compose.in_the_game), ("B", ahead, compose.in_the_game))
    title = "A looks at the baby, B looks straight ahead"
    compose.stacked(out / "standing.png", title, f"{PIXELS} 5 times as large.", rows, compose.STAND, 5)
    compose.stacked(out / "heads.png", title, f"{PIXELS} 10 times as large.", rows, HEADS, 10)
    tried = sorted([ahead, *(compose.Modelled(folder) for folder in options.angles)], key=lambda each: each.report["head down"])
    rows = [(f"{each.report['head down']:g} degrees", each, compose.in_the_game) for each in tried]
    note = f"{PIXELS} 8 times as large. B is the one at {ahead.report['head down']:g} degrees; A looks down by {baby.report['head down']:g}."
    compose.stacked(out / "head-angles.png", "Looking straight ahead, her head turned down by different angles", note, rows, HEADS, 8)
    keep_frames(out, ahead)
    streets(out / "street.png", (today, compose.Modelled(options.baby, "A, at the baby"), compose.Modelled(options.ahead, "B, straight ahead")), options.evidence)
    if not options.stills:
        clips(out, baby, ahead)


if __name__ == "__main__":
    main()
