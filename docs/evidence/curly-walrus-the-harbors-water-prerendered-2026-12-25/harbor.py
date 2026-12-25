# /// script
# requires-python = "==3.14.*"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""The harbor's water against the sea wall, simulated and drawn as a loop of pictures in the game's pixels.

    uv run --no-project harbor.py --out FOLDER [--wide 160] [--deep PX] [--at K ...]

Waves run at the wall at a slight angle and are thrown back by it. Where one runs up the wall it throws the water it brings; the drops
fly, fall back and leave foam; foam goes with the water and dies away; the stone is wet wherever water was and dries. All of it comes from
the one set of waves (`WAVES`), and every wave comes back to where it began after `LOOP`, so the last picture runs on into the first.

One picture is `WIDE` px of wall. The stretch beside it shows the same water a quarter of the loop later, and joins without a seam: a wave
with `m` lengths in the four stretches and `n` swings in a loop is, one stretch further on, where it is at this one m/4 of a swing later,
and every wave here has m and n a multiple of four apart. So the water repeats after four stretches, 1280 px, twice what a screen shows.
With `--wide 160` it is an eighth and eight stretches, for half the memory; the same wave is then seen climbing the screen in steps.

`water_KK.png` is the water from the wall's foot south, `wall_KK.png` what is over the wall's face: water, splash and wet stone.
"""

import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

TAU = 2 * math.pi
AROUND = 1280  # px of wall until the water repeats, twice what a screen shows
PICTURES, LOOP = 96, 4.8  # 50 ms each
WIDE = 320  # px of wall in a picture; `use_stretch()` sets it and the two after it
STRETCHES, LATER = AROUND // WIDE, PICTURES * WIDE // AROUND  # pictures side by side until the water repeats, and from one to the next
FINE = 4  # fine pixels to one of the game's, each way
UP = 28  # px of the wall's face the pictures may reach

# The waves: swings in a loop, how long one is, how high (px from its middle), and which way: lengths along all the stretches of wall.
LONG = 60.0  # px, the length of a wave with 3 swings in the loop; the others follow as waves on deep water do
WAVES = {  # by how wide a picture is
    320: ((2, 1.05, (2, 6, -2)), (3, 1.35, (3, 7, -1, 11)), (4, 0.62, (4, 8, 0, -4, 16)), (5, 0.34, (5, 13, -3, 17, -11)),
          (6, 0.20, (10, 22, -10, 26, -18)), (7, 0.13, (15, 31, -17, 39, -29))),
    160: ((2, 1.05, (2, -6)), (3, 1.35, (3, 11, -5, -13)), (4, 0.62, (4, 12, -4, 20)), (5, 0.34, (5, 13, -3, 21, -11)),
          (6, 0.20, (14, 22, -10, 30, -18)), (7, 0.13, (15, 31, -17, 39, -25))),
}
SEEDS = {320: 82, 160: 140}  # where the waves of a set begin: chosen among some hundred so that every place of the wall gets its splashes
BACK = 0.5  # how much of a wave the wall throws back
BACK_DIES = 45.0  # px from the wall over which that is lost
LEVEL = 5.2  # px over the wall's foot that the water stands at in the middle

RAMP = ((0.0, "1b4058"), (0.2, "245672"), (0.4, "3b7089"), (0.6, "7fa3b0"), (0.8, "c3d3d5"), (1.0, "f7f7f2"))
DEEP, BASE, MID, SKY, PALE, WHITE = (stop for stop, _ in RAMP)
FALL = 62.0  # px a second, each second: the splash is as slow as the player asked for, about 1.5 s up and down
WET, DRY = 0.34, 9.0  # how dark wet stone is, and the seconds it takes to dry


def use_stretch(wide):
    global WIDE, STRETCHES, LATER
    WIDE, STRETCHES, LATER = wide, AROUND // wide, PICTURES * wide // AROUND


def color(value):
    """The colors of a picture of the ramp's values."""
    stops = [stop for stop, _ in RAMP]
    parts = [[int(code[i : i + 2], 16) for _, code in RAMP] for i in (0, 2, 4)]
    return np.stack([np.interp(value, stops, part) for part in parts], axis=-1)


