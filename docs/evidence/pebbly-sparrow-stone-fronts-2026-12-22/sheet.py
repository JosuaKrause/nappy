"""Puts public buildings together from the fronts' pictures and the stone of this folder, and writes the sheets.

    uv run python sheet.py --out DIR [--stone DIR] [--burnt] [--burning] [--loops DIR]

`--stone` is the folder with the parts of `stone.py`, which is `art/illustrated/house-fronts/` once they are installed.
The parts are laid in the order of `docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13. `--burning` lays the fire
of `art/illustrated/front-fire/` over the burnt fronts by the same section, as one picture and as a clip of one round.
`--beside` also writes `beside-the-photos.webp`, cut-outs of the photos in `docs/reference/` next to the fronts' own
pixels, enlarged. Pillow and nothing else.
"""

import argparse
import json
import sys
from dataclasses import dataclass, field, replace
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "crisp-toad-the-fire-in-the-new-fronts-2026-12-22"))

from house import FRAMES, kind_of  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
FRONTS = ROOT / "art/illustrated/house-fronts"
FIRES = ROOT / "art/illustrated/front-fire"
BAY = FLOOR = 64
BROWN, RED, YELLOW = (134, 108, 82), (150, 92, 74), (176, 150, 110)
GROUND, ROOF, LINE = (150, 136, 116), (201, 160, 108), (51, 45, 51)
OVER = 46  # what the picture has over the wall's head
WINDOWS = ("dark_plant", "dark_drawn", "lit_lamp", "dark_cat", "dark_plant", "lit_books", "dark_drawn")


@dataclass(frozen=True)
class Plan:
    """One building: how many `bays` and `floors`, how many floors of `stone`, the `line` where the brick begins, its
    `entrance`, and what stands in single cells, (bay, floor) from the west and from the ground: the stone laid over the
    window there, or a relief in its place. `small` are the small reliefs, (name, bay, floor) of their middle's ground
    point."""

    bays: int = 5
    floors: int = 2
    brick: tuple = BROWN
    stone: int = 0
    line: str = "stone_ledge"
    entrance: str = "portico"
    over_the_entrance: str = ""
    cells: dict = field(default_factory=dict)
    small: tuple = ()
    corners: bool = True
    posters: tuple = ()
    burnt: bool = False
    over: int = OVER


