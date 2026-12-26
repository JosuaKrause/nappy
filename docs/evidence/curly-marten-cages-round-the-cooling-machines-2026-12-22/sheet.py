"""Puts the windows with cooling machines beside the barred windows of their house and on whole fronts, and the models of
the cages beside their photographs.

    uv run python sheet.py [--parts DIR] [--out DIR]

Run from the root of the repository. The parts are read from `art/illustrated/house-fronts/`, and from `--parts` first
where it has them; `models/` beside this file has the models as `cages.py --models` renders and measures them, and
`every-21-cm/` the set before them, with a level bar every 21 cm. It writes `game-pictures-from-the-models.png`, each cage
as photograph, as model from the side and as the game's picture beside a barred window on three walls, at its size and
three times as large, then twelve times with a tick at each level bar, placed from `models/sections.json`; `models-as-on-the-photographs.png`, each model beside its photograph, from the side, from straight in
front, in section, and the set with more bars from the side; `cages.png`, each kind at the game's size and four times as
large, by day and with its lamp on; `beside.png`, each cage beside a cut-out of the photograph it is after, from
`docs/reference/`; `burnt.png`, the machines through the wall of a burnt house between its charred windows;
`fronts.png` with `fronts-large.png`, four houses at the game's size and twice as large; and `the-cages-now.png`, one
house with the three cages, twice as large and at the game's size. Nothing here is a capture of the game.
"""

import argparse
import itertools
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FAMILY = HERE.parents[2] / "art/illustrated/house-fronts"
PHOTOGRAPHS = HERE.parents[2] / "docs/reference"
BAY = FLOOR = 64
YELLOW, RED, BROWN = "c2a06a", "a45c48", "8d6b55"
PAPER, INK, WALK = (238, 234, 226), (40, 36, 40), (164, 152, 136)
KINDS = (("box", "box at the foot"), ("mesh", "mesh"), ("belly", "bellied bars"))


class Parts:
    def __init__(self, first):
        self.folders = [folder for folder in (first, FAMILY) if folder]

    def picture(self, name):
        path = next(folder / f"{name}.png" for folder in self.folders if (folder / f"{name}.png").exists())
        return Image.open(path).convert("RGBA")


def tinted(picture, code):
    paint = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    *colors, alpha = picture.split()
    done = [c.point([round(v * p / 255) for v in range(256)]) for c, p in zip(colors, paint, strict=True)]
    return Image.merge("RGBA", (*done, alpha))


def lay(scene, made, x, y):
    """Lays a picture whose corner may lie outside of the scene."""
    whole = Image.new("RGBA", scene.size)
    whole.paste(made, (x, y))
    scene.alpha_composite(whole)


def front(parts, color, bays, over_the_line, burnt=False):
    """A house's front: `bays` from the west, each its three floors from the ground up, a window's name, a door's or
    None. `over_the_line` are the machines in the wall, (bay, floor, name). `burnt`, its stone is the burnt one."""
    floors = 3
    wide, foot, head = len(bays) * BAY, floors * FLOOR + 14, 14
    scene = Image.new("RGBA", (wide, foot + 16), (*WALK, 255))
    scene.paste((120, 128, 132, 255), (0, 0, wide, head))
    bricks = tinted(parts.picture("bricks"), color)
    for x in range(0, wide, bricks.width):
        lay(scene, bricks.crop((0, 0, min(bricks.width, wide - x), bricks.height)), x, head)
    for bay in range(len(bays)):
        lay(scene, parts.picture("plinth_burnt" if burnt else "plinth"), bay * BAY, foot - 12)
        for level in range(1, floors):
            course = f"course_burnt_{'ab'[(bay + level) % 2]}" if burnt else "course"
            lay(scene, parts.picture(course), bay * BAY, foot - (level - 1) * FLOOR - 68)
        cornice = f"cornice_burnt_{'ab'[bay % 2]}" if burnt else "cornice"
        lay(scene, parts.picture(cornice), bay * BAY, head - 12)
    for bay, level, name in over_the_line:
        lay(scene, parts.picture(name), bay * BAY + 16, foot - level * FLOOR - 16)
    for bay, column in enumerate(bays):
        for level, name in enumerate(column):
            if name:
                # How far up its picture a part's ground point is: a burnt window's has its soot over it.
                rows = 84 if name.startswith("door") else 90 if "burnt" in name else 66
                lay(scene, parts.picture(name), bay * BAY, foot - level * FLOOR - rows)
    draw = ImageDraw.Draw(scene)
    for x in (0, wide - 1):
        draw.line((x, head, x, foot), (51, 45, 51, 255))
    return scene