class Waves:
    def __init__(self):
        chance = np.random.default_rng(SEEDS[WIDE])
        rows = []
        for swings, high, ways in WAVES[WIDE]:
            turn = TAU * swings / LOOP
            k = TAU / (LONG * (3 / swings) ** 2)
            share = np.array([1.0, 0.75, 0.5, 0.45, 0.4][: len(ways)])
            for way, part in zip(ways, share * high * math.sqrt(1 / (share**2).sum()) * 1.12, strict=True):
                assert (way - swings) % STRETCHES == 0, (way, swings)
                kx = TAU * way / AROUND
                rows.append((kx, math.sqrt(k * k - kx * kx), k, turn, part, chance.uniform(0, TAU)))
        self.kx, self.ks, self.k, self.turn, self.high, self.phase = np.array(rows).T

    def on(self, x, s):
        """Everything at the places x by s that does not change with time."""
        return Places(self, x, s)


class Places:
    def __init__(self, waves, x, s):
        self.w, self.s = waves, s
        self.along = np.exp(1j * np.outer(x, waves.kx))
        self.come = np.exp(1j * np.outer(waves.ks, s))
        self.go = np.conj(self.come) * BACK * np.exp(-s / BACK_DIES)
        self.shut = 1 - np.exp(-s / 5.0)  # no water goes through the wall

    def sum(self, t, factor, back_sign=1.0):
        turned = factor * self.w.high * np.exp(1j * (self.w.turn * t + self.w.phase))
        return ((self.along * turned) @ (self.come + back_sign * self.go))

    def height(self, t):
        return self.sum(t, 1.0).real

    def rise(self, t):
        return self.sum(t, 1j * self.w.turn).real

    def aside(self, t):
        """How far the water at each place is moved along the wall and away from it: toward the crests, which makes them sharp."""
        return self.sum(t, 1j * self.w.kx / self.w.k).real, self.sum(t, 1j * self.w.ks / self.w.k, -1.0).real * self.shut

    def drift(self, t):
        return self.sum(t, -self.w.kx / self.w.k * self.w.turn).real, self.sum(t, -self.w.ks / self.w.k * self.w.turn, -1.0).real * self.shut

    def slope(self, t):
        return self.sum(t, 1j * self.w.kx).real, self.sum(t, 1j * self.w.ks, -1.0).real


class Ragged:
    """A noise with the waves' own repeat: along the wall and in time, and over the way out where it is asked for one."""

    def __init__(self, seed, lengths, swings, count=60, out=None):
        chance = np.random.default_rng(seed)
        n = chance.integers(-swings, swings + 1, count)
        m = np.round(AROUND / chance.uniform(*lengths, count)).astype(int) * chance.choice((-1, 1), count)
        m += (n - m) % STRETCHES
        self.kx, self.turn, self.phase = TAU * m / AROUND, TAU * n / LOOP, chance.uniform(0, TAU, count)
        self.ks = TAU / chance.uniform(*out, count) * chance.choice((-1, 1), count) if out else np.zeros(count)
        self.high = math.sqrt(2 / count)

    def on(self, x, s=(0.0,)):
        along, out = np.exp(1j * np.outer(x, self.kx)), np.exp(1j * np.outer(self.ks, s))
        return lambda t: ((along * np.exp(1j * (self.turn * t + self.phase))) @ out).real * self.high


