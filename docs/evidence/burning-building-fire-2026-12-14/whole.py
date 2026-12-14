"""The second pass: the burning building as the player asked for it, put together, counted and checked.

    uv run --with numpy==2.3.5 python whole.py --town DIR --drawn DIR --simulated DIR --parts DIR --rooms DIR \\
        --truck DIR --out DIR

Run from the repository root. The scenes are those of `compose.py`, whose folders these are but for `--parts`, the
drawings of `parts.py`, and `--rooms`, what `rooms.py` made. The flames and the fire on the roof are way B's pictures
as they were.

The checks stop the run when one fails. They look at the fire on a wall of one flat color, so that what is measured is
the light, the soot or the smoke and not the bricks, in every picture of the clip: no step between two pixels beside each
other at the edge of a tile or a floor may be larger than the largest inside one. The first pass's light is measured the
same way and has to fail. In the clip as it is shown, every opening, the fire on the roof and every column of smoke
has to change. `numbers-2.json` has what was found.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent


def script(name):
    spec = importlib.util.spec_from_file_location(name, HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


compose, parts = script("compose"), script("parts")
drawn, kit, police, van, engine = compose.drawn, compose.kit, compose.police, compose.van, compose.engine
Front, TILE, ZOOM, TICK, FRAMES = compose.Front, compose.TILE, compose.ZOOM, compose.TICK, compose.FRAMES
picture = compose.picture
# How strong the light of a window is in the eight pictures of its loop: the fire in front of it, and the room alone.
FLICKER = (1.0, 0.94, 0.85, 0.89, 0.8, 0.86, 0.95, 0.91)
OPEN, ALIGHT = 1.0, 0.6
DOOR_SMOKE = ((56, 60), (21, 52))
FLAT = "#7a6248"


@functools.cache
def dimmed(folder, name, strength, box):
    """The light at a strength, and only the part of it that is in `box`."""
    made = picture(folder, name).crop(box)
    made.putalpha(made.getchannel("A").point(lambda v: round(v * strength)))
    return made


class Settled(compose.New):
    """Way B with the light made anew, the rooms alight behind every flame, and an entrance or shops that burn."""

    def __init__(self, simulated, shared, pieces, rooms, light="narrow", entrance=True):
        super().__init__("B", simulated, shared)
        self.pieces, self.rooms, self.light, self.entrance = pieces, rooms, light, entrance

    def kind(self, front, col, row):
        """As before, but with no big flame in the last column, where the wind would carry it past the wall."""
        kind = super().kind(front, col, row)
        return "flame_c" if kind and col == front.cols - 1 else kind

    def plumes(self, front):
        wide = front.cols * TILE
        count = max(1, round(wide / 80))
        first, last = front.west + min(40, wide / 2), front.west + wide - min(68, wide / 2)
        return [first + (last - first) * (n / (count - 1) if count > 1 else 0.5) for n in range(count)]

    @staticmethod
    def frame(step, col, row):
        """Which picture of its loop a window is at, its room and its light: eight windows side by side have eight."""
        return (step + 5 * col + 3 * row) % FRAMES

    def openings(self, front):
        """What burns on the ground floor: the picture's name and its top left corner."""
        if not self.entrance:
            return []
        if front.shops:
            return [("shop", (front.cell(2 * n, 0)[0], front.foot - 36)) for n in range(front.cols // 2)]
        return [("door", (front.cell(front.door, 0)[0], front.foot - 36))] if front.door is not None else []

    def lights(self, front, step):
        """Each light as its picture, where it is put and how strong it is now, cut off where the wall ends."""
        reach = parts.LIGHTS[self.light]
        wide, high = (round(2 * one) for one in reach)
        lit = [
            (*front.window(col, row), self.frame(step, col, row), bool(self.kind(front, col, row)))
            for col, row in front.windows()
        ]
        for x, y, frame, out in lit:
            west, top = x + parts.MIDDLE[0] - reach[0], y + parts.MIDDLE[1] - reach[1]
            cut = (
                max(0, front.west - west),
                max(0, front.head() - top),
                min(wide, front.west + front.cols * TILE - west),
                min(high, front.foot - top),
            )
            strength = (OPEN if out else ALIGHT) * FLICKER[frame]
            yield dimmed(self.pieces, f"light_{self.light}", strength, cut), (west + cut[0], top + cut[1])

    def columns(self, front, burns):
        feet = [(x, front.head() + 4) for x in self.plumes(front)]
        for x, y in burns:
            feet[min(range(len(feet)), key=lambda n: abs(feet[n][0] - x))] = (x, y)
        return feet

    def burns(self, front):
        middle = front.west + front.cols * TILE / 2
        return [(middle + across, front.head() - up) for across, up in front.spots]

    def draw(self, scene, front, at, only=("light", "rooms", "smoke", "fire")):
        """The fire `at` seconds after it was lit, or only some of it. The number of pictures drawn is handed back."""
        step, drawn_now = math.floor(at * 1000 / TICK + 0.5), 0

        def put(part, made, at, anchor=(0, 0)):
            nonlocal drawn_now
            if part in only:
                kit.stand(scene, made, at, anchor)
                drawn_now += 1

        for made, at_wall in self.lights(front, step):
            put("light", made, at_wall)
        up = parts.ROOMS["window"][1]
        for col, row in front.windows():
            made = picture(self.rooms, f"{front.style}_{self.frame(step, col, row)}")
            put("rooms", made, front.window(col, row), (0, up))
        ground = self.openings(front)
        for n, (name, at_wall) in enumerate(ground):
            put("rooms", picture(self.rooms, f"{name}_{(step + 3 * n) % FRAMES}"), at_wall)
        burns = self.burns(front)
        for n, foot in sorted(enumerate(self.columns(front, burns)), key=lambda one: one[1][1]):
            made = picture(self.rooms, f"smoke_{(step // 2 + 3 * n) % FRAMES}")
            put("smoke", made, foot, drawn.LAYOUT["smoke"][1])
        for n, (name, (x, y)) in enumerate(ground):
            made = picture(self.rooms, f"door_smoke_{(step // 2 + 3 * n) % FRAMES}")
            put("smoke", made, (x + (16 if name == "door" else 46), y + 9), DOOR_SMOKE[1])
        for n, at_roof in enumerate(burns):
            put("fire", picture(self.shared, "roof_patch"), at_roof, (25, 12))
            put(
                "fire",
                picture(self.folder, f"roof_fire_{(step + 5 * n) % FRAMES}"),
                at_roof,
                drawn.LAYOUT["roof_fire"][1],
            )
        sill = compose.SILL + (4 if front.style == "window_tall" else 0)
        for col, row in front.windows():
            kind = self.kind(front, col, row)
            if kind:
                x, y = front.window(col, row)
                frame = (step + 3 * col + 2 * row) % FRAMES
                put("fire", picture(self.folder, f"{kind}_{frame}"), (x + 16, y + sill), drawn.LAYOUT[kind][1])
        return drawn_now


class Merged(Settled):
    """The same fire from the pictures `merged.py` put together: one for a window, strips for the smoke, and one each for
    the fire on the roof and what burns on the ground floor."""

    STRIP, COLUMN, NARROWEST = 160, 80, 48
    # How far up a strip's foot is in its picture, how far it leans for each pixel up, and how far its end fades.
    LEAN, FADE, END = 0.22, 14, 40

    def __init__(self, folder, entrance=True):
        self.merged, self.entrance = folder, entrance
        self.layout = json.loads((folder / "layout.json").read_text(encoding="utf-8"))

    def stretches(self, front, burns):
        """Where the smoke stands along the wall's head, from where to where, and at which column of the strip it begins.

        Beside what burns on the roof, which has its own smoke, stand as many columns as come nearest to the room there
        is, the outer ones cut where they do not fit. Where neither side has room for a narrow one, a column stands at
        the wall's end that is farther from the fire and runs on behind it, so no front burns without smoke over its
        wall."""
        first, last = front.west, front.west + front.cols * TILE - 14
        ends = [first, *(end for x, _y in burns for end in (x - 34, x + 26)), last]
        sides = [(a, b) for a, b in zip(ends[::2], ends[1::2], strict=True) if b - a >= self.NARROWEST]
        if not sides:
            wide = min(self.COLUMN, last - first)
            sides = [(first, first + wide) if 2 * burns[0][0] >= first + last else (last - wide, last)]
        found = []
        for a, b in sides:
            columns = max(1, round((b - a) / self.COLUMN))
            long = min(b - a, columns * self.COLUMN)
            west, cut = (a + b - long) / 2, (columns * self.COLUMN - long) / 2
            # Two columns to a piece, each piece at another picture of the loop, so that no two columns roll in step.
            for k in range(0, columns, 2):
                start = west + (k * self.COLUMN - cut if k else 0)
                end = west + (min(long, (k + 2) * self.COLUMN - cut) if k + 2 < columns else long)
                turn = self.COLUMN * (len(found) % 2) + (0 if k else cut)
                # Where two pieces meet, each runs on until the other is there in full.
                before, after = self.FADE if k else 0, self.FADE if k + 2 < columns else 0
                found.append((start - before, end + after, turn - before))
        return found

    def columns(self, front, burns):
        """Places in the smoke, for the check that it moves."""
        along = [
            (x, front.head() + 4)
            for a, b, _turn in self.stretches(front, burns)
            for x in range(int(a) + 25, int(b) - 20, 80)
        ]
        return along + [(x + 10, y - 24) for x, y in burns]

    def smoke(self, west, east, turn, frame):
        """A stretch of smoke as the game would draw it: cut where the strip begins again and where an end fades out. An
        end fades along the smoke's lean, which a polygon does with a color at each corner."""
        (_wide, high), (_x, foot) = self.layout["smoke"]
        made, over = picture(self.merged, f"smoke_{frame}"), math.ceil(self.LEAN * foot)
        west, east, turn = round(west), round(east), round(turn)
        cuts = {west, min(west + self.END, east), max(west, east - self.END + over), east + over}
        cuts |= {x for x in range(west - turn - self.STRIP, east + over, self.STRIP) if west < x}
        cuts = sorted(cuts)
        for a, b in zip(cuts[:-1], cuts[1:], strict=True):
            start = (a - west + turn) % self.STRIP
            piece = np.array(made.crop((start, 0, start + b - a, high)), float)
            y, x = np.mgrid[0:high, a:b] + 0.5
            x = x - self.LEAN * (foot - y)
            piece[..., 3] *= np.minimum((x - west) / self.FADE, (east - x) / self.FADE).clip(0, 1)
            yield Image.fromarray(piece.round().astype(np.uint8), "RGBA"), (a, 0), (0, foot)

    def draw(self, scene, front, at, only=("smoke", "roof", "ground", "windows")):
        step, drawn_now = math.floor(at * 1000 / TICK + 0.5), 0

        def put(name, frame, at):
            nonlocal drawn_now
            kit.stand(scene, picture(self.merged, f"{name}_{frame % FRAMES}"), at, self.layout[name][1])
            drawn_now += 1

        burns = self.burns(front)
        if "smoke" in only:
            for n, (west, east, turn) in enumerate(self.stretches(front, burns)):
                for made, (x, _y), foot in self.smoke(west, east, turn, (step // 2 + 3 * n) % FRAMES):
                    kit.stand(scene, made, (x, front.head() + 4), foot)
                    drawn_now += 1
        for n, at_roof in enumerate(burns if "roof" in only else ()):
            put("roof", step + 5 * n, at_roof)
        for n, (name, at_wall) in enumerate(self.openings(front) if "ground" in only else ()):
            put(name, step + 3 * n, at_wall)
        # The upper floors first and the east end first, so that a flame, which leans up and east, is over its neighbors.
        for col, row in sorted(front.windows(), key=lambda one: (-one[1], -one[0])) if "windows" in only else ():
            kind = (self.kind(front, col, row) or "flame_alight").removeprefix("flame_")
            put(f"{front.style}_{kind}", step + 3 * col + 2 * row, front.window(col, row))
        return drawn_now


class Glows(Merged):
    """Only the light that is in the windows' pictures, each with the picture it belongs to."""

    def draw(self, scene, front, at):
        step = math.floor(at * 1000 / TICK + 0.5)
        for col, row in front.windows():
            kind = (self.kind(front, col, row) or "flame_alight").removeprefix("flame_")
            made = picture(self.merged, f"glow_{kind}_{(step + 3 * col + 2 * row) % FRAMES}")
            kit.stand(scene, made, front.window(col, row), (0, 0))


class First(compose.New):
    """The first pass's light alone, to see that the check finds what the player saw."""

    def draw(self, scene, front, at, **_parts):
        step = math.floor(at * 1000 / TICK + 0.5)
        for col, row in front.windows():
            flicker = (0, 1, 0, 2, 1, 2, 0, 1)[(step // 2 + compose.mix(col, row)) % 8]
            kit.stand(scene, picture(self.shared, f"light_{flicker}"), front.window(col, row), (0, 0))


# --------------------------------------------------------------- the checks ---


def on_flat(fire, front, at, **parts_of_it):
    """The fire on a wall of one color, one pixel for each of the game's: as numbers, over the wall alone."""
    size = ((front.west * 2 + front.cols * TILE) * ZOOM, (front.foot + TILE) * ZOOM)
    scene = Image.new("RGBA", size, FLAT)
    fire.draw(scene, front, at, **parts_of_it)
    seen = np.asarray(scene.convert("RGB"), float)[::ZOOM, ::ZOOM]
    return seen[front.head() : front.foot, front.west : front.west + front.cols * TILE]


def seams(fire, front, **parts_of_it):
    """The largest step between two pixels beside each other, in 255ths: at the edges of tiles and floors, and inside."""
    found = {"at a tile's edge": 0.0, "inside a tile": 0.0, "at a floor's edge": 0.0, "inside a floor": 0.0}
    for n in range(2 * FRAMES):
        seen = on_flat(fire, front, n * TICK / 1000, **parts_of_it)
        for axis, name in ((1, "tile"), (0, "floor")):
            step = np.abs(np.diff(seen, axis=axis)).max(axis=2).max(axis=1 - axis)
            # A floor's windows stand two pixels higher over a door, so its picture's edges may be there as well.
            edges = {k for k in range(len(step)) if (k + 1) % TILE in ((0,) if axis else (0, TILE - 2))}
            at = max(step[k] for k in edges)
            inside = max(step[k] for k in range(len(step)) if k not in edges)
            found[f"at a {name}'s edge"] = max(found[f"at a {name}'s edge"], float(at))
            found[f"inside a {name}"] = max(found[f"inside a {name}"], float(inside))
    return found


def whole(found):
    return all(found[f"at a {name}'s edge"] <= found[f"inside a {name}"] for name in ("tile", "floor"))


def joined(fire, cols=22):
    """The largest step between two columns of pixels of the smoke beside each other, at the edges of its pieces and
    elsewhere, along the widest front."""
    at, inside, high = 0.0, 0.0, fire.layout["smoke"][0][1]
    for n in range(FRAMES):
        page, edges = Image.new("RGBA", (cols * TILE + 40, high), FLAT), set()
        for k, (west, east, turn) in enumerate(fire.stretches(Front(0, 200, cols, 4, 4), [])):
            for made, (x, _y), _foot in fire.smoke(west, east, turn, (n + 3 * k) % FRAMES):
                page.alpha_composite(made, (x, 0))
                edges |= {x - 1, x + made.width - 1}
        seen = np.asarray(page.convert("RGB"), float)
        step = np.abs(np.diff(seen, axis=1)).max(axis=2).max(axis=0)
        at = max(at, *(float(step[k]) for k in edges if 0 <= k < len(step)))
        inside = max(inside, *(float(step[k]) for k in range(len(step)) if k not in edges))
    return {"at a piece's edge": at, "inside a piece": inside}


def smoking(fire):
    """For a front of every width, without a fire on the roof and with one at three places: how many pixels of the wall's
    head lie under dark smoke, the roof fire's own not counted, the fewest in any picture of the loop, and how far the
    smoke passes the wall's east end at any strength."""
    fewest, past = {}, {"the smoke over the wall": {}, "the roof fire's own, in the middle": {}}
    for cols in range(2, 23):
        for words, spots in (
            ("no fire on the roof", ()),
            ("west of the middle", ((-cols * 6, 34),)),
            ("in the middle", ((0, 34),)),
            ("east of the middle", ((cols * 6, 34),)),
        ):
            front, east = Front(100, 300, cols, 3, 4, spots=spots), 100 + cols * TILE
            for n in range(0, 2 * FRAMES, 2):
                seen = {}
                for part in ("smoke", "roof"):
                    page = Image.new("RGBA", ((200 + cols * TILE) * ZOOM, 320 * ZOOM))
                    fire.draw(page, front, n * TICK / 1000, only=(part,))
                    seen[part] = np.asarray(page.getchannel("A"))[::ZOOM, ::ZOOM]
                under = int((seen["smoke"][front.head() - 20 : front.head()].max(axis=0) > 180).sum())
                fewest.setdefault(words, {}).setdefault(cols, under)
                fewest[words][cols] = min(fewest[words][cols], under)
                for part, name in zip(seen, past, strict=True):
                    side = np.flatnonzero(seen[part].any(axis=0))
                    if len(side) and (part == "smoke" or words == "in the middle"):
                        past[name][cols] = max(past[name].get(cols, 0), int(side.max()) + 1 - east)
    return {"of the wall's head under smoke, by the front's width in tiles": fewest, "past the east end": past}


def rims(folder, names):
    """The strongest pixel on the rim of these pictures, of 255: one that ends nowhere has none."""
    most = 0
    for name in names:
        alpha = np.asarray(picture(folder, name).getchannel("A"))
        most = max(most, *(int(line.max()) for line in (alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1])))
    return most


def moving(place, fire, front, box, **parts_of_it):
    """How many pixels of each part change from one picture of the clip to the next, the fewest over the clip."""
    count = 2 * FRAMES
    clip = [np.asarray(place.at(fire, n * TICK / 1000, box, **parts_of_it), int)[::ZOOM, ::ZOOM] for n in range(count)]
    changed = [np.abs(clip[n] - clip[(n + 1) % count]).max(axis=2) > 12 for n in range(count)]
    boxes = {}
    for col, row in front.windows():
        x, y = front.window(col, row)
        boxes[f"window {col + 1} of floor {row + 1}"] = (x + 10, y + 8, x + 22, y + 24), 1
    for n, (name, (x, y)) in enumerate(fire.openings(front)):
        for west, top, east, foot in parts.ROOMS[name][2]:
            boxes[f"{name} {n + 1} from {west}"] = (x + west, y + top, x + east, y + foot), 1
    for n, (x, y) in enumerate(fire.burns(front)):
        boxes[f"the roof's fire {n + 1}"] = (x - 12, y - 40, x + 18, y), 1
    for n, (x, y) in enumerate(fire.columns(front, fire.burns(front))):
        boxes[f"smoke {n + 1}"] = (x - 20, y - 70, x + 30, y - 20), 2
    found = {}
    for name, ((west, top, east, foot), every) in boxes.items():
        west, east = max(west, box[0]), min(east, box[2])
        top, foot = max(top, box[1]), min(foot, box[3])
        if east - west < 6 or foot - top < 6:
            continue  # not in the clip
        part = np.s_[int(top - box[1]) : int(foot - box[1]), int(west - box[0]) : int(east - box[0])]
        found[name] = min(sum(int(changed[(n + k) % count][part].sum()) for k in range(every)) for n in range(count))
    return found


# --------------------------------------------------------------- the sheets ---


def turned_to_it(scene, at):
    """Today's mother walking north behind the stroller, as `Stroller._draw()` puts them."""
    hers = kit.Mother()
    for name, up, scale in (("pram_back", 17 * 0.7, 7 / 6), ("mother_back_a", 0.0, 1.0)):
        made = hers.picture(name)
        size = (made.width * scale, made.height * scale)
        kit.stand(scene, made, (at[0], at[1] - up), (size[0] / 2, size[1]), size)


def contrasted(seen, times):
    """A wall's light, enlarged and with its differences drawn out three times over."""
    made = Image.fromarray(np.clip((seen - seen.mean((0, 1))) * 3 + 128, 0, 255).astype(np.uint8))
    return made.resize((made.width * times, made.height * times), compose.HARD)


def openings(path, rooms):
    """The pictures of each opening and of the smoke over an entrance, loop by loop, on brick."""
    rows = [("window", 5), ("window_tall", 5), ("door", 5), ("door_smoke", 3), ("shop", 3)]
    page = Image.new(
        "RGB", (FRAMES * 196 + 12, sum(picture(rooms, f"{n}_0").height * t + 10 for n, t in rows)), "#6f5c49"
    )
    y = 0
    for name, times in rows:
        for n in range(FRAMES):
            made = picture(rooms, f"{name}_{n}")
            shown = made.resize((made.width * times, made.height * times), compose.HARD)
            page.paste(shown, (12 + n * 196, y + 5), shown)
        y += made.height * times + 10
    kit.keep(page, path)


def beside(path, place, fires, box):
    """Two fires side by side for one loop, at the size on screen."""
    frames = []
    for n in range(2 * FRAMES):
        shown = [place.at(fire, n * TICK / 1000, box) for fire in fires]
        page = Image.new("RGB", (shown[0].width * 2 + 8, shown[0].height), kit.PAPER)
        page.paste(shown[0], (0, 0))
        page.paste(shown[1], (shown[0].width + 8, 0))
        frames.append(page)
    kit.save_clip(path, frames, [TICK] * len(frames))


def painted(fire, front):
    """How many pictures one moment takes, their areas added up and the area under them, both in screens."""
    boxes, stand, screen = [], kit.stand, compose.VIEW[0] * compose.VIEW[1]

    def measure(_scene, made, at, anchor, size=None):
        wide, high = size or made.size
        boxes.append((at[0] - anchor[0], at[1] - anchor[1], wide, high))

    kit.stand = measure
    try:
        fire.draw(None, front, 0.0)
    finally:
        kit.stand = stand
    under = np.zeros((front.foot + 200, front.cols * TILE + 400), bool)
    for x, y, wide, high in boxes:
        under[round(y) + 100 : round(y + high) + 100, round(x) + 200 : round(x + wide) + 200] = True
    added = sum(wide * high for _x, _y, wide, high in boxes)
    return {
        "pictures": len(boxes),
        "areas added up": round(added / screen, 2),
        "area covered": round(float(under.sum()) / screen, 2),
    }


def costs(today, apart, merged):
    """What the atlas holds and what one moment paints, with the layers apart and merged."""

    def loop(folder, name):
        return [(folder, f"{name}_{n}") for n in range(FRAMES)]

    layers = {
        "three flames": [one for kind in compose.KINDS.values() for one in loop(apart.folder, kind)],
        "the rooms, plain windows": loop(apart.rooms, "window"),
        "the rooms, tall windows": loop(apart.rooms, "window_tall"),
        "the light": [(apart.pieces, "light_narrow")],
        "the smoke": loop(apart.rooms, "smoke"),
        "the fire on the roof": [*loop(apart.folder, "roof_fire"), (apart.shared, "roof_patch")],
        "if the ground floor burns: the entrance": loop(apart.rooms, "door"),
        "if the ground floor burns: the shopfront": loop(apart.rooms, "shop"),
        "if the ground floor burns: the smoke of both": loop(apart.rooms, "door_smoke"),
    }
    kinds = ("a", "b", "c", "alight")
    one = {
        "plain windows, four kinds": [one for kind in kinds for one in loop(merged.merged, f"window_{kind}")],
        "tall windows, four kinds": [one for kind in kinds for one in loop(merged.merged, f"window_tall_{kind}")],
        "the smoke": loop(merged.merged, "smoke"),
        "the fire on the roof with its smoke": loop(merged.merged, "roof"),
        "if the ground floor burns: the entrance with its smoke": loop(merged.merged, "door"),
        "if the ground floor burns: the shopfront with its smoke": loop(merged.merged, "shop"),
    }
    held = {"apart": compose.in_the_atlas(layers), "merged": compose.in_the_atlas(one)}
    for sets in held.values():
        for words, ground in (("together, the ground floor as today", False), ("together, all of it", True)):
            some = [v for k, v in sets.items() if "together" not in k and (ground or "ground floor" not in k)]
            sets[words] = {k: round(sum(v[k] for v in some), 1) for k in ("pictures", "KiB")}
    fronts = {}
    for cols, wall, shops in ((3, 2, False), (8, 2, False), (8, 3, False), (8, 3, True), (8, 4, False), (22, 4, False)):
        front = Front(0, 200, cols, wall, 4, door=None if shops else 1, shops=shops, spots=((0, 34),))
        fronts[f"{cols} tiles wide, {wall} high{', shops' if shops else ''}"] = {
            "today": painted(today, front),
            "apart": painted(apart, front),
            "merged": painted(merged, front),
        }
    return {
        "on the atlas page, whole canvases": held,
        "one moment of a front with a flame from every window, the roof and the ground floor alight, in screens": fronts,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("town", "the game's buildings and today's fire at 1x"),
        ("drawn", "the pictures of drawn.py at 1x"),
        ("simulated", "way B's pictures"),
        ("parts", "the drawings of parts.py at 1x"),
        ("rooms", "what rooms.py made"),
        ("merged", "what merged.py made"),
        ("truck", "what fire_truck.py wrote"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    options = parser.parse_args()
    out, town, truck = options.out, options.town, engine.Modelled(options.truck)
    out.mkdir(parents=True, exist_ok=True)

    def apart(light="narrow", entrance=True):
        return Settled(options.simulated, options.drawn, options.parts, options.rooms, light, entrance)

    burning, shut = Merged(options.merged), Merged(options.merged, entrance=False)
    first = First("first", options.simulated, options.drawn)
    front = compose.WIDE
    shops = Front(**{**front.__dict__, "door": None, "shops": True})

    # ---- the checks
    flat = Front(west=TILE, foot=5 * TILE, cols=8, wall=4, roof=0, door=4, quiet=front.quiet)
    numbers = {"the largest step beside each other, in 255ths, in every picture of the clip": {}}
    table = next(iter(numbers.values()))
    for words, one, only in (
        ("the light of the first pass", first, {}),
        ("the light, narrow, as it is in the windows' pictures", Glows(options.merged), {}),
        ("the light, wide", apart("wide"), {"only": ("light",)}),
        ("the smoke", burning, {"only": ("smoke",)}),
    ):
        table[words] = seams(one, flat, **only)
        if whole(table[words]) == (one is first):
            raise SystemExit(f"{words}: {table[words]}")
    table["the smoke, where its pieces meet"] = found = joined(burning)
    if found["at a piece's edge"] > found["inside a piece"]:
        raise SystemExit(f"the smoke has a seam: {found}")
    numbers["the smoke on a front of every width, in the game's pixels"] = found = smoking(burning)
    for words, by in found["of the wall's head under smoke, by the front's width in tiles"].items():
        if min(by.values()) < 24:
            raise SystemExit(f"a front burns without smoke over its wall, {words}: {by}")
    numbers["the strongest pixel on a picture's own rim, of 255"] = {
        "the light": rims(options.parts, ["light_narrow", "light_wide"]),
        "the window's soot": rims(options.parts, ["window_back"]),
        "the smoke over an entrance": rims(options.rooms, [f"door_smoke_{n}" for n in range(FRAMES)]),
        "a column of smoke": rims(options.rooms, [f"smoke_{n}" for n in range(FRAMES)]),
    }
    if max(numbers["the strongest pixel on a picture's own rim, of 255"].values()) > 2:
        raise SystemExit(f"a picture ends in an edge: {numbers}")

    size = (compose.VIEW[0], compose.VIEW[1] + 24)
    street = compose.Place(town, truck, front, size, compose.streets, compose.on_the_street)
    market = compose.Place(town, truck, shops, size, compose.streets, compose.on_the_street)
    everywhere, changing = (0, 0, *compose.VIEW), {}
    for words, one in (("a front with a door", front), ("a front of shops", shops)):
        empty = compose.Place(town, truck, one, size, compose.streets, lambda _truck: [])
        changing[words] = moving(empty, burning, one, everywhere)
        rooms = moving(empty, apart(), one, everywhere, only=("rooms",))
        changing[f"{words}, the rooms alone"] = {k: v for k, v in rooms.items() if "smoke" not in k and "roof" not in k}
    for words, found in changing.items():
        if min(found.values()) < 1:
            raise SystemExit(f"something stands still, {words}: {found}")
    numbers["pixels that change from one picture of the clip to the next, the fewest over the clip"] = changing
    numbers |= costs(compose.Today(town), apart(), burning)
    (out / "numbers-2.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")

    # ---- the pictures
    before = compose.New("B", options.simulated, options.drawn)
    kit.keep(street.at(burning, 0.4), out / "screen-2.png")
    wall, whole_wall = (184, 48, 456, 176), ("rooms", "smoke", "fire")
    compose.in_a_row(
        out / "merged.png",
        [
            ("1: every layer drawn apart", street.at(apart(), 0.4, (184, 0, 456, 170))),
            ("2: merged beforehand", street.at(burning, 0.4, (184, 0, 456, 170))),
        ],
        across=2,
    )
    compose.in_a_row(
        out / "light-2.png",
        [
            ("Before", street.at(before, 0.4, wall, light=("wall",), roof=True)),
            ("1: no light on the wall", street.at(apart(entrance=False), 0.4, wall, only=whole_wall)),
            ("2: narrow, gone within a third of a tile", street.at(apart(entrance=False), 0.4, wall)),
            ("3: wide, reaching the next window", street.at(apart("wide", False), 0.4, wall)),
        ],
        across=2,
    )
    compose.in_a_row(
        out / "seam-check.png",
        [(words, contrasted(on_flat(one, flat, 0.4, **only), 2)) for words, one, only in (
            ("The light before", first, {}),
            ("Narrow", Glows(options.merged), {}),
            ("Wide", apart("wide"), {"only": ("light",)}),
        )],
    )  # fmt: skip
    near = (250, 60, 410, 200)
    compose.in_a_row(
        out / "entrance.png",
        [
            ("1: the entrance as it is today", compose.enlarged(street.at(shut, 0.4, near), 4)),
            ("2: the entrance burns", compose.enlarged(street.at(burning, 0.4, near), 4)),
            ("3: the shops burn", compose.enlarged(market.at(burning, 0.4, near), 4)),
        ],
    )

    tall, style = Front(**{**front.__dict__, "style": "window_tall"}), {"light": ("wall",), "roof": True}
    tall_street = compose.Place(town, truck, tall, size, compose.streets, compose.on_the_street)
    compose.in_a_row(
        out / "tall-windows.png",
        [
            ("Before: the pale sills stay", compose.enlarged(tall_street.at(before, 0.4, near, **style), 4)),
            ("Now: a tall window of its own", compose.enlarged(tall_street.at(shut, 0.4, near), 4)),
        ],
        across=2,
    )

    # The widest front, a big building over two blocks, with more of it than the camera shows.
    widest = Front(
        west=-TILE, foot=6 * TILE, cols=22, wall=4, roof=2, door=9, lit=((3, 2), (8, 1), (15, 3)), spots=((-6, 34),)
    )
    long = compose.Place(town, truck, widest, (640, 8 * TILE), lambda _x, y: compose.streets(8, y), lambda _truck: [
        (222, lambda s: kit.Mother().draw(s, (300, 216), 20.0)),
    ])  # fmt: skip
    compose.in_a_row(
        out / "widest-front-2.png",
        [
            ("1: every layer drawn apart", long.at(apart(), 0.4, (0, 0, 640, 250))),
            ("2: merged beforehand", long.at(burning, 0.4, (0, 0, 640, 250))),
        ],
        across=1,
    )

    # What she sees from the far sidewalk: walking along it the view reaches 180 pixels up from her, and turned toward
    # the fire 212, since the camera leads her the way she faces (`Stroller._lead()`).
    def across(one, turned):
        one = Front(**{**one.__dict__, "foot": 3 * TILE, "roof": 0, "roof_things": (), "spots": ()})
        her = (290, one.foot + 144)

        def in_the_street(truck):
            car, walk = police.crowd_car, van.passer_by
            return [
                (104, lambda s: walk(s, (424, 114), "west", 2, police.COAT)),
                (189, lambda s: truck.draw(s, (330, 176), "west")),
                (222, lambda s: car(s, (214, 208), "east", police.GREY)),
                (254, lambda s: turned_to_it(s, her) if turned else kit.Mother().draw(s, her, 20.0)),
            ]

        place = compose.Place(town, truck, one, (640, 320), lambda x, y: compose.streets(x, y + 2), in_the_street)
        top = her[1] - (212 if turned else 180)
        return place, (160, top, 480, top + 222)

    panels = []
    for turned, how in ((False, "walking along"), (True, "turned to it")):
        for said, one, ground in (
            ("the door as today", shut, front),
            ("the entrance burns", burning, front),
            ("the shops burn", burning, shops),
        ):
            place, box = across(ground, turned)
            panels.append((f"{len(panels) + 1}: {how}, {said}", place.at(one, 0.4, box)))
    compose.in_a_row(out / "across-the-street-2.png", panels)
    openings(out / "openings.png", options.rooms)

    # A narrow front, three tiles wide, with its layers apart and merged.
    narrow = Front(west=2 * TILE, foot=8 * TILE, cols=3, wall=3, roof=5, paint="rust", door=1, quiet=((0, 2),))
    small = compose.Place(town, truck, narrow, (7 * TILE, 10 * TILE), lambda _x, _y: "sidewalk", lambda _truck: [
        (282, lambda s: kit.Mother().draw(s, (90, 280), 20.0)),
    ])  # fmt: skip
    box = (16, 24, 208, 300)
    compose.in_a_row(
        out / "narrow-2.png",
        [
            ("1: every layer apart", small.at(apart(), 0.4, box)),
            ("2: merged beforehand", small.at(burning, 0.4, box)),
        ],
        across=2,
    )

    # Short fronts with the roof burning, where no column has room beside its fire.
    panels = []
    for cols in (4, 5, 2):
        one = Front(west=TILE // 2, foot=8 * TILE, cols=cols, wall=3, roof=4, paint="rust", door=1, spots=((-6, 34),))
        place = compose.Place(town, truck, one, (6 * TILE, 9 * TILE), lambda _x, _y: "sidewalk", lambda _truck: [])
        for words, said in ((apart(), "every layer apart"), (burning, "merged")):
            panels.append((f"{len(panels) + 1}: {cols} tiles, {said}", place.at(words, 0.4, (0, 30, 192, 280))))
    compose.in_a_row(out / "short-fronts.png", panels, across=2)

    compose.clip(out / "clip-widest-apart.webp", long, apart(), (200, 0, 640, 124), TICK)
    compose.clip(out / "clip-widest.webp", long, burning, (200, 0, 640, 124), TICK)
    box = (184, 0, 456, 264)
    compose.clip(out / "clip-2.webp", street, burning, box, TICK)
    beside(out / "clip-merged.webp", street, (apart(), burning), (184, 0, 456, 170))
    compose.clip(out / "clip-2-shops.webp", market, burning, box, TICK)
    far, box = across(front, False)
    compose.clip(out / "clip-2-across-the-street.webp", far, burning, (200, box[1], 440, box[3]), TICK)


if __name__ == "__main__":
    main()
