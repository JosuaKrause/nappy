"""Puts the modelled people into a piece of a park, moves each by its own clock, and shows every pose by its name.

    uv run python park.py --renders DIR --today DIR --out DIR [--only NAME ...]

Run from the repository root. `--renders` holds what `people.py` wrote, `--today` the game's own park people, as
`tools/svg-preview.sh --scale 1` writes them. Everything is put together in the pixels the pictures have; the game shows
each as two pixels of the screen. The mother, the stroller and their walk are the game's own pictures, moved as
`PushingFigure` moves them at `Tuning.WALK_SPEED`; the bench is dappled-gecko's and the trees are sandy-penguin's.

It prints how often each person is drawn anew in ten minutes of their clock, how many pixels each motion changes, and
for how much of the time any two of the people in the clip are in the same picture.
"""

import argparse
import itertools
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ART = Path("art/illustrated")
BENCH = Path("docs/evidence/dappled-gecko-bench-from-the-side-2026-12-19/parts")
PLAN = Path("docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/parts")
HARD, SCREEN = Image.Resampling.NEAREST, 2
SHADE = 56  # `Palette.SHADOW`, of 255
INK, PAPER = "#1c1a1e", "#f2efe9"
GRASS, PATH, EDGE, SAND = "#72804f", "#a59680", "#8e806c", "#cbb083"
# `Palette.COATS`, which the game tints a coat with.
COATS = {"blue": "6b7a8c", "brown": "7d6a5b", "slate": "59636e", "sand": "8a7d6b", "plum": "6e5f6b", "moss": "4f5b52",
         "tan": "94806a", "steel": "5c6a76"}  # fmt: skip
TURN = {"south": -90.0, "east": 0.0, "west": 180.0, "north": 90.0}
DOWN = math.sin(math.radians(40.0))

FPS, SECONDS = 20, 15
WALK, WALK_CYCLE, STROLLER_STEP = 92.0, 92.0 / 1.7, 8.0  # her speed and stride, and the road of a wheel's picture
SEAT_APART = 11  # how far from the middle of the bench each of two people sits


def opened(path):
    return Image.open(path).convert("RGBA")