class Splash:
    """What the waves throw up the wall: from every place of the wall, as fast as the water rises there, and more than it can carry on."""

    EVERY = 0.0125  # seconds
    LEAST = 4.5  # px a second the water rises at before it throws anything
    THROW = 2.0
    MOST = 44.0

    def __init__(self, waves):
        chance = np.random.default_rng(17)
        x = np.arange(0, WIDE, 0.5)  # one stretch; the others are the same, later
        steps = round(LOOP / self.EVERY)
        wall = waves.on(x, np.zeros(1))
        broad, small, torn = Ragged(3, (18, 50), 3).on(x), Ragged(4, (5, 13), 5).on(x), Ragged(6, (3, 8), 24, 120).on(x)
        found = []
        for k in range(steps):
            t = k * self.EVERY
            rise = wall.rise(t)[:, 0] - self.LEAST
            speed = self.THROW * rise * np.clip(0.95 + 0.30 * broad(t)[:, 0] + 0.42 * small(t)[:, 0], 0.15, 1.9)
            speed = np.where(rise > 0, np.minimum(speed, self.MOST), 0)
            out = (speed > 9) & (torn(t)[:, 0] > 0.15 - speed / 50) & (chance.random(len(x)) < 0.55)
            at = np.flatnonzero(out)
            much = len(at)
            v = speed[at] * np.where(chance.random(much) < 0.06, chance.uniform(1.0, 1.25, much), chance.uniform(0.35, 1.0, much) ** 0.6)
            full = v < 0.92 * speed[at]  # the body of the sheet; what outruns it is thin
            found.append(np.stack([x[at], np.full(much, t), wall.height(t)[at, 0], v, chance.normal(0, 0.05, much) * v,
                                   chance.uniform(0.02, 0.30, much) * v, np.where(full, chance.uniform(0.9, 1.5, much), chance.uniform(0.45, 0.8, much)), torn(t)[at, 0]], axis=1))
        self.x, self.born, self.z, self.v, self.aside, self.out, self.size, self.torn = np.concatenate(found).T
        self.lasts = (self.v + np.sqrt(self.v**2 + 2 * FALL * 3.0)) / FALL  # until it is a little under where it left

    def at(self, t):
        """Where each drop in the air is over all four stretches: x, out from the wall, up, size, how pale, and how old."""
        parts = []
        for stretch in range(STRETCHES):
            age = np.mod(t + stretch * LOOP / STRETCHES - self.born, LOOP)
            on = age < self.lasts
            a = age[on]
            parts.append(np.stack([self.x[on] + stretch * WIDE + self.aside[on] * a, 0.4 + self.out[on] * a,
                                   self.z[on] + self.v[on] * a - FALL * a * a / 2, self.size[on], self.torn[on], a / self.lasts[on]], axis=1))
        return np.concatenate(parts).T

    def landing(self, t, step):
        parts = []
        for stretch in range(STRETCHES):
            age = np.mod(t + stretch * LOOP / STRETCHES - self.born, LOOP)
            on = (age >= self.lasts) & (age < self.lasts + step)
            parts.append(np.stack([self.x[on] + stretch * WIDE + self.aside[on] * self.lasts[on], self.out[on] * self.lasts[on], self.size[on]], axis=1))
        return np.concatenate(parts).T


class Foam:
    """The foam on the water, carried by it: made where the splash falls back and where a crest breaks, gone in a few seconds."""

    STEP = LOOP / PICTURES / 2
    LIVES = 1.7  # seconds
    RUNS_OFF = 5.0  # px a second away from the wall, near it

    def __init__(self, waves, splash, deep):
        self.x, self.s = np.arange(AROUND) + 0.5, np.arange(deep + 12) + 0.5
        self.places, self.splash = waves.on(self.x, self.s), splash
        self.streak = Ragged(9, (16, 70), 4, 160, (5, 14)).on(self.x, self.s)
        self.patch = Ragged(10, (6, 26), 6).on(self.x)
        self.much = np.zeros((len(self.x), len(self.s)), dtype=np.float32)

    def sharp(self, t):
        """How far the crests are drawn together: 0 where the water lies as it was, more at a sharp crest."""
        a, b = self.places.aside(t)
        return -(np.roll(a, -1, 0) - np.roll(a, 1, 0)) / 2 - np.gradient(b, axis=1)

    def streak_at(self, x):
        return self.patches[np.floor(x).astype(int) % AROUND]

    def step(self, t):
        self.patches = self.patch(t)[:, 0]
        u, v = self.places.drift(t)
        v = v + self.RUNS_OFF * np.exp(-self.s / 22.0) * self.places.shut
        i, j = np.meshgrid(np.arange(len(self.x)), np.arange(len(self.s)), indexing="ij")
        from_x, from_s = i - u * self.STEP, np.clip(j - v * self.STEP, 0, len(self.s) - 1)
        self.much = np.clip(map_coordinates(self.much, [from_x, from_s], order=3, mode="grid-wrap", prefilter=True), 0, 1.6)
        self.much *= math.exp(-self.STEP / self.LIVES)
        x, s, size = self.splash.landing(t, self.STEP)
        fell = np.zeros_like(self.much)
        np.add.at(fell, (np.floor(x).astype(int) % AROUND, np.clip(np.floor(s + 1.0), 0, len(self.s) - 1).astype(int)), 0.055 * size * np.clip(1.0 + 0.9 * self.streak_at(x), 0.1, 2.5))
        crest = np.clip(self.sharp(t) - 0.40, 0, 0.2) * np.clip(self.streak(t) - 0.2, 0, 1.0) * 5.0 * self.STEP
        self.much += fell + crest


