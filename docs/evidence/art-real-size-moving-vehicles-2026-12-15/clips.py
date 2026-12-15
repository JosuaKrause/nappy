"""Clips of every modelled vehicle that drives, at real size and moving, on the streets of plan Q, beside today's.

    uv run python clips.py --renders DIR --today DIR --houses DIR --parent DIR --out DIR [--only NAME]...

Run from the repository root. `--renders` holds what `render.sh` wrote, `--today` today's drawings and `--houses` the
building tiles as `tools/svg-preview.sh --scale 1` writes them, and `--parent` the modelled parent and stroller of pull
request #2311 (README, "Make them again"). Each clip is at the game's speed, 30 pictures a second, and at the size on
screen: two pixels for each pixel of the game, never enlarged from there.

Each object has two clips, one on a street running across the screen and one on a street running up it (the car's
second is a crossroads, where it turns), named `<object>-across.webp` and `<object>-up.webp`, with `-2` at the end of a
name whose picture was made again after it was shown (`AGAIN`). A clip has two panels side by side.
On the left is the game today: today's drawing of the vehicle on today's street, a road of 64 both ways. On
the right is real size: the model 1.9 times today's on plan Q's street, a road of 64 on a street running across the
screen and of 96 on one running up, a sidewalk of 64 everywhere. Everything else is the same in both panels: the same
people at the same size, doing the same thing at the same moment. People stay the size they are.

A vehicle is stood by the spot on the ground under its middle: in a lane, the lane's middle; parked, by the ground its
tires stand on (`parked()`).
A modelled one is laid as `sized.py` of pull request #2339 lays it, by the rows its render reports; today's by its
own folder's `compose.py`, as the game draws it.
"""

import argparse
import collections
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageSequence

FOLDER = Path(__file__).resolve().parent
EVIDENCE = FOLDER.parent


def module(folder, name):
    spec = importlib.util.spec_from_file_location(name, EVIDENCE / folder / "compose.py")
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


police = module("brisk-toad-blender-police-car-2026-12-14", "police_compose")
unmarked = module("brisk-toad-blender-unmarked-van-2026-12-14", "unmarked_compose")
riot = module("brisk-toad-blender-riot-van-2026-12-14", "riot_compose")
army = module("brisk-toad-blender-army-truck-2026-12-14", "army_compose")
engine = module("brisk-toad-blender-fire-truck-2026-12-14", "fire_compose")
kit, crowd = police.kit, police.crowd
TILE, ZOOM, HARD = kit.TILE, kit.ZOOM, kit.HARD
WAYS, VIEWS = police.WAYS, police.VIEWS
ART = Path("art/illustrated")
FPS = 30
BRICK, ROOFS = "b08a74", "8d7f74"
GREY, GREEN, BROWN, BLUE = police.GREY, police.GREEN, police.BROWN, "5d6a7d"
COAT, OTHER_COAT = police.COAT, "7a6a52"
YELLOW = "e3a21c"  # the taxi's paint (`Palette.TAXI_PAINT`)

# Speeds in pixels a second (`Tuning`, `EventCatalogue`).
CAR, TURNING = 150.0, 60.0  # a crowd car between `CAR_SPEED`'s two, and `CAR_TURN_SPEED`
PATROL = 74.0  # the police car's route
VAN = 130.0  # the unmarked van driving up
CONVOY = 120.0  # the army truck
ENGINE = 190.0  # the fire truck called to a fire
STROLL, WALK, SPRINT = 60.0, 92.0, 130.0  # a passer-by, her walk, a man running after somebody
STEP, BOB = 8.0, 64.0  # `RollingWheels.STEP`, `WheelBob.WAVELENGTH`
WALKER_CYCLE, PARENT_CYCLE = 54.0, 92.0 / 1.7  # `WalkerFigure.CYCLE`, `PushingFigure.WALK_CYCLE`
DOWN = 0.643  # of its length, what the camera sees of ground that runs away from it (40 degrees)


def lift(travelled):
    """How far a body has risen off its wheels, by `RollingWheels.lift()`: the bob moves on a step at a time."""
    return police.lift(math.floor(travelled / STEP) * STEP)


def heading(dx, dy):
    """The direction of the eight that a way on the map is nearest to."""
    names = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
    return names[round(math.atan2(dy, dx) / (math.pi / 4)) % 8]


# ------------------------------------------------------------------------------------ the vehicles ---


class Model:
    """A modelled vehicle as `render.py` wrote it, stood by the spot on the ground under its middle."""

    real = True

    def __init__(self, folder, name):
        self.folder, self.name = folder, name
        self.report = json.loads((folder / "report.json").read_text())["shadow"]

    def near(self, way):
        return self.report["middle"][way]

    def empty(self, way):
        return self.report["empty rows"][way]

    @functools.cache
    def cast(self, way):
        return Image.open(self.folder / "shadow" / f"{self.name}_{way}.png").convert("RGBA")

    def draw(self, scene, at, way, travelled=0.0, state=None):
        foot = at[1] + self.near(way)
        anchor = self.report["anchor"]
        police.shade(scene, self.cast(way), (at[0] - anchor[0], foot - anchor[1]))
        step = math.floor(travelled / STEP) % 3
        for wheels in (True, False):
            made = self.picture(way, wheels, step, state)
            risen = 0.0 if wheels else lift(travelled)
            kit.stand(scene, made, (at[0], foot + self.empty(way) - risen), (made.width / 2, made.height))


class ModelCar(Model):
    """The crowd's car or the taxi: a white body in a paint, its trim, its wheels; the west is the east mirrored."""

    def __init__(self, folder, name, paint):
        super().__init__(folder, name)
        self.paint = paint

    @functools.cache
    def picture(self, way, wheels, step, _state=None):
        view, mirrored = VIEWS[way]
        part = lambda kind: Image.open(self.folder / f"{self.name}_{view}_{kind}.png").convert("RGBA")  # noqa: E731
        if wheels:
            made = part(f"wheels_{0 if view in ('front', 'back') else step}")
        else:
            made = crowd.tinted(part("body"), self.paint)
            made.alpha_composite(part("trim"))
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made


class ModelPolice(Model):
    """The police car, a picture of its own in each of the eight directions."""

    @functools.cache
    def picture(self, way, wheels, step, _state=None):
        kind = f"wheels_{0 if way in ('south', 'north') else step}" if wheels else "body"
        return Image.open(self.folder / f"police_car_{way}_{kind}.png").convert("RGBA")


class GamePolice(police.Today):
    """Today's police car as the game draws it: the modelled one at today's size (`ModelledVehicle`), a picture of
    its own for each of the eight ways it heads, none mirrored, and the long shadow of its shape laid with the point
    of its canvas `EventPictures.MODELLED_VEHICLES` names on the middle of its ground line."""

    def __init__(self):
        super().__init__(ART / "event-vehicles")

    @functools.cache
    def picture(self, direction, wheels=False, phase=None):
        name = f"police_car_{direction}" + ("_wheels" if wheels else "")
        return Image.open(self.folder / f"{name}.png").convert("RGBA")

    def shadow(self, scene, ground_line, direction):
        made = Image.open(ART / f"long-shadows/police_car_{direction}.png").convert("RGBA")
        police.shade(scene, made, (ground_line[0] - 26.0, ground_line[1] - 25.0))


