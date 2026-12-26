"""Puts the standing scenes on the planned streets at today's size and at real size, as clips, and one contact sheet.

    uv run --with numpy==2.3.5 python clips.py --renders DIR --houses DIR --out DIR [--only NAME]

Run from the repository root. `--renders` is what `render.sh` wrote, `--houses` the game's building tiles as
`tools/svg-preview.sh --scale 1` writes them. Every scene is put together at two pixels for each pixel of the game, the
camera's zoom, and is never enlarged or made smaller.

A clip has four streets: above, one running across, below, one running up; at the left today's street with the model at
the size the game has today, at the right the street of plan Q with the model at real size. People stay their size in
all four. It plays at 30 pictures a second, at the game's speed, and starts over when it ends.

The streets, the houses, the walkers, the cars and the long shadows are drawn by `places.py` of
`sizes-at-example-places-2026-12-14` and the composers it runs, from their folders; nothing of them is copied.
`numbers.json` has where each thing stands and what it leaves beside it, in pixels of the ground, and how far the
colors of each clip are moved to keep its file under 1 MB.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageSequence

FOLDER = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location(
    "places", FOLDER.parent / "sizes-at-example-places-2026-12-14" / "places.py"
)
places = importlib.util.module_from_spec(spec)
spec.loader.exec_module(places)
base, kit, police, TILE, ZOOM = places.base, places.kit, places.police, places.TILE, places.ZOOM
crowd = police.crowd

FPS, SECONDS = 30, 6.0
TODAY, REAL = "1.00", "1.90"
DOWN = base.DOWN  # of its length, what the camera sees of the ground that runs away from it
AT_THE_KERB = 16.0  # where the game stands a parked event vehicle today: its middle this far in from the kerb
# The curb's stones are 6 to 9 pixels of a sidewalk's tile at the road's edge (`sidewalk_kerb_*`): what stands in from
# the curb by this much is on the sidewalk's own paving.
IN_FROM_THE_ROAD = 10.0
HER_LANE = 28.0  # what she needs to pass (`RouteSidewalkRule.HER_LANE_CLEARANCE`)
HER, WALKER = 92.0, 60.0  # px a second: `Tuning.WALK_SPEED`, and the middle of the crowd's `PEDESTRIAN_SPEED`
WALKER_CYCLE, PARENT_CYCLE = 54.0, 92.0 / 1.7  # `WalkerFigure.CYCLE`, `PushingFigure.WALK_CYCLE`
WHEEL_STEP = 8.0  # `RollingWheels.STEP`
BOB = 64.0  # `WheelBob.WAVELENGTH`; its `HEIGHT` is 1
STROLLER_PLACES = {"east": (27.0, -2.0), "south": (0.0, 10.0), "west": (-27.0, -2.0), "north": (0.0, -13.0)}
UNDER_PARENT, UNDER_STROLLER = 6.0, 7.0  # `PushingFigure.PARENT_BELOW_THE_GROUND`, `STROLLER_BELOW_THE_GROUND`
COATS = ("6b7a8c", "7a6a52", "6f5a6e")
MEASURES = dict(base.MEASURES)
NUMBERS = {}


@functools.cache
def street(houses, kind, era):
    """The bare street: `across` or `up`, `today` or `Q`. Across, plan Q's is today's; up, its road is 96 and not 64."""
    if kind == "across":
        widths = places.Widths(64, 32)
        made = places.across(houses, widths, 10, doors=(2, 8))
    else:
        widths = base.Widths(64, 48 if era == "Q" else 32)
        made = base.upward(houses, widths, 9)
    return made.scene.copy(), widths


# --------------------------------------------------------------------------------------------- the models ---


class Model(base.Vehicle):
    """A van, a truck or the repair van rendered by `sized.py` or `standing.py`, from its own folder."""

    def __init__(self, folder, name, size, measured=None):
        self.folder, self.name, self.size = folder, name, float(size)
        report = json.loads((folder / "report.json").read_text())
        self.cast, self.empties = report["shadow"], report.get("empty rows")
        self.measured = measured or name

    def reach(self, side):
        """How far it reaches from its middle near the ground, to `front`, `rear`, `left` or `right`."""
        return MEASURES[self.measured][side] * self.size

    def ground(self, at, way):
        """The ground it stands on, as the camera sees it: left, top, right, bottom."""
        front, rear, left, right = (self.reach(side) for side in ("front", "rear", "left", "right"))
        x, y = at
        return {
            "east": (x - rear, y - left * DOWN, x + front, y + right * DOWN),
            "west": (x - front, y - right * DOWN, x + rear, y + left * DOWN),
            "south": (x - right, y - rear * DOWN, x + left, y + front * DOWN),
            "north": (x - left, y - front * DOWN, x + right, y + rear * DOWN),
        }[way]


class Rolling(Model):
    """The backing truck, its body riding the game's bob over its wheels, which roll back in three pictures."""

    def __init__(self, folder, size):
        super().__init__(folder / "roll_0", "backing_truck", size)
        self.rolls = folder

    def draw_at(self, scene, at, way, travelled):
        stretch = math.floor(travelled / WHEEL_STEP)
        lift = 0.5 * (1.0 - math.cos(math.tau * stretch * WHEEL_STEP / BOB))
        roll = stretch % 3 if way in ("east", "west") else 0
        foot = at[1] + self.near(way)
        shadow = Image.open(self.folder / "shadow" / f"{self.name}_{way}.png").convert("RGBA")
        anchor = self.cast["anchor"]
        police.shade(scene, shadow, (at[0] - anchor[0], foot - anchor[1]))
        body = self.part(self.folder, way, "body")
        wheels = self.part(self.rolls / f"roll_{roll}", way, "wheels")
        bottom = (body.width / 2, body.height)
        kit.stand(scene, body, (at[0], foot + self.empty(way) - lift), bottom)
        kit.stand(scene, wheels, (at[0], foot + self.empty(way)), bottom)

    @functools.cache
    def part(self, folder, way, part):
        return Image.open(folder / f"{self.name}_{way}_{part}.png").convert("RGBA")


