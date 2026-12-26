"""Models a child who swings and the one who pushes it, and renders them, the seat they move and all their shadows.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python swinging.py -- --out DIR [--card]

The child is the parks' (`people.py` of `jolly-penguin-the-parks-people-move-2026-12-19`: its measures, its two children, its
three pictures to a person) and the swings are the playground's (`square.py`'s, with the bright chains of `make_swing.py` of
`minty-ibis-the-playground-floor-2026-12-23`), both changed in nothing but the pose and what hangs where. What each part does
in the real thing, and what follows from it, is the list in this folder's `README.md`.

The western seat, its two chains and the child turn as one about the beam (`angle()`), as a pendulum of that length does.
`DIR/art/park-swings/` has the game's pictures and `DIR/art/long-shadows/swings_*.png` the shadows:

- `swings_taken.png`, the frame and the eastern seat, for while somebody has the western one;
- `seat_K.png`, the western seat on its chains, from `seat_0` the farthest back to the farthest ahead, cut at the beam;
- `swings_K_coat.png` and `swings_K_trim_WHO.png`, the child at each of a swing's pictures, from the farthest back on;
- `pushes_K_coat.png` and `pushes_K_trim_WHO.png`, who stands behind it;
- `places.json`, each group's canvas and ground point, and where the head goes on every coat.

Among the shadows `swings_swings_K.png` is who swings with the seat, and `swings_left_K.png` the seat of `seat_K.png` with nobody
on it, for while it swings out. Each holds only what falls beside the shadow of `swings_taken`, so that the two laid over each
other are never darker where they meet.
"""

import argparse
import importlib.util
import json
import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(EVIDENCE / "minty-ibis-the-playground-floor-2026-12-23"),
    str(EVIDENCE / "sandy-penguin-the-parks-things-as-pictures-2026-12-22"),
]

import make_swing  # noqa: E402
import render  # noqa: E402
from stand import C, S, Rendered, Scene, save, thing_picture  # noqa: E402

spec = importlib.util.spec_from_file_location(
    "people", EVIDENCE / "jolly-penguin-the-parks-people-move-2026-12-19" / "people.py"
)
people = importlib.util.module_from_spec(spec)
spec.loader.exec_module(people)

PICTURES = 32  # to one swing, forward and back
FARTHEST = 25.0  # how far the seat goes to either side, in degrees
BEAM = 56.0  # the height of the beam's middle, which everything turns about
SEAT_X = -15  # where the western seat hangs
PUSHES_FROM = 28.0  # how far behind the swings the one who pushes stands
WHO = tuple(people.SMALL)
ORIGIN = Vector((0.0, 0.0, BEAM))


def phase(k):
    """Where in its swing the picture `k` is, 0 at the farthest back."""
    return math.tau * k / PICTURES


def angle(k):
    """How far ahead the seat is at the picture `k`, in degrees: a pendulum's, slow at both ends."""
    return -FARTHEST * math.cos(phase(k))


# ---------------------------------------------------------------- the swings ---


class Sifted:
    """A scene that is handed only some of the playground's swings: the frame, and the seats at the sides asked for."""

    def __init__(self, scene, seats, frame):
        self.scene, self.seats, self.frame = scene, seats, frame

    def __getattr__(self, name):
        return getattr(self.scene, name)

    def wanted(self, points):
        if any(abs(x) > 25.0 for x, _y, _z in points) or min(z for _x, _y, z in points) > 52.0:
            return self.frame  # the rings on the beam with it
        return ("west" if points[0][0] < 0.0 else "east") in self.seats

    def tube(self, points, *rest):
        if self.wanted(points):
            self.scene.tube(points, *rest)

    def turned(self, at, *rest):
        if self.wanted([at]):
            self.scene.turned(at, *rest)

    def add(self, points, *rest):
        if self.wanted(points):
            self.scene.add(points, *rest)


def swings(scene, seats=("west", "east"), frame=True):
    """The playground's swings, or the parts of them that are asked for."""
    return make_swing.swing(Sifted(scene, seats, frame))


def seat(scene, degrees):
    """The western seat on its chains, turned ahead, to the south, about the beam."""
    swings(scene, seats=("west",), frame=False)
    turn = Matrix.Rotation(math.radians(-degrees), 3, "X")
    for key, (points, faces) in list(scene.parts.items()):
        if key[3] != "ground":
            scene.parts[key] = ([tuple(turn @ (Vector(p) - ORIGIN) + ORIGIN) for p in points], faces)


