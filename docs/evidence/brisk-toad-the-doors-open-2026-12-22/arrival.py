"""The firefighters' arrival with the door of the man who gets out on the viewer's side, and the others letting their men out.

    uv run python arrival.py --doors DIR --loops DIR --street DIR --men DIR --out DIR [--clip NAME]... [--still SECONDS]...

Run from the root of the repository. The arrival is `arrival.py` of `crisp-toad-the-fire-in-the-new-fronts-2026-12-22`, run from
there and changed in nothing: the house and its fire, the truck, the men, the hose and their ways are its own, and so are its
options. `--doors` is what `patches.py` wrote. What differs: the driver's door opens, he sits behind it until the picture in
which he stands beside it, and it shuts behind him; he stands clear of its leaf, and the man beside him, whom the truck hides,
leaves with him. Both sit there in the coat and the helmet they wear outside. No other door opens. The doors' times are
those of `src/events/data/vehicle_door.gd`, read from it.

`--police DIR` writes the clip of the police car instead, DIR being what `police.py` rendered, with `--van` that of the
unmarked van, whose door slides, and with `--riot` that of the riot van, which stands and lets two men out one after the
other, DIR being its pictures in its own folder. Their street is the same pictures of the running game, with the front the
game draws.
"""

import importlib.util
import json
import math
import re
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


PICTURES = round(told("SLIDE_PICTURES")) if VAN else 1  # the last one is open
TRAVELS = told("SLIDE_TAKES") if VAN else 0.0  # how long it is on its way
THROUGH = told("SLIDE_TAKES") if VAN else told("THROUGH_AFTER")  # he is through it so long after it starts to open
NEXT = told("NEXT_AFTER")  # of two the second is there so long after the first, who has stepped aside by then
SHUTS = told("SHUTS_AFTER")  # and it starts to shut so long after he has gone from it
OUT = 0.8  # when the driver is there, in seconds after the truck stands: as long as his arrival has him wait
STANDS = -67.0  # where along the truck he stands, clear of the open leaf
arrival.LAYOUT["arrival"]["second"]["after"] = arrival.LAYOUT["arrival"]["lead"]["after"] = OUT
arrival.LAYOUT["arrival"]["second"]["way"][0][0] = STANDS


def opening(seconds):
    """Which picture of a door shows so long after it began to open: `VehicleDoor.opening()`."""
    seconds += 1e-6
    if seconds < 0.0 or seconds >= TRAVELS:
        return 0 if seconds < 0.0 else PICTURES
    return 1 + math.floor(seconds / TRAVELS * (PICTURES - 1))


def door(t, opens, shuts):
    """Which picture of a door shows that starts to open and to shut then: 0 is shut."""
    return opening(t - opens) if t < shuts - 1e-6 else PICTURES - opening(t - shuts)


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
        self.doors, self.since = doors, 0.0

    def laid(self, away, manned):
        # The empty truck, and over it who sits in front, behind the open door too until the picture he stands outside in.
        made = super().laid(away, False)
        called = "fire_truck"
        if manned:
            called = "fire_truck_manned"
            x, y, _wide, _high = self.doors.places[called]["west"]["seated"]
            seated = arrival.opened(self.doors.folder / called / "fire_truck_west_seated.png")
            made.append(arrival.Laid(arrival.NEAR_SIDE, seated, made[1].x + x, made[1].y + y))
        step, corner = door(self.since, OUT - THROUGH, OUT + arrival.LOOKS + SHUTS), (made[1].x, made[2].y)
        return made + self.doors.laid(called, "west", "left_front", step, corner, arrival.NEAR_SIDE)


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
if RIOT:  # it stands there from the start and nobody goes back in
    CAR = {"stops": 0.0, "opens": 0.6, "back": 9.0, "leaves": 9.0, "ends": 4.4}
SETS_OFF = CAR["opens"] + THROUGH + (NEXT if RIOT else 0.0) + 1.0  # after his second with his hand up
# How far from its middle he stands, along it and out of it: behind the leaf of the car's door, before a van's opening.
BY, OFF = (0.0, 40.2) if RIOT else (-4.0, 36.0) if VAN else (-4.0, 30.9)
ASIDE = 19.0  # how far the first of two steps toward the nose, out of the way of the second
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
    """The policeman: at the door, his hand up for his second, his run down the street, and the way back."""
    out, sets_off, back = CAR["opens"] + THROUGH, SETS_OFF, CAR["back"]
    if t < out - 1e-6 or t >= back + THROUGH - 1e-6:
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


def two(t):
    """The riot van's men: the first is there and steps aside, the second comes after him, both hands go up, and both run."""
    made = []
    for before, aside in ((0, ASIDE), (1, 0.0)):
        out, both = CAR["opens"] + THROUGH + NEXT * before, CAR["opens"] + THROUGH + NEXT
        if t < out - 1e-6:
            continue
        x, y = SPOT[0] - aside, SPOT[1]
        pose = shade = "alert_south-west"
        if t < both - 1e-6:
            x = SPOT[0] - aside * (t - out) / NEXT
            frame = math.floor((t - out) * aside / NEXT / 36.0 * 32) % 32
            pose, shade = f"walk_west_{frame}", f"walk_west_{frame // 2}"  # a shadow for every other one
        elif t >= SETS_OFF:
            gone = (t - SETS_OFF) * RUN
            pose = shade = f"sprint_south-west_{math.floor(gone / STRIDE * 8) % 8}"
            x, y = x - gone * 0.7071, y + gone * 0.7071 * 0.643
        cast = arrival.opened(MAN.parent / "long-shadows" / f"policeman_{shade}.png")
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

    def drawn(t):
        if t < CAR["back"] - 1e-6:
            step = door(t, CAR["opens"], SETS_OFF + SHUTS)
        else:
            step = door(t, CAR["back"], CAR["back"] + THROUGH + SHUTS)
        him = two(t) if RIOT else man(t)
        scene.truck = type("Car", (), {"laid": staticmethod(lambda _a, _b: car.laid(away(t), step) + him)})
        scene.arrival = type("Nobody", (), {"things": staticmethod(lambda _since: [])})
        return arrival.Scene.drawn(scene, t)

    for t in options["--still"]:
        arrival.ruled(drawn(t), VIEW, 3).save(options["--out"] / f"police-{t:05.2f}.png")
    if options["--still"]:
        return
    frames = [arrival.cut(drawn(n / arrival.FPS), VIEW) for n in range(round(CAR["ends"] * arrival.FPS))]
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