class Wrecks:
    """The crashed cars or the burnt-out cars of `wrecks.py`: a picture stands with the ground under the middle of its
    scene so many rows over its foot, and its long shadow by the middle of its foot."""

    ROWS = {"crashed_car": 13.0, "crashed_car_vertical": 33.0, "burnt_out_car": 10.0, "burnt_out_car_vertical": 19.0}

    def __init__(self, folder, size):
        self.folder, self.size = folder, float(size)
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, stem, steam=None):
        made = Image.open(self.folder / f"{stem}.png").convert("RGBA")
        if steam is not None:
            made.alpha_composite(Image.open(self.folder / f"{stem}_steam_{steam}.png").convert("RGBA"))
        return made

    def foot(self, view, at):
        return at[1] + self.ROWS[view] * self.size

    def draw(self, scene, at, view, stem, steam=None):
        foot = (at[0], self.foot(view, at))
        x, y = self.report["shadow"][stem]["anchor"]
        police.shade(scene, Image.open(self.folder / "shadow" / f"{stem}.png").convert("RGBA"), (foot[0] - x, foot[1] - y))
        made = self.picture(stem, steam)
        kit.stand(scene, made, foot, (made.width / 2, made.height))


# --------------------------------------------------------------------------------------------- the people ---


class People:
    """The parent with the stroller, walking by the ground they cover, or standing."""

    art = Path("art/illustrated")

    @functools.cache
    def picture(self, path):
        return Image.open(self.art / path).convert("RGBA")

    def parent(self, scene, at, way, gone, walking):
        """`PushingFigure`: the parent's picture by the ground covered, the stroller ahead, its wheels rolled on."""
        step = int((gone / PARENT_CYCLE % 1.0) * 8 + 0.5) % 8
        her = self.picture(f"mother/walk_{way}_{step}.png" if walking else f"mother/stand_{way}.png")
        rolled = math.floor(gone / WHEEL_STEP) % 3 if way in ("east", "west") else 0
        pram = self.picture(f"stroller/{way}{f'_{rolled}' if rolled else ''}.png")
        ahead = STROLLER_PLACES[way]
        here = (at[0] + ahead[0], at[1] + ahead[1])
        kit.oval(scene, at, kit.HIS_SHADOW)
        kit.oval(scene, here, kit.STROLLER_SHADOW)
        drawings = [(her, at, UNDER_PARENT), (pram, here, UNDER_STROLLER)]
        for made, foot, under in drawings[::-1] if way == "north" else drawings:
            kit.stand(scene, made, (foot[0], foot[1] + under), (made.width / 2, made.height))


def walker(scene, at, way, gone, walking, coat):
    """Somebody of the crowd, as `WalkerFigure` draws them: walking by hand, or standing."""
    if walking:
        base.parked.passer_by(scene, at, way, int((gone / WALKER_CYCLE % 1.0) * 8 + 0.5) % 8, coat)
        return
    view, mirrored = police.VIEWS[way]
    people = Path("art/illustrated/crowd-walkers")
    shadow = Image.open(police.SHADOWS / f"walker_{way}_stand.png").convert("RGBA")
    police.shade(scene, shadow, (at[0] - 26.0, at[1] - 7.0))
    made = crowd.tinted(Image.open(people / f"walker_{view}_body_stand.png").convert("RGBA"), coat)
    made.alpha_composite(Image.open(people / f"walker_{view}_trim_stand.png").convert("RGBA"))
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    kit.stand(scene, made, (at[0], at[1] + 7.0), (made.width / 2, made.height))


WAYS = {"east": (1, 0), "west": (-1, 0), "south": (0, 1), "north": (0, -1)}


