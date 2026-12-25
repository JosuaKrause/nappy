"""The water of the burst main (`washout.py`) at one moment of a loop: the gush out of the open joint, its drops, and the pool on the floor.

Every lump of water flies as gravity has it, at the game's scale of 25 units to a meter, and everything comes back to where it began after
one `LOOP`, so the pictures of a loop follow each other without a seam.
"""

import math
import random

import numpy as np
from washout import GAP, SPRUNG, TAU, noise, on_length

LOOP, PICTURES = 2.4, 48  # seconds, and pictures in them
GRAVITY = 9.81 * 25.0  # units a second, each second
WHITE, PALE, GREY, CREAM, TAN, BROWN = "f7f7f2", "dfe7e6", "b3c3c6", "d9cfb9", "ab9676", "7d664b"
DEEP, POOL, SKY, SHEEN = "453e38", "5a5047", "83979f", "b9c7c9"
OUT = 3.0  # how far from the main's middle the water is followed from: inside the gap
LEAN = -0.42  # the gush leans to where the collar's piece is gone
# Each sheet of the gush: how steeply it leaves, how fast, how far it spreads, its seed.
SHEETS = ((0.20, 84.0, 0.34, 61), (0.46, 96.0, 0.36, 67), (0.74, 102.0, 0.34, 71), (1.02, 92.0, 0.28, 73))


def level(hole, t):
    """The water's surface: a hand deep over the floor along the main, a little lower toward both ends."""
    return -hole.deep(t) + 3.6


def source(hole, rise):
    """Where the water comes from: the middle of the gap, between the two open ends, a little toward the way it leaves."""
    aside, down = (sum(SPRUNG[way][k] for way in (-1, 1)) / 2 for k in (0, 1))
    return hole.main - aside - OUT * np.cos(rise), hole.axis - down + OUT * np.sin(rise)


def flight(hole, turn, rise, speed, age):
    """Where water is that left so long ago, `turn` aside from straight out of the gap and `rise` up from level."""
    s, z = source(hole, rise)
    yaw = LEAN + turn
    aside = speed * np.sin(yaw) * (0.4 + 0.6 * np.cos(rise))
    out, up = speed * np.cos(rise) * np.cos(yaw), speed * np.sin(rise)
    return hole.burst + 5.0 * turn + aside * age, s - out * age, z + up * age - GRAVITY * age * age / 2


def in_the_air(hole, rise, speed):
    up, drop = speed * math.sin(rise), float(source(hole, rise)[1]) - float(level(hole, hole.burst))
    return (up + math.sqrt(up * up + 2 * GRAVITY * max(drop, 0.5))) / GRAVITY


def landing(hole, turn, sheet=1):
    rise, speed, _aside, _seed = SHEETS[sheet]
    t, s, _z = flight(hole, turn, rise, speed * 0.95, in_the_air(hole, rise, speed))
    return float(t), float(s)


def core(scene, hole, when):
    """The water that stands in the gap, from the one open end to the other, and churns there."""
    n, m, points, tones = 30, 9, [], []
    for j in range(m):
        u = -6.0 + (GAP + 12.0) * j / (m - 1)  # from inside the length on the left
        x = min(max(u / GAP, 0.0), 1.0)
        for k in range(n):
            a = TAU * k / n
            lump = float(noise(k * 12 / n, when * 12 + 0.4 * j, 91, 12)) if k * 12 / n < 11 else 0.0
            p, q = (on_length(hole, way, 0.0, a, 6.8 + 0.8 * lump) for way in (-1, 1))
            y, z = (p[i] * (1 - x) + q[i] * x for i in (1, 2))
            points.append((p[0] + u, y, z))
            tones.append(0 if lump > -0.1 else 1 if lump > -0.5 else 2)
    faces = {}
    for j in range(m - 1):
        for k in range(n):
            faces.setdefault(tones[j * n + k], []).append((j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k))
    scene.thing(0.6, 0.0)
    for k, sides in faces.items():
        scene.add(points, sides, (WHITE, PALE, GREY)[k], True)


def gush(scene, hole, when):
    """The water out of the gap: sheets one over the other, whole at the iron and torn as they fall. What is torn off a sheet falls with it,
    so each hole and each lump in it goes the way of the water."""
    for rise, speed, aside, seed in SHEETS:
        lasts, n, m = in_the_air(hole, rise, speed), 58, 44
        w, age = np.meshgrid(np.linspace(-aside, aside, n), np.linspace(0.0, lasts, m))
        quick = 1.0 - 0.14 * (w / aside) ** 2 + 0.05 * noise(w * 9, 0.0 * w, seed)
        t, s, z = flight(hole, w, rise + 0.09 * noise(w * 7, 0.0 * w + 3, seed), speed * quick, age)
        since = (when * LOOP - age) / LOOP  # when it left: the same for one lump of water all its way
        lump = 0.8 * noise(w * 17, since * 14 + 3, seed + 1, 14) + 0.6 * noise(w * 37, since * 26, seed + 2, 26)
        z = z + 1.6 * lump * np.clip(age / 0.15, 0, 1)
        gone = age / lasts
        whole = lump > -1.7 + 1.65 * gone + 0.7 * np.abs(w / aside) ** 4 * np.clip(age / 0.1, 0, 1)
        tone = np.select([lump > 0.05 + 0.10 * gone, lump > -0.40 + 0.20 * gone], [0, 1], 2)
        points = [hole.at(*p) for p in zip(t.ravel(), s.ravel(), z.ravel(), strict=True)]
        faces = {}
        for j in range(m - 1):
            for i in range(n - 1):
                if whole[j, i]:
                    faces.setdefault(int(tone[j, i]), []).append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
        scene.thing(1.0, 0.0)
        for k, sides in faces.items():
            scene.add(points, sides, (WHITE, PALE, GREY)[k], True)


