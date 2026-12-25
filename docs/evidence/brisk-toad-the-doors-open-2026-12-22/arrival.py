"""The firefighters' arrival with the door of the man who gets out on the viewer's side, and the others letting their men out.

    uv run python arrival.py --doors DIR --loops DIR --street DIR --men DIR --out DIR [--clip NAME]... [--still SECONDS]...

Run from the root of the repository. The arrival is `arrival.py` of `crisp-toad-the-fire-in-the-new-fronts-2026-12-22`, run from
there and changed in nothing: the house and its fire, the truck, the men, the hose and their ways are its own, and so are its
options. `--doors` is what `patches.py` wrote. What differs: the driver's door opens, he sits behind it until the picture in
which he stands beside it, and it begins to shut in that picture; he stands clear of its leaf, and the man beside him, whom the
truck hides, leaves with him. Both sit there in the coat and the helmet they wear outside. No other door opens. Which
picture of a door shows, and from when somebody is through it, is what the rule of the doors answers when this script asks it
in Godot (`ask_doors.gd`, beside it; `GODOT` names the binary where `godot` is not on the path); the numbers the script lays
the men by it reads from `src/events/data/vehicle_door.gd`.

`--police DIR` writes the clip of the police car instead, DIR being what `police.py` rendered, with `--van` that of the
unmarked van, whose door slides, and with `--riot` that of the riot van, which stands and lets two men out together, DIR being
its pictures in its own folder. In each the door begins to shut as soon as somebody is out of the vehicle, or in it. Their
street is the same pictures of the running game, with the front the game draws.
"""

import importlib.util
import json
import math
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
FRONTS = HERE.parent / "crisp-toad-the-fire-in-the-new-fronts-2026-12-22" / "arrival.py"
spec = importlib.util.spec_from_file_location("fronts", FRONTS)
fronts = importlib.util.module_from_spec(spec)
sys.modules["fronts"] = fronts
spec.loader.exec_module(fronts)
arrival = fronts.arrival

RIOT = "--riot" in sys.argv
VAN = "--van" in sys.argv or RIOT  # its door slides
sys.argv = [word for word in sys.argv if word not in ("--van", "--riot")]
RULE = Path("src/events/data/vehicle_door.gd").read_text(encoding="utf-8")


def told(name):
    """A number of the rule every vehicle's doors go by."""
    return float(re.search(rf"^const {name} := ([\d.]+)$", RULE, re.MULTILINE)[1])


THROUGH = told("SLIDE_TAKES") if VAN else told("THROUGH_AFTER")  # he is through it so long after it starts to open
REACH = 9.0  # how far a man reaches round his feet
# from one man to the other, of two who stand before a door
SIDE_BY = max(told("TWO_APART"), 2 * REACH + told("CLEAR"))
OUT = 0.8  # when the driver is there, in seconds after the truck stands: as long as his arrival has him wait
STANDS = -67.0  # where along the truck he stands, clear of the open leaf
# A hair early, so that the arrival, which sums the same times, shows him in the picture the rule has him through in.
arrival.LAYOUT["arrival"]["second"]["after"] = arrival.LAYOUT["arrival"]["lead"]["after"] = OUT - 1e-6
arrival.LAYOUT["arrival"]["second"]["way"][0][0] = STANDS


def asked(look, pictures, zero, *opens):
    """For each of a clip's pictures, which picture of the door shows and whether somebody is through it, as the rule of
    the doors answers (`ask_doors.gd`): the vehicle is `look`, heading west, picture `n` is at `n / FPS - zero` seconds, and
    the door begins to open at each of `opens`."""
    godot = os.environ.get("GODOT") or shutil.which("godot")
    scene = f"res://{(HERE / 'ask_doors.tscn').relative_to(Path.cwd()).as_posix()}"
    words = [godot, "--headless", "--path", ".", scene, "--", look, arrival.FPS, pictures, zero, *opens]
    run = subprocess.run([str(word) for word in words], check=True, capture_output=True, text=True)
    answers = [line.split()[2:] for line in run.stdout.splitlines() if line.startswith("door ")]
    if len(answers) != pictures:
        sys.exit(f"the rule of the doors did not answer:\n{run.stdout}{run.stderr}")
    return [(int(step), through == "true") for step, through in answers]


class Doors:
    """The patches, each a piece laid over the shut vehicle."""

    def __init__(self, folder):
        self.folder = folder
        self.places = json.loads((folder / "doors.json").read_text(encoding="utf-8"))

    def laid(self, vehicle, way, which, step, corner, down):
        if step == 0:
            return []
        x, y, _wide, _high = self.places[vehicle][way][which]
        picture = arrival.opened(self.folder / vehicle / f"{vehicle.removesuffix('_manned')}_{way}_{which}_{step}.png")
        return [arrival.Laid(down, picture, corner[0] + x, corner[1] + y)]


