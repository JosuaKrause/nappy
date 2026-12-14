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
from collections import Counter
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


def clip_colors(pairs, gait, ground, _figures_in):
    """The colors a clip is written in, in the place of `compose.clip_colors()`.

    Hers are picked from all the figures together, where the large blue things leave none for the gray of a
    shoe or the white of a shirt, and those take the color of the paving and the hood. Here the paving, the
    strollers, today's father, the modelled one, his shirt, his shoes and the baby each have colors of their own.
    """
    share = {"strollers": 40, "reds": 8, "today": 26, "new": 36, "shirt": 5, "shoes": 14}
    seen = {name: [] for name in share}
    for pair, direction in pairs:
        for n in range(8):
            gone = pair.cycle(direction, gait) * n / 8.0
            him = pair.her(direction, gait, gone)[0].convert("RGBA")
            pushed = solid(pair.stroller(direction, gone)[0])
            seen["strollers"] += pushed
            seen["reds"] += [color for color in pushed if color[0] > 1.5 * color[1] and color[0] > 90]  # the baby
            if isinstance(pair, Today):
                seen["today"] += solid(him)
                continue
            low = round(0.82 * him.height)
            dressed = solid(him.crop((0, 0, him.width, low)))
            seen["new"] += dressed
            seen["shirt"] += [color for color in dressed if min(color) > 150 and max(color) - min(color) < 50]
            seen["shoes"] += [color for color in solid(him.crop((0, low, him.width, him.height))) if max(color) - min(color) < 30]
    ground = ground.copy()
    for at in ((20, 20), (60, 60)):
        compose.oval(ground, at, compose.STROLLER_SHADOW)
    found = most(solid(ground), 8)
    for name, count in share.items():
        found += most(seen[name], count)
    # The lit gray of a shoe is so near the paving that only the color itself keeps it.
    for color, _times in Counter(seen["shoes"]).most_common(16):
        found += color
    return found


def solid(picture):
    """The colors of a picture where it is not see-through, one for each pixel."""
    return [pixel[:3] for pixel in picture.convert("RGBA").get_flattened_data() if pixel[3] > 200]


def most(colors, count):
    """So many colors that stand for these, as one flat list."""
    if not colors:
        return []
    row = Image.new("RGB", (len(colors), 1))
    row.putdata(colors)
    made = row.quantize(count, kmeans=2, dither=Image.Dither.NONE)
    return made.getpalette()[: 3 * len(made.getcolors())]


def in_the_game(pair, direction, size, at, times):
    """The pair as the game draws it, on a plain ground, so many times its size in hard pixels."""
    scene = Image.new("RGBA", tuple(v * compose.ZOOM for v in size), compose.GROUND)
    pair.draw(scene, at, direction, "walk", None, shadows=False)
    return scene.resize(tuple(v * times for v in size), compose.HARD)


def stacked(path, title, note, rows, pieces, times, on_screen=()):
    """Rows of large pictures, a column a direction, and under them the pairs of `on_screen` on the paving at the size on screen.

    A row is what its pictures are called, the pair, and whether they are the game's pictures enlarged or the
    model's render, which is finer than anything the game draws. `pieces` has the ground each direction shows
    and where he stands on it.
    """
    margin, gap, high = 24, 10, next(iter(pieces.values()))[0][1]
    width = 2 * margin + sum(size[0] for size, _at in pieces.values()) * times + (len(pieces) - 1) * gap
    below = 84 + len(rows) * (high * times + 28)
    page = Image.new("RGB", (width, below + len(on_screen) * (high * compose.ZOOM + 26) + (12 if on_screen else 0)), compose.PAPER)
    pen = ImageDraw.Draw(page)
    plain_writer(26)(pen, (margin, 10), title)
    plain_writer(16, compose.SOFT)(pen, (margin, 42), note)
    x = margin
    for direction, (size, at) in pieces.items():
        for n, (words, pair, game) in enumerate(rows):
            y = 84 + n * (high * times + 28)
            plain_writer(16)(pen, (x, y - 20), f"{words}, {compose.SHORT[direction]}")
            drawn = in_the_game if game else compose.enlarged
            page.paste(drawn(pair, direction, size, at, times).convert("RGB"), (x, y))
        for n, (words, pair) in enumerate(on_screen):
            y = below + 12 + n * (high * compose.ZOOM + 26)
            scene = compose.paving(size).copy()
            pair.draw(scene, at, direction, "walk", None)
            plain_writer(14, compose.SOFT)(pen, (x, y - 18), f"{words}, {compose.SHORT[direction]}")
            page.paste(scene.convert("RGB"), (x, y))
        x += size[0] * times + gap
    compose.keep(page, path)


# What a large row is called. The render is finer than the game's picture, and says so.
RENDER = "Model's render"
FINE = "The model's render is finer than the game ever shows."


def standing_sheets(out, today, modelled, mother):
    """Him standing beside today's, his head and arms, and the two parents: the game's pictures first, the render after."""
    rows = (("Today", today, True), ("New", modelled, True), (RENDER, modelled, False))
    heads = {"east": (30, 10), "south-east": (34, 12), "south": (28, 14), "south-west": (34, 22), "west": (30, 20)}
    closer = {direction: ((wide, 34), (across, 48)) for direction, (wide, across) in heads.items()}
    note = "Today and New are the game's pictures, {} times as large. " + FINE
    stacked(out / "head-and-arms.png", "His head and his arms", note.format(10), rows, closer, 10)
    title = "Him and the stroller, standing, in the eight directions"
    small = (("Today, on screen", today), ("New, on screen", modelled))
    stacked(out / "standing.png", title, note.format(5) + " Below, the size on screen.", rows, compose.STAND, 5, small)
    shown = {d: compose.STAND[d] for d in ("east", "south-east", "south", "north-east", "north")}
    rows = (("Mother", mother, True), ("Father", modelled, True), ("Her render", mother, False), ("His render", modelled, False))
    title = "The two parents modelled, with the same stroller"
    note = "First the game's pictures, 5 times as large, then the model's renders, finer than the game ever shows. Last, on screen."
    small = (("Mother", mother), ("Father", modelled))
    stacked(out / "both-parents.png", title, note, rows, shown, 5, small)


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
    compose.writer, compose.clip_colors = writer, clip_colors
    today, modelled = Today(), compose.Modelled(options.renders)
    standing_sheets(out, today, modelled, compose.Modelled(options.her, "Mother"))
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
