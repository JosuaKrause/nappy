#!/usr/bin/env python3
"""Four sounds to guess, each worked out from what vibrates: a truck's chime, a horn, her steps, the baby.

Nothing here is a recording or is shaped by ear. Each sound is a source (tines, a membrane, a shoe and a wheel,
vocal folds) driving the bodies it is fastened to and heard over the ground between it and a listener. The
numbers are published ones, the game's own, or measured on openly licensed recordings; the decision record of
this test (quiet-marmot) lists each with its source.

The listening folder holds the four WAVs under neutral letters and nothing else. What each letter is, the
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
LETTERS: Final = ("K", "M", "R", "T")

TARGET_LUFS: Final = -28.0
PEAK_CEILING: Final = 0.70
# all four are as long as each other, so that a length seen anywhere else says nothing about a letter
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


# -------------------------------------------------------------------------------- 3, her steps and the stroller
# The wheels stay well under the steps: "a step needs to be way more subtle and wheel sound is even quieter"
# (copper-lark). At these two they are together 6 dB quieter than the steps.
JOINT_LEVEL: Final = 0.19
ROLLING_LEVEL: Final = 0.16


def _step(rng: random.Random, side: int, strength: float) -> tuple[Signal, Signal]:
    """One footfall on concrete, which does not ring: what sounds is the shoe. The heel's block, then the flat sole."""
    detune = 1.0 + 0.03 * side + rng.uniform(-0.03, 0.03)
    heel_modes = [
        Mode(235.0 * detune, 0.030, 0.30),
        Mode(560.0 * detune, 0.030, 0.9),
        Mode(1_240.0 * detune, 0.018, 1.0),
        Mode(2_650.0 * detune, 0.010, 0.9),
    ]
    sole_modes = [
        Mode(310.0 * detune, 0.026, 0.20),
        Mode(820.0 * detune, 0.022, 0.6),
        Mode(1_900.0 * detune, 0.013, 0.9),
        Mode(4_100.0 * detune, 0.007, 0.8),
    ]
    heel = _ring(_contact(0.45), heel_modes, 0.09)
    sole = _ring(_contact(0.35), sole_modes, 0.07)
    _add(sole, _scrape(rng, 0.022, 1_600.0, 7_000.0), 0.001, 0.10)
    return [strength * value for value in heel], [0.62 * strength * value for value in sole]


def _joint(rng: random.Random, axle: int) -> Signal:
    """An axle over a joint: each wheel drops off one edge and climbs the next, and the frame above it rattles."""
    speed = WALK_SPEED / PX_PER_METRE
    # the tire's own thud, then the steel tubes, which ring four times as long as a shoe does
    frame = [
        Mode(330.0 + 25.0 * axle, 0.022, 0.35),
        Mode(1_130.0 + 70.0 * axle, 0.070, 0.45),
        Mode(2_140.0 - 110.0 * axle, 0.062, 0.7),
        Mode(3_420.0 + 160.0 * axle, 0.050, 0.8),
        Mode(5_150.0 - 210.0 * axle, 0.036, 0.6),
    ]
    out = _silence(0.14)
    for wheel in range(2):
        start = wheel * rng.uniform(0.003, 0.009)
        for edge in range(2):
            blow = _ring(_contact(0.3), frame, 0.12)
            _add(out, blow, start + edge * 0.010 / speed, rng.uniform(0.75, 1.1) * (0.6 if edge == 0 else 1.0))
    # a buckle and a folding joint, loose in their holes, bounce on after the blow
    at, strength = 0.008, 0.45
    while strength > 0.06:
        tick = _ring(_contact(0.12), [Mode(rng.uniform(3_800.0, 6_200.0), 0.010, 1.0)], 0.02)
        _add(out, tick, at, strength)
        at += rng.uniform(0.007, 0.016)
        strength *= rng.uniform(0.55, 0.8)
    return out


