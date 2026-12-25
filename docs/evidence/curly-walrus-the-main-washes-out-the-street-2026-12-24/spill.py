"""The water of the burst main (`washout.py`) at one moment of a loop: the fan out of the break, its drops, and the pool on the floor.

Every lump of water flies as gravity has it, at the game's scale of 25 units to a meter, and everything comes back to where it began after
one `LOOP`, so the pictures of a loop follow each other without a seam.
"""

import math
import random

import numpy as np
from washout import TAU, noise

LOOP, PICTURES = 2.4, 48  # seconds, and pictures in them
GRAVITY = 9.81 * 25.0  # units a second, each second
WHITE, PALE, CREAM, TAN, BROWN, DARK = "f6f4ec", "e6e0d1", "d3c6ab", "b39a75", "8d7252", "6d563f"
SHEETS = ((0.02, 100.0, 0.80, 61), (0.28, 84.0, 0.70, 67), (0.52, 72.0, 0.55, 71))  # rise, speed, how far aside, seed


def level(hole, t):
    """The water's surface: a hand deep over the floor along the main, a little lower toward both ends."""
    return -hole.deep(t) + 3.6


def flight(hole, turn, rise, speed, age):
    """Where water is that left the break so long ago, `turn` aside from straight out and `rise` up from level."""
    out, up = speed * np.cos(rise), speed * np.sin(rise)
    t = hole.burst + 7.0 * np.sin(turn) + out * np.sin(turn) * age
    return t, hole.main - 8.5 - out * np.cos(turn) * age, hole.axis + 2.5 + up * age - GRAVITY * age * age / 2


def in_the_air(hole, rise, speed):
    up, drop = speed * math.sin(rise), hole.axis + 2.5 - float(level(hole, hole.burst))
    return (up + math.sqrt(up * up + 2 * GRAVITY * drop)) / GRAVITY


def landing(hole, turn, sheet=1):
    rise, speed, _aside, _seed = SHEETS[sheet]
    t, s, _z = flight(hole, turn, rise, speed * 0.95, in_the_air(hole, rise, speed))
    return float(t), float(s)


def fan(scene, hole, when):
    """The water out of the break: three sheets, one over the other, whole at the iron and torn as they fall. What is torn off a sheet
    falls with it, so each hole and each lump in it goes the way of the water."""
    for rise, speed, aside, seed in SHEETS:
        lasts, n, m = in_the_air(hole, rise, speed), 58, 40
        w, age = np.meshgrid(np.linspace(-aside, aside, n), np.linspace(0.0, lasts, m))
        quick = 1.0 - 0.16 * (w / aside) ** 2 + 0.05 * noise(w * 9, 0.0 * w, seed)
        t, s, z = flight(hole, w, rise + 0.10 * noise(w * 6, 0.0 * w + 3, seed), speed * quick, age)
        since = (when * LOOP - age) / LOOP  # when it left: the same for one lump of water all its way
        lump = 0.8 * noise(w * 15, since * 14 + 3, seed + 1, 14) + 0.6 * noise(w * 31, since * 26, seed + 2, 26)
        gone = age / lasts
        whole = lump > -1.45 + 1.55 * gone + 0.6 * np.abs(w / aside) ** 4
        tone = np.select([lump > -0.05 + 0.2 * gone, lump > -0.4 + 0.35 * gone, lump > -0.75 + 0.5 * gone], [0, 1, 2], 3)
        tone = np.clip(tone + (gone > 0.78), 0, 3)
        points = [hole.at(*p) for p in zip(t.ravel(), s.ravel(), z.ravel(), strict=True)]
        faces = {}
        for j in range(m - 1):
            for i in range(n - 1):
                if whole[j, i]:
                    faces.setdefault(int(tone[j, i]), []).append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
        scene.thing(1.2, 0.0)
        for k, sides in faces.items():
            scene.add(points, sides, (WHITE, PALE, CREAM, TAN)[k], True)