class ModelVan(Model):
    """A van or a truck, by the folders of the states its own script renders: `shut` (or `still`), a door open
    (`right`, `left`), a step of its wheels (`wheel_1`, `wheel_2`), a step of the sliding door (`slide_1` to `_4`)."""

    def __init__(self, folder, name, first="shut"):
        super().__init__(folder, name)
        self.first = first

    @functools.cache
    def picture(self, way, wheels, step, state=None):
        state = state or self.first
        if wheels and step and state == self.first and (self.folder / f"wheel_{step}").exists():
            if way not in ("south", "north"):
                state = f"wheel_{step}"
        kind = "wheels" if wheels else "body"
        return Image.open(self.folder / state / f"{self.name}_{way}_{kind}.png").convert("RGBA")


class TodayCar:
    """One of the crowd's cars as the game draws it today (`CarLook`): the west is the east mirrored. A taxi is one
    with a body and a trim of its own, on the same wheels and the same long shadow."""

    real = False

    def __init__(self, paint, taxi=False):
        self.paint = paint
        self.own = ART / ("crowd-taxi/taxi" if taxi else "svg-transfer/crowd/car")

    @functools.cache
    def picture(self, way, wheels, step):
        view, mirrored = VIEWS[way]
        if wheels:
            kind = "wheels" if step == 0 or view in ("front", "back") else f"wheels_{step}"
            made = Image.open(ART / f"svg-transfer/crowd/car_{view}_{kind}.png").convert("RGBA")
        else:
            body, trim = (Image.open(f"{self.own}_{view}_{kind}.png").convert("RGBA") for kind in ("body", "trim"))
            made = crowd.tinted(body, self.paint)
            made.alpha_composite(trim)
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def draw(self, scene, at, way, travelled=0.0, state=None):
        x, y = WAYS[way]
        line = (at[0], at[1] + 26.0 * abs(y) + 14.0 * abs(x))
        police.shade(scene, Image.open(ART / f"long-shadows/car_{way}.png").convert("RGBA"), (line[0] - 27, line[1] - 27))
        foot = line[1] + police.EMPTY[VIEWS[way][0]]
        for wheels in (False, True):
            made = self.picture(way, wheels, math.floor(travelled / STEP) % 3)
            risen = 0.0 if wheels else lift(travelled)
            kit.stand(scene, made, (at[0], foot - risen), (made.width / 2, made.height))


class Today:
    """Today's drawing of an event's vehicle, by the `Today` of its own folder's `compose.py`. `line` is how far under
    its middle that class wants the point it is given."""

    real = False

    def __init__(self, drawing, line=None, moving=True, stateful=False):
        self.drawing, self.line, self.moving, self.stateful = drawing, line, moving, stateful

    def draw(self, scene, at, way, travelled=0.0, state=None):
        point = (at[0], at[1] + (self.line(way) if self.line else 0.0))
        given = [state or "shut"] if self.stateful else []
        if self.moving:
            given.append(travelled)
        self.drawing.draw(scene, point, way, *given)


# -------------------------------------------------------------------------------------- the people ---


@functools.cache
def picture(path):
    return Image.open(path).convert("RGBA")


def walker(scene, at, way, ground, coat=COAT, standing=False):
    """Somebody of the crowd walking, as `WalkerFigure` draws the walk by hand; the frame is the ground covered."""
    view, mirrored = VIEWS[way]
    frame = math.floor(ground / WALKER_CYCLE * 8 + 0.5) % 8
    pose = "stand" if standing else f"by_hand_{frame}"
    shadow = picture(ART / f"long-shadows/walker_{way}_{pose}.png")
    police.shade(scene, shadow, (at[0] - 26.0, at[1] - 7.0))
    made = crowd.tinted(picture(ART / f"crowd-walkers/walker_{view}_body_{pose}.png"), coat)
    made.alpha_composite(picture(ART / f"crowd-walkers/walker_{view}_trim_{pose}.png"))
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    kit.stand(scene, made, (at[0], at[1] + 7.0), (made.width / 2, made.height))


# Where the stroller stands before the parent (`PushingFigure.STROLLER_PLACES`), by direction.
STROLLER = {
    "east": (27.0, -2.0), "south-east": (19.0, 6.0), "south": (0.0, 10.0), "south-west": (-19.0, 6.0),
    "west": (-27.0, -2.0), "north-west": (-19.0, -10.0), "north": (0.0, -13.0), "north-east": (19.0, -10.0),
}


class Parent:
    """The modelled mother pushing the stroller, as `PushingFigure` picks and places the two."""

    def __init__(self, folder):
        self.folder = folder / "art" / "illustrated"

    def draw(self, scene, at, way, ground, standing=False):
        frame = math.floor(ground / PARENT_CYCLE * 8 + 0.5) % 8
        her = picture(self.folder / "mother" / (f"stand_{way}.png" if standing else f"walk_{way}_{frame}.png"))
        rolled = math.floor(ground / STEP) % 3
        name = f"{way}_{rolled}" if rolled and way not in ("south", "north") else way
        pram = picture(self.folder / "stroller" / f"{name}.png")
        ahead = STROLLER[way]
        here = (at[0] + ahead[0], at[1] + ahead[1])
        kit.oval(scene, at, kit.HIS_SHADOW)
        kit.oval(scene, here, kit.STROLLER_SHADOW)
        drawn = [(her, at, 6.0), (pram, here, 7.0)]
        for made, foot, under in drawn[::-1] if ahead[1] < STROLLER["east"][1] else drawn:
            kit.stand(scene, made, (foot[0], foot[1] + under), (made.width / 2, made.height))


def policeman(scene, at, way, pose, ground=0.0):
    """The modelled policeman as the game draws him (`ModelledFigure.policeman()`): his picture ends 7 under the ground
    point, his long shadow is laid 35 left and 6 up of it."""
    cycles = {"walk": 54.0, "sprint": 86.7, "hold": 54.0}
    name = f"{pose}_{way}"
    if pose in cycles:
        name += f"_{math.floor(ground % cycles[pose] / cycles[pose] * 8 + 0.5) % 8}"
    police.shade(scene, picture(ART / f"long-shadows/policeman_{name}.png"), (at[0] - 35.0, at[1] - 6.0))
    made = picture(ART / f"policeman/{name}.png")
    kit.stand(scene, made, (at[0], at[1] + 7.0), (made.width / 2, made.height))


# ------------------------------------------------------------------------------------- the streets ---


