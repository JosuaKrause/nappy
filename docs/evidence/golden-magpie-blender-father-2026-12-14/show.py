"""Reduces the modelled father to the game's size and shows him moving beside today's, and standing beside the mother.

    uv run python show.py --renders DIR --her DIR --svg DIR --out DIR

Run from the repository root. `--renders` holds what `father.py` wrote, `--her` what `mother.py` wrote
(standing is enough), `--svg` today's walkers as `tools/svg-preview.sh --scale 1` writes them. The
reduction, the sheets and the clips are `compose.py`'s, of the mother's folder beside this one; here are
today's pictures of him, the words about him, the sheet of the two parents and his proportions.
"""

import argparse
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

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


def both_parents(path, mother, father):
    """The modelled mother and the modelled father with the one stroller: large, and at the size on screen."""
    times, margin, gap, high = 5, 24, 10, 66
    shown = {d: compose.STAND[d] for d in ("east", "south-east", "south", "north-east", "north")}
    width = 2 * margin + sum(size[0] for size, _at in shown.values()) * times + 4 * gap
    rows = (84, 84 + high * times + 28)
    small = (rows[1] + high * times + 40, rows[1] + high * times + 40 + high * compose.ZOOM + 26)
    page = Image.new("RGB", (width, small[1] + high * compose.ZOOM + margin), compose.PAPER)
    pen = ImageDraw.Draw(page)
    plain_writer(26)(pen, (margin, 10), "The two parents modelled, with the same stroller")
    plain_writer(16, compose.SOFT)(pen, (margin, 42), f"{times} times the game's picture, and below at the size on screen.")
    x = margin
    for direction, (size, at) in shown.items():
        for pair, row, low in zip((mother, father), rows, small, strict=True):
            plain_writer(16)(pen, (x, row - 20), f"{pair.name}, {direction}")
            page.paste(compose.enlarged(pair, direction, size, at, times).convert("RGB"), (x, row))
            scene = compose.paving(size).copy()
            pair.draw(scene, at, direction, "walk", None)
            plain_writer(14, compose.SOFT)(pen, (x, low - 18), f"{pair.name}, on screen")
            page.paste(scene.convert("RGB"), (x, low))
        x += size[0] * times + gap
    compose.keep(page, path)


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
    parser.add_argument("--svg", type=Path, required=True, help="today's walkers as tools/svg-preview.sh --scale 1 writes them")
    parser.add_argument("--evidence", type=Path, default=HERE.parent, help="where the folders of the modelled car and pedestrian are")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", choices=["standing", "stills"], help="only him standing, or only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    compose.writer = writer
    today, modelled = Today(), compose.Modelled(options.renders)
    compose.closer_sheet(out / "head-and-arms.png", today, modelled)
    compose.standing_sheet(out / "standing.png", today, modelled)
    both_parents(out / "both-parents.png", compose.Modelled(options.her, "Mother"), compose.Modelled(options.renders, "Father"))
    proportions(out, (today, modelled))
    if options.only == "standing":
        return
    keep_frames(out / "frames-father.png", modelled)
    for gait in ("walk", "run"):
        compose.frames_sheet(out / f"sheet-{gait}.png", gait, today, modelled)
        slides = {direction: round(modelled.slide(direction, gait), 1) for direction in compose.DIRECTIONS}
        print(f"{gait}: a standing foot slides, in the game's pixels a step: {slides}")
    compose.street_still(out / "street.png", today, modelled, options.svg, options.evidence)
    if options.only is None:
        compose.turning(out / "turning.gif", (today, modelled))
        compose.clips(out, today, modelled)


if __name__ == "__main__":
    main()