class Front:
    def __init__(self, stone, plan, way_in=True, bare=False):
        self.stone, self.plan = stone, plan
        places = json.loads((FRONTS / "places.json").read_text())
        beside = (stone if (stone / "places_stone.json").exists() else FRONTS) / "places_stone.json"
        self.points = {
            name: place["ground_point"]
            for name, place in (places | (json.loads(beside.read_text()) if beside.exists() else {})).items()
        }
        self.end = "_burnt" if plan.burnt else ""
        self.foot = plan.floors * FLOOR + plan.over
        self.size = (plan.bays * BAY, self.foot + 16)
        self.image = Image.new("RGBA", self.size)
        self.door_is_in = way_in
        self.wall()
        if bare:
            return
        if not plan.burnt:
            self.openings()
        for bay in range(plan.bays):
            self.lay("cornice" + self.turn(bay), bay, plan.floors)
        if plan.burnt:
            self.openings()
        if way_in:
            self.way_in()

    def turn(self, n):
        return ("_burnt_a", "_burnt_b")[n % 2] if self.plan.burnt else ""

    def picture(self, name):
        path = self.stone / f"{name}.png"
        return Image.open(path if path.exists() else FRONTS / f"{name}.png").convert("RGBA")

    def lay(self, name, bay, floor):
        made, (x, y) = self.picture(name), self.points[name]
        whole = Image.new("RGBA", self.size)
        whole.paste(made, (round(bay * BAY - x), self.foot - round(floor * FLOOR) - y))
        self.image = Image.alpha_composite(self.image, whole)

    def wall(self):
        plan, bricks = self.plan, self.picture("bricks")
        whole = Image.new("RGB", self.size)
        for x in range(0, self.size[0], bricks.width):
            for y in range(self.foot - bricks.height, -bricks.height, -bricks.height):
                whole.paste(bricks, (x, y))
        tint = (105, 88, 76) if plan.burnt else plan.brick
        whole = ImageChops.multiply(whole, Image.new("RGB", self.size, tint)).convert("RGBA")
        cut = Image.new("L", self.size)
        cut.paste(255, (0, self.foot - plan.floors * FLOOR, self.size[0], self.foot))
        whole.putalpha(cut)
        self.image = Image.alpha_composite(self.image, whole)
        for floor in range(plan.stone):
            for bay in range(0, plan.bays, 4):
                self.lay("stone_wall" + self.end, bay, floor)
        for bay in range(plan.bays):
            if not plan.stone:
                self.lay("plinth" + self.end, bay, 0)
            for floor in range(1, plan.floors):  # no band between two floors of stone
                if floor > plan.stone:
                    self.lay("course" + self.turn(bay + floor), bay, floor - 1)
        for floor in range(plan.stone if plan.corners else 0):
            self.lay("quoins_west" + self.end, 0, floor)
            self.lay("quoins_east" + self.end, plan.bays - 16 / BAY, floor)
        for bay in range(plan.bays if plan.stone else 0):  # the round foot stands farther out than the corner stones
            self.lay("base" + self.end, bay, 0)
        for bay in range(plan.bays if plan.stone and plan.stone < plan.floors else 0):
            self.lay(plan.line + self.end, bay, plan.stone - 1)

    def door(self):
        return (self.plan.bays - 2) // 2 if self.door_is_in else -9

    def openings(self):
        """The windows, the stone round them, and the reliefs."""
        plan, door = self.plan, self.door()
        for floor in range(plan.floors):
            for bay in range(plan.bays):
                over = plan.cells.get((bay, floor), "")
                if bay in (door, door + 1) and floor < 2:
                    continue
                if not over.startswith("relief"):
                    self.window(bay, floor, bay * 3 + floor * 2)
                if over:
                    self.lay(over + self.end, bay, floor)
        for name, bay, floor in plan.small:
            self.lay(name + self.end, bay, floor)

    def window(self, bay, floor, n):
        if self.plan.burnt:
            name = "burnt" + ("_top" if floor == self.plan.floors - 1 else "")
        else:
            name = WINDOWS[n % len(WINDOWS)]
        self.lay(f"window_{name}{'' if floor else '_bars'}", bay, floor)

    def way_in(self):
        plan, door = self.plan, self.door()
        if plan.entrance != "portico":
            self.window(door + 0.5, 1, 1)
            if plan.over_the_entrance:
                self.lay(plan.over_the_entrance + self.end, door + 0.5, 1)
        for line in plan.posters:
            self.lay(("poster_leader", "poster_curfew")[line % 2], line, 0)
        self.lay(plan.entrance + self.end, door, 0)

    def pieces(self):
        """What burns, in the order it is drawn: the loop, its bay and floor, and the picture it starts at."""
        plan, door = self.plan, self.door()
        yield "porch" if plan.entrance == "portico" else plan.entrance, door, 0, 3
        for floor in reversed(range(plan.floors)):
            at = [bay for bay in range(plan.bays) if bay not in (door, door + 1) or floor > 1]
            at = [bay for bay in at if not plan.cells.get((bay, floor), "").startswith("relief")]
            if floor == 1 and plan.entrance != "portico":
                at.append(door + 0.5)
            for bay in sorted(at, reverse=True):
                kind = kind_of(int(bay), floor, bay == max(at), True)
                framed = plan.cells.get((bay, floor), "").startswith("surround") or bay != int(bay)
                name = f"window_{'open_' if framed else ''}{'' if floor else 'barred_'}{kind}"
                yield name, bay, floor, 3 * int(bay) + 2 * floor

    def burning(self, loops, step):
        """The same front with picture number `step` of its fire, from the folder `loops`."""
        points = json.loads((loops / "places.json").read_text()) | json.loads((loops / "places_stone.json").read_text())
        kept = self.image
        for name, bay, floor, ahead in self.pieces():
            made = Image.open(loops / f"{name}_{(step + ahead) % FRAMES}.png").convert("RGBA")
            x, y = points[name]["ground_point"]
            whole = Image.new("RGBA", self.size)
            whole.paste(made, (round(bay * BAY - x), self.foot - floor * FLOOR - y))
            self.image = Image.alpha_composite(self.image, whole)
        made, self.image = self.on_the_street(), kept
        return made

    def on_the_street(self):
        """The front with its roof behind it and the sidewalk before it."""
        width, height = self.size
        made = Image.new("RGBA", (width + 24, height + 30), (*GROUND, 255))
        draw, head = ImageDraw.Draw(made), self.plan.over
        draw.rectangle((12, 0, 11 + width, head), fill=ROOF)
        draw.rectangle((0, self.foot, width + 24, height + 30), fill=tuple(int(c * 0.86) for c in GROUND))
        made.alpha_composite(self.image, (12, 0))
        for x in (12, 11 + width):
            draw.line((x, head, x, self.foot), fill=LINE)
        return made


