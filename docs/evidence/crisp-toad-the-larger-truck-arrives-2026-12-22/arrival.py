"""The fire truck drives up to the burning building and its firefighters go to work, over pictures of the running game.

    uv run python arrival.py --street DIR --men DIR --out DIR [--still SECONDS]... [--sheet] [--clip NAME]...

Run from the repository root. `--street` holds the pictures `f<number>.png` that the game wrote of the street
(README, "Making it again"), 30 a second, two pixels of the screen to one of the game; the house, its fire, the
street, the two passers-by and the mother on the far sidewalk are in them. `--men` holds what `render.py` wrote, and
gets the water, by the firefighters' own `water.py`. The truck is that of
`brisk-toad-a-larger-fire-truck-2026-12-21`: `models-driven/`, with two men in front, until the driver is out, and
`models/` then.

`layout.json` says where everybody stands and which way he comes. Everything is laid by the ground it stands on:
what stands lower on the screen is in front. Where the street's own people reach over the road they are in front of
what is laid on it.

**A walking foot stays where it is put.** A cycle of two steps covers the 38 pixels the model's own legs cover, in
32 pictures, and a man is drawn where on his way the picture that shows belongs, as the crowd is in the game. The
truck's wheels go on by a picture for every 5.24 pixels, a third of the way from one spoke to the next on its rim,
so they roll and never slide.

`--still` writes the street at a moment, in seconds from the clip's start, with a scale from the truck's middle;
`--sheet` writes `steps.png`, twelve moments at the size on screen; `--clip` writes one clip. Without any of them
all the clips are written.
"""

import argparse
import functools
import itertools
import json
import math
import sys
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageSequence

HERE = Path(__file__).resolve().parent
TRUCK = HERE.parent / "brisk-toad-a-larger-fire-truck-2026-12-21"
LAYOUT = json.loads((HERE / "layout.json").read_text(encoding="utf-8"))
FPS, ZOOM = 30, 2
FIRST = 20  # the street's first picture that is used, after its scene has settled
MIDDLE = (320, 229)  # where in the street's pictures the parked truck's middle is, in pixels of the game
VIEW = (95, 30, 555, 350)  # what the clip shows of them
SHADOW = 0.22  # `Palette.SHADOW`

SPEED, BRAKES = 190.0, 1.3  # how fast the truck comes (the catalogue's row), and for how many seconds it slows
STOPS = 2.5  # when it stands, in seconds from the clip's start
SPOKE = 2.0 * math.pi * 12.5 / 5 / 3  # its wheel is 25 across with five spokes, in three pictures
BOB = 64.0  # `WheelBob.WAVELENGTH`
NEAR_SIDE = 18.0  # its ground reaches so far south of its middle
WALK, CYCLE, PICTURES = 80.0, 38.0, 32
LOOKS, TAKES, BOTH, STEP = (
    0.25,
    0.5,
    0.4,
    0.045,
)  # the driver before he sets off, at the panel, with the first man, a step back
SECONDS = 11.3
MOMENTS = (1.6, 3.1, 3.4, 3.9, 4.6, 5.3, 5.9, 6.3, 6.9, 7.6, 8.3, 10.6)
GROUND = 26  # how many of the street's own colors a clip keeps as they are
# From when to when, the part of the street's pictures it shows, how much larger than on the screen, and its colors.
# The whole arrival is two files, cut where the driver stands at the pump panel, since one would be too large here.
CLIPS = {
    "arrives-1": (0.0, 4.7, VIEW, 1, 112),
    "arrives-2": (4.7, SECONDS, VIEW, 1, 112),
    "arrives-close": (2.9, 9.4, (158, 145, 348, 263), 3, 128),
}
VIEWS = {
    "east": ("side", False),
    "south-east": ("front_diagonal", False),
    "south": ("front", False),
    "south-west": ("front_diagonal", True),
    "west": ("side", True),
    "north-west": ("back_diagonal", True),
    "north": ("back", False),
    "north-east": ("back_diagonal", False),
}
COMPASS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")