def cooled(kind, lit="dark", upper=("dark", "dark")):
    return (f"window_{lit}_cooler_{kind}", *(f"window_{light}_cooler" if light else "window_dark_cat" for light in upper))


def fronts(parts):
    books = ("window_dark_cat_bars", "window_lit_living_books", "window_dark_drawn")
    lamp = ("window_lit_living_lamp_bars", "window_dark_living_shelves", "window_lit_kitchen_table")
    cat = ("window_dark_bathroom_towels_bars", "window_dark_flowers", "window_lit_blind")

    def door(which):
        return (f"door_{which}", "window_lit_living_lamp", "window_dark_cat")

    return [
        ("box at the foot", front(parts, RED, [cooled("box"), lamp, door("green"), books, cat], [])),
        ("mesh", front(parts, YELLOW, [lamp, cooled("mesh", "lit", ("dark", "lit")), door("black"), books], [])),
        ("bellied bars", front(parts, BROWN, [cat, door("blue"), cooled("belly", "dark", (None, "dark")), books], [])),
        ("through the wall, caged where one can reach it",
         front(parts, RED, [books, door("blue"), lamp, cat], [(2, 1, "wall_cooler_caged"), (2, 2, "wall_cooler")])),
    ]  # fmt: skip


def five_bays(parts):
    """A front of five bays: the three cages, a lit barred window and a dark one between them."""
    bays = [
        cooled("box", upper=("dark", None)),
        ("window_lit_living_lamp_bars", "window_dark_living_shelves", "window_lit_kitchen_table"),
        cooled("mesh", upper=(None, None)),
        ("window_dark_cat_bars", "window_lit_living_books", "window_dark_drawn"),
        cooled("belly", upper=(None, None)),
    ]
    return front(parts, RED, bays, [])


def titled(pictures, across, times=1):
    """Pictures with their titles over them, so many in a row."""
    rows = [pictures[k : k + across] for k in range(0, len(pictures), across)]
    wide = max(sum(p.width * times + 16 for _t, p in row) for row in rows) + 16
    high = sum(max(p.height for _t, p in row) * times + 34 for row in rows) + 12
    made, y = Image.new("RGB", (wide, high), PAPER), 10
    for row in rows:
        x = 16
        for title, picture in row:
            ImageDraw.Draw(made).text((x, y), title, fill=INK)
            big = picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)
            made.paste(big.convert("RGB"), (x, y + 14))
            x += big.width + 16
        y += max(p.height for _t, p in row) * times + 34
    return made


def on_a_wall(parts, picture, color, times):
    """A window's picture on its piece of wall."""
    scene = tinted(parts.picture("bricks"), color).crop((0, 0, BAY, 70))
    scene.alpha_composite(picture)
    return scene.resize((scene.width * times, scene.height * times), Image.Resampling.NEAREST)