def tinted(picture, code):
    """The picture multiplied by a coat color, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def grown(picture, times):
    return picture.resize((picture.width * times, picture.height * times), HARD)


# ---------------------------------------------------------------- one person's clock ---


class Clock:
    """What one person does when: lists of moments, each with what the part is from then on. Every wait is drawn anew
    round its mean by a chance of the person's own, so no two keep step, and none asks where the mother is."""

    def __init__(self, kind, seed, seconds, loops=False, first=None):
        self.chance, self.kind = random.Random(seed), kind
        self.seconds, self.loops = seconds, loops
        self.breath = self.breathing() if kind != "child" else [(0.0, False)]
        self.look = self.looking()
        poses = {"sitter": self.sitting, "stander": self.standing, "child": self.playing}
        self.pose = poses[kind](first)
        if loops and (self.pose[-1][0] > seconds - 0.3 or self.pose[-1][1] != self.pose[0][1]):
            raise ValueError(f"the {kind} of seed {seed} is not back in the first pose when the clip starts over")

    def breathing(self):
        """In for a little less than half of three to four and a half seconds. In a clip that starts over the breaths
        are stretched a little, so that a whole number of them fills it."""
        period = self.chance.uniform(3.0, 4.4)
        if self.loops:
            period = self.seconds / round(self.seconds / period)
        at, made = self.chance.uniform(0.0, period) - period, [(-9.0, False)]
        while at < self.seconds:
            made += [(at, True), (at + 0.45 * period, False)]
            at += period
        return made

    def looking(self):
        """A blink every two and a half to five and a half seconds, and now and then the head turned to a side, held
        there for a while and turned back."""
        made, at = [(-9.0, "open")], self.chance.uniform(0.4, 3.0)
        turn = self.chance.uniform(2.0, 7.0)
        side = self.chance.choice(("left", "right"))
        end = self.seconds - 0.4 if self.loops else self.seconds
        while at < end:
            if at >= turn:
                held = self.chance.uniform(1.2, 2.8)
                if at + held > end:
                    break
                made += [(at, side), (at + held, "open")]
                side = "left" if side == "right" else "right"
                at += held + self.chance.uniform(0.6, 2.5)
                turn = at + self.chance.uniform(4.0, 8.0)
            else:
                made += [(at, "shut"), (at + 0.17, "open")]
                at += self.chance.uniform(2.5, 5.5)
        return made

    def fill(self, first, cycle):
        """Goes round `cycle`, a generator of a pose and how long it is held, until the time is up. In a clip that
        starts over, the last pose is the first one again."""
        made, at = [], 0.0
        for pose, held, rests in cycle:
            made.append((at, pose))
            at += held
            if at >= self.seconds and not self.loops:
                return made
            if self.loops and rests and pose == first and at > self.seconds - self.least:
                return made

    def sitting(self, first):
        """From one way of sitting to the next by three pictures on the way; leaning and crossing the legs both go by
        the resting pose."""
        self.least = 8.0

        def cycle():
            pose, other = first or self.chance.choice(("rests", "leans", "crosses")), None
            if self.loops:  # some way into the first pose already
                yield pose, self.chance.uniform(1.5, 5.0), True
            while True:
                if pose == "rests":
                    other = self.chance.choice([p for p in ("leans", "crosses") if p != other])
                    if self.loops and first != "rests":
                        other = first
                    for share in (1, 2, 3):
                        yield (
                            f"to_{other[:4] if other == 'leans' else 'cross'}_{share}".replace("leans", "lean"),
                            0.15,
                            False,
                        )
                    pose = other
                else:
                    for share in (3, 2, 1):
                        yield f"to_{'lean' if pose == 'leans' else 'cross'}_{share}", 0.15, False
                    pose = "rests"
                yield pose, self.chance.uniform(5.0, 10.0), True

        return self.fill(first, cycle())

    def standing(self, first):
        """The weight on one leg, through both, onto the other."""
        self.least = 5.0

        def cycle():
            side = first or self.chance.choice(("weight_left", "weight_right"))
            while True:
                yield side, self.chance.uniform(3.0, 6.0), True
                yield "stands", 0.3, False
                side = "weight_right" if side == "weight_left" else "weight_left"

        return self.fill(first, cycle())

    def playing(self, first):
        """A few strokes, then a rest."""
        self.least = 3.0
        play = first or "digs"
        strokes = {
            "digs": (("digs_1", 0.45), ("digs_2", 0.3), ("digs_3", 0.35), ("digs_4", 0.5), ("digs_3", 0.25)),
            "smooths": (("smooths_2", 0.5), ("smooths_1", 0.25), ("smooths_3", 0.5), ("smooths_1", 0.25)),
        }[play]

        def cycle():
            while True:
                yield f"{play}_{'2' if play == 'digs' else '1'}", self.chance.uniform(0.8, 2.6), True
                for _ in range(self.chance.randint(2, 4)):
                    pace = self.chance.uniform(0.9, 1.2)
                    for pose, held in strokes:
                        yield pose, held * pace, False

        rest = f"{play}_{'2' if play == 'digs' else '1'}"
        return self.fill(rest, cycle())

    def state(self, at):
        """The pose, whether the chest is up, and the look of the head at a moment."""

        def now(moments):
            return [what for when, what in moments if when <= at + 1e-6][-1]

        pose = now(self.pose)
        still = pose.startswith("to_")
        return pose, now(self.breath) and not still, now(self.look)


# ---------------------------------------------------------------- one person's pictures ---


class People:
    """The pictures `people.py` wrote, put together into a person."""

    def __init__(self, folder):
        self.folder, self.notes, self.kept = folder, json.loads((folder / "people.json").read_text()), {}

    def picture(self, name, coat=None):
        if (name, coat) not in self.kept:
            made = opened(self.folder / f"{name}.png")
            self.kept[name, coat] = tinted(made, COATS[coat]) if coat else made
        return self.kept[name, coat]

    def names(self, kind, way, who, state):
        """The coat, the trim and the head of a state, and where the head goes."""
        pose, breath, look = state
        if kind == "stander":
            pose = f"{pose}_{'cup' if who in ('gray', 'long') else 'loose'}"
        body = f"{kind}_{way}_{pose}"
        if way == "north" and look == "shut":
            look = "open"
        coat = f"{body}_in" if breath else body
        return f"{coat}_coat", f"{body}_trim_{who}", f"head_{way}_{who}_{look}", tuple(self.notes["heads"][coat])

    def layers(self, kind, way, who, coat, state):
        """Pictures in the order they are drawn, each with the pixel of it over the person's ground point."""
        body, trim, head, (x, y) = self.names(kind, way, who, state)
        _size, anchor = self.notes["canvas"][kind]
        _size, middle = self.notes["head canvas"]
        return [
            (self.picture(body, coat), anchor),
            (self.picture(trim), anchor),
            (self.picture(head), (middle[0] - x, middle[1] - y)),
        ]

    def shadow(self, kind, way, who, pose):
        if kind == "stander":
            pose = f"{pose}_{'cup' if who in ('gray', 'long') else 'loose'}"
        pose = {"to_lean": "leans", "to_cros": "rests"}.get(pose[:7], pose)
        if kind == "child":
            pose = pose.rsplit("_", 1)[0]
        return self.picture(f"{kind}_{way}_{pose}_shadow"), self.notes["shadow canvas"][kind][1]


