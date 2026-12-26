"""Lays her into the rendered rooms and makes the pictures and the clips that are shown.

    uv run python lay.py --rooms DIR --fire DIR --out DIR

Run from the root of the repository. `--rooms` holds what `render.py` wrote and `--fire` what `burning.py` wrote. She is the
game's own picture of the mother carrying the baby (`art/illustrated/mother-carrying/`), on the tiles she can stand on in the
game, at the pace she walks at, in the color the game lays over the building, under what is drawn over her. The pictures are
twice the game's pixels, which is their size on the screen.
"""

import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

CARRYING = Path("art/illustrated/mother-carrying")
FRAMES, CYCLE = 32, 47.02  # her walk's pictures, and the ground of two of her steps (`CarryingFigure`)
PACE = 124.2  # `Tuning.WALK_SPEED`
TILE = 32
# What the game lays over her (`Palette.ESCAPE_*`), and where the floor's first pixel is in each room's picture.
OVER = {"lamps-on": (1, 0.96, 0.86), "power-out": (0.70, 0.72, 0.86), "flash": (0.95, 0.94, 0.90), "red": (0.86, 0.34, 0.32)}
HALL_CORNER = (9, 82)
STAIR_CORNER = (-23, 48)
BLACK = (24, 23, 28, 255)
WARM = np.array([1.0, 0.56, 0.20])  # `inside.FIRELIGHT`
STANDS = (246.0, 312.0)  # the middle of the fire, on the plan


class Her:
    def __init__(self):
        self.made = {}

    def picture(self, way, gait, frame):
        name = f"{gait}_{way}" if gait == "stand" else f"{gait}_{way}_{frame}"
        if name not in self.made:
            self.made[name] = Image.open(CARRYING / f"{name}.png").convert("RGBA")
        return self.made[name]

    def stand(self, room, at, way, mood, gait="stand", frame=0, wide=9, warmth=0.0):
        """Draws her with her feet at `at` in the room's picture, her shadow under her. `warmth` is how much of a fire's light
        falls on her, over the building's color."""
        x, y = at
        shade = Image.new("RGBA", (room.width * 4, 60))
        ImageDraw.Draw(shade).ellipse(((x - wide) * 4, 14 if wide > 7 else 18, (x + wide) * 4, 46 if wide > 7 else 42), fill=(10, 8, 14, 95))
        room.alpha_composite(shade.resize((room.width, 15), Image.Resampling.BOX), (0, round(y) - 7))
        made = np.array(self.picture(way, gait, frame), float)
        made[..., :3] *= np.array(OVER[mood]) + warmth * WARM
        her = Image.fromarray(made.round().clip(0, 255).astype(np.uint8), "RGBA")
        room.alpha_composite(her, (round(x - her.width / 2), round(y) - her.height + 7))


def room(folder, name, mood, corner_of=None):
    made = Image.open(folder / f"{name}-{mood}.png").convert("RGBA")
    ground = Image.new("RGBA", made.size, BLACK)
    ground.alpha_composite(made)
    return ground


def hall(folder, her, name, mood, at, view, gait="stand", frame=0):
    """A hallway with her at `at`, in pixels of its floor."""
    made = room(folder, name, mood)
    her.stand(made, (at[0] + HALL_CORNER[0], at[1] + HALL_CORNER[1]), view, mood, gait, frame)
    made.alpha_composite(Image.open(folder / f"chandelier-{mood}.png").convert("RGBA"))
    return made


def stairs(folder, her, mood, places):
    """The stairwell with her at `places`, each (where in pixels of the plan, view, gait, frame)."""
    made = room(folder, "stairwell", mood)
    for (x, y), view, gait, frame in places:
        her.stand(made, (x + STAIR_CORNER[0], y + STAIR_CORNER[1]), view, "red" if mood == "power-out" else mood, gait, frame, 6)
    made.alpha_composite(Image.open(folder / f"stairwell-rails-{mood}.png").convert("RGBA"))
    return made


def twice(picture, times=2):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST).convert("RGB")


def column(pictures, gap=6):
    page = Image.new("RGB", (max(p.width for p in pictures), sum(p.height + gap for p in pictures) - gap), BLACK[:3])
    y = 0
    for p in pictures:
        page.paste(p, (0, y))
        y += p.height + gap
    return page


