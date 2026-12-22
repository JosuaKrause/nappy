"""The firefighters' arrival with the door of the man who gets out on the viewer's side, and the police car letting its man out.

    uv run python arrival.py --doors DIR --loops DIR --street DIR --men DIR --out DIR [--clip NAME]... [--still SECONDS]...

Run from the root of the repository. The arrival is `arrival.py` of `crisp-toad-the-fire-in-the-new-fronts-2026-12-22`, run from
there and changed in nothing: the house and its fire, the truck, the men, the hose and their ways are its own, and so are its
options. `--doors` is what `patches.py` wrote. What differs: the driver's door opens as the truck stands, he is there as it is
open, and it shuts behind him; he stands clear of its leaf, and the man beside him, whom the truck hides, leaves with him, so
that nobody is out and still in his seat. No other door opens. `--a` and `--b` are the two ways a door on
hinges may open: shut or open with nothing between, and with one half open picture between.

`--police DIR` writes the clip of the police car instead, and with `--van` that of the unmarked van, whose door slides: DIR holds the police car heading west as `police.py` rendered it. Its street
is the same pictures of the running game, with the front the game draws.
"""

import importlib.util
import json
import math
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

# Two ways a door on hinges may open: `a` shut or open with nothing between, `b` one half open picture between.
WAY = "b" if "--b" in sys.argv else "a"
VAN = "--van" in sys.argv
sys.argv = [word for word in sys.argv if word not in ("--a", "--b", "--van")]
PICTURES = 5 if VAN else 2  # the last one is open
SWING = 0.3 if VAN else 0.15 if WAY == "b" else 0.0  # how long it is on its way
THERE_AFTER = SWING if VAN else 0.2  # he is there so long after it starts to open
SHUT_AFTER = 0.4  # and it starts to shut so long after he left
OUT = 0.8  # when the driver is there, in seconds after the truck stands
OPENS, SHUTS = OUT - THERE_AFTER, OUT + arrival.LOOKS + SHUT_AFTER
STANDS = -67.0  # where along the truck he stands, clear of the open leaf
arrival.LAYOUT["arrival"]["second"]["after"] = arrival.LAYOUT["arrival"]["lead"]["after"] = OUT
arrival.LAYOUT["arrival"]["second"]["way"][0][0] = STANDS


def door(t, opens, shuts):
    """Which picture of a door shows that starts to open and to shut then: 0 is shut. The ones on its way share the time."""
    t += 1e-6
    if opens <= t < opens + SWING:
        return 1 + math.floor((t - opens) / SWING * (PICTURES - 1))
    if shuts <= t < shuts + SWING:
        return PICTURES - 1 - math.floor((t - shuts) / SWING * (PICTURES - 1))
    return PICTURES if opens <= t < shuts else 0


class Doors:
    """The patches, each a piece laid over the shut vehicle."""

    def __init__(self, folder):
        self.folder = folder
        self.places = json.loads((folder / "doors.json").read_text(encoding="utf-8"))

    def laid(self, vehicle, way, which, step, corner, down):
        if step == 0:
            return []
        x, y, _wide, _high = self.places[vehicle][way][which]
        picture = arrival.opened(self.folder / vehicle / f"{vehicle}_{way}_{which}_{step}.png")
        return [arrival.Laid(down, picture, corner[0] + x, corner[1] + y)]


class Truck(arrival.Truck):
    def __init__(self, doors):
        super().__init__()
        self.doors, self.since = doors, 0.0

    def laid(self, away, manned):
        # The front seats are empty from the frame the door starts to open: who sat there is on his way out.
        made = super().laid(away, manned and self.since < OPENS - 1e-6)
        step, corner = door(self.since, OPENS, SHUTS), (made[1].x, made[2].y)
        return made + self.doors.laid("fire_truck", "west", "left_front", step, corner, arrival.NEAR_SIDE)


class Scene(arrival.Scene):
    doors = None

    def __init__(self, street, men):
        super().__init__(street, men)
        self.truck = Truck(self.doors)

    def drawn(self, t):
        self.truck.since = t - arrival.STOPS
        return super().drawn(t)


# ------------------------------------------------------------------------------ the police car ---

MAN = Path("art/illustrated/policeman")
FEET = (22, 43)  # the point his picture stands on
CAR = {"stops": 1.6, "opens": 1.8, "back": 5.6, "leaves": 6.8, "ends": 8.4}
SETS_OFF = CAR["opens"] + THERE_AFTER + 1.0  # his second with his hand up
# How far from its middle he stands, along it and out of it: behind the leaf of the car's door, before the van's opening.
BY, OFF = (-4.0, 36.0) if VAN else (-4.0, 30.9)
PACE = 130.0 if VAN else 74.0
RUN, STRIDE = 105.0, 56.0
SPOT = (-BY, OFF * 0.643)
VIEW = (175, 95, 465, 335)


class Car:
    """The police car or, from its own folder, the unmarked van, heading west."""

    def __init__(self, folder, doors):
        self.doors, self.name, self.which = doors, "police_car", "left_front"
        self.roll, self.down = math.tau * 9.1 / 15, 13.0
        if VAN:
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
    """The policeman: at the door, his hand up for his second, his run down the street, and the way back."""
    out, sets_off, back = CAR["opens"] + THERE_AFTER, SETS_OFF, CAR["back"]
    if t < out - 1e-6 or t >= back + THERE_AFTER - 1e-6:
        return []
    turns = (sets_off + back) / 2
    if t < sets_off:
        pose, (x, y) = ("stand_south" if t < out + 0.15 else "alert_south-west"), SPOT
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

    def drawn(t):
        if t < CAR["back"] - 1e-6:
            step = door(t, CAR["opens"], SETS_OFF + SHUT_AFTER)
        else:
            step = door(t, CAR["back"], CAR["back"] + THERE_AFTER + SHUT_AFTER)
        him = man(t)
        scene.truck = type("Car", (), {"laid": staticmethod(lambda _a, _b: car.laid(away(t), step) + him)})
        scene.arrival = type("Nobody", (), {"things": staticmethod(lambda _since: [])})
        return arrival.Scene.drawn(scene, t)

    for t in options["--still"]:
        arrival.ruled(drawn(t), VIEW, 3).save(options["--out"] / f"police-{t:05.2f}.png")
    if options["--still"]:
        return
    frames = [arrival.cut(drawn(n / arrival.FPS), VIEW) for n in range(round(CAR["ends"] * arrival.FPS))]
    arrival.keep(frames, options["--out"] / ("unmarked-van.webp" if VAN else f"police-car-{WAY}.webp"), 128, [])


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
    arrival.CLIPS = {f"{name}-{WAY}": told for name, told in arrival.CLIPS.items()}
    arrival.Scene = Scene
    fronts.main()


if __name__ == "__main__":
    main()
