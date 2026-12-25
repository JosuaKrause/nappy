"""How the water of a broken main runs over a street, and what of it shows at a point: its color and how much of the ground it hides.

`u` runs along the street and `v` across it, in the model's units of 4 cm. Everything that moves comes back to where it began after
one `LOOP` seconds, so the pictures of one loop follow each other without a seam: a pattern is carried along by the water for one loop
while it fades in and out, three of them a third of a loop apart.

How fast it runs is what water a hand deep does on a street. One that falls by a hundredth lets it run at 1.4 meters a second (Manning, for
asphalt), and a wave on it moves at 1.0. So the stream runs at about 1.5, the deeper gutter at up to 1.8, what backs up at the other end at
0.3, and the film at the water's edge at about 0.5.
"""

import numpy as np

LOOP = 2.4  # seconds
METER = 25.0  # units
WATER, WET = "0000fe", "0000fd"  # stand for the water and for the wet foot of a wall in the model; `paint` gives them their colors
TONES = {
    "deep": "5d5242", "deep dark": "4c4338", "deep light": "70644f", "sheen": "7b7664",
    "run": "7f725b", "run dark": "6c614c", "run light": "938670",
    "film": "665b4d", "sky": "a5ada6", "crest": "bdb196", "foam": "e2dac7",
    "damp": "2a2220",
}  # fmt: skip


def _hashed(ix, iy, seed):
    n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 144269504) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0 * 2 * np.pi


def noise(x, y, seed=0):
    """Smooth noise, about -1 to 1, one swell to a unit."""
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    sx, sy = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    corner = []
    for dy in (0, 1):
        for dx in (0, 1):
            a = _hashed(x0 + dx, y0 + dy, seed)
            corner.append(np.cos(a) * (fx - dx) + np.sin(a) * (fy - dy))
    low, high = corner[0] + (corner[1] - corner[0]) * sx, corner[2] + (corner[3] - corner[2]) * sx
    return (low + (high - low) * sy) * 1.5


