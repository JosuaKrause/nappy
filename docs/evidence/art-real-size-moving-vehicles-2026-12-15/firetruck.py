"""The fire truck at real size coming to a burning building, and its four firefighters going to work with the hose.

    uv run python firetruck.py --layout
    uv run python firetruck.py --renders DIR --firefighters DIR --today DIR --houses DIR --parent DIR --out DIR

Run from the repository root. `--layout` writes this folder's `layout.json`: the scene of
`docs/evidence/burning-building-firefighters-2026-12-14/` round the truck at real size. Its men, its hose and its
water are made for that layout by that folder's own `firefighter.py` and `water.py`, run through `here.py`; their
folder is `--firefighters`. The rest of the folders are those of `clips.py`.

**How the scene is grown.** The firefighters' layout places everything from the truck's middle, for a truck of today's
size parked heading west at the curb: its nose 29.2 px west of the middle, its tail 29.4 east, the curb 16 north, the
house's front 80 north. The truck at real size stands where it drives, in the middle of its lane, so the curb stays 16
north of its middle and the front 80: the ground it stands on is 34.2 deep as the camera sees it and reaches 1.1 px
over the curb line and as much onto the yellow line, which is 4 px wide with its middle 16 south. So a place north of
the truck's middle keeps how far north it is, and one ahead of the nose or behind the tail keeps its distance from it
(26.3 px farther west, 26.5 farther east), since people stay their size. A place along the truck moves 1.9 times as
far from its middle, and one on the road on its near side as its near wheels do, which stand 17.4 south of its middle
where today's stand 14. The man who waits at the curb stands 27 from it and not 11, since the truck's roof hides the
ground behind it that far; what is left between him and the house is still the 28 she needs. The water reaches the
middle of the window five tiles west of the truck's middle, the window nearest to where that puts it.

**What it changes in the firefighters' `compose.py`**, which it runs and does not change: the numbers it holds about the
truck, each grown the same way (where its nose is, how far below its middle its body ends, where the hose on the ground
goes under the second man and over the truck's shadow, where its side ends), and the way the second man walks as he
lays the hose, which is worked out again from the line of the hose at real size, so that the end that comes from his
hand stays on it. `compose.py` stops, as it does for today's truck, when a joint between the pieces of the hose is more
than 1.6 px open; where the laid hose meets the end in his hand it stops at more than 3.2 px here, where it stops at 1.6
for today's truck, since where his picture changes direction the end moves by up to 3.1 px at once.

The burning building is drawn with the game's pictures of the fire (`art/illustrated/burning-building/`), stood as
`BuildingFire` stands them in the windows and the entrance of a front three tiles high; the smoke and the fire on the
roof are left out.
"""

import argparse
import importlib.util
import json
import math
import types
from pathlib import Path

from PIL import Image

FOLDER = Path(__file__).resolve().parent
EVIDENCE = FOLDER.parent
FIREFIGHTERS = EVIDENCE / "burning-building-firefighters-2026-12-14"

NOSE, TAIL = -29.2, 29.4  # today's truck, from its middle (`how-big-the-vehicles-are`'s measures)
GROWN = 1.9
CURB = -16.0  # from the middle of the lane, where the truck drives and stands, at both sizes
NEAR = 17.4 / 14.0  # how far south of its middle its near wheels stand, over how far today's do
WAITS = [15.2, -43.0]  # the third man, where he can be seen behind the truck
WINDOW_X = -160.0


def along(x):
    """Where a place ahead of, beside or behind the truck goes at real size, east of its middle."""
    if x < NOSE:
        return x + NOSE * (GROWN - 1.0)
    if x > TAIL:
        return x + TAIL * (GROWN - 1.0)
    return x * GROWN


def grown(x, y):
    """Where a place of the scene goes at real size."""
    return [round(along(x), 1), round(y * NEAR if y > 0 else y, 1)]


