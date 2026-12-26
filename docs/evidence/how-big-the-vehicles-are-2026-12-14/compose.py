"""Puts the vehicles of three sizes on one street, each size in a picture of its own with all else the same.

    uv run python compose.py --houses DIR --out DIR [--sidewalk 64] [--lane 32]

Run from the repository root. `--houses` holds the game's building tiles as `tools/svg-preview.sh --scale 1` writes them;
the vehicles are in `models/`, as `render.sh` writes them. A scene is put together at two pixels for each pixel of a
picture, the size on screen; only the repair van's pages are enlarged from there, in hard pixels. No page has a word in it:
the README says which is which. `--sidewalk` and `--lane` are the widths of a sidewalk and of a lane in pixels, the game's
by default, and every thing in a street finds its place from them.

A vehicle is stood by the spot on the ground under its middle, and that spot is the same at every size in a lane; one that
is parked has the side toward the road `OFF_THE_CURB` pixels from the curb at every size. The people, the parent, the tiles
and the shadows are drawn by the `compose.py` of the delivery van and of the police car (brisk-toad), run from their folders.
"""

import argparse
import importlib.util
import json
from pathlib import Path

from PIL import Image

FOLDER = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location(
    "delivery_compose", FOLDER.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
)
parked = importlib.util.module_from_spec(spec)
spec.loader.exec_module(parked)
police, kit = parked.police, parked.kit
VIEWS, TILE, ZOOM = parked.VIEWS, parked.TILE, parked.ZOOM

SIZES = ("1.00", "1.25", "1.90")
BRICK, ROOFS, OTHER_COAT = "b08a74", "8d7f74", "7a6a52"
OFF_THE_CURB = 2.0
# Under a lane's middle line, the ground under the middle of a car driving east or west as the game draws it.
UNDER_THE_LANE = 6.4
DOWN = 0.643  # of its length, what the camera sees of the ground that runs away from it


class Vehicle:
    """One modelled vehicle at one size."""

    def __init__(self, models, size, name):
        self.folder, self.name, self.size = models / size / name, name.removesuffix("_fits"), float(size)
        report = json.loads((self.folder / "report.json").read_text())
        self.cast, self.empties = report["shadow"], report.get("empty rows")

    def empty(self, way):
        return self.empties[way] if self.empties else 0 if way in ("east", "west") else 2

    def picture(self, way, paint=None):
        if self.name != "car":
            return Image.open(self.folder / f"{self.name}_{way}.png").convert("RGBA")
        view, mirrored = VIEWS[way]
        body, trim, wheels = (
            Image.open(self.folder / f"car_{view}_{part}.png").convert("RGBA") for part in ("body", "trim", "wheels")
        )
        made = police.crowd.tinted(body, paint)
        made.alpha_composite(trim)
        made.alpha_composite(wheels)
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def near(self, way):
        """How far the lowest row of the picture is under the spot."""
        return self.cast["middle"][way]

    def draw(self, scene, at, way, paint=None):
        foot = at[1] + self.near(way)
        shadow = Image.open(self.folder / "shadow" / f"{self.name}_{way}.png").convert("RGBA")
        anchor = self.cast["anchor"]
        police.shade(scene, shadow, (at[0] - anchor[0], foot - anchor[1]))
        made = self.picture(way, paint)
        kit.stand(scene, made, (at[0], foot + self.empty(way)), (made.width / 2, made.height))


class Street:
    """A scene in the making: what stands on it, each with the row its foot is on, drawn the furthest first."""

    def __init__(self, scene, widths):
        self.scene, self.widths, self.things = scene, widths, []

    def vehicle(self, one, at, way, paint=None):
        self.things.append((at[1] + one.near(way), lambda s: one.draw(s, at, way, paint)))

    def walks(self, at, way, frame, coat=police.COAT):
        self.things.append((at[1], lambda s: parked.passer_by(s, at, way, frame, coat)))

    def stands(self, at, way):
        self.things.append((at[1], lambda s: police.walker(s, at, way, VIEWS[way][0])))

    def parent(self, at, way):
        self.things.append((at[1], lambda s: parent(s, at, way)))

    def drawn(self):
        for _foot, draw in sorted(self.things, key=lambda one: one[0]):
            draw(self.scene)
        return self.scene


def parent(scene, at, way):
    """Today's mother with the stroller, as `Stroller` draws the two: it is 24 pixels ahead of her, 17 up or 9 down."""
    if way == "east":
        kit.Mother().draw(scene, at, 20.0)
        return
    view, ahead = ("back", -17.0) if way == "north" else ("front", 9.0)
    here = (at[0], at[1] + ahead)
    her = Image.open(police.ART / f"rig/mother_{view}_a.png").convert("RGBA")
    pram = Image.open(police.ART / f"rig/pram_{view}.png").convert("RGBA")
    size = (pram.width * 7 / 6, pram.height * 7 / 6)
    kit.oval(scene, at, kit.HIS_SHADOW)
    kit.oval(scene, here, kit.STROLLER_SHADOW)
    drawings = [(her, at, None), (pram, here, size)]
    for made, foot, big in drawings if way == "south" else drawings[::-1]:
        wide, high = big or made.size
        kit.stand(scene, made, foot, (wide / 2, high), big)


