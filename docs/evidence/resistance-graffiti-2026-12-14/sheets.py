"""Shows the resistance's graffiti in four pairs of colors on walls, posters and the delivery truck.

    uv run python sheets.py --truck DIR --before DIR --scratch DIR --out DIR

Run from the repository root. The layers are the SVGs in `layers/` beside this script, which `spray.py` writes;
`--before` holds the twelve of the first round, for the pictures that put the old beside the new, and `--truck` what the
boxy delivery truck's `boxy_truck.py` wrote for a clean truck. Everything drawn as an SVG is rendered with the game's
own parser (`tools/svg-preview.sh`) into `--scratch`.

A piece is put together as the game would draw it: the outline multiplied by its tint, the fill by its own and laid
over it. A scene is made at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard
pixels; nothing here is finer than the game. The street, the cars and the people are drawn by the plain van's
`compose.py` (brisk-toad), run from its own folder. `numbers.json` has what was measured on the way.
"""

import argparse
import colorsys
import importlib.util
import itertools
import json
import subprocess
from pathlib import Path

import spray
from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
PLAIN = HERE.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("plain_compose", PLAIN)
plain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plain)
police, kit = plain.police, plain.kit
TILE, ZOOM, HARD = plain.TILE, plain.ZOOM, plain.HARD

SIGNS = {"sprout": "the sprout", "closed_eye": "the closed eye", "two_birds": "the two birds"}
# Fill and outline, and why a pair was turned down.
PAIRS = {
    "pink": ("c4708f", "9fcab0"),
    "lilac": ("a985d0", "2f8460"),
    "green": ("2f6b50", "e8a9c0"),
    "lime": ("9fbe50", "74307a"),
}
PAIR_NAMES = {
    "pink": "pink in pale green",
    "lilac": "lilac in green",
    "green": "dark green in rose",
    "lime": "lime in purple",
}
LILAC_OUTLINES = (
    (("a985d0", "2f8460"), "in green, taken"),
    (("a985d0", "d3dfa0"), "in pale lime: like the rim round a danger"),
    (("a985d0", "6b3a24"), "in brown: lost on the brick"),
)
# The player turned down the first as the first round drew it.
PLUM = (("a985d0", "4a2a6e"), "lilac in plum, the first round:\nit looked shaded, a modeled sculpture")
TURNED_DOWN = (
    (("7b4bb5", "d6dc9a"), "violet in pale yellow:\nthe rim round a danger"),
    (("a6d04a", "3d2a52"), "brighter lime in plum:\nnear a traffic light's green"),
    (("48a99a", "5b2340"), "turquoise in wine red:\nnear the arrows' blue"),
    (("48a99a", "ecb9a8"), "turquoise in peach:\nnear the arrows' blue"),
)
DRAWN = (
    "buildings/wall",
    "buildings/wall_base",
    "buildings/wall_edge_e",
    "buildings/wall_edge_w",
    "buildings/window_dark",
    "buildings/window_lit",
    "buildings/entrance_door",
    "buildings/power_station_wall",
    "events/posters/poster_uniform",
    "events/posters/poster_leader",
    "buildings/storefront_a_shuttered",
    "props/chalk_mark",
    "props/chalk_mark_touched",
)
# `Palette._ROOFS`, whose shade a wall is, `Palette.burnt_wall()`, and the two lights.
ROOFS = ("c2a179", "b08968", "a8907a", "cbb391", "9d7f68", "bda386")
DUSK = (0.52, 0.54, 0.74)
# Where a piece lies: on a wall or a poster, the corner of its canvas from the corner of a ground floor's cell, whose
# middle is then the middle of the sheet; and on the truck's picture.
ON_WALL, ON_TRUCK = (0, -4), (3, 20)
# Where a piece of the first round lies on a wall.
BEFORE_ON_WALL = (-3, -7)


def rgb(code):
    return tuple(bytes.fromhex(code))


def wall_color(roof):
    return tuple(round(v * 0.58) for v in rgb(roof))


def burnt_wall(roof):
    return tuple(round(v + (ash - v) * 0.62) for v, ash in zip(wall_color(roof), rgb("5b5550"), strict=True))


