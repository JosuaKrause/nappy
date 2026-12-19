"""The resistance's signs as paint on what they are sprayed on.

The drawing is the game's own, in its own colors and at its own size. It is thrown on the model from where the camera
stands, as a can sprays, and it is there when the model is lit: so it lies on the bricks and in their joints, on the
slats of a shutter, on boards with the gaps between them left open, and on the paper of a sheet, and has their light
and their shade. A sign's picture keeps the paint alone.
"""

import math

import numpy as np
from drawing import EDGE, FINE, C, Picture, S, rgb, seen, smaller
from graffiti import PAIRS, drawn_as, place
from kit import OPEN_WALL, WHITE_BRICK, Rendered
from posters import PER_PIXEL, drawing

NEAR, DEEP = -6.0, 3.0  # the paint reaches what stands between so far before the wall and so far in it


class Sprayed(Rendered):
    """The renders of a scene with a sign on it. `layers` are its color and where it is, in fine points of the picture;
    `on` are the kinds of thing that take paint, None for all; `brick` has the paint take the tone of each stone."""

    def __init__(self, scene, *how, layers, on, brick):
        super().__init__(scene, *how)
        self.layers, self.on, self.brick, self.paint = layers, on, brick, None

    def plain(self, name):
        made = super().plain(name)
        if name != "color":
            return made
        color, held = self.layers
        if self.paint is None:
            where = super().plain("where")
            rows = self.foot + self.size[1] - (np.arange(where.shape[0])[:, None] + 0.5) / FINE
            depth = C * (where[..., 1] - 2000.0) + S * rows  # how far behind the wall's outside a point is
            self.paint = held & (where[..., 3] > 0.5) & (depth > NEAR) & (depth < DEEP)
            if self.on is not None:
                self.paint &= np.isin(np.rint(where[..., 0]).astype(int), self.on)
        tone = np.ones(made.shape[:2])
        if self.brick:
            tone = np.clip(seen(made[..., :3]).mean(axis=2) / rgb(WHITE_BRICK["wall"]).mean(), 0.0, 1.0)
        made[..., :3] = np.where(self.paint[..., None], linear_of(color * tone[..., None]), made[..., :3])
        return made


def linear_of(color):
    """Colors as numbers of a picture, turned into light."""
    return np.where(color <= 0.04045, color / 12.92, ((color + 0.055) / 1.055) ** 2.4)


def layers(folder, which, pair, size):
    """A sign's color and where it is, the game's outline with its fill over it, on the canvas of the render."""
    wide, high = ((n + 2 * EDGE) * FINE for n in size)
    color, held = np.zeros((high, wide, 3)), np.zeros((high, wide), dtype=bool)
    fill, outline = PAIRS[pair]
    for layer, code in (("outline", outline), ("fill", fill)):
        paint = drawing(folder, f"{drawn_as(which)}_{layer}")[..., 3] > 0.5
        paint = np.kron(paint, np.ones((FINE // PER_PIXEL,) * 2, dtype=bool))
        here = (slice(EDGE * FINE, EDGE * FINE + paint.shape[0]), slice(EDGE * FINE, EDGE * FINE + paint.shape[1]))
        held[here] |= paint
        color[here][paint] = rgb(code)
    return color, held


class Sign:
    """The picture of one sign sprayed on a scene, with its middle `middle` pixels from the scene's west end."""

    def __init__(self, scene, street, middle, folder, which, pair, scratch, samples, on=None, brick=False):
        size, (_dx, head) = place(which)
        west, foot = middle - math.floor(size[0] / 2), head - size[1]
        how = {"layers": layers(folder, which, pair, size), "on": on, "brick": brick}
        renders = Sprayed(scene, street, west, foot, size, scratch, **how)
        fine = Picture(renders, samples).fine
        # In the open the paint shows the game's own color, as the game draws it; in a joint or a shade it is darker.
        fine[..., :3] = np.clip(fine[..., :3] / OPEN_WALL, 0.0, 1.0)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        fine[..., 3] = renders.paint[inner]
        self.small = smaller(fine)