def cages(parts):
    columns = [*((title, f"cooler_{kind}") for kind, title in KINDS), ("upper floor", "cooler")]
    pages = []
    for color, light in ((RED, "dark"), (YELLOW, "dark"), (BROWN, "lit")):
        row = []
        for title, what in columns:
            picture = parts.picture(f"window_{light}_{what}")
            both = Image.new("RGB", (4 * BAY + 6 + BAY, 4 * 70), PAPER)
            both.paste(on_a_wall(parts, picture, color, 4).convert("RGB"), (0, 0))
            both.paste(on_a_wall(parts, picture, color, 1).convert("RGB"), (4 * BAY + 6, 0))
            row.append((title, both))
        pages += row
    return titled(pages, 4)


# Each cage, the photograph it is after and what of it is cut out, in the pixels of the committed file, and the brick
# its picture stands on here.
AFTER = (
    ("box at the foot", "box-at-the-bottom", (104, 150, 320, 590), "window_dark_cooler_box", RED),
    ("mesh", "mesh-screen", (84, 192, 356, 522), "window_dark_cooler_mesh", RED),
    ("bellied bars", "bellied-bars", (28, 96, 392, 660), "window_dark_cooler_belly", YELLOW),
    ("through the wall", "mesh-screen", (84, 14, 240, 122), "wall_cooler_caged", RED),
)
TALL = 70 * 5  # a window's piece of wall, five times as large


def beside(parts):
    """Each picture five times as large and at the game's size, beside what it is modelled after."""
    cells = []
    for title, photograph, box, name, color in AFTER:
        cut = Image.open(PHOTOGRAPHS / f"ac-cage-{photograph}-01.jpg").convert("RGB").crop(box)
        picture = parts.picture(name)
        if name.startswith("wall"):
            # The machine through the wall is half a bay wide and hangs under a window.
            whole = Image.new("RGBA", (BAY, 70))
            whole.alpha_composite(picture, (16, 25))
            picture = whole
        high = TALL if cut.height >= cut.width else TALL // 2
        cut = cut.resize((round(cut.width * high / cut.height), high), Image.Resampling.LANCZOS)
        large, small = on_a_wall(parts, picture, color, 5), on_a_wall(parts, picture, color, 1)
        cell = Image.new("RGB", (cut.width + large.width + small.width + 20, TALL), PAPER)
        cell.paste(cut, (0, 0))
        cell.paste(large.convert("RGB"), (cut.width + 10, 0))
        cell.paste(small.convert("RGB"), (cut.width + large.width + 20, 0))
        cells.append((title, cell))
    return titled(cells, 2)


def on_one_house(parts, barred, caged, color, times=5):
    """A barred window of a house and its caged one, so many times as large, and the same at the game's size."""
    wall = tinted(parts.picture("bricks"), color).crop((0, 0, 2 * BAY, 70))
    for bay, picture in enumerate((barred, caged)):
        lay(wall, picture, bay * BAY, 0)
    large = wall.resize((wall.width * times, wall.height * times), Image.Resampling.NEAREST)
    made = Image.new("RGB", (large.width + 8 + wall.width, large.height), PAPER)
    made.paste(large.convert("RGB"), (0, 0))
    made.paste(wall.convert("RGB"), (large.width + 8, 0))
    return made


def compared(rows, heads):
    """Rows of (what to compare, its pictures) under the `heads` of the columns."""
    font = ImageFont.load_default(size=15)
    wide, high = rows[0][1][0].size
    made = Image.new("RGB", (len(heads) * (wide + 16) + 16, 34 + len(rows) * (high + 40)), PAPER)
    draw = ImageDraw.Draw(made)
    for k, head in enumerate(heads):
        draw.text((16 + k * (wide + 16), 10), head, fill=INK, font=font)
    for n, (line, pair) in enumerate(rows):
        y = 34 + n * (high + 40)
        draw.text((16, y + 6), line, fill=INK, font=font)
        for k, picture in enumerate(pair):
            made.paste(picture, (16 + k * (wide + 16), y + 28))
    return made


CM = 4  # a length of the model is so many centimeters
PITCH = 40  # how far the camera of the fronts looks down, in degrees
RED_BAR = (178, 58, 53)  # a level bar in a section