def drops(scene, hole, when):
    """What flies off the sheets on its own, and what splashes up where they land: each drop in the air as long as its height takes."""
    chance = random.Random(hole.seed + 90)
    for _ in range(620):
        turn, rise = max(-1.15, min(1.15, chance.gauss(0, 0.55))), chance.uniform(0.0, 0.75)
        speed, size, born, shade = chance.uniform(66, 98), chance.uniform(0.55, 1.5), chance.random(), chance.choice((WHITE, PALE, PALE, CREAM, TAN))
        age = ((when - born) % 1.0) * LOOP
        if not 0.06 < age < in_the_air(hole, rise, speed):
            continue
        a, b = (tuple(float(v) for v in flight(hole, turn, rise, speed, x)) for x in (age - 0.018, age))
        scene.thing(0, 0)
        scene.tube([hole.at(*a), hole.at(*b)], [size * 0.55, size], shade, 7)
    for _ in range(420):
        turn, up, off = chance.uniform(-0.95, 0.95), chance.uniform(26, 60), chance.gauss(0, 7)
        born, size, way, shade = chance.random(), chance.uniform(0.5, 1.3), chance.uniform(0, TAU), chance.choice((WHITE, PALE, CREAM, TAN))
        age = ((when - born) % 1.0) * LOOP
        if age > 2 * up / GRAVITY:
            continue
        t, s = landing(hole, turn)
        out = up * 0.45 * age
        z = float(level(hole, t)) + up * age - GRAVITY * age * age / 2
        scene.thing(0, 0)
        scene.ball(hole.at(t + off * 0.8 + out * math.cos(way), s + off + out * math.sin(way), z), (size, size, size), shade, around=8, down=5)


def pool(scene, hole, when):
    """The water on the floor: brown, white and churned where the fan comes down, and running off along the main to both ends."""
    far = max(hole.half) + 34.0
    line = np.arange(-far, far, 1.25)
    t, s = np.meshgrid(line, line)
    ways = [landing(hole, w, k) for k in range(3) for w in np.linspace(-0.9, 0.9, 19)]
    near = np.min([np.hypot(t - a, s - b) for a, b in ways], axis=0)
    side, away = np.sign(t - hole.burst), np.abs(t - hole.burst)
    pace = 25.0 * (0.35 + 0.75 * np.clip(away / 60.0, 0, 1))  # a meter a second where it runs off
    broad = fine = 0.0
    for n in range(3):  # a pattern goes with the water for one loop while it comes and goes, three of them
        on = (when + n / 3.0) % 1.0
        back = (on - 0.5) * LOOP
        bt, bs = t - side * pace * back, s + 7.0 * back * np.exp(-near / 25.0)
        broad = broad + math.sin(math.pi * on) ** 2 * noise(bt / 15.0 + 31 * n, bs / 7.0, 81) / 1.06
        fine = fine + math.sin(math.pi * on) ** 2 * noise(bt / 5.5 + 17 * n, bs / 3.4, 83) / 1.06
    churn = noise(t / 4.0 + 3 * math.sin(TAU * when), s / 4.0 + 3 * math.cos(TAU * when), 87) + 0.5 * fine
    shape, shore = broad + 0.45 * fine, level(hole, t) - hole.height(t, s)
    tone = np.full(t.shape, BROWN, dtype=object)
    tone[shape < -0.30] = DARK
    tone[shape > 0.42] = TAN
    tone[(np.abs(fine) < 0.05) & (broad > 0.12)] = CREAM
    tone[(shore < 1.1) & (fine > -0.15)] = CREAM  # foam along its edge
    foam = 1.0 - near / 8.5 + 0.8 * churn
    for least, color in ((0.35, TAN), (0.7, CREAM), (1.0, PALE), (1.45, WHITE)):
        tone[foam > least] = color
    z = level(hole, t) + 0.5 * shape + np.clip(1.2 - near / 10.0, 0, 1) * (1.2 + 1.2 * churn)
    n, faces, under = len(line), {}, hole.share(t, s) < 1.45
    for j in range(n - 1):
        for i in range(n - 1):
            if shore[j, i] > -1.5 and under[j, i]:
                faces.setdefault(tone[j, i], []).append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
    points = [hole.at(*p) for p in zip(t.ravel(), s.ravel(), z.ravel(), strict=True)]
    scene.thing(0.8, 0.8)
    for color, sides in faces.items():
        scene.add(points, sides, color, True)


def water(scene, hole, when):
    """The water at one moment of the loop, `when` from 0 to 1."""
    pool(scene, hole, when)
    fan(scene, hole, when)
    drops(scene, hole, when)
