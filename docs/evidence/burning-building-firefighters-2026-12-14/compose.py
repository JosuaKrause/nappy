"""Shows the modelled firefighters in eight directions, beside the men who chase her, and at work at a burning house.

    uv run python compose.py --renders DIR --truck DIR --town DIR --out DIR \\
        [--fire DIR --fire-script FILE]

Run from the repository root. `--renders` holds what `firefighter.py` and `water.py` wrote, `--truck` what the fire
truck's model wrote, and `--town` the drawings named in the README as `tools/svg-preview.sh --scale 1` writes them.

**The scene is made again with another truck or another fire in one run**: `--truck` takes any folder that a
`fire_truck.py` wrote, and `--fire` the pictures of the newer fire that its `merged.py` put together, with
`--fire-script` the `whole.py` that places them. The scene with today's fire is then `scene-todays-fire.png`. Without
`--fire` the fire is today's everywhere.

The sheets' and the clips' own tools are the modelled policeman's, and the ground, the cars and the passers-by the
vehicles', each the `compose.py` of its folder, read and not changed. A scene is put together at two pixels for each
pixel of a picture, the size on screen, and enlarged from there in hard pixels. The clips are animated WebP without
loss; each is read back and compared with what was drawn. `numbers.json` has what was counted on the way.
"""

import argparse
import functools
import importlib.util
import itertools
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent
LAYOUT = json.loads((HERE / "layout.json").read_text())


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


trucks = script(EVIDENCE / "brisk-toad-blender-fire-truck-2026-12-14" / "compose.py", "truck_compose")
police, van, kit = trucks.police, trucks.van, trucks.kit
sheets = script(EVIDENCE / "quiet-puffin-blender-policeman-2026-12-14" / "compose.py", "policemans_sheets")
DIRECTIONS, TILE, ZOOM, LARGE, HARD, CELL, FOOT = (
    getattr(sheets, name) for name in ("DIRECTIONS", "TILE", "ZOOM", "LARGE", "HARD", "CELL", "FOOT")
)
EAST = ("side", "front_diagonal", "front", "back_diagonal", "back")
FRAMES, PULL, CYCLE, WALK = 8, 4, 54.0, 80.0


def opened(path):
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def flipped(shown):
    picture, (x, y) = shown
    return picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (picture.width - x, y)


class Firefighter:
    """The Blender firefighter: a western picture is the eastern one mirrored about the spot he stands on."""

    name = "Firefighter"

    def __init__(self, folder):
        self.folder = folder
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def still(self, pose, view, frame=0, large=False):
        east = view.removesuffix("_west")
        shown = (
            opened(self.folder / f"{pose}_{east}_{frame}{f'@{LARGE}x' if large else ''}.png"),
            tuple(self.report["anchor"][pose][east]),
        )
        if large and view != east:
            return shown[0].transpose(Image.Transpose.FLIP_LEFT_RIGHT), (
                self.report["canvas"][pose][east][0] - shown[1][0],
                shown[1][1],
            )
        return shown if view == east else flipped(shown)

    def moving(self, _gait, view, gone):
        return self.still("walk", view, math.floor(gone / CYCLE * FRAMES + 0.5) % FRAMES)

    def cycle(self, _gait):
        return CYCLE

    def draw(self, scene, at, pose, direction, frame=0):
        sheets.oval(scene, at, sheets.HIS_SHADOW)
        picture, anchor = self.still(pose, DIRECTIONS[direction][0], frame)
        sheets.stand(scene, picture, at, anchor)


# ---------------------------------------------------------------- the stills ---


def standing_sheet(path, man):
    rows = [
        (f"{LARGE} times the game's picture", lambda v: sheets.hard(man.still("standing", v), LARGE)),
        ("The size on screen", lambda v: sheets.on_screen(man.still("standing", v))),
        (
            "The model's render, finer than the game's picture: the game never shows this",
            lambda v: sheets.fine(man.still("standing", v, large=True)),
        ),
    ]
    sheets.eight_sheet(path, "A firefighter standing, in the eight directions", rows)


def walk_sheet(path, man, times=4):
    """The eight pictures of his walk in the eight directions, each with its first picture at the size on screen."""
    margin, gap, cell, foot = 20, 5, (44, 54), (22, 47)
    wide, high = cell[0] * times, cell[1] * times
    left = margin + cell[0] * ZOOM + 14
    page = Image.new("RGB", (left + FRAMES * (wide + gap) + margin, 84 + 8 * (high + 24)), sheets.PAPER)
    pen = ImageDraw.Draw(page)
    sheets.writer(26)(
        pen,
        (margin, 10),
        "A firefighter walking, eight pictures in each direction; at the left one at the size on screen",
    )
    note = f"{times} times the game's picture. Two steps cover {CYCLE:.0f} pixels of ground. West is east mirrored."
    sheets.writer(17, sheets.SOFT)(pen, (margin, 46), note)
    for row, (direction, (view, _way)) in enumerate(DIRECTIONS.items()):
        y = 76 + row * (high + 24)
        sheets.writer(15)(pen, (margin, y), direction)
        page.paste(sheets.on_screen(man.still("walk", view, 0), cell, foot), (margin, y + 20))
        for i in range(FRAMES):
            page.paste(sheets.hard(man.still("walk", view, i), times, cell, foot), (left + i * (wide + gap), y + 20))
    sheets.keep(page, path)


POSES = (
    ("lead", "First at the hose: both hands on it, leaning back against it"),
    ("second", "Second at the hose: he carries its weight"),
    ("ax", "Walking with the ax, its blade to the ground"),
    ("ax_standing", "Standing with the ax"),
)