class Scene:
    """One picture of the park: every shadow in one shade, then each thing, the furthest first."""

    def __init__(self, ground):
        self.made, self.things = ground.copy(), []
        self.dark = Image.new("L", ground.size)

    def shade(self, picture, at, anchor):
        whole = Image.new("L", self.made.size)
        whole.paste(picture.getchannel("A"), (round(at[0] - anchor[0]), round(at[1] - anchor[1])))
        self.dark = ImageChops.lighter(self.dark, whole)

    def oval(self, at, half):
        fine, (x, y) = 8, half
        size = (round(x) * 2 + 4, round(y) * 2 + 4)
        mask = Image.new("L", (size[0] * fine, size[1] * fine))
        middle = [v * fine / 2 for v in size]
        ImageDraw.Draw(mask).ellipse(
            (middle[0] - x * fine, middle[1] - y * fine, middle[0] + x * fine, middle[1] + y * fine), 255
        )
        cast = Image.new("RGBA", size)
        cast.putalpha(mask.resize(size, Image.Resampling.BOX))
        self.shade(cast, at, (size[0] / 2, size[1] / 2))

    def stands(self, foot, at, pictures):
        self.things.append((foot, at, pictures))

    def drawn(self):
        black = Image.new("RGBA", self.made.size, (0, 0, 0, 255))
        black.putalpha(self.dark.point([round(v * SHADE / 255) for v in range(256)]))
        self.made.alpha_composite(black)
        for _foot, at, pictures in sorted(self.things, key=lambda one: one[0]):
            for picture, anchor in pictures:
                whole = Image.new("RGBA", self.made.size)
                whole.paste(picture, (round(at[0] - anchor[0]), round(at[1] - anchor[1])))
                self.made.alpha_composite(whole)
        return self.made


class Bench:
    """A bench and where on it somebody sits."""

    report = json.loads((BENCH / "report.json").read_text())

    def __init__(self, at, way):
        self.at, self.way = at, way

    def place(self, side):
        """The ground under the middle of who sits `side` to the left of the bench's middle."""
        turn = math.radians(TURN[self.way])
        return (self.at[0] - side * math.sin(turn), self.at[1] - side * math.cos(turn) * DOWN)

    def put(self, scene, people, sitters):
        """The bench, who sits on it the furthest first, then what of the bench stands before them."""
        anchor = self.report["canvas"][self.way][1]
        scene.shade(opened(BENCH / f"bench_{self.way}_shadow.png"), self.at, self.report["shadow canvas"][self.way][1])
        pictures = [(opened(BENCH / f"bench_{self.way}.png"), anchor)]
        for place, layers in sorted(
            ((self.place(side), layers) for side, layers in sitters), key=lambda one: one[0][1]
        ):
            off = [round(place[i] - self.at[i]) for i in (0, 1)]
            pictures += [(picture, (own[0] - off[0], own[1] - off[1])) for picture, own in layers]
        if sitters and self.way != "south":
            pictures.append((people.picture(f"bench_{self.way}_before"), anchor))
        scene.stands(self.at[1] + 6, self.at, pictures)


# ---------------------------------------------------------------- the piece of a park ---

SIZE = (304, 216)
LANE = (112, 152)  # the rows of the path she walks along
UP = (204, 244)  # the columns of the one that goes up from it
PIT = (150, 170, 290, 212)
LINE = 138  # the row she walks on