class Walk:
    """Somebody who sets off at `start` at a speed and walks `way` until `stop` along it, if there is one, and stands."""

    def __init__(self, start, way, speed, stop=None, after=0.0):
        self.start, self.way, self.speed, self.stop, self.after = start, way, speed, stop, after

    def at(self, t):
        """Where, how far walked, and whether still walking, `t` seconds in."""
        dx, dy = WAYS[self.way]
        if t < self.after:
            return self.start, 0.0, False
        gone = (t - self.after) * self.speed
        if self.stop is not None:
            whole = abs(self.stop - (self.start[0] if dx else self.start[1]))
            if gone >= whole:
                return (self.start[0] + dx * whole, self.start[1] + dy * whole), whole, False
        return (self.start[0] + dx * gone, self.start[1] + dy * gone), gone, True


# ---------------------------------------------------------------------------------------------- the rule ---


# The way the lane beside each sidewalk goes, so the way a vehicle parked there heads (`PlanBuilder.parked_heading()`,
# #2344), today and at real size. The road is then always at its left.
PARKED = {"north": "west", "south": "east", "west": "south", "east": "north"}


def at_the_curb_or_middle(widths, kind, one, side, along):
    """Stands a vehicle that blocks a sidewalk by the plan's rule (golden-pelican, 5.1): the ground it stands on at the
    curb line if that leaves less than her lane toward the house, otherwise in the middle of the sidewalk. Hands back its
    spot, the way it heads and what it leaves."""
    seen = DOWN if kind == "across" else 1.0
    deep = (one.reach("left") + one.reach("right")) * seen
    at_curb = widths.sidewalk - deep
    middle = at_curb >= HER_LANE
    off = at_curb / 2 if middle else 0.0
    inward = off + one.reach("left") * seen  # from the curb to its middle; its left is toward the road
    spot = {"north": (along, widths.curb - inward), "south": (along, widths.far_curb + inward),
            "west": (widths.curb - inward, along), "east": (widths.far_curb + inward, along)}[side]
    return spot, PARKED[side], {
        "where": "the middle of the sidewalk" if middle else "at the curb",
        "the ground it stands on, across the sidewalk": round(deep, 1), "left toward the curb": round(off, 1),
        "left toward the house": round(at_curb - off, 1), "at the curb it would leave": round(at_curb, 1)}


def kerb_today(widths, side, along):
    """Where the game stands a parked event vehicle today: its middle `AT_THE_KERB` in from the kerb, its nose the way the
    lane beside it goes. Hands back its spot, the way it heads and the words for `numbers.json`."""
    spot = {"north": (along, widths.curb - AT_THE_KERB), "south": (along, widths.far_curb + AT_THE_KERB),
            "west": (widths.curb - AT_THE_KERB, along), "east": (widths.far_curb + AT_THE_KERB, along)}[side]
    return spot, PARKED[side], {"where": "the game's: its middle 16 in from the curb"}


# ------------------------------------------------------------------------------------------------ a scene ---