def beside(pictures, gap=12):
    page = Image.new("RGB", (sum(p.width + gap for p in pictures) - gap, max(p.height for p in pictures)), BLACK[:3])
    x = 0
    for p in pictures:
        page.paste(p, (x, 0))
        x += p.width + gap
    return page


# Her way down in pixels of the plan: out of the upper door, down along the middle of both flights, to the lobby's door.
WAY = [(48, 54), (48, 66), (62, 80), (254, 272), (272, 290), (272, 318), (254, 338), (62, 530), (48, 540)]


def along(way, done):
    """Where she is `done` pixels down `way`, and which way she goes."""
    for (a, b), (c, d) in zip(way, way[1:], strict=False):
        long = math.dist((a, b), (c, d))
        if done <= long:
            t = done / long
            return (a + (c - a) * t, b + (d - b) * t), (c - a, d - b)
        done -= long
    return None


def way_of(step):
    """The one of the eight ways a step goes."""
    x, y = step
    up_down = "south" if y > 0 else "north"
    if abs(x) < 0.4 * abs(y):
        return up_down
    side = "east" if x > 0 else "west"
    return side if abs(y) < 0.4 * abs(x) else f"{up_down}-{side}"


def walk(legs):
    """Her moments, 50 ms apart: each leg is a way to walk or (seconds, the way she looks) to stand. A moment is where she is,
    how she is turned, her gait and its picture."""
    at, done = None, 0.0
    for leg in legs:
        if isinstance(leg[1], str):
            for _ in range(round(leg[0] / 0.05)):
                yield at, leg[1], "stand", 0
            continue
        gone = 0.0
        while (step := along(leg, gone)) is not None:
            at, way = step
            yield at, way_of(way), "walk", int(done / CYCLE * FRAMES) % FRAMES
            gone, done = gone + PACE * 0.05, done + PACE * 0.05


def flicker(seconds):
    """How bright the fire's light is: it breathes slowly and never jumps."""
    waves = ((0.10, 0.9, 0.0), (0.06, 1.7, 1.0), (0.04, 3.1, 2.0))
    return 1.0 + sum(much * math.sin(math.tau * often * seconds + late) for much, often, late in waves)


class Fire:
    """The burning stairwell with her in it, layer by layer, as the game would draw it."""

    def __init__(self, folder):
        self.folder = folder
        self.places, self.kept = json.loads((folder / "places.json").read_text()), {}

    def opened(self, path):
        if path not in self.kept:
            self.kept[path] = Image.open(path).convert("RGBA")
        return self.kept[path]

    def lay(self, page, name, n):
        page.alpha_composite(self.opened(self.folder / f"{name}_{n}.png"), tuple(self.places[name]["corner"]))

    @staticmethod
    def lit(picture, light, strength):
        """`picture` with `light` added to it."""
        a, b = np.array(picture, float), np.array(light, float)
        a[..., :3] += b[..., :3] * strength
        return Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA")

    def rail(self, page, flight, mood, strength):
        """One flight's rail toward the eye, with the fire's light on it."""
        rail = self.opened(self.folder / f"stairwell-burning-rails-{flight}-{mood}.png")
        light = self.opened(self.folder / f"stairwell-burning-rails-{flight}-firelight.png")
        page.alpha_composite(self.lit(rail, light, strength), tuple(self.places[f"rails-{flight}"]["corner"]))

    def picture(self, her, moment, seconds, mood="power-out"):
        tenth = int(seconds * 10)
        strength = flicker(seconds) * (1.0 if mood == "power-out" else 0.55)  # in a lit room it adds less
        room = self.lit(self.opened(self.folder / f"stairwell-burning-{mood}.png"), self.opened(self.folder / "stairwell-burning-firelight.png"), strength)
        page = Image.new("RGBA", room.size, BLACK)
        page.alpha_composite(room)
        self.lay(page, "smoke", tenth % 16)
        if moment:
            (x, y), way, gait, frame = moment
            warmth = 0.75 * strength * math.exp(-((math.dist((x, y - 20), STANDS) / 105.0) ** 2))
            her.stand(page, (x + STAIR_CORNER[0], y + STAIR_CORNER[1]), way, "red" if mood == "power-out" else mood, gait, frame, 6, warmth)
        # The flames stand before the upper flight's rail, at the back of the shaft, and behind the lower one's, nearest the eye.
        self.rail(page, "upper", mood, strength)
        self.lay(page, "fire", tenth % 8)
        self.rail(page, "lower", mood, strength)
        self.lay(page, "sparks", tenth % 16)
        return page