# ------------------------------------------------------------------------------------ the streets ---


def house_tile(folder, name, paint=None):
    made = Image.open(folder / f"{name}@1x.png").convert("RGBA")
    return police.crowd.tinted(made, paint) if paint else made


class Widths:
    """Where a street's parts begin, counted from the edge of the picture over a house of one tile."""

    def __init__(self, sidewalk=2 * TILE, lane=TILE):
        self.sidewalk, self.lane = sidewalk, lane
        self.house = TILE
        self.curb = self.house + sidewalk
        self.middle = self.curb + lane
        self.far_curb = self.middle + lane
        self.far_house = self.far_curb + sidewalk
        self.whole = self.far_house + TILE
        self.lanes = (self.curb + lane / 2, self.middle + lane / 2)

    def bands(self, curbs, lines):
        """The ground's tiles: name, where it begins and ends. The curb and the line down the middle keep their own tile;
        what is wider than two tiles or one is plain sidewalk and plain road."""
        return [
            ("sidewalk", 0, self.curb - TILE),
            (f"sidewalk_kerb_{curbs[0]}", self.curb - TILE, self.curb),
            ("road", self.curb, self.middle - TILE),
            (f"road_line_{lines[0]}", self.middle - TILE, self.middle),
            (f"road_line_{lines[1]}", self.middle, self.middle + TILE),
            ("road", self.middle + TILE, self.far_curb),
            (f"sidewalk_kerb_{curbs[1]}", self.far_curb, self.far_curb + TILE),
            ("sidewalk", self.far_curb + TILE, self.whole),
        ]


def paved(bands, long, down):
    """The bands laid from west to east one under the other, or with `down` from south to north side by side."""
    whole = bands[-1][2]
    made = Image.new("RGBA", (long, whole) if down else (whole, long))
    for name, begins, ends in bands:
        laid = Image.open(police.ART / f"tiles/{name}.png").convert("RGBA")
        for across in range(begins, ends, TILE):
            piece = min(TILE, ends - across)
            for along in range(0, long, TILE):
                cut = laid.crop((0, 0, TILE, piece) if down else (0, 0, piece, TILE))
                kit.lay(made, cut, (along, across) if down else (across, along))
    return made.resize((made.width * ZOOM, made.height * ZOOM), kit.HARD)


def across(houses, widths, columns):
    """A street from west to east with a house front on its far side and roofs on the near one."""
    made = Street(paved(widths.bands("sn", "sn"), columns * TILE, True), widths)
    for column in range(columns):
        x = column * TILE
        kit.stand(made.scene, house_tile(houses, "wall", BRICK), (x, 0), (0, 0))
        kit.stand(made.scene, house_tile(houses, "wall_base"), (x, 0), (0, 0))
        if column % 5 == 2:
            kit.stand(made.scene, house_tile(houses, "entrance_door"), (x + 16, 32), (16, 32))
        kit.stand(made.scene, house_tile(houses, "roof", ROOFS), (x, widths.far_house), (0, 0))
        kit.stand(made.scene, house_tile(houses, "roof_edge_n"), (x, widths.far_house), (0, 0))
    return made


def upward(houses, widths, rows=9):
    """A street from south to north between two roofs."""
    made = Street(paved(widths.bands("ew", "ew"), rows * TILE, False), widths)
    for row in range(rows):
        for x, edge in ((0, "roof_edge_e"), (widths.far_house, "roof_edge_w")):
            kit.stand(made.scene, house_tile(houses, "roof", ROOFS), (x, row * TILE), (0, 0))
            kit.stand(made.scene, house_tile(houses, edge), (x, row * TILE), (0, 0))
    return made


MEASURES = json.loads((FOLDER / "measures.json").read_text())


def at_the_curb(widths, one, side, along):
    """The spot of a vehicle parked along its street, its side toward the road `OFF_THE_CURB` from the curb. One that is
    too wide for the sidewalk stands with its other side at the house, and so over the road."""
    road, house = (MEASURES[one.name][name] * one.size for name in ("left", "right"))
    if side == "south":
        return along, widths.far_curb + OFF_THE_CURB + road * DOWN
    if side == "north":  # heading west: its left is toward the road
        return along, max(widths.curb - OFF_THE_CURB - road * DOWN, widths.house + house * DOWN)
    if side == "west":
        return max(widths.curb - OFF_THE_CURB - road, widths.house + house), along
    return min(widths.far_curb + OFF_THE_CURB + road, widths.far_house - house), along