def poses_sheet(path, man, times=5):
    """What he holds, in the directions the scene can need, large and at the size on screen."""
    ways = ("north", "north-east", "north-west", "east", "west")
    margin, gap, cell, foot = 20, 6, (60, 58), (30, 48)
    wide, high = cell[0] * times, cell[1] * times
    page = Image.new(
        "RGB",
        (2 * margin + len(ways) * (wide + gap) - gap, 54 + len(POSES) * (high + cell[1] * ZOOM + 46)),
        sheets.PAPER,
    )
    pen = ImageDraw.Draw(page)
    sheets.writer(26)(pen, (margin, 12), f"At work: {times} times the game's picture, and under it the size on screen")
    for row, (pose, words) in enumerate(POSES):
        y = 54 + row * (high + cell[1] * ZOOM + 46)
        sheets.writer(18)(pen, (margin, y + 4), words)
        for i, direction in enumerate(ways):
            view, x = DIRECTIONS[direction][0], margin + i * (wide + gap)
            if view.removesuffix("_west") not in man.report["anchor"][pose]:
                continue
            page.paste(sheets.hard(man.still(pose, view), times, cell, foot), (x, y + 30))
            page.paste(sheets.on_screen(man.still(pose, view), cell, foot), (x, y + 34 + high))
            sheets.writer(15)(pen, (x + 6, y + 34), direction)
    sheets.keep(page, path)


def tools_sheet(path, man, times=4):
    """The ax over the hook, the same man walking and standing with each, large and at the size on screen."""
    ways = ("east", "west", "north-east", "north-west")
    margin, gap, cell, foot = 20, 6, (58, 56), (29, 47)
    wide, high = cell[0] * times, cell[1] * times
    part = 4 * (wide + gap) + 14
    page = Image.new("RGB", (2 * margin + 2 * part - gap - 14, 96 + 2 * (high + cell[1] * ZOOM + 40)), sheets.PAPER)
    pen = ImageDraw.Draw(page)
    sheets.writer(26)(
        pen, (margin, 12), f"The ax or the long hook: {times} times the game's picture, and the size on screen"
    )
    for column, words in enumerate(("Walking", "Standing")):
        sheets.writer(18)(pen, (margin + column * part, 56), words)
    for row, (tool, words) in enumerate((("ax", "The ax"), ("hook", "The long hook"))):
        y = 84 + row * (high + cell[1] * ZOOM + 40)
        for column, pose in enumerate((tool, f"{tool}_standing")):
            for i, direction in enumerate(ways):
                x, shown = margin + column * part + i * (wide + gap), man.still(pose, DIRECTIONS[direction][0])
                page.paste(sheets.hard(shown, times, cell, foot), (x, y))
                page.paste(sheets.on_screen(shown, cell, foot), (x, y + high + 4))
                sheets.writer(15)(pen, (x + 6, y + 4), f"{words}, {direction}")
    sheets.keep(page, path)


class Others:
    """The men who run after her, each as a picture and the spot it stands on: the models, and today's drawings."""

    PAGES = {"policeman": (48, 24, 4, 20), "guard": (48, 24, 3, 27), "robber": (50, 25, None, None)}

    def __init__(self, town):
        self.town = town
        self.pages = {
            name: opened(EVIDENCE / f"quiet-puffin-blender-{name}-2026-12-14" / "frames.png") for name in self.PAGES
        }

    def model(self, name, view, pose, frame=0):
        wide, foot, walk, run = self.PAGES[name]
        column = {"standing": 0, "walk": walk, "run": run}[pose] + frame
        mirrored = name == "guard" and view.endswith("_west")
        row = (
            EAST.index(view.removesuffix("_west"))
            if name == "guard"
            else [v for v, _way in DIRECTIONS.values()].index(view)
        )
        shown = self.pages[name].crop((column * wide, row * 56, (column + 1) * wide, row * 56 + 56)), (foot, 48)
        return flipped(shown) if mirrored else shown

    def today(self, name, view):
        made = opened(self.town / f"{name}_{view.removesuffix('_west')}@1x.png")
        shown = made, (made.width / 2, made.height)
        return flipped(shown) if view.endswith("_west") else shown


def apart_sheet(path, man, others, times=2):
    """He between the policeman and the guard, at the size on screen and twice that: standing from before, from the side
    and from behind, then walking, then they as they run after her."""
    first = "Standing, each seen from the front, the side and behind: policeman, firefighter, guard, robber"
    rows = []
    for words, get in (
        (first, lambda n, v: man.still("standing", v) if n == "he" else others.model(n, v, "standing")),
        (
            "The same beside the policeman, the guard and the robber as the game draws them today",
            lambda n, v: (
                man.still("standing", v)
                if n == "he"
                else others.today(
                    {"policeman": "policeman_waiting", "guard": "guard_standing", "robber": "robber_waiting"}[n], v
                )
            ),
        ),
    ):
        rows.append(
            (words, [get(n, v) for v in ("front", "side", "back") for n in ("policeman", "he", "guard", "robber")])
        )
    moving = []
    for view in ("side", "back_diagonal"):
        moving += [
            others.model("policeman", view, "run", 3),
            man.still("walk", view, 0),
            others.model("guard", view, "run", 3),
        ]
        moving += [
            man.still("lead", view),
            others.model("policeman", view, "walk", 0),
            man.still("ax", "side", 4) if view == "side" else man.still("ax_standing", view),
        ]
    rows.append(
        ("The policeman and the guard running after her and walking, and the firefighters at work between them", moving)
    )
    size, step, margin = (12 * 36 + 8, 2 * TILE), 36, 16
    wide, high = size[0] * ZOOM, size[1] * ZOOM
    page = Image.new(
        "RGB",
        (wide * times + 2 * margin, 48 + len(rows) * (high * times + 34) + 34 + len(rows) * (high + 6) + 8),
        sheets.PAPER,
    )
    pen = ImageDraw.Draw(page)
    sheets.writer(24)(
        pen,
        (margin, 10),
        "Can he be taken for a man who runs after her? Enlarged twice, and under it the size on screen",
    )
    ground = police.ground(
        (size[0] + TILE - size[0] % TILE, size[1]), lambda _x, y: "sidewalk_kerb_s" if y == 1 else "sidewalk"
    ).crop((0, 0, wide, high))
    for n, (words, people) in enumerate(rows):
        scene = ground.copy()
        for i, (picture, anchor) in enumerate(people):
            spot = (step * i + 22, size[1] - 12)
            sheets.oval(scene, spot, sheets.HIS_SHADOW)
            sheets.stand(scene, picture, spot, anchor)
        y = 48 + n * (high * times + 34)
        sheets.writer(17)(pen, (margin, y + 4), words)
        page.paste(sheets_enlarged(scene, times), (margin, y + 28))
        page.paste(scene.convert("RGB"), (margin, 48 + len(rows) * (high * times + 34) + 34 + n * (high + 6)))
    sheets.keep(page, path)