class Truck(arrival.Truck):
    def __init__(self, doors):
        super().__init__()
        # The door is asked for up to a second past his getting out, by when it is shut and stays so.
        self.doors, self.picture = doors, 0
        self.door = asked("FIRE_ENGINE", round((arrival.STOPS + OUT + 1.0) * arrival.FPS), arrival.STOPS, OUT - THROUGH)

    def laid(self, away, manned):
        # The empty truck, and over it who sits in front, behind the open door too until the picture he stands outside in.
        made = super().laid(away, False)
        called = "fire_truck"
        if manned:
            called = "fire_truck_manned"
            x, y, _wide, _high = self.doors.places[called]["west"]["seated"]
            seated = arrival.opened(self.doors.folder / called / "fire_truck_west_seated.png")
            made.append(arrival.Laid(arrival.NEAR_SIDE, seated, made[1].x + x, made[1].y + y))
        step, corner = self.door[min(self.picture, len(self.door) - 1)][0], (made[1].x, made[2].y)
        return made + self.doors.laid(called, "west", "left_front", step, corner, arrival.NEAR_SIDE)


class Scene(arrival.Scene):
    doors = None

    def __init__(self, street, men):
        super().__init__(street, men)
        self.truck = Truck(self.doors)

    def drawn(self, t):
        self.truck.picture = round(t * arrival.FPS)
        return super().drawn(t)


# ------------------------------------------------------------------------------ the police car ---

MAN = Path("art/illustrated/policeman")
FEET = (22, 43)  # the point his picture stands on
CAR = {"stops": 1.6, "opens": 1.8, "back": 5.6, "leaves": 6.8, "ends": 8.4}
if RIOT:  # it stands there from the start and nobody goes back in
    CAR = {"stops": 0.0, "opens": 0.6, "back": 9.0, "leaves": 9.0, "ends": 4.4}
SETS_OFF = CAR["opens"] + THROUGH + 1.0  # after the second with a hand up
# How far from its middle he stands, along it and out of it: behind the leaf of the car's door, before a van's opening.
BY, OFF = (0.0, 40.2) if RIOT else (-4.0, 36.0) if VAN else (-4.0, 30.9)
PACE = 130.0 if VAN else 74.0
RUN, STRIDE = 105.0, 56.0
SPOT = (-BY, OFF * 0.643)
VIEW = (175, 95, 465, 335)


class Car:
    """The police car or, from its own folder, one of the vans, heading west."""

    def __init__(self, folder, doors):
        self.doors, self.name, self.which = doors, "police_car", "left_front"
        self.roll, self.down = math.tau * 9.1 / 15, 13.0
        if RIOT:
            self.name, self.which, self.down = "riot_van", "left_side", 17.0
            self.wheels = [arrival.opened(folder / "riot_van_west.png")] * 3
        elif VAN:
            self.name, self.which, self.roll, self.down = "unmarked_van", "left_side", math.tau * 9.6 / 15, 16.5
            self.wheels = []
            for step in ("", "_1", "_2"):
                made = arrival.opened(folder / "unmarked_van_west_body.png")
                made.alpha_composite(arrival.opened(folder / f"unmarked_van_west_wheels{step}.png"))
                self.wheels.append(made)
        else:
            self.wheels = [arrival.opened(folder / f"police_car_west_{n}.png") for n in range(3)]
        self.shadow = arrival.opened(folder / f"shadow/{self.name}_west.png")
        report = json.loads((folder / "report.json").read_text(encoding="utf-8"))["shadow"]
        self.middle, self.anchor = report["middle"]["west"], report["anchor"]

    def laid(self, away, step):
        shown = self.wheels[math.floor(-away / self.roll + 1e-9) % 3]
        corner = away - shown.width / 2, self.middle - shown.height
        return [
            arrival.Laid(self.down - 1.0, self.shadow, away - self.anchor[0], self.middle - self.anchor[1], True),
            arrival.Laid(self.down, shown, *corner),
            *self.doors.laid(self.name, "west", self.which, step, corner, self.down),
        ]