def on_the_bar(path, far):
    """The point so far along `path`, points (height, distance from the wall), and the way the path runs there."""
    for (z0, out0), (z1, out1) in itertools.pairwise(path):
        long = math.dist((z0, out0), (z1, out1))
        if far <= long:
            break
        far -= long
    share = min(1.0, far / long)
    return (z0 + (z1 - z0) * share, out0 + (out1 - out0) * share), ((z1 - z0) / long, (out1 - out0) / long)


def section(cage, high):
    """A cage cut through from the wall, on the left, to the street: its upright bar, each level bar on it and the
    machine, with the distances between them in centimeters."""
    made, font = Image.new("RGB", (430, high), "white"), ImageFont.load_default(size=14)
    draw, size, foot = ImageDraw.Draw(made), 11.4, high - 72

    def at(z, out):
        return 120 + out * size, foot - z * size

    window = cage["window"]
    draw.rectangle((*at(window + 4.6, -4), *at(window, 0)), fill=(176, 160, 132))
    draw.rectangle((*at(0, -4), *at(-3, 0)), fill=(176, 160, 132))
    draw.line((*at(window, 0), *at(0, 0)), fill=(170, 170, 170))
    low, head, deep = cage["machine"]
    draw.rectangle((*at(head, 0), *at(low, deep)), fill=(226, 224, 216), outline=(150, 148, 140))
    draw.text((at(head, 0)[0] + 14, at((low + head) / 2, 0)[1] - 8), "machine", fill=(110, 108, 100), font=font)
    draw.line([at(*p) for p in cage["upright"]], fill=(143, 139, 144), width=round(2 * size), joint="curve")
    for z, out in cage["level"]:
        x, y = at(z, out)
        draw.ellipse((x - 6, y - 6, x + 6, y + 6), fill=RED_BAR)
    # From the window's head to each level bar in turn; a bar at the head has no distance to write.
    stations, walked = [cage["upright"][0], *cage["level"]], 0.0
    for ((z0, out0), (z1, out1)), apart in zip(itertools.pairwise(stations), cage["apart"], strict=True):
        long, walked = math.dist((z0, out0), (z1, out1)), walked + apart
        if not apart:
            continue
        step = f"{apart * CM:.0f} cm"
        if max(out0, out1) < 3 and z0 - z1 > long / 2:  # the flat part has its distances behind the wall, clear of the box's
            draw.text((108, at((z0 + z1) / 2, 0)[1]), step, fill=INK, font=font, anchor="rm")
            continue
        (z, out), (down, outward) = on_the_bar(cage["upright"], walked - apart / 2)
        aside = (outward, -down)  # from the bar away from the machine, as a height and a distance from the wall
        x, y = at(z + aside[0] * 1.8, out + aside[1] * 1.8)
        draw.text((x, y), step, fill=INK, font=font, anchor="lm" if aside[1] > 0.5 else "mb" if aside[0] > 0 else "mt")
    furthest = max(out for _z, out in cage["upright"])
    draw.text((8, high - 24), f"Red: the level bars. The cage stands {furthest * CM:.0f} cm out of the wall.", fill=INK, font=font)
    return made