def swing_pictures(scratch, samples):
    """The swings with nobody's seat, and the western seat at each picture's angle, on canvases of their own."""
    scene = Scene()
    size = swings(scene, seats=("east",))
    small, _fine, at, _north = thing_picture(scene, scratch, samples, size)
    made = {"swings_taken": ("taken", small, at)}
    under_the_beam = BEAM * C - 1.9 - 0.7  # the beam's lower side with its line: what is over it is behind the beam
    for k in range(PICTURES // 2 + 1):
        scene = Scene()
        seat(scene, angle(k))
        small, _fine, at, _north = thing_picture(scene, scratch, samples, (SEAT_X - 11, -16, (22, 68)))
        small = small.copy()
        small[at[1] - np.arange(small.shape[0]) > under_the_beam] = 0.0
        made[f"seat_{k}"] = ("seat", small, (at[0] + SEAT_X, at[1]))  # placed by the ground under it
        print("made seat", k, flush=True)
    return made


# ---------------------------------------------------------------- the two children ---


def on_the_seat(k):
    """How a child sits on the seat while it still hangs straight down. It leans back and stretches the legs on the way
    ahead, and sits up and folds them on the way back: that is how a child keeps a swing going."""
    stretched = 0.5 + 0.5 * math.cos(phase(k) - math.radians(140.0))
    hips = Vector((-0.4, 0.0, 17.0))
    lean = 8.0 - 26.0 * stretched
    thigh, shin = math.radians(8.0), math.radians(-24.0 + 88.0 * stretched)
    knee = Vector((0.4, 0.0, -0.3)) + 4.85 * Vector((math.cos(thigh), 0.0, -math.sin(thigh)))
    down = Vector((math.sin(shin), 0.0, -math.cos(shin)))
    ankle = hips + knee + 4.55 * down
    toe = 2.2 * Vector((-down.z, 0.0, down.x))
    hand = hips.z + math.cos(math.radians(lean)) * 6.0 + 0.6  # on the chain, at the height of the breast
    legs = {"R": ((ankle.x, -1.9, ankle.z), (1.0, 0.0, 1.0)), "L": ((ankle.x, 1.9, ankle.z), (1.0, 0.0, 1.0))}
    arms = {"R": ((0.3, -5.2, hand), (-0.5, -0.8, -0.8)), "L": ((0.3, 5.2, hand), (-0.5, 0.8, -0.8))}
    return {"hips": tuple(hips), "lean": lean, "legs": legs, "arms": arms, "toes": dict.fromkeys("RL", tuple(toe))}


# The one behind: how far ahead the hips are and the body leans, and how far ahead, to the side and up the hands are.
PUSHES = (
    ("rests", 0.0, 2.0, (0.7, 4.5, 9.6)),
    ("lifts", 0.0, 1.0, (3.2, 3.9, 12.4)),
    ("ready", -0.5, -2.0, (4.2, 2.9, 16.0)),
    ("meets", -0.7, -4.0, (3.0, 2.8, 16.4)),
    ("pushes", 0.8, 9.0, (7.6, 2.7, 17.2)),
    ("pushed", 1.8, 17.0, (10.4, 2.6, 16.6)),
    ("lowers", 0.8, 8.0, (6.0, 3.7, 12.0)),
)


def behind(hips, lean, hand):
    """Standing with one foot ahead of the other, both where they are, and pushing with both hands."""
    x, y, z = hand
    legs = {"R": ((1.8, -1.8, 1.2), (1.0, -0.1, 0.0)), "L": ((-1.8, 1.8, 1.2), (1.0, 0.1, 0.0))}
    arms = {"R": ((x, -y, z), (-0.6, -0.8, -0.6)), "L": ((x, y, z), (-0.6, 0.8, -0.6))}
    toes = dict.fromkeys("RL", (2.2, 0.0, -0.2))
    return {"hips": (hips, 0.0, 10.3), "lean": lean, "legs": legs, "arms": arms, "toes": toes}


CANVASES = {"swings": ((34, 78), (17, 56)), "pushes": ((30, 40), (15, 32))}


def held(kind, k, who):
    """The parts of one of the two in a pose, facing +x, and the middle of the head."""
    if kind == "pushes":
        return people.child(behind(*PUSHES[k][1:]), who, "south")
    parts, middle = people.child(on_the_seat(k), who, "south")
    turn = Matrix.Translation(ORIGIN) @ Matrix.Rotation(math.radians(-angle(k)), 4, "Y") @ Matrix.Translation(-ORIGIN)
    over_the_neck = Vector((0.5, 0.0, 5.0 * people.CHILD["head"]))  # the head itself stays upright
    for part in parts:
        part.data.transform(turn)
    return parts, turn @ (middle - over_the_neck) + over_the_neck


def child_pictures(scratch):
    made, heads, solids = {}, {}, {}
    for kind, many in (("swings", PICTURES), ("pushes", len(PUSHES))):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        people.STUFF.clear()
        canvas, at = CANVASES[kind]
        stage = people.Stage((canvas, at), scratch)
        for k in range(many):
            for number, who in enumerate(WHO):
                parts, middle = held(kind, k, who)
                coat, trim = (one[::-1] for one in stage.seen(parts, people.owned(parts), "south"))
                made[f"{kind}_{k}_trim_{who}"] = (kind, trim, at)
                if not number:
                    made[f"{kind}_{k}_coat"] = (kind, coat, at)
                    heads[f"{kind}_{k}"] = people.facing_point(middle, "south")
                    top = people.head(who, "open", 0.0, people.CHILD["head"])
                    for part in top:
                        part.data.transform(Matrix.Translation(middle))
                    turn = Matrix.Rotation(math.radians(people.WAYS["south"]), 3, "Z")
                    solids[f"{kind}_{k}"] = [
                        ([tuple(turn @ v.co) for v in one.data.vertices], [tuple(f.vertices) for f in one.data.polygons])
                        for one in parts + top
                    ]
                    people.gone(top)
                people.gone(parts)
            print("made", kind, k, flush=True)
    return made, heads, solids


# ---------------------------------------------------------------- the shadows ---


def shadows(solids, scratch):
    """The shadow of the swings without the western seat, of who pushes, and of the seat with who swings beside the first."""
    fixtures = types.ModuleType("fixtures")
    fixtures.__file__ = str(render.FIXTURES)
    exec(compile(render.FIXTURES.read_text().rsplit("\nmain()", 1)[0], render.FIXTURES.name, "exec"), fixtures.__dict__)
    press = fixtures.without_its_last_line(fixtures.PRESS, "shadow")
    long = fixtures.without_its_last_line(fixtures.LONG, "long_shadows")

    def shape(parts):
        return fixtures.pressed(press, render.bench, parts, long.LENGTH)

    still = Scene()
    swings(still, seats=("east",))
    still = fixtures.solid(still)
    whole = {"taken": shape(still)}
    for name, k in [(f"swings_{k}", k) for k in range(PICTURES)] + [(f"left_{k}", k) for k in range(PICTURES // 2 + 1)]:
        moving = Scene()
        seat(moving, angle(k))
        rider = [([(x + SEAT_X, y, z) for x, y, z in points], faces) for points, faces in solids.get(name, [])]
        whole[name] = shape(still + fixtures.solid(moving) + rider)
    folder = scratch / "shadows"
    folder.mkdir(exist_ok=True)
    pushing = {name: shape(parts) for name, parts in solids.items() if name.startswith("pushes")}
    first, second = long.render_all(press, whole, folder), long.render_all(press, pushing, folder)
    alone = people.opened(folder / "taken.png")[..., 3]
    made = {"taken": ("taken", black(alone), first["anchor"])}
    at = (first["anchor"][0] + SEAT_X, first["anchor"][1])  # who swings is placed by the ground under the seat
    for name in whole:
        if name != "taken":
            together = people.opened(folder / f"{name}.png")[..., 3]
            made[name] = ("swings", black(np.clip((together - alone) / np.maximum(1.0 - alone, 1e-6), 0.0, 1.0)), at)
    for name in pushing:
        made[name] = ("pushes", black(people.opened(folder / f"{name}.png")[..., 3]), second["anchor"])
    return made


def black(alpha):
    """A shadow as the others are kept: white where there is any, as strong as it covers the pixel."""
    return np.dstack([np.ones((*alpha.shape, 3)) * (alpha > 0.0)[..., None], alpha])


# ---------------------------------------------------------------- the game's own ---


def installed(made, folder, named=""):
    """Cuts each group to the smallest canvas that holds all of it, and answers the canvases and their ground points."""
    folder.mkdir(parents=True, exist_ok=True)
    places = {}
    for group in dict.fromkeys(one[0] for one in made.values()):
        kept = {name: (pixels, at) for name, (of, pixels, at) in made.items() if of == group}
        used = np.max([pixels[..., 3] for pixels, _at in kept.values()], axis=0) > 0.0
        rows, columns = np.flatnonzero(used.any(axis=1)), np.flatnonzero(used.any(axis=0))
        top, left, foot, right = int(rows[0]), int(columns[0]), int(rows[-1]) + 1, int(columns[-1]) + 1
        for name, (pixels, at) in kept.items():
            save(pixels[top:foot, left:right], folder / f"{named}{name}.png")
            places[group] = {"canvas": [right - left, foot - top], "ground": [int(at[0]) - left, int(at[1]) - top]}
    return places


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="swinging.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel of the swings")
    parser.add_argument("--card", action="store_true", help="render the swings on the graphics card, through CUDA")
    options = parser.parse_args(given)
    Rendered.CARD = options.card
    out = options.out.resolve()
    scratch = out / "scratch"
    scratch.mkdir(parents=True, exist_ok=True)
    pictures = swing_pictures(scratch, options.samples)
    children, heads, solids = child_pictures(scratch)
    fallen = shadows(solids, scratch)
    places = {
        "pictures": installed(pictures | children, out / "art" / "park-swings"),
        "shadows": installed(fallen, out / "art" / "long-shadows", "swings_"),
        "heads": heads,
        "behind": round(PUSHES_FROM * S),
    }
    (out / "art" / "park-swings" / "places.json").write_text(json.dumps(places, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