BENCHES = {"front": Bench((52, 101), "south"), "left": Bench((188, 52), "east"), "right": Bench((260, 66), "west")}


class Person:
    """Who, where, in which coat, and the clock's seed."""

    def __init__(self, kind, who, coat, way, seed, first, at=None, bench=None, side=0):
        self.kind, self.who, self.coat, self.way = kind, who, coat, way
        self.seed, self.first, self.bench, self.side = seed, first, bench, side
        self.at = at or BENCHES[bench].place(side)
        self.clock = Clock(kind, seed, SECONDS, True, first)


THERE = [
    Person("sitter", "gray", "brown", "south", 0, "rests", bench="front", side=-SEAT_APART),
    Person("sitter", "long", "blue", "south", 5, "crosses", bench="front", side=SEAT_APART),
    Person("sitter", "curls", "tan", "east", 8, "leans", bench="left", side=0),
    Person("sitter", "brown", "moss", "west", 2, "crosses", bench="right", side=0),
    Person("stander", "long", "plum", "east", 4, "weight_left", at=(44, 186)),
    Person("stander", "curls", "steel", "west", 1, "weight_right", at=(80, 190)),
    Person("stander", "gray", "sand", "south", 7, "weight_left", at=(128, 76)),
    Person("child", "fair", "blue", "south", 11, "digs", at=(186, 190)),
    Person("child", "tails", "tan", "west", 9, "smooths", at=(248, 196)),
]
TREES = [((22, 64), "tree"), ((152, 62), "tree_b"), ((290, 48), "tree")]