def windowed(whole, middle, wide, high):
    """What the camera shows of a stairwell, `middle` the row it looks at."""
    top = min(max(round(middle) - high // 2, 0), whole.height - high)
    shown = Image.new("RGBA", (wide, high), BLACK)
    shown.paste(whole.crop((0, top, whole.width, top + high)), ((wide - whole.width) // 2, 0))
    return shown


def keep_clip(pictures, out, quality=70):
    """A clip at the game's pace, 50 ms a picture."""
    pictures[0].save(out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=quality, method=6)
    print(out.name, len(pictures), "pictures", out.stat().st_size, "bytes")


def goes_down(folder, her, out, mood="power-out"):
    """The game's own view of her going down the stairs that do not burn."""
    pictures = []
    for at, way, gait, frame in walk([WAY]):
        whole = stairs(folder, her, mood, [(at, way, gait, frame)])
        pictures.append(twice(windowed(whole, at[1] + STAIR_CORNER[1] - 20, 288, 180)))
    keep_clip(pictures, out)


# She comes down the upper flight, stands before the fire, and leaves by the door behind her.
TO_THE_FIRE = [(48, 54), (48, 66), (62, 80), (246, 254), (266, 258)]
TURNS_BACK = [TO_THE_FIRE, (0.5, "south"), (0.3, "south-west"), (0.2, "west"), (0.15, "north-west"), [(266, 258), (273, 244)], (0.25, "north")]


def meets_the_fire(fire, her, out, mood="power-out"):
    pictures = []
    for k, moment in enumerate(walk(TURNS_BACK)):
        whole = fire.picture(her, moment, k * 0.05, mood)
        pictures.append(twice(windowed(whole, moment[0][1] + STAIR_CORNER[1] + 24, 288, 270)))
    keep_clip(pictures, out)


HAZE = (150, 96)


def haze(n, strength):
    """The smoke that comes through the opening and lies under the ceiling at that end of the hallway, thinning out."""
    y, x = np.mgrid[0 : HAZE[1], 0 : HAZE[0]] + 0.5
    turn = math.tau * n / 48
    lower = 34 - 0.16 * x + 4 * np.sin(x / 13 - turn) + 2.5 * np.sin(x / 6 + turn + 1)
    amount = 0.72 * (1 - y / np.maximum(lower, 4)).clip(0, 1) ** 0.7 * (1 - x / HAZE[0]).clip(0, 1) ** 0.8
    amount = np.round(amount * 9) / 9
    color = np.array([58.0, 50.0, 52.0]) + strength * 34 * WARM * (1 - x / HAZE[0]).clip(0, 1)[..., None]
    return Image.fromarray(np.dstack([color, amount * 255]).round().clip(0, 255).astype(np.uint8), "RGBA")


def hall_by_the_fire(folder, her, moment, seconds, mood="power-out"):
    """The hallway with the fire's light through the stairs' opening, and her."""
    strength = flicker(seconds)
    page = Fire.lit(room(folder, "hallway-burning", mood), Image.open(folder / "hallway-burning-firelight.png").convert("RGBA"), strength)
    page.alpha_composite(haze(int(seconds * 10), strength), (9, 6))
    (x, y), way, gait, frame = moment
    warmth = 0.75 * strength * math.exp(-((math.dist((x, y), (16, 84)) / 90.0) ** 2))
    her.stand(page, (x + HALL_CORNER[0], y + HALL_CORNER[1]), way, mood, gait, frame, warmth=warmth)
    page.alpha_composite(Image.open(folder / f"chandelier-{mood}.png").convert("RGBA"))
    return page


# Out of the stairs' opening and along the hallway to its other end.
AWAY = [[(16, 60), (16, 44), (30, 32), (330, 32)]]


def leaves_the_fire(folder, her, out):
    pictures = []
    for k, moment in enumerate(walk(AWAY)):
        whole = hall_by_the_fire(folder, her, moment, k * 0.05)
        pictures.append(twice(whole.crop((0, 0, 360, whole.height))))
    keep_clip(pictures, out)


def rail_before_and_now(folder, before, out):
    """The four ends of the rails on the wall, four times as large: before on the left, now on the right."""
    boxes = [(30, 44, 118, 134), (208, 212, 292, 302), (30, 512, 118, 602), (208, 330, 292, 420)]
    rows = []
    for a, b, c, d in boxes:
        parts = []
        for where in (before, folder):
            made = room(where, "stairwell", "lamps-on")
            made.alpha_composite(Image.open(where / "stairwell-rails-lamps-on.png").convert("RGBA"))
            parts.append(twice(made.crop((a - 23, b, c - 23, d)), 4))
        rows.append(beside(parts))
    beside([column(rows[:2]), column(rows[2:])], 36).save(out, optimize=True)


def hallway_before_and_now(folder, before, her, out):
    """The lower hallway dark, lit and in the flash, before on the left and now on the right."""
    at = (4.6 * TILE, 30.0)
    rows = [
        beside([twice(hall(where, her, "hallway", mood, at, "east", "walk", 6), 1) for where in (before, folder)])
        for mood in ("power-out", "lamps-on", "flash")
    ]
    twice(column(rows)).save(out, optimize=True)


def lamps_before_and_now(folder, before, out):
    """A wall lamp and the hanging one, six times as large, in the same three lights: before in the upper row, now in the lower."""
    rows = []
    for where in (before, folder):
        parts = []
        for mood in ("power-out", "lamps-on", "flash"):
            made = room(where, "hallway", mood)
            made.alpha_composite(Image.open(where / f"chandelier-{mood}.png").convert("RGBA"))
            parts.append(twice(made.crop((166, 6, 246, 80)), 6))
        rows.append(beside(parts))
    column(rows, 24).save(out, optimize=True)


def main():
    parser = argparse.ArgumentParser(prog="lay.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, required=True, help="what render.py wrote")
    parser.add_argument("--fire", type=Path, required=True, help="what burning.py wrote")
    parser.add_argument("--before", type=Path, help="what render.py wrote before a change, for the pictures side by side")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", help="what has this in its name")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    rooms, her, fire = options.rooms, Her(), Fire(options.fire)
    crossing, down = (4.6 * TILE, 30.0), ((128.0, 144.0), "south-east", "walk", 5)
    door = (7.5 * TILE, 48.0)

    def dark_and_flash():
        return column([twice(hall(rooms, her, "hallway", mood, crossing, "east", "walk", 6)) for mood in ("power-out", "flash")])

    def close():
        moment = ((264.0, 258.0), "south-west", "stand", 0)
        return beside([twice(fire.picture(her, moment, 0.2, mood).crop((114, 196, 274, 436)), 3) for mood in ("power-out", "lamps-on")])

    pictures = {
        "her-floor-power-out": lambda: twice(hall(rooms, her, "hallway-top", "power-out", door, "north")),
        "her-floor-lamps-on": lambda: twice(hall(rooms, her, "hallway-top", "lamps-on", door, "south")),
        "lower-hallway-dark-and-flash": dark_and_flash,
        "lower-hallway-lamps-on": lambda: twice(hall(rooms, her, "hallway", "lamps-on", crossing, "east", "walk", 6)),
        "stairwell-power-out": lambda: twice(stairs(rooms, her, "power-out", [down])),
        "stairwell-lamps-on": lambda: twice(stairs(rooms, her, "lamps-on", [((176.0, 416.0), "south-west", "walk", 5)])),
        "fire-close": close,
        "fire-whole": lambda: beside([twice(fire.picture(her, down, 0.4, mood)) for mood in ("power-out", "lamps-on")]),
    }
    clips = {
        "she-goes-down": lambda out: goes_down(rooms, her, out),
        "she-meets-the-fire": lambda out: meets_the_fire(fire, her, out),
        "she-leaves-the-fire": lambda out: leaves_the_fire(rooms, her, out),
    }
    if options.before:
        rail_before_and_now(rooms, options.before, options.out / "rail-before-and-now.png")
        hallway_before_and_now(rooms, options.before, her, options.out / "hallway-before-and-now.png")
        lamps_before_and_now(rooms, options.before, options.out / "lamps-before-and-now.png")
    for name, make in pictures.items():
        if not options.only or options.only in name:
            make().save(options.out / f"{name}.png", optimize=True)
    for name, make in clips.items():
        if not options.only or options.only in name:
            make(options.out / f"{name}.webp")


if __name__ == "__main__":
    main()