def tinted(picture, color):
    return ImageChops.multiply(picture, Image.new("RGBA", picture.size, (*color, 255)))


class Art:
    """Everything that is drawn as an SVG, at one pixel for a pixel, and the truck."""

    def __init__(self, scratch, truck, before):
        sources = [Path("art") / f"{name}.svg" for name in DRAWN] + sorted((HERE / "layers").glob("*.svg"))
        for folder, drawn in ((scratch, sources), (scratch / "before", sorted(before.glob("*.svg")))):
            command = ["tools/svg-preview.sh", "--out", folder, "--scale", "1", *drawn]
            subprocess.run([str(part) for part in command], check=True, stdout=subprocess.DEVNULL)
        self.scratch, self.folder = scratch, truck
        self.report = json.loads((truck / "report.json").read_text(encoding="utf-8"))

    def get(self, name):
        return Image.open(self.scratch / f"{name}@1x.png").convert("RGBA")

    def piece(self, sign, size, pair, before=False):
        """A look: the outline in its tint, and over it the fill in its own. A pair is its name, or two colors."""
        fill, outline = (rgb(code) for code in PAIRS.get(pair, pair))
        stem = f"before/{sign}_{size}" if before else f"{sign}_{size}"
        made = tinted(self.get(f"{stem}_outline"), outline)
        made.alpha_composite(tinted(self.get(f"{stem}_fill"), fill))
        return made

    def truck(self, look=None, heading="east", before=False):
        """The clean truck, with a look on its side; heading west it is mirrored with all that is on it, as the game
        mirrors a picture."""
        made = Image.open(self.folder / "boxy_truck_east.png").convert("RGBA")
        if look:
            made.alpha_composite(self.piece(look[0], "truck", look[1], before), ON_TRUCK)
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if heading == "west" else made

    def park(self, scene, at, look=None, heading="east", before=False):
        anchor = self.report["shadow"]["anchor"]
        shadow = Image.open(self.folder / "shadow" / f"boxy_truck_{heading}.png").convert("RGBA")
        police.shade(scene, shadow, (at[0] - anchor[0], at[1] - anchor[1]))
        made = self.truck(look, heading, before)
        kit.stand(scene, made, at, (made.width / 2, made.height))

    def front(self, scene, corner, columns, color, plan, edges=True):
        """A building's lowest two rows of wall, `plan` its windows by column; its corner in pixels of the game."""
        x0, y0 = corner
        for column in range(columns):
            for row in (0, 1):
                self.lay(scene, tinted(self.get("wall"), color), (x0 + column * TILE, y0 + row * TILE))
            if column in plan:
                self.lay(scene, self.get(plan[column]), (x0 + column * TILE, y0))
            self.lay(scene, self.get("wall_base"), (x0 + column * TILE, y0 + TILE))
        if edges:
            for row in (0, 1):
                self.lay(scene, self.get("wall_edge_w"), (x0, y0 + row * TILE))
                self.lay(scene, self.get("wall_edge_e"), (x0 + (columns - 1) * TILE, y0 + row * TILE))

    def lay(self, scene, picture, corner):
        kit.lay(
            scene,
            picture.resize((picture.width * ZOOM, picture.height * ZOOM), HARD),
            (corner[0] * ZOOM, corner[1] * ZOOM),
        )

    def spray(self, scene, cell, look, before=False):
        """A look on a wall or a poster: over the ground floor's cell whose corner is at `cell`."""
        across, down = BEFORE_ON_WALL if before else ON_WALL
        self.lay(scene, self.piece(look[0], "wall", look[1], before), (cell[0] + across, cell[1] + down))


def titled(size, title, lines=()):
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(16, kit.SOFT)(pen, (12, 42 + 20 * n), words)
    return page, pen


