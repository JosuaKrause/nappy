"""Shows the six looks of the resistance's graffiti on walls, posters and the delivery truck.

    uv run python sheets.py --truck DIR --scratch DIR --out DIR

Run from the repository root. The layers are the SVGs in `layers/` beside this script, which `spray.py` writes;
`--truck` holds what the boxy delivery truck's `boxy_truck.py` wrote for a clean truck. Everything drawn as an SVG is
rendered with the game's own parser (`tools/svg-preview.sh`) into `--scratch`.

A piece is put together as the game would draw it: the outline multiplied by its tint, the fill by its own and laid
over it. A scene is made at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard
pixels; nothing here is finer than the game. The street, the cars and the people are drawn by the plain van's
`compose.py` (brisk-toad), run from its own folder. `numbers.json` has what was measured on the way.
"""

import argparse
import importlib.util
import json
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
PLAIN = HERE.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("plain_compose", PLAIN)
plain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plain)
police, kit = plain.police, plain.kit
TILE, ZOOM, HARD = plain.TILE, plain.ZOOM, plain.HARD

SIGNS = {"sprout": "the sprout", "closed_eye": "the closed eye", "two_birds": "the two birds"}
# Fill and outline.
PAIRS = {"pink": ("c4708f", "9fcab0"), "lilac": ("a985d0", "4a2a6e")}
PAIR_NAMES = {"pink": "pink in pale green", "lilac": "lilac in plum"}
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
ON_WALL, ON_TRUCK = (-3, -7), (3, 20)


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

    def __init__(self, scratch, truck):
        sources = [Path("art") / f"{name}.svg" for name in DRAWN] + sorted((HERE / "layers").glob("*.svg"))
        command = ["tools/svg-preview.sh", "--out", scratch, "--scale", "1", *sources]
        subprocess.run([str(part) for part in command], check=True, stdout=subprocess.DEVNULL)
        self.scratch, self.folder = scratch, truck
        self.report = json.loads((truck / "report.json").read_text(encoding="utf-8"))

    def get(self, name):
        return Image.open(self.scratch / f"{name}@1x.png").convert("RGBA")

    def piece(self, sign, size, pair):
        """A look: the outline in its tint, and over it the fill in its own."""
        fill, outline = (rgb(code) for code in PAIRS[pair])
        made = tinted(self.get(f"{sign}_{size}_outline"), outline)
        made.alpha_composite(tinted(self.get(f"{sign}_{size}_fill"), fill))
        return made

    def truck(self, look=None, heading="east"):
        """The clean truck, with a look on its side; heading west it is mirrored with all that is on it, as the game
        mirrors a picture."""
        made = Image.open(self.folder / "boxy_truck_east.png").convert("RGBA")
        if look:
            made.alpha_composite(self.piece(look[0], "truck", look[1]), ON_TRUCK)
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if heading == "west" else made

    def park(self, scene, at, look=None, heading="east"):
        anchor = self.report["shadow"]["anchor"]
        shadow = Image.open(self.folder / "shadow" / f"boxy_truck_{heading}.png").convert("RGBA")
        police.shade(scene, shadow, (at[0] - anchor[0], at[1] - anchor[1]))
        made = self.truck(look, heading)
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

    def spray(self, scene, cell, look):
        """A look on a wall or a poster: over the ground floor's cell whose corner is at `cell`."""
        self.lay(scene, self.piece(look[0], "wall", look[1]), (cell[0] + ON_WALL[0], cell[1] + ON_WALL[1]))


def titled(size, title, lines=()):
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(16, kit.SOFT)(pen, (12, 42 + 20 * n), words)
    return page, pen


def on_wall(art, look):
    """On a building's ground floor, with somebody passing."""
    scene = police.ground((96, 96), lambda _x, _y: "sidewalk")
    art.front(scene, (0, 0), 3, wall_color(ROOFS[0]), {0: "window_dark", 1: "window_dark", 2: "window_dark"}, False)
    art.spray(scene, (6, TILE), look)
    plain.passer_by(scene, (60, 73), "west", 2, police.COAT)
    return scene.crop([v * ZOOM for v in (2, 22, 74, 82)])


def on_posters(art, look):
    scene = police.ground((96, 96), lambda _x, _y: "sidewalk")
    art.front(scene, (0, 0), 3, wall_color(ROOFS[0]), {}, False)
    for column, name in enumerate(("poster_uniform", "poster_leader")):
        corner = (4 + column * 36, TILE)
        art.lay(scene, art.get(name), corner)
        art.spray(scene, corner, look)
    return scene.crop([v * ZOOM for v in (0, 22, 76, 82)])