def sheets_enlarged(scene, times):
    return scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB")


def every_picture(man):
    """Each picture the game would hold, by what it is of. The hook is none of them: it lost to the ax."""
    made = {}
    for pose, views in man.report["anchor"].items():
        if pose.startswith("hook"):
            continue
        count = len(list(man.folder.glob(f"{pose}_{next(iter(views))}_[0-9].png")))
        made[pose] = [[man.still(pose, view, frame) for frame in range(count)] for view in views]
    return made


def frames_page(path, man, work):
    """All of them at the game's size: a row a view, then the hose on the ground and the water."""
    cell, foot = (58, 56), (29, 47)
    rows = []
    for view in EAST:
        rows.append(
            [
                man.still(pose, view, frame)
                for pose, views in man.report["anchor"].items()
                if view in views and not pose.startswith("hook")
                for frame in range(len(list(man.folder.glob(f"{pose}_{view}_[0-9].png"))))
            ]
        )
    page = Image.new("RGBA", (max(len(row) for row in rows) * cell[0], len(rows) * cell[1] + 112))
    for y, row in enumerate(rows):
        for x, (picture, anchor) in enumerate(row):
            kit.lay(page, picture, (x * cell[0] + foot[0] - anchor[0], y * cell[1] + foot[1] - anchor[1]))
    kit.lay(page, work.hose, (4, len(rows) * cell[1] + 40))
    for n, picture in enumerate([*work.water, *work.rising]):
        kit.lay(page, picture, (120 + n * (picture.width + 6), len(rows) * cell[1] + 2))
    kit.lay(page, work.flat, (740, len(rows) * cell[1] + 40))
    sheets.keep(page, path)


# ---------------------------------------------------------------- the fires ---