def wall_scene(art, columns, looks, posters=(), wide=36, before=False):
    """A ground floor with a look on every place, `wide` pixels from one to the next, over a poster where one is
    named; as high as a row of it and what stands in front."""
    cells = -(-columns * wide // TILE)
    scene = Image.new("RGBA", (cells * TILE * ZOOM, 2 * TILE * ZOOM))
    art.front(scene, (0, 0), cells, wall_color(ROOFS[0]), {}, False)
    for n, look in enumerate(looks):
        cell = (2 + n * wide, TILE)
        if n < len(posters) and posters[n]:
            art.lay(scene, art.get(posters[n]), cell)
        if look:
            art.spray(scene, cell, look, before)
    return scene.crop([v * ZOOM for v in (0, 22, columns * wide, 2 * TILE)])


def truck_scene(art, looks, heading="east", before=False):
    """Trucks beside each other on the sidewalk, each with a look."""
    scene = police.ground((52 * len(looks) + TILE, 2 * TILE), lambda _x, _y: "sidewalk")
    for n, look in enumerate(looks):
        art.park(scene, (26 + n * 52, 50), look, heading, before)
    return scene.crop([v * ZOOM for v in (0, 2, 52 * len(looks), 56)])


SHEETS = ("poster_uniform", "poster_leader")


def looks(path, art, times, title):
    """Every sign in every pair: on a wall, over a poster and on the truck; the small one over both posters and with
    the truck heading west as well."""
    gap, side, head = 8, 150, 84
    rows = []
    for pair in PAIRS:
        three = [(sign, pair) for sign in SIGNS]
        first = wall_scene(art, 3, three)
        if times > 1:
            scenes = [first, wall_scene(art, 3, three, (SHEETS[0], SHEETS[1], SHEETS[0]))]
        else:
            scenes = [first, wall_scene(art, 6, [look for look in three for _ in SHEETS], SHEETS * 3)]
        rows.append(
            [*scenes, *(truck_scene(art, three, way) for way in (("east",) if times > 1 else ("east", "west")))]
        )
    words = ("on a wall", "over the regime's posters", "on the truck", "heading west")
    high = max(scene.height for scene in rows[0]) * times
    wide = side + sum(scene.width * times + gap for scene in rows[0])
    page, pen = titled((wide, head + len(rows) * (high + gap)), title)
    for row, (pair, scenes) in enumerate(zip(PAIRS, rows, strict=True)):
        x, y = side, head + row * (high + gap)
        kit.writer(15)(pen, (12, y + 6), PAIR_NAMES[pair])
        for n, (word, code) in enumerate(zip(("fill", "outline"), PAIRS[pair], strict=True)):
            top = y + 34 + n * 28
            pen.rectangle([12, top, 34, top + 20], fill=f"#{code}")
            kit.writer(13, kit.SOFT)(pen, (40, top + 3), f"{word} {code}")
        for word, scene in zip(words, scenes, strict=False):
            if not row:
                kit.writer(15)(pen, (x, head - 8), word, "ls")
            page.paste(police.enlarged(scene, times), (x, y))
            x += scene.width * times + gap
    kit.keep(page, path)


def sprouts(path, art):
    """The first round's sprout beside the one drawn now, in every pair, large and at the size on screen."""
    gap, head, times = 10, 84, 2
    rounds = (("the first round", True), ("now", False))
    page = None
    for row, pair in enumerate(PAIRS):
        x = gap
        for said, before in rounds:
            look = ("sprout", pair)
            parts = (wall_scene(art, 1, [look], wide=40, before=before), truck_scene(art, [look], before=before))
            if page is None:
                high = max(part.height for part in parts) * times
                one = sum(part.width * (times + 1) + 2 * gap for part in parts)
                page, pen = titled(
                    (gap + 2 * (one + gap), head + len(PAIRS) * (high + gap)),
                    "The sprout of the first round and the one drawn now, large and at the size on screen",
                )
            if not row:
                kit.writer(20)(pen, (x, head - 8), said, "ls")
            for part in parts:
                for scale in (times, 1):
                    page.paste(police.enlarged(part, scale), (x, head + row * (high + gap)))
                    x += part.width * scale + gap
            x += gap
    kit.keep(page, path)


def sizes(path, art):
    """The size of the first round on a wall and over the posters, and the size of now under it."""
    gap, head, times = 8, 78, 2
    three = [(sign, "pink") for sign in SIGNS]
    rows = []
    for before in (True, False):
        bare = wall_scene(art, 3, three, wide=40, before=before)
        rows.append((bare, wall_scene(art, 6, [k for k in three for _ in SHEETS], SHEETS * 3, 40, before)))
    high = rows[0][0].height * times
    wide = sum(scene.width * times + gap for scene in rows[0])
    page, pen = titled(
        (wide + gap, head + 2 * (high + 34)), "On a wall and over posters: the first size and the size now"
    )
    for row, (scenes, words) in enumerate(zip(rows, ("the first round", "now"), strict=True)):
        x, y = gap, head + row * (high + 34)
        kit.writer(18)(pen, (x, y - 8), words, "ls")
        for scene in scenes:
            page.paste(police.enlarged(scene, times), (x, y))
            x += scene.width * times + gap
    kit.keep(page, path)


def swatches(path, art, title, pairs, columns):
    """Pairs of colors as they come out on a wall, the dark poster and the truck, each with its words under it. The plum
    one is laid in the layers of its own round."""
    gap, head, times = 10, 52, 2
    page = None
    for n, (pair, words) in enumerate(pairs):
        before = pair == PLUM[0]
        parts = (
            wall_scene(art, 2, [("sprout", pair), ("closed_eye", pair)], (None, SHEETS[0]), 38, before),
            truck_scene(art, [("sprout", pair)], before=before),
        )
        if page is None:
            cell = (sum(part.width * times for part in parts) + 4, max(part.height for part in parts) * times + 46)
            rows = -(-len(pairs) // columns)
            page, pen = titled((gap + columns * (cell[0] + gap), head + rows * (cell[1] + gap)), title)
        x, y = gap + n % columns * (cell[0] + gap), head + n // columns * (cell[1] + gap)
        kit.writer(15)(pen, (x, y + cell[1] - 42), words)
        for part in parts:
            page.paste(police.enlarged(part, times), (x, y))
            x += part.width * times + 4
    kit.keep(page, path)


def layers(path, art):
    """The two layers of every piece as they are in the files, and laid over each other in their tints."""
    times, gap, head = 5, 10, 84
    wide = art.get("sprout_wall_fill").width * times
    heights = [art.get(f"sprout_{size}_fill").height * times for size in ("wall", "truck")]
    columns = ("the outline, first", "the fill, over it", *PAIR_NAMES.values())
    page, pen = titled(
        (gap + len(columns) * (wide + gap), head + 3 * (sum(heights) + 2 * gap)),
        "The two layers as they are in the files, and tinted one over the other",
        ("Each sign for a wall and, under it, for the truck. In the game's own pixels, five times enlarged.",),
    )
    for column, words in enumerate(columns):
        kit.writer(16)(pen, (gap + column * (wide + gap), head - 6), words, "ls")
    y = head
    for sign, size in itertools.product(SIGNS, ("wall", "truck")):
        parts = [art.get(f"{sign}_{size}_{part}") for part in ("outline", "fill")]
        parts += [art.piece(sign, size, pair) for pair in PAIRS]
        for column, part in enumerate(parts):
            ground = "#6f6a72" if column < 2 else ("#715d46" if size == "wall" else "#6b7b90")
            under = Image.new("RGBA", part.size, ground)
            under.alpha_composite(part)
            page.paste(police.enlarged(under, times), (gap + column * (wide + gap), y))
        y += parts[0].height * times + gap
    kit.keep(page, path)


def grounds(path, art):
    """The four pairs on every color of wall, a burnt one, the power station, both posters and the truck, each by day
    and at dusk."""
    cells = [(f"wall {n + 1} of 6", wall_color(roof), "wall", None) for n, roof in enumerate(ROOFS)]
    cells += [
        ("a burnt building", burnt_wall(ROOFS[0]), "wall", None),
        ("the power station's steel", (255, 255, 255), "power_station_wall", None),
        ("the dark poster", wall_color(ROOFS[0]), "wall", SHEETS[0]),
        ("the leader's poster", wall_color(ROOFS[0]), "wall", SHEETS[1]),
    ]
    signs = ("sprout", "closed_eye", "two_birds", "sprout")
    scenes = []
    for name, color, cladding, poster in cells:
        scene = Image.new("RGBA", (5 * TILE * ZOOM, 2 * TILE * ZOOM))
        for n in range(10):
            art.lay(scene, tinted(art.get(cladding), color), (n % 5 * TILE, n // 5 * TILE))
        for n, (sign, pair) in enumerate(zip(signs, PAIRS, strict=True)):
            if poster:
                art.lay(scene, art.get(poster), (2 + n * 36, 10))
            art.spray(scene, (2 + n * 36, 10), (sign, pair))
        scenes.append((name, scene.crop([v * ZOOM for v in (0, 2, 148, 44)])))
    both = list(PAIRS)
    scenes.append(("the truck", truck_scene(art, [("sprout", pair) for pair in both]).crop((0, 20, 416, 108))))
    scenes.append(("the truck", truck_scene(art, [("two_birds", pair) for pair in both]).crop((0, 20, 416, 108))))
    gap, head, columns = 8, 70, 2
    wide, high = 416, 88
    page, pen = titled(
        (gap + columns * 2 * (wide + gap), head + 6 * (high + 30)),
        "The four pairs on every ground, by day and at dusk, at the size on screen",
    )
    for n, (name, scene) in enumerate(scenes):
        x, y = gap + n % columns * 2 * (wide + gap), head + n // columns * (high + 30)
        kit.writer(15)(pen, (x, y - 6), name, "ls")
        for light in ((1.0, 1.0, 1.0), DUSK):
            page.paste(tinted(scene, tuple(round(v * 255) for v in light)).convert("RGB"), (x, y))
            x += scene.width + gap
    kit.keep(page, path)


def town(art, sprayed):
    """A street with two buildings and an alley, and what the resistance sprayed there after a task or two."""
    size = (18 * TILE, 9 * TILE)

    rows = ("alley", "alley", "sidewalk", "sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n")
    rows += ("sidewalk_kerb_n", "sidewalk")

    def names(x, y):
        return "alley" if y == 2 and x in (8, 9) else rows[y]

    scene = police.ground(size, names)
    first = dict.fromkeys((0, 1, 2, 3, 5, 6), "window_dark") | {4: "window_lit"}
    art.front(scene, (0, 0), 8, wall_color(ROOFS[0]), first)
    art.front(
        scene,
        (10 * TILE, 0),
        8,
        wall_color(ROOFS[2]),
        dict.fromkeys((1, 2, 4, 5, 6), "window_dark") | {3: "window_lit"},
    )
    door = art.get("entrance_door")
    for x in (3, 14):
        art.lay(scene, door, (x * TILE, 2 * TILE - door.height))
    for column, name in ((5, "poster_uniform"), (6, "poster_leader"), (11, "poster_leader"), (16, "poster_uniform")):
        art.lay(scene, art.get(name), (column * TILE, TILE))
    looked = [("closed_eye", "lilac"), ("two_birds", "pink"), ("sprout", "lime")]
    if sprayed:
        for cell, look in zip(((1 * TILE + 4, TILE), (5 * TILE, TILE), (12 * TILE + 6, TILE)), looked, strict=True):
            art.spray(scene, cell, look)
    look = ("sprout", "green") if sprayed else None
    walk, car = plain.passer_by, police.crowd_car
    things = [
        (94, lambda s: walk(s, (86, 87), "east", 1, police.COAT)),
        (90, lambda s: walk(s, (330, 83), "west", 5, "7a6a52")),
        (104, lambda s: walk(s, (486, 97), "west", 2, "6e5f6b")),
        (146, lambda s: art.park(s, (262, 146), look)),
        (126, lambda s: walk(s, (404, 119), "east", 3, police.COAT)),
        (124, lambda s: kit.Mother().draw(s, (150, 118), 20.0)),
        (186, lambda s: car(s, (112, 174), "west", police.GREEN)),
        (187, lambda s: car(s, (452, 174), "west", police.GREY)),
        (220, lambda s: car(s, (330, 206), "east", police.BROWN)),
        (262, lambda s: walk(s, (220, 255), "east", 6, "7a6a52")),
    ]
    for _down, draw in sorted(things, key=lambda one: one[0]):
        draw(scene)
    return scene


def street(path, art):
    """The same street before any task and after a task or two, at the size on screen."""
    gap, head = 12, 34
    scenes = (town(art, False), town(art, True))
    page = Image.new("RGB", (scenes[0].width + 2 * gap, 2 * (scenes[0].height + head) + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    words = ("No task done: nothing sprayed. At the size on screen", "After a task or two: three tags and the truck")
    for row, (scene, said) in enumerate(zip(scenes, words, strict=True)):
        y = row * (scene.height + head)
        kit.writer(20)(pen, (gap, y + 7), said)
        page.paste(scene.convert("RGB"), (gap, y + head))
    kit.keep(page, path)


def told_apart(path, art):
    """The looks beside what does mean something: the chalk mark, the carets, the rim and the two arrows' colors."""
    size, times, gap, head = (376, 64), 2, 12, 70
    page, _pen = titled(
        (size[0] * ZOOM * times + 2 * gap, head + (size[1] * ZOOM) * (times + 1) + 3 * gap),
        "Beside the marks that mean something, at the size on screen and enlarged",
        ("Today's chalk mark, untouched and touched; the carets; the rim's and the arrows' colors; the shut shop.",),
    )
    scene = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM))
    for x in range(0, size[0], TILE):
        for y in (0, TILE):
            art.lay(scene, tinted(art.get("wall"), wall_color(ROOFS[0])), (x, y))
    for n, look in enumerate(zip((*SIGNS, "sprout"), PAIRS, strict=True)):
        art.spray(scene, (4 + n * 38, 19), look)
    for n, name in enumerate(("chalk_mark", "chalk_mark_touched")):
        art.lay(scene, art.get(name), (162 + n * 34, 16))
    draw = ImageDraw.Draw(scene)
    for n, code in enumerate(("e8b64a", "8f2f38")):
        x, y, w = (240 + n * 18) * ZOOM, 22 * ZOOM, 7 * ZOOM
        points = [(x - w, y - w * 0.8), (x + w, y - w * 0.8), (x, y + w * 0.5)]
        draw.polygon(points, fill=f"#{code}", outline="#221f28", width=3)
    for n, code in enumerate(("f3e0a0", "e8791a", "cf4235", "8fb4d9", "d1453a")):
        x = 233 + n * 13
        draw.rectangle([x * ZOOM, 38 * ZOOM, (x + 10) * ZOOM, 46 * ZOOM], fill=f"#{code}")
    art.lay(scene, art.get("storefront_a_shuttered"), (306, 16))
    page.paste(scene.convert("RGB"), (gap, head))
    page.paste(police.enlarged(scene, times), (gap, head + scene.height + gap))
    kit.keep(page, path)


def lab(code):
    """A color as CIELAB, in which a distance is about as large as the difference looks."""
    r, g, b = (v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in (v / 255 for v in rgb(code)))
    parts = (
        (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505,
        0.2126 * r + 0.7152 * g + 0.0722 * b,
        (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089,
    )
    x, y, z = (v ** (1 / 3) if v > 0.008856 else 7.787 * v + 16 / 116 for v in parts)
    return 116 * y - 16, 500 * (x - y), 200 * (y - z)


def apart(one, other):
    return round(sum((a - b) ** 2 for a, b in zip(lab(one), lab(other), strict=True)) ** 0.5)


def hue(code):
    return colorsys.rgb_to_hsv(*(v / 255 for v in rgb(code)))[0] * 360


def islands(pixels):
    """How many pieces the pixels are, a corner that touches counted as joined."""
    left, found = set(pixels), 0
    while left:
        found, edge = found + 1, [left.pop()]
        while edge:
            x, y = edge.pop()
            near = {(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)} & left
            left -= near
            edge += near
    return found


def brushed(pixels):
    """What is left of the pixels when only squares of two by two that fit into them are kept."""
    square = [(i, j) for i in (0, 1) for j in (0, 1)]
    whole = [(x, y) for x, y in pixels if all((x + i, y + j) in pixels for i, j in square)]
    return {(x + i, y + j) for x, y in whole for i, j in square}


# `src/palette.gd`: the carets, the rim, the traffic light, the arrows and the chalk marks; and the dark poster's two.
MEANT = {
    "the amber caret": "e8b64a",
    "the red caret": "8f2f38",
    "the rim, pale": "f3e0a0",
    "the rim, orange": "e8791a",
    "the rim, red": "cf4235",
    "a red light": "e04a3f",
    "an amber light": "f0a92e",
    "a green light": "5fc46a",
    "the blue arrow": "8fb4d9",
    "the red arrow": "d1453a",
    "the chalk": "eaeae0",
    "the touched chalk": "c7e0b8",
    "the poster's cream": "e0d6bf",
    "the poster's black": "2a282d",
}


def measured(art):
    """What the pictures take, what their pixels hold, and how far the colors are from each other."""
    found = {"pictures": {}, "pieces": {}, "pairs": {}}
    for size, sign in itertools.product(("wall", "truck"), SIGNS):
        line, drips = {}, {}
        for part in ("outline", "fill"):
            made = art.get(f"{sign}_{size}_{part}")
            left, top, right, bottom = made.getchannel("A").getbbox()
            found["pictures"][f"{sign}_{size}_{part}"] = {"canvas": made.size, "trimmed": [right - left, bottom - top]}
            line[part], drips[part], _mist = spray.painted(sign, size, part)
        fill = line["fill"].union(*drips["fill"])
        across, down = ([at[n] for at in line["outline"]] for n in (0, 1))
        found["pieces"][f"{sign}_{size}"] = {
            "without drips and mist": [max(across) - min(across) + 1, max(down) - min(down) + 1],
            "pixels of each outline drip that show": [len(d - line["outline"] - fill) for d in drips["outline"]],
            "pixels of each fill drip over or past the outline": [len(d - line["fill"]) for d in drips["fill"]],
            "pieces, outline and drips": islands(fill.union(line["outline"], *drips["outline"])),
            "pieces of the fill, and of what is 2 broad in it": [islands(line["fill"]), islands(brushed(line["fill"]))],
        }
        if size == "truck":
            every = fill.union(line["outline"], *drips["outline"], spray.painted(sign, size, "outline")[2])
            start, clean = spray.SIZES[size][0], art.truck()
            under = [clean.getpixel((ON_TRUCK[0] + x - start[0], ON_TRUCK[1] + y - start[1])) for x, y in every]
            found["pieces"][f"{sign}_{size}"]["pixels off the blue-gray side"] = sum(
                not (blue - red > 20 and 90 < (red + green + blue) / 3 < 165 and solid == 255)
                for red, green, blue, solid in under
            )
    for pair, (fill, outline) in PAIRS.items():
        between = abs(hue(fill) - hue(outline)) % 360
        found["pairs"][pair] = {
            "hues": [round(hue(fill)), round(hue(outline))],
            "degrees between them": round(min(between, 360 - between)),
            "fill from outline": apart(fill, outline),
            "nearest meant color": {
                code: min((apart(code, other), name) for name, other in MEANT.items()) for code in (fill, outline)
            },
            "fill and outline from the truck's paint": [apart(code, "6b7a8c") for code in (fill, outline)],
        }
    trimmed = [one["trimmed"] for one in found["pictures"].values()]
    found["KiB of pixels, trimmed"] = round(sum(w * h for w, h in trimmed) * 4 / 1024, 1)
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--truck", type=Path, required=True, help="what boxy_truck.py --side clean wrote")
    parser.add_argument("--before", type=Path, required=True, help="the twelve layers of the first round")
    parser.add_argument("--scratch", type=Path, required=True, help="a fresh folder for the renders")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    for folder in (options.scratch, options.out):
        folder.mkdir(parents=True, exist_ok=True)
    art, out = Art(options.scratch.resolve(), options.truck, options.before.resolve()), options.out
    looks(
        out / "looks.png",
        art,
        2,
        "Three signs in four pairs of colors, in the game's own pixels, twice the size on screen",
    )
    looks(out / "looks-on-screen.png", art, 1, "All of them at the size on screen")
    sprouts(out / "sprout-old-and-new.png", art)
    sizes(out / "old-and-new-size.png", art)
    swatches(out / "lilac-outlines.png", art, "Three outlines for the lilac", LILAC_OUTLINES, 3)
    swatches(out / "turned-down.png", art, "Turned down", (PLUM, *TURNED_DOWN), 3)
    street(out / "street-with-four-pairs.png", art)
    layers(out / "both-layers.png", art)
    grounds(out / "every-ground.png", art)
    told_apart(out / "beside-the-marks.png", art)
    (out / "numbers.json").write_text(json.dumps(measured(art), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