def label(draw, at, words, size=15):
    draw.text(at, words, fill=(245, 240, 230), font=ImageFont.load_default(size))


def sheet(rows, scale=1, head=""):
    """Rows of (picture, words) one under the other, each picture enlarged in hard pixels."""
    gap, line = 18, 24
    grown = [
        [(p.resize((p.width * scale, p.height * scale), Image.Resampling.NEAREST), w) for p, w in row] for row in rows
    ]
    width = max(sum(p.width + gap for p, _w in row) + gap for row in grown)
    height = 34 + sum(max(p.height for p, _w in row) + line + gap for row in grown)
    made = Image.new("RGB", (width, height), (62, 58, 60))
    draw = ImageDraw.Draw(made)
    label(draw, (gap, 8), head, 17)
    y = 34
    for row in grown:
        tall, x = max(p.height for p, _w in row), gap
        for picture, words in row:
            label(draw, (x, y), words, 13)
            made.paste(picture.convert("RGB"), (x, y + line + tall - picture.height))
            x += picture.width + gap
        y += tall + line + gap
    return made


R, P, G = "surround_round", "surround_pointed", "surround_garland"
HORNS, ROUND = "relief_horns", "relief_roundel"
TODAY = Plan(bays=5, floors=3)
MIXES = {
    "A  two floors of stone, the rare one": Plan(
        floors=3, brick=BROWN, stone=2, line="stone_ledge", entrance="entrance_vase",
        cells={(3, 0): G, (3, 1): HORNS, (0, 2): R, (4, 2): R}),
    "B  a low portico, a frame round the window": Plan(
        floors=3, brick=RED, stone=1, line="stone_ledge", entrance="entrance_framed",
        cells={(0, 1): P, (3, 1): P, (4, 1): P}, posters=(4,)),
    "C  the face, a balcony, heavy windows": Plan(
        floors=3, brick=YELLOW, stone=1, line="balustrade", entrance="entrance_face", over_the_entrance=R,
        cells={(3, 0): ROUND, (0, 1): P, (3, 1): P, (4, 1): R}),
    "D  brick from the ground": Plan(
        floors=2, brick=RED, entrance="entrance_vase", cells={(0, 1): P, (3, 1): R, (4, 1): P}, posters=(4,)),
}  # fmt: skip


# A row: the words, a photo of `docs/reference/` and the box cut from it (which leaves out the brands on the cooling
# machines), a mix, and the box cut from its front in bays and floors from the ground, enlarged so many times.
BESIDE = (
    ("the window in the broken pediment", "entrance-window-in-broken-pediment-01", (0, 0, 405, 660), "A",
     (0.9, 2.1, 3.1, -0.1), 4),
    ("the frame on the low portico", "entrance-window-over-portico-01", (75, 120, 327, 612), "B",
     (0.9, 2.1, 3.1, -0.1), 4),
    ("the face over the arch", "ornament-face-keystone-01", (60, 100, 360, 620), "C", (1.4, 1.2, 2.6, 0.4), 6),
    ("stone below, the balustrade, heavy windows", "facade-stone-below-brick-above-01", (0, 0, 1280, 565), "C",
     (0, 2.1, 5, -0.1), 2),
    ("the corner stones and the round foot", "facade-stone-below-brick-above-corner-01", (0, 100, 345, 720), "A",
     (0, 2.3, 1.6, -0.1), 4),
    ("the garland", "facade-stone-below-brick-above-corner-01", (50, 320, 190, 575), "A",
     (3, 1.15, 4, -0.05), 5),
    ("the horns of plenty", "ornament-cornucopia-relief-01", (0, 240, 405, 490), "A", (3, 2, 4, 1), 5),
    ("the winged figure in its circle", "ornament-roundel-relief-01", (90, 225, 265, 400), "C", (3, 1, 4, 0), 5),
)  # fmt: skip