def ground():
    """Grass, a path along the picture and one that goes up from it, and the sand of a playground."""
    made, chance = Image.new("RGBA", SIZE, GRASS), random.Random(19)
    pen = ImageDraw.Draw(made)
    for _ in range(SIZE[0] * SIZE[1] // 68):
        x, y, wide = chance.randrange(0, SIZE[0] - 3), chance.randrange(SIZE[1]), chance.choice((1, 2, 3))
        pen.line((x, y, x + wide - 1, y), chance.choice(("#7b8956", "#7b8956", "#62794a")))
    pen.rectangle((0, LANE[0] - 1, SIZE[0], LANE[1]), EDGE)
    pen.rectangle((UP[0] - 1, 0, UP[1], LANE[0]), EDGE)
    pen.rectangle((0, LANE[0], SIZE[0], LANE[1] - 1), PATH)
    pen.rectangle((UP[0], 0, UP[1] - 1, LANE[0]), PATH)
    for _ in range(330):
        x, y = chance.randrange(1, SIZE[0] - 3), chance.randrange(1, LANE[1] - 3)
        if LANE[0] + 1 < y or UP[0] < x < UP[1] - 3:
            pen.line((x, y, x + 1, y), chance.choice(("#ab9d87", "#ab9d87", EDGE)))
    pen.rectangle((PIT[0] - 2, PIT[1] - 2, PIT[2] + 1, PIT[3] + 1), "#94663f")
    pen.rectangle((PIT[0], PIT[1], PIT[2] - 1, PIT[3] - 1), SAND)
    for _ in range(90):
        x, y = chance.randrange(PIT[0], PIT[2] - 2), chance.randrange(PIT[1], PIT[3])
        pen.line((x, y, x + 1, y), chance.choice(("#d3ba8f", "#bfa477")))
    return made


def her_place(at):
    """Where she is at a moment, which way she faces and the ground she has covered: past once each way."""
    for start, way, sign in ((0.8, "east", 1), (8.3, "west", -1)):
        far = (at - start) * WALK
        if 0.0 <= far <= SIZE[0] + 100:
            return ((far - 50.0) if sign > 0 else SIZE[0] + 50.0 - far, LINE), way, far
    return None


def mother(scene, at):
    """Her pushing the stroller, as `PushingFigure` draws her."""
    if not (there := her_place(at)):
        return
    place, way, far = there
    ahead = (place[0] + (27 if way == "east" else -27), place[1] - 2)
    scene.oval(place, (9.0, 3.6))
    scene.oval(ahead, (12.0, 4.8))
    rolled = int(far / STROLLER_STEP) % 3
    stroller = opened(ART / f"stroller/{way}{f'_{rolled}' if rolled else ''}.png")
    her = opened(ART / f"mother/walk_{way}_{int(far / WALK_CYCLE * 8 + 0.5) % 8}.png")
    scene.stands(place[1], place, [(her, (her.width / 2, her.height - 6))])
    scene.stands(place[1] + 0.1, ahead, [(stroller, (stroller.width / 2, stroller.height - 7))])


def trees(scene):
    parts = json.loads((PLAN / "parts.json").read_text())
    for at, name in TREES:
        scene.shade(opened(PLAN / f"{name}_shadow.png"), at, parts[f"{name}_shadow"]["anchor"])
        scene.stands(at[1], at, [(opened(PLAN / f"{name}.png"), parts[name]["anchor"])])


def new_park(people, floor, at):
    """The park with the modelled people at a moment."""
    scene, seated = Scene(floor), {name: [] for name in BENCHES}
    for one in THERE:
        state = one.clock.state(at)
        layers = people.layers(one.kind, one.way, one.who, one.coat, state)
        shadow, anchor = people.shadow(one.kind, one.way, one.who, state[0])
        scene.shade(shadow, one.at, anchor)
        if one.bench:
            seated[one.bench].append((one.side, layers))
        else:
            scene.stands(one.at[1], one.at, layers)
    for name, bench in BENCHES.items():
        bench.put(scene, people, seated[name])
    trees(scene)
    mother(scene, at)
    return scene.drawn()


def old_park(today, floor, at):
    """The same park with the people of today in it, as `ParkFigure` draws them: all from the front, and still."""
    scene = Scene(floor)
    for one in THERE:
        kind, x, y = one.kind, *one.at
        half = {"sitter": 5.0, "stander": 6.5, "child": 4.5}[kind]
        if kind == "sitter":
            x, y = (x - 8 if one.side < 0 else x + 8 if one.side else x), one.bench and BENCHES[one.bench].at[1] + 4
            for leg in (-12.0, 12.0):
                scene.oval((x + leg, y), (3.0, 1.2))
        scene.oval((x, y), (half, half * 0.4))
        pictures = [opened(today / "park_bench@1x.png")] if kind == "sitter" else []
        pictures += [tinted(opened(today / f"park_{kind}_body@1x.png"), COATS[one.coat])]
        pictures += [opened(today / f"park_{kind}_trim@1x.png")]
        if one.way == "west":
            pictures = [p.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for p in pictures]
        scene.stands(y, (x, y), [(p, (p.width / 2, p.height)) for p in pictures])
    trees(scene)
    mother(scene, at)
    return scene.drawn()


# ---------------------------------------------------------------- what is written ---

FONT = ImageFont.load_default(18)


def labelled(picture, text):
    """A picture with a line of words over it."""
    made = Image.new("RGB", (picture.width, picture.height + 28), PAPER)
    ImageDraw.Draw(made).text((8, 14), text, fill=INK, font=FONT, anchor="lm")
    made.paste(picture.convert("RGB"), (0, 28))
    return made


def clip(frames, path, fps=FPS):
    """An animated picture without loss, one frame for as long as nothing changes."""
    kept, held = [], []
    for frame in frames:
        if kept and ImageChops.difference(kept[-1], frame).getbbox() is None:
            held[-1] += 1000 // fps
        else:
            kept.append(frame)
            held.append(1000 // fps)
    kept[0].save(
        path, save_all=True, append_images=kept[1:], duration=held, loop=0, lossless=True, quality=30, method=4
    )
    print(f"{path.name}: {len(kept)} pictures, {path.stat().st_size / 1e6:.2f} MB")


def the_park(people, today, out):
    floor = ground()
    times = [n / FPS for n in range(FPS * SECONDS)]
    new = [new_park(people, floor, at) for at in times]
    clip([grown(one, SCREEN).convert("RGB") for one in new], out / "1-a-park-2.webp")
    # Nobody but her needs more than ten pictures a second, and the enlarged one is to watch the others.
    clip([grown(one, 4).convert("RGB") for one in new[::2]], out / "2-a-park-larger-2.webp", FPS // 2)
    saved(grown(old_park(today, floor, 3.0), SCREEN).convert("RGB"), out / "8-today.png")


# Each motion alone: what is shown, and the moments of it.
BLINK = [(0.0, "open"), (1.2, "shut"), (1.37, "open"), (3.4, "shut"), (3.57, "open")]
ALONE = [
    ("Breath", "stander", "brown", "blue", "south", {"breath": [(0.0, False), (1.0, True), (2.6, False), (4.2, True)]}),
    ("Blink", "stander", "gray", "sand", "south", {"look": BLINK}),
    ("Turn of the head", "stander", "long", "plum", "south",
     {"look": [(0.0, "open"), (0.9, "left"), (2.4, "open"), (3.5, "right"), (5.0, "open")]}),
    ("Weight on the other leg", "stander", "curls", "steel", "south",
     {"pose": [(0.0, "weight_left"), (1.5, "stands"), (1.8, "weight_right"), (4.5, "stands"), (4.8, "weight_left")]}),
    ("Digs", "child", "fair", "blue", "south",
     {"pose": [(0.6 * n + d, p) for n in range(0, 10, 3) for d, p in ((0.0, "digs_1"), (0.45, "digs_2"), (0.75, "digs_3"),
                                                                     (1.1, "digs_4"), (1.6, "digs_3"))]}),
    ("Smooths", "child", "tails", "tan", "east",
     {"pose": [(1.5 * n + d, p) for n in range(4) for d, p in ((0.0, "smooths_2"), (0.5, "smooths_1"), (0.75, "smooths_3"),
                                                              (1.25, "smooths_1"))]}),
    ("Leans forward", "sitter", "brown", "moss", "south",
     {"pose": [(0.0, "rests"), (1.0, "to_lean_1"), (1.15, "to_lean_2"), (1.3, "to_lean_3"), (1.45, "leans"),
               (4.0, "to_lean_3"), (4.15, "to_lean_2"), (4.3, "to_lean_1"), (4.45, "rests")]}),
    ("Crosses the legs", "sitter", "long", "blue", "east",
     {"pose": [(0.0, "rests"), (1.4, "to_cross_1"), (1.55, "to_cross_2"), (1.7, "to_cross_3"), (1.85, "crosses"),
               (4.4, "to_cross_3"), (4.55, "to_cross_2"), (4.7, "to_cross_1"), (4.85, "rests")]}),
]  # fmt: skip


def portrait(people, kind, way, who, coat, state, size=(56, 60), foot=(28, 44)):
    """One person alone on grass, on a bench for a sitter and on sand for a child."""
    scene = Scene(ground().crop((0, 156, size[0], 156 + size[1])) if kind != "child" else Image.new("RGBA", size, SAND))
    at = (foot[0], foot[1] - (6 if kind == "child" else 0))
    layers = people.layers(kind, way, who, coat, state)
    shadow, anchor = people.shadow(kind, way, who, state[0])
    scene.shade(shadow, at, anchor)
    if kind == "sitter":
        Bench(at, way).put(scene, people, [(0, layers)])
    else:
        scene.stands(at[1], at, layers)
    return scene.drawn()


def each_alone(people, out):
    """Every motion alone, four times as large as the pictures are."""
    frames, at_rest = [], {"sitter": "rests", "stander": "weight_left", "child": "digs_1"}
    cell = (56 * 4, 60 * 4 + 28)
    for number in range(6 * FPS):
        page = Image.new("RGB", (cell[0] * 4, cell[1] * 2), PAPER)
        for place, (name, kind, who, coat, way, moments) in enumerate(ALONE):
            state = []
            for part, calm in (("pose", at_rest[kind]), ("breath", False), ("look", "open")):
                state.append([w for t, w in moments.get(part, [(0.0, calm)]) if t <= number / FPS + 1e-6][-1])
            one = labelled(grown(portrait(people, kind, way, who, coat, tuple(state)), 4), name)
            page.paste(one, (cell[0] * (place % 4), cell[1] * (place // 4)))
        frames.append(page)
    clip(frames, out / "3-each-motion-alone-2.webp")


SAYS = {"south": "From the front", "east": "Facing right", "west": "Facing left", "north": "From behind"}


def grid(cells, columns, times, size, left=0, labels=()):
    """Rows of named pictures."""
    high, wide = size[1] * times + 24, size[0] * times
    rows = math.ceil(len(cells) / columns)
    page = Image.new("RGB", (left + wide * columns, high * rows), PAPER)
    pen, font = ImageDraw.Draw(page), ImageFont.load_default(15)
    for number, (name, picture) in enumerate(cells):
        x, y = left + wide * (number % columns), high * (number // columns)
        pen.text((x + wide / 2, y + 12), name, fill=INK, font=font, anchor="mm")
        page.paste(grown(picture, times).convert("RGB"), (x, y + 24))
    for row, label in enumerate(labels):
        pen.text((6, high * row + high / 2), label, fill=INK, font=font, anchor="lm")
    return page


def saved(page, path):
    page.save(path, optimize=True)
    print(f"{path.name}: {page.size}, {path.stat().st_size / 1e6:.2f} MB")


POSES = {
    "sitter": [("rests", "Rests"), ("rests+", "Rests, breathes in"), ("leans", "Leans"), ("leans+", "Leans, breathes in"),
               ("crosses", "Legs crossed"), ("crosses+", "Crossed, breathes in"), ("to_lean_1", "To lean 1"),
               ("to_lean_2", "To lean 2"), ("to_lean_3", "To lean 3"), ("to_cross_1", "To cross 1"),
               ("to_cross_2", "To cross 2"), ("to_cross_3", "To cross 3")],
    "stander": [("weight_right", "On the right leg"), ("weight_right+", "and breathes in"), ("stands", "On both"),
                ("stands+", "and breathes in"), ("weight_left", "On the left leg"), ("weight_left+", "and breathes in")],
    "child": [("digs_1", "Digs 1"), ("digs_2", "Digs 2"), ("digs_3", "Digs 3"), ("digs_4", "Digs 4"),
              ("smooths_1", "Smooths 1"), ("smooths_2", "Smooths 2"), ("smooths_3", "Smooths 3")],
}  # fmt: skip
LOOKS = [("open", "Looks ahead"), ("shut", "Blinks"), ("left", "Turns left"), ("right", "Turns right")]


def sheets(people, out, kinds):
    """Every pose of every kind from four sides, by its name."""
    wears = {"sitter": ("brown", "moss"), "stander": ("gray", "sand"), "child": ("fair", "blue")}
    if "sitter" in kinds:
        cells = []
        for part, way in itertools.product((POSES["sitter"][:6], POSES["sitter"][6:]), SAYS):
            cells += [(says, portrait(people, "sitter", way, *wears["sitter"], (pose.rstrip("+"), pose.endswith("+"), "open")))
                      for pose, says in part]  # fmt: skip
        saved(grid(cells, 6, 3, (56, 60), 120, list(SAYS.values()) * 2), out / "5-sitting-2.png")
    if "stander" in kinds:
        cells = []
        for who, coat in (("gray", "sand"), ("curls", "steel")):
            for way in SAYS:
                cells += [(says, portrait(people, "stander", way, who, coat, (pose.rstrip("+"), pose.endswith("+"), "open")))
                          for pose, says in POSES["stander"]]  # fmt: skip
        saved(grid(cells, 6, 3, (56, 60), 120, list(SAYS.values()) * 2), out / "6-standing.png")
    if "child" in kinds:
        cells = []
        for way in SAYS:
            cells += [(says, portrait(people, "child", way, *wears["child"], (pose, False, "open")))
                      for pose, says in POSES["child"]]  # fmt: skip
        saved(grid(cells, 7, 3, (56, 60), 120, list(SAYS.values())), out / "7-playing.png")


def who_they_are(people, out, kinds):
    """Everybody at the size on screen and larger, then their heads, every look from every side."""
    rows = []
    for who, coat in (("brown", "moss"), ("gray", "brown"), ("long", "blue"), ("curls", "tan")):
        cells = [("Sits", portrait(people, "sitter", "south", who, coat, ("rests", False, "open")))]
        if "stander" in kinds:
            cells.append(("Stands", portrait(people, "stander", "south", who, coat, ("weight_left", False, "open"))))
        rows += [(f"{says}", one) for says, one in cells]
    if "child" in kinds:
        rows += [("Plays", portrait(people, "child", "south", "fair", "blue", ("digs_2", False, "open"))),
                 ("Plays", portrait(people, "child", "south", "tails", "plum", ("smooths_1", False, "open")))]  # fmt: skip
    cells = []
    for who in ("brown", "gray", "long", "curls", *(("fair", "tails") if "child" in kinds else ())):
        for way in ("south", "east", "north"):
            for look, says in LOOKS:
                if way == "north" and look == "shut":
                    continue
                piece = Image.new("RGBA", (18, 24), GRASS)
                piece.alpha_composite(people.picture(f"head_{way}_{who}_{look}"))
                cells.append((says, piece))
    above = grid(rows, 5, 4, (56, 60))
    below = grid(cells, 11, 5, (18, 24))
    page = Image.new("RGB", (max(above.width, below.width), above.height + below.height + 16), PAPER)
    page.paste(above, (0, 0))
    page.paste(below, (0, above.height + 16))
    saved(page, out / "4-who-they-are-2.png")


def counted(people):
    """What a person costs: how often anything of them is drawn anew, and which part, a second, over ten minutes."""
    made, long = {}, 600
    for kind, ways in (("sitter", "south"), ("stander", "south"), ("child", "south")):
        who = "tails" if kind == "child" else "gray"
        total = {"any": 0, "coat": 0, "trim": 0, "head": 0, "head moved alone": 0}
        for seed in range(6):
            clock = Clock(kind, seed, long, False, None if kind != "child" else ("digs", "smooths")[seed % 2])
            moments = sorted(
                {t for part in (clock.pose, clock.breath, clock.look) for t, _what in part if 0.0 < t < long}
            )
            before = people.names(kind, ways, who, clock.state(0.0))
            for at in moments:
                now = people.names(kind, ways, who, clock.state(at))
                changed = [a != b for a, b in zip(before, now, strict=True)]
                total["any"] += any(changed[:3]) or changed[3]
                for part, change in zip(("coat", "trim", "head"), changed, strict=False):
                    total[part] += change
                total["head moved alone"] += changed[3] and not changed[2]
                before = now
        made[kind] = {part: round(n / long / 6, 2) for part, n in total.items()}
        print(f"{kind}, drawn anew a second: {made[kind]}")
    return made


def seen(people):
    """How many pixels of the picture each motion changes by more than a tenth of the range."""
    made = {}
    for name, kind, one, other in (
        ("blink, from the front", "stander", ("stands", False, "open"), ("stands", False, "shut")),
        ("breath", "stander", ("stands", False, "open"), ("stands", True, "open")),
        ("head turned", "stander", ("stands", False, "open"), ("stands", False, "left")),
        ("weight on the other leg", "stander", ("weight_left", False, "open"), ("weight_right", False, "open")),
        ("breath, sitting", "sitter", ("rests", False, "open"), ("rests", True, "open")),
        ("blink of a child", "child", ("digs_1", False, "open"), ("digs_1", False, "shut")),
        ("stroke of the shovel", "child", ("digs_1", False, "open"), ("digs_3", False, "open")),
        ("stroke of the hands", "child", ("smooths_2", False, "open"), ("smooths_3", False, "open")),
    ):
        for way in ("south", "east"):
            who = "fair" if kind == "child" else "gray"
            pair = [portrait(people, kind, way, who, "blue", state).convert("RGB") for state in (one, other)]
            apart = ImageChops.difference(*pair)
            many = sum(max(p) > 25 for p in apart.get_flattened_data())
            made[f"{name}, {way}"] = many
            print(f"{name}, facing {way}: {many} pixels change")
    return made


def in_step():
    """For how much of the clip two people of one kind have the same pose, breath and look."""
    times = [n / FPS for n in range(FPS * SECONDS)]
    for one, other in itertools.combinations(THERE, 2):
        if one.kind == other.kind:
            same = sum(one.clock.state(t) == other.clock.state(t) for t in times) / len(times)
            print(f"{one.kind}, {one.who} and {other.who}: the same picture for {same:.0%} of the clip")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parts = ("park", "alone", "sheets", "counts")
    parser.add_argument("--renders", type=Path, required=True, help="the folder people.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="the game's park people at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="+", choices=parts, default=parts, help="some of what is written (all)")
    options = parser.parse_args()
    people = People(options.renders)
    options.out.mkdir(parents=True, exist_ok=True)
    kinds = ("sitter", "stander", "child")
    if "sheets" in options.only:
        sheets(people, options.out, kinds)
        who_they_are(people, options.out, kinds)
    if "counts" in options.only:
        counted(people)
        seen(people)
        in_step()
    if "alone" in options.only:
        each_alone(people, options.out)
    if "park" in options.only:
        the_park(people, options.today, options.out)


if __name__ == "__main__":
    main()
