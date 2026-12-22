"""A burning house with the new front, put together from the game's own pictures: the parts of
`art/illustrated/house-fronts/` with their numbers in `places.json`, and the loops `loops.py` made.

Used by `beside.py` and `arrival.py`. It lays a front in the order of `docs/todo/2026-12-14-sandy-penguin/plan.md`, "How a
front is laid", and the fire over it as `BuildingFire` does on today's front: the smoke, the roof, the ground floor, the
windows from the top floor and the east end, and what stands out from the wall drawn again. Everything is in the game's own
pixels; whoever shows it enlarges it.
"""

import functools
import json
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
PARTS = ROOT / "art/illustrated/house-fronts"
PLACES = json.loads((PARTS / "places.json").read_text(encoding="utf-8"))
BAY = FLOOR = 64
FRAMES = 8
QUIET_FROM = 6


@functools.cache
def part(name):
    with Image.open(PARTS / f"{name}.png") as picture:
        return picture.convert("RGBA")


def tinted(made, color):
    bands = made.split()
    paint = [int(color[i : i + 2], 16) for i in (0, 2, 4)]
    return Image.merge(
        "RGBA", [b.point([v * p // 255 for v in range(256)]) for b, p in zip(bands, paint, strict=False)] + [bands[3]]
    )


def kind_of(bay, floor, last, may_be_quiet):
    """`BuildingFire._kind_of()`: which of the four window fires burns in a window."""
    if may_be_quiet and (2 * bay + 2 * floor + 3 * bay * floor) % 6 == 2:
        return "alight"
    if last:
        return "c"
    mixed = (bay * 7 + floor * 5 + bay * bay * 3 + bay * floor * 2) % 11
    return ("a", "c", "b", "c")[(bay + 2 * floor + (1 if mixed > 7 else 0)) % 4]


@dataclass
class House:
    """`below` are the ground floor's parts from the west, each a name of the family; `above` the looks of the upper floors'
    windows, taken in turn; `escape` the first of the two bays a fire escape hangs over."""

    bays: float
    floors: int
    below: tuple
    above: tuple = ("dark_plant", "lit_lamp", "dark_drawn", "lit_books", "dark_cat", "lit_kitchen", "dark_plant")
    color: str = "b08a5c"
    escape: int | None = None
    pipes: tuple = (True, True)
    hole: float | None = None  # how far east of the wall's west end the roof burns
    windows: dict = field(init=False)

    def __post_init__(self):
        self.wide, self.high = round(self.bays * BAY), self.floors * FLOOR
        # Above the wall's head as much as the highest flame needs, and on each side what leans past the end.
        self.over, self.side = 170, 40
        whole = int(self.bays)
        self.windows = {(bay, floor): "window" for floor in range(1, self.floors) for bay in range(whole)}
        at, self.ground = 0, []
        for name in self.below:
            if name.startswith("window"):
                self.windows[(at, 0)] = "window_barred"
            self.ground.append((at, name))
            at += PLACES[name]["bays"]
        self.still = self.page()
        self.wall(self.still)

    def page(self):
        return Image.new("RGBA", (self.wide + 2 * self.side, self.over + self.high + 24))

    def corner(self):
        """Where the west end of the wall's foot is on a page."""
        return self.side, self.over + self.high

    def lay(self, page, made, foot, x, y, clipped=True):
        """A picture with its ground point `foot` at (x, y) from the wall's foot, cut at the house's two ends."""
        west, down = self.corner()
        layer = Image.new("RGBA", page.size)
        layer.paste(made, (round(west + x - foot[0]), round(down + y - foot[1])))
        if clipped:
            kept = Image.new("RGBA", page.size)
            box = (west, 0, west + self.wide, page.height)
            kept.paste(layer.crop(box), box[:2])
            layer = kept
        page.alpha_composite(layer)

    def stand(self, page, name, bay=0.0, floor=0, x=None):
        self.lay(page, part(name), PLACES[name]["ground_point"], bay * BAY if x is None else x, -floor * FLOOR)

    def look(self, bay, floor):
        return "window_" + self.above[(bay * 5 + floor * 3) % len(self.above)]

    def wall(self, page):
        columns = range(int(self.bays + 0.5))
        bricks = tinted(part("bricks"), self.color)
        bricks = bricks.crop((0, bricks.height - self.high, bricks.width, bricks.height))
        for x in range(0, self.wide, bricks.width):
            self.lay(page, bricks, (0, self.high), x, 0)
        for bay in columns:
            self.stand(page, "plinth", bay)
            for floor in range(1, self.floors):
                self.stand(page, "course", bay, floor - 1)
        shop = [self.ground[0][1].startswith("shop"), self.ground[-1][1].startswith("shop")]
        for end, x, edge in ((0, -4, 0), (1, self.wide - 12, self.wide - 1)):
            for floor in range(self.floors):
                if self.pipes[end] and (floor or not shop[end]):
                    self.stand(page, "pipe_on" if floor else "pipe", floor=floor, x=x)
                self.stand(page, "edge", floor=floor, x=edge)
        for bay, floor in self.windows:
            if floor:
                self.stand(page, self.look(bay, floor), bay, floor)
        for bay in columns:
            self.stand(page, "cornice", bay, self.floors)
        for bay, name in self.ground:
            self.stand(page, name, bay)
        self.stood_out(page)

    def stood_out(self, page):
        if self.escape is None:
            return
        self.stand(page, "escape_landing_a", self.escape, 1)
        for floor in range(2, self.floors):
            self.stand(page, "escape_b" if floor % 2 else "escape_a", self.escape, floor)
        self.stand(page, "escape_roof", self.escape, self.floors - 1)

    def pieces(self):
        """What burns, in the order it is drawn: the loop, its bay and floor, and the picture it starts at."""
        found = []
        for n, (bay, name) in enumerate(one for one in self.ground if not one[1].startswith("window")):
            found.append(("porch" if name == "portico" else name.split("_")[0], bay, 0, 3 * n))
        ends = {floor: max(b for b, f in self.windows if f == floor) for _b, floor in self.windows}
        for bay, floor in sorted(self.windows, key=lambda one: (-one[1], -one[0])):
            last = bay == ends[floor]
            kind = kind_of(bay, floor, last, len(self.windows) >= QUIET_FROM)
            # `KitFire.beside_the_hole()`: no tall flame of the top floor runs over the fire on the roof.
            beside = self.hole is not None and floor == self.floors - 1 and 8 <= self.hole - bay * BAY <= 96
            kind = "c" if beside and kind != "alight" else kind
            found.append((f"{self.windows[(bay, floor)]}_{kind}", bay, floor, 3 * bay + 2 * floor))
        return found

    def burning(self, page, fire, step):
        """The fire's pieces over the front, less the smoke and the roof, which stand on what is behind the wall's head."""
        for loop, bay, floor, ahead in self.pieces():
            made, foot = fire.picture(loop, step + ahead)
            self.lay(page, made, foot, bay * BAY, -floor * FLOOR, clipped=False)
        self.stood_out(page)


class Fire:
    """The loops of a folder, with where the ground point is on each."""

    def __init__(self, folder):
        places = json.loads((folder / "places.json").read_text(encoding="utf-8"))
        self.folder, self.table = folder, {name: (one["canvas"], one["ground_point"]) for name, one in places.items()}

    @functools.cache  # noqa: B019
    def _opened(self, name):
        with Image.open(self.folder / f"{name}.png") as picture:
            return picture.convert("RGBA")

    def picture(self, loop, step=None):
        return self._opened(loop if step is None else f"{loop}_{step % FRAMES}"), self.table[loop][1]
