"""The posters: the game's six sheets of today, printed on paper that hangs on a wall.

The print is read from the game's own drawings, four fine points to a pixel. The paper is a sheet of its own: it waves
where the paste did not hold, and one of its corners has come off. A torn sheet is cut by the game's own tears.
"""

import math

import bpy
import numpy as np
from drawing import up

KINDS = ("leader", "rules", "curfew", "uniform", "wanted", "wanted_crossed")
TEARS = {"leader": "a", "rules": "b", "wanted": "c"}
WIDE, HIGH, FOOT = 20.0, 22, 25  # pixels across, rows of height, and the row over the sidewalk it begins on
PER_PIXEL = 4


def drawing(folder, name):
    """A drawing of today, four points to a pixel, cut to the sheet: rows from the top, each point with its alpha."""
    image = bpy.data.images.load(str((folder / f"{name}@{PER_PIXEL}x.png").resolve()))
    wide, high = image.size
    made = np.array(image.pixels[:], dtype=float).reshape(high, wide, 4)[::-1]
    bpy.data.images.remove(image)
    return made


def sheet_of(made):
    """The rows and columns the sheet covers in its drawing."""
    ys, xs = np.nonzero(made[..., 3] > 0.5)
    return slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1)


class Poster:
    """One sheet with its middle at `middle`, pasted on the wall."""

    def __init__(self, scene, middle, folder, kind, torn=False, seed=0):
        self.scene, self.seed = scene, seed
        made = drawing(folder, f"poster_{kind}")
        here = sheet_of(made)
        paint = made[here]
        held = paint[..., 3] > 0.5
        scene.dx = middle
        if torn:
            tear = TEARS[kind]
            held &= drawing(folder, f"poster_tear_{tear}_mask")[here][..., 3] > 0.5
            rough = drawing(folder, f"poster_tear_{tear}_overlay")[here]
            # What the tear shows of the paper's white edge and of the scraps still pasted; its shade is the light's.
            scraps = (rough[..., 3] > 0.5) & (rough[..., :3].mean(axis=2) > 0.6)
            self.print(rough, scraps, 0.28)
        self.print(paint, held, 0.0)
        scene.dx = 0.0

    def point(self, u, v, out):
        """A point of the paper for shares of its width and of its height, from its upper left corner."""
        x = -WIDE / 2 + WIDE * u
        wave = 0.22 + 0.16 * math.sin(9 * v + self.seed) * math.sin(3.1 * u + self.seed)
        loose = max(0.0, (1 - u) + v - 1.62) if self.seed % 2 else max(0.0, u + v - 1.62)
        curl = loose * loose
        return (x, -0.5 - wave - out - 16.0 * curl, up(FOOT) + up(HIGH) * (1 - v) + 4.0 * curl)

    def print(self, paint, held, out):
        """The held points as little squares of the paper, gathered by their color."""
        scene, (high, wide) = self.scene, held.shape
        scene.thing(2, 1)
        groups = {}
        for j, i in zip(*np.nonzero(held), strict=True):
            code = "".join(f"{round(round(c * 31) * 255 / 31):02x}" for c in paint[j, i, :3])
            groups.setdefault(code, []).append((j, i))
        for code, cells in groups.items():
            points, faces = [], []
            for j, i in cells:
                first = len(points)
                corners = ((i, j + 1), (i + 1, j + 1), (i + 1, j), (i, j))
                points += [self.point(a / wide, b / high, out) for a, b in corners]
                faces.append((first, first + 1, first + 2, first + 3))
            scene.add(points, faces, code)
