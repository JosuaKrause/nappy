"""Reduces the modelled father to the game's size and shows him moving beside today's, and standing beside the mother.

    uv run python show.py --renders DIR --her DIR --angles DIR --out DIR

Run from the repository root. `--renders` holds what `father.py` wrote, `--her` what `mother.py` wrote
(standing is enough), `--angles` a folder for each angle of his head that was tried, named by its degrees. The
reduction, the sheets and the clips are `compose.py`'s, of the mother's folder beside this one; here are
today's pictures of him, the words about him, the sheet of the two parents and his proportions.
"""

import argparse
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "golden-magpie-blender-mother-2026-12-13"))
import compose

# Her script's words, as they are said of him; the first that fits goes first.
WORDS = (("Her and", "Him and"), ("of hers", "of his"), ("of her ", "of him "), ("Her ", "His "), ("hers", "his"), ("her ", "his "), ("she ", "he "))
plain_writer = compose.writer


def writer(size, fill=compose.INK):
    """`compose.writer()`, with the mother's words said of the father."""
    write = plain_writer(size, fill)

    def said(pen, at, words, anchor="la"):
        for hers, his in WORDS:
            words = words.replace(hers, his)
        write(pen, at, words, anchor)

    return said


class Today(compose.Today):
    """Today's pictures of him, picked as `Stroller` picks them."""

    def her(self, direction, _gait, gone):
        pose = "c" if gone is None else "acbc"[math.floor(gone * 0.09 / (math.tau / 4.0)) % 4]
        picture = self.picture(f"father_{compose.DIRECTIONS[direction][0]}_{pose}")
        return picture, (picture.width / 2, picture.height), picture.size


def standing_sheets(out, today, modelled, mother):
    """Him standing beside today's, his head and arms, and the two parents: the game's pictures first, the render after."""
    game, render = compose.in_the_game, compose.enlarged
    compose.closer_sheet(out / "head-and-arms.png", today, modelled)
    compose.standing_sheet(out / "standing.png", today, modelled)
    shown = {d: compose.STAND[d] for d in ("east", "south-east", "south", "north-east", "north")}
    rows = (("Mother", mother, game), ("Father", modelled, game), ("Mother's render", mother, render), ("Father's render", modelled, render))
    note = "First the game's pictures, 5 times as large, then the model's renders, finer than the game ever shows. Last, on screen."
    compose.stacked(out / "both-parents.png", "The two parents modelled, with the same stroller", note, rows, shown, 5, (("Mother", mother), ("Father", modelled)))


def angles_sheet(path, today, folder):
    """His head turned down by each angle that was tried, a row an angle, under today's: the game's pictures only."""
    tried = sorted(int(each.name) for each in folder.iterdir())
    rows = [("Today", today, compose.in_the_game)]
    rows += [(f"{angle} degrees", compose.Modelled(folder / str(angle), f"{angle}"), compose.in_the_game) for angle in tried]
    pieces = {"east": ((58, 30), (12, 48)), "south-east": ((34, 30), (12, 48)), "south": ((28, 30), (14, 48)), "south-west": ((34, 30), (22, 48)), "west": ((58, 30), (46, 48))}
    note = f"The game's pictures, 8 times as large. Taken: {father_angle()} degrees."
    compose.stacked(path, "How far his head is turned down to the baby", note, rows, pieces, 8)


def father_angle():
    """The angle `father.py` turns his head by: it runs in Blender alone, so it is read and not imported."""
    return next(round(float(line.split(":")[1].split(",")[0])) for line in (HERE / "father.py").read_text().splitlines() if '"HEAD_DOWN":' in line)


def check_faces(modelled):
    """His head is the same pixels in every picture of a view, and this stops where one is not.

    `compose.check_faces()` with the boxes of his face, which hangs lower over his collar than hers: the hair and
    the face down to the row of the eyes, and under it, down past the nose, the half that the collar never
    reaches.
    """
    most = 0
    for view, ((width, height), anchor) in modelled.report["her canvas"].items():
        # From the nearer eye to the farther one's side of the face, and from it to the nose.
        wide, ahead = ((-4, 3), (-2, 1)) if view.endswith("_west") else ((-2, 5), (0, 3))
        heads = []
        for gait, views in modelled.report["eye"].items():
            for n, eye in enumerate(views[view]):
                x, y = (math.floor(a + e) for a, e in zip(anchor, eye, strict=True))
                picture = modelled.picture(f"mother_{gait}_{view}_{n}", (width, height)).convert("RGBa")
                boxes = (x - 8, y - 9, x + 9, y - 1), (x + wide[0], y - 1, x + wide[1], y + 1), (x + ahead[0], y + 1, x + ahead[1], y + 2)
                heads.append([picture.crop(box) for box in boxes])
        for parts in heads:
            for part, first in zip(parts, heads[0], strict=True):
                most = max(most, *(high for _low, high in ImageChops.difference(part, first).getextrema()))
    print(f"his head, over all pictures of a view: no pixel differs by more than {most} of 255")
    if most > 4:
        raise SystemExit("his face changes from picture to picture")


