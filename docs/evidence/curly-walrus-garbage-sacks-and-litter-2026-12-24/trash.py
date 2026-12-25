"""The kit of trash: sacks alone and in heaps, and the litter that lies about. Every heap and every piece of litter is a picture of its own;
the middle of what it covers on the ground is at (0, 0, 0).

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python trash.py -- --out DIR [--only NAME ...] [--samples N]

`make.py` of `sandy-penguin-the-streets-furniture-2026-12-19` renders the pictures and works out the shadows, as it does for the bins; it is run
from there and changed in nothing. `finish.py` beside this file makes the shadows' pictures of them.
"""

import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(Path(__file__).resolve().parent), str(EVIDENCE / "spotted-stork-the-bin-filling-2026-12-20")]

import things  # noqa: E402
from bins import BLUE as BLUE_PAINT  # noqa: E402
from bins import DOWN, GREEN, KRAFT, PAPER, PAPER_DARK, RED, bottle, can, crumple, cup, flat, flat_box, lay, make  # noqa: E402
from sacks import BLACK, BLUE, DARK, TAU, WHITE, Heap, Sack  # noqa: E402

# ---------------------------------------------------------------------------------- sacks ---


def sack_a(scene):
    """Full, upright, its neck knotted."""
    heap = Heap()
    heap.drop(Sack(3, 7.6, 18.5))
    heap.build(scene)


def sack_b(scene):
    """Half full, sunk to one side."""
    heap = Heap()
    heap.drop(Sack(8, 8.2, 14.5, tilt=0.16, turn=-0.5, slack=1.0))
    heap.build(scene)


def sack_torn(scene):
    """Torn open toward the street, and what was in it on the ground before it."""
    heap = Heap()
    heap.drop(Sack(21, 8.0, 16.0, torn=True, at=(0.0, 4.0)))
    heap.build(scene)
    spill(scene, 0.0, -4.0)


def spill(scene, x, y):
    """What comes out of a tear at a point, and what rolled from it."""
    lay(scene, lambda s: crumple(s, PAPER, 2.6, 3), (x - 1.8, y + 2.2, 2.6), 0.4)
    lay(scene, lambda s: crumple(s, KRAFT, 2.5, 8), (x + 2.2, y + 2.4, 1.8), 1.0)
    lay(scene, lambda s: crumple(s, PAPER, 2.4, 5), (x + 0.4, y - 0.6, 0.0), 0.0)
    lay(scene, lambda s: cup(s, GREEN), (x - 5.2, y - 0.8, 0.0), 1.2, DOWN, 0.95)
    lay(scene, lambda s: can(s, BLUE_PAINT), (x + 5.6, y - 1.4, 0.0), -1.1, DOWN, 0.95)
    lay(scene, flat_box, (x - 0.8, y - 5.4, 0.0), 0.3, 0.0, 0.8)


def sacks_two(scene):
    """A full one, and one that leans on it."""
    heap = Heap()
    heap.drop(Sack(31, 7.6, 18.5, at=(-6.2, 1.5)))
    heap.drop(Sack(12, 7.2, 14.0, tilt=0.42, turn=2.9, slack=0.7, at=(7.0, -1.5)))
    heap.build(scene)


# ---------------------------------------------------------------------------------- heaps ---


def heap_of(places, turned):
    """Sacks where `places` says: across the street x is along the wall, and on a street running up it runs down the picture."""
    heap = Heap()
    for seed, along, out, wide, high, tilt, turn, tones, more in places:
        at = (out, -along) if turned else (along, out)
        heap.drop(Sack(seed, wide, high, tilt, turn, tones, at=at, **more))
    return heap


SMALL = [  # the sack's number, along the wall, out from it, its girth's half, its height, how it is tipped and where to, its skin
    (3, -13.5, 2.0, 7.6, 18.0, 0.05, 0.3, BLACK, {}),
    (5, 1.0, 3.0, 7.9, 17.0, 0.0, 0.0, DARK, {}),
    (17, 14.5, 1.0, 7.3, 15.5, 0.12, 0.2, BLACK, {"slack": 0.6}),
    (9, 7.0, -8.5, 6.4, 12.5, 0.2, -0.9, WHITE, {"slack": 0.6}),
    (8, -6.5, -8.0, 7.2, 13.5, 0.25, -1.9, BLACK, {"slack": 0.8}),
    (12, -5.5, 1.0, 7.0, 14.5, 1.25, 0.5, BLACK, {}),
]
BOARDS = [
    (41, -15.0, 3.0, 7.7, 18.0, 0.05, 2.9, BLACK, {}),
    (43, -1.0, 3.5, 7.4, 16.0, 0.0, 0.0, BLACK, {}),
    (44, -8.0, 1.0, 6.8, 14.0, 1.2, 0.2, DARK, {}),
]
LARGE_LONG = [-29.0, -15.5, -2.0, 11.5, 25.0]