def _rolling(seconds: float, rng: random.Random) -> Signal:
    """Four rubber wheels on troweled concrete: separate grains under the tread, never a steady wash.

    Each wheel meets a grain now and then, harder at one place on its own turn, and passes it to the rubber, which
    lets little through above a kilohertz.
    """
    out = _silence(seconds)
    turn = WALK_SPEED / (math.tau * WHEEL_RADIUS)
    for wheel in range(4):
        phase = rng.random()
        modes = [
            Mode(265.0 + 22.0 * wheel, 0.022, 0.8),
            Mode(640.0 + 45.0 * wheel, 0.014, 0.6),
            Mode(1_500.0, 0.008, 0.3),
        ]
        at = 0.0
        while at < seconds - 0.05:
            at += rng.expovariate(26.0)
            flat = 0.5 + 0.5 * math.cos(math.tau * (at * turn * (1.0 + 0.01 * wheel) + phase))
            _add(out, _ring(_contact(1.2), modes, 0.03), at, (0.25 + 0.75 * flat**3) * rng.uniform(0.2, 1.0) ** 2)
    return out


def steps_with_stroller(rng: random.Random) -> Signal:
    seconds = 6.4
    out = _silence(seconds)
    step_every = 0.5 * WALK_CYCLE / WALK_SPEED
    # heel to sole is a tenth of a second at a stroll of two steps a second, and shrinks with the step
    heel_to_sole = 0.100 * step_every / 0.5
    at, side = 0.10, 1
    while at < seconds - 0.25:
        heel, sole = _step(rng, side, (1.0 if side > 0 else 0.86) * rng.uniform(0.85, 1.12))
        begins = at + rng.uniform(-0.006, 0.006)
        _add(out, heel, begins)
        _add(out, sole, begins + heel_to_sole * rng.uniform(0.9, 1.1))
        _add(out, _scrape(rng, 0.03, 1_200.0, 5_000.0), begins + 0.62 * 2.0 * step_every, 0.012)
        at += step_every
        side = -side
    for axle in range(2):
        at = 0.17 + axle * WHEELBASE / WALK_SPEED
        while at < seconds - 0.2:
            _add(out, _joint(rng, axle), at + rng.uniform(-0.003, 0.003), JOINT_LEVEL * rng.uniform(0.8, 1.15))
            at += SLAB / WALK_SPEED
    _add(out, _rolling(seconds, rng), 0.0, ROLLING_LEVEL)
    return _heard_from(out, _standing(1.2), 1.5, 2, 0.0)


# ------------------------------------------------------------------------------------------------- 4, the baby
class Voiced(NamedTuple):
    """One breath out, or the gasp in after it: its pitch, loudness, open mouth and roughness over its own length."""

    at: float
    seconds: float
    pitch: Curve
    level: Curve
    mouth: float
    rough: Curve
    breath: float
    # the share of it, from and to, in which the voice breaks into the octave
    breaks: tuple[float, float] = (0.0, 0.0)


VOICE_OVERSAMPLE: Final = 4
# the speed of sound over a head 11 cm across, round its edge
HEAD_BAFFLE_HZ: Final = 1_000.0


def _folds(sound: Voiced, rng: random.Random) -> Signal:
    """The flow the vocal folds let through, as its rate of change: open slowly, shut at once, period by period.

    Every period is a little off in length and strength. Upset, two things come on top: every other period grows
    weaker, which puts tones halfway between the harmonics, and at the worst the periods lose their order.
    """
    rate = RATE * VOICE_OVERSAMPLE
    count = round(sound.seconds * rate)
    out = [0.0] * count
    index, period_number, wander = 0.0, 0, 0.0
    lowest = math.sin(1.45 * math.pi)
    while index < count:
        share = index / count
        rough = _curve(sound.rough, share)
        wander = 0.92 * wander + rng.gauss(0.0, 0.004)
        chaos = rng.gauss(0.0, 0.10 * max(0.0, rough - 0.5) * 2.0)
        if sound.breaks[0] <= share < sound.breaks[1]:
            rough = 0.0
        hz = (
            _curve(sound.pitch, share)
            * (2.0 if sound.breaks[0] <= share < sound.breaks[1] else 1.0)
            * (1.0 + wander + rng.gauss(0.0, 0.006) + max(-0.3, min(0.3, chaos)))
        )
        length = rate / hz
        strength = _curve(sound.level, share) * (1.0 + rng.gauss(0.0, 0.04 + 0.25 * max(0.0, rough - 0.5)))
        if period_number % 2:
            strength *= 1.0 - 0.55 * min(1.0, 1.6 * rough)
        opens, shuts = 0.56 * length, 0.010 * length
        for sample in range(math.ceil(index), min(count, math.ceil(index + length))):
            t = sample - index
            if t < opens:
                # the flow swells and turns; its rate of change is at its lowest as the folds meet
                out[sample] = strength * math.sin(1.45 * math.pi * t / opens) * (t / opens) ** 0.8
            else:
                out[sample] = strength * lowest * math.exp(-(t - opens) / shuts)
        index += length
        period_number += 1
    smooth: Signal = out
    for _ in range(2):
        smooth = sfx._lowpass(smooth, 14_000.0 / VOICE_OVERSAMPLE)
    return smooth[::VOICE_OVERSAMPLE]