def smooth(low, high, value):
    part = np.clip((value - low) / (high - low), 0, 1)
    return part * part * (3 - 2 * part)


class Drawing:
    """The simulated water seen as the game sees it, from the south and above: a place s px from the wall and z px up is drawn s - z down."""

    DENSE = 10  # rows of water laid to one px

    def __init__(self, waves, splash, foam, deep):
        self.deep, self.splash, self.foam = deep, splash, foam
        self.x = (np.arange(WIDE * FINE) + 0.5) / FINE  # a picture is the first stretch
        self.s = np.arange(0, deep + 12, 1 / self.DENSE)
        self.places = waves.on(self.x, self.s)
        self.lace = Ragged(12, (9, 40), 5, 260, (3.5, 9)).on(self.x, self.s)

    def water(self, t):
        """The ramp's value and the cover of every fine pixel, the wall's face over the foot included."""
        high, (_, away), (_, tilt) = self.places.height(t) + LEVEL, self.places.aside(t), self.places.slope(t)
        there = [np.broadcast_to(self.x[:, None], high.shape), np.broadcast_to(self.s, high.shape)]
        read = [there[0] - 0.5, np.clip(there[1] - 0.5, 0, None)]
        foam = map_coordinates(self.foam.much, read, order=1, mode="grid-wrap")
        sharp = map_coordinates(self.foam.sharp(t).astype(np.float32), read, order=1, mode="grid-wrap")
        lace = self.lace(t)
        # The side a wave turns to the wall lies flat to the eye and holds the sky; the side it turns to the viewer shows the deep.
        light = 2.6 * tilt + 0.55 * sharp + 0.05 * lace
        value = np.select([light > 0.70, light > 0.24, light > -0.22], [SKY, MID, BASE], DEEP)
        value = np.where(sharp + 0.16 * lace > 0.54, PALE, value)
        value = np.where(sharp + 0.16 * lace > 0.74, WHITE, value)
        shown = foam * (1.0 + 0.55 * lace)
        value = np.where(shown > 0.20, np.maximum(value, SKY), value)
        value = np.where(shown > 0.34, PALE, value)
        value = np.where(shown > 0.55, WHITE, value)
        value = np.where((self.s < 1.3) & (lace > -0.6), WHITE, value)  # where the water ends on the stone
        tall = (UP + self.deep) * FINE
        out, cover = np.zeros((tall, len(self.x))), np.zeros((tall, len(self.x)))
        rows = np.floor((self.s + away - high + UP) * FINE).astype(int)
        columns = np.arange(len(self.x))
        for j in range(len(self.s)):  # from the wall toward the viewer, so what is nearer covers what is behind it
            for thick in (0, 1):
                row = rows[:, j] + thick
                on = (row >= 0) & (row < tall)
                out[row[on], columns[on]] = value[on, j]
                cover[row[on], columns[on]] = 1.0
        return out, cover

    def drops(self, t, out, cover):
        x, s, z, size, torn, gone = self.splash.at(t)
        near = x % AROUND
        near = np.where(near > AROUND - 8, near - AROUND, near)
        on = near < WIDE + 8
        x, y, size, torn, gone = near[on], (s - z - LEVEL + UP)[on], size[on], torn[on], gone[on]
        size = size * (1.0 - 0.65 * gone)
        tone = np.where(torn > 1.1, PALE, np.where((torn < 0.25) & (gone > 0.55), SKY, WHITE))
        tall, wide = out.shape
        for i in range(-5, 6):
            for j in range(-8, 9):
                inside = (i / (FINE * size * 0.72)) ** 2 + (j / (FINE * size * 1.25)) ** 2 <= 1
                column, row = np.floor(x * FINE).astype(int) + i, np.floor(y * FINE).astype(int) + j
                inside &= (column >= 0) & (column < wide) & (row >= 0) & (row < tall)
                out[row[inside], column[inside]] = tone[inside]
                cover[row[inside], column[inside]] = 1.0

    def picture(self, t):
        out, cover = self.water(t)
        self.drops(t, out, cover)
        tall, wide = out.shape
        def small(fine):
            return fine.reshape(tall // FINE, FINE, wide // FINE, FINE).mean(axis=(1, 3))
        covered = small(cover)
        return np.where(covered > 0, small(out * cover) / np.maximum(covered, 1e-6), 0), covered


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--wide", type=int, choices=sorted(WAVES), default=320, help="px of wall in a picture (320)")
    parser.add_argument("--deep", type=int, default=160, help="px of water from the wall's foot south (160)")
    parser.add_argument("--at", type=int, nargs="*", help="draw these pictures alone; the stone is then dry")
    asked = parser.parse_args()
    asked.out.mkdir(parents=True, exist_ok=True)
    use_stretch(asked.wide)
    waves = Waves()
    splash = Splash(waves)
    foam = Foam(waves, splash, asked.deep)
    drawing = Drawing(waves, splash, foam, asked.deep)
    print("drops in a loop:", len(splash.x), flush=True)
    chosen = range(PICTURES) if asked.at is None else asked.at
    done = {}
    for k in range(3 * PICTURES):  # the foam of two rounds goes before the round that is drawn
        t = (k % PICTURES) * LOOP / PICTURES
        if k >= 2 * PICTURES and k % PICTURES in chosen:
            done[k % PICTURES] = drawing.picture(t)
        for half in range(2):
            foam.step(t + (half + 1) * foam.STEP)
    wet = np.zeros((UP, WIDE))
    walls = {}
    for k in range(3 * PICTURES) if asked.at is None else ():
        beside = [done[(k + way * LATER) % PICTURES][1][:UP] for way in (-1, 0, 1)]
        soaked = gaussian_filter(np.concatenate(beside, axis=1), 0.8)[:, WIDE : 2 * WIDE]  # a drop wets a little more than it covers
        wet = np.maximum(wet - LOOP / PICTURES / DRY, smooth(0.10, 0.45, soaked))
        walls[k % PICTURES] = wet
    for k in chosen:
        value, cover = done[k]
        Image.fromarray(np.round(color(value[UP:])).astype(np.uint8)).save(asked.out / f"water_{k:02d}.png")
        a = cover[:UP]
        dark = WET * smooth(0, 0.8, walls.get(k, np.zeros_like(a)))
        whole = a + dark * (1 - a)
        ink = color(value[:UP]) * a[..., None] + np.array([22, 30, 34]) * (dark * (1 - a))[..., None]
        shown = np.concatenate([ink / np.maximum(whole, 1e-6)[..., None], 255 * whole[..., None]], axis=-1)
        Image.fromarray(np.round(shown).astype(np.uint8), "RGBA").save(asked.out / f"wall_{k:02d}.png")
    level = [float(np.max(np.flatnonzero(done[k][1][:UP].max(axis=1) > 0.5)[:1], initial=0)) for k in chosen]
    (asked.out / "loop.json").write_text(json.dumps({"later": LATER, "pictures": PICTURES, "wide": WIDE, "deep": asked.deep, "up": UP}) + "\n")
    print("highest anything stands over the foot:", UP - min(level), "px")


if __name__ == "__main__":
    main()