def man(t):
    """The policeman, while he is outside: at the door, his hand up for his second from the picture he is first seen in,
    his run down the street, and the way back."""
    sets_off, back = SETS_OFF, CAR["back"]
    turns = (sets_off + back) / 2
    if t < sets_off:
        pose, (x, y) = "alert_south-west", SPOT
    elif t < back:
        gone = (t - sets_off if t < turns else back - t) * RUN * 0.7071
        x, y = SPOT[0] - gone, SPOT[1] + gone * 0.643
        frame = math.floor((t - sets_off) * RUN / STRIDE * 8) % 8
        pose = f"sprint_{'south-west' if t < turns else 'north-east'}_{frame}"
    else:
        pose, (x, y) = "stand_north", SPOT
    cast = arrival.opened(MAN.parent / "long-shadows" / f"policeman_{pose}.png")
    return [
        arrival.Laid(y - 0.5, cast, x - 35, y - 6, True),
        arrival.Laid(y, arrival.opened(MAN / f"{pose}.png"), x - FEET[0], y - FEET[1]),
    ]


def two(t):
    """The riot van's men, while they are outside: both are there in the same picture, side by side before the door with a hand up, and both run."""
    made = []
    for side in (-0.5, 0.5):
        x, y = SPOT[0] + SIDE_BY * side, SPOT[1]
        pose = "alert_south-west"
        if t >= SETS_OFF:
            gone = (t - SETS_OFF) * RUN
            pose = f"sprint_south-west_{math.floor(gone / STRIDE * 8) % 8}"
            x, y = x - gone * 0.7071, y + gone * 0.7071 * 0.643
        cast = arrival.opened(MAN.parent / "long-shadows" / f"policeman_{pose}.png")
        made += [
            arrival.Laid(y - 0.5, cast, x - 35, y - 6, True),
            arrival.Laid(y, arrival.opened(MAN / f"{pose}.png"), x - FEET[0], y - FEET[1]),
        ]
    return made


def police(options, doors):
    """The clip of the police car: it drives up, its door opens, he is there, he runs, and all of it back."""
    street, car = arrival.Street(options["--street"]), Car(options["--police"], doors)

    def away(t):
        if t < CAR["stops"]:
            left = CAR["stops"] - t
            return PACE * 0.4 + PACE * (left - 0.8) if left > 0.8 else PACE / 0.8 * left * left / 2
        gone = max(0.0, t - CAR["leaves"])
        return -(PACE / 0.8 * gone * gone / 2 if gone < 0.8 else PACE * 0.4 + PACE * (gone - 0.8))

    scene = object.__new__(arrival.Scene)
    scene.street = street

    count = round(CAR["ends"] * arrival.FPS)
    look = "RIOT_VAN" if RIOT else "UNMARKED_VAN" if VAN else "POLICE_CAR"
    told_of_door = asked(look, max([count] + [round(t * arrival.FPS) + 1 for t in options["--still"]]), 0.0,
                         CAR["opens"], CAR["back"])

    def drawn(t):
        step, through = told_of_door[round(t * arrival.FPS)]
        outside = through != (t >= CAR["back"] - 1e-6)  # once he is through it on his way back, he is in
        him = (two(t) if RIOT else man(t)) if outside else []
        scene.truck = type("Car", (), {"laid": staticmethod(lambda _a, _b: car.laid(away(t), step) + him)})
        scene.arrival = type("Nobody", (), {"things": staticmethod(lambda _since: [])})
        return arrival.Scene.drawn(scene, t)

    for t in options["--still"]:
        arrival.ruled(drawn(t), VIEW, 3).save(options["--out"] / f"police-{t:05.2f}.png")
    if options["--still"]:
        return
    frames = [arrival.cut(drawn(n / arrival.FPS), VIEW) for n in range(count)]
    called = "riot-van" if RIOT else "unmarked-van" if VAN else "police-car"
    arrival.keep(frames, options["--out"] / f"{called}.webp", 128, [])


def taken(name):
    """Takes one of this script's own options out of the arguments."""
    if name not in sys.argv:
        return None
    at = sys.argv.index(name)
    value = Path(sys.argv[at + 1])
    del sys.argv[at : at + 2]
    return value


def main():
    if "--help" in sys.argv or "-h" in sys.argv:
        print(__doc__)
        return
    doors, folder = Doors(taken("--doors")), taken("--police")
    if folder:
        stills = [float(sys.argv[n + 1]) for n, word in enumerate(sys.argv) if word == "--still"]
        given = {name: Path(sys.argv[sys.argv.index(name) + 1]) for name in ("--street", "--out")}
        given["--out"].mkdir(parents=True, exist_ok=True)
        police({**given, "--police": folder, "--still": stills}, doors)
        return
    Scene.doors = doors
    arrival.Scene = Scene
    fronts.main()


if __name__ == "__main__":
    main()