def models():
    """The three models alone: beside each its photograph, seen from the side, from straight in front and in section, and
    from the side the set before it, with a level bar every 21 cm."""
    font, high = ImageFont.load_default(size=16), 640
    sections = json.loads((HERE / "models/sections.json").read_text(encoding="utf-8"))
    rows = []
    for (kind, title), (_title, photograph, box, *_rest) in zip(KINDS, AFTER, strict=False):
        cut = Image.open(PHOTOGRAPHS / f"ac-cage-{photograph}-01.jpg").convert("RGB").crop(box)
        cut.thumbnail((480, high), Image.Resampling.LANCZOS)
        if cut.height < high:
            cut = cut.resize((min(480, round(cut.width * high / cut.height)), min(high, round(cut.height * 480 / cut.width))))
        seen = []
        for folder, view in (("models", "side"), ("models", "front"), ("every-21-cm", "side")):
            picture = Image.open(HERE / f"{folder}/{view}_{kind}.png").convert("RGB").crop((76, 0, 436, 512))
            seen.append(picture.resize((round(360 * high / 512), high), Image.Resampling.LANCZOS))
        rows.append((title, [cut, *seen[:2], section(sections[kind], high), seen[2]]))
    wide = [480, 450, 450, 430, 450]
    heads = ("The photograph", "As on the photograph, from the side", "Straight from the front", "In section, wall on the left",
             "A bar every 21 cm, from the side")  # fmt: skip
    made = Image.new("RGB", (sum(wide) + 16 * 6, 34 + len(rows) * (high + 40)), PAPER)
    draw = ImageDraw.Draw(made)
    for n, (title, pictures) in enumerate(rows):
        y = 34 + n * (high + 40)
        draw.text((16, y + 4), title[0].upper() + title[1:], fill=INK, font=font)
        for k, picture in enumerate(pictures):
            x = 16 + sum(wide[:k]) + 16 * k
            if n == 0:
                draw.text((x, 8), heads[k], fill=INK, font=font)
            made.paste(picture, (x, y + 28))
    return made


def in_few_colors(picture):
    """`picture` in 256 colors, one of them the red of a section's level bars, which is too little of it to be kept by
    itself."""
    palette = picture.quantize(255).getpalette()[: 255 * 3]
    chosen = Image.new("P", (1, 1))
    chosen.putpalette([*palette, *RED_BAR])
    return picture.quantize(palette=chosen, dither=Image.Dither.NONE)


# What `bars.py` finds of the level bars at the game's size, said over each cage's row.
AT_THE_GAMES_SIZE = {
    "box": "Faint: the bar where the flat bars meet the box, the one across its top and the one at its front's upper edge"
    " (each over two rows, before the white machine).",
    "mesh": "The black frame outlines screen and box; the diamonds are a checker of pixels, and the screen's bar is faint.",
    "belly": "All but gone: the third level bar, before the machine. The first two are faint, each over two rows.",
}


def marked(parts, kind, times=12):
    """A caged window so many times as large, with a tick at both sides where each of its level bars falls in the picture."""
    place = json.loads((FAMILY / "places.json").read_text(encoding="utf-8"))[f"window_dark_cooler_{kind}"]
    _x, top, _wide, high = place["openings"][0]
    sill = place["ground_point"][1] + top + high  # the row of the window's foot
    cos, sin = math.cos(math.radians(PITCH)), math.sin(math.radians(PITCH))
    window = on_a_wall(parts, parts.picture(f"window_dark_cooler_{kind}"), YELLOW, 1)
    west, head = 17, 10
    made = window.crop((west, head, BAY - west, 62)).resize(((BAY - 2 * west) * times, (62 - head) * times),
                                                           Image.Resampling.NEAREST).convert("RGB")  # fmt: skip
    draw = ImageDraw.Draw(made)
    sections = json.loads((HERE / "models/sections.json").read_text(encoding="utf-8"))
    for z, out in sections[kind]["level"]:
        y = (sill - (z * cos - out * sin) - head) * times
        for x in (0, made.width - 22):
            draw.rectangle((x, y - 2, x + 22, y + 2), fill=RED_BAR)
    return made