def beside_the_photos(stone):
    """Each row of `BESIDE`: the photo's cut-out, as high as the picture beside it."""
    mixes = {words[0]: plan for words, plan in MIXES.items()}
    reference = ROOT / "docs/reference"
    rows = []
    for words, name, box, mix, (west, top, east, bottom), scale in BESIDE:
        front = Front(stone, mixes[mix])
        cut = (
            round(west * BAY),
            front.foot - round(top * FLOOR),
            round(east * BAY),
            front.foot - round(bottom * FLOOR),
        )
        made = Image.new("RGBA", (cut[2] - cut[0], cut[3] - cut[1]), (*GROUND, 255))
        made.alpha_composite(front.image.crop(cut))
        made = made.resize((made.width * scale, made.height * scale), Image.Resampling.NEAREST)
        photo = Image.open(reference / f"{name}.jpg").crop(box)
        photo = photo.resize((round(photo.width * made.height / photo.height), made.height), Image.Resampling.LANCZOS)
        rows.append([(photo, f"photo: {words}"), (made, f"the game's pixels, {scale} times as large")])
    return rows


def faces(folders):
    """The entrance under the face from each of the `folders` on the third front: at the game's size, twice as large,
    and her head four times as large."""
    words = ("1  as it was", "2  the one installed", "3  her hair darker, turned down")
    plan, rows = MIXES["C  the face, a balcony, heavy windows"], [[], [], []]
    for folder, said in zip(folders, words, strict=True):
        made = Front(folder, plan)
        door = made.door() * BAY + 12
        whole = made.on_the_street().crop((door - 40, made.foot - 150, door + 168, made.foot + 12))
        rows[0].append((whole, said))
        rows[1].append((whole.resize((whole.width * 2, whole.height * 2), Image.Resampling.NEAREST), said))
        head = whole.crop((66, 72, 142, 124))
        rows[2].append((head.resize((head.width * 4, head.height * 4), Image.Resampling.NEAREST), said))
    return sheet(rows, 1, "The face over the entrance: at the game's size, twice and four times as large")


OVER_A_WINDOW = 33 / FLOOR  # `CityKit.Part.horns_place()`
SMALL_ONES = {
    "stone on the ground floor": Plan(
        floors=3, brick=BROWN, stone=1, entrance="entrance_vase",
        small=(("relief_horns_small", 3.5, 1 + OVER_A_WINDOW), ("relief_roundel_small", 4, 0))),
    "brick from the ground": Plan(
        floors=3, brick=RED, small=(("relief_horns_small", 3.5, OVER_A_WINDOW), ("relief_roundel_small", 4, 1))),
}  # fmt: skip