@functools.cache
def tile(name):
    return Image.open(ART / f"svg-transfer/tiles/{name}.png").convert("RGBA")


def house(houses, name, paint=None):
    made = Image.open(houses / f"{name}@1x.png").convert("RGBA")
    return crowd.tinted(made, paint) if paint else made


def bands(start, sidewalk, road, curbs, lines):
    """The ground across a street from its first house to its other: name, where it begins and where it ends."""
    curb = start + sidewalk
    middle, far = curb + road // 2, curb + road
    return [
        ("sidewalk", start, curb - TILE),
        (f"sidewalk_kerb_{curbs[0]}", curb - TILE, curb),
        ("road", curb, middle - TILE),
        (f"road_line_{lines[0]}", middle - TILE, middle),
        (f"road_line_{lines[1]}", middle, middle + TILE),
        ("road", middle + TILE, far),
        (f"sidewalk_kerb_{curbs[1]}", far, far + TILE),
        ("sidewalk", far + TILE, far + sidewalk),
    ]


def lay_bands(made, laid, along, across_is_y):
    """Lays the bands over the picture, each a tile's repeat along the street; a band narrower than a tile is the
    tile's first rows or columns."""
    for name, begins, ends in laid:
        for across in range(begins, ends, TILE):
            piece = min(TILE, ends - across)
            for at in range(along[0], along[1], TILE):
                if across_is_y:
                    kit.lay(made, tile(name).crop((0, 0, TILE, piece)), (at, across))
                else:
                    kit.lay(made, tile(name).crop((0, 0, piece, TILE)), (across, at))