def on_truck(art, look, heading):
    scene = police.ground((64, 64), lambda _x, _y: "sidewalk")
    art.park(scene, (32, 56), look, heading)
    return scene.crop([v * ZOOM for v in (4, 2, 60, 62)])


def looks():
    return [(sign, pair) for pair in PAIRS for sign in SIGNS]


def six(path, art, times, title):
    """The six looks in every place: each a row."""
    gap, side, head = 8, 190 if times > 1 else 150, 96
    page = None
    for row, look in enumerate(looks()):
        scenes = (on_wall(art, look), on_posters(art, look), on_truck(art, look, "east"), on_truck(art, look, "west"))
        high = scenes[0].height * times
        if page is None:
            wide = side + sum(scene.width * times + gap for scene in scenes)
            page, pen = titled((wide, head + 6 * (high + gap)), title)
            x = side
            words = ("on a wall", "over the regime's posters", "on the truck", "heading west")
            for word, scene in zip(words, scenes, strict=True):
                kit.writer(17 if times > 1 else 12)(pen, (x, head - 8), word, "ls")
                x += scene.width * times + gap
        y = head + row * (high + gap)
        size = 20 if times > 1 else 15
        kit.writer(size)(pen, (12, y + 8), SIGNS[look[0]])
        for n, (word, code) in enumerate(zip(("fill", "outline"), PAIRS[look[1]], strict=True)):
            top = y + 44 + n * 30
            pen.rectangle([12, top, 36, top + 22], fill=f"#{code}")
            kit.writer(14, kit.SOFT)(pen, (44, top + 3), f"{word} {code}")
        x = side
        for scene in scenes:
            page.paste(police.enlarged(scene, times), (x, y))
            x += scene.width * times + gap
    kit.keep(page, path)


def layers(path, art):
    """The two layers of every piece as they are in the files, and laid over each other in their tints."""
    times, gap, head = 7, 14, 100
    (wide, high), (_small_wide, small_high) = (art.get(f"sprout_{size}_fill").size for size in ("wall", "truck"))
    cell = (wide * times, high * times)
    columns = 4
    page, pen = titled(
        (gap + columns * (cell[0] + gap), head + 3 * (cell[1] + small_high * times + 2 * gap)),
        "The two layers as they are in the files, and tinted one over the other",
        ("Each sign for a wall and, under it, for the truck. In the game's own pixels, seven times enlarged.",),
    )
    for column, words in enumerate(("the outline, drawn first", "the fill, drawn over it", *PAIR_NAMES.values())):
        kit.writer(18)(pen, (gap + column * (cell[0] + gap), head - 8), words, "ls")
    y = head
    for sign in SIGNS:
        for size in ("wall", "truck"):
            parts = [art.get(f"{sign}_{size}_{part}") for part in ("outline", "fill")]
            parts += [art.piece(sign, size, pair) for pair in PAIRS]
            for column, part in enumerate(parts):
                ground = "#6f6a72" if column < 2 else ("#715d46" if size == "wall" else "#6b7b90")
                under = Image.new("RGBA", part.size, ground)
                under.alpha_composite(part)
                page.paste(
                    under.resize((part.width * times, part.height * times), HARD).convert("RGB"),
                    (gap + column * (cell[0] + gap), y),
                )
            y += parts[0].height * times + gap
    kit.keep(page, path)