def parked_there(street, one, side, along, way):
    """Stands the vehicle at the curb and says where."""
    spot = at_the_curb(street.widths, one, side, along)
    street.vehicle(one, spot, way)
    return spot


def drives(street, one, lane, along, way, paint=None):
    """Puts the vehicle into the first lane or the second, in the lane's middle."""
    middle = street.widths.lanes[lane]
    at = (along, middle + UNDER_THE_LANE) if way in ("east", "west") else (middle, along)
    street.vehicle(one, at, way, paint)
    return at


def streets(models, houses, widths, size):
    """The same two streets with every vehicle at one size, somebody beside the doors of some."""
    car, patrol, van, truck, ice, crew = (
        Vehicle(models, size, name)
        for name in ("car", "police_car", "delivery_van", "fire_truck", "ice_cream_van", "repair_van_fits")
    )
    here = across(houses, widths, 19)
    drives(here, car, 0, 48, "west", police.GREEN)
    drives(here, truck, 0, 190, "west")
    drives(here, patrol, 0, 420, "west")
    first = drives(here, car, 1, 104, "east", police.BROWN)
    second = drives(here, car, 1, 410, "east", police.GREY)
    drives(here, car, 1, 560, "east", police.GREEN)
    parked_van = parked_there(here, van, "north", 300, "west")
    parked_there(here, crew, "north", 500, "west")
    spot = parked_there(here, ice, "south", 330, "east")
    here.stands((spot[0] - 8 * ice.size, spot[1] + ice.near("east") + 5), "north")
    here.walks((100, widths.house + 26), "east", 1)
    here.walks((390, widths.house + 22), "west", 5, OTHER_COAT)
    here.stands((first[0] - 6 * car.size, first[1] + car.near("east") + 4), "south")
    here.stands((second[0] - MEASURES["car"]["rear"] * car.size - 10, second[1] + car.near("east")), "east")
    here.stands((parked_van[0] - MEASURES["delivery_van"]["front"] * van.size - 10, parked_van[1] + 4), "east")
    here.parent((90, widths.far_curb + 46), "east")
    here.parent((250, widths.middle + 4), "north")
    up = upward(houses, widths)
    drives(up, car, 0, 50, "south", police.GREY)
    drives(up, patrol, 0, 214, "south")
    first = drives(up, car, 1, 92, "north", police.BROWN)
    drives(up, car, 1, 250, "north", police.GREEN)
    parked_there(up, van, "east", 206, "north")
    spot = parked_there(up, ice, "west", 106, "south")
    up.stands((spot[0] - MEASURES["ice_cream_van"]["right"] * ice.size - 9, spot[1] + 8), "east")
    up.stands((first[0] + 15 * car.size + 6, first[1] + 2), "west")
    up.walks((widths.far_house - 14, 74), "south", 2, OTHER_COAT)
    up.parent((widths.house + 26, 272), "north")
    return beside_each_other([here.drawn(), up.drawn()])


def beside_each_other(scenes, gap=12):
    high = max(scene.height for scene in scenes)
    page = Image.new("RGB", (sum(s.width for s in scenes) + gap * (len(scenes) - 1), high), kit.PAPER)
    x = 0
    for scene in scenes:
        page.paste(scene.convert("RGB"), (x, high - scene.height))
        x += scene.width + gap
    return page


def under_each_other(pages, gap=14):
    size = (max(p.width for p in pages), sum(p.height for p in pages) + gap * (len(pages) - 1))
    made = Image.new("RGB", size, kit.PAPER)
    y = 0
    for page in pages:
        made.paste(page, (0, y))
        y += page.height + gap
    return made


def three(models, houses, widths):
    """One piece of street at the three sizes, from today's at the left to the one people fit into at the right."""
    cells = []
    for size in SIZES:
        car, van = (Vehicle(models, size, name) for name in ("car", "delivery_van"))
        made = across(houses, widths, 7)
        spot = parked_there(made, van, "north", 100, "west")
        made.stands((spot[0] + MEASURES["delivery_van"]["rear"] * van.size + 12, spot[1] + 4), "west")
        at = drives(made, car, 1, 96, "east", police.BROWN)
        made.stands((at[0] - 8 * car.size, at[1] + car.near("east") + 4), "south")
        made.parent((146, widths.far_curb + 46), "east")
        cells.append(made.drawn())
    return beside_each_other(cells)


# --------------------------------------------------------------------------------- the repair van ---


