"""Writes where each part of the fronts stands, as its model has it: `places.json`, which is installed beside the pictures
(`art/illustrated/house-fronts/`) for the game's table to be held to. It renders nothing.

Run by Blender, with no window, from the root of the repository, after `make_front.py` and `gardens_shadow.py`:

    blender --background --factory-startup --python-exit-code 1 --python places.py -- --hers DIR --out DIR

`--hers` is the folder with their `front.json` and `shadow.json`. For each part: `ground_point`, in pixels from its
picture's top left corner, the west end of its first bay on the line of its floor; `bays`, how wide the wall is that it
was modelled in, 0 for a sheet and a sign, and left out for her steps and gardens, whose script does not say it; and
`openings`, the holes of the wall it fills as (x, y, width, height) from the ground point, y down the screen. A sheet's
and a sign's ground point is under its middle. A shop's openings are its door and its window, and a portico's is what
one sees between its columns, since its own hole in the wall lies behind the beam and the steps. A window with a room behind it has
its `room` too: the model it is rendered from, whatever its light, so the two pictures of one room have the same. A room
modelled whole has the window's `bay` as well, which of the windows the room has at once it is from the west.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [
    str(HERE),
    str(HERE.parent / "sandy-penguin-rooms-behind-the-windows-2026-12-22"),
    str(HERE.parent / "curly-marten-cages-round-the-cooling-machines-2026-12-22"),
]

import missing  # noqa: E402  (it adds the folders of the models)

import cages  # noqa: E402
import graffiti  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import posters  # noqa: E402
import rooms  # noqa: E402
import shops  # noqa: E402
import unlit  # noqa: E402
from drawing import C, S  # noqa: E402
from fronts import BAY, HouseDoor  # noqa: E402

FLOOR = 64
# The rooms of the first fronts, whose things stood where they were seen; `homes.py` models whole ones.
OLD_ROOMS = (
    *("window_dark_plant", "window_lit_lamp", "window_lit_kitchen", "window_lit_books", "window_lit_flowers"),
    *("window_tall_dark", "window_tall_lit"),
)
# The folder of the first fronts has two gardens and her door in another light; the ground's are taken.
# The first cooling machines are not taken either: `cages.py` has others.
NOT_TAKEN = ("yard_", "her_door_", "window_dark_cooler")
# What a window with a room behind it is called, which the boarded up, the broken and the burnt ones are not.
ROOMS = ("window_lit_", "window_dark_", "window_tall_lit", "window_tall_dark")


class Told(Exception):
    """What a part's scene would have been built with."""


def measured(build):
    """How many bays wide the wall is that a part's scene is built in, and the holes in it. The scene is not built."""

    def told(_build, wide, _rows, holes, *_more):
        raise Told(round(wide / BAY), holes)

    kept, kit.standing = kit.standing, told
    try:
        build()
    except Told as answer:
        return answer.args
    finally:
        kit.standing = kept
    raise SystemExit("a part that is built in no wall")


def room_behind(build):
    """The model of the room a window is rendered from: what its script stands behind the window and before it. The
    window is not built; asking for it is enough."""

    def told(window, _scene, _middle, _floor, within, before=None, _barred=False, **_more):
        raise Told(", ".join(filter(None, (getattr(window, "which", within), before))))

    kept, houses.Window.__init__ = houses.Window.__init__, told
    try:
        build()
    except Told as answer:
        return answer.args[0]
    finally:
        houses.Window.__init__ = kept
    raise SystemExit("a window with no room")


def seen(west, east, low, high, floor=0):
    """A hole from its two ends and its heights in the model, as a rectangle on the screen over a floor's line."""
    top, foot = floor - high * C, floor - low * C
    return [round(v, 2) for v in (west, top, east - west, foot - top)]


def shop_openings():
    front = shops.Storefront
    return [seen(*front.DOOR, front.LEVEL, front.HEAD), seen(*front.WINDOW, front.RISER, front.HEAD)]


def portico_opening():
    """Between the shafts of the two columns, from the front edge of the beam to the porch's floor at the doors."""
    middle, column, shaft = BAY, 29.5, 5.0
    beam_z, beam_y, floor_z = houses.Portico.HEAD - 1.0, -3.0, 7.2
    top, foot = -(beam_z * C + beam_y * S), -(floor_z * C + houses.Portico.DEEP * S)
    half = column - shaft
    return [[round(v, 2) for v in (middle - half, top, 2 * half, foot - top)]]