def measured(pair, view, times=8):
    """His proportions standing in a view, each as a share of his height, and the height in the game's pixels."""
    picture = compose.alone(pair, view, times)
    wide, high = picture.size
    rows = [list(picture.crop((0, y, wide, y + 1)).get_flattened_data()) for y in range(high)]

    def across(share):
        at = [x for x, p in enumerate(rows[round(share * high)]) if p[3]]
        return max(at) - min(at) + 1

    def blue(row):
        return sum(1 for p in row if p[3] and p[2] > 62 and p[2] > 1.6 * p[0]) > 0.35 * sum(1 for p in row if p[3])

    dressed = [y for y in range(round(0.12 * high), high) if blue(rows[y])]
    found = {
        "head": min(dressed),
        "shoulders": across(min(dressed) / high + 0.09),
        "overshirt length": max(dressed) - min(dressed),
        "hem": max(across(max(dressed) / high - d) for d in (0.0, 0.015, 0.03)),
        "both legs at the knee": across(0.79),
        "both legs at the ankle": across(0.89),
    }
    if view == "side":  # there an arm before him is as wide as he is
        del found["shoulders"]
    return {"height in pixels": round(high / times, 1)} | {name: round(value / high, 2) for name, value in found.items()}


def proportions(out, pairs):
    """Writes his proportions in today's pictures and in the model, and how much of the two outlines is shared."""
    table = {}
    for view in compose.EASTWARD:
        table[view] = {pair.name: measured(pair, view) for pair in pairs}
        shared = compose.laid_over(*(compose.alone(pair, view, 8) for pair in pairs))[2]
        table[view][pairs[1].name]["shared with today's"] = round(shared, 2)
    (out / "proportions.json").write_text(json.dumps(table, indent=1) + "\n")


def keep_frames(path, modelled):
    """Every picture of him at the game's size, a row a view: standing, eight of the walk, eight of the run."""
    stems = ["stand_{}_0"] + [f"{gait}_{{}}_{i}" for gait in ("walk", "run") for i in range(8)]
    sizes = {view: tuple(size) for view, (size, _at) in modelled.report["her canvas"].items()}
    wide, high = (max(size[i] for size in sizes.values()) for i in (0, 1))
    page = Image.new("RGBA", (len(stems) * wide, len(sizes) * high))
    for row, (view, size) in enumerate(sizes.items()):
        for i, stem in enumerate(stems):
            page.paste(modelled.picture("mother_" + stem.format(view), size), (i * wide, row * high))
    page.save(path, optimize=True)
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder father.py wrote to")
    parser.add_argument("--her", type=Path, required=True, help="the folder mother.py wrote to")
    parser.add_argument("--angles", type=Path, required=True, help="the folder with one of father.py's folders an angle of his head")
    parser.add_argument("--evidence", type=Path, default=HERE.parent, help="where the folder of the modelled car is")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", choices=["standing", "stills"], help="only him standing, or only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    compose.writer = writer
    today, modelled = Today(), compose.Modelled(options.renders)
    standing_sheets(out, today, modelled, compose.Modelled(options.her, "Mother"))
    angles_sheet(out / "head-angles.png", today, options.angles)
    proportions(out, (today, modelled))
    check_faces(modelled)
    if options.only == "standing":
        return
    keep_frames(out / "frames-father.png", modelled)
    for gait in ("walk", "run"):
        compose.frames_sheet(out / f"sheet-{gait}.png", gait, today, modelled)
        slides = {direction: round(modelled.slide(direction, gait), 1) for direction in compose.DIRECTIONS}
        print(f"{gait}: a standing foot slides, in the game's pixels a step: {slides}")
    compose.street_still(out / "street.png", today, modelled, options.evidence)
    if options.only is None:
        compose.turning(out / "turning.gif", (today, modelled))
        compose.clips(out, today, modelled)


if __name__ == "__main__":
    main()
