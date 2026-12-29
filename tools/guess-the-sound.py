#!/usr/bin/env python3
"""Five sounds to guess, each worked out from what vibrates: a truck, a horn, her steps, a stroller's wheels, the baby.

Nothing here is a recording, and where the player chose between versions by ear the choice is written where it
is made. Each sound is a source (tines, a membrane, a shoe, a tire,
vocal folds) driving the bodies it is fastened to and heard over the ground between it and a listener, and holds
one thing alone: what is heard together is two sounds played together. The numbers are published ones, the game's own,
or measured on openly licensed recordings; the decision record of this test (quiet-marmot) lists each with its source.

The listening folder holds the five WAVs under neutral letters and nothing else. What each letter is, the
pictures and the analyses go to the key folder, which whoever is guessing does not open.
"""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import itertools
import json
import math
import random
import sys
from collections.abc import Callable, Sequence
from pathlib import Path
from typing import Final, NamedTuple

import music_theory

_SPEC = importlib.util.spec_from_file_location("synthesize_sfx", Path(__file__).with_name("synthesize-sfx.py"))
assert _SPEC and _SPEC.loader
sfx = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(sfx)

Signal = list[float]
Curve = Sequence[tuple[float, float]]

RATE: Final = 48_000
DEFAULT_SEED: Final = 261_225
DEFAULT_OUTPUT: Final = Path("build/guess-the-sound/listen")
DEFAULT_KEY: Final = Path("build/guess-the-sound/key")
LETTERS: Final = ("K", "M", "P", "R", "T")

TARGET_LUFS: Final = -28.0
# A step is a short knock and long quiet, so steps as loud as the rest over a whole file would go through the ceiling
# with every heel (recorded ones do).
STEPS_LUFS: Final = -34.0
PEAK_CEILING: Final = 0.70
# all five are as long as each other, so that a length seen anywhere else says nothing about a letter
FILE_SECONDS: Final = 8.0

# The game's own ground, in px: `Tuning.WALK_SPEED`, `ParentFigure.MOTHERS_WALK_CYCLE` (two steps), the slab of
# `art/illustrated/ground/sidewalk.png`, the wheels of `art/illustrated/stroller/east.png`, and a street from
# house wall to house wall (`StreetFilling`), with the 25 px to a metre its models are made at.
WALK_SPEED: Final = 124.2
WALK_CYCLE: Final = 47.022
SLAB: Final = 32.0
WHEELBASE: Final = 18.0
WHEEL_RADIUS: Final = 4.5
STREET_WIDTH: Final = 240.0
PX_PER_METRE: Final = 25.0

SPEED_OF_SOUND: Final = 343.0
# what a front of windows, sills and doors sends back as a mirror would; the rest it scatters into the tail
WALL_REFLECTION: Final = 0.5


# ------------------------------------------------------------------------------------------------ building blocks
def _silence(seconds: float) -> Signal:
    return [0.0] * round(seconds * RATE)


def _curve(points: Curve, at: float) -> float:
    """A line through (time, value) points, held flat past either end."""
    if at <= points[0][0]:
        return points[0][1]
    for (t0, v0), (t1, v1) in itertools.pairwise(points):
        if at < t1:
            return v0 + (v1 - v0) * (at - t0) / (t1 - t0)
    return points[-1][1]


def _smooth_curve(points: Curve, at: float, reach: float = 0.05) -> float:
    """The same line with its corners rounded over `reach` to either side."""
    return sum(_curve(points, at + reach * step / 3.0) for step in range(-3, 4)) / 7.0


def _add(into: Signal, what: Sequence[float], at: float, gain: float = 1.0) -> None:
    start = round(at * RATE)
    for index in range(max(0, -start), min(len(what), len(into) - start)):
        into[start + index] += gain * what[index]


def _ease_out(values: Signal, seconds: float) -> Signal:
    count = round(seconds * RATE)
    for index in range(count):
        values[-1 - index] *= math.sin(0.5 * math.pi * index / count) ** 2
    return values


def _peak(values: Sequence[float]) -> float:
    return max(max(values), -min(values))


def _to_rms(values: Signal, target: float) -> Signal:
    scaled: Signal = sfx._normalize_rms(values, target)
    return scaled


class Mode(NamedTuple):
    """One way a body rings: its frequency, how long it takes to fall 60 dB, and how strongly it is driven."""

    hz: float
    t60: float
    gain: float


def _ring(drive: Sequence[float], modes: Sequence[Mode], seconds: float) -> Signal:
    """What a body with these modes gives off when `drive` pushes it, each mode a damped two-pole resonator.

    Only a change of the push sounds: the zeros at both ends of the band keep the shove itself, which moves no air,
    from coming out as a thump.
    """
    out = _silence(seconds)
    padded = list(drive) + [0.0] * max(0, len(out) - len(drive))
    for mode in modes:
        radius = 10.0 ** (-3.0 / (mode.t60 * RATE))
        omega = math.tau * mode.hz / RATE
        a1, a2 = 2.0 * radius * math.cos(omega), -radius * radius
        y1 = y2 = x1 = x2 = 0.0
        for index in range(len(out)):
            x0 = padded[index]
            y0 = a1 * y1 + a2 * y2 + 0.5 * mode.gain * (x0 - x2)
            y2, y1 = y1, y0
            x2, x1 = x1, x0
            out[index] += y0
    return out


def _contact(milliseconds: float) -> Signal:
    """The push of one elastic body on another: half a sine, whose length sets how high it can excite."""
    count = max(2, round(milliseconds * RATE / 1000.0))
    push = [math.sin(math.pi * (index + 0.5) / count) for index in range(count)]
    total = sum(push)
    return [value / total for value in push]


def _scrape(rng: random.Random, seconds: float, low: float, high: float) -> Signal:
    """A short rub: noise between two frequencies under a rise and a fall."""
    count = round(seconds * RATE)
    noise = sfx._biquad(sfx._biquad(sfx._noise(count, rng), "highpass", low), "lowpass", high)
    return [value * math.sin(math.pi * index / count) ** 2 for index, value in enumerate(noise)]