class TodaysFire:
    """The house of the fire truck's own pictures with flames and smoke as `FireLook._draw_fire()` stands them."""

    FOOT, WEST, EAST = 4 * TILE, 0.5 * TILE, 8.5 * TILE

    def __init__(self, town):
        self.town = town

    @functools.cache
    def drawn(self, name):
        return opened(self.town / f"{name}@1x.png")

    def house(self, scene):
        for x in range(0, scene.width // ZOOM, TILE):
            for y in range(0, self.FOOT, TILE):
                kit.stand(scene, police.crowd.tinted(self.drawn("wall"), trucks.BRICK), (x, y), (0, 0))
                if y + TILE == self.FOOT:
                    kit.stand(scene, self.drawn("wall_base"), (x, y), (0, 0))
                elif x // TILE % 2:
                    kit.stand(scene, self.drawn("window_lit" if x // TILE % 4 == 1 else "window_dark"), (x, y), (0, 0))

    def draw(self, scene, seconds, loop):
        # As many whole flickers as come nearest to the game's 9 radians a second, so that the clip closes.
        pace = round(9.0 * loop / math.tau) * math.tau / loop
        count = math.ceil((self.EAST - self.WEST - 22.0) / 14.0) + 1
        for n in range(count):
            tall = (60.0 + n % 2 * 26.0) * (1.0 + 0.25 * math.sin(seconds * pace + n * 1.7))
            x = self.WEST + 11.0 + n * (self.EAST - self.WEST - 22.0) / (count - 1)
            kit.stand(scene, self.drawn("flame"), (x, self.FOOT), (11.0, tall), (22.0, tall))
        for n in range(3):
            x = self.WEST + (self.EAST - self.WEST) * (n + 0.5) / 3
            kit.stand(scene, self.drawn("steam"), (x, self.FOOT - 86.0), (20.0, 60.0), (40.0, 60.0))


class NewFire:
    """The fire the player said yes to, placed by its own script on a front as wide as a block, with the fire on the
    roof and the burning entrance, and the neighboring house dark beside it."""

    def __init__(self, module, folder, town):
        self.module, self.town, self.fire = module, town, module.Merged(folder)
        self.front = module.Front(
            west=0, foot=TodaysFire.FOOT, cols=8, wall=3, roof=1, door=4, quiet=((2, 2), (6, 1)), spots=((40, 14),)
        )
        self.beside = module.Front(
            west=8 * TILE, foot=TodaysFire.FOOT, cols=4, wall=3, roof=1, paint="rust", lit=((1, 1), (2, 2))
        )

    def house(self, scene):
        for front in (self.beside, self.front):
            self.module.compose.building(scene, self.town, front)

    def draw(self, scene, seconds, _loop):
        self.fire.draw(scene, self.front, seconds)


# ---------------------------------------------------------------- the scene ---

SIZE, TRUCK = (12 * TILE, 10 * TILE), (176, 208)
CLIP_TOP, CLIP_WIDE = 28, 320  # the first row of the clip of the arrival, and how wide it is
HER_PACE = 92.0  # px a second, as the game walks her
MIRRORED = {"north": "north", "north-west": "north-east", "north-east": "north-west"}
CLIP_LOW = 262  # the row a clip of the scene ends on
BEYOND = 30  # how far outside the view somebody has gone out of sight
HERS = 66.0  # how far north of the truck's middle she passes, under the front


class Work:
    """The men, their hose and their water round the parked truck, as `layout.json` stands them."""

    def __init__(self, man):
        self.man = man
        self.hose, self.hose_at = opened(man.folder / "hose_lying.png"), man.report["hose on the ground"]["anchor"]
        told = json.loads((man.folder / "water.json").read_text())
        self.water_from, self.water_at = told["from"], told["anchor"]
        self.water = [opened(path) for path in sorted(man.folder.glob("water_[0-9].png"))]
        men, spots = LAYOUT["men"], man.report["spots"]
        (ax, ay), (bx, by) = men["lead"]["at"], men["second"]["at"]
        (lx, ly), (sx, sy) = (
            spots["lead"]["back_diagonal"]["hose behind"],
            spots["second"]["back_diagonal"]["hose ahead"][0],
        )
        (ex, ey), (hx, hy, _up) = spots["second"]["back_diagonal"]["hose behind"], LAYOUT["hose"]["points"][0]
        # Both men face north-west, the mirrored picture. The hose's middle is its thickness over the ground.
        self.joints = [math.hypot(ax - lx - bx + sx, ay + ly - by - sy), math.hypot(bx - ex - hx, by + ey + 1.2 - hy)]
        if max(self.joints) > 1.6:
            raise SystemExit(f"the pieces of the hose do not meet: {self.joints}")

    def pacing(self, seconds, loop):
        """The man with the tool walks along the curb and back, and stands at each end with his eyes on the fire."""
        (west, y), (east, _y) = LAYOUT["men"]["pacing"]["at"]
        far = east - west
        half, at = divmod(seconds % loop, loop / 2.0)
        gone = WALK * at
        if gone >= far:
            return (
                (east if half == 0 else west, y),
                "ax_standing",
                "north-west" if half == 0 else "north-east",
                0,
            )
        way = ("east", west + gone) if half == 0 else ("west", east - gone)
        return (way[1], y), "ax", way[0], math.floor(gone / CYCLE * FRAMES + 0.5) % FRAMES

    def lying(self, picture, boxes):
        """The parts of a picture of the hose that lie in these boxes, each a west, top, east and foot from the truck's
        middle. What lies at the second man's feet is under him, and the rest over the truck's shadow."""
        made = []
        for down, (first, last) in ((-40, (-99, AT_HIS_FEET)), (13.5, (AT_HIS_FEET, 99))):
            for west, top, east, foot in boxes:
                box = [round(v) for v in (west, max(top, first), east, min(foot, last))]
                across, up = self.hose_at
                cut = (
                    max(0, box[0] + across),
                    max(0, box[1] + up),
                    min(picture.width, box[2] + across),
                    min(picture.height, box[3] + up),
                )
                if cut[0] < cut[2] and cut[1] < cut[3]:
                    spot = (TRUCK[0] + cut[0] - across, TRUCK[1] + cut[1] - up)
                    made.append(
                        (TRUCK[1] + down, lambda s, part=picture.crop(cut), spot=spot: kit.stand(s, part, spot, (0, 0)))
                    )
        return made

    def things(self, seconds, loop, water=True):
        """Each as how far down it stands and how it is drawn, from the truck's middle."""
        x, y = TRUCK
        men = LAYOUT["men"]
        pulls = math.floor(seconds / loop * round(loop / 0.9) * PULL) % PULL
        made = []
        for name in ("lead", "second", "standing"):
            told = men[name]
            at = (x + told["at"][0], y + told["at"][1])
            frame = pulls if name != "standing" else 0
            made.append(
                (
                    at[1],
                    lambda s, at=at, told=told, frame=frame: self.man.draw(s, at, told["pose"], told["facing"], frame),
                )
            )
        (px, py), pose, way, frame = self.pacing(seconds, loop)
        made.append((y + py, lambda s: self.man.draw(s, (x + px, y + py), pose, way, frame)))
        made += self.lying(self.hose, [WHOLE])
        if water:
            start = (x + self.water_from[0], y + self.water_from[1])
            # In front of the first man's hat and of her under it, as its first half is nearer than the front.
            shown = self.water[math.floor(seconds / loop * round(loop / 0.6) * len(self.water)) % len(self.water)]
            made.append((y + men["lead"]["at"][1] + 1, lambda s: kit.stand(s, shown, start, self.water_at)))
        return made


WHOLE = (-99, -99, 99, 99)
AT_HIS_FEET = -8  # the hose north of this lies at the second man's feet
NOSE = -31  # west of this it goes round the truck's nose, and east of it along the truck


def street(_x, y):
    return (*("sidewalk",) * 5, "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]


UNDERSIDE = 8  # the last row of the truck's body under its middle; below it the street shows between the wheels
OUT = -13  # his feet are past the truck's far side from here on
STOPS = -1.3  # when the clip of the arrival begins, in seconds before the truck stands


class Arrival(Work):
    """What happens between the truck's stop and the scene at work, as `layout.json` times it. It is drawn with the same
    pictures, in the same order by how far down each thing stands, and ends in the scene at work."""

    HIDDEN = {  # what each is in behind the truck, and the way he looks there
        "lead": ("walk", "north-west"),
        "second": ("walk", "north-west"),
        "standing": ("walk", "north"),
        "pacing": ("ax", "north-east"),
    }
    HURRY = 100.0  # px a second, the second man on his longer way
    TAKES, BOTH, STEP = 0.35, 0.4, 0.15  # seconds he needs to take the hose's end, both have it, and one step back

    def __init__(self, man):
        super().__init__(man)
        self.flat = opened(man.folder / "hose_flat.png")
        self.rising = [opened(path) for path in sorted(man.folder.glob("water_rising_[0-9].png"))]
        self.line = man.report["hose on the ground"]["line"][::-1]  # from the truck on
        told = LAYOUT["arrival"]
        self.there = {
            name: told[name]["after"] + long(told[name]["way"]) / (self.HURRY if name == "second" else WALK)
            for name in self.HIDDEN
        }
        self.takes = self.there["second"]
        self.lays = self.takes + self.TAKES
        self.hands = self.lays + long(told["lays"]["way"]) / self.HURRY
        self.backs = self.hands + self.BOTH
        steps = len(man.report["spots"]["stepping_back"]["back_diagonal"]["hose ahead"])
        self.there["second"] = self.backs + (steps - 1) * self.STEP
        self.fills = self.there["second"] + 0.3
        self.held = self.fills + 0.5  # the water is at the men
        self.climbs = self.held + 0.2
        self.done = self.climbs + len(self.rising) * 0.1
        self.steps = steps
        # How far along the hose its laid part comes when he has walked so many half pixels of it.
        self.laid, so_far, open_by = [], 0, []
        for n in range(math.ceil(long(told["lays"]["way"]) * 2) + 1):
            (px, py), direction = walked(told["lays"]["way"], n / 2)
            view = DIRECTIONS[direction][0].removesuffix("_west")
            ex, ey = self.man.report["spots"]["hauling"][view]["hose behind"]
            end = (px - ex if direction != "north" else px + ex, py + ey)
            near = range(so_far, min(len(self.line), so_far + 60))
            so_far = min(near, key=lambda k: math.dist(self.line[k], end))
            self.laid.append(so_far)
            open_by.append(math.dist(self.line[so_far], end))
        # Both have it, and then he steps back: where the part that lies there ends at the piece in his hands.
        for n in range(steps + 1):
            end = self.joint(self.hands + (n and self.BOTH + (n - 1) * self.STEP) + 0.01)
            open_by.append(min(math.dist(spot, end) for spot in self.line))
        self.open = max(open_by)
        if self.open > 1.6:
            raise SystemExit(f"the hose is open by {self.open:.1f} px behind the man who lays it")

    def second(self, t):
        """Where the second man is, his picture, and whether the truck is before him."""
        told, (hx, hy) = LAYOUT["arrival"], LAYOUT["men"]["second"]["at"]
        if t < self.takes:
            gone = (t - told["second"]["after"]) * self.HURRY
            at, direction = walked(told["second"]["way"], gone)
            # Until he is past the truck's nose the truck is before him.
            behind = gone < long(told["second"]["way"][:4])
            return at, ("walk", direction, stepped(gone)), behind
        if t < self.lays:
            return told["second"]["way"][-1], ("standing", "north", 0), False
        if t < self.hands:
            gone = (t - self.lays) * self.HURRY
            at, direction = walked(told["lays"]["way"], gone)
            return at, ("hauling", direction, stepped(gone)), False
        n = 0 if t < self.backs else 1 + math.floor((t - self.backs) / self.STEP + 1e-6)
        if n < self.steps:
            (fx, fy), left = told["lays"]["way"][-1], 1.0 - n / self.steps
            return (hx + (fx - hx) * left, hy + (fy - hy) * left), ("stepping_back", "north-west", n), False
        return (hx, hy), ("second_flat" if t < self.held else "second", "north-west", 0), False

    def joint(self, t):
        """Where the hose on the ground goes over into the piece in the second man's hands."""
        (x, y), (pose, *_how), _behind = self.second(t)
        ex, ey = self.man.report["spots"][pose]["back_diagonal"]["hose behind"]
        return x - ex, y + ey

    def man_at(self, name, t, loop):
        """The same for any of them."""
        if name == "second":
            return self.second(t)
        told, men = LAYOUT["arrival"][name], LAYOUT["men"][name]
        if t < self.there[name]:
            gone = (t - told["after"]) * WALK
            at = along(told["way"], gone)
            return at, (*self.HIDDEN[name], stepped(gone)), at[1] > OUT
        if name == "pacing":
            at, *how = self.pacing(t - self.there[name], loop)
            return at, how, False
        if name == "lead" and t < self.held:
            # His hands are empty until the second man has brought him the end.
            return men["at"], ("standing" if t < self.hands else "lead_flat", men["facing"], 0), False
        return men["at"], (men["pose"], men["facing"], 0), False

    def uncovered(self, share):
        """The boxes that show the hose from the truck on, up to this place of its line: first down from the truck's
        side, then along the truck, then round its nose and up to the men."""
        x, y = self.line[share]
        if y < 12 and x > -4:
            return [(-4, -99, 99, y)]
        if x >= NOSE:
            return [(min(x, -4), -99, 99, 99)]
        return [(NOSE, -99, 99, 99), (-99, y, NOSE, 99)]

    def behind_the_truck(self, scene, at, pose, direction, frame):
        """Him before he is past the truck's far side: nothing of him is drawn lower than the truck's body."""
        low = (TRUCK[1] + UNDERSIDE) * ZOOM
        kept = scene.crop((0, low, scene.width, scene.height))
        self.man.draw(scene, at, pose, direction, frame)
        scene.paste(kept, (0, low))

    def coming(self, t, loop):
        """Each as how far down it stands and how it is drawn, `t` seconds after the truck has stopped."""
        if t >= max(self.done, *self.there.values()):
            return None
        (x, y), made = TRUCK, []
        for name in self.HIDDEN:
            if t < LAYOUT["arrival"][name]["after"]:
                continue
            (ax, ay), how, behind = self.man_at(name, t, loop)
            if behind:
                # He is drawn before the truck, so that it covers him.
                draw = lambda s, at=(x + ax, y + ay), how=how: self.behind_the_truck(s, at, *how)  # noqa: E731
                made.append((y + min(ay, OUT), draw))
            else:
                # Beside the nose he walks over the hose that he lays, and the truck's shadow falls on neither.
                down = max(ay, 14.0) if ay > AT_HIS_FEET and ax < NOSE else ay
                made.append((y + down, lambda s, at=(x + ax, y + ay), how=how: self.man.draw(s, at, *how)))
        last = len(self.line) - 1
        if t >= self.lays:
            laid = self.laid[min(len(self.laid) - 1, math.floor((t - self.lays) * self.HURRY * 2))]
            if t >= self.hands:
                # The end of it is in his hands now, and he takes more up as he steps back.
                ends = self.joint(t)
                laid = min(range(last + 1), key=lambda k: math.dist(self.line[k], ends))
            if t < self.held:
                made += self.lying(self.flat, self.uncovered(laid))
        if t >= self.held:
            made += self.lying(self.hose, [WHOLE])
        elif t >= self.fills:
            # The water comes from the truck.
            made += self.lying(self.hose, self.uncovered(round((t - self.fills) / (self.held - self.fills) * last)))
        if t >= self.climbs:
            n = math.floor((t - self.climbs) / 0.1)
            loops = self.water[(n - len(self.rising)) % len(self.water)]
            shown = self.rising[n] if n < len(self.rising) else loops
            start = (x + self.water_from[0], y + self.water_from[1])
            made.append((y + LAYOUT["men"]["lead"]["at"][1] + 1, lambda s: kit.stand(s, shown, start, self.water_at)))
        return made


def long(way):
    return sum(math.dist(a, b) for a, b in itertools.pairwise(way))


def along(way, gone):
    for a, b in itertools.pairwise(way):
        part = math.dist(a, b)
        if gone <= part:
            return tuple(p + (q - p) * gone / part for p, q in zip(a, b, strict=True))
        gone -= part
    return tuple(way[-1])


def walked(way, gone):
    """Where somebody is on his way, and the direction of the eight that he goes in there."""
    at, left = along(way, gone), gone
    for a, b in itertools.pairwise(way):
        if left <= math.dist(a, b) or b == way[-1]:
            turn = round(math.atan2(b[1] - a[1], b[0] - a[0]) / (math.pi / 4)) % 8
            return at, ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")[turn]
        left -= math.dist(a, b)
    return at, "north"


def stepped(gone):
    return math.floor(gone / CYCLE * FRAMES + 0.5) % FRAMES


class Scene:
    def __init__(self, work, truck, fire, plain=False):
        self.work, self.truck, self.fire = work, truck, fire
        self.ground = police.ground(SIZE, street, plain)
        fire.house(self.ground)

    def at(self, seconds, loop, her=None, water=True, people=True, car=True, held=0.001, coming=None, truck=TRUCK):
        """`coming` are the things of the arrival in place of the men at work, and `truck` where the truck is."""
        scene = self.ground.copy()
        self.fire.draw(scene, math.floor(seconds / held + 0.01) * held, loop)
        walk, share = van.passer_by, seconds / loop
        things = [(TRUCK[1] + 13, lambda s: self.truck.draw(s, truck, "west", abs(truck[0] - TRUCK[0])))]
        things += self.work.things(seconds, loop, water) if coming is None else coming
        if her is not None:
            things.append((TRUCK[1] - HERS, lambda s: kit.Mother().draw(s, (her, TRUCK[1] - HERS), her)))
        if people:
            wide = SIZE[0] + 2 * BEYOND
            for start, line, way, coat in ((0.25, 285, "west", "7a6a52"), (0.2, 293, "east", police.COAT)):
                gone = (start + share) % 1.0 * wide
                x = gone - BEYOND if way == "east" else SIZE[0] + BEYOND - gone
                step = math.floor(gone / CYCLE * FRAMES) % FRAMES
                things.append(
                    (
                        line + 7,
                        lambda s, x=x, line=line, way=way, step=step, coat=coat: walk(s, (x, line), way, step, coat),
                    )
                )
        if car:
            # One car in the far lane, as fast as the truck comes.
            driven = (0.28 + share) % 1.0 * loop * trucks.SPEED - 2 * BEYOND
            things.append((254, lambda s: police.crowd_car(s, (driven, 240), "east", police.GREY)))
        for _down, draw in sorted(things, key=lambda one: one[0]):
            draw(scene)
        return scene


def scene_still(path, scene, loop):
    made = scene.at(0.4, loop, her=106.0)
    sheets.keep(made.convert("RGB"), path)


def scene_clip(path, scene, loop, ms):
    """She walks by along the front, from beyond one edge of the view to beyond the other, at her own pace.

    To keep the file small the still ground is in twelve of its colors, nothing is on the far side of the street, and
    the fire changes only every second picture, or every third or fourth where the file is still too large.
    """
    scene.ground = scene.ground.convert("RGB").quantize(12, dither=Image.Dither.NONE).convert("RGBA")
    count = round(loop * 1000 / ms)
    first, last = -44.0, SIZE[0] + 14.0

    def frame(n, held):
        her = first + (last - first) * n / count
        made = scene.at(loop * n / count, loop, her=her, people=False, car=False, held=held * ms / 1000.0)
        return made.crop((0, 0, SIZE[0] * ZOOM, CLIP_LOW * ZOOM))

    for held in (2, 3, 4):
        try:
            kit.save_clip(path, [frame(n, held) for n in range(count)], [ms] * count)
        except SystemExit:
            if held == 4:
                raise
        else:
            break
    return {
        "seconds": loop,
        "she walks, pixels a second": round((last - first) / loop, 1),
        "the fire changes every so many ms": held * ms,
    }


def arrival(scene, t, loop, held, hers=True):
    """The street `t` seconds after the truck has stopped, or before it with `t` under 0."""
    things = scene.work.coming(t, loop)
    truck = (TRUCK[0] + max(0.0, -t) * trucks.SPEED, TRUCK[1])
    her = -44.0 + (t - STOPS) * HER_PACE if hers else None
    work = t - scene.work.there["pacing"]  # the one who walks goes on from where he is
    return scene.at(
        work if things is None else t - STOPS,
        loop,
        her=her,
        people=False,
        car=False,
        held=held,
        coming=things,
        truck=truck,
    )


def arrival_clip(path, scene, loop, ms):
    scene.ground = scene.ground.convert("RGB").quantize(12, dither=Image.Dither.NONE).convert("RGBA")
    until = max(scene.work.done, *scene.work.there.values()) + 1.2
    count = math.ceil((until - STOPS) * 1000 / ms)

    def frame(n, held):
        made = arrival(scene, STOPS + n * ms / 1000.0, loop, held * ms / 1000.0)
        return made.crop((0, CLIP_TOP * ZOOM, CLIP_WIDE * ZOOM, CLIP_LOW * ZOOM))

    for held in (2, 3, 4, 6):
        try:
            kit.save_clip(path, [frame(n, held) for n in range(count)], [ms] * (count - 1) + [1500])
        except SystemExit:
            if held == 6:
                raise
        else:
            break
    return {
        "the truck stops after": -STOPS,
        "and then, in seconds": {
            **{f"the {name} one is in his place": round(at, 1) for name, at in scene.work.there.items()},
            "the second one takes the end of the hose": round(scene.work.takes, 1),
            "both have it": round(scene.work.hands, 1),
            "he steps back": round(scene.work.backs, 1),
            "the hose fills": round(scene.work.fills, 1),
            "the water climbs": round(scene.work.climbs, 1),
            "it is at the window": round(scene.work.done, 1),
        },
        "the fire changes every so many ms": held * ms,
    }


def arrival_strip(path, scene, loop):
    """Its steps, at the size on screen."""
    work, size = scene.work, (256, 186)
    steps = (
        (-0.35, "The truck comes"),
        (0.62, "It stands; the first man comes"),
        (work.takes - 0.35, "The second goes round the nose"),
        (work.takes + 0.2, "He takes the end of the hose"),
        (work.lays + 0.3, "He lays it as he walks"),
        (work.hands - 0.25, "Round the nose to the first man"),
        (work.hands + 0.2, "Behind him: both have it"),
        (work.there["second"] + 0.1, "He steps back; the first has it"),
        (work.climbs + 0.15, "It is full, and the water climbs"),
        (work.there["pacing"] + 3.3, "All four are at work"),
    )
    margin, gap, head = 16, 10, 26
    wide, high = size[0] * ZOOM, size[1] * ZOOM
    page = Image.new(
        "RGB", (2 * margin + 2 * wide + gap, 2 * margin + len(steps) // 2 * (high + head + gap) - gap), sheets.PAPER
    )
    pen = ImageDraw.Draw(page)
    for n, (t, words) in enumerate(steps):
        x, y = margin + n % 2 * (wide + gap), margin + n // 2 * (high + head + gap)
        when = f"{abs(t):.1f} s {'before' if t < 0 else 'after'} the stop"
        sheets.writer(17)(pen, (x, y), f"{n + 1}. {words} ({when})")
        made = arrival(scene, t, loop, 0.1)
        page.paste(
            made.crop((20 * ZOOM, 72 * ZOOM, (20 + size[0]) * ZOOM, (72 + size[1]) * ZOOM)).convert("RGB"),
            (x, y + head),
        )
    sheets.keep(page, path)


def hidden(man, truck):
    """How many pixels of each man, his tool and his shadow the truck leaves to be seen, for a truck heading either way:
    where he is put down, with nothing of him drawn below its body; and with the truck alone to cover him, wherever
    behind it that is fewest."""
    size, (x, y) = (192, 160), (96, 96)
    told = {}
    for heading in ("west", "east"):
        cover = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM))
        for wheels in truck.layers(heading):
            made = truck.picture(heading, wheels)
            kit.stand(cover, made, (x, y + truck.line(heading) + truck.empty(heading)), (made.width / 2, made.height))
        open_to_see = cover.getchannel("A").point([255 if a < 250 else 0 for a in range(256)])

        def seen(pose, direction, at, cut, open_to_see=open_to_see):
            alone = Image.new("RGBA", open_to_see.size)
            man.draw(alone, at, pose, direction, 0)
            left = ImageChops.darker(alone.getchannel("A"), open_to_see)
            if cut:
                left.paste(0, (0, (y + UNDERSIDE) * ZOOM, left.width, left.height))
            return sum(left.histogram()[9:]) // ZOOM**2

        for name, (pose, direction) in Arrival.HIDDEN.items():
            dx, dy = LAYOUT["arrival"][name]["way"][0]
            if heading == "east":
                dx, direction = -dx, MIRRORED[direction]
            counts = {
                "cut at its body": seen(pose, direction, (x + dx, y + dy), True),
                "covered by the truck alone": min(
                    seen(pose, direction, (x + dx, y + down), False) for down in range(OUT, 31)
                ),
            }
            told.setdefault(heading, {})[name] = counts
            if counts["cut at its body"]:
                raise SystemExit(f"{name} is seen behind the truck heading {heading} before he comes out: {counts}")
    return told


def way_sheet(path, scene, loop):
    """The ground they take and the way that is left, measured."""
    x, y = TRUCK
    front, curb, body = y - 80, y - 16, 9.0
    (west, line), (east, _line) = LAYOUT["men"]["pacing"]["at"]
    spots = [[(x + v[0], y + v[1])] * 2 for v in (m["at"] for n, m in LAYOUT["men"].items() if n != "pacing")]
    spots.append([(x + west, y + line), (x + east, y + line)])
    free = min(spot[0][1] for spot in spots) - body - front
    over = Image.new("RGBA", scene.ground.size)
    pen = ImageDraw.Draw(over)
    pen.rectangle([0, (front + 2) * ZOOM, over.width, (front + free) * ZOOM], fill=(70, 160, 80, 130))
    for (x0, y0), (x1, y1) in spots:
        pen.rounded_rectangle(
            [(x0 - body) * ZOOM, (y0 - body) * ZOOM, (x1 + body) * ZOOM, (y1 + body) * ZOOM],
            body * ZOOM,
            fill=(40, 60, 170, 130),
        )
    kept = scene.ground
    scene.ground = Image.alpha_composite(kept, over)
    made = scene.at(0.4, loop, people=False, car=False, water=False)
    scene.ground = kept
    shown = made.crop((0, (front - 40) * ZOOM, made.width, (y + 40) * ZOOM)).convert("RGB")
    page = Image.new("RGB", (shown.width, shown.height + 74), sheets.PAPER)
    pen = ImageDraw.Draw(page)
    sheets.writer(19)(pen, (12, 8), f"Green: {free:.0f} pixels of sidewalk stay free along the front. She needs 28.")
    sheets.writer(19)(
        pen, (12, 38), "Blue: the ground each man takes. The long one is where the man with the ax walks."
    )
    page.paste(shown, (0, 74))
    sheets.keep(page, path)
    return {
        "sidewalk from the front to the curb": curb - front,
        "free along the front": free,
        "she needs (twice `Tuning.PLAYER_BODY_RADIUS`)": 28.0,
    }


# --------------------------------------------------------------- the numbers ---


def cost(man, work):
    """The pictures the game would hold, each trimmed to what it covers, with the atlas's pixel of air round it."""
    made = {}
    for pose, views in every_picture(man).items():
        made[pose] = weight([picture for view in views for picture, _anchor in view])
    made |= {
        "the hose on the ground": weight([work.hose]),
        "the flat hose on the ground": weight([work.flat]),
        "the water": weight([*work.water, *work.rising]),
    }
    scene = [man.still(pose, "back_diagonal", frame)[0] for pose in ("lead", "second") for frame in range(PULL)]
    scene += [man.still("ax", "side", frame)[0] for frame in range(FRAMES)]
    scene += [
        man.still("standing", "back")[0],
        man.still("ax_standing", "back_diagonal")[0],
        work.hose,
        *work.water,
    ]
    made["what the scene alone needs"] = weight(scene)
    walks = [("walk", view) for view in ("side", "front_diagonal", "back_diagonal", "back")]
    walks += [("ax", "back_diagonal"), *(("hauling", view) for view in ("side", "back_diagonal", "back"))]
    more = [man.still(pose, view, n)[0] for pose, view in walks for n in range(FRAMES)]
    more += [man.still("stepping_back", "back_diagonal", n)[0] for n in range(work.steps)]
    more += [man.still(pose, "back_diagonal")[0] for pose in ("standing", "lead_flat", "second_flat")]
    parts = {"what the arrival adds": [*more, work.flat, *work.rising]}
    parts |= {"of it the men": more, "of it the flat hose": [work.flat]}
    parts |= {"of it the water climbing": work.rising}
    made["everything"] = {
        name: round(sum(one[name] for one in made.values()) - weight(scene)[name], 1) for name in weight(scene)
    }
    return made | {name: weight(pictures) for name, pictures in parts.items()}


def weight(pictures):
    boxes = [picture.getbbox() for picture in pictures]
    return {
        "pictures": len(boxes),
        "KiB in memory": round(sum((b[2] - b[0] + 2) * (b[3] - b[1] + 2) for b in boxes) * 4 / 1024, 1),
    }


def heights(man):
    made = {}
    for direction, (view, _way) in DIRECTIONS.items():
        box = man.still("standing", view)[0].getchannel("A").point([0] * 128 + [255] * 128).getbbox()
        made[direction] = box[3] - box[1]
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder firefighter.py and water.py wrote to")
    parser.add_argument("--truck", type=Path, required=True, help="the folder a fire_truck.py wrote to")
    parser.add_argument("--town", type=Path, required=True, help="the game's own drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--fire", type=Path, metavar="DIR", help="the newer fire's merged pictures; today's without it")
    parser.add_argument("--fire-script", type=Path, help="the whole.py that places the newer fire")
    parser.add_argument("--only-the-scene", action="store_true", help="the scene's still, clip and way alone")
    parser.add_argument(
        "--only-the-tools", action="store_true", help="the scene, the arrival, and the ax beside the hook"
    )
    options = parser.parse_args()
    if bool(options.fire) != bool(options.fire_script):
        parser.error("--fire and --fire-script go together")
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    man = Firefighter(options.renders)
    work, truck = Work(man), trucks.Modelled(options.truck)
    if options.fire:
        fire = NewFire(script(options.fire_script.resolve(), "fire_whole"), options.fire, options.town)
    else:
        fire = TodaysFire(options.town)
    loop = 4.8
    if options.fire:
        scene_still(out / "scene-todays-fire.png", Scene(work, truck, TodaysFire(options.town)), loop)
    scene_still(out / "scene.png", Scene(work, truck, fire), loop)
    tools_sheet(out / "ax-or-hook.png", man)
    coming = Arrival(man)
    seen = hidden(man, truck)
    arrival_strip(out / "arrival-steps.png", Scene(coming, truck, fire), loop)
    arrived = arrival_clip(out / "arrival.webp", Scene(coming, truck, fire, plain=True), loop, 100)
    arrived |= {"pixels seen of each before he comes out, the truck heading so": seen}
    if options.only_the_tools:
        return
    numbers = {"her way": way_sheet(out / "way.png", Scene(work, truck, fire), loop), "the arrival": arrived}
    numbers["the scene's clip"] = scene_clip(out / "scene.webp", Scene(work, truck, fire, plain=True), loop, 100)
    if not options.only_the_scene:
        standing_sheet(out / "standing.png", man)
        walk_sheet(out / "walk.png", man)
        poses_sheet(out / "poses.png", man)
        apart_sheet(out / "apart.png", man, Others(options.town))
        frames_page(out / "frames.png", man, coming)
        words = "Walking at 80 pixels a second, at the size on screen enlarged twice"
        numbers["the walk's clips"] = {
            "walk-straight.webp": sheets.following(
                out / "walk-straight.webp", [man], sheets.STRAIGHT, "walk", 5, words
            ),
            "walk-diagonal.webp": sheets.following(out / "walk-diagonal.webp", [man], sheets.ASLANT, "walk", 6, words),
        }
        numbers |= {
            "he is so many pixels high": heights(man),
            "the pictures in the game": cost(man, coming),
            "gaps between the pieces of the hose, px": [round(v, 1) for v in work.joints],
            "the widest gap while it is laid and handed over, px": round(coming.open, 1),
        }
        (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n")
    print(json.dumps(numbers, indent=1))


if __name__ == "__main__":
    main()