def _tract(flow: Signal, mouth: float) -> Signal:
    """A throat and mouth 7.5 cm long, closed at the folds: a tube that rings near 1.1, 3.3, 5.5 kHz and on up.

    An open mouth lifts the lower two. The tones above matter as much as the first: leave them out and the voice
    loses everything over 4 kHz, where a cry has a second hump.
    """
    voice = flow
    for number in range(11):
        hz = 1_120.0 * (2 * number + 1)
        if number == 0:
            hz = 640.0 + 480.0 * mouth
        elif number == 1:
            hz = 2_750.0 + 750.0 * mouth
        elif number == 2:
            hz = 5_200.0
        if hz > 23_000.0:
            break
        bandwidth = (330.0, 260.0, 300.0)[number] if number < 3 else 170.0 + 0.055 * hz
        radius = math.exp(-math.pi * bandwidth / RATE)
        a1, a2 = 2.0 * radius * math.cos(math.tau * hz / RATE), -radius * radius
        gain = 1.0 - a1 - a2
        y1 = y2 = 0.0
        shaped = [0.0] * len(voice)
        for index, value in enumerate(voice):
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
    voice = _tract(mixed, sound.mouth)
    edge = round(0.012 * RATE)
    for index in range(min(edge, count // 2)):
        gain = math.sin(0.5 * math.pi * index / edge) ** 2
        voice[index] *= gain
        voice[-1 - index] *= gain
    return voice


def _cry(
    at: float, seconds: float, top: float, level: float, rough: Curve, peak: float = 0.27, mouth: float = 1.0
) -> list[Voiced]:
    """A breath out, up at once to its top (at the share `peak`) and slowly down, then the gasp in: short, falling."""
    rise = [(0.0, 0.76 * top), (0.4 * peak, 0.93 * top), (peak, top)]
    left = 1.0 - peak
    fall = [(peak + 0.4 * left, 0.89 * top), (peak + 0.75 * left, 0.78 * top), (1.0, 0.62 * top)]
    swell = [(0.0, 0.25 * level), (0.12, 0.8 * level), (0.35, level), (0.8, 0.7 * level), (1.0, 0.12 * level)]
    out = Voiced(at, seconds, rise + fall, swell, mouth, rough, 0.05)
    gasp = Voiced(
        at + seconds + 0.055,
        0.125,
        [(0.0, 720.0), (0.4, 660.0), (1.0, 480.0)],
        [(0.0, 0.3 * level), (0.3, 0.42 * level), (1.0, 0.1 * level)],
        0.75,
        [(0.0, 0.05)],
        0.7,
    )
    return [out, gasp]


def baby_fussing_to_crying(rng: random.Random) -> Signal:
    seconds = 7.9
    creaky: Curve = [(0.0, 0.5), (0.4, 0.1), (1.0, 0.45)]
    sounds: list[Voiced] = []
    for at, long, start, end, level, mouth in (
        (0.10, 0.17, 425.0, 395.0, 0.30, 0.10),
        (0.48, 0.13, 440.0, 400.0, 0.26, 0.10),
        (0.86, 0.27, 400.0, 415.0, 0.38, 0.25),
        (1.42, 0.20, 455.0, 405.0, 0.42, 0.35),
    ):
        bend = [(0.0, start * 0.94), (0.3, max(start, end) * 1.04), (1.0, end * 0.95)]
        swell = [(0.0, 0.3 * level), (0.35, level), (1.0, 0.15 * level)]
        sounds.append(Voiced(at, long, bend, swell, mouth, creaky, 0.30))
    sounds += _cry(1.95, 0.58, 465.0, 0.42, [(0.0, 0.0)], 0.40, 0.55)
    sounds += _cry(2.95, 0.78, 515.0, 0.70, [(0.0, 0.0), (0.8, 0.0), (1.0, 0.3)], 0.22, 0.85)
    sounds += _cry(4.12, 0.95, 555.0, 0.92, [(0.0, 0.1), (0.3, 0.0), (0.7, 0.0), (0.85, 0.4), (1.0, 0.4)], 0.33)
    hard: Curve = [(0.0, 0.2), (0.22, 0.1), (0.3, 0.75), (0.5, 0.7), (0.58, 0.1), (0.8, 0.3), (1.0, 0.5)]
    broken = _cry(5.45, 1.12, 590.0, 1.0, hard, 0.18)
    sounds += [broken[0]._replace(breaks=(0.64, 0.72)), broken[1]]
    sounds.append(_cry(6.96, 0.80, 600.0, 0.95, [(0.0, 0.2), (0.4, 0.6), (0.6, 0.2), (1.0, 0.5)], 0.45)[0])
    out = _silence(seconds)
    for sound in sounds:
        _add(out, _breathed(sound, rng), sound.at)
    return _heard_from(out, _standing(1.0), 1.5, 2, 0.0)


# ---------------------------------------------------------------------------------------- levels, letters, files
SOUNDS: Final[dict[str, Callable[[random.Random], Signal]]] = {
    "ice-cream-truck": ice_cream_truck,
    "car-horn-near-and-far": car_horn,
    "steps-with-the-stroller": steps_with_stroller,
    "baby-fussing-to-crying": baby_fussing_to_crying,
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


def finish(values: Signal) -> Signal:
    """Clean ends, then the one loudness and length all four share. One too spiky for it is an error, never clipped."""
    ended: Signal = sfx._prepare(sfx._biquad(values, "highpass", 25.0))
    if len(ended) > round(FILE_SECONDS * RATE):
        raise ValueError(f"the sound is longer than the {FILE_SECONDS} s every file has")
    ended[0] = ended[-1] = 0.0
    ended += [0.0] * (round(FILE_SECONDS * RATE) - len(ended))
    scale = 10.0 ** ((TARGET_LUFS - loudness_lufs(ended)) / 20.0)
    ended = [value * scale for value in ended]
    if _peak(ended) > PEAK_CEILING:
        raise ValueError(f"peak {_peak(ended):.2f} at {TARGET_LUFS} LUFS is over the ceiling of {PEAK_CEILING}")
    return ended


def letters_for(seed: int) -> dict[str, str]:
    """Which sound stands behind each letter, shuffled by the seed."""
    names = sorted(SOUNDS)
    sfx._rng(seed, "letters").shuffle(names)
    return dict(zip(LETTERS, names, strict=True))


def make(name: str, seed: int) -> Signal:
    return finish(SOUNDS[name](sfx._rng(seed, name)))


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
            "Make the four sounds to guess: 48 kHz mono PCM16 WAVs of one loudness, named by neutral letters in "
            "shuffled order. What each letter is goes to a folder of its own. It never plays them."
        ),
        epilog="example: uv run python tools/guess-the-sound.py --output build/guess/listen --key build/guess/key",
    )
    parser.add_argument(
        "--output", type=Path, default=DEFAULT_OUTPUT, metavar="DIR", help=f"the four WAVs (default: {DEFAULT_OUTPUT})"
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
        key[letter] = {"sound": name, **report}
        print(f"{letter}.wav  {report['seconds']} s  {report['loudness_lufs']} LUFS  peak {report['peak_dbfs']} dBFS")
    (args.key / "key.json").write_text(json.dumps({"seed": args.seed, "letters": key}, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
