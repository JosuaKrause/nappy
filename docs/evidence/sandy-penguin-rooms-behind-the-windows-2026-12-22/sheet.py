"""Puts the rooms together for a person to look at: every look by its kind, a front of three floors whose rooms lie over
each other, and that front as a clip with a few windows that move.

    uv run python docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/sheet.py --rooms DIR [--moving DIR]

`--rooms` has the pictures of `rooms.py`, `--moving` its frames (`rooms.py --moving`). The rest of a front is taken from
`art/illustrated/house-fronts/`. Without `--moving` no clip is made. Everything is in the game's own pixels, enlarged in
hard ones.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FAMILY = HERE.parents[2] / "art/illustrated/house-fronts"
BAY = 64
PAPER, WALL, INK = (241, 238, 231, 255), (176, 138, 92), (40, 36, 44, 255)
# The kinds and their looks, each its name with its light on and off, as `src/city/window_rooms.gd` has them.
KINDS = {
    "Kitchen": [("lit_kitchen", "dark_kitchen"), ("lit_kitchen_tiles", "dark_kitchen_tiles"), ("lit_kitchen_cafe", "dark_kitchen_cafe")],
    "Bathroom": [("lit_bath_bottles", "dark_bath_bottles"), ("lit_bath_towel", "dark_bath_towel"), ("lit_bath_ribbed", "dark_bath_ribbed")],
    "Living room": [("lit_lamp", "dark_lamp"), ("lit_living_sofa", "dark_living_sofa"), ("lit_living_tv", "dark_living_tv"),
                    ("lit_plant", "dark_plant"), ("lit_flowers", "dark_flowers_lamp")],
    "Bedroom": [("lit_bedroom_lamp", "dark_bedroom_lamp"), ("lit_bedroom_sheer", "dark_bedroom_sheer"), ("lit_bedroom_child", "dark_bedroom_child")],
    "Study, office": [("lit_books", "dark_books"), ("lit_study_map", "dark_study_map"), ("lit_office_blind", "dark_office_blind")],
    "Covered": [("lit_blind", "dark_blind"), ("lit_cat", "dark_cat"), ("lit_drawn", "dark_drawn"), ("lit_flowers_cat", "dark_flowers"),
                ("lit_shutters", "dark_shutters")],
    "Cooling machine": [("lit_cooler", "dark_cooler")],
    "Tall": [("tall_lit", "tall_dark_lamp"), ("tall_lit_plant", "tall_dark")],
}  # fmt: skip


class Pictures:
    def __init__(self, rooms):
        self.rooms, self.kept = rooms, {}

    def __call__(self, name):
        if name not in self.kept:
            path = next(p for p in (self.rooms / f"{name}.png", FAMILY / f"{name}.png") if p.exists())
            self.kept[name] = Image.open(path).convert("RGBA")
        return self.kept[name]


def bricks(pictures, wide, high, color=WALL):
    made, tile = Image.new("RGBA", (wide, high)), pictures("bricks")
    for x in range(0, wide, tile.width):
        for y in range(high - tile.height, -tile.height, -tile.height):
            made.paste(tile, (x, y))
    return ImageChops.multiply(made, Image.new("RGBA", made.size, (*color, 255)))


def looks(pictures, barred, times):
    """Every look, lit over dark, a row a kind."""
    names, cell, side = ImageFont.load_default(13 * times), 48, 104
    rows = [(kind, pairs) for kind, pairs in KINDS.items() if not (barred and kind in ("Tall", "Cooling machine"))]
    wide = max(len(pairs) for _kind, pairs in rows)
    small = Image.new("RGBA", (side + 2 * wide * cell, len(rows) * 58), PAPER)
    for r, (_kind, pairs) in enumerate(rows):
        for c, pair in enumerate(pairs):
            for k, name in enumerate(pair):
                wall = bricks(pictures, 46, 56)
                window = pictures(f"window_{name}{'_bars' if barred else ''}")
                wall.alpha_composite(window.crop((9, 5, 55, 61)))
                small.paste(wall, (side + (2 * c + k) * cell + (0 if k else 2), r * 58 + 1))
    sheet = small.resize((small.width * times, small.height * times), Image.Resampling.NEAREST)
    draw = ImageDraw.Draw(sheet)
    for r, (kind, _pairs) in enumerate(rows):
        draw.text((4 * times, (r * 58 + 20) * times), kind, fill=INK, font=names)
    return sheet


# The front: from the west, what the home over home has in that column, from the ground floor up. A kitchen and a
# bathroom stand over each other nearly always; the others change floor by floor.
FRONT = [
    ["living_sofa", "living_tv", "bedroom_sheer"],
    ["kitchen", "kitchen_tiles", "kitchen_cafe"],
    ["bath_ribbed", "bath_bottles", "bath_towel"],
    [None, "books", "cat"],
    ["kitchen_tiles", "kitchen_cafe", "plant"],
    ["study_map", "bedroom_lamp", "living_sofa"],
]
# Half of its windows, as (column, floor).
LIT = {(0, 1), (0, 2), (1, 1), (2, 0), (2, 2), (3, 1), (4, 0), (4, 2), (5, 1)}
FLOORS = 3


def front(pictures, lit, moved=None):
    """The front, the windows of `lit` alone with their lamps on, and with none the house door's lamp off too. `moved` gives
    a window another picture."""
    wide, high, over = len(FRONT) * BAY, FLOORS * BAY, 14
    made = Image.new("RGBA", (wide, high + over + 16), (150, 141, 128, 255))
    made.paste(bricks(pictures, wide, high), (0, over))
    foot = over + high

    def lay(name, bay, floor, ground):
        picture = pictures(name) if isinstance(name, str) else name
        x, y = bay * BAY - ground[0], foot - floor * BAY - ground[1]
        left, top = max(0, -x), max(0, -y)
        made.alpha_composite(picture.crop((left, top, picture.width, picture.height)), (x + left, y + top))

    for bay in range(len(FRONT)):
        lay("plinth", bay, 0, (0, 12))
        for floor in range(FLOORS):
            if floor:
                lay("course", bay, floor - 1, (0, 68))
            what = FRONT[bay][floor]
            if what is None:
                lay("door_black" if lit else "door_black_dark", bay, floor, (0, 84))
                continue
            name = f"{'lit' if (bay, floor) in lit else 'dark'}_{what}"
            picture = (moved or {}).get((bay, floor)) or f"window_{name}{'' if floor else '_bars'}"
            lay(picture, bay, floor, (0, 66))
        lay("cornice", bay, FLOORS, (0, 12))
    return made


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def beside(top, under, gap=10):
    made = Image.new("RGBA", (max(top.width, under.width), top.height + gap + under.height), PAPER)
    made.paste(top, (0, 0))
    made.paste(under, (0, top.height + gap))
    return made


def clip(pictures, moving, out):
    """Twelve seconds of the half lit front: a television, a curtain in the draft, a cat's tail, and a light that goes on."""
    frames = []
    television = [
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        1,
        1,
        1,
        1,
        1,
        2,
        2,
        2,
        2,
        2,
        2,
        2,
        2,
        2,
        3,
        3,
        3,
        3,
        0,
        0,
        0,
        0,
        0,
        0,
        2,
        2,
        2,
        2,
    ]
    for n in range(96):  # eight a second
        lit = set(LIT) - {(5, 1)}
        if n >= 40:
            lit.add((5, 1))
        moved = {(0, 1): moving(f"living_tv_{television[n % len(television)]}")}
        if 20 <= n < 52:  # one breath of wind, out and back
            moved[(0, 2)] = moving(f"bedroom_sheer_{((n - 20) // 4) % 8}")
        if 56 <= n < 88:
            moved[(3, 2)] = moving(f"cat_{((n - 56) // 2) % 8}")
        else:
            moved[(3, 2)] = moving("cat_0")
        frames.append(enlarged(front(pictures, lit, moved), 2).convert("RGB"))
    # One table of colors for all frames, the moving windows as large in its count as the front, or theirs are lost.
    count = Image.new("RGB", frames[60].size)
    for n, name in enumerate(("living_tv_0", "living_tv_1", "living_tv_2", "bedroom_sheer_2", "cat_2")):
        count.paste(enlarged(moving(name).crop((18, 12, 46, 48)), 5).convert("RGB"), (n * 142, 0))
    both = Image.new("RGB", (count.width, 2 * count.height))
    both.paste(frames[60], (0, 0))
    both.paste(count, (0, count.height))
    palette = both.quantize(255, dither=Image.Dither.NONE)
    made = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    made[0].save(out, save_all=True, append_images=made[1:], duration=125, loop=0, optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, default=FAMILY, help="the folder with the pictures of rooms.py")
    parser.add_argument("--moving", type=Path, help="the folder with its frames")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the sheets go to")
    options = parser.parse_args()
    pictures = Pictures(options.rooms)
    for barred, name in ((False, "second-looks"), (True, "second-looks-behind-bars")):
        for times, end in ((1, ""), (2, "-twice")):
            looks(pictures, barred, times).convert("RGB").save(options.out / f"{name}{end}.png", optimize=True)
    both = beside(front(pictures, set()), front(pictures, LIT))
    both.convert("RGB").save(options.out / "second-front.png", optimize=True)
    enlarged(both, 2).convert("RGB").save(options.out / "second-front-twice.png", optimize=True)
    if options.moving:
        clip(pictures, Pictures(options.moving), options.out / "front-moving.gif")


if __name__ == "__main__":
    main()
