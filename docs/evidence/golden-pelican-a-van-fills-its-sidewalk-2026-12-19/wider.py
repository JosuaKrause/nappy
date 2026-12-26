"""The chosen crossing with wider sidewalks: E beside F in `wider.png`, G beside H in `deeper-walks.png`.

    uv run python wider.py --ground DIR --fronts DIR [--out DIR]

Run from the repository root; the folders are those of `chosen.py`, which draws the streets. The roads stay as they are
there. The ground of a sidewalk is D's, drawn out to the new width. It stops as `chosen.py` does when a parked van is
off its middle or leaves her room to pass.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import chosen  # noqa: E402

BEFORE = (64, 48)  # D's sidewalks: of a street running up, of one running across
SHEETS = {
    "wider": (
        ("e-72-54", (72, 54), "E: 11 pixels free on each side of a van"),
        ("f-80-60", (80, 60), "F: 14 to 15 pixels free on each side of a van"),
    ),
    "deeper-walks": (
        ("g-80-72", (80, 72), "G: the sidewalk going across 72 deep"),
        ("h-80-80", (80, 80), "H: the sidewalk going across 80 deep"),
    ),
}
PAPER, INK, GAP, HEAD = "#f2efe8", "#1c1b1a", 20, 52
D_UP, D_ACROSS, D_SIZE, D_GROUND = chosen.UP, chosen.ACROSS, chosen.SIZE, chosen.ground


def band(begins, walk, road):
    return chosen.sheet.Band(begins, begins + walk, begins + walk + road, begins + 2 * walk + road)


def drawn_out(picture, old, new, along_x):
    """The picture with the two sidewalks of a street drawn out from the `old` band to the `new` one."""
    zoom, end = chosen.ZOOM, picture.width if along_x else picture.height
    cuts = [0, *(v * zoom for v in (old.begins, old.road, old.far_walk, old.ends)), end]
    to = [0, *(v * zoom for v in (new.begins, new.road, new.far_walk, new.ends))]
    to.append(to[-1] + end - cuts[-2])
    made = Image.new("RGBA", (to[-1], picture.height) if along_x else (picture.width, to[-1]))
    for a, b, x, y in zip(cuts, cuts[1:], to, to[1:], strict=False):
        box = (a, 0, b, picture.height) if along_x else (0, a, picture.width, b)
        size = (y - x, picture.height) if along_x else (picture.width, y - x)
        made.paste(picture.crop(box).resize(size, Image.Resampling.BICUBIC), (x, 0) if along_x else (0, x))
    return made


def lay_out(walks):
    """Gives `chosen.py` the streets with these sidewalks, and every vehicle the middle of what it stands in."""
    up, across = band(D_UP.begins, walks[0], 128), band(chosen.LINE, walks[1], 96)
    chosen.UP, chosen.ACROSS = up, across
    more = tuple(2 * (walk - before) for walk, before in zip(walks, BEFORE, strict=True))
    chosen.SIZE = tuple(size + extra for size, extra in zip(D_SIZE, more, strict=True))
    moved = {D_ACROSS.begins: across.begins, D_ACROSS.road: across.road, D_ACROSS.far_walk: across.far_walk,
             D_ACROSS.road + 48: across.road + 48}  # fmt: skip
    beside = {D_UP.begins: up.begins, D_UP.road: up.road, D_UP.far_walk: up.far_walk, D_UP.road + 64: up.road + 64}
    chosen.VEHICLES = [
        (name, way, at + (more[0] if way in ("east", "west") and at > D_UP.ends else 0),
         tuple((moved if way in ("east", "west") else beside)[edge] for edge in edges), paint)
        for name, way, at, edges, paint in D_VEHICLES
    ]  # fmt: skip

    def ground(folder):
        before = (chosen.UP, chosen.ACROSS, chosen.SIZE)
        chosen.UP, chosen.ACROSS, chosen.SIZE = D_UP, D_ACROSS, D_SIZE
        laid = D_GROUND(folder)
        chosen.UP, chosen.ACROSS, chosen.SIZE = before
        return drawn_out(drawn_out(laid, D_UP, up, True), D_ACROSS, across, False)

    chosen.ground = ground


D_VEHICLES = chosen.VEHICLES


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ground", type=Path, required=True, help="the folder of the modelled ground")
    parser.add_argument("--fronts", type=Path, required=True, help="the folder of the modelled fronts")
    parser.add_argument("--out", type=Path, default=chosen.FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    for sheet, looks in SHEETS.items():
        drawn = []
        for name, walks, _ in looks:
            print(name)
            lay_out(walks)
            drawn.append(chosen.crossing(options.ground, options.fronts))
            drawn[-1].save(options.out / f"{name}.png", optimize=True)
        size = tuple(min(sizes) for sizes in zip(*(one.size for one in drawn), strict=True))
        both = Image.new("RGB", (2 * size[0] + 3 * GAP, size[1] + HEAD + GAP), PAPER)
        for at, (one, (_, _, title)) in enumerate(zip(drawn, looks, strict=True)):
            x = GAP + at * (size[0] + GAP)
            ImageDraw.Draw(both).text((x, 8), title, INK, ImageFont.load_default(34))
            both.paste(one.crop((0, 0, *size)), (x, HEAD))
        both.save(options.out / f"{sheet}.png", optimize=True)


if __name__ == "__main__":
    main()