class Street:
    """A piece of street that runs across the screen or up it, its ground drawn at the size on screen.

    Across, from the top: a roof and the house's wall with doors, the far sidewalk, the road, the near sidewalk and
    the edge of the roofs on the near side. Up, from the left: a roof's edge, the west sidewalk, the road, the east
    sidewalk and a roof's edge. `road` is 64 or 96; a sidewalk is 64."""

    SIDEWALK = 64

    def __init__(self, houses, across, road, long):
        self.across, self.road, self.long = across, road, long
        start = TILE if across else TILE // 2
        self.house, self.curb = start, start + self.SIDEWALK
        self.middle, self.far_curb = self.curb + road / 2, self.curb + road
        self.far_house = self.far_curb + self.SIDEWALK
        self.wide = self.far_house + (TILE // 2)
        size = (long, self.wide) if across else (self.wide, long)
        made = Image.new("RGBA", size)
        laid = bands(start, self.SIDEWALK, road, "sn" if across else "ew", "sn" if across else "ew")
        lay_bands(made, laid, (0, long), across)
        if across:
            for x in range(0, long, TILE):
                kit.lay(made, house(houses, "wall", BRICK), (x, 0))
                kit.lay(made, house(houses, "wall_base"), (x, 0))
                kit.lay(made, house(houses, "roof", ROOFS), (x, self.far_house))
                kit.lay(made, house(houses, "roof_edge_n"), (x, self.far_house))
            for x in range(2 * TILE + 16, long, 5 * TILE):
                door = house(houses, "entrance_door")
                kit.lay(made, door, (x - door.width // 2, self.house - door.height))
        else:
            for y in range(0, long, TILE):
                for x, edge in ((start - TILE, "roof_edge_e"), (self.far_house, "roof_edge_w")):
                    kit.lay(made, house(houses, "roof", ROOFS), (x, y))
                    kit.lay(made, house(houses, edge), (x, y))
        self.ground = made.resize((made.width * ZOOM, made.height * ZOOM), HARD)

    def lane(self, way):
        """The middle of the lane a vehicle heading `way` drives in: on the right of the road, as in the game."""
        quarter = self.road / 4
        if self.across:
            return self.middle - quarter if way == "west" else self.middle + quarter
        return self.middle - quarter if way == "south" else self.middle + quarter

    def point(self, along, across):
        """A point by how far along the street and how far across it."""
        return (along, across) if self.across else (across, along)


class Crossroads:
    """Two streets crossing: one running across with a road of 64, one running up with a road of `road`, a block's
    roof in each corner."""

    SIDEWALK = 64

    def __init__(self, houses, road, size=288):
        self.road, self.size = road, size
        middle = size / 2
        self.x0, self.x1 = middle - road / 2, middle + road / 2  # the road running up
        self.y0, self.y1 = middle - 32, middle + 32  # the road running across
        made = Image.new("RGBA", (size, size))
        for x in range(0, size, TILE):
            for y in range(0, size, TILE):
                kit.lay(made, house(houses, "roof", ROOFS), (x, y))
        x0, x1, y0, y1, side = round(self.x0), round(self.x1), round(self.y0), round(self.y1), self.SIDEWALK
        lay_bands(made, bands(y0 - side, side, 64, "sn", "sn"), (0, size), True)
        up = Image.new("RGBA", (size, size))
        lay_bands(up, bands(x0 - side, side, road, "ew", "ew"), (0, size), False)
        # The street running up: its road wherever the other's road is not, its sidewalks wherever the other's
        # sidewalks are not, so that the corners are the other's sidewalk with its curb along its own road.
        for top, bottom in ((0, y0), (y1, size)):
            made.paste(up.crop((x0, top, x1, bottom)), (x0, top))
        for left, right in ((x0 - side, x0), (x1, x1 + side)):
            for top, bottom in ((0, y0 - side), (y1 + side, size)):
                made.paste(up.crop((left, top, right, bottom)), (left, top))
        plain = Image.new("RGBA", (x1 - x0, y1 - y0))
        lay_bands(plain, [("road", 0, plain.height)], (0, plain.width), True)
        made.paste(plain, (x0, y0))
        self.ground = made.resize((made.width * ZOOM, made.height * ZOOM), HARD)


# ------------------------------------------------------------------------------------- the routes ---


class Route:
    """Where something is at each moment: legs at a speed, waits, and the ground covered on the way."""

    def __init__(self, start, way, t=0.0):
        self.legs = [(t, start, way, 0.0)]  # when it starts, where, heading, ground covered so far

    @property
    def end(self):
        return self.legs[-1]

    def go(self, to, speed, way=None):
        t, at, last, ground = self.end
        far = math.dist(at, to)
        way = way or (heading(to[0] - at[0], to[1] - at[1]) if far else last)
        self.legs[-1] = (t, at, way, ground)
        self.legs.append((t + far / speed, to, way, ground + far))
        return self

    def wait(self, seconds, way=None):
        t, at, last, ground = self.end
        self.legs.append((t + seconds, at, way or last, ground))
        return self

    def turn(self, way):
        t, at, _last, ground = self.end
        self.legs[-1] = (t, at, way, ground)
        return self

    def arc(self, centre, radii, start, end, speed, pieces=24):
        """A quarter of an ellipse round `centre`, from the angle `start` to `end` in degrees, on the screen's
        axes, heading the way it is driven."""
        for n in range(1, pieces + 1):
            angle = math.radians(start + (end - start) * n / pieces)
            to = (centre[0] + radii[0] * math.cos(angle), centre[1] + radii[1] * math.sin(angle))
            t, at, _last, _ground = self.end
            self.go(to, speed, heading(to[0] - at[0], to[1] - at[1]))
        return self

    def at(self, t):
        """Where it is at `t`, heading which way, the ground covered, and whether it is moving."""
        legs = self.legs
        if t <= legs[0][0]:
            return legs[0][1], legs[0][2], legs[0][3], False
        for (t0, a, way, g0), (t1, b, _w, g1) in zip(legs, legs[1:], strict=False):
            if t < t1:
                share = (t - t0) / (t1 - t0) if t1 > t0 else 1.0
                return (a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share), way, g0 + (g1 - g0) * share, g1 > g0
        return legs[-1][1], legs[-1][2], legs[-1][3], False

    @property
    def seconds(self):
        return self.legs[-1][0]


# --------------------------------------------------------------------------------------- the clips ---


class Panel:
    """One street of one row of a clip: its ground, and what stands on it at each moment."""

    def __init__(self, ground, things):
        self.ground, self.things = ground, things

    def drawn(self, t):
        scene = self.ground.copy()
        items = []
        for thing in self.things:
            items += thing(t)
        for _foot, draw in sorted(items, key=lambda item: item[0]):
            draw(scene)
        return scene


def vehicle(drawer, route, state=None, depth=0.0):
    """A vehicle on its route; `state` gives its state at a moment. `depth` moves it in the order of drawing."""

    def at(t):
        spot, way, ground, _moving = route.at(t)
        shown = state(t) if state else None
        return [(spot[1] + depth, lambda s: drawer.draw(s, spot, way, ground, shown))]

    return at


def person(route, coat=COAT, shown=None):
    """Somebody of the crowd on a route; `shown(t)` says whether they are there."""

    def at(t):
        if shown and not shown(t):
            return []
        spot, way, ground, moving = route.at(t)
        return [(spot[1], lambda s: walker(s, spot, way, ground, coat, not moving))]

    return at


def pushing(parent, route):
    def at(t):
        spot, way, ground, moving = route.at(t)
        return [(spot[1], lambda s: parent.draw(s, spot, way, ground, not moving))]

    return at


def officer(route, pose, shown=None):
    """The policeman on a route, in the pose `pose(t, moving)` gives."""

    def at(t):
        if shown and not shown(t):
            return []
        spot, way, ground, moving = route.at(t)
        return [(spot[1], lambda s: policeman(s, spot, way, pose(t, moving), ground))]

    return at


def page(labels, sizes, title, where):
    """The frame round the panels, side by side: the title, the street under it, and over each panel what it is."""
    head, label, gap, margin = 60, 28, 16, 12
    wide = margin * 2 + sum(w for w, _h in sizes) + gap * (len(sizes) - 1)
    high = head + label + max(h for _w, h in sizes) + margin
    made = Image.new("RGB", (wide, high), kit.PAPER)
    pen = ImageDraw.Draw(made)
    kit.writer(20)(pen, (margin, 8), title)
    kit.writer(15, kit.SOFT)(pen, (margin, 36), where)
    places, x = [], margin
    for words, (w, _h) in zip(labels, sizes, strict=True):
        kit.writer(15, kit.SOFT)(pen, (x, head + 4), words)
        places.append((x, head + label))
        x += w + gap
    return made, places


STREETS = ("across", "up")


# The pictures made again after they were shown: a shown file is never overwritten, so its new one has another name.
AGAIN = {
    "all-at-real-size", "car-across", "car-crossroads", "fire-truck-arrives", "riot-van-across", "riot-van-up",
    "taxi-across", "taxi-up", "unmarked-van-across", "unmarked-van-up",
}


def file_of(out, stem, kind="webp"):
    return out / f"{stem}{'-2' if stem in AGAIN else ''}.{kind}"


def filmed(out, stem, panels, titles, seconds, streets=STREETS, own=()):
    """Writes the clips of one object: for each street, today's panel beside the real-size one. `panels` are today's
    streets in order, then the real-size ones; `titles` and `seconds` are one for every street, or one for each.
    `own` are colors that every picture keeps exactly."""
    half = len(panels) // 2
    titles = [titles] * half if isinstance(titles, str) else titles
    lengths = [seconds] * half if isinstance(seconds, float) else seconds
    for n, street in enumerate(streets):
        shown = [panels[n], panels[half + n]]
        base, places = page((TODAY, REAL), [p.ground.size for p in shown], titles[n], WHERE[street])
        frames = []
        for frame in range(round(lengths[n] * FPS)):
            made = base.copy()
            for panel, place in zip(shown, places, strict=True):
                made.paste(panel.drawn(frame / FPS).convert("RGB"), place)
            frames.append(made)
        save_clip(file_of(out, f"{stem}-{street}"), frames, own)


TODAY = "Today: the game's drawing, today's street"
REAL = "Real size, 1.9 times today's, on plan Q's street"
WHERE = {
    "across": "On a street running across the screen (road 64, sidewalks 64)",
    "up": "On a street running up the screen (road 64 today, 96 at real size; sidewalks 64)",
    "crossroads": "At a crossroads (road 64 across; up, 64 today and 96 at real size)",
}


def save_clip(path, frames, own=()):
    """Writes an animated WebP at 30 pictures a second and reads it back, every picture as it was put into the file.

    A file here may hold 1 MB at most. A clip is written without loss in a palette of the colors it uses most, 256 of
    them or fewer, which keeps it under that; a color off the palette takes the palette's nearest, and the line that is
    printed says by how much at most. `own` are colors that are on the palette whatever else is, for what is small in the
    picture and must not move. Only a clip still too large is written with loss."""
    ms = [round(1000 * (n + 1) / FPS) - round(1000 * n / FPS) for n in range(len(frames))]
    width, height = frames[0].size
    picked = frames[:: max(1, len(frames) // 12)][:12]
    sample = Image.new("RGB", (width, height * len(picked)))
    for n, frame in enumerate(picked):
        sample.paste(frame, (0, height * n))
    settings = {"duration": ms, "loop": 0, "method": 4, "kmin": FPS * 20 - 1, "kmax": FPS * 20}
    for colors in (256, 192, 128, 96, 64, None):
        if colors:
            palette = sample.quantize(colors - len(own), method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
            if own:
                found = palette.getpalette()[: 3 * (colors - len(own))]
                palette = Image.new("P", (1, 1))
                palette.putpalette([value for color in own for value in color] + found)
            shown = [f.quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB") for f in frames]
            shown[0].save(path, save_all=True, append_images=shown[1:], lossless=True, quality=50, **settings)
        else:
            shown = frames
            shown[0].save(path, save_all=True, append_images=shown[1:], lossless=False, quality=60, **settings)
        print(f"{path.name}: {colors or 'lossy'}: {path.stat().st_size / 1024:.0f} KB", flush=True)
        if path.stat().st_size < CAP:
            break
    off = max(max(high for _low, high in ImageChops.difference(a, b).getextrema()) for a, b in zip(frames, shown, strict=True))
    kept = [f for n, f in enumerate(shown) if n == 0 or ImageChops.difference(f, shown[n - 1]).getbbox()]
    with Image.open(path) as made:
        back = [frame.convert("RGB") for frame in ImageSequence.Iterator(made)]
    if len(back) != len(kept):
        raise SystemExit(f"{path.name}: {len(kept)} frames were drawn and {len(back)} are in the file")
    wrong = max(max(high for _low, high in ImageChops.difference(a, b).getextrema()) for a, b in zip(kept, back, strict=True))
    how = f"{colors} colors without loss" if colors else "with loss at quality 60"
    print(f"{path.name}: {width}x{height}, {len(frames)} frames, {len(frames) / FPS:.1f} s, "
          f"{path.stat().st_size / 1024:.0f} KB, {how}; the palette moves a color by {off} of 255 at most, "
          f"the file differs from what was put in by {wrong}", flush=True)
    if path.stat().st_size >= CAP or (colors and wrong):
        raise SystemExit(f"{path.name} is too large, or changed on the way")


CAP = 1_000_000


class Kit:
    """What every clip draws with: the folders, the people, the streets."""

    def __init__(self, options):
        self.renders, self.today, self.houses = options.renders, options.today, options.houses
        self.parent = Parent(options.parent)
        global GUARDS, HELD
        GUARDS = HELD = options.today

    def across(self, long=320):
        return Street(self.houses, True, 64, long)

    def up(self, real, long=240):
        return Street(self.houses, False, 96 if real else 64, long)


# ------------------------------------------------------------------------------------- the car ---


def passing(look, street, cars, seconds):
    """Cars in both lanes of a street, each starting off its end at a time, and the people beside them."""
    things = []
    for drawer, way, start in cars:
        sign = 1 if way in ("east", "south") else -1
        long = street.long + 240
        begin = -120 if sign > 0 else street.long + 120
        a, b = street.point(begin, street.lane(way)), street.point(begin + sign * long, street.lane(way))
        route = Route(a, way, start).go(b, CAR)
        things.append(vehicle(drawer, route))
    return things


def people_along(look, street, seconds):
    """A passer-by on the far sidewalk and the parent on the near one, both walking the whole clip."""
    near = street.far_curb + 34
    far = street.curb - 30
    if street.across:
        her = Route((street.long - 20, near), "west").go((street.long - 20 - WALK * seconds, near), WALK)
        him = Route((30, far), "east").go((30 + STROLL * seconds, far), STROLL)
    else:
        her = Route((near, street.long + 10), "north").go((near, street.long + 10 - WALK * seconds), WALK)
        him = Route((far, -10), "south").go((far, -10 + STROLL * seconds), STROLL)
    return [pushing(look.parent, her), person(him, OTHER_COAT)]


def car_clip(look, out):
    """Four crowd cars passing each other on a street running across, two each way, and one turning left at a
    crossroads while another comes the other way."""
    seconds = 6.0
    panels = []
    for real in (False, True):
        brown, green, grey = (ModelCar(look.renders / "car", "car", paint) if real else TodayCar(paint)
                              for paint in (BROWN, GREEN, GREY))
        street = look.across()
        cars = [(brown, "east", 0.0), (green, "west", 0.4), (grey, "east", 3.2), (brown, "west", 3.5)]
        panels.append(Panel(street.ground, passing(look, street, cars, seconds) + people_along(look, street, seconds)))
        cross = Crossroads(look.houses, 96 if real else 64)
        panels.append(Panel(cross.ground, turning(look, cross, green, grey, seconds)))
    titles = ("The crowd's car: four of them passing each other",
              "The crowd's car: one turns left at a crossroads, after another has come down past it")
    filmed(out, "car", panels, titles, seconds, ("across", "crossroads"))


def turning(look, cross, turner, other, seconds):
    """At the crossroads: one car comes up and turns left into the street running across, after another has come
    down past it; somebody waits at a corner, and the parent walks along."""
    size, quarter = cross.size, cross.road / 4
    up_lane, down_lane = (cross.x0 + cross.x1) / 2 + quarter, (cross.x0 + cross.x1) / 2 - quarter
    west_lane = (cross.y0 + cross.y1) / 2 - 16
    # It drives up to the crossing at speed, slows for the turn, and turns on a quarter of an ellipse round the
    # corner where its road meets the other's far lane.
    centre = (cross.x0 - 0.0, cross.y1)
    radii = (up_lane - centre[0], centre[1] - west_lane)
    route = Route((up_lane, size + 70), "north", 0.6).go((up_lane, cross.y1 + 60), CAR).go((up_lane, cross.y1), 100.0)
    route.arc(centre, radii, 0.0, -90.0, TURNING).go((-130, west_lane), CAR)
    down = Route((down_lane, -70), "south", 0.0).go((down_lane, size + 90), CAR)
    her = Route((cross.x1 + 30, size + 10), "north").go((cross.x1 + 30, -20), WALK)
    him = Route((cross.x0 - 40, cross.y1 + 34), "east").wait(seconds)
    return [vehicle(turner, route), vehicle(other, down), pushing(look.parent, her), person(him, OTHER_COAT)]


# ---------------------------------------------------------------------------------------- the taxi ---


def taxi_clip(look, out):
    """The taxi driving on both streets among the crowd's cars."""
    seconds = 6.0
    panels = []
    for real in (False, True):
        if real:
            cab = ModelCar(look.renders / "taxi", "taxi", YELLOW)
            car = ModelCar(look.renders / "car", "car", GREEN)
        else:
            cab, car = TodayCar(YELLOW, taxi=True), TodayCar(GREEN)
        street = look.across()
        cars = [(cab, "east", 0.2), (car, "west", 0.9), (cab, "west", 3.4)]
        panels.append(Panel(street.ground, passing(look, street, cars, seconds) + people_along(look, street, seconds)))
        up = look.up(real)
        cars = [(cab, "north", 0.0), (car, "south", 1.2), (cab, "south", 3.6)]
        panels.append(Panel(up.ground, passing(look, up, cars, seconds) + people_along(look, up, seconds)))
    filmed(out, "taxi", panels, "The taxi among the crowd's cars", seconds)


# ---------------------------------------------------------------------------------- the police car ---


def stops_and_lets_out(street, way, stop_at, speed, out_for, beside):
    """A vehicle that drives into the street, stops at `stop_at` along it, waits `out_for` seconds and drives on;
    `beside` is how far from its middle toward the near side its man stands. Gives the vehicle's route, the times it
    stands still, and the man's spot."""
    sign = 1 if way in ("east", "south") else -1
    lane = street.lane(way)
    begin = -110 if sign > 0 else street.long + 110
    route = Route(street.point(begin, lane), way).go(street.point(stop_at, lane), speed)
    stopped = route.seconds
    route.wait(out_for).go(street.point(stop_at + sign * (street.long + 300), lane), speed)
    side = 1 if street.across else (1 if way == "north" else -1)
    man = street.point(stop_at, lane + side * beside)
    return route, stopped, man


def police_clip(look, out):
    """The police car on its patrol stops; the policeman is there beside it whole, raises his hand looking at her,
    goes back and is gone, and it drives on."""
    seconds = 8.0
    panels = []
    for real in (False, True):
        car = (ModelPolice(look.renders / "police_car", "police_car") if real
               else Today(GamePolice(), moving=True))
        for street in (look.across(), look.up(real)):
            way = "east" if street.across else "north"
            stop_at = 150 if street.across else 150
            # His door is 23 from the middle of the real-size car on the ground toward her, and 14 on today's.
            beside = (30.0 if street.across else 36.0) if real else (20.0 if street.across else 22.0)
            route, stopped, door = stops_and_lets_out(street, way, stop_at, PATROL, 3.6, beside)
            out_at, in_at = stopped + 0.5, stopped + 3.1
            her_lane = street.far_curb + 36
            her = (Route(street.point(street.long + 30, her_lane), "west" if street.across else "north")
                   .go(street.point(-60, her_lane), WALK * 0.75))
            towards = heading(*(b - a for a, b in zip(door, her.at(out_at)[0], strict=True)))
            man = Route(door, towards, out_at).wait(1.4)
            step = street.point(stop_at + 14, (street.lane(way) + (beside + 10) * (1 if street.across else 1)))
            man.go(step, 54.0).wait(0.3).go(door, 54.0)
            shown = lambda t, a=out_at, b=in_at: a <= t < b  # noqa: E731

            def pose(t, moving, a=out_at):
                return "walk" if moving else ("alert" if t < a + 1.4 else "stand")

            things = [vehicle(car, route), officer(man, pose, shown), pushing(look.parent, her)]
            panels.append(Panel(street.ground, things))
    filmed(out, "police-car", panels, "The police car stops, its policeman gets out and back in", seconds)


# ----------------------------------------------------------------------------------- the unmarked van ---


def toward(a, b):
    return heading(b[0] - a[0], b[1] - a[1])


class Taking:
    """The man out of the unmarked van and the passer-by he takes, worked out once for a street: he is there whole by
    the open door, looks at the passer-by coming along and turns with him, runs at him, takes him by the arm and walks
    him back to the door, where both are gone at once (snowy-koala, #2341)."""

    def __init__(self, door, walker_from, walker_way, out_at, walk_speed=STROLL):
        self.door, self.out_at = door, out_at
        self.walker = Route(walker_from, walker_way).go(
            (walker_from[0] + WAYS[walker_way][0] * 400, walker_from[1] + WAYS[walker_way][1] * 400), walk_speed
        )
        self.looks = 1.0  # his raised hand, as long as `Tuning.WARNING_ALONE_MAX`
        runs_at = out_at + self.looks
        # He runs until he reaches the walker, who keeps walking toward him.
        t, at = runs_at, door
        while math.dist(at, self.walker.at(t)[0]) > 12.0:
            target = self.walker.at(t)[0]
            share = min(1.0, SPRINT / FPS / max(math.dist(at, target), 1e-6))
            at = (at[0] + (target[0] - at[0]) * share, at[1] + (target[1] - at[1]) * share)
            t += 1 / FPS
        self.caught, self.met = t, at
        self.man = Route(door, toward(door, self.walker.at(out_at)[0]), out_at).wait(self.looks)
        self.man.go(at, SPRINT).wait(0.3).go(door, 54.0, toward(at, door))
        self.gone = self.man.seconds

    def things(self, coat=OTHER_COAT):
        def man(t):
            if not self.out_at <= t < self.gone:
                return []
            spot, way, ground, moving = self.man.at(t)
            if t < self.out_at + self.looks:
                way = toward(spot, self.walker.at(t)[0])
            pose = "alert" if t < self.out_at + self.looks else "sprint" if t < self.caught else "hold"
            pose = pose if moving or pose == "alert" else "stand"
            return [(spot[1], lambda s: policeman(s, spot, way, pose, ground))]

        def taken(t):
            if t >= self.gone:
                return []
            if t < self.caught:
                spot, way, ground, moving = self.walker.at(t)
                return [(spot[1], lambda s: walker(s, spot, way, ground, coat, not moving))]
            spot, way, ground, _moving = self.man.at(t)
            offset = self.held_offset(t)
            feet = (spot[0] + offset[0], spot[1] + offset[1])
            # Under the man when the passer-by stands no lower on the screen than he does (`is_under_the_man()`).
            order = spot[1] - 0.01 if offset[1] <= 0 else spot[1] + 0.01
            return [(order, lambda s: held(s, feet, way, ground, coat))]

        return [man, taken]

    def held_offset(self, t):
        """Where the held passer-by's feet are from the man's, as `HeldPasserByLook.follow()` walks it: where the
        walker stood when he took hold, then toward the place his view names, 0.3 of a pixel for every pixel he
        covers, in whole pixels."""
        spot, _way, ground, _moving = self.man.at(self.caught)
        stood = self.walker.at(self.caught)[0]
        offset = [stood[0] - spot[0], stood[1] - spot[1]]
        last = ground
        n = 1
        while self.caught + n / FPS <= t:
            _spot, way, ground, _moving = self.man.at(self.caught + n / FPS)
            view, mirrored = VIEWS[way]
            goal = HELD_AT[view]
            goal = (-goal[0] if mirrored else goal[0], goal[1])
            step = (ground - last) * HELD_EASE
            last = ground
            gap = math.dist(offset, goal)
            share = 1.0 if gap <= step else step / gap
            offset = [offset[0] + (goal[0] - offset[0]) * share, offset[1] + (goal[1] - offset[1]) * share]
            n += 1
        return (round(offset[0]), round(offset[1]))


# Where the held passer-by's feet stand from the man's in each east-authored view (`EventPictures.HELD_AT_BY_VIEW`),
# x mirrored in a west one, and how far that place is walked toward for each pixel he covers
# (`HeldPasserByLook.EASE_PER_PX`).
HELD_AT = {
    "front": (-10.0, -6.6), "back": (0.0, 12.0), "side": (-12.0, 0.0),
    "front_diagonal": (-8.5, -8.5), "back_diagonal": (-8.5, 8.5),
}
HELD_EASE = 0.3


def held(scene, at, way, ground, coat):
    """The passer-by a man holds, as the game draws one (`HeldPasserByLook`): the 18x38 picture of the way the pair
    goes, feet at its bottom middle, the body multiplied by the coat the walker wore and the trim over it, the
    scrabbling second picture in the first half of every 35px of ground he covers (`gait_is_stepping()`), and a
    walker's own 7px shadow."""
    view, mirrored = VIEWS[way]
    second = "_b" if math.sin(ground * math.pi / 35.0 * 2.0) > 0.0 else ""
    kit.oval(scene, at, kit.HIS_SHADOW)
    made = crowd.tinted(picture(HELD / f"held_passer_by_{view}_body{second}@1x.png"), coat)
    made.alpha_composite(picture(HELD / f"held_passer_by_{view}_trim{second}@1x.png"))
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    kit.stand(scene, made, at, (made.width / 2, made.height))


def door_states(slides, opened_at, shut_at, open_name):
    """The door's state at each moment: shut, sliding open through `slides`, open, and sliding shut again."""
    step = 0.1

    def state(t):
        if opened_at <= t < shut_at:
            n = math.floor((t - opened_at) / step)
            return slides[n] if n < len(slides) else open_name
        if shut_at <= t < shut_at + step * len(slides):
            return slides[::-1][math.floor((t - shut_at) / step)]
        return None

    return state


def unmarked_clip(look, out):
    """The unmarked van drives up and stops; its door slides open; its man is there beside it, looks at a passer-by
    and turns with him, runs at him, takes him back to the van, both are gone, the door shuts and it drives on. Each
    clip ends as the last of the two vans has left the picture."""
    seconds = (6.8, 6.2)
    panels = []
    for real in (False, True):
        van = (ModelVan(look.renders / "unmarked_van", "unmarked_van") if real
               else Today(unmarked.Today(look.today), stateful=True))
        for street in (look.across(), look.up(real)):
            way = "east" if street.across else "north"
            stop_at = 120 if street.across else 150
            beside = (24.0 if street.across else 34.0) if real else (18.0 if street.across else 22.0)
            route, stopped, door = stops_and_lets_out(street, way, stop_at, VAN, 0.0, beside)
            walker_lane = street.far_curb + 30
            if street.across:
                taking = Taking(door, (street.long + 20, walker_lane), "west", stopped + 0.6)
            else:
                taking = Taking(door, (walker_lane, -30), "south", stopped + 0.6)
            shut_at = taking.gone + 0.1
            # The van stands until the door is shut, then drives on.
            sign = 1 if street.across else -1
            lane = street.lane(way)
            route = Route(street.point(-110 if street.across else street.long + 110, lane), way)
            route.go(street.point(stop_at, lane), VAN).wait(shut_at + 0.5 - stopped)
            route.go(street.point(stop_at + sign * (street.long + 300), lane), VAN)
            slides = ("slide_1", "slide_2", "slide_3", "slide_4") if real and street.across else ()
            state = door_states(slides, stopped + 0.1, shut_at, "right") if real else None
            her_lane = street.curb - 30
            her = (Route(street.point(-40, her_lane), "east" if street.across else "south")
                   .go(street.point(street.long + 400, her_lane), WALK) if street.across else
                   Route(street.point(street.long + 40, her_lane), "north").go(street.point(-400, her_lane), WALK))
            things = [vehicle(van, route, state), pushing(look.parent, her), *taking.things()]
            panels.append(Panel(street.ground, things))
    # The grooves in its roof are thin lines of a gray a little darker than the roof's: they keep their own colors.
    body = [ModelVan(look.renders / "unmarked_van", "unmarked_van").picture(way, False, 0) for way in ("east", "north")]
    filmed(out, "unmarked-van", panels, "The unmarked van stops, its man takes a passer-by, and it drives on", seconds,
           own=most_used(body, 48))


def most_used(pictures, count):
    """The colors these pictures have the most whole pixels of."""
    seen = collections.Counter()
    for made in pictures:
        seen.update(pixel[:3] for pixel in made.get_flattened_data() if pixel[3] == 255)
    return [color for color, _times in sorted(seen.items(), key=lambda one: (-one[1], one[0]))[:count]]


# --------------------------------------------------------------------------------------- the riot van ---


def guardsman(scene, at, way, pose, ground=0.0):
    """The guardsman as the game draws him today (`art/checkpoints/guard_*`): drawn facing east, mirrored for the west;
    running, his lunge bobbing as `EventLook` bobs it."""
    view, mirrored = VIEWS[way]
    made = picture(GUARDS / f"guard_{pose}_{view}@1x.png")
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    up = abs(math.sin(ground * math.pi / 34.0)) * 2.5 if pose == "lunging" else 0.0
    kit.oval(scene, at, kit.HIS_SHADOW)
    kit.stand(scene, made, (at[0], at[1] + 2.0 - up), (made.width / 2, made.height))


GUARDS = HELD = Path()


NEEDS = 28.0  # she needs to pass (twice `Tuning.PLAYER_BODY_RADIUS`)
# How wide the riot van stands on the ground at real size, round its tires, which stand 0.15 out of each side of a body
# 26 wide (`HALF` and `PROUD` of its script); what hangs over them, its mirrors and running boards, does not count.
RIOT_WIDE = 2.0 * (13.0 + 0.15) * 1.9


def parked(street, wide):
    """How far from the curb the middle of a vehicle stands that shuts a sidewalk (the plan of golden-pelican, 5.1):
    with its tires on the curb line if that leaves less than she needs toward the house, otherwise in the middle of
    the sidewalk. `wide` is its width on the ground; on a street running across the camera sees `DOWN` of it."""
    deep = wide * (DOWN if street.across else 1.0)
    return deep / 2.0 if street.SIDEWALK - deep < NEEDS else street.SIDEWALK / 2.0


def riot_clip(look, out):
    """The riot van parked on a sidewalk; as she comes along the other one its door opens, its two men are there, raise
    their hands looking at her as she passes, go back in, and the door shuts."""
    seconds = 7.0
    panels = []
    for real in (False, True):
        van = (ModelVan(look.renders / "riot_van", "riot_van") if real
               else Today(riot.Today(look.today), line=lambda _way: 14.6, moving=False, stateful=True))
        for street in (look.across(), look.up(real)):
            if real:
                way = "west" if street.across else "north"
                off = parked(street, RIOT_WIDE)
                spot = (170.0, street.curb - off) if street.across else (street.far_curb + off, 110.0)
                opened = "left"
            else:
                # Today's stands in the middle of the sidewalk, headed the way the lane beside it goes
                # (`PlanBuilder.parked_heading()`).
                way = "west" if street.across else "north"
                spot = (170.0, street.house + 32.0) if street.across else (street.far_curb + 32.0, 110.0)
                opened = None
            opens, shuts = 2.2, 5.2
            route = Route(spot, way).wait(seconds)
            state = (lambda t, a=opens, b=shuts, o=opened: o if a <= t < b else None) if opened else None
            her_lane = street.far_curb + 34 if street.across else street.curb - 34
            # She is still short of the van as its door opens, and passes it while its men are out.
            her = (Route((street.long + 85, her_lane), "west").go((-400, her_lane), WALK * 0.8) if street.across else
                   Route((her_lane, street.long + 100), "north").go((her_lane, -400), WALK * 0.8))
            things = [vehicle(van, route, state), pushing(look.parent, her)]
            for n, along in enumerate((-14.0, 14.0)):
                if street.across:
                    door = (spot[0] + along, spot[1] + (24.0 if real else 20.0))  # on the sidewalk, by its side
                else:
                    door = (spot[0] - (36.0 if real else 24.0), spot[1] + along)
                man = Route(door, "south", opens + 0.4 + 0.15 * n).wait(1.6).go(
                    (door[0], door[1] - 2), 40.0).wait(0.6)

                def guard(t, man=man, n=n, her=her, opens=opens, shuts=shuts):
                    if not opens + 0.4 + 0.15 * n <= t < shuts - 0.1:
                        return []
                    at, _way, ground, _moving = man.at(t)
                    facing = toward(at, her.at(t)[0])
                    pose = "alert" if t < opens + 2.2 else "standing"
                    return [(at[1], lambda s: guardsman(s, at, facing, pose, ground))]

                things.append(guard)
            panels.append(Panel(street.ground, things))
    filmed(out, "riot-van", panels, "The riot van parked on a sidewalk lets its two men out", seconds)


# ------------------------------------------------------------------------------------- the army truck ---


def army_clip(look, out):
    """Day 13's column: three army trucks one behind the other down each street (`Tuning.COLUMN_TRUCKS`), their
    middles 128 apart (`Tuning.COLUMN_SPACING`) at today's size and at real size alike, since that number is the game's
    and not a vehicle's size; on the street running across it leaves 17 px between one real-size truck's tail and the
    next one's nose. The game's column drives only on the main road, which runs up the screen; on the street running
    across it is here to show the size."""
    seconds = 6.0
    panels = []
    for real in (False, True):
        truck = (ModelVan(look.renders / "army_truck", "army_truck", "still") if real
                 else Today(army.Today(look.today), line=lambda way: army.REACH + army.Today.EMPTY[VIEWS[way][0]]))
        apart = 128.0
        for street in (look.across(), look.up(real)):
            way = "east" if street.across else "north"
            lane = street.lane(way)
            things = []
            for n in range(3):
                begin = -30.0 - n * apart if street.across else street.long + 30.0 + n * apart
                end = begin + 1400.0 if street.across else begin - 1400.0
                route = Route(street.point(begin, lane), way).go(street.point(end, lane), CONVOY)
                things.append(vehicle(truck, route))
            things += people_along(look, street, seconds)
            panels.append(Panel(street.ground, things))
    filmed(out, "army-truck", panels, "Day 13's column of army trucks", seconds)


# ------------------------------------------------------------------------------------ the still ---


def sheet(look, out):
    """All seven side by side in a lane of a street running across, standing still, a passer-by beside each and the
    parent at the end: today's drawings above, real size below."""
    today_drawn = {
        "the crowd's car": TodayCar(BROWN),
        "the taxi": TodayCar(YELLOW, taxi=True),
        "the police car": Today(GamePolice(), moving=False),
        "the unmarked van": Today(unmarked.Today(look.today), stateful=True, moving=False),
        "the riot van": Today(riot.Today(look.today), line=lambda _way: 14.6, moving=False, stateful=True),
        "an army truck": Today(army.Today(look.today), moving=False,
                               line=lambda way: army.REACH + army.Today.EMPTY[VIEWS[way][0]]),
        "the fire truck": Today(engine.Today(look.today)),
    }
    real = {
        "the crowd's car": ModelCar(look.renders / "car", "car", BROWN),
        "the taxi": ModelCar(look.renders / "taxi", "taxi", YELLOW),
        "the police car": ModelPolice(look.renders / "police_car", "police_car"),
        "the unmarked van": ModelVan(look.renders / "unmarked_van", "unmarked_van"),
        "the riot van": ModelVan(look.renders / "riot_van", "riot_van"),
        "an army truck": ModelVan(look.renders / "army_truck", "army_truck", "still"),
        "the fire truck": ModelVan(look.renders / "fire_truck", "fire_truck"),
    }
    apart, long = 150, 150 * 7 + 70
    rows = []
    for drawn, words in ((today_drawn, TODAY), (real, REAL)):
        street = Street(look.houses, True, 64, long)
        things = []
        for n, (_name, truck) in enumerate(drawn.items()):
            x = 75 + n * apart
            things.append(vehicle(truck, Route((x, street.lane("east")), "east").wait(1.0)))
            things.append(person(Route((x + 34, street.far_curb + 24), "south").wait(1.0)))
        things.append(pushing(look.parent, Route((long - 40, street.far_curb + 40), "west").wait(1.0)))
        top, low = (street.curb - 44) * ZOOM, (street.far_curb + 62) * ZOOM
        rows.append((words, Panel(street.ground, things).drawn(0.0).crop((0, top, long * ZOOM, low))))
    head, label, names, margin = 40, 28, 26, 12
    high = rows[0][1].height
    made = Image.new("RGB", (long * ZOOM + 2 * margin, head + 2 * (label + high + names) + margin), kit.PAPER)
    pen = ImageDraw.Draw(made)
    kit.writer(20)(pen, (margin, 8), "Every modelled vehicle that drives, standing in a lane, with a passer-by beside "
                   "each and the parent with the stroller")
    y = head
    for words, picture in rows:
        kit.writer(15, kit.SOFT)(pen, (margin, y + 4), words)
        made.paste(picture.convert("RGB"), (margin, y + label))
        y += label + high
        for n, name in enumerate(real):
            kit.writer(15, kit.SOFT)(pen, (margin + (75 + n * apart - 60) * ZOOM, y + 4), name)
        y += names
    kept = made.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    path = file_of(out, "all-at-real-size", "png")
    kept.save(path, optimize=True)
    off = max(high for _low, high in ImageChops.difference(made, kept.convert("RGB")).getextrema())
    print(f"{path.name}: {made.width}x{made.height}, {path.stat().st_size / 1024:.0f} KB, 256 colors, "
          f"the palette moves a color by {off} of 255 at most", flush=True)
    if path.stat().st_size >= CAP:
        raise SystemExit(f"{path.name} is too large")


CLIPS = {
    "car": car_clip,
    "taxi": taxi_clip,
    "police-car": police_clip,
    "unmarked-van": unmarked_clip,
    "riot-van": riot_clip,
    "army-truck": army_clip,
    "sheet": sheet,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what render.sh wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings, svg-preview.sh --scale 1")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles, svg-preview.sh --scale 1")
    parser.add_argument("--parent", type=Path, required=True, help="the parent's and the stroller's pictures")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clips go to")
    parser.add_argument("--only", action="append", choices=list(CLIPS), help="one clip (repeatable; all)")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    look = Kit(options)
    for name in options.only or CLIPS:
        CLIPS[name](look, options.out)


if __name__ == "__main__":
    main()