def large(turned):
    """A heap that was not fetched for weeks: two rows at its foot and what was thrown on top."""
    chance, places = random.Random(6), []
    for k, along in enumerate(LARGE_LONG):
        places.append(
            (
                60 + k,
                along + chance.uniform(-1, 1),
                7.0,
                7.8,
                18.0,
                chance.uniform(0, 0.12),
                chance.uniform(0, TAU),
                DARK if k == 1 else BLACK,
                {"torn": turned and k == 4},
            )
        )
    for k, along in enumerate([-23.0, -9.0, 5.0, 19.0]):
        tones, more = (BLUE if k == 3 else BLACK), {"slack": chance.uniform(0.3, 0.8)}
        if k == 1 and not turned:
            more = {"torn": True}
        places.append((70 + k, along + chance.uniform(-1, 1), -7.0, 7.4, 14.5, chance.uniform(0.05, 0.2), -1.5, tones, more))
    for k, along in enumerate([-21.0, -8.0, 4.0, 17.0]):
        places.append(
            (
                80 + k,
                along,
                1.5 + chance.uniform(-1.5, 1.5),
                7.0,
                14.5,
                1.2 + chance.uniform(-0.2, 0.15),
                chance.uniform(0, TAU),
                DARK if k == 2 else BLACK,
                {},
            )
        )
    places.append((90, -3.0, 2.0, 6.8, 13.0, 1.1, 2.6, BLACK, {}))
    return heap_of(places, turned)


def small_across(scene):
    heap_of(SMALL, False).build(scene)


def small_up(scene):
    heap_of(SMALL, True).build(scene)


def boards_across(scene):
    heap_of(BOARDS, False).build(scene)
    lay(scene, things.bundle, (13.5, -0.5, 0.0), 0.10, -0.24)
    lay(scene, lambda s: things.bundle(s, 5, 13.0, 10.5, 4), (3.5, -7.5, 0.0), -0.12, -0.34)
    lay(scene, things.carton, (-9.0, -9.5, 0.0), 0.2)


def boards_up(scene):
    heap_of(BOARDS, True).build(scene)
    lay(scene, things.bundle, (0.0, 12.5, 0.0), 0.35, -0.2)
    lay(scene, things.carton, (-9.0, -5.5, 0.0), 0.35)


def large_across(scene):
    large(False).build(scene)
    lay(scene, things.chair, (39.0, 3.5, 0.0), -0.5, 0.16)
    spill(scene, -9.0, -15.5)


def large_up(scene):
    large(True).build(scene)
    lay(scene, things.chair, (-9.0, -35.0, 0.0), 0.5, 0.16)
    spill(scene, 7.0, -35.0)


SACKS = {
    "sack_a": sack_a,
    "sack_b": sack_b,
    "sack_torn": sack_torn,
    "sacks_two": sacks_two,
    "heap_small_across": small_across,
    "heap_small_up": small_up,
    "heap_boards_across": boards_across,
    "heap_boards_up": boards_up,
    "heap_large_across": large_across,
    "heap_large_up": large_up,
}

# ---------------------------------------------------------------------------------- litter ---

QUIET = {
    PAPER: "cdc6b6",
    PAPER_DARK: "b4ad9d",
    GREEN: "566f62",
    RED: "8a5650",
}  # what lies alone in the street is paler than what a bin holds


def quieter(scene):
    """Dulls the colors of what lies there, so that paper on the ground calls nobody."""
    for key in [key for key in scene.parts if key[1] in QUIET]:
        points, faces = scene.parts.pop(key)
        into, sides = scene.parts.setdefault((key[0], QUIET[key[1]], *key[2:]), ([], []))
        first = len(into)
        into.extend(points)
        sides.extend(tuple(first + i for i in face) for face in faces)


def alone(build, turn=0.0, tilt=0.0, size=1.0):
    def made(scene):
        flat(scene)
        lay(scene, build, (0.0, 0.0, 0.0), turn, tilt, size)
        quieter(scene)

    return made


def papers(scene):
    flat(scene)
    things.papers(scene)
    quieter(scene)


def drift(up):
    """What the wind leaves along a curb or a wall's foot, in a strip: paper, a cup and leaves. `up` for a street that runs up the picture."""

    def made(scene):
        flat(scene)
        chance = random.Random(3)

        def put(build, along, out, *how):
            lay(scene, build, (out, along * 0.9, 0.0) if up else (along, out, 0.0), *how)

        put(lambda s: things.sheet_of_paper(s, 9), -7.0, 0.4, 0.2 if up else 1.2)
        put(lambda s: cup(s, RED), 2.0, 0.6, 1.3, DOWN, 0.95)
        put(lambda s: crumple(s, KRAFT, 1.7, 4), 8.5, 0.2)
        for k in range(11):
            along = -13.0 + 2.7 * k + chance.uniform(-0.8, 0.8)
            put(lambda s, k=k: things.leaf(s, k), along, chance.uniform(-1.6, 1.8), chance.uniform(0, TAU))
        quieter(scene)

    return made


LITTER = {
    "litter_newspaper": alone(things.wide_newspaper),
    "litter_papers": papers,
    "litter_cup": alone(lambda s: cup(s, GREEN), 1.15, DOWN),
    "litter_can": alone(lambda s: can(s, RED), -1.1, DOWN),
    "litter_bottle": alone(bottle, 1.3, DOWN),
    "litter_apple": alone(things.eaten_apple, 1.1, DOWN),
    "litter_pizza_box": alone(things.open_pizza_box, 1.1),
    "litter_bag": alone(things.flat_bag, 0.25),
    "litter_drift_across": drift(False),
    "litter_drift_up": drift(True),
}
THINGS = SACKS | LITTER

if __name__ == "__main__":
    make.KINDS = [sys.modules["__main__"]]
    make.__doc__ = __doc__
    make.main()