def small_beside_big(stone):
    """The two reliefs small and big beside their photo, on the four walls and burnt, and two whole buildings with the
    small ones, at the game's size and twice as large."""
    photos = {
        "relief_roundel": ("facade-stone-below-brick-above-01", (730, 415, 1262, 715)),
        "relief_horns": ("ornament-cornucopia-relief-01", (0, 90, 405, 660)),
    }
    top, walls = [], []
    for name, said in (("relief_roundel", "the winged figure"), ("relief_horns", "the horns of plenty")):
        photo, box = photos[name]
        cut = Image.open(ROOT / f"docs/reference/{photo}.jpg").crop(box)
        cut = cut.resize((round(cut.width * 256 / cut.height), 256), Image.Resampling.LANCZOS)
        top.append((cut, f"photo: {said}"))
        for words, small in (("small", True), ("big", False)):
            at = (2, 0) if name == "relief_roundel" else (1.5, OVER_A_WINDOW)
            wall = Plan(bays=3, floors=2, stone=2, corners=False, cells={(1, 0): name} if not small else {},
                        small=((f"{name}_small", *at),))  # fmt: skip
            front = Front(stone, wall if small else replace(wall, small=()), way_in=False)
            west = BAY if (small and name == "relief_horns") or not small else round(1.5 * BAY)
            piece = front.image.crop((west, front.foot - 92, west + BAY, front.foot - 8))
            top.append(
                (piece.resize((piece.width * 3, piece.height * 3), Image.Resampling.NEAREST), f"{words}, 3 times")
            )
    for burnt in (False, True):
        for words, stones, brick in (("stone", 1, BROWN), ("yellow", 0, YELLOW), ("red", 0, RED), ("brown", 0, BROWN)):
            made = Image.new("RGBA", (164, 58))
            for x, name in ((0, "relief_roundel"), (82, "relief_horns")):
                wall = Plan(bays=2, floors=1, stone=stones, brick=brick, corners=False, burnt=burnt)
                front = Front(stone, wall, way_in=False, bare=True)
                front.lay(name + front.end, 0, 0)
                front.lay(f"{name}_small{front.end}", 1.15, 0)
                made.paste(front.image.crop((5, front.foot - 61, 87, front.foot - 3)), (x, 0))
            walls.append((made, f"{words}{', burnt' if burnt else ''}"))
    fronts = [(Front(stone, plan).on_the_street(), words) for words, plan in SMALL_ONES.items()]
    twice = [(p.resize((p.width * 2, p.height * 2), Image.Resampling.NEAREST), "twice as large") for p, _w in fronts]
    return sheet([top, walls[:4], walls[4:], fronts, twice], 1, "The small reliefs beside the big ones")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    parser.add_argument("--stone", type=Path, default=FRONTS, help="the folder with the stone's parts")
    parser.add_argument("--burnt", action="store_true", help="the burnt buildings too, once their parts are there")
    parser.add_argument("--beside", action="store_true", help="the sheet beside the photos of docs/reference too")
    parser.add_argument("--burning", action="store_true", help="A, B and C while they burn")
    parser.add_argument("--faces", type=Path, nargs=3, help="three folders with an entrance_face.png, for faces.png")
    parser.add_argument("--small", action="store_true", help="the small reliefs beside the big ones and the photos")
    parser.add_argument("--loops", type=Path, default=FIRES, help="the folder with the fire's loops")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)

    def front(plan, **how):
        return Front(options.stone, replace(plan, **how)).on_the_street()

    whole = [
        (front(TODAY), "today: the gap over the portico"),
        *((front(plan), words) for words, plan in MIXES.items()),
    ]
    sheet([whole[:3], whole[3:]], 1, "Public buildings, at the game's size").save(options.out / "mixes.png")
    sheet([whole[1:3], whole[3:]], 2, "The same, twice as large").save(options.out / "mixes-large.png")
    walls = {"yellow": YELLOW, "red": RED, "brown": BROWN}
    rows = [[(front(plan, brick=brick, floors=2, bays=4, stone=min(plan.stone, 1), posters=(),
                    cells={(0, 1): plan.cells.get((0, 1), R), (3, 1): plan.cells.get((3, 1), P)}),
              f"{words[0]}  {color}")
             for color, brick in walls.items()] for words, plan in MIXES.items()]  # fmt: skip
    sheet(rows, 1, "On the three bricks, four bays wide").save(options.out / "on-three-bricks.png")
    if options.beside:
        made = sheet(beside_the_photos(options.stone), 1, "Beside the photos")
        made.save(options.out / "beside-the-photos.webp", quality=85, method=6)
    if options.burnt:
        rows = [[(front(plan, burnt=True, posters=()), words)] for words, plan in MIXES.items()]
        sheet([rows[0] + rows[1], rows[2] + rows[3]], 1, "The same after a fire").save(options.out / "burnt.png")
    if options.faces:
        faces(options.faces).save(options.out / "faces.png")
    if options.small:
        small_beside_big(options.stone).save(options.out / "small-and-big.png")
    if options.burning:
        plans = {words: replace(plan, burnt=True, posters=(), over=72) for words, plan in list(MIXES.items())[:3]}
        fronts = [(Front(options.stone, plan), words) for words, plan in plans.items()]
        frames = [
            sheet([[(front.burning(options.loops, step), words) for front, words in fronts]], 1, "While they burn")
            for step in range(FRAMES)
        ]
        still = [[(front.burning(options.loops, 0), words)] for front, words in fronts]
        sheet([still[0] + still[1], still[2]], 2, "While they burn, twice as large").save(options.out / "burning.png")
        frames[0].save(options.out / "burning.webp", save_all=True, append_images=frames[1:], duration=100, loop=0,
                       quality=80, method=6)  # fmt: skip


if __name__ == "__main__":
    main()