@dataclass(frozen=True)
class Laid:
    """A picture on the ground: how far down it stands, and where its corner is, from the truck's middle."""

    down: float
    picture: Image.Image
    x: float
    y: float
    dark: bool = False  # a shadow: its alpha is how much of the pixel it covers


def opened(path: Path) -> Image.Image:
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def long(way: list[list[float]]) -> float:
    return sum(math.dist(a, b) for a, b in itertools.pairwise(way))


def walked(way: list[list[float]], gone: float) -> tuple[tuple[float, float], str]:
    """Where he is on his way, and which of the eight directions he goes in there."""
    left = gone
    for a, b in itertools.pairwise(way):
        part = math.dist(a, b)
        if left <= part or b == way[-1]:
            share = min(1.0, left / part)
            turn = round(math.atan2(b[1] - a[1], b[0] - a[0]) / (math.pi / 4)) % 8
            return (a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share), COMPASS[turn]
        left -= part
    raise ValueError("a way has two places at least")


def water(folder: Path) -> None:
    """Draws the water with the firefighters' own `water.py`, which reads this folder's `layout.json`."""
    source = HERE.parent / "burning-building-firefighters-2026-12-14" / "water.py"
    given, sys.argv = sys.argv, [source.name, "--renders", str(folder)]
    exec(
        compile(source.read_text(encoding="utf-8"), str(source), "exec"),
        {"__name__": "__main__", "__file__": str(HERE / source.name)},
    )
    sys.argv = given


class Men:
    """The firefighters' pictures, a western one the eastern one mirrored, and the shadow of each."""

    def __init__(self, folder: Path) -> None:
        self.folder = folder
        self.report = json.loads((folder / "report.json").read_text(encoding="utf-8"))
        self.shadows = json.loads((folder / "shadows.json").read_text(encoding="utf-8"))

    @functools.cache  # noqa: B019  # one object for the whole run
    def picture(self, pose: str, direction: str, frame: int) -> tuple[Image.Image, tuple[int, int]]:
        view, mirrored = VIEWS[direction]
        made = opened(self.folder / f"{pose}_{view}_{frame}.png")
        x, y = self.report["anchor"][pose][view]
        if mirrored:
            return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (made.width - x, y)
        return made, (x, y)

    @functools.cache  # noqa: B019
    def shadow(self, pose: str, direction: str, frame: int) -> tuple[Image.Image, tuple[int, int]]:
        view, mirrored = VIEWS[direction]
        name = f"{pose}_{view}{'_west' if mirrored else ''}"
        return opened(self.folder / "shadows" / f"{name}_{frame}.png"), tuple(self.shadows[name]["anchor"])

    def spot(self, pose: str, direction: str, which: str, frame: int = 0) -> tuple[float, float]:
        """Where from his feet a piece of the hose that he holds ends."""
        view, mirrored = VIEWS[direction]
        told = self.report["spots"][pose][view][which]
        x, y = told[frame] if isinstance(told[0], list) else told
        return (-x if mirrored else x), y


class Truck:
    """The truck heading west, whole with its men in front or empty, by the ground under its middle."""

    def __init__(self) -> None:
        self.empty, self.manned = TRUCK / "models/1.00/fire_truck", TRUCK / "models-driven/1.00/fire_truck"
        self.report = json.loads((self.empty / "report.json").read_text(encoding="utf-8"))["shadow"]

    @functools.cache  # noqa: B019
    def part(self, manned: bool, name: str) -> Image.Image:
        return opened((self.manned if manned else self.empty) / f"{name}.png")

    def laid(self, away: float, manned: bool) -> list[Laid]:
        """`away` is how far it still has to drive."""
        step = math.floor(-away / SPOKE + 1e-9) % 3
        wheels = self.part(False, "fire_truck_west_wheels" + (f"_{step}" if step else ""))
        body = self.part(manned, "fire_truck_west_body")
        lift = 0.5 * round(math.sin(away * math.tau / BOB) + 1.0) if away > 0.0 else 0.0
        foot = self.report["middle"]["west"]
        across, up = self.report["anchor"]
        corner = (away - body.width / 2, foot - body.height)
        return [
            Laid(NEAR_SIDE - 1.0, self.part(False, "shadow/fire_truck_west"), away - across, foot - up, True),
            Laid(NEAR_SIDE, body, corner[0], corner[1] - lift),
            Laid(NEAR_SIDE, wheels, *corner),
        ]


