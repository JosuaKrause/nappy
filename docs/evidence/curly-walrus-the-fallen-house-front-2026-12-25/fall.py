"""The heap in the street, for a wall that fell on any side of its house and in the color of its bricks.

The heap itself is `front.py`'s of `curly-walrus-what-shuts-a-whole-street-2026-12-23`: its bank, its pieces of wall with their windows, its
stones and beams. `north` is that heap unchanged. A side is the wall of the house that fell: `north` the house below a street running
across, `south` the one above it, `west` the house right of a street running up, `east` the one left of it.
"""

import sys
from dataclasses import dataclass
from pathlib import Path

sys.dont_write_bytecode = True
sys.path[1:1] = [str(Path(__file__).resolve().parent.parent / "curly-walrus-what-shuts-a-whole-street-2026-12-23")]

import front  # noqa: E402
from drawing import blend  # noqa: E402
from pieces import Scene  # noqa: E402
from street import ACROSS_WALL  # noqa: E402

WALLS = ("b08a5c", "a3746a", "83715f", "9a7a50", "9a6a55", "937c68")  # `Palette._WALLS`, the bricks of the houses
# Two walls no house has, a light and a dark one: what `layers.py` tells the bricks of a picture from the rest of it by.
WALLS += ("c0a080", "604838")
SIDES = ("north", "south", "west", "east")


class Turned(Scene):
    """A scene whose x runs the other way, for the house on the other side of the street; the light stays where it is."""

    def add(self, points, faces, *how, **more):
        return super().add([(-x, y, z) for x, y, z in points], [tuple(reversed(face)) for face in faces], *how, **more)


def scene_of(side):
    return Turned() if side == "east" else Scene()


def bricks(variant):
    """The brick of a house and its lighter and darker ones, as the game's wall shows them: near white times the wall's color."""
    wall = WALLS[variant]
    return blend(wall, "000000", 0.2), blend(wall, "000000", 0.08), blend(wall, "000000", 0.32)


def paint(variant):
    front.BRICK, front.BRICK_LIGHT, front.BRICK_DARK = bricks(variant)
    front.RUBBLE = blend(front.BRICK, "8a8580", 0.45)


@dataclass(frozen=True)
class South(front.Fall):
    """Off the house above a street running across."""

    def at(self, p, q):
        return q, ACROSS_WALL - p * 2 * ACROSS_WALL


# Lower against the house than the others, so that the open ground floor shows over it.
SOUTH_FRONT = (
    ((0.20, 14, 0.18, 0.38, 78, 58, (28.0, 12.0, 24.0, 38.0)), (0.42, -16, -0.26, 0.36, 62, 46, None), (0.62, 8, 0.3, 0.30, 58, 52, front.WINDOW),
     (0.80, -4, -0.2, 0.22, 40, 24, None)),
    ((0.13, -44, 36, 8, 6), (0.30, -34, 40, 8, 7), (0.50, 30, 30, 8, 6), (0.71, -24, 34, 8, 6), (0.85, 16, 24, 8, 6), (0.12, 50, 26, 8, 5)),
    ((0.06, -20, 0.22, -40, 14.0), (0.46, 20, 0.64, 32, 12.0), (0.66, -14, 0.80, -26, 9.0)),
    ((0.35, 30, 0.6, 0.35), (0.72, 12, -0.8, 0.25)),
)  # fmt: skip


def heap(side, kind, variant):
    """The scene of a heap; `kind` is `front` or `wall`."""
    paint(variant)
    scene = scene_of(side)
    lain = front.FRONT if kind == "front" else front.WALL
    seed, high = (31, 46.0) if kind == "front" else (57, 28.0)
    if side == "south":
        front.fallen(scene, South(False, seed + 2, high * 0.8), *(SOUTH_FRONT if kind == "front" else lain))
    else:
        front.fallen(scene, front.Fall(side != "north", seed, high), *lain)
    return scene