def layout():
    """The firefighters' layout round the truck at real size."""
    told = json.loads((FIREFIGHTERS / "layout.json").read_text())
    spots = json.loads((FIREFIGHTERS / "renders.json").read_text())["spots"]
    made = {
        "what this is": (
            "Where everybody stands round the parked truck at real size, in pixels of the game from the truck's "
            "middle, east and south: the layout of burning-building-firefighters-2026-12-14 grown by firetruck.py. "
            "The truck heads west in its lane at the curb; the house's front is 80 north of its middle and the curb 16 north. "
            "The truck stops in the middle of a tile and a window is in the middle of its tile, so the window the "
            "water reaches is five tiles west of it."
        ),
        "men": {},
        "arrival": {"what this is": told["arrival"]["what this is"] + " The way he lays the hose along is worked "
                    "out from the hose's line at real size (firetruck.py), and is not here."},
        "hose": {"what this is": told["hose"]["what this is"]},
        "water": {"window": [WINDOW_X, told["water"]["window"][1]]},
    }
    for name, man in told["men"].items():
        at = man["at"]
        places = [grown(*spot) for spot in at] if isinstance(at[0], list) else grown(*at)
        made["men"][name] = {**man, "at": places}
    for name in ("lead", "second", "standing", "pacing"):
        way = told["arrival"][name]
        made["arrival"][name] = {"after": way["after"], "way": [grown(*spot) for spot in way["way"]]}
    made["men"]["standing"]["at"] = made["arrival"]["standing"]["way"][-1] = WAITS
    # The end of the hose in the second man's hands is where his picture has it, from where he stands now.
    second = made["men"]["second"]["at"]
    behind = spots["second"]["back_diagonal"]["hose behind"]
    first = [round(second[0] - behind[0], 1), round(second[1] + behind[1] + 1.2, 1), 0]
    points = [first]
    for x, y, up in told["hose"]["points"][1:]:
        points.append([*grown(x, y), round(up * GROWN, 1)])
    made["hose"]["points"] = points
    made["hose"]["up to the first man"] = [grown(*spot) for spot in told["hose"]["up to the first man"]]
    (FOLDER / "layout.json").write_text(json.dumps(made, indent=1) + "\n")
    print(f"wrote {FOLDER / 'layout.json'}")


# ----------------------------------------------------------------------------------- the clip ---


