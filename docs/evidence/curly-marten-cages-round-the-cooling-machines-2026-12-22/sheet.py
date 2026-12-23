"""Puts the windows with cooling machines beside the barred windows of their house, beside the ones there were, and on
whole fronts.

    uv run python sheet.py [--parts DIR] [--out DIR]

Run from the root of the repository. The parts are read from `art/illustrated/house-fronts/`, and from `--parts` first
where it has them; `before/` beside this file has the three cages as they were in black iron, and `gray-wire/` the mesh
as `cages.py --gray-wire` renders it, which the game does not have. `turned/` has the models seen from the side
(`cages.py --turned`). It writes `beside-the-bars.png`, each cage beside a barred window of its house as it was first, as it
was when it was flat (read out of git) and as it is, four times as large and at the game's size, over the models
seen from the side; `mesh-wire.png`, the mesh with black and with gray wire, five times as large and at the game's size;
`cages.png`, each kind at the game's size and four times as large, by day and with its lamp on; `beside.png`, each cage
beside a cut-out of the photograph it is after, from `docs/reference/`;
`burnt.png`, the machines through the wall of a burnt house between its charred windows; and `fronts.png` with
`fronts-large.png`, four houses at the game's size and twice as large. Nothing here is a capture of the game.
"""

import argparse
import io
import subprocess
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
    books = ("window_dark_cat_bars", "window_lit_books", "window_dark_drawn")
    lamp = ("window_lit_lamp_bars", "window_dark_plant", "window_lit_kitchen")
    cat = ("window_dark_plant_bars", "window_dark_flowers", "window_lit_blind")

    def door(which):
        return (f"door_{which}", "window_lit_lamp", "window_dark_cat")

    return [
        ("box at the foot", front(parts, RED, [cooled("box"), lamp, door("green"), books, cat], [])),
        ("mesh", front(parts, YELLOW, [lamp, cooled("mesh", "lit", ("dark", "lit")), door("black"), books], [])),
        ("bellied bars", front(parts, BROWN, [cat, door("blue"), cooled("belly", "dark", (None, "dark")), books], [])),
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
# The flat cages, which the player turned down, are in no folder: the head of the pull request that had them (#2675).
FLAT = "4fae7ac14e0f89a7dda0c99a6646f24a5f03539b"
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


def flat(name):
    """A caged window as it was when its machine stood hardly out of the wall."""
    path = f"{FAMILY.relative_to(HERE.parents[2])}/{name}.png"
    told = subprocess.run(["git", "show", f"{FLAT}:{path}"], cwd=HERE, capture_output=True, check=True)
    return Image.open(io.BytesIO(told.stdout)).convert("RGBA")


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


def beside_the_bars(parts):
    """Each cage beside a barred window of its house: the first one, the flat one and the one there is; and under them the
    three models seen from the side."""
    rows = []
    for kind, light, barred, color, line in (
        ("box", "dark", "dark_cat", RED, "Box at the foot: does it stand out of the wall at once, and stay between the sides of its window?"),
        ("mesh", "lit", "lit_books", YELLOW, "Mesh: does it stand out of the wall at once, and stay between the sides of its window?"),
        ("belly", "dark", "dark_plant", BROWN, "Bellied bars: do they come out toward the street, and stay between the sides of the window?"),
    ):  # fmt: skip
        name, plain = f"window_{light}_cooler_{kind}", parts.picture(f"window_{barred}_bars")
        before = Image.open(HERE / f"before/{name}.png").convert("RGBA")
        states = (before, flat(name), parts.picture(name))
        rows.append((line, [on_one_house(parts, plain, caged, color, 4) for caged in states]))
    made = compared(rows, ("First: too wide", "Then: flat (turned down)", "Now"))
    seen = [Image.open(HERE / f"turned/turned_{kind}.png").convert("RGB") for kind, _title in KINDS]
    sheet = Image.new("RGB", (made.width, made.height + seen[0].height + 40), PAPER)
    sheet.paste(made, (0, 0))
    line = "The three models as they are now, seen from the side: how far each stands out of the wall. The game never shows them so."
    ImageDraw.Draw(sheet).text((16, made.height + 4), line, fill=INK, font=ImageFont.load_default(size=15))
    for k, picture in enumerate(seen):
        named = (picture.width - 124, picture.height - 28)
        ImageDraw.Draw(picture).text(named, KINDS[k][1], fill=PAPER, font=ImageFont.load_default(size=15))
        sheet.paste(picture, (16 + k * (made.width - 16) // 3, made.height + 26))
    return sheet


def wires(parts):
    """The mesh with its wire in black, as the game has it, and in the gray of the bars."""
    rows = []
    for light, barred, color, line in (
        ("dark", "dark_cat", RED, "By day: where does one still see the diamonds?"),
        ("lit", "lit_books", YELLOW, "With the lamp on"),
    ):
        name, plain = f"window_{light}_cooler_mesh", parts.picture(f"window_{barred}_bars")
        gray = Image.open(HERE / f"gray-wire/{name}.png").convert("RGBA")
        rows.append((line, [on_one_house(parts, plain, caged, color) for caged in (parts.picture(name), gray)]))
    return compared(rows, ("Black wire in a gray frame (the one installed)", "Gray wire, a little thicker, and a darker machine behind it"))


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
    beside_the_bars(parts).save(options.out / "beside-the-bars.png", optimize=True)
    wires(parts).save(options.out / "mesh-wire.png", optimize=True)
    cages(parts).save(options.out / "cages.png", optimize=True)
    beside(parts).save(options.out / "beside.png", optimize=True)
    charred(parts).save(options.out / "burnt.png", optimize=True)
    houses = fronts(parts)
    titled(houses, 4).save(options.out / "fronts.png", optimize=True)
    titled(houses, 2, 2).save(options.out / "fronts-large.png", optimize=True)


if __name__ == "__main__":
    main()
