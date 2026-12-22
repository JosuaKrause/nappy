"""Puts public buildings together from the fronts' pictures and the stone of this folder, and writes the sheets.

    uv run python sheet.py --out DIR [--stone DIR] [--burnt]

`--stone` is the folder with the parts of `stone.py`, which is `art/illustrated/house-fronts/` once they are installed.
The parts are laid in the order of `docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13. Pillow and nothing else.
"""

import argparse
import json
from dataclasses import dataclass, field, replace
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
FRONTS = ROOT / "art/illustrated/house-fronts"
BAY = FLOOR = 64
BROWN, RED, YELLOW = (134, 108, 82), (150, 92, 74), (176, 150, 110)
GROUND, ROOF, LINE = (150, 136, 116), (201, 160, 108), (51, 45, 51)
OVER = 46  # what the picture has over the wall's head
WINDOWS = ("dark_plant", "dark_drawn", "lit_lamp", "dark_cat", "dark_plant", "lit_books", "dark_drawn")


@dataclass(frozen=True)
class Plan:
    """One building: how many `bays` and `floors`, how many floors of `stone`, the `line` where the brick begins, its
    `entrance`, and what stands in single cells, (bay, floor) from the west and from the ground: the stone laid over the
    window there, or a relief in its place."""

    bays: int = 5
    floors: int = 2
    brick: tuple = BROWN
    stone: int = 0
    line: str = "stone_ledge"
    entrance: str = "portico"
    over_the_entrance: str = ""
    cells: dict = field(default_factory=dict)
    corners: bool = True
    posters: tuple = ()
    burnt: bool = False


class Front:
    def __init__(self, stone, plan):
        self.stone, self.plan = stone, plan
        places = json.loads((FRONTS / "places.json").read_text())
        beside = stone / "places_stone.json"
        self.points = {
            name: place["ground_point"]
            for name, place in (places | (json.loads(beside.read_text()) if beside.exists() else {})).items()
        }
        self.end = "_burnt" if plan.burnt else ""
        self.foot, self.size = plan.floors * FLOOR + OVER, (plan.bays * BAY, plan.floors * FLOOR + OVER + 16)
        self.image = Image.new("RGBA", self.size)
        self.wall()
        if not plan.burnt:
            self.openings()
        for bay in range(plan.bays):
            self.lay("cornice" + self.turn(bay), bay, plan.floors)
        if plan.burnt:
            self.openings()
        self.way_in()

    def turn(self, n):
        return ("_burnt_a", "_burnt_b")[n % 2] if self.plan.burnt else ""

    def picture(self, name):
        path = self.stone / f"{name}.png"
        return Image.open(path if path.exists() else FRONTS / f"{name}.png").convert("RGBA")

    def lay(self, name, bay, floor):
        made, (x, y) = self.picture(name), self.points[name]
        whole = Image.new("RGBA", self.size)
        whole.paste(made, (round(bay * BAY - x), self.foot - floor * FLOOR - y))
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
            self.lay(("base" if plan.stone else "plinth") + self.end, bay, 0)
            for floor in range(1, plan.floors):  # no band between two floors of stone
                if floor > plan.stone:
                    self.lay("course" + self.turn(bay + floor), bay, floor - 1)
        for floor in range(plan.stone if plan.corners else 0):
            self.lay("quoins_west" + self.end, 0, floor)
            self.lay("quoins_east" + self.end, plan.bays - 16 / BAY, floor)
        for bay in range(plan.bays if plan.stone and plan.stone < plan.floors else 0):
            self.lay(plan.line + self.end, bay, plan.stone - 1)

    def door(self):
        return (self.plan.bays - 2) // 2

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

    def on_the_street(self):
        """The front with its roof behind it and the sidewalk before it."""
        width, height = self.size
        made = Image.new("RGBA", (width + 24, height + 30), (*GROUND, 255))
        draw, head = ImageDraw.Draw(made), OVER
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
    "A  door and window in one, a vase between": Plan(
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


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    parser.add_argument("--stone", type=Path, default=FRONTS, help="the folder with the stone's parts")
    parser.add_argument("--burnt", action="store_true", help="the burnt buildings too, once their parts are there")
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
    if options.burnt:
        rows = [[(front(plan, burnt=True, posters=()), words)] for words, plan in MIXES.items()]
        sheet([rows[0] + rows[1], rows[2] + rows[3]], 1, "The same after a fire").save(options.out / "burnt.png")


if __name__ == "__main__":
    main()