def module(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


# What of the firefighters' `compose.py` holds today's truck's size, and what it is at real size.
NUMBERS = {
    "max(ay, 14.0)": "max(ay, NEAR_SIDE)",
    "((-40, (-99, AT_HIS_FEET)), (13.5, (AT_HIS_FEET, 99)))": "((UNDER_THEM, (-99, AT_HIS_FEET)), (OVER_THE_SHADOW, "
    "(AT_HIS_FEET, 99)))",
    "if y < 12 and x > -4:\n            return [(-4, -99, 99, y)]": "if y < DROPS and x > SIDE_ENDS:\n            return "
    "[(SIDE_ENDS, -99, 99, y)]",
    "return [(min(x, -4), -99, 99, 99)]": "return [(min(x, SIDE_ENDS), -99, 99, 99)]",
    "if self.open > 1.6:": "if self.open > OPEN_AT_MOST:",
}


def firefighters_compose():
    """The firefighters' `compose.py`, believing it stands in this folder, with the truck's numbers at real size."""
    source = (FIREFIGHTERS / "compose.py").read_text()
    for old, new in NUMBERS.items():
        if source.count(old) != 1:
            raise SystemExit(f"the firefighters' compose.py no longer has {old!r} once")
        source = source.replace(old, new)
    made = types.ModuleType("firefighters_compose")
    made.__file__ = str(FOLDER / "compose.py")
    exec(compile(source, str(FIREFIGHTERS / "compose.py"), "exec"), made.__dict__)
    made.NOSE = along(-31.0)
    made.OUT = CURB
    made.NEAR_SIDE = 14.0 * NEAR
    made.UNDER_THEM = -40.0
    made.OVER_THE_SHADOW = 13.5 * NEAR
    made.DROPS = 12.0 * NEAR
    made.SIDE_ENDS = along(-4.0)
    made.OPEN_AT_MOST = 3.2
    return made


def laying(ff, man):
    """The way the second man walks as he lays the hose, worked out from the hose's line: the end that comes from his
    hand is on the line at every step, from where it comes down off the truck to the first man."""
    line = man.report["hose on the ground"]["line"]  # from the first man to the truck
    old = json.loads((FIREFIGHTERS / "layout.json").read_text())["arrival"]["lays"]["way"]
    # Where the end in his hand was on today's way, at its first step, grown: there it begins.
    (px, py), direction = old[0], ff.walked(old, 0.0)[1]
    ex, ey = ending(ff, man, direction)
    start = grown(px + ex, py + ey)
    first = min(range(len(line)), key=lambda k: math.dist(line[k], start))
    way, kept = [], []
    for k in range(first, -1, -1):
        ahead, behind = line[max(k - REACH, 0)], line[min(k + REACH, len(line) - 1)]
        direction = heading(ahead[0] - behind[0], ahead[1] - behind[1])
        # He is drawn laying it only walking west, north-west or north; where the line runs a little south of west
        # as it comes off the truck, he walks west.
        direction = direction if direction in ("north-west", "north") else "west"
        ex, ey = ending(ff, man, direction)
        way.append(([line[k][0] - ex, line[k][1] - ey], direction))
    # A step is kept when it goes the way its own end was worked out for, since that is the way his picture shows him
    # walking along it; one that would turn him round where his picture changes is left out.
    kept = [way[0][0]]
    # North of the truck's middle the ground round the nose is today's, only farther west, and so is his way there.
    last = [grown(*spot) for spot in old[NORTH:]]
    for spot, direction in way[1:]:
        if spot[1] <= last[0][1]:
            break
        if math.dist(spot, kept[-1]) >= 1.5 and heading(spot[0] - kept[-1][0], spot[1] - kept[-1][1]) == direction:
            kept.append(spot)
    return [[round(v, 2) for v in spot] for spot in (*kept, *last)]


NORTH = 4  # the first place of today's way that is north of the truck's middle
REACH = 20  # how many points of the line on each side its direction is read over


def ending(ff, man, direction):
    """Where the end of the hose in the hauling man's hand is from his feet, walking `direction`."""
    view = ff.DIRECTIONS[direction][0].removesuffix("_west")
    ex, ey = man.report["spots"]["hauling"][view]["hose behind"]
    return (-ex if direction != "north" else ex, ey)


def heading(dx, dy):
    names = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
    return names[round(math.atan2(dy, dx) / (math.pi / 4)) % 8]


# ----------------------------------------------------------------------------------- the scene ---

LONG = 384  # the street's length in the clip, twelve tiles
WALL_ROWS = 3  # the front: two floors of windows over the ground floor
FOOT = 32 + WALL_ROWS * 32  # the front's foot, under a row of roof
CURB_Y = FOOT + 64
TRUCK_X = 208  # the middle of a tile, five tiles east of the middle of the window the water reaches
STOPS = 1.2  # when the truck stands, from the clip's start
SECONDS = 8.5  # how long the two clips of the arrival are
FIRE = Path("art/illustrated/burning-building")
LOOPS = {"window_a": (-1, 34), "window_b": (-1, 34), "window_c": (-1, 14), "window_alight": (-1, 7), "door": (0, 42)}
DOOR_COLUMN = 4
BURNING = 8  # the burning building's columns, from the west end; the house beside it does not burn
# What the few colors of the larger clip would lose: the flames' yellow, the yellow line under the truck's shadow, and
# the dark of the water's edge.
OWN = ((250, 183, 76), (170, 151, 102), (87, 140, 173))
LOOP = 4.8  # the firefighters' loop: the water's pictures and the man who paces go round in it


def kind_of(column, row, last, may_be_quiet):
    """Which of the four window fires burns in a window, as `BuildingFire._kind_of()` picks it."""
    if may_be_quiet and (2 * column + 2 * row + 3 * column * row) % 6 == 2:
        return "alight"
    if last:
        return "c"
    mixed = (column * 7 + row * 5 + column * column * 3 + column * row * 2) % 11
    return ("a", "c", "b", "c")[(column + 2 * row + (1 if mixed > 7 else 0)) % 4]


class Front:
    """The street with the burning building along it: a row of roof, the front three tiles high with a window in every
    other column of its two upper floors and the entrance on the ground floor, the sidewalk, the road, the other
    sidewalk, of which the clip shows 40 rows. The building that burns is eight tiles wide; every window of
    it and its entrance burn, each one loop of eight pictures at ten a second, starting where `BuildingFire` starts it,
    so that nothing burns in step. The house beside it, to the east, does not burn: its windows are dark or lit."""

    def __init__(self, clips, houses):
        self.clips = clips
        kit, house = clips.kit, clips.house
        made = Image.new("RGBA", (LONG, CURB_Y + 64 + 40))
        clips.lay_bands(made, clips.bands(FOOT, 64, 64, "sn", "sn"), (0, LONG), True)
        for x in range(0, LONG, 32):
            kit.lay(made, house(houses, "roof", clips.ROOFS), (x, 0))
            kit.lay(made, house(houses, "roof_edge_s"), (x, 0))
            for y in range(32, FOOT, 32):
                kit.lay(made, house(houses, "wall", clips.BRICK), (x, y))
            kit.lay(made, house(houses, "wall_base"), (x, FOOT - 32))
            column = x // 32
            if column >= BURNING and column % 2:
                for row in range(WALL_ROWS - 1):
                    lit = "window_lit" if (column + row) % 4 == 1 else "window_dark"
                    kit.lay(made, house(houses, lit), (x, 32 + row * 32))
        self.ground = made.resize((made.width * clips.ZOOM, made.height * clips.ZOOM), clips.HARD)
        windows = [(column, row) for row in range(WALL_ROWS - 1) for column in range(1, BURNING, 2)]
        self.pieces = []
        # The upper floor first and each floor from its east end, so that a flame lies over its neighbors.
        for column, row in sorted(windows, key=lambda cell: (cell[1], -cell[0])):
            kind = "window_" + kind_of(column, row, column == BURNING - 1, len(windows) >= 6)
            corner = (column * 32, 32 + row * 32)
            self.pieces.append((kind, corner, 3 * column + 2 * row))
        self.pieces.insert(0, ("door", (DOOR_COLUMN * 32, FOOT - 36), 0))

    def burning(self, t):
        """The fire at `t` seconds, drawn before anything else of the scene."""
        step = math.floor((t + 3.0) * 10.0)

        def draw(scene):
            for kind, (x, y), starts in self.pieces:
                made = self.clips.picture(FIRE / f"{kind}_{(step + starts) % 8}.png")
                ax, ay = LOOPS[kind]
                self.clips.kit.stand(scene, made, (x - ax, y - ay), (0, 0))

        return [(-1e9, draw)]


def film(clips, ff, options):
    """The fire truck's two clips: arriving at the burning building, and driving up a street."""
    look = clips.Kit(options)
    man = ff.Firefighter(options.firefighters)
    ff.LAYOUT["arrival"]["lays"] = {"way": laying(ff, man)}
    today = clips.Today(clips.engine.Today(look.today))
    real = clips.ModelVan(options.renders / "fire_truck", "fire_truck")
    front = Front(clips, look.houses)
    panels = []
    for big in (False, True):
        truck = real if big else today
        y = round(CURB_Y - CURB)
        ff.TRUCK = (TRUCK_X, y)
        if big:
            ff.UNDERSIDE = underside(clips, real, (TRUCK_X, y)) - y
            work = ff.Arrival(man)
            if STOPS + max(work.done, *work.there.values()) > SECONDS - 0.8:
                raise SystemExit("the clip ends before its men are at work")
        panels.append(arriving(clips, ff, front, truck, (TRUCK_X, y), work if big else None, look))
    # One file for each panel: the two side by side are larger than a file here may be even in 64 colors.
    title = "The fire truck comes to a burning building, and its firefighters go to work"
    where = "At a burning building on a street running across the screen (road 64, sidewalks 64)"
    for panel, stem, words, own in (
        (panels[0], "fire-truck-arrives-today", "Today: the game's fire engine; the game has no firefighters", ()),
        (panels[1], "fire-truck-arrives", clips.REAL, OWN),
    ):
        base, (place,) = clips.page((words,), [panel.ground.size], title, where)
        frames = []
        for frame in range(round(SECONDS * clips.FPS)):
            made = base.copy()
            made.paste(panel.drawn(frame / clips.FPS).convert("RGB"), place)
            frames.append(made)
        clips.save_clip(clips.file_of(options.out, stem), frames, own)
    print(json.dumps({
        "the truck stands after, s": STOPS,
        "and then, in seconds": {
            **{f"the {name} one is in his place": round(at, 1) for name, at in work.there.items()},
            "the second one takes the end of the hose": round(work.takes, 1),
            "both have it": round(work.hands, 1),
            "the water climbs": round(work.climbs, 1),
            "it is at the window": round(work.done, 1),
        },
        "gaps between the pieces of the hose, px": [round(v, 1) for v in work.joints],
        "the widest gap while it is laid and handed over, px": round(work.open, 1),
        "rows of the truck's body under its middle": ff.UNDERSIDE,
    }, indent=1))
    up = [driving(clips, look, today, look.up(False)), driving(clips, look, real, look.up(True))]
    clips.filmed(options.out, "fire-truck", up, "The fire truck called to a fire, driving", 4.0, ("up",))


def underside(clips, truck, at):
    """The last row of the truck's body under its middle, standing still at `at`."""
    made = truck.picture("west", False, 0)
    column = [made.getpixel((made.width // 2, row))[3] for row in range(made.height)]
    lowest = max(row for row, alpha in enumerate(column) if alpha)
    foot = at[1] + truck.near("west") + truck.empty("west")
    return math.floor(foot - made.height + lowest + 1)


def arriving(clips, ff, front, truck, spot, work, look):
    """The truck comes along the street in its lane at 190 px a second and stands there at the curb; at real size its men come out and
    go to work, as the firefighters' `compose.py` times it; the parent walks along the front under the water."""
    x, y = spot
    grown_by = NEAR if work else 1.0

    def scene(t):
        since = t - STOPS
        here = (x + max(0.0, -since) * clips.ENGINE, y)
        items = front.burning(t)
        items.append((y + 13.0 * grown_by, lambda s: truck.draw(s, here, "west", abs(here[0] - x))))
        if work:
            coming = work.coming(since, LOOP)
            items += work.things(since - work.there["pacing"], LOOP) if coming is None else coming
        return items

    her = clips.Route((-30.0, FOOT + 14.0), "east", 0.5).go((LONG + 400.0, FOOT + 14.0), clips.WALK)
    him = clips.Route((LONG + 20.0, CURB_Y + 64.0 + 26.0), "west").go((-400.0, CURB_Y + 64.0 + 26.0), clips.STROLL)
    return clips.Panel(front.ground, [scene, clips.pushing(look.parent, her), clips.person(him, clips.OTHER_COAT)])


def driving(clips, look, truck, street):
    """The truck up the street and down it, called to a fire at 190 px a second, and the people beside it."""
    things = []
    for way, start in (("north", 0.2), ("south", 2.0)):
        sign = 1 if way == "south" else -1
        begin = -120 if sign > 0 else street.long + 120
        a, b = street.point(begin, street.lane(way)), street.point(begin + sign * (street.long + 240), street.lane(way))
        things.append(clips.vehicle(truck, clips.Route(a, way, start).go(b, clips.ENGINE)))
    return clips.Panel(street.ground, things + clips.people_along(look, street, 4.0))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--layout", action="store_true", help="write layout.json and nothing else")
    for name, words in (
        ("renders", "what render.sh wrote"),
        ("firefighters", "what firefighter.py and water.py wrote, run through here.py"),
        ("today", "today's drawings"),
        ("houses", "the building tiles"),
        ("parent", "the parent's and the stroller's pictures"),
        ("out", "the folder the clips go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, help=words)
    options = parser.parse_args()
    if options.layout:
        layout()
        return
    needed = ("renders", "firefighters", "today", "houses", "parent", "out")
    missing = [name for name in needed if not getattr(options, name)]
    if missing:
        parser.error("needs " + ", ".join(f"--{name}" for name in missing))
    clips = module(FOLDER / "clips.py", "clips")
    options.out.mkdir(parents=True, exist_ok=True)
    film(clips, firefighters_compose(), options)


if __name__ == "__main__":
    main()