# ------------------------------------------------------------------------------------------- the air and the street
def air_loss_db(hz: float, metres: float, celsius: float = 20.0, humidity: float = 50.0) -> float:
    """What the air itself takes from a tone over a distance (ISO 9613-1, at one atmosphere)."""
    kelvin = celsius + 273.15
    ratio = kelvin / 293.15
    saturation = 10.0 ** (-6.8346 * (273.16 / kelvin) ** 1.261 + 4.6151)
    water = humidity * saturation
    oxygen = 24.0 + 4.04e4 * water * (0.02 + water) / (0.391 + water)
    nitrogen = ratio**-0.5 * (9.0 + 280.0 * water * math.exp(-4.170 * (ratio ** (-1.0 / 3.0) - 1.0)))
    relaxing = 0.01275 * math.exp(-2239.1 / kelvin) / (oxygen + hz * hz / oxygen)
    relaxing += 0.1068 * math.exp(-3352.0 / kelvin) / (nitrogen + hz * hz / nitrogen)
    lost: float = 8.686 * hz * hz * (1.84e-11 * ratio**0.5 + ratio**-2.5 * relaxing) * metres
    return lost


def _air_cutoff(metres: float, bounces: int) -> float:
    """The one-pole low-pass that loses at 4 kHz what the air does, and 1.5 dB more at each rough wall."""
    lost = air_loss_db(4_000.0, metres) + 1.5 * bounces
    return min(20_000.0, 4_000.0 / math.sqrt(max(1e-3, 10.0 ** (lost / 10.0) - 1.0)))