def repair(models, way, times=2):
    """The repair van with its site at the three sizes. Above the worker is as big as the people who walk by, below he is as
    big as the van has room for. The man beside it is somebody of the crowd. `times` the size on screen."""
    rows = []
    for name in ("repair_van", "repair_van_fits"):
        cells = []
        for size in SIZES:
            van = Vehicle(models, size, name)
            wide = van.picture(way).width
            scene = police.ground((wide + 34, 100), lambda _x, _y: "sidewalk", plain=True)
            foot = 94.0
            van.draw(scene, (wide / 2 + 4, foot - van.near(way)), way)
            police.walker(scene, (wide + 18, foot - 3), "south", "front")
            cells.append(police.enlarged(scene, times))
        rows.append(beside_each_other(cells))
    return under_each_other(rows)


# ------------------------------------------------------------------------------------ at the curb ---


def curb(models, houses, widths, size, cars):
    """The delivery truck, the repair van and the ice cream truck of one size parked along two streets, beside driving cars
    of another size. At +25 % the parent walks past on the sidewalk, at the true size she crosses."""
    truck, ice, crew = (Vehicle(models, size, name) for name in ("delivery_truck", "ice_cream_van", "repair_van_fits"))
    car, shut = Vehicle(models, cars, "car"), float(size) > 1.5
    here = across(houses, widths, 17)
    parked_there(here, truck, "north", 120, "west")
    parked_there(here, crew, "north", 390, "west")
    spot = parked_there(here, ice, "south", 330, "east")
    here.stands((spot[0] - 8 * ice.size, spot[1] + ice.near("east") + 5), "north")
    drives(here, car, 0, 56, "west", police.GREEN)
    drives(here, car, 0, 480, "west", police.GREY)
    drives(here, car, 1, 130, "east", police.BROWN)
    drives(here, car, 1, 440, "east", police.GREEN)
    here.walks((266, widths.house + 24), "west", 5, OTHER_COAT)
    here.walks((200, widths.far_curb + 44), "east", 3)
    here.parent((230, widths.curb + 22) if shut else (112, widths.house + 16), "south" if shut else "east")
    up = upward(houses, widths)
    parked_there(up, truck, "east", 84, "north")
    parked_there(up, crew, "east", 216, "north")
    spot = parked_there(up, ice, "west", 100, "south")
    drives(up, car, 0, 70, "south", police.GREY)
    drives(up, car, 1, 130, "north", police.BROWN)
    up.walks((widths.house + 30, 250), "south", 2, OTHER_COAT)
    house = spot[0] - MEASURES["ice_cream_van"]["right"] * ice.size
    up.parent((widths.middle - 4, 226) if shut else (house - 14, 136), "north")
    return beside_each_other([here.drawn(), up.drawn()])


def numbers(widths):
    """Every vehicle's room at every size, in pixels of the ground. A negative number is how much too wide it is."""
    found = {}
    for name, its in MEASURES.items():
        for size in SIZES:
            wide, long = ((its[a] + its[b]) * float(size) for a, b in (("left", "right"), ("front", "rear")))
            room = {"wide": wide, "long": long, "wide as seen on a street from west to east": wide * DOWN}
            if name not in ("delivery_truck", "ice_cream_van", "repair_van"):
                room["left of the lane, and between two that meet"] = widths.lane - wide
                room["between it and one at the curb"] = (widths.lane - wide) / 2 + OFF_THE_CURB
            if name not in ("car", "police_car", "fire_truck"):
                room["from it to the house, at the curb"] = widths.sidewalk - OFF_THE_CURB - wide
            found.setdefault(name, {})[size] = {what: round(value, 1) for what, value in room.items()}
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--models", type=Path, default=FOLDER / "models", help="what render.sh wrote")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--sidewalk", type=int, default=2 * TILE, help="the width of a sidewalk in pixels")
    parser.add_argument("--lane", type=int, default=TILE, help="the width of a lane in pixels")
    options = parser.parse_args()
    if min(options.sidewalk, options.lane) < TILE:
        parser.error(f"a sidewalk and a lane are at least a tile wide, {TILE}")
    models, houses, out = options.models, options.houses, options.out
    widths = Widths(options.sidewalk, options.lane)
    out.mkdir(parents=True, exist_ok=True)
    words = dict(zip(SIZES, ("today", "25-percent-larger", "true-size"), strict=True))
    kit.keep(three(models, houses, widths), out / "three-sizes.png")
    for size, name in words.items():
        kit.keep(streets(models, houses, widths, size), out / f"street-{name}.png")
    kit.keep(repair(models, "west"), out / "repair-van-side-on.png")
    kit.keep(repair(models, "north"), out / "repair-van-end-on.png")
    for size, name in (("1.25", "half-the-sidewalk"), ("1.90", "true-size")):
        pages = [curb(models, houses, widths, size, cars) for cars in ("1.00", "1.25")]
        kit.keep(under_each_other(pages), out / f"at-the-curb-{name}.png")
    (out / "numbers.json").write_text(json.dumps(numbers(widths), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