def in_the_game(parts):
    """Each cage as its photograph, as its model from the side, and as the game has it: beside a plain barred window of its
    house on three walls, three times as large and at the game's size."""
    font, rows = ImageFont.load_default(size=16), []
    walls = (RED, YELLOW, BROWN)
    plain = parts.picture("window_dark_cat_bars")
    high = len(walls) * 210 + (len(walls) - 1) * 8
    for (kind, title), (_title, photograph, box, *_rest) in zip(KINDS, AFTER, strict=False):
        cut = Image.open(PHOTOGRAPHS / f"ac-cage-{photograph}-01.jpg").convert("RGB").crop(box)
        cut = cut.resize((round(cut.width * high / cut.height), high), Image.Resampling.LANCZOS)
        model = Image.open(HERE / f"models/side_{kind}.png").convert("RGB").crop((76, 0, 436, 512))
        model = model.resize((round(360 * high / 512), high), Image.Resampling.LANCZOS)
        pairs = [on_one_house(parts, plain, parts.picture(f"window_dark_cooler_{kind}"), color, 3) for color in walls]
        game = Image.new("RGB", (pairs[0].width, high), PAPER)
        for k, pair in enumerate(pairs):
            game.paste(pair, (0, k * 218))
        rows.append((f"{title[0].upper()}{title[1:]}. {AT_THE_GAMES_SIZE[kind]}", [cut, model, game, marked(parts, kind)]))
    wide = [max(pictures[k].width for _title, pictures in rows) for k in range(4)]
    heads = ("The photograph", "The model from the side", "In the game, three times as large and at its size (right)",
             "Twelve times, a tick per level bar")  # fmt: skip
    made = Image.new("RGB", (sum(wide) + 16 * 5, 34 + len(rows) * (high + 40)), PAPER)
    draw = ImageDraw.Draw(made)
    for n, (title, pictures) in enumerate(rows):
        y = 34 + n * (high + 40)
        draw.text((16, y + 4), title, fill=INK, font=font)
        for k, picture in enumerate(pictures):
            x = 16 + sum(wide[:k]) + 16 * k
            if n == 0:
                draw.text((x, 8), heads[k], fill=INK, font=font)
            made.paste(picture, (x, y + 28))
    return made


def charred(parts):
    """A burnt house with machines through its wall, a column with its grille below and one above without, at the
    game's size and three times as large."""
    column = ("window_burnt_bars", "window_burnt", "window_burnt_top")
    machines = [(bay, 1, "wall_cooler_caged_burnt") for bay in (0, 2)]
    machines += [(bay, 2, "wall_cooler_burnt") for bay in (0, 2)]
    pictures = [
        (title, front(parts, color, [column, column, column], machines, burnt=True))
        for title, color in (("burnt, on red brick", RED), ("on yellow", YELLOW))
    ]
    return with_the_games_size(pictures, 2, 3)


def with_the_games_size(pictures, across, times):
    """Titled pictures so many times as large, over the same at the game's size."""
    large, small = titled(pictures, across, times), titled(pictures, across)
    made = Image.new("RGB", (max(large.width, small.width), large.height + small.height), PAPER)
    made.paste(large, (0, 0))
    made.paste(small, (0, large.height))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--parts", type=Path, help="a folder of rendered parts, read before the installed ones")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the sheets go to")
    options = parser.parse_args()
    parts = Parts(options.parts)
    options.out.mkdir(parents=True, exist_ok=True)
    in_few_colors(in_the_game(parts)).save(options.out / "game-pictures-from-the-models.png", optimize=True)
    in_few_colors(models()).save(options.out / "models-as-on-the-photographs.png", optimize=True)
    cages(parts).save(options.out / "cages.png", optimize=True)
    beside(parts).save(options.out / "beside.png", optimize=True)
    charred(parts).save(options.out / "burnt.png", optimize=True)
    one = [("the three cages, with a lit and a dark barred window between", five_bays(parts))]
    with_the_games_size(one, 1, 2).save(options.out / "the-cages-now.png", optimize=True)
    houses = fronts(parts)
    titled(houses, 4).save(options.out / "fronts.png", optimize=True)
    titled(houses, 2, 2).save(options.out / "fronts-large.png", optimize=True)


if __name__ == "__main__":
    main()