class Arrival:
    """Who is where `t` seconds after the truck has stopped."""

    def __init__(self, men: Men) -> None:
        self.men = men
        self.full, self.flat = opened(men.folder / "hose_lying.png"), opened(men.folder / "hose_flat.png")
        ground = men.report["hose on the ground"]
        self.hose_at = ground["anchor"]
        self.line = [tuple(spot) for spot in ground["line"][::-1]]  # from the truck on
        told = json.loads((men.folder / "water.json").read_text(encoding="utf-8"))
        self.water_from, self.water_at = told["from"], told["anchor"]
        self.water = [opened(path) for path in sorted(men.folder.glob("water_[0-9].png"))]
        self.rising = [opened(path) for path in sorted(men.folder.glob("water_rising_[0-9].png"))]
        ways, places = LAYOUT["arrival"], LAYOUT["men"]
        self.sets_off = ways["second"]["after"] + LOOKS
        self.takes = self.sets_off + long(ways["second"]["way"]) / WALK
        self.lays = self.takes + TAKES
        self.hands = self.lays + long(ways["lays"]["way"]) / WALK
        self.backs = self.hands + BOTH
        self.steps = len(men.report["spots"]["stepping_back"]["back_diagonal"]["hose ahead"])
        self.stands = self.backs + self.steps * STEP
        self.fills = self.stands + 0.25
        self.held = self.fills + 0.5  # the water is at the men
        self.climbs = self.held + 0.15
        self.done = self.climbs + 0.1 * len(self.rising)
        self.there = {
            name: ways[name]["after"] + long(ways[name]["way"]) / WALK for name in ("lead", "standing", "pacing")
        }
        # The first man's end of the hose, which the second one's piece ends at while both have it and as he steps back.
        x, y = places["lead"]["at"]
        dx, dy = men.spot("lead_flat", "north-west", "hose behind")
        self.joint = (x + dx, y + dy)
        # How far along the hose its laid part has come when he has walked so many quarter pixels.
        self.laid, self.open, so_far = [], [], 0
        way = ways["lays"]["way"]
        for n in range(math.ceil(long(way) * 4) + 1):
            at, direction = walked(way, n / 4)
            so_far = self.nearest(self.trails(at, "hauling", direction), so_far)
            self.laid.append(so_far)
            self.open.append(math.dist(self.line[so_far], self.trails(at, "hauling", direction)))

    def trails(self, at: tuple[float, float], pose: str, direction: str) -> tuple[float, float]:
        dx, dy = self.men.spot(pose, direction, "hose behind")
        return at[0] + dx, at[1] + dy

    def nearest(self, spot: tuple[float, float], first: int = 0) -> int:
        near = range(first, min(len(self.line), first + 40) if first else len(self.line))
        return min(near, key=lambda n: math.dist(self.line[n], spot))

    @staticmethod
    def step(way: list[list[float]], seconds: float) -> tuple[tuple[float, float], str, int]:
        """Where he is drawn on his way, which direction, and the picture of the walk that belongs there."""
        picture = math.floor(seconds * WALK / CYCLE * PICTURES)
        at, direction = walked(way, picture * CYCLE / PICTURES)
        # The mirror swaps his legs, so a mirrored picture is the one half a cycle on: he changes no legs in turning.
        return at, direction, (picture + (PICTURES // 2 if VIEWS[direction][1] else 0)) % PICTURES

    def man(self, name: str, t: float) -> tuple[tuple[float, float], str, str, int] | None:
        """Where he is, his pose, the direction he looks in and which picture."""
        told, place = LAYOUT["arrival"][name], LAYOUT["men"][name]
        if t < told["after"]:
            return None
        if name == "second":
            return self.second(t)
        if t < self.there[name]:
            at, direction, frame = self.step(told["way"], t - told["after"])
            return at, "ax" if name == "pacing" else "walk", direction, frame
        if name == "pacing":
            return self.pacing(t - self.there[name])
        x, y = place["at"]
        if name == "lead":
            if t < self.hands:
                return (x, y), "standing", place["facing"], 0
            if t < self.held:
                return (x, y), "lead_flat", place["facing"], 0
            return (x, y), "lead", place["facing"], self.pull(t)
        return (x, y), place["pose"], place["facing"], 0

    @staticmethod
    def pull(t: float) -> int:
        return math.floor(t / 0.25) % 4

    def pacing(self, t: float) -> tuple[tuple[float, float], str, str, int]:
        """Along the curb and back, and at each end he stands with his eyes on the fire."""
        west, east = LAYOUT["men"]["pacing"]["at"]
        goes = math.dist(west, east) / WALK
        turn, rest = divmod(t, goes + 1.3)
        way = [west, east] if turn % 2 == 0 else [east, west]
        if rest < goes:
            at, direction, frame = self.step(way, rest)
            return at, "ax", direction, frame
        return tuple(way[1]), "ax_standing", "north-west", 0

    def second(self, t: float) -> tuple[tuple[float, float], str, str, int]:
        told, lays = LAYOUT["arrival"]["second"]["way"], LAYOUT["arrival"]["lays"]["way"]
        if t < self.sets_off:
            return tuple(told[0]), "standing", "south", 0
        if t < self.takes:
            at, direction, frame = self.step(told, t - self.sets_off)
            return at, "walk", direction, frame
        if t < self.lays:
            return tuple(lays[0]), "standing", "north", 0
        if t < self.hands:
            at, direction, frame = self.step(lays, t - self.lays)
            return at, "hauling", direction, frame
        if t < self.stands:
            n = 0 if t < self.backs else min(self.steps - 1, math.floor((t - self.backs) / STEP + 1e-6))
            dx, dy = self.men.spot("stepping_back", "north-west", "hose ahead", n)
            return (self.joint[0] - dx, self.joint[1] - dy), "stepping_back", "north-west", n
        place = tuple(LAYOUT["men"]["second"]["at"])
        if t < self.held:
            return place, "second_flat", "north-west", 0
        return place, "second", "north-west", self.pull(t)

    def uncovered(self, last: int, picture: Image.Image, down: float) -> list[Laid]:
        """The hose on the ground from the panel to the `last` place of its line: every pixel of it whose nearest place
        on the line is no later."""
        whole = self.shares(picture)
        mask = whole.point(lambda share: 255 if share <= round(last / (len(self.line) - 1) * 254) else 0)
        made = picture.copy()
        made.putalpha(ImageChops.multiply(picture.getchannel("A"), mask))
        across, up = self.hose_at
        return [Laid(down, made, -across, -up)]

    @functools.cache  # noqa: B019
    def _shares(self, size: tuple[int, int]) -> Image.Image:
        across, up = self.hose_at
        made = Image.new("L", size)
        for y in range(size[1]):
            for x in range(size[0]):
                near = self.nearest((x + 0.5 - across, y + 0.5 - up))
                made.putpixel((x, y), round(near / (len(self.line) - 1) * 254))
        return made

    def shares(self, picture: Image.Image) -> Image.Image:
        return self._shares(picture.size)

    def things(self, t: float) -> list[Laid]:
        made: list[Laid] = []
        for name in ("lead", "second", "standing", "pacing"):
            told = self.man(name, t)
            if told is None:
                continue
            (x, y), pose, direction, frame = told
            shadow, (sx, sy) = self.men.shadow(pose, direction, frame)
            made.append(Laid(y - 0.5, shadow, x - sx, y - sy, True))
            picture, (ax, ay) = self.men.picture(pose, direction, frame)
            made.append(Laid(y, picture, x - ax, y - ay))
        end = len(self.line) - 1
        on_the_road = NEAR_SIDE + 0.5  # over the truck and its shadow, under whoever walks on that side
        if self.lays <= t < self.held:
            if t < self.hands:
                gone = math.floor((t - self.lays) * WALK / CYCLE * PICTURES) * CYCLE / PICTURES
                last = self.laid[min(len(self.laid) - 1, round(gone * 4))]
            else:
                at, pose, direction, _frame = self.second(t)
                last = self.nearest(self.trails(at, pose, direction))
            made += self.uncovered(last, self.flat, on_the_road)
        if t >= self.fills:
            share = min(1.0, (t - self.fills) / (self.held - self.fills))
            # The full one ends at the second man's hands, the flat one's line goes on to the first.
            reach = self.nearest(tuple(LAYOUT["hose"]["points"][0][:2])) if t < self.held else end
            made += self.uncovered(round(share * reach), self.full, on_the_road + 0.1)
        if t >= self.climbs:
            n = math.floor((t - self.climbs) / 0.1 + 1e-6)
            shown = self.rising[n] if n < len(self.rising) else self.water[(n - len(self.rising)) % len(self.water)]
            x, y = self.water_from[0] - self.water_at[0], self.water_from[1] - self.water_at[1]
            made.append(Laid(LAYOUT["men"]["lead"]["at"][1] + 0.5, shown, x, y))
        return made


class Street:
    """The game's own pictures of the street, and what in them stands in front of the road."""

    def __init__(self, folder: Path) -> None:
        self.folder = folder
        # The far half of the road and the far sidewalk with nobody on them: the middle one of many pictures.
        low = (0, (MIDDLE[1] - 10) * ZOOM)
        some = [self.whole(n).crop((*low, 1280, 720)) for n in range(FIRST, FIRST + round(SECONDS * FPS), 24)]
        bands = [sorted(values)[len(values) // 2] for values in zip(*(one.tobytes() for one in some), strict=True)]
        self.empty, self.low = Image.frombytes("RGB", some[0].size, bytes(bands)), low

    @functools.lru_cache(maxsize=4)  # noqa: B019
    def whole(self, number: int) -> Image.Image:
        with Image.open(self.folder / f"f{number:08d}.png") as picture:
            return picture.convert("RGB")

    def at(self, t: float) -> tuple[Image.Image, Image.Image]:
        """The street at this moment and, on it, those who walk or stand in front of the road."""
        made = self.whole(FIRST + math.floor(t * FPS + 1e-6))
        crop = made.crop((*self.low, made.width, made.height))
        off = ImageChops.difference(crop, self.empty).convert("L").point(lambda v: 255 if v > 6 else 0)
        mask = Image.new("L", made.size)
        mask.paste(off, self.low)
        return made, mask


class Scene:
    def __init__(self, street: Path, men: Path) -> None:
        self.street, self.truck, self.arrival = Street(street), Truck(), Arrival(Men(men))
        self.her: Image.Image | None = None

    @staticmethod
    def away(t: float) -> float:
        """How far the truck still has to drive: at its pace, then slower and slower until it stands."""
        left = STOPS - t
        if left <= 0.0:
            return 0.0
        if left < BRAKES:
            return SPEED / BRAKES * left * left / 2.0
        return SPEED * BRAKES / 2.0 + SPEED * (left - BRAKES)

    def drawn(self, t: float) -> Image.Image:
        ground, before = self.street.at(t)
        scene, since = ground.convert("RGBA"), t - STOPS
        things = self.truck.laid(self.away(t), since < LAYOUT["arrival"]["second"]["after"])
        if since >= 0.0:
            things += self.arrival.things(since)
        # Every shadow lies on the ground, under whatever stands on it.
        for thing in sorted(things, key=lambda one: (not one.dark, one.down)):
            x, y = (round((at + from_) * ZOOM) for at, from_ in ((thing.x, MIDDLE[0]), (thing.y, MIDDLE[1])))
            picture = thing.picture.resize(
                (thing.picture.width * ZOOM, thing.picture.height * ZOOM), Image.Resampling.NEAREST
            )
            if thing.dark:
                cover = picture.getchannel("A").point([round(v * SHADOW) for v in range(256)])
                picture = Image.new("RGBA", picture.size)
                picture.putalpha(cover)
            layer = Image.new("RGBA", scene.size)
            layer.paste(picture, (x, y))
            scene.alpha_composite(layer)
        made = scene.convert("RGB")
        made.paste(ground, (0, 0), before)
        return made


def cut(picture: Image.Image, view: tuple[int, int, int, int]) -> Image.Image:
    return picture.crop(tuple(v * ZOOM for v in view))


def own_colors(men: Path) -> list[tuple[int, int, int]]:
    """The colors a palette must hold as they are, which a count of the whole street would lose: the most used of
    the men, the truck, the hose, the water and the flames, none beside one that is nearly the same."""
    truck = TRUCK / "models-driven/1.00/fire_truck/fire_truck_west.png"
    fire = Path("art/illustrated/burning-building")
    kept: list[tuple[int, int, int]] = []
    for paths, most in (
        ([men / "walk_side_0.png", men / "standing_back_diagonal_0.png", men / "standing_front_0.png"], 9),
        ([men / "ax_side_0.png", men / "hose_lying.png", men / "hose_flat.png"], 12),
        ([truck], 16),
        ([men / "water_0.png"], 4),
        ([fire / "window_a_0.png", fire / "window_b_3.png"], 7),
    ):
        counted: dict[tuple[int, ...], int] = {}
        for path in paths:
            for count, color in opened(path).getcolors(1 << 20) or []:
                if isinstance(color, tuple) and color[3] == 255:
                    counted[color[:3]] = counted.get(color[:3], 0) + count
        found = 0
        for color in sorted(counted, key=lambda one: -counted[one]):
            if found < most and all(math.dist(color, other) > 16 for other in kept):
                kept.append((color[0], color[1], color[2]))
                found += 1
    return kept


def keep(frames: list[Image.Image], path: Path, colors: int, own: list[tuple[int, int, int]]) -> None:
    """Writes a clip without loss in few colors, `own` among them, reads it back and compares."""
    counted: dict[tuple[int, int, int], int] = {}
    for frame in frames[:: max(1, len(frames) // 24)]:
        for count, color in frame.getcolors(1 << 24) or []:
            counted[color] = counted.get(color, 0) + count
    # The street's most used colors stay as they are too: a shade of asphalt that moves shows all over the road.
    own = list(own)
    for color in sorted(counted, key=lambda one: -counted[one])[:GROUND]:
        if all(math.dist(color, other) > 2 for other in own):
            own.append(color)
    counted = {color: count for color, count in counted.items() if min(math.dist(color, other) for other in own) > 8}
    row = []
    for color, count in sorted(counted.items(), key=lambda one: -one[1]):
        row += [color] * max(1, round(count**0.4))
    page = Image.new("RGB", (256, len(row) // 256))
    page.putdata(row[: page.width * page.height])
    palette = page.quantize(colors - len(own), dither=Image.Dither.NONE, kmeans=8)
    flat = [v for color in own for v in color] + (palette.getpalette() or [])[: (colors - len(own)) * 3]
    held = Image.new("P", (1, 1))
    held.putpalette(flat + flat[:3] * (256 - len(flat) // 3))
    shown = [frame.quantize(palette=held, dither=Image.Dither.NONE).convert("RGB") for frame in frames]
    times = [34 if n % 3 == 0 else 33 for n in range(len(shown))]
    shown[0].save(
        path,
        save_all=True,
        append_images=shown[1:],
        duration=times,
        loop=0,
        lossless=True,
        quality=75,
        method=4,
        minimize_size=True,
    )
    far = max(
        high
        for one, true in zip(shown, frames, strict=True)
        for _low, high in ImageChops.difference(one, true).getextrema()
    )
    # Pictures that are the same are one in the file, shown for longer.
    at = 0
    with Image.open(path) as back:
        for one in ImageSequence.Iterator(back):
            read, first = one.convert("RGB").tobytes(), at
            while at < len(shown) and shown[at].tobytes() == read:
                at += 1
            if at == first:
                raise SystemExit(f"{path.name}: picture {at} is not read back as it was written")
    if at != len(shown):
        raise SystemExit(f"{path.name}: {len(shown) - at} pictures are not in it")
    print(
        f"{path.name}: {path.stat().st_size / 1e6:.3f} MB, {len(shown)} pictures, {sum(times) / 1000:.1f} s, "
        f"{shown[0].size}, {colors} colors, a color moved by {far} of 255 at most"
    )


def steps_sheet(scene: Scene, path: Path) -> None:
    """Twelve moments of the arrival at the size on screen, each with its second."""
    view = tuple(a + b for a, b in zip((-205, -106, 180, 40), (*MIDDLE, *MIDDLE), strict=True))
    wide, high = (view[2] - view[0]) * ZOOM, (view[3] - view[1]) * ZOOM
    page = Image.new("RGB", (2 * wide + 6, 6 * (high + 6) - 6), "white")
    pen, font = ImageDraw.Draw(page), ImageFont.load_default(20)
    for n, t in enumerate(MOMENTS):
        x, y = n % 2 * (wide + 6), n // 2 * (high + 6)
        page.paste(cut(scene.drawn(t), view), (x, y))
        pen.text((x + 8, y + high - 30), f"{t - STOPS:+.1f} s", fill="white", font=font)
    page.save(path, optimize=True)


def ruled(picture: Image.Image, view: tuple[int, int, int, int], times: int) -> Image.Image:
    """A part of the scene enlarged in hard pixels, with a scale from the truck's middle."""
    made = picture.crop(tuple(v * ZOOM for v in view)).resize(
        ((view[2] - view[0]) * times, (view[3] - view[1]) * times), Image.Resampling.NEAREST
    )
    pen = ImageDraw.Draw(made)
    for x in range(-300, 301, 10):
        at = (x + MIDDLE[0] - view[0]) * times
        if 0 <= at < made.width:
            pen.line((at, 0, at, 12 if x % 50 else 24), fill="white")
            if x % 50 == 0:
                pen.text((at + 3, 10), str(x), fill="white")
    return made


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--street", type=Path, required=True, help="the folder of the game's pictures of the street")
    parser.add_argument("--men", type=Path, required=True, help="the folder render.py and water.py wrote to")
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--still", type=float, action="append", help="a moment, in seconds from the clip's start")
    parser.add_argument("--around", type=float, nargs=4, help="the part a still shows, from the truck's middle")
    parser.add_argument("--clip", action="append", choices=tuple(CLIPS), help="one clip (all)")
    parser.add_argument("--sheet", action="store_true", help="write steps.png")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    water(options.men)
    scene = Scene(options.street, options.men)
    work = scene.arrival
    told = {name: round(at + STOPS, 2) for name, at in vars(work).items() if isinstance(at, float)}
    told |= {f"{name} is there": round(at + STOPS, 2) for name, at in work.there.items()}
    print(json.dumps(told), "the hose is open by at most", round(max(work.open), 1), "px behind the man who lays it")
    if options.still:
        view = VIEW
        if options.around:
            w, n, e, s = (round(v) for v in options.around)
            view = (w + MIDDLE[0], n + MIDDLE[1], e + MIDDLE[0], s + MIDDLE[1])
        for t in options.still:
            ruled(scene.drawn(t), view, 3).save(options.out / f"still-{t:05.2f}.png")
    if options.sheet:
        steps_sheet(scene, options.out / "steps.png")
    if options.still or options.sheet:
        return
    for name, (first, last, view, times, colors) in CLIPS.items():
        if options.clip and name not in options.clip:
            continue
        frames = []
        for n in range(round(first * FPS), round(last * FPS)):
            shown = cut(scene.drawn(n / FPS), view)
            size = (shown.width * times, shown.height * times)
            frames.append(shown.resize(size, Image.Resampling.NEAREST))
        keep(frames, options.out / f"{name}.webp", colors, own_colors(options.men))


if __name__ == "__main__":
    main()
