"""Puts the windows with cooling machines beside the ones they take the place of, and on whole fronts.

    uv run python sheet.py [--parts DIR] [--out DIR]

Run from the root of the repository. The parts are read from `art/illustrated/house-fronts/`, and from `--parts` first
where it has them; `before/` beside this file has the two pictures there were. It writes `cages.png`, each kind at the
game's size and four times as large, by day and with its lamp on; `beside.png`, each cage beside a cut-out of the
photograph it is after, from `docs/reference/`; `burnt.png`, the machines through the wall of a burnt house
between its charred windows; and `fronts.png` with `fronts-large.png`, six houses at the game's size
and twice as large. Nothing here is a capture of the game.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
FAMILY = HERE.parents[2] / "art/illustrated/house-fronts"
PHOTOGRAPHS = HERE.parents[2] / "docs/reference"
BAY = FLOOR = 64
YELLOW, RED, BROWN = "c2a06a", "a45c48", "8d6b55"
PAPER, INK, WALK = (238, 234, 226), (40, 36, 40), (164, 152, 136)
KINDS = (("box", "box at the foot"), ("mesh", "mesh"), ("belly", "bellied bars"), ("top", "box at the head"),
         ("white", "white"))  # fmt: skip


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
    books = ("window_dark_cat_bars", "window_lit_books", "window_dark_drawn")
    lamp = ("window_lit_lamp_bars", "window_dark_plant", "window_lit_kitchen")
    cat = ("window_dark_plant_bars", "window_dark_flowers", "window_lit_blind")

    def door(which):
        return (f"door_{which}", "window_lit_lamp", "window_dark_cat")

    return [
        ("box at the foot, one of the two liked most", front(parts, RED, [cooled("box"), lamp, door("green"), books, cat], [])),
        ("mesh, the other one", front(parts, YELLOW, [lamp, cooled("mesh", "lit", ("dark", "lit")), door("black"), books], [])),
        ("bellied bars", front(parts, BROWN, [cat, door("blue"), cooled("belly", "dark", (None, "dark")), books], [])),
        ("box at the head", front(parts, YELLOW, [cooled("top", "lit", ("dark", None)), door("green"), lamp, books], [])),
        ("white", front(parts, BROWN, [lamp, door("black"), books, cooled("white", "dark", ("lit", "dark"))], [])),
        ("through the wall, caged where one can reach it",
         front(parts, RED, [books, door("blue"), lamp, cat], [(2, 1, "wall_cooler_caged"), (2, 2, "wall_cooler")])),
    ]  # fmt: skip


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
    before = [("before", Image.open(HERE / f"before/window_dark_cooler{end}.png").convert("RGBA")) for end in ("_bars", "")]
    columns = [before[0], *((title, f"cooler_{kind}") for kind, title in KINDS), before[1], ("upper floor", "cooler")]
    pages = []
    for color, light in ((RED, "dark"), (YELLOW, "dark"), (BROWN, "lit")):
        row = []
        for title, what in columns:
            picture = parts.picture(f"window_{light}_{what}") if isinstance(what, str) else what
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
    ("box at the head", "box-at-the-top", (40, 96, 320, 600), "window_dark_cooler_top", YELLOW),
    ("white", "white-top", (20, 72, 396, 662), "window_dark_cooler_white", BROWN),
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
    large, small = titled(pictures, 2, 3), titled(pictures, 2)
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
    cages(parts).save(options.out / "cages.png", optimize=True)
    beside(parts).save(options.out / "beside.png", optimize=True)
    charred(parts).save(options.out / "burnt.png", optimize=True)
    houses = fronts(parts)
    titled(houses, 3).save(options.out / "fronts.png", optimize=True)
    titled(houses, 2, 2).save(options.out / "fronts-large.png", optimize=True)


if __name__ == "__main__":
    main()