def under_its_middle(foot):
    """The place of a sheet or a sign: `make.py` counts from the bay it is rendered in the middle of."""
    return {"ground_point": [foot[0] + round(make.MIDDLE), foot[1]], "bays": 0, "openings": []}


def of_part(name, build, west, foot, size, told=True):
    line = next((rows for part, rows in (make.OVER | cages.OVER).items() if name.startswith(part)), 0)
    place = {"ground_point": [-west, size[1] + foot - line]}
    if name.startswith("poster_"):
        return under_its_middle(place["ground_point"])
    bays, holes = measured(build)
    if name.startswith("shop_"):
        openings = [] if name.endswith(("_shut", "_boarded")) else shop_openings()
    elif name.startswith("portico"):
        openings = portico_opening()
    else:
        openings = [seen(*hole, floor=line) for hole in holes]
    place |= {"bays": bays, "openings": openings}
    return place | {"room": room_behind(build)} if told and name.startswith(ROOMS) else place


def whole_rooms():
    """The windows of the rooms modelled whole, each measured in a wall with no other window."""
    places = {}
    for name, view in rooms.views().items():
        alone = make.bay(None, view.kind.hole(make.MIDDLE, 1))
        places[name] = of_part(name, alone, *make.WINDOW, told=False) | {"room": view.room, "bay": view.bay}
    # The windows that stand otherwise for what moves in them (`busy-goose-something-moves-in-the-rooms-2026-12-22/moving.py`): the same
    # frame in the same hole.
    stand_ins = {"bathroom_shower": "bathroom_washing", "bathroom_shower_mirrored": "bathroom_washing_mirrored",
                 "bedroom_drawers": "bedroom_airing", "bedroom_drawers_mirrored": "bedroom_airing_mirrored",
                 "living_shelves": "living_shelves_film", "living_doorway": "living_doorway_film"}  # fmt: skip
    for light in ("window_lit_", "window_dark_"):
        for bars in ("", "_bars"):
            for room, stands in stand_ins.items():
                places[light + stands + bars] = places[light + room + bars]
    return places


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--hers", type=Path, required=True, help="the folder with front.json and shadow.json")
    parser.add_argument("--out", type=Path, required=True, help="the folder places.json goes to")
    options = parser.parse_args(argv)
    parts = {name: part for name, part in make.PARTS.items() if not name.startswith(OLD_ROOMS)}
    parts |= missing.windows() | missing.burnt_under_the_ledge() | missing.portico()
    parts |= {name: window.part() for name, window in rooms.covered().items()}
    sheets = {f"poster_{kind}": (None, 16, 18, (32, 36)) for kind in posters.KINDS} | missing.torn_sheets(None)
    places = {name: of_part(name, *part) for name, part in (parts | sheets).items() if not name.startswith(NOT_TAKEN)}
    places |= {name: of_part(name, *part) for name, part in cages.parts().items()}
    places |= whole_rooms()
    signs = {name: how for name, how in make.SIGNS.items() if how[0] == "wall"} | missing.signs()
    for name, (_what, which, _pair) in signs.items():
        places[name] = under_its_middle(graffiti.place(which)[1])
    # `make.py` renders the bricks as four bays by three floors, standing on the line; the line at a house's side is a
    # floor of `missing.py`.
    places["bricks"] = {"ground_point": [0, 3 * FLOOR], "bays": 4, "openings": []}
    places["edge"] = {"ground_point": [0, FLOOR], "bays": 0, "openings": []}
    hers = json.loads((options.hers / "front.json").read_text())
    for name, told in hers.items():
        if name.startswith("her_") and name != "her_steps":  # those are the ground's
            places[name] = {"ground_point": told["foot"]}
            if name.startswith("her_door_"):
                places[name] |= {"bays": 1, "openings": [seen(*HouseDoor.hole(make.MIDDLE))]}
    for name, foot in json.loads((options.hers / "shadow.json").read_text()).items():
        places[name] = {"ground_point": foot}
    for name in (*unlit.HOUSE_DOORS, *unlit.OPEN_SHOPS, *unlit.HERS):  # the same model on the same canvas
        places[f"{name}_dark"] = places[name]
    for name in unlit.HOUSE_DOORS:  # and under its boards
        places[f"{name}_boarded"] = places[name] | {"openings": []}
    options.out.mkdir(parents=True, exist_ok=True)
    rows = (f" {json.dumps(name)}: {json.dumps(places[name])}" for name in sorted(places))
    (options.out / "places.json").write_text("{\n" + ",\n".join(rows) + "\n}\n")
    print("made places.json", len(places), flush=True)


if __name__ == "__main__":
    main()