def grounds(path, art):
    """Both pairs on every wall the game has, by day and at dusk."""
    walls = [(wall_color(roof), "wall") for roof in (ROOFS[3], ROOFS[0], ROOFS[4])]
    walls += [(burnt_wall(ROOFS[0]), "wall"), ((255, 255, 255), "power_station_wall")]
    names = ("the lightest wall", "a wall", "the darkest wall", "a burnt building", "the power station's steel")
    size, times, gap, head = (80, 44), 2, 8, 70
    wide, high = (v * ZOOM * times for v in size)
    page, pen = titled(
        (gap + len(walls) * (wide + gap), head + 26 + 2 * (high + gap)),
        "On the other grounds, by day and, below, at dusk, in the game's own pixels",
    )
    for column, ((color, cladding), name) in enumerate(zip(walls, names, strict=True)):
        x = gap + column * (wide + gap)
        kit.writer(17)(pen, (x, head + 14), name, "ls")
        scene = Image.new("RGBA", tuple(v * ZOOM for v in (96, 64)))
        for n in range(6):
            art.lay(scene, tinted(art.get(cladding), color), (n % 3 * TILE, n // 3 * TILE))
        for n, look in enumerate((("sprout", "pink"), ("closed_eye", "lilac"))):
            art.spray(scene, (5 + n * 38, 14), look)
        scene = scene.crop([0, 0, size[0] * ZOOM, size[1] * ZOOM])
        for row, light in enumerate(((1.0, 1.0, 1.0), DUSK)):
            lit = tinted(scene, tuple(round(v * 255) for v in light))
            page.paste(police.enlarged(lit, times), (x, head + 22 + row * (high + gap)))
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
    looked = [("closed_eye", "lilac"), ("two_birds", "pink"), ("sprout", "lilac")]
    if sprayed:
        for cell, look in zip(((1 * TILE + 4, TILE), (5 * TILE, TILE), (12 * TILE + 6, TILE)), looked, strict=True):
            art.spray(scene, cell, look)
    look = ("sprout", "pink") if sprayed else None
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
    size, times, gap, head = (340, 64), 2, 12, 70
    page, _pen = titled(
        (size[0] * ZOOM * times + 2 * gap, head + (size[1] * ZOOM) * (times + 1) + 3 * gap),
        "Beside the marks that mean something, at the size on screen and enlarged",
        ("Today's chalk mark, untouched and touched; the carets; the rim's and the arrows' colors; the shut shop.",),
    )
    scene = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM))
    for x in range(0, size[0], TILE):
        for y in (0, TILE):
            art.lay(scene, tinted(art.get("wall"), wall_color(ROOFS[0])), (x, y))
    for n, look in enumerate((("sprout", "pink"), ("closed_eye", "lilac"), ("two_birds", "pink"))):
        art.spray(scene, (4 + n * 40, 21), look)
    for n, name in enumerate(("chalk_mark", "chalk_mark_touched")):
        art.lay(scene, art.get(name), (126 + n * 34, 16))
    draw = ImageDraw.Draw(scene)
    for n, code in enumerate(("e8b64a", "8f2f38")):
        x, y, w = (204 + n * 18) * ZOOM, 22 * ZOOM, 7 * ZOOM
        points = [(x - w, y - w * 0.8), (x + w, y - w * 0.8), (x, y + w * 0.5)]
        draw.polygon(points, fill=f"#{code}", outline="#221f28", width=3)
    for n, code in enumerate(("f3e0a0", "e8791a", "cf4235", "8fb4d9", "d1453a")):
        x = 197 + n * 13
        draw.rectangle([x * ZOOM, 38 * ZOOM, (x + 10) * ZOOM, 46 * ZOOM], fill=f"#{code}")
    art.lay(scene, art.get("storefront_a_shuttered"), (270, 16))
    page.paste(scene.convert("RGB"), (gap, head))
    page.paste(police.enlarged(scene, times), (gap, head + scene.height + gap))
    kit.keep(page, path)


def measured(art):
    """What the pictures take: their canvases, what of each is not empty, and how broad the fill comes out."""
    found = {}
    for size in ("wall", "truck"):
        for sign in SIGNS:
            for part in ("outline", "fill"):
                made = art.get(f"{sign}_{size}_{part}")
                left, top, right, bottom = made.getchannel("A").getbbox()
                found[f"{sign}_{size}_{part}"] = {"canvas": made.size, "trimmed": [right - left, bottom - top]}
    trimmed = [one["trimmed"] for one in found.values()]
    found["pixels, trimmed"] = sum(w * h for w, h in trimmed)
    found["KiB of pixels, trimmed"] = round(sum(w * h for w, h in trimmed) * 4 / 1024, 1)
    found["KiB of pixels, whole canvases"] = round(
        sum(one["canvas"][0] * one["canvas"][1] for one in found.values() if isinstance(one, dict)) * 4 / 1024, 1
    )
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--truck", type=Path, required=True, help="what boxy_truck.py --side clean wrote")
    parser.add_argument("--scratch", type=Path, required=True, help="a fresh folder for the renders")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    for folder in (options.scratch, options.out):
        folder.mkdir(parents=True, exist_ok=True)
    art, out = Art(options.scratch.resolve(), options.truck), options.out
    six(
        out / "six.png",
        art,
        2,
        "Three signs in two pairs of colors, in the game's own pixels, twice the size on screen",
    )
    six(out / "six-on-screen.png", art, 1, "The same six at the size on screen")
    street(out / "street.png", art)
    layers(out / "layers.png", art)
    grounds(out / "grounds.png", art)
    told_apart(out / "told-apart.png", art)
    (out / "numbers.json").write_text(json.dumps(measured(art), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