class Scene:
    """One of the four streets of a clip: what stands on it and what walks, drawn at a moment."""

    def __init__(self, houses, kind, era):
        self.kind, self.era = kind, era
        self.ground, self.widths = street(houses, kind, era)
        self.parts = []  # (foot row at t, draw(scene, t))
        self.over = None  # a part of the bare street drawn again over everything: a roof something goes under
        self.absent = None  # why there is nothing to show here, in words in place of the street

    def add(self, foot, draw):
        self.parts.append((foot, draw))

    def at(self, t):
        if self.absent:
            made = Image.new("RGBA", (self.ground.width, 60), kit.PAPER)
            kit.writer(22, kit.SOFT)(ImageDraw.Draw(made), (made.width // 2, made.height // 2), self.absent, "mm")
            return made
        made = self.ground.copy()
        for _foot, draw in sorted(((f(t) if callable(f) else f, d) for f, d in self.parts), key=lambda p: p[0]):
            draw(made, t)
        if self.over:
            box = [round(v * ZOOM) for v in self.over]
            made.alpha_composite(self.ground.crop(box), box[:2])
        return made

    def vehicle(self, one, spot, way):
        self.add(spot[1] + one.near(way), lambda s, _t: one.draw(s, spot, way))

    def walker(self, walk, coat):
        def draw(s, t):
            at, gone, walking = walk.at(t)
            walker(s, at, walk.way, gone, walking, coat)

        self.add(lambda t: walk.at(t)[0][1], draw)

    def parent(self, people, walk):
        def draw(s, t):
            at, gone, walking = walk.at(t)
            people.parent(s, at, walk.way, gone, walking)

        self.add(lambda t: walk.at(t)[0][1], draw)


# -------------------------------------------------------------------------------------------- the objects ---


class Object:
    """What a clip shows: `title`, and `stage(scene, models, people)` puts it and its people on one of the four streets."""

    title = ""
    seconds = SECONDS

    def __init__(self, renders, people):
        self.renders, self.people = renders, people

    def size(self, scene):
        return TODAY if scene.era == "today" else REAL


class Parked(Object):
    """A van or a truck that stands on a sidewalk and shuts it, along its street with its nose the way the lane beside it
    goes: today where the game stands it, at real size by the plan's rule. The parent comes along that sidewalk and
    stops before it; somebody of the crowd walks by on the other one."""

    name = "delivery_van"
    title = "The delivery van, parked on the sidewalk"
    SIDES = {"across": "north", "up": "east"}
    ALONG = {"across": 200.0, "up": 126.0}

    def model(self, scene):
        size = self.size(scene)
        return Model(self.renders / size / self.name, self.name, size)

    def placed(self, scene, one):
        """The spot and the way, today's or by the rule."""
        return self.stood(scene, one, self.SIDES[scene.kind])

    def stood(self, scene, one, side):
        along = self.ALONG[scene.kind]
        if scene.era == "today":
            return kerb_today(scene.widths, side, along)
        return at_the_curb_or_middle(scene.widths, scene.kind, one, side, along)

    def stage(self, scene):
        one = self.model(scene)
        spot, way, numbers = self.placed(scene, one)
        NUMBERS.setdefault(self.name, {})[f"{scene.kind} {scene.era}"] = {"spot": [round(v, 1) for v in spot],
                                                                          "heads": way, **numbers}
        scene.vehicle(one, spot, way)
        self.people_round(scene, one, spot, way)

    def people_round(self, scene, one, spot, way):
        w = scene.widths
        box = one.ground(spot, way)
        if scene.kind == "across":
            lane = w.house + 30
            scene.parent(self.people, Walk((-30.0, lane), "east", HER, stop=box[0] - 46.0))
            scene.walker(Walk((340.0, w.far_curb + 32), "west", WALKER), COATS[1])
        else:
            lane = w.far_curb + 32
            scene.parent(self.people, Walk((lane, 300.0), "north", HER, stop=box[3] + 40.0))
            scene.walker(Walk((w.curb - 32, -16.0), "south", WALKER), COATS[1])


class BoxyTruck(Parked):
    name = "delivery_truck"
    title = "The boxy delivery truck, parked on the sidewalk"


class MovingVans(Parked):
    """The pair: one on each sidewalk, both shut, the road between them hers. Each heads the way its own lane goes, so on a
    street running up the one at the left shows its cab and the one at the right its ramp."""

    name = "moving_van"
    title = "The moving vans, one on each sidewalk"
    ALONG = {"across": 190.0, "up": 130.0}

    def stage(self, scene):
        one, w = self.model(scene), scene.widths
        boxes = {}
        for side in ("north", "south") if scene.kind == "across" else ("west", "east"):
            spot, way, numbers = self.stood(scene, one, side)
            NUMBERS.setdefault(self.name, {})[f"{scene.kind} {scene.era} {side}"] = {
                "spot": [round(v, 1) for v in spot], "heads": way, **numbers}
            scene.vehicle(one, spot, way)
            boxes[side] = one.ground(spot, way)
        if scene.kind == "across":
            scene.parent(self.people, Walk((-30.0, w.middle - 6), "east", HER))
            scene.walker(Walk((340.0, w.far_curb + 32), "west", WALKER, stop=boxes["south"][2] + 14.0), COATS[1])
        else:
            scene.parent(self.people, Walk((w.middle - 2, 310.0), "north", HER))
            scene.walker(Walk((w.curb - 32, -16.0), "south", WALKER, stop=boxes["west"][1] - 32.0), COATS[1])


class IceCream(Parked):
    """It shuts its sidewalk as a van does, and stands by the same rule. Its jingle makes her cross away from it, and it is
    fine from across the street (`_ice_cream_van()`): she walks by on the other sidewalk, and so does somebody of the
    crowd, the other way."""

    name = "ice_cream_van"
    title = "The ice cream truck, parked on the sidewalk"
    SIDES = {"across": "south", "up": "west"}
    ALONG = {"across": 170.0, "up": 130.0}

    def people_round(self, scene, one, spot, way):
        w = scene.widths
        if scene.kind == "across":
            scene.parent(self.people, Walk((-30.0, w.house + 26), "east", HER, after=0.4))
            scene.walker(Walk((340.0, w.house + 54), "west", WALKER), COATS[1])
        else:
            scene.parent(self.people, Walk((w.far_curb + 18, 310.0), "north", HER, after=0.6))
            scene.walker(Walk((w.far_curb + 48, -16.0), "south", WALKER), COATS[1])


class Repair(Parked):
    """The repair van with its open manhole, the worker going up out of it and down again."""

    name = "repair_van"
    title = "The repair van and its open manhole"
    DEPTHS = (38, 34, 30, 26, 22, 18, 14)  # render.sh: from the hat alone over the rim to out to the hips

    def depth(self, t):
        """Down at the bottom, up in 0.7 seconds, out for a while, down in 0.7, and a while at the bottom."""
        steps, rise, top, bottom = len(self.DEPTHS) - 1, 0.7, 1.9, 1.3
        cycle = 2 * rise + top + bottom
        t = t % cycle
        if t < bottom:
            n = 0
        elif t < bottom + rise:
            n = round((t - bottom) / rise * steps)
        elif t < bottom + rise + top:
            n = steps
        else:
            n = steps - round((t - bottom - rise - top) / rise * steps)
        return self.DEPTHS[min(steps, max(0, n))]

    def models(self, scene, way):
        size = self.size(scene)
        name = "repair_van_behind" if (size == REAL and way == "north") else "repair_van"
        return {d: Model(self.renders / size / name / f"depth_{d}", "repair_van", size) for d in self.DEPTHS}

    def placed(self, scene, one):
        """Today where the game stands it. At real size the van and its whole site, every point of them on the ground
        and the line round it, stand `IN_FROM_THE_ROAD` in from the road's edge, off the curb's stones, toward the
        house (inbox #2348): the hole on the road's side of the van on a street running across, behind it on one
        running up. The plan has the van at the curb on both, with the hole on its house side on a street running across;
        there the van would stand between the camera and the man and hide him. What `site_ground.py` measured
        is how far that ground reaches from the van's middle."""
        w = scene.widths
        if scene.era == "today":
            return kerb_today(w, "north", 196.0) if scene.kind == "across" else kerb_today(w, "east", 120.0)
        variant = "beside" if scene.kind == "across" else "behind"
        ground = json.loads((self.renders / REAL / f"repair_site_{variant}.json").read_text())
        road, house = ground["left"]["reach"], ground["right"]["reach"]  # heading west or north the left is the road's
        if scene.kind == "across":
            spot = (200.0, w.curb - IN_FROM_THE_ROAD - road * DOWN)
            deep = (road + house) * DOWN
        else:
            spot = (w.far_curb + IN_FROM_THE_ROAD + road, 120.0)
            deep = road + house
        left_over = w.sidewalk - IN_FROM_THE_ROAD - deep
        return spot, "west" if scene.kind == "across" else "north", {
            "where": f"its ground {IN_FROM_THE_ROAD:g} in from the road's edge, the hole {'beside' if variant == 'beside' else 'behind'} it",
            "the ground it and its site stand on, across the sidewalk": round(deep, 1),
            "left toward the house": round(left_over, 1)}

    def stage(self, scene):
        way = "west" if scene.kind == "across" else "north"
        ones = self.models(scene, way)
        first = ones[self.DEPTHS[0]]
        spot, way, numbers = self.placed(scene, first)
        NUMBERS.setdefault(self.name, {})[f"{scene.kind} {scene.era}"] = {"spot": [round(v, 1) for v in spot],
                                                                          **numbers}
        scene.add(spot[1] + first.near(way), lambda s, t: ones[self.depth(t)].draw(s, spot, way))
        box = first.ground(spot, way)
        w = scene.widths
        if scene.kind == "across":
            scene.parent(self.people, Walk((-30.0, w.house + 30), "east", HER, stop=box[0] - 46.0))
            scene.walker(Walk((340.0, w.far_curb + 32), "west", WALKER), COATS[1])
        else:
            # Below the van are its hole, its cover and its cones: she stops below the foot of its picture.
            low = spot[1] + first.near(way)
            scene.parent(self.people, Walk((w.far_curb + 32, 300.0), "north", HER, stop=low + 46.0))
            scene.walker(Walk((w.curb - 32, -16.0), "south", WALKER), COATS[1])


class Backing(Object):
    """The truck that backs into a building: across the road, its tail toward the building, it reverses over the sidewalk
    until it stands where it stays, its wheels rolling back. Today the wall hides the last of its length; at real size it
    ends with its nose at the curb and the rest inside the building's front, the plan's option 1 of the open question
    `backing-truck-across`. The game stands it on streets running up alone (`RowGround._wants_this_side()`)."""

    title = "The truck that backs into a building (how it stands at real size is still a question)"
    seconds = 5.0
    SPEED, SETS_OFF = 40.0, 0.5  # px a second backing, and when it sets off: the pick, the game's truck never moves
    HIDDEN = 15.0  # of its length the wall hides in the game today

    def stage(self, scene):
        if scene.kind == "across":
            scene.absent = "The game stands it on streets running up alone"
            return
        size = self.size(scene)
        one = Rolling(self.renders / size / "backing_truck", size)
        w = scene.widths
        front, rear = one.reach("front"), one.reach("rear")
        way, y = "west", 150.0
        start = w.curb + front  # its nose at the far curb
        end = w.far_house + self.HIDDEN - rear if scene.era == "today" else w.far_curb + front
        scene.over = (w.far_house, 0, w.whole, scene.ground.height / ZOOM)
        far = end - start
        moved = lambda t: min(far, max(0.0, t - self.SETS_OFF) * self.SPEED)  # noqa: E731
        NUMBERS.setdefault("backing_truck", {})[f"{scene.kind} {scene.era}"] = {
            "from": [round(start, 1), y], "to": [round(end, 1), y], "backs, px": round(far, 1),
            "seconds": round(far / self.SPEED, 2), "its nose in from the curb at the end": round(end - front - w.far_curb, 1),
            "inside the building's front at the end": round(end + rear - w.far_house, 1)}
        scene.add(y + one.near(way), lambda s, t: one.draw_at(s, (start + moved(t), y), way, moved(t)))
        scene.parent(self.people, Walk((w.curb - 32, 310.0), "north", HER, after=0.8))
        scene.walker(Walk((w.far_curb + 32, -16.0), "south", WALKER, stop=y - 72.0), COATS[1])


class Crash(Object):
    """The two crashed cars in the middle of the road, their steam taking turns every 1.2 seconds as the crash's own
    clip has it; she passes on the lane it leaves her, somebody of the crowd on the other."""

    title = "The crashed cars"
    STEAM = 1.2

    def stage(self, scene):
        size = self.size(scene)
        wrecks = Wrecks(self.renders / size / "crashed_cars", size)
        w = scene.widths
        reach = 39.3 * float(size)  # from the middle to the far end of either car, `reach` of its report
        if scene.kind == "up":
            view, at = "crashed_car", ((w.curb + w.far_curb) / 2, 140.0)
            left = (at[0] - reach - w.house, w.far_house - at[0] - reach)
        else:
            view, at = "crashed_car_vertical", (150.0, (w.curb + w.far_curb) / 2)
            left = (at[1] - reach * DOWN - w.house, w.far_house - at[1] - reach * DOWN)
        NUMBERS.setdefault("crashed_cars", {})[f"{scene.kind} {scene.era}"] = {
            "middle": [round(v, 1) for v in at], "left beside it on either side": [round(v, 1) for v in left]}
        steam = lambda t: int(t // self.STEAM) % 2  # noqa: E731
        scene.add(wrecks.foot(view, at), lambda s, t: wrecks.draw(s, at, view, view, steam(t)))
        # She passes it and stops beyond it; then somebody of the crowd, who stood until then, passes it the other
        # way. Both walking at once in all four streets comes to over the 1 MB a file may have.
        if scene.kind == "up":
            scene.parent(self.people, Walk((w.house + left[0] / 2 + 2, 310.0), "north", HER, stop=40.0, after=0.3))
            scene.walker(Walk((w.far_house - left[1] / 2, 24.0), "south", WALKER, after=3.0), COATS[1])
        else:
            scene.parent(self.people, Walk((-30.0, w.far_house - left[1] / 2 + 2), "east", HER, stop=256.0, after=0.3))
            scene.walker(Walk((300.0, w.house + left[0] / 2 + 2), "west", WALKER, after=3.0), COATS[1])


class Burnt(Object):
    """The burnt-out cars that seal a street: today four, as the game lines them up, 48 apart across the street; at real size
    three, one in the middle of each sidewalk and one in the middle of the road, as the plan places them (golden-pelican,
    5.2 and 6). They lie across the street, but for the two on the sidewalks of a street running up, which would be
    longer there than the sidewalk is wide and lie along it. She comes up to them and stops; so does somebody of the crowd
    on the other side."""

    title = "The burnt-out cars that seal a street"
    KINDS = ("shut", "hood", "rusted", "trunk")

    def stage(self, scene):
        size = self.size(scene)
        wrecks = Wrecks(self.renders / size / "burnt_out_cars", size)
        w, car = scene.widths, MEASURES["car"]
        wide, long = (car["left"] + car["right"]) * float(size), (car["front"] + car["rear"]) * float(size)
        line = 150.0
        side_on, end_on = "burnt_out_car", "burnt_out_car_vertical"
        # A car lying across the street is seen from the side on a street running up, from an end on one running across.
        if scene.kind == "across":
            lying_across, lying_along = (end_on, long * DOWN), (side_on, wide * DOWN)
        else:
            lying_across, lying_along = (side_on, long), (end_on, wide)
        if scene.era == "today":
            cars = [(w.house + 24 + 48 * n, *lying_across) for n in range(4)]
        else:
            on_a_sidewalk = lying_across if lying_across[1] <= w.sidewalk else lying_along
            cars = [(w.house + w.sidewalk / 2, *on_a_sidewalk), ((w.curb + w.far_curb) / 2, *lying_across),
                    (w.far_curb + w.sidewalk / 2, *on_a_sidewalk)]
        edges = [w.house, *[e for m, _view, deep in cars for e in (m - deep / 2, m + deep / 2)], w.far_house]
        NUMBERS.setdefault("burnt_out_cars", {})[f"{scene.kind} {scene.era}"] = {
            "middles": [round(m, 1) for m, _view, _deep in cars],
            "the ground each stands on, across the street": [round(deep, 1) for _m, _view, deep in cars],
            "gaps from house to house": [round(b - a, 1) for a, b in zip(edges[::2], edges[1::2], strict=True)]}
        for (middle, view, _deep), kind in zip(cars, self.KINDS, strict=False):
            at = (line, middle) if scene.kind == "across" else (middle, line)
            stem = f"{view}_{kind}"
            scene.add(wrecks.foot(view, at), lambda s, _t, at=at, stem=stem, view=view: wrecks.draw(s, at, view, stem))
        if scene.kind == "across":
            scene.parent(self.people, Walk((-30.0, w.house + 30), "east", HER, stop=line - wide / 2 - 46.0))
            scene.walker(Walk((340.0, w.far_curb + 34), "west", WALKER, stop=line + wide / 2 + 14.0), COATS[1])
        else:
            scene.parent(self.people, Walk((w.far_curb + 30, 310.0), "north", HER, stop=line + 66.0))
            scene.walker(Walk((w.curb - 32, -16.0), "south", WALKER, stop=line - 58.0), COATS[1])


OBJECTS = {
    "delivery-van": Parked,
    "boxy-delivery-truck": BoxyTruck,
    "ice-cream-truck": IceCream,
    "repair-van": Repair,
    "moving-vans": MovingVans,
    "backing-truck": Backing,
    "crashed-cars": Crash,
    "burnt-out-cars": Burnt,
}


# ---------------------------------------------------------------------------------------------- the pages ---


HEAD, CAPTION, GAP = 56, 34, 16
SHOWN = "-2"  # at the end of every file's name: a file somebody was shown is never written over
CAPTIONS = {"today": "Today's size, today's street", "Q": "Real size, plan Q"}
STREETS = {"across": "a street running across", "up": "a street running up"}


def page_of(title, scenes, t):
    """The four streets at a moment: across above, up below; today at the left, plan Q at the right."""
    shots = {key: scene.at(t) for key, scene in scenes.items()}
    columns = [max(shots["across", era].width, shots["up", era].width) for era in ("today", "Q")]
    rows = [max(shots[kind, "today"].height, shots[kind, "Q"].height) for kind in ("across", "up")]
    size = (sum(columns) + 3 * GAP, HEAD + 2 * CAPTION + sum(rows) + 2 * GAP)
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(30)(pen, (GAP, 12), title)
    y = HEAD
    for kind, high in zip(("across", "up"), rows, strict=True):
        x = GAP
        for era, wide in zip(("today", "Q"), columns, strict=True):
            kit.writer(20, kit.SOFT)(pen, (x, y + 6), f"{CAPTIONS[era]}: {STREETS[kind]}")
            page.paste(shots[kind, era].convert("RGB"), (x, y + CAPTION))
            x += wide + GAP
        y += CAPTION + high + GAP
    return page


LARGEST = 1_000_000  # what a file may have
STEPS = (0, 1, 2, 3, 4, 6, 8, 10, 12, 16, 20, 24)


def packed(frame):
    """A picture as one number for each of its pixels, its red, green and blue side by side."""
    rgb = np.asarray(frame, dtype=np.uint32)
    return (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]


def fewer_colors(counts, step):
    """Which color stands for each color of a clip: the commonest colors stand for themselves, and one that has such a color
    within `step` in each of its channels is drawn as the nearest of those. So no color anywhere in the clip is moved by
    more than `step` of 255 in a channel, and what is large on the screen is not moved at all."""
    found = np.flatnonzero(counts)
    found = found[np.lexsort((found, -counts[found]))]
    kept = np.empty((len(found), 3), dtype=np.int16)
    many = 0
    instead = np.arange(1 << 24, dtype=np.uint32)
    for one in found:
        color = np.array((one >> 16, one >> 8 & 255, one & 255), dtype=np.int16)
        off = np.abs(kept[:many] - color).max(axis=1) if many else np.array([255])
        nearest = int(off.argmin())
        if off[nearest] <= step:
            r, g, b = (int(v) for v in kept[nearest])
            instead[one] = r << 16 | g << 8 | b
        else:
            kept[many] = color
            many += 1
    return instead, many


def save_clip(path, frames):
    """An animated WebP at 30 pictures a second, kept without loss, read back and compared. With all its colors a clip may
    come to over the 1 MB a file may have: its colors are then brought together by the smallest of `STEPS` that fits."""
    ms = [round(1000 * (n + 1) / FPS) - round(1000 * n / FPS) for n in range(len(frames))]
    numbers = [packed(frame) for frame in frames]
    counts = np.zeros(1 << 24, dtype=np.int64)
    for one in numbers:
        counts += np.bincount(one.ravel(), minlength=1 << 24)
    for step in STEPS:
        instead, many = fewer_colors(counts, step)
        cut = []
        for one in numbers:
            new = instead[one]
            cut.append(Image.fromarray(np.stack((new >> 16, new >> 8 & 255, new & 255), axis=-1).astype(np.uint8)))
        cut[0].save(path, save_all=True, append_images=cut[1:], duration=ms, loop=0, lossless=True, quality=100, method=4,
                    minimize_size=True)
        size = path.stat().st_size
        print(f"{path.name}: {many} colors, none moved by more than {step} of 255 in a channel: {size / 1000:.0f} KB", flush=True)
        if size <= LARGEST:
            break
    else:
        raise SystemExit(f"{path.name} is too large")
    moved = max(max(high for _low, high in ImageChops.difference(a, b).getextrema()) for a, b in zip(frames, cut, strict=True))
    with Image.open(path) as made:
        back = [frame.convert("RGB") for frame in ImageSequence.Iterator(made)]
    kept = [frame for n, frame in enumerate(cut) if n == 0 or ImageChops.difference(frame, cut[n - 1]).getbbox()]
    if len(back) != len(kept):
        raise SystemExit(f"{path.name}: {len(kept)} pictures were drawn and {len(back)} are in the file")
    if any(ImageChops.difference(a, b).getbbox() for a, b in zip(kept, back, strict=True)):
        raise SystemExit(f"{path.name} changes a color")
    NUMBERS.setdefault("colors", {})[path.stem] = {
        "in the clip": int(np.count_nonzero(counts)), "in the file": many, "moved at most, of 255 in a channel": moved}


def clip(name, made, houses, out):
    scenes = {}
    for kind in ("across", "up"):
        for era in ("today", "Q"):
            scene = Scene(houses, kind, era)
            made.stage(scene)
            scenes[kind, era] = scene
    frames = [page_of(made.title, scenes, n / FPS) for n in range(round(FPS * made.seconds))]
    save_clip(out / f"{name}{SHOWN}.webp", frames)


def contact(renders, houses, out):
    """Every object at real size from the side, each beside somebody of the crowd standing, its name under it."""
    size = REAL
    things = [
        ("delivery van", Model(renders / size / "delivery_van", "delivery_van", size)),
        ("boxy delivery truck", Model(renders / size / "delivery_truck", "delivery_truck", size)),
        ("ice cream truck", Model(renders / size / "ice_cream_van", "ice_cream_van", size)),
        ("repair van", Model(renders / size / "repair_van" / "depth_26", "repair_van", size)),
        ("moving van", Model(renders / size / "moving_van", "moving_van", size)),
        ("backing truck", Model(renders / size / "backing_truck" / "roll_0", "backing_truck", size)),
    ]
    wrecked = Wrecks(renders / size / "crashed_cars", size)
    burnt = Wrecks(renders / size / "burnt_out_cars", size)
    cells = []
    for words, one in things:
        cells.append((words, lambda s, at, one=one: one.draw(s, at, "west"), one.picture("west").width, one.near("west")))
    cells.append(("crashed cars", lambda s, at: wrecked.draw(s, (at[0], at[1] - 13.0 * 1.9), "crashed_car",
                                                              "crashed_car", 0), wrecked.picture("crashed_car").width, 0.0))
    for kind in Burnt.KINDS:
        stem = f"burnt_out_car_{kind}"
        cells.append((f"burnt-out car, {kind}", lambda s, at, stem=stem: burnt.draw(s, (at[0], at[1] - 10.0 * 1.9),
                                                                                     "burnt_out_car", stem),
                      burnt.picture(stem).width, 0.0))
    per_row, line, margin = 4, 98, 30  # `line`: the row the middle of each stands on
    rows = [cells[n : n + per_row] for n in range(0, len(cells), per_row)]
    pieces = []
    for row in rows:
        wide = sum(w + margin for _words, _draw, w, _under in row) + margin + 20
        high = math.ceil(line + max(8.0, *(under for *_cell, under in row))) + 20  # the names under the lowest foot
        scene = police.ground((wide, high), lambda _x, _y: "sidewalk", plain=True)
        pen = ImageDraw.Draw(scene)
        x = margin
        for words, draw, w, _under in row:
            draw(scene, (x + w / 2, line))
            walker(scene, (x + w + 10, line - 6), "south", 0.0, False, COATS[0])
            kit.writer(18)(pen, (x * ZOOM, (high - 14) * ZOOM), words)
            x += w + margin
        pieces.append(scene.convert("RGB"))
    page = base.under_each_other(pieces)
    kit.keep(page, out / f"contact-sheet{SHOWN}.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what render.sh wrote")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clips go to")
    parser.add_argument("--only", choices=[*OBJECTS, "contact-sheet"], action="append", help="one clip (repeatable)")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    MEASURES.update(json.loads((options.renders / "measures.json").read_text()))
    people = People()
    for name, kind in OBJECTS.items():
        if options.only and name not in options.only:
            continue
        made = kind(options.renders, people)
        clip(name, made, options.houses, options.out)
    if not options.only or "contact-sheet" in options.only:
        contact(options.renders, options.houses, options.out)
    numbers = options.out / "numbers.json"
    kept = json.loads(numbers.read_text()) if numbers.exists() and options.only else {}
    numbers.write_text(json.dumps(kept | NUMBERS | {"colors": kept.get("colors", {}) | NUMBERS.get("colors", {})}, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