def drops(scene, hole, when):
    """What flies off the sheets on its own, and what splashes up where they land: each drop in the air as long as its height takes."""
    chance = random.Random(hole.seed + 90)
    scene.thing(0, 0)
    for _ in range(760):
        turn, rise = max(-0.62, min(0.62, chance.gauss(0, 0.28))), chance.uniform(0.15, 1.15)
        speed, size, born, shade = chance.uniform(74, 108) * (1 - 0.18 * max(0.0, rise - 0.7)), chance.uniform(0.55, 1.5), chance.random(), chance.choice((WHITE, WHITE, PALE, GREY))
        age = ((when - born) % 1.0) * LOOP
        if not 0.12 < age < in_the_air(hole, rise, speed):
            continue
        a, b = (tuple(float(v) for v in flight(hole, turn, rise, speed, x)) for x in (age - 0.016, age))
        scene.tube([hole.at(*a), hole.at(*b)], [size * 0.55, size], shade, 7)
    for _ in range(900):
        turn, up, off = chance.uniform(-0.4, 0.4), chance.uniform(26, 66), chance.gauss(0, 6)
        born, size, way, shade = chance.random(), chance.uniform(0.5, 1.4), chance.uniform(0, TAU), chance.choice((WHITE, PALE, PALE, CREAM))
        sheet = chance.randrange(4)
        age = ((when - born) % 1.0) * LOOP
        if age > 2 * up / GRAVITY:
            continue
        t, s = landing(hole, turn, sheet)
        out = up * 0.5 * age
        z = float(level(hole, t)) + up * age - GRAVITY * age * age / 2
        scene.ball(hole.at(t + off * 0.8 + out * math.cos(way), s + off + out * math.sin(way), z), (size, size, size), shade, around=8, down=5)


def pool(scene, hole, when):
    """The water on the floor: dark, with the sky on it, white where the gush beats into it, rings and foam running away from there, and all
    of it running off along the main to both ends."""
    far = max(hole.half) + 34.0
    line = np.arange(-far, far, 1.25)
    t, s = np.meshgrid(line, line)
    ways = [landing(hole, w, k) for k in range(4) for w in np.linspace(-0.32, 0.32, 13)]
    near = np.min([np.hypot(t - a, s - b) for a, b in ways], axis=0)
    side, away = np.sign(t - hole.burst), np.abs(t - hole.burst)
    pace = 25.0 * (0.35 + 0.75 * np.clip(away / 60.0, 0, 1))  # a meter a second where it runs off
    broad = fine = 0.0
    for n in range(3):  # a pattern goes with the water for one loop while it comes and goes, three of them
        on = (when + n / 3.0) % 1.0
        back = (on - 0.5) * LOOP
        bt, bs = t - side * pace * back, s + 7.0 * back * np.exp(-near / 25.0)
        broad = broad + math.sin(math.pi * on) ** 2 * noise(bt / 15.0 + 31 * n, bs / 6.0, 81) / 1.06
        fine = fine + math.sin(math.pi * on) ** 2 * noise(bt / 5.5 + 17 * n, bs / 3.0, 83) / 1.06
    churn = noise(t / 4.0 + 3 * math.sin(TAU * when), s / 4.0 + 3 * math.cos(TAU * when), 87) + 0.5 * fine
    ring = np.sin(TAU * (near / 9.0 - when * 8) + 1.6 * broad) * np.exp(-near / 30.0) * np.clip(near / 8.0, 0, 1)  # 30 units a second
    shape, shore = broad + 0.45 * fine, level(hole, t) - hole.height(t, s)
    tone = np.full(t.shape, POOL, dtype=object)
    tone[shape < -0.10] = DEEP
    tone[(shape > 0.40) | (ring > 0.30)] = SKY
    tone[(shape > 0.80) | (ring > 0.46)] = SHEEN
    tone[(shore < 1.6) & (shape < 0.45)] = BROWN  # shallow, the mud shows through
    tone[(shore < 0.9) & (fine > -0.10)] = CREAM  # foam along its edge
    tone[(fine > 0.30 + near / 60.0) & (broad > -0.2) & (shore > 0.9)] = PALE  # foam that has run away from the hit
    foam = 1.0 - near / 10.0 + 0.8 * churn
    for least, color in ((0.25, SHEEN), (0.55, PALE), (0.95, WHITE)):
        tone[foam > least] = color
    z = level(hole, t) + 0.4 * shape + 0.8 * ring + np.clip(1.2 - near / 10.0, 0, 1) * (1.2 + 1.2 * churn)
    n, faces, under = len(line), {}, hole.share(t, s) < 1.45
    for j in range(n - 1):
        for i in range(n - 1):
            if shore[j, i] > -1.5 and under[j, i]:
                faces.setdefault(tone[j, i], []).append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
    points = [hole.at(*p) for p in zip(t.ravel(), s.ravel(), z.ravel(), strict=True)]
    scene.thing(1.6, 1.2)
    for color, sides in faces.items():
        scene.add(points, sides, color, True)


def water(scene, hole, when):
    """The water at one moment of the loop, `when` from 0 to 1."""
    pool(scene, hole, when)
    core(scene, hole, when)
    gush(scene, hole, when)
    drops(scene, hole, when)