class Flood:
    """The water on one street. `wells` are (u, v, how strong, how wide); `band` is half the width of the deep water in the middle of the
    road, on the sidewalk and at a wall; `spread` how far the shallow water runs on from it there and in the gutter."""

    def __init__(self, wall, curb, wells, band, spread, long=1.0, seed=3, lean=0.0):
        self.wall, self.curb, self.wells, self.band, self.spread, self.long, self.seed, self.lean = wall, curb, wells, band, spread, long, seed, lean

    def middle(self, v):
        return self.long * (9.0 * np.sin(v / 47.0 + self.seed) + self.lean * v)

    def deep(self, u, v):
        """How deep it is: 0 at the edge of the broken ground and 1 in the middle of it."""
        a = np.abs(v)
        half = np.interp(a, [0, self.curb * 0.8, self.curb * 1.15, self.wall], [self.band[0], self.band[0] * 0.92, self.band[1], self.band[2]]) * self.long
        half = half * (1 + 0.24 * noise(u / 400.0 + 5 * np.sign(u - self.middle(v)), v / 34.0, self.seed))
        return 1.0 - np.abs(u - self.middle(v)) / half

    def reach(self, u, v):
        """How far inside the edge of the shallow water a point lies, in units; below 0 it is dry."""
        a = np.abs(v)
        gutter = 1.0 / (1.0 + ((a - self.curb + 9.5) / 9.0) ** 6)
        half = np.interp(a, [0, self.curb * 0.8, self.curb * 1.15, self.wall], [self.band[0], self.band[0] * 0.92, self.band[1], self.band[2]]) * self.long
        on = np.interp(a, [0, self.curb * 0.7, self.curb * 1.2, self.wall], [self.spread[0], self.spread[0] * 1.15, self.spread[1], self.spread[1] * 0.8])
        far = half + self.long * (on + gutter * self.spread[2])
        away = np.abs(u - self.middle(v))
        side = np.sign(u - self.middle(v))
        far = half + (far - half) * (1.0 + 0.42 * side)  # the street falls that way
        return far * (1 + 0.16 * noise(v / 41.0, side * 3.3, self.seed + 1) + 0.07 * noise(v / 13.0, u / 40.0, self.seed + 2)) - away

    def pace(self, u, v):
        """The way the water runs there, in units a second, the same on every street, whichever way that one lies on the picture."""
        # The street falls toward the one end: most of the water runs off there, and the rest backs up a little way at the other.
        pu, pv = METER * (0.45 + 0.65 * np.tanh((u - self.middle(v) + 14.0) / 26.0)), 0.0
        for wu, wv, strong, wide in self.wells:
            du, dv = u - wu, v - wv
            out = strong * wide * 0.14 / (du * du + dv * dv + wide * wide * 0.6)
            pu, pv = pu + du * out, pv + dv * out
        gutter = np.exp(-(((np.abs(v) - self.curb + 9.0) / 12.0) ** 2)) * (self.spread[2] > 0)
        pu = pu * (1 + 0.4 * gutter)
        pv = pv * (1 - 0.7 * gutter) + 0.25 * METER * np.sign(v) * (np.abs(v) < self.curb - 10)
        speed = np.hypot(pu, pv)
        # The ground holds a thin film back more than deep water.
        slow = np.interp(self.reach(u, v), [0.0, 30.0], [0.4, 1.0]) * np.minimum(1.0, 1.8 * METER / np.maximum(speed, 1e-6))
        return pu * slow, pv * slow

    def carried(self, u, v, t, size, seed, pace=None):
        """Noise that the water carries along, `size` units long and wide. `t` runs from 0 to 1 in one loop."""
        pu, pv = self.pace(u, v) if pace is None else pace
        total = 0.0
        for n in range(3):
            on = (t + n / 3.0) % 1.0
            back = (on - 0.5) * LOOP
            total = total + np.sin(np.pi * on) ** 2 * noise((u - pu * back) / size[0] + 31.7 * n, (v - pv * back) / size[1] - 17.3 * n, seed)
        return total / 1.06

    def swell(self, u, v, t):
        """The height of the water over the street."""
        pace = self.pace(u, v)
        deep = np.clip(self.deep(u, v) + 0.1, 0, 1)
        z = 0.7 + deep**0.5 * (0.8 + 1.3 * self.carried(u, v, t, (17, 10), 11, pace))
        for wu, wv, strong, wide in self.wells:
            r = np.hypot(u - wu, v - wv) / wide
            boil = 1 + 0.35 * self.carried(u, v, t, (wide * 0.7, wide * 0.7), 23, pace)
            z = z + strong * 0.085 * np.exp(-r * r * 1.4) * boil
        return np.maximum(z, 0.5)

    def paint(self, u, v, t, close):
        """The color, as numbers of a picture, and the alpha of the water at each point. `close` is 1 beside a thing that stands in it and
        falls to 0 a little way off."""
        pace = self.pace(u, v)
        deep, reach = self.deep(u, v), self.reach(u, v)
        broad = self.carried(u, v, t, (34, 13), 5, pace)
        fine = self.carried(u, v, t, (13, 5.5), 7, pace)
        fleck = self.carried(u, v, t, (6.5, 3.6), 9, pace)
        speck = self.carried(u, v, t, (4.6, 6.0), 15, pace)
        shape = broad * 0.65 + fine * 0.5
        color, alpha = np.zeros((*u.shape, 3)), np.zeros(u.shape)

        def lay(where, tone, cover=1.0):
            color[where] = [int(TONES[tone][k : k + 2], 16) / 255.0 for k in (0, 2, 4)]
            alpha[where] = cover

        reach = reach + 3.0 * self.carried(u, v, t, (22, 12), 13, pace)
        lay(reach > -9.0 + 5 * noise(u / 9.0, v / 9.0, 40), "damp", 0.24)
        lay(reach > 0, "film", 0.66)
        lay((reach > 0) & (np.abs(shape - 0.05) < 0.035), "run light", 0.8)
        lay((reach > 0) & (reach < 2.2) & (fleck > -0.25), "crest", 0.75)
        thick = reach + 9 * shape
        lay(thick > 24, "run")
        lay((thick > 24) & (shape < -0.24), "run dark")
        lay((thick > 24) & (shape > 0.24), "run light")
        lay((thick > 24) & (np.abs(fine) < 0.035) & (broad > 0.0), "crest")
        lay((thick > 24) & (np.abs(broad + 0.3) < 0.05) & (fine > 0.0), "sky")
        rim = deep + 0.10 * shape
        lay(rim > 0, "deep")
        lay((rim > 0) & (shape < -0.2), "deep dark")
        lay((rim > 0) & (shape > 0.22), "deep light")
        lay((rim > 0.05) & (broad + 0.3 * fine > 0.42), "sheen")
        lay((rim > 0) & (np.abs(fine - 0.1) < 0.045) & (broad > 0.12), "sky")
        lay((np.abs(rim) < 0.055) & (fleck > -0.1), "crest")
        lay((np.abs(rim) < 0.10) & (fleck > 0.27), "foam")
        for wu, wv, strong, wide in self.wells:
            r = np.hypot(u - wu, v - wv) / wide
            churn = self.carried(u, v, t, (wide * 0.45, wide * 0.45), 27, pace)
            lay(r + 0.5 * churn < 1.15, "run")
            lay((r + 0.5 * churn < 0.95) & (churn > -0.1), "run light")
            lay((r < 1.7) & (np.abs(churn - 0.12) < 0.07 - 0.03 * r), "crest")
            lay((r < 1.35) & (churn > 0.34 + 0.12 * r), "foam")
        lay((close > 0.35) & (speck + close + 0.5 * broad > 0.72) & (reach > 0), "crest")
        lay((close > 0.6) & (speck + close + 0.5 * broad > 0.98) & (reach > 0), "foam")
        wall = np.abs(v) - self.wall + 7.0
        lay((wall > 0) & (speck + wall / 9.0 > 0.45) & (reach > 0), "crest")
        lay((wall > 2.0) & (speck + wall / 12.0 > 0.62) & (reach > 0), "foam")
        return color, alpha