def _heard_from(source: Signal, along: Callable[[float], float], across: float, bounces: int, tail: float) -> Signal:
    """A source in a street, `along(t)` metres down it, heard by somebody by the wall.

    The sound comes straight, off the road, and by way of the two rows of houses: every bounce between them is a
    mirror image of the source. Each path has its own length, so its own delay, loss and dullness, and a path that
    shortens as the source nears raises the pitch by itself. What has been scattered too often to be a path is the
    `tail`, a level against the direct sound at one metre, and it hardly depends on where the source is.
    """
    width = STREET_WIDTH / PX_PER_METRE
    ear = 1.5
    out = [0.0] * len(source)
    images = [(across, 0)]
    for bounce in range(1, bounces + 1):
        for side in (-1, 1):
            middle = across if bounce % 2 == 0 else (-across if side < 0 else 2.0 * width - across)
            shift = side * 2.0 * width * (bounce // 2)
            images.append((middle + shift, bounce))
    step = 64
    for at, bounce in images:
        lengths = [math.hypot(along(index / RATE), at - ear) for index in range(0, len(source) + step, step)]
        smoothing = 1.0 - math.exp(-math.tau * _air_cutoff(sum(lengths) / len(lengths), bounce) / RATE)
        # the road's own mirror image arrives almost with it, so it is only a gain
        gain = (WALL_REFLECTION**bounce) * 1.5
        state = 0.0
        for index in range(len(source)):
            block, inside = divmod(index, step)
            metres = lengths[block] + (lengths[block + 1] - lengths[block]) * inside / step
            place = index - metres / SPEED_OF_SOUND * RATE
            whole = math.floor(place)
            if 0 <= whole < len(source) - 1:
                value = source[whole] + (source[whole + 1] - source[whole]) * (place - whole)
            else:
                value = 0.0
            state += smoothing * (value - state)
            out[index] += gain * state / metres
    if tail > 0.0:
        _add(out, _scattered(source), along(0.0) / SPEED_OF_SOUND, tail)
    return out


def _scattered(source: Sequence[float], seconds: float = 1.3) -> Signal:
    """The street's diffuse tail: eight delays feeding one another without loss but their own decay and dullness."""
    lengths = [1_433, 1_867, 2_377, 2_851, 3_301, 3_967, 4_561, 5_167]
    lines = [[0.0] * length for length in lengths]
    gains = [10.0 ** (-3.0 * length / RATE / seconds) for length in lengths]
    states = [0.0] * 8
    smoothing = 1.0 - math.exp(-math.tau * 3_500.0 / RATE)
    out = [0.0] * len(source)
    for index, value in enumerate(source):
        total = 0.0
        for line in range(8):
            read = lines[line][index % lengths[line]]
            states[line] += smoothing * (read - states[line])
            total += states[line]
        out[index] = total * 0.35
        share = total * 0.25
        for line in range(8):
            lines[line][index % lengths[line]] = value * 0.35 + gains[line] * (states[line] - share)
    return out


# ------------------------------------------------------------------------------------- 1, the ice cream truck
# An original tune, in eighths of a 6/8 bar: composed for this test and taken from nothing.
CHIME_TUNE: Final = (
    "E6 - C6 G5 A5 C6 | D6 - F6 E6 - . | A6 - G6 E6 F6 D6 | C6 - E6 G5 - . | A5 B5 C6 F6 - E6 | D6 B5 G5 C6 - -"
)
CHIME_UNDER: Final = (
    "C5 . E5 G5 . E5 | G4 . D5 F5 . D5 | F4 . C5 A4 . C5 | C5 . E5 G5 . E5 | F4 . C5 A4 . C5 | G4 . F5 C5 . ."
)
EIGHTH: Final = 0.19


def _tine(hz: float, rng: random.Random) -> Signal:
    """One tooth of the comb: a bar clamped at one end, plucked by a pin.

    Its second way of bending lies at 6.27 times the first and dies at once; the faint octave and twelfth are the
    plucked tip's large swing. A fundamental of 1.5 kHz falls 20 dB in half a second, a lower one more slowly.
    """
    seconds = 1.5
    t60 = 1.55 * (1_480.0 / hz) ** 0.5
    hz *= 2.0 ** (rng.uniform(-5.0, 5.0) / 1_200.0)
    modes = [Mode(hz, t60, 1.0), Mode(2.0 * hz, 0.6 * t60, 0.035), Mode(3.0 * hz, 0.4 * t60, 0.018)]
    modes.append(Mode(6.27 * hz, 0.09, 0.30))
    tone = _ring([1.0], [mode for mode in modes if mode.hz < 16_000.0], seconds)
    _add(tone, _scrape(rng, 0.006, 1_500.0, 14_000.0), 0.0, 0.6)
    return tone


def _chime(seconds: float, rng: random.Random) -> Signal:
    """The box, its amplifier driven too hard, and the small horn on the roof."""
    out = _silence(seconds)
    for pattern, gain in ((CHIME_TUNE, 1.0), (CHIME_UNDER, 0.5)):
        for note in music_theory.parse_pattern(pattern, step_seconds=EIGHTH):
            _add(out, _tine(music_theory.frequency(note.midi), rng), 0.12 + note.at + rng.uniform(0.0, 0.009), gain)
    loudest = _peak(out)
    driven = [math.tanh(3.2 * value / loudest + 0.18) - math.tanh(0.18) for value in out]
    # below its cutoff a horn's mouth is too small to let the sound out; above, its driver gives up
    for q in (0.54, 1.31):
        driven = sfx._biquad(driven, "highpass", 480.0, q)
    driven = sfx._biquad(driven, "lowpass", 7_000.0, 0.8)
    horn = list(driven)
    for hz, q, gain in ((820.0, 5.0, 0.4), (1_650.0, 6.0, 0.8), (2_900.0, 4.0, 1.6)):
        _add(horn, sfx._biquad(driven, "bandpass", hz, q), 0.0, gain)
    return _to_rms(horn, 1.0)


def _engine(seconds: float, rng: random.Random) -> Signal:
    """A four-cylinder diesel at 780 turns a minute: a combustion every 38 ms, no two cylinders alike."""
    out = _silence(seconds)
    block = [Mode(690.0, 0.030, 0.5), Mode(1_180.0, 0.024, 0.8), Mode(1_950.0, 0.018, 1.0), Mode(3_100.0, 0.012, 0.6)]
    pipe = [Mode(82.0, 0.07, 0.7), Mode(135.0, 0.06, 1.0), Mode(230.0, 0.05, 1.1), Mode(380.0, 0.035, 0.9)]
    cylinders = [(1.0, 0.0), (0.72, 0.0016), (0.9, -0.0011), (0.62, 0.0022)]
    period = 60.0 / 780.0 / 2.0
    at, count = 0.02, 0
    while at < seconds:
        strength, late = cylinders[count % 4]
        strength *= rng.uniform(0.88, 1.12)
        knock = [value * rng.uniform(0.4, 1.6) for value in _contact(0.5)]
        _add(out, _ring(knock, block, 0.04), at + late, 2.4 * strength)
        _add(out, _ring(_contact(5.0), pipe, 0.16), at + late + 0.004, 3.2 * strength)
        at += period * rng.uniform(0.985, 1.015)
        count += 1
    fan = sfx._biquad(sfx._pink_noise(len(out), rng), "lowpass", 1_800.0)
    _add(out, fan, 0.0, 0.10 * math.sqrt(sum(value * value for value in out) / len(out)))
    return _to_rms(out, 1.0)


def ice_cream_truck(rng: random.Random) -> Signal:
    seconds = 7.6
    chime, engine = _chime(seconds, rng), _engine(seconds, rng)
    truck = [tone + 0.34 * motor for tone, motor in zip(chime, engine, strict=True)]
    heard = _heard_from(truck, lambda t: 42.0 - 4.6 * t, 6.0, 4, 0.03)
    return _ease_out(heard[round(0.1 * RATE) :], 0.5)


# ----------------------------------------------------------------------------------------------- 2, the car horn
# Four times the rate of the file: the breaker's switching and the core's stop are far shorter than one sample of it.
HORN_OVERSAMPLE: Final = 4
HORN_PAIR: Final = (415.0, 500.0)
# where in the street the car stands: near, the two notes reach the listener within half a decibel of each other
HORN_ACROSS: Final = 3.3


class HornParts(NamedTuple):
    """The horn as a mass on a spring, its swing in units of what the magnet could hold it at.

    The values are those whose first eleven partials and upper octaves come nearest a measured horn's, for two
    pitches with one kind of tone disc.
    """

    damping: float = 0.070
    opens_at: float = 0.210
    stop_at: float = 0.515
    stop_stiffness: float = 77.5
    pull: float = 0.210
    # the coil's delay in periods of the note, and how much higher than its spring the struck membrane runs
    coil_delay: float = 0.118
    sharpened: float = 1.131
    disc_hz: float = 3_350.0
    disc_damping: float = 0.016
    disc_share: float = 1.0


def _membrane(hz: float, pressed: Sequence[tuple[float, float]], seconds: float, rng: random.Random) -> Signal:
    """A steel membrane that a magnet pulls until it breaks its own current: a buzz as exact as a tuning fork.

    The breaker opens on the way in, the current dies away with the coil's delay, the spring throws the membrane
    back and the breaker closes. Once the swing is wide it also strikes the magnet's core in every period, and that
    blow is what fills the spectrum up to the tone disc's own ring at about 3.35 kHz. The sound is the acceleration
    of the membrane and of that disc.
    """
    parts = HornParts()
    rate = RATE * HORN_OVERSAMPLE
    count = round(seconds * rate)
    omega = math.tau * hz / parts.sharpened
    dt = 1.0 / rate
    disc_omega = math.tau * parts.disc_hz * rng.uniform(0.985, 1.015)
    x = v = current = disc = disc_v = 0.0
    follow = 1.0 - math.exp(-dt * hz / parts.coil_delay)
    out = [0.0] * count
    presses = [(start * rate, end * rate) for start, end in pressed]
    for index in range(count):
        battery = any(start <= index < end for start, end in presses)
        wanted = 1.0 if battery and x < parts.opens_at else 0.0
        current += follow * (wanted - current)
        push_back = parts.stop_stiffness * max(0.0, x - parts.stop_at)
        acceleration = omega * omega * (parts.pull * current - x - push_back) - 2.0 * parts.damping * omega * v
        v += acceleration * dt
        x += v * dt
        disc_acceleration = (
            -disc_omega * disc_omega * disc - 2.0 * parts.disc_damping * disc_omega * disc_v - acceleration
        )
        disc_v += disc_acceleration * dt
        disc += disc_v * dt
        out[index] = (acceleration + parts.disc_share * (disc_acceleration + acceleration)) / (omega * omega)
    smooth: Signal = out
    for _ in range(3):
        smooth = sfx._lowpass(smooth, 15_000.0 / HORN_OVERSAMPLE)
    return smooth[::HORN_OVERSAMPLE]


def car_horn(rng: random.Random) -> Signal:
    seconds = 6.9
    near = ((0.10, 0.30), (0.46, 1.16))
    far = ((2.75, 2.95), (3.11, 3.81))
    out = _silence(seconds)
    for presses, metres, tail in ((near, 8.0, 0.09), (far, 95.0, 0.09)):
        pair = _silence(seconds)
        for hz in HORN_PAIR:
            _add(pair, _membrane(hz * rng.uniform(0.998, 1.002), presses, seconds, rng), 0.0)
        _add(out, _heard_from(pair, _standing(metres), HORN_ACROSS, 6, tail), 0.0)
    return out


def _standing(metres: float) -> Callable[[float], float]:
    return lambda _t: metres


# -------------------------------------------------------------------------------------------------- 3, her steps
# The pace somebody pushing a stroller walks at. Her legs in the picture go three times as fast (`WALK_CYCLE` at
# `WALK_SPEED` is 5.28 steps a second), faster than anybody walks.
STEPS_PER_SECOND: Final = 1.75
STEP_METRES: Final = 0.62
# The grit under a sole against the heel's knock: 0.4 of the 0.0042 that four recordings of steps on concrete have. The
# player heard both and chose less (inbox #3089 in plush-sparrow).
GRIT_LEVEL: Final = 0.4 * 0.0042


class Shoe(NamedTuple):
    """One of her two shoes on one step: how its heel is built and how the foot comes down this time."""

    heel_hz: float
    contact_ms: float
    strength: float
    # seconds after the heel at which the ball of the foot is down
    toe: float
    grit: float


def _grains(
    rng: random.Random, seconds: float, load: Callable[[float], float], rate: float, middle_hz: float
) -> Signal:
    """What grit between a sole and a slab gives off as weight comes over it: thousands of separate small breaks.

    Few are strong and most are faint, and a small one is met for a shorter time, so it is higher. Every patch of
    sole it is pressed into answers at its own pitch and is still after a few swings, so no pitch stays.
    """
    out = _silence(seconds + 0.02)
    at = 0.0
    while True:
        at += rng.expovariate(rate)
        if at >= seconds:
            return out
        weight = load(at)
        if weight < 0.01:
            continue
        size = min(2.6, rng.gauss(0.0, 1.0))
        hz = min(14_000.0, middle_hz * 2.0 ** (rng.gauss(0.0, 1.05) - 0.35 * size))
        strength = weight * math.exp(1.25 * size - 0.25) * rng.choice((-1.0, 1.0))
        rings = 5.0 / hz
        _add(out, _ring(_contact(110.0 / hz), [Mode(hz, rings, 1.0)], 1.2 * rings), at, strength)


def _bump(at: float, middle: float, before: float, after: float) -> float:
    """A rise and a slower fall, 1 at the middle."""
    return math.exp(-(((at - middle) / (before if at < middle else after)) ** 2))


def _footfall(rng: random.Random, shoe: Shoe) -> Signal:
    """One step on a sidewalk: the heel's dull knock, the sole rolling down over grit, the ball, and the push off.

    A heel on concrete does not ring. It is one push of about 2 ms and the rubber's swing back, gone within 10 ms;
    the leg above it gives a little under 200 Hz. What makes it a step is what comes then, 20 to 30 dB lower and
    twenty times as long: grit under the sole, most as the foot rocks off the heel and again as the ball lands.
    """
    out = _silence(0.52)
    heel = [
        Mode(150.0 * rng.uniform(0.8, 1.25), 0.040, 0.16),
        Mode(shoe.heel_hz, 0.011, 1.0),
        Mode(2.3 * shoe.heel_hz, 0.008, 0.9),
    ]
    push = _contact(shoe.contact_ms)
    # the two faces are rough, so the push itself is uneven
    push = [value * (1.0 + rng.gauss(0.0, 0.15)) for value in push]
    _add(out, _ring(push, heel, 0.08), 0.004, shoe.strength)
    if rng.random() < 0.35:
        # the edge of the heel comes down first, or it lands twice
        _add(out, _ring(_contact(0.8 * shoe.contact_ms), heel[1:], 0.03), 0.004 + rng.uniform(0.008, 0.022), 0.22)
    ball = [Mode(rng.uniform(260.0, 380.0), 0.016, 1.0), Mode(rng.uniform(700.0, 1_100.0), 0.009, 0.6)]
    _add(out, _ring(_contact(rng.uniform(2.0, 3.2)), ball, 0.05), shoe.toe, rng.uniform(0.05, 0.14))
    rocks, leaves = rng.uniform(0.032, 0.046), rng.uniform(0.27, 0.31)
    shares = (rng.uniform(0.5, 1.3), rng.uniform(0.3, 0.9), rng.uniform(0.12, 0.35))

    def load(at: float) -> float:
        rolling = shares[0] * _bump(at, rocks, 0.030, 0.040)
        landing = shares[1] * _bump(at, shoe.toe + 0.006, 0.030, 0.075)
        striking = 3.0 * math.exp(-at / 0.0015)
        return striking + rolling + landing + shares[2] * _bump(at, leaves, 0.110, 0.060)

    _add(out, _grains(rng, 0.45, load, 2_000.0, 2_300.0 * 2.0 ** rng.gauss(0.0, 0.35)), 0.004, shoe.grit)
    return out


def _walk(seconds: float, rng: random.Random) -> Signal:
    """Her steps: a left and a right shoe that differ, and a foot that never comes down the same way twice."""
    out = _silence(seconds)
    shoes = [
        Shoe(rng.uniform(450.0, 490.0), 2.0, 0.74, 0.105, 1.0),
        Shoe(rng.uniform(500.0, 550.0), 1.8, 0.64, 0.098, 1.2),
    ]
    at, side = 0.08, 0
    while at < seconds - 0.5:
        built = shoes[side]
        step = Shoe(
            built.heel_hz * 2.0 ** max(-0.3, min(0.3, rng.gauss(0.0, 0.2))),
            built.contact_ms * rng.uniform(0.85, 1.35),
            built.strength * 10.0 ** (max(-3.0, min(2.0, rng.gauss(0.0, 1.8))) / 20.0),
            built.toe + rng.gauss(0.0, 0.012),
            built.grit * GRIT_LEVEL * 10.0 ** (rng.gauss(0.0, 1.8) / 20.0),
        )
        _add(out, _footfall(rng, step), at)
        at += rng.gauss(1.0, 0.03) / STEPS_PER_SECOND
        side = 1 - side
    return out


def her_steps(rng: random.Random) -> Signal:
    """Her shoes alone, wherever she walks without the stroller too."""
    return _heard_from(_walk(7.7, rng), _standing(1.2), 1.5, 2, 0.0)


# ---------------------------------------------------------------------------------------- 4, the stroller's wheels
# as fast as whoever pushes it walks
ROLLING_SPEED: Final = STEPS_PER_SECOND * STEP_METRES
JOINT_METRES: Final = 0.010
# What a tire meets, each a push against the sidewalk's own grain, which is 1: a stone or a pit, the far edge of a
# joint between two slabs, and its own worn spot, once a turn.
STONES_PER_SECOND: Final = 5.0
STONE_PUSH: Final = 5.0
JOINT_PUSH: Final = 18.0
WORN_PUSH: Final = 5.0
# above this a soft tire closes over the grain more and more
TEXTURE_HZ: Final = 400.0
# how unlike in roughness one hand's width of concrete is to the next
PATCHINESS: Final = 0.3
# a tire on its rim up to about 500 Hz, then the rim and the frame it hangs in: Hz, seconds to fall 60 dB, share
TIRE_MODES: Final = (
    Mode(118.0, 0.060, 0.55),
    Mode(205.0, 0.045, 0.85),
    Mode(330.0, 0.032, 1.05),
    Mode(540.0, 0.022, 1.6),
    Mode(980.0, 0.014, 2.6),
    Mode(1_850.0, 0.010, 4.0),
    Mode(3_300.0, 0.007, 5.0),
    Mode(5_600.0, 0.005, 9.0),
)


class Knock(NamedTuple):
    """One place on the ground that a tire strikes: when the first wheel of its track is there, and how hard."""

    at: float
    strength: float
    contact_ms: float


def _tire(rng: random.Random) -> list[Mode]:
    """A small wheel with a soft tire: rubber and rim give off a few low tones, all dead within a few swings.

    What it is struck by changes and these stay, so that everything it meets comes from the one thing that rolls.
    """
    built = rng.uniform(0.92, 1.09)
    return [mode._replace(hz=mode.hz * built * rng.uniform(0.97, 1.03)) for mode in TIRE_MODES]


def _blow(rng: random.Random, milliseconds: float) -> Signal:
    """One push whose height, not its sum, is 1, uneven as two rough faces are."""
    push = _contact(milliseconds)
    top = max(push)
    return [value / top * (1.0 + rng.gauss(0.0, 0.15)) for value in push]


def _texture(count: int, rng: random.Random) -> Signal:
    """The push of the sidewalk's own grain on a tire that rolls over it, its RMS 1.

    At her pace 200 Hz is a grain of 5 mm and 1 kHz one of 1 mm; the soft tire closes over the finer ones. One hand's
    width of concrete is rougher than the next, several a second, and nothing slower: a slow swell reads as surf.
    """
    grain = sfx._lowpass(sfx._pink_noise(count, rng), TEXTURE_HZ)
    patches = _to_rms(sfx._biquad(sfx._biquad(sfx._noise(count, rng), "lowpass", 22.0), "highpass", 6.0), 1.0)
    return _to_rms([value * math.exp(PATCHINESS * patch) for value, patch in zip(grain, patches, strict=True)], 1.0)


def _track(seconds: float, rng: random.Random) -> list[Knock]:
    """What lies in the way of the wheels of one side: stones and pits as they come, and the joints of the slabs."""
    knocks = []
    at = rng.expovariate(STONES_PER_SECOND)
    while at < seconds:
        size = min(1.5, rng.gauss(0.0, 1.0))
        knocks.append(Knock(at, STONE_PUSH * math.exp(0.8 * size), rng.uniform(0.5, 1.8)))
        at += rng.expovariate(STONES_PER_SECOND)
    # she never crosses a joint quite square, so one side is there first; a tire drops off one edge and climbs the next
    at = 0.33 + rng.uniform(0.0, 0.012)
    while at < seconds:
        knocks.append(Knock(at, 0.6 * JOINT_PUSH * rng.uniform(0.8, 1.2), rng.uniform(2.2, 3.2)))
        knocks.append(
            Knock(at + JOINT_METRES / ROLLING_SPEED, JOINT_PUSH * rng.uniform(0.8, 1.2), rng.uniform(1.2, 1.8))
        )
        at += SLAB / PX_PER_METRE / ROLLING_SPEED
    return knocks


def _wheels(seconds: float, rng: random.Random) -> Signal:
    """Four rubber tires on a sidewalk, each a body pushed by its grain, its stones, its joints and its own worn spot.

    The back wheels meet what the front ones met, a wheelbase later.
    """
    count = round(seconds * RATE)
    out = _silence(seconds)
    late = WHEELBASE / PX_PER_METRE / ROLLING_SPEED
    turn = math.tau * WHEEL_RADIUS / PX_PER_METRE / ROLLING_SPEED
    for _side in range(2):
        track = _track(seconds, rng)
        for axle in range(2):
            push = _texture(count, rng)
            for knock in track:
                _add(push, _blow(rng, knock.contact_ms), knock.at + axle * late, knock.strength * rng.uniform(0.6, 1.1))
            at = rng.uniform(0.0, turn)
            while at < seconds:
                _add(push, _blow(rng, 4.0), at, WORN_PUSH * rng.uniform(0.8, 1.2))
                at += turn * rng.uniform(0.995, 1.005)
            _add(out, _ring(push, _tire(rng), seconds), 0.0)
    return out


def stroller_wheels(rng: random.Random) -> Signal:
    """The stroller's tires alone, rolling at the pace of her steps."""
    return _ease_out(_heard_from(_wheels(7.7, rng), _standing(1.2), 1.5, 2, 0.0), 0.3)


# ------------------------------------------------------------------------------------------------- 5, the baby
class Voiced(NamedTuple):
    """One breath out, or the gasp in after it. Each curve runs over its own length, from 0 to 1."""

    at: float
    seconds: float
    pitch: Curve
    level: Curve
    mouth: Curve
    rough: Curve
    breath: float


VOICE_OVERSAMPLE: Final = 4
# the speed of sound over a head 11 cm across, round its edge
HEAD_BAFFLE_HZ: Final = 1_000.0
# how wide the throat's lowest three tones are, in Hz: soft wet walls and an open mouth
FORMANT_WIDTHS: Final = (420.0, 280.0, 300.0)
# how much of the flow in the worst of a cry is torn air
TEARING: Final = 0.5


def _wavering(rng: random.Random, low: float, high: float) -> Callable[[float], float]:
    """A slow unrest around 0 with a spread of 1, as of a muscle that holds: a few swings a second, never regular."""
    swings = [(rng.uniform(low, high), rng.uniform(0.0, math.tau)) for _ in range(5)]
    return lambda at: math.sqrt(2.0 / 5.0) * sum(math.sin(math.tau * hz * at + phase) for hz, phase in swings)


def _folds(sound: Voiced, rng: random.Random) -> Signal:
    """The flow the vocal folds let through, as its rate of change: open slowly, shut at once, period by period.

    One period is almost the last one again, a quarter of a percent off in length and in strength: what moves is
    slow, the pitch by some cents and the loudness by about a decibel a few times a second. Louder is also
    sharper, since folds pressed harder meet faster. In the worst of a cry every other period is weaker, which
    puts tones halfway between the harmonics, and the air tears as it is let through; the beat itself holds.
    """
    rate = RATE * VOICE_OVERSAMPLE
    count = round(sound.seconds * rate)
    out = [0.0] * count
    index, period_number = 0.0, 0
    lowest = math.sin(1.45 * math.pi)
    drift, tremble, swell = _wavering(rng, 2.0, 6.0), _wavering(rng, 6.0, 15.0), _wavering(rng, 3.0, 12.0)
    torn = 0.0
    while index < count:
        share, now = index / count, index / rate
        rough = _curve(sound.rough, share)
        # towards the end of a long breath the hold gives way and the pitch trembles
        tired = max(0.0, share - 0.55) * min(1.0, sound.seconds)
        cents = 20.0 * drift(now) + (10.0 + 14.0 * rough + 55.0 * tired) * tremble(now) + rng.gauss(0.0, 3.0)
        length = rate / (_smooth_curve(sound.pitch, share) * 2.0 ** (cents / 1_200.0))
        level = _smooth_curve(sound.level, share, 0.02)
        strength = level * 10.0 ** ((0.7 * swell(now) + rng.gauss(0.0, 0.25 + 0.4 * rough)) / 20.0)
        if period_number % 2:
            strength *= 1.0 - 0.4 * rough
        pressed = min(1.0, level)
        opens, shuts = (0.60 - 0.20 * pressed**2) * length, (0.006 + 0.030 * (1.0 - pressed) ** 2) * length
        for sample in range(math.ceil(index), min(count, math.ceil(index + length))):
            t = sample - index
            if t < opens:
                # the flow swells and turns; its rate of change is at its lowest as the folds meet
                flowing = math.sin(1.45 * math.pi * t / opens) * (t / opens) ** 0.8
                torn += 0.35 * (rng.gauss(0.0, 1.0) - torn)
                out[sample] = strength * (flowing + TEARING * rough * torn * math.sin(math.pi * t / opens))
            else:
                out[sample] = strength * lowest * math.exp(-(t - opens) / shuts)
        index += length
        period_number += 1
    smooth: Signal = out
    for _ in range(2):
        smooth = sfx._lowpass(smooth, 18_000.0 / VOICE_OVERSAMPLE)
    return smooth[::VOICE_OVERSAMPLE]


def _tract(flow: Signal, mouth: Curve) -> Signal:
    """A throat and mouth 7.5 cm long, closed at the folds: a tube that rings near 1.1, 3.4, 5.7 kHz and on up.

    A mouth thrown open lifts the first and lowers the second, as in any "ah", and it moves all through a cry. The
    tones above matter as much as the first: leave them out and the voice loses everything over 4 kHz.
    """
    voice = flow
    block = 48
    for number in range(11):
        nominal = 1_120.0 * (2 * number + 1)
        if nominal > 23_000.0:
            break
        bandwidth = FORMANT_WIDTHS[number] if number < len(FORMANT_WIDTHS) else 170.0 + 0.055 * nominal
        radius = math.exp(-math.pi * bandwidth / RATE)
        a1 = gain = 0.0
        a2 = -radius * radius
        y1 = y2 = 0.0
        shaped = [0.0] * len(voice)
        for index, value in enumerate(voice):
            if index % block == 0:
                opened = _curve(mouth, index / len(voice))
                hz = nominal
                if number == 0:
                    hz = 740.0 + 560.0 * opened
                elif number == 1:
                    hz = 3_300.0 - 550.0 * opened
                a1 = 2.0 * radius * math.cos(math.tau * hz / RATE)
                gain = 1.0 - a1 - a2
            y0 = gain * value + a1 * y1 + a2 * y2
            y2, y1 = y1, y0
            shaped[index] = y0
        voice = shaped
    # low tones go round a baby's head and high ones off its face: up to 6 dB more in front, from about 1 kHz
    around = sfx._lowpass(voice, HEAD_BAFFLE_HZ)
    return [2.0 * value - low for value, low in zip(voice, around, strict=True)]


def _breathed(sound: Voiced, rng: random.Random) -> Signal:
    flow = _folds(sound, rng)
    count = len(flow)
    noise = sfx._biquad(sfx._noise(count, rng), "highpass", 900.0)
    mixed = [
        value + sound.breath * _curve(sound.level, index / count) * noise[index] for index, value in enumerate(flow)
    ]
    return _ease_out(_tract(mixed, sound.mouth), 0.02)


def _over(seconds: float, points: Curve) -> Curve:
    """Points given in seconds from the start (or, below 0, from the end), as shares of the whole."""
    return [((at if at >= 0.0 else seconds + at) / seconds, value) for at, value in points]


def _cry(rng: random.Random, at: float, seconds: float, top: float, level: float, rough: Curve) -> list[Voiced]:
    """A breath out and the gasp in after it.

    The voice slides up into the note in 50 ms, climbs to its top within the first third, sinks, and slides off at
    the end while its breath runs out over the last sixth of a second.
    """
    peak = rng.uniform(0.2, 0.42) * seconds
    middle = 0.5 * (peak + seconds)
    pitch = _over(
        seconds,
        [
            (0.0, 0.72 * top),
            (0.05, rng.uniform(0.86, 0.92) * top),
            (0.6 * peak, rng.uniform(0.92, 0.96) * top),
            (peak, top),
            (middle, rng.uniform(0.87, 0.93) * top),
            (-0.14, rng.uniform(0.80, 0.86) * top),
            (0.999 * seconds, 0.68 * top),
        ],
    )
    swell = _over(
        seconds,
        [
            (0.0, 0.03 * level),
            (0.045, 0.55 * level),
            (0.13, 0.85 * level),
            (peak, level),
            (middle, rng.uniform(0.66, 0.86) * level),
            (-0.17, 0.56 * level),
            (-0.06, 0.25 * level),
            (0.999 * seconds, 0.01 * level),
        ],
    )
    mouth = _over(
        seconds,
        [(0.0, 0.2), (0.10, 0.7), (peak, rng.uniform(0.85, 1.0)), (middle, rng.uniform(0.6, 0.95)), (-0.05, 0.3)],
    )
    out = Voiced(at, seconds, pitch, swell, mouth, rough, 0.008)
    gulp = rng.uniform(0.10, 0.15)
    gasp = Voiced(
        at + seconds + rng.uniform(0.03, 0.06),
        0.30,
        _over(0.30, [(0.0, 690.0), (0.4 * gulp, 640.0), (gulp, 470.0)]),
        _over(
            0.30,
            [(0.0, 0.2 * level), (0.012, 0.75 * level), (0.4 * gulp, 0.35 * level), (gulp, 0.07 * level), (0.299, 0.0)],
        ),
        [(0.0, 0.9), (1.0, 0.5)],
        [(0.0, 0.3)],
        0.4,
    )
    return [out, gasp]


def baby_fussing_to_crying(rng: random.Random) -> Signal:
    seconds = 7.9
    out = _silence(seconds)
    sounds: list[Voiced] = []
    for at, long, start, top, level in (
        (0.08, 0.24, 385.0, 430.0, 0.20),
        (0.56, 0.20, 400.0, 445.0, 0.18),
        (0.98, 0.36, 395.0, 465.0, 0.30),
    ):
        bend = _over(long, [(0.0, 0.9 * start), (0.05, start), (0.45 * long, top), (0.999 * long, 0.84 * start)])
        swell = _over(long, [(0.0, 0.0), (0.06, 0.8 * level), (0.45 * long, level), (0.999 * long, 0.0)])
        sounds.append(Voiced(at, long, bend, swell, [(0.0, 0.0), (0.5, 0.35), (1.0, 0.1)], [(0.0, 0.25)], 0.10))
        # between them she breathes in through her nose and lips
        _add(out, _tract(_scrape(rng, 0.17, 700.0, 6_000.0), [(0.0, 0.2)]), at + long + 0.03, 0.10 * level)
    calm: Curve = [(0.0, 0.0)]
    sounds += _cry(rng, 1.62, 0.62, 480.0, 0.45, calm)
    sounds += _cry(rng, 2.64, 0.80, 530.0, 0.68, calm)
    sounds += _cry(rng, 3.84, 0.96, 580.0, 0.86, [(0.0, 0.0), (0.7, 0.0), (0.85, 0.25), (1.0, 0.1)])
    sounds += _cry(
        rng, 5.20, 1.16, 640.0, 1.0, [(0.0, 0.0), (0.2, 0.1), (0.34, 0.6), (0.55, 0.45), (0.7, 0.1), (1.0, 0.2)]
    )
    sounds += _cry(rng, 6.76, 0.86, 620.0, 0.95, [(0.0, 0.0), (0.4, 0.4), (0.7, 0.1), (1.0, 0.1)])[:1]
    for sound in sounds:
        _add(out, _breathed(sound, rng), sound.at)
    return _heard_from(out, _standing(1.0), 1.5, 3, 0.13)


# ---------------------------------------------------------------------------------------- levels, letters, files
class Take(NamedTuple):
    """A file the player chose, kept as they heard it: the number its source was seeded with, and its highest sample."""

    source: int
    peak: float


class Recipe(NamedTuple):
    """A sound, how loud its file is, and how loud the game plays that file."""

    sound: Callable[[random.Random], Signal]
    lufs: float = TARGET_LUFS
    # made at the default seed, in place of a draw matched to `lufs`
    take: Take | None = None
    # what the game adds to the file's level when it plays it; the key file carries it to whoever installs the sounds
    game_db: float = 0.0
    # SHA-256 of the file the player approved, which the suite holds the default seed's file to
    approved: str = ""


# Her steps and the stroller's wheels are two sounds, each a file of its own. Played together, the wheels' file is
# 7.4 dB under the steps' file, the balance the player chose, and all five are the files they approved (inbox #3089 in
# plush-sparrow). A change that moves a sample of one goes back to them.
SOUNDS: Final[dict[str, Recipe]] = {
    "ice-cream-truck": Recipe(
        ice_cream_truck, approved="14fc33d01545ad501db35390e2012bffe9168d54f4adf628d3232131fb630d19"
    ),
    "car-horn-near-and-far": Recipe(
        car_horn, approved="ca9c1ee3d274e7278f2960a1c97b9c297b56cb696df80d3e9697940457c1b731"
    ),
    "her-steps": Recipe(
        her_steps,
        STEPS_LUFS,
        take=Take(7, 0.45),
        approved="3ac48d271b36c6e2da4f9e9c5ee90057bd13bba994023e318630d1d2940713db",
    ),
    "stroller-wheels": Recipe(
        stroller_wheels, game_db=-7.4, approved="53ef4d81183a0cb1e0cd82c991a5c20dfbbe2da3a8072c0c87130c3e3bf84a12"
    ),
    "baby-fussing-to-crying": Recipe(
        baby_fussing_to_crying, approved="f35f3dfc6b5bfaa3c51b29b9e77968169cb7af7368ac89de21c1fad1a259cc6a"
    ),
}


def loudness_lufs(values: Sequence[float]) -> float:
    """Integrated loudness of a mono file (ITU-R BS.1770): the ear's weighting, and pauses left out by its gates."""
    x1 = x2 = y1 = y2 = 0.0
    u1 = u2 = w1 = w2 = 0.0
    squares = [0.0]
    for x0 in values:
        y0 = 1.53512485958697 * x0 - 2.69169618940638 * x1 + 1.19839281085285 * x2
        y0 += 1.69065929318241 * y1 - 0.73248077421585 * y2
        w0 = y0 - 2.0 * u1 + u2 + 1.99004745483398 * w1 - 0.99007225036621 * w2
        x2, x1 = x1, x0
        y2, y1 = y1, y0
        u2, u1 = u1, y0
        w2, w1 = w1, w0
        squares.append(squares[-1] + w0 * w0)
    block, hop = round(0.4 * RATE), round(0.1 * RATE)
    powers = [(squares[i + block] - squares[i]) / block for i in range(0, len(values) - block + 1, hop)]

    def level(power: float) -> float:
        return -0.691 + 10.0 * math.log10(power + 1e-20)

    heard = [power for power in powers if level(power) > -70.0]
    if not heard:
        return -math.inf
    gate = level(sum(heard) / len(heard)) - 10.0
    loud = [power for power in heard if level(power) > gate]
    return level(sum(loud) / len(loud))


def finish(values: Signal, lufs: float = TARGET_LUFS) -> Signal:
    """Clean ends, the length all five share, and the loudness. One too spiky for it is an error, never clipped."""
    ended: Signal = sfx._prepare(sfx._biquad(values, "highpass", 25.0))
    if len(ended) > round(FILE_SECONDS * RATE):
        raise ValueError(f"the sound is longer than the {FILE_SECONDS} s every file has")
    ended[0] = ended[-1] = 0.0
    ended += [0.0] * (round(FILE_SECONDS * RATE) - len(ended))
    scale = 10.0 ** ((lufs - loudness_lufs(ended)) / 20.0)
    ended = [value * scale for value in ended]
    if _peak(ended) > PEAK_CEILING:
        raise ValueError(f"peak {_peak(ended):.2f} at {lufs} LUFS is over the ceiling of {PEAK_CEILING}")
    return ended


def finish_take(values: Signal, peak: float) -> Signal:
    """A take as it was heard: nothing filtered, its highest sample at `peak`, then silence to the shared length."""
    scale = peak / _peak(values)
    return [value * scale for value in values] + _silence(FILE_SECONDS - len(values) / RATE)


def letters_for(seed: int) -> dict[str, str]:
    """Which sound stands behind each letter, shuffled by the seed."""
    names = sorted(SOUNDS)
    sfx._rng(seed, "letters").shuffle(names)
    return dict(zip(LETTERS, names, strict=True))


def make(name: str, seed: int) -> Signal:
    recipe = SOUNDS[name]
    if recipe.take and seed == DEFAULT_SEED:
        return finish_take(recipe.sound(random.Random(recipe.take.source)), recipe.take.peak)
    return finish(recipe.sound(sfx._rng(seed, name)), recipe.lufs)


def _report(values: Signal, data: bytes, picture: Path) -> dict[str, object]:
    frames = sfx._spectrogram(values)
    picture.write_bytes(sfx._picture(values, frames))
    analysis = sfx._analysis(values, sfx._pcm_bytes(values), frames)
    return {
        "seconds": round(len(values) / RATE, 3),
        "loudness_lufs": round(loudness_lufs(values), 2),
        "peak_dbfs": analysis["peak_dbfs"],
        "clipped_samples": analysis["clipped_samples"],
        "centroid_hz": analysis["centroid_hz"],
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Make the five sounds to guess: 48 kHz mono PCM16 WAVs of one length, named by neutral letters in "
            "shuffled order. What each letter is goes to a folder of its own. It never plays them."
        ),
        epilog="example: uv run python tools/guess-the-sound.py --output build/guess/listen --key build/guess/key",
    )
    parser.add_argument(
        "--output", type=Path, default=DEFAULT_OUTPUT, metavar="DIR", help=f"the five WAVs (default: {DEFAULT_OUTPUT})"
    )
    parser.add_argument(
        "--key",
        type=Path,
        default=DEFAULT_KEY,
        metavar="DIR",
        help=f"the key, the pictures and the numbers, not for whoever guesses (default: {DEFAULT_KEY})",
    )
    parser.add_argument(
        "--seed", type=int, default=DEFAULT_SEED, metavar="INTEGER", help=f"master seed (default: {DEFAULT_SEED})"
    )
    parser.add_argument(
        "--only",
        choices=tuple(SOUNDS),
        help="make one sound while working on it, under its own name in the key folder, and no lettered file",
    )
    args = parser.parse_args(argv)
    if args.output.resolve() == args.key.resolve():
        parser.error("--key must not be the folder of the WAVs: it says what each letter is")
    return args


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv)
    args.key.mkdir(parents=True, exist_ok=True)
    if args.only:
        values = make(args.only, args.seed)
        data = sfx._wav_bytes(values)
        (args.key / f"{args.only}.wav").write_bytes(data)
        print(json.dumps(_report(values, data, args.key / f"{args.only}.png"), indent=2))
        return 0
    args.output.mkdir(parents=True, exist_ok=True)
    key: dict[str, object] = {}
    for letter, name in letters_for(args.seed).items():
        values = make(name, args.seed)
        data = sfx._wav_bytes(values)
        (args.output / f"{letter}.wav").write_bytes(data)
        report = _report(values, data, args.key / f"{name}.png")
        key[letter] = {"sound": name, "game_db": SOUNDS[name].game_db, **report}
        print(f"{letter}.wav  {report['seconds']} s  {report['loudness_lufs']} LUFS  peak {report['peak_dbfs']} dBFS")
    (args.key / "key.json").write_text(json.dumps({"seed": args.seed, "letters": key}, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
