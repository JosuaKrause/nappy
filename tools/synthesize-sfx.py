#!/usr/bin/env python3
"""Build the Copper lark procedural sound-effects audition.

The recipes use only standard-library oscillators, deterministic noise, envelopes and simple
filters. They write files for listening; they never play audio or install it into the game.
"""

from __future__ import annotations

import argparse
import cmath
import hashlib
import io
import itertools
import json
import math
import random
import struct
import sys
import wave
import zlib
from array import array
from collections.abc import Callable, Mapping, Sequence
from pathlib import Path
from typing import Final, NamedTuple

SAMPLE_RATE: Final = 48_000
PCM_MAX: Final = 32_767
TARGET_PEAK: Final = 0.70
TARGET_RMS_DBFS: Final = -22.5
SUBTLE_STEP_RMS_DBFS: Final = -31.0
QUIET_WHEEL_RMS_DBFS: Final = -38.0
DEFAULT_SEED: Final = 260_926
DEFAULT_OUTPUT: Final = Path("build/sound-lab/scratch")

Signal = list[float]
Recipe = Callable[[int], Signal]
Pair = tuple[str, str, str, str, str]

FULL_PAIRS: Final[tuple[Pair, ...]] = (
    ("Footsteps", "Grounded", "footsteps-grounded.wav", "Stylized", "footsteps-stylized.wav"),
    (
        "Stroller wheels",
        "Grounded",
        "stroller-wheels-grounded.wav",
        "Stylized",
        "stroller-wheels-stylized.wav",
    ),
    ("Car horn", "Grounded", "car-horn-grounded.wav", "Stylized", "car-horn-stylized.wav"),
    (
        "Loudspeaker crackle",
        "Grounded",
        "loudspeaker-crackle-grounded.wav",
        "Stylized",
        "loudspeaker-crackle-stylized.wav",
    ),
)

REVISION_PAIRS: Final[tuple[Pair, ...]] = (
    (
        "Footsteps",
        "Old grounded (pass 1)",
        "footsteps-old-grounded.wav",
        "Revised grounded",
        "footsteps-revised-grounded.wav",
    ),
    (
        "Stroller wheels",
        "Old grounded (pass 1)",
        "stroller-wheels-old-grounded.wav",
        "Revised grounded",
        "stroller-wheels-revised-grounded.wav",
    ),
)

SUBTLE_PAIRS: Final[tuple[Pair, ...]] = (
    (
        "Footsteps",
        "Pass 3 grounded",
        "footsteps-pass-3-grounded.wav",
        "Pass 4 subtle",
        "footsteps-subtle-grounded.wav",
    ),
    (
        "Stroller wheels",
        "Pass 3 grounded",
        "stroller-wheels-pass-3-grounded.wav",
        "Pass 4 quieter",
        "stroller-wheels-quieter-grounded.wav",
    ),
)

RECIPE_NOTES: Final = {
    "footsteps-grounded.wav": (
        "Two irregular sole strikes: falling low sine thumps, low-passed grit and short filtered "
        "scrapes under exponential envelopes."
    ),
    "footsteps-stylized.wav": (
        "Two pitched impacts: downward sine chirps, a soft second harmonic and brief synthetic noise ticks."
    ),
    "stroller-wheels-grounded.wav": (
        "Low-passed rolling noise with slow load variation, four uneven pavement joints and a "
        "restrained axle resonance."
    ),
    "stroller-wheels-stylized.wav": (
        "A wobbling low oscillator, repeating rounded wheel pulses and bright but band-limited joint pips."
    ),
    "car-horn-grounded.wav": (
        "A two-frequency horn dyad with quiet upper harmonics, breath noise and mechanical attack and release ramps."
    ),
    "car-horn-stylized.wav": (
        "An exaggerated two-note honk with a downward pitch scoop, vibrato and a rounded harmonic edge."
    ),
    "loudspeaker-crackle-grounded.wav": (
        "Band-limited hiss, low electrical hum and a seeded set of short irregular electrical pops with resonant tails."
    ),
    "loudspeaker-crackle-stylized.wav": (
        "Stepped noise, amplitude-gated buzz and a seeded train of tonal digital spits, kept below "
        "the piercing upper band."
    ),
    "footsteps-old-grounded.wav": (
        "The byte-preserved pass-1 grounded footsteps the player heard: falling low sine thumps, "
        "low-passed grit and short filtered scrapes, with the original peak-only finishing stage."
    ),
    "footsteps-revised-grounded.wav": (
        "Two lighter heel-and-toe contacts: short midrange sole taps, restrained surface texture "
        "and a small scuff, with the former low thump removed and transient peaks gently compressed."
    ),
    "stroller-wheels-old-grounded.wav": (
        "The byte-preserved pass-1 grounded stroller the player heard: low-passed rolling noise, "
        "slow load variation, pavement joints and axle resonance, with the original peak-only "
        "finishing stage."
    ),
    "stroller-wheels-revised-grounded.wav": (
        "Dry, closely spaced wheel contacts with a quiet rotation pulse and paired seeded mechanism "
        "rattles; no continuous broad noise wash."
    ),
    "footsteps-pass-3-grounded.wav": (
        "The byte-preserved pass-3 grounded footsteps: two heel-and-toe contacts with restrained "
        "surface texture and no low thump."
    ),
    "footsteps-subtle-grounded.wav": (
        "Two quiet sole brushes with short, compressed midrange contacts and a faint toe release; "
        "the impact body is reduced and the level sits below pass 3."
    ),
    "stroller-wheels-pass-3-grounded.wav": (
        "The byte-preserved pass-3 grounded stroller wheels: dry wheel contacts, a rotation pulse "
        "and paired mechanism rattles."
    ),
    "stroller-wheels-quieter-grounded.wav": (
        "Very quiet dry wheel contacts with a faint rotation pulse and restrained single mechanism "
        "ticks; the level sits below the subtle steps."
    ),
    "comparison.wav": (
        "The selected auditions concatenated A then B within each pair, with 0.45 "
        "seconds inside pairs and 1.0 second between pairs."
    ),
}


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Generate the deterministic Copper lark A/B sound-effects audition: 48 kHz mono PCM16 WAVs, a"
            " comparison WAV, the listening page and a manifest. It never plays them."
        ),
        epilog=(
            "example: uv run python tools/synthesize-sfx.py --output "
            "build/sound-lab/scratch --seed 260926 "
            "--selection subtle-revision"
        ),
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=DEFAULT_OUTPUT,
        metavar="DIR",
        help=f"directory to write (default: {DEFAULT_OUTPUT})",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=DEFAULT_SEED,
        metavar="INTEGER",
        help=f"master seed for every recipe (default: {DEFAULT_SEED})",
    )
    parser.add_argument(
        "--selection",
        choices=("subtle-revision", "grounded-revision", "layered-takes", "full"),
        default="subtle-revision",
        help="audition set to generate (default: subtle-revision)",
    )
    parser.add_argument(
        "--trim",
        action="append",
        default=[],
        metavar="SOUND/LAYER=DB",
        help=(
            "move one named layer of the layered-takes selection by DB decibels (finite, within +-60) before the "
            "loudness match, for example footsteps-layered/scuff=-3; repeatable for different layers, one trim each"
        ),
    )
    args = parser.parse_args(argv)
    args.trims = _parse_trims(parser, args.trim, args.selection)
    return args


def _parse_trims(parser: argparse.ArgumentParser, raw: Sequence[str], selection: str) -> dict[str, float]:
    """Reject a trim that names no layer, or that has no layered selection to act on, before any work."""
    trims: dict[str, float] = {}
    if raw and selection != "layered-takes":
        parser.error("--trim applies to --selection layered-takes only")
    for item in raw:
        name, separator, number = item.partition("=")
        if not separator or name not in LAYER_NAMES:
            parser.error(f"--trim {item!r}: expected SOUND/LAYER=DB with SOUND/LAYER one of {', '.join(LAYER_NAMES)}")
        try:
            decibels = float(number)
        except ValueError:
            parser.error(f"--trim {item!r}: {number!r} is not a number of decibels")
        if not math.isfinite(decibels) or abs(decibels) > MAX_TRIM_DB:
            parser.error(f"--trim {item!r}: decibels must be a finite number within +-{MAX_TRIM_DB:g}")
        if name in trims:
            parser.error(f"--trim {item!r}: {name} is trimmed twice; give each layer one trim")
        trims[name] = decibels
    return trims


def _frames(seconds: float) -> int:
    return round(seconds * SAMPLE_RATE)


def _rng(seed: int, label: str) -> random.Random:
    digest = hashlib.sha256(f"{seed}:{label}".encode()).digest()
    return random.Random(int.from_bytes(digest[:16], "big"))


def _lowpass(values: Sequence[float], cutoff_hz: float) -> Signal:
    alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff_hz / SAMPLE_RATE)
    state = 0.0
    result: Signal = []
    for value in values:
        state += alpha * (value - state)
        result.append(state)
    return result


def _noise(count: int, rng: random.Random) -> Signal:
    return [rng.uniform(-1.0, 1.0) for _ in range(count)]


def _normalize_rms(values: Signal, target_rms: float = 0.577) -> Signal:
    """Scale a noise block to the RMS of the uniform white noise above (about 0.577)."""
    rms = math.sqrt(sum(value * value for value in values) / len(values))
    if rms == 0.0:
        raise ValueError("noise block is silent")
    scale = target_rms / rms
    return [value * scale for value in values]


def _pink_noise(count: int, rng: random.Random) -> Signal:
    """Pink noise (-3 dB per octave) from white, by Paul Kellet's refined filter bank."""
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    result: Signal = []
    for _ in range(count):
        white = rng.uniform(-1.0, 1.0)
        b0 = 0.99886 * b0 + white * 0.0555179
        b1 = 0.99332 * b1 + white * 0.0750759
        b2 = 0.96900 * b2 + white * 0.1538520
        b3 = 0.86650 * b3 + white * 0.3104856
        b4 = 0.55000 * b4 + white * 0.5329522
        b5 = -0.7616 * b5 - white * 0.0168980
        result.append(b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362)
        b6 = white * 0.115926
    return _normalize_rms(result)


def _brown_noise(count: int, rng: random.Random) -> Signal:
    """Brown noise (-6 dB per octave): leaky-integrated white, so it never drifts off."""
    state = 0.0
    result: Signal = []
    for _ in range(count):
        state = 0.998 * state + rng.uniform(-1.0, 1.0)
        result.append(state)
    return _normalize_rms(result)


def _biquad_coefficients(kind: str, cutoff_hz: float, q: float) -> tuple[float, float, float, float, float]:
    """RBJ audio-EQ-cookbook low-, high- or band-pass (constant 0 dB peak gain), normalized by a0."""
    omega = 2.0 * math.pi * min(cutoff_hz, 0.49 * SAMPLE_RATE) / SAMPLE_RATE
    alpha = math.sin(omega) / (2.0 * q)
    cosine = math.cos(omega)
    if kind == "lowpass":
        b0, b1, b2 = (1.0 - cosine) / 2.0, 1.0 - cosine, (1.0 - cosine) / 2.0
    elif kind == "highpass":
        b0, b1, b2 = (1.0 + cosine) / 2.0, -(1.0 + cosine), (1.0 + cosine) / 2.0
    elif kind == "bandpass":
        b0, b1, b2 = alpha, 0.0, -alpha
    else:
        raise ValueError(f"unknown filter kind: {kind}")
    a0 = 1.0 + alpha
    return b0 / a0, b1 / a0, b2 / a0, -2.0 * cosine / a0, (1.0 - alpha) / a0


def _biquad(values: Sequence[float], kind: str, cutoff_hz: float | Sequence[float], q: float = 0.7071) -> Signal:
    """A resonant filter; `cutoff_hz` is one number or one number per sample for a sweep."""
    sweep = None if isinstance(cutoff_hz, (int, float)) else cutoff_hz
    first = sweep[0] if sweep else cutoff_hz
    assert isinstance(first, (int, float))
    b0, b1, b2, a1, a2 = _biquad_coefficients(kind, first, q)
    x1 = x2 = y1 = y2 = 0.0
    result: Signal = []
    for index, value in enumerate(values):
        if sweep:
            b0, b1, b2, a1, a2 = _biquad_coefficients(kind, sweep[index], q)
        y0 = b0 * value + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, value
        y2, y1 = y1, y0
        result.append(y0)
    return result


def _sweep(start_hz: float, end_hz: float, count: int) -> Signal:
    """A cutoff sweep, exponential in frequency (even in pitch) from start to end."""
    ratio = end_hz / start_hz
    return [start_hz * ratio ** (index / max(1, count - 1)) for index in range(count)]


def _smooth_gate(t: float, start: float, end: float, ramp: float) -> float:
    if t < start or t >= end:
        return 0.0
    attack = min(1.0, (t - start) / ramp)
    release = min(1.0, (end - t) / ramp)
    return math.sin(0.5 * math.pi * attack) ** 2 * math.sin(0.5 * math.pi * release) ** 2


def _prepare(values: Signal) -> Signal:
    mean = sum(values) / len(values)
    centered = [value - mean for value in values]
    fade_frames = _frames(0.012)
    for index in range(fade_frames):
        gain = math.sin(0.5 * math.pi * index / fade_frames) ** 2
        centered[index] *= gain
        centered[-1 - index] *= gain
    return centered


def _finish_peak_only(values: Signal) -> Signal:
    centered = _prepare(values)
    peak = max(abs(value) for value in centered)
    if peak == 0.0:
        raise ValueError("recipe produced silence")
    scale = TARGET_PEAK / peak
    finished = [value * scale for value in centered]
    finished[0] = 0.0
    finished[-1] = 0.0
    return finished


def _finish(values: Signal) -> Signal:
    return _finish_at_rms(values, TARGET_RMS_DBFS)


def _finish_at_rms(values: Signal, target_rms_dbfs: float) -> Signal:
    centered = _prepare(values)
    peak = max(abs(value) for value in centered)
    rms = math.sqrt(sum(value * value for value in centered) / len(centered))
    if peak == 0.0 or rms == 0.0:
        raise ValueError("recipe produced silence")
    target_rms = 10.0 ** (target_rms_dbfs / 20.0)
    scale = min(TARGET_PEAK / peak, target_rms / rms)
    finished = [value * scale for value in centered]
    finished[0] = 0.0
    finished[-1] = 0.0
    return finished


def _compress_peaks(values: Signal, threshold_fraction: float, ratio: float) -> Signal:
    peak = max(abs(value) for value in values)
    threshold = peak * threshold_fraction
    compressed: Signal = []
    for value in values:
        magnitude = abs(value)
        if magnitude > threshold:
            magnitude = threshold + (magnitude - threshold) / ratio
        compressed.append(math.copysign(magnitude, value))
    return compressed


# ----------------------------------------------------------------------------------- sound pictures
PICTURE_WIDTH: Final = 960
WAVE_HEIGHT: Final = 120
SPECTRUM_HEIGHT: Final = 256
FFT_SIZE: Final = 1_024
FFT_HOP: Final = 512
MIN_HZ: Final = 40.0
MAX_HZ: Final = 16_000.0
SILENT_FRAME_DB: Final = -70.0
PITCH_PROMINENCE: Final = 6.0
PITCH_STEP_FRAMES: Final = 5

Rgb = tuple[int, int, int]


def _fft(values: list[complex]) -> list[complex]:
    """Iterative radix-2 Cooley-Tukey; the length is a power of two."""
    size = len(values)
    j = 0
    for i in range(1, size):
        bit = size >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j |= bit
        if i < j:
            values[i], values[j] = values[j], values[i]
    length = 2
    while length <= size:
        step = cmath.exp(-2j * math.pi / length)
        for start in range(0, size, length):
            twiddle = 1.0 + 0.0j
            half = length // 2
            for offset in range(half):
                even = values[start + offset]
                odd = values[start + offset + half] * twiddle
                values[start + offset] = even + odd
                values[start + offset + half] = even - odd
                twiddle *= step
        length *= 2
    return values


def _spectrogram(values: Sequence[float]) -> list[list[float]]:
    """Magnitude spectra of Hann-windowed frames: FFT_SIZE // 2 + 1 bins each."""
    window = [0.5 - 0.5 * math.cos(2.0 * math.pi * i / FFT_SIZE) for i in range(FFT_SIZE)]
    padded = list(values) + [0.0] * FFT_SIZE
    frames: list[list[float]] = []
    for start in range(0, max(1, len(values) - FFT_SIZE // 2), FFT_HOP):
        block = [complex(padded[start + i] * window[i], 0.0) for i in range(FFT_SIZE)]
        spectrum = _fft(block)
        frames.append([abs(spectrum[bin_index]) / (FFT_SIZE / 4.0) for bin_index in range(FFT_SIZE // 2 + 1)])
    return frames


def _bin_of(hz: float) -> float:
    return hz * FFT_SIZE / SAMPLE_RATE


def _analysis(values: Sequence[float], pcm: bytes, frames: list[list[float]]) -> dict[str, object]:
    """Peak, RMS, clipped samples, spectral centroid (brightness) and a pitch track, from the spectra."""
    peak = max(abs(value) for value in values)
    rms = math.sqrt(sum(value * value for value in values) / len(values))
    samples = array("h")
    samples.frombytes(pcm)
    clipped = sum(1 for sample in samples if abs(sample) >= PCM_MAX)
    weighted = 0.0
    energy = 0.0
    pitch: list[list[float]] = []
    hz_per_bin = SAMPLE_RATE / FFT_SIZE
    for frame_index, frame in enumerate(frames):
        power = [magnitude * magnitude for magnitude in frame]
        total = sum(power)
        weighted += sum(index * hz_per_bin * value for index, value in enumerate(power))
        energy += total
        if frame_index % PITCH_STEP_FRAMES:
            continue
        time = round((frame_index * FFT_HOP + FFT_SIZE / 2) / SAMPLE_RATE, 3)
        loudest = max(range(1, len(frame) - 1), key=frame.__getitem__)
        mean = sum(frame) / len(frame)
        frame_db = 10.0 * math.log10(total + 1e-12)
        if frame_db < SILENT_FRAME_DB or frame[loudest] < PITCH_PROMINENCE * mean or loudest * hz_per_bin < MIN_HZ:
            pitch.append([time, 0.0])
            continue
        left, middle, right = (math.log(frame[loudest + k] + 1e-12) for k in (-1, 0, 1))
        shift = 0.5 * (left - right) / (left - 2.0 * middle + right) if left - 2.0 * middle + right else 0.0
        pitch.append([time, round((loudest + shift) * hz_per_bin, 1)])
    voiced = [hz for _, hz in pitch if hz > 0.0]
    return {
        "centroid_hz": round(weighted / energy, 1) if energy else 0.0,
        "clipped_samples": clipped,
        "peak_dbfs": round(20.0 * math.log10(peak), 3),
        "pitch_median_hz": round(sorted(voiced)[len(voiced) // 2], 1) if voiced else None,
        "pitch_track_hz": pitch,
        "pitch_voiced_fraction": round(len(voiced) / len(pitch), 3) if pitch else 0.0,
        "rms_dbfs": round(20.0 * math.log10(rms), 3),
    }


def _heat(level: float) -> Rgb:
    """Dark blue through magenta and orange to pale yellow, for 0..1."""
    level = max(0.0, min(1.0, level))
    stops = (
        (0.0, (8, 8, 24)),
        (0.35, (70, 20, 120)),
        (0.6, (200, 60, 90)),
        (0.82, (250, 160, 40)),
        (1.0, (255, 245, 190)),
    )
    for (low, first), (high, second) in itertools.pairwise(stops):
        if level <= high:
            mix = (level - low) / (high - low)
            return (
                round(first[0] + (second[0] - first[0]) * mix),
                round(first[1] + (second[1] - first[1]) * mix),
                round(first[2] + (second[2] - first[2]) * mix),
            )
    return stops[-1][1]


def _png_bytes(width: int, height: int, rows: Sequence[bytes]) -> bytes:
    def chunk(kind: bytes, payload: bytes) -> bytes:
        body = kind + payload
        return struct.pack(">I", len(payload)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + row for row in rows)
    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


def _picture(values: Sequence[float], frames: list[list[float]]) -> bytes:
    """Waveform (top) over a log-frequency spectrogram (bottom), 40 Hz to 16 kHz, 0 to -80 dB.

    Faint lines mark 100 Hz, 1 kHz and 10 kHz; the waveform's own faint line marks zero.
    """
    width = PICTURE_WIDTH
    pixels = [[(16, 16, 20)] * width for _ in range(WAVE_HEIGHT + SPECTRUM_HEIGHT + 4)]
    middle = WAVE_HEIGHT // 2
    per_column = len(values) / width
    for column in range(width):
        chunk = values[int(column * per_column) : max(int(column * per_column) + 1, int((column + 1) * per_column))]
        high, low = max(chunk), min(chunk)
        top = max(0, min(WAVE_HEIGHT - 1, middle - round(high * middle)))
        bottom = max(0, min(WAVE_HEIGHT - 1, middle - round(low * middle)))
        for row in range(top, bottom + 1):
            pixels[row][column] = (120, 200, 150)
    for column in range(width):
        if pixels[middle][column] == (16, 16, 20):
            pixels[middle][column] = (50, 52, 60)
    ratio = MAX_HZ / MIN_HZ
    for row in range(SPECTRUM_HEIGHT):
        hz = MIN_HZ * ratio ** (1.0 - row / (SPECTRUM_HEIGHT - 1))
        low_bin = max(1, int(_bin_of(hz / ratio ** (0.5 / SPECTRUM_HEIGHT))))
        high_bin = max(low_bin + 1, math.ceil(_bin_of(hz * ratio ** (0.5 / SPECTRUM_HEIGHT))))
        high_bin = min(high_bin, FFT_SIZE // 2)
        for column in range(width):
            frame = frames[min(len(frames) - 1, int(column * len(frames) / width))]
            magnitude = max(frame[low_bin : high_bin + 1])
            decibels = 20.0 * math.log10(magnitude + 1e-9)
            pixels[WAVE_HEIGHT + 4 + row][column] = _heat((decibels + 80.0) / 80.0)
    for mark in (100.0, 1_000.0, 10_000.0):
        row = round((1.0 - math.log(mark / MIN_HZ) / math.log(ratio)) * (SPECTRUM_HEIGHT - 1))
        for column in range(0, width, 4):
            pixels[WAVE_HEIGHT + 4 + row][column] = (90, 90, 100)
    rows = [b"".join(bytes(pixel) for pixel in line) for line in pixels]
    return _png_bytes(width, len(pixels), rows)


def _footsteps_grounded_raw(seed: int) -> Signal:
    count = _frames(1.15)
    rng = _rng(seed, "footsteps-grounded")
    grit = _lowpass(_noise(count, rng), 2_600.0)
    scrape = _lowpass(_noise(count, rng), 1_100.0)
    values = [0.0] * count
    for start, weight in ((0.14, 1.0), (0.69, 0.84)):
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.24) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            thud_phase = 2.0 * math.pi * (82.0 * tau - 74.0 * tau * tau)
            thud = math.sin(thud_phase) * math.exp(-27.0 * tau)
            contact = grit[index] * math.exp(-46.0 * tau)
            drag = scrape[index] * _smooth_gate(tau, 0.025, 0.19, 0.025)
            values[index] += weight * (0.84 * thud + 0.27 * contact + 0.12 * drag)
    return values


def footsteps_grounded(seed: int) -> Signal:
    return _finish(_footsteps_grounded_raw(seed))


def footsteps_original_grounded(seed: int) -> Signal:
    return _finish_peak_only(_footsteps_grounded_raw(seed))


def footsteps_revised_grounded(seed: int) -> Signal:
    count = _frames(1.15)
    rng = _rng(seed, "footsteps-revised-grounded")
    sole = _lowpass(_noise(count, rng), 3_200.0)
    scuff = _lowpass(_noise(count, rng), 1_500.0)
    values = [0.0] * count
    for start, weight in ((0.14, 1.0), (0.69, 0.88)):
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.16) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            heel_phase = 2.0 * math.pi * (205.0 * tau - 170.0 * tau * tau)
            heel = math.sin(heel_phase) * math.exp(-52.0 * tau)
            contact = sole[index] * math.exp(-82.0 * tau)
            drag = scuff[index] * _smooth_gate(tau, 0.018, 0.155, 0.022)
            values[index] += weight * (0.20 * heel + 0.15 * contact + 0.13 * drag)

        toe_start = start + 0.047
        for index in range(round(toe_start * SAMPLE_RATE), min(count, round((toe_start + 0.075) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - toe_start
            toe = math.sin(2.0 * math.pi * 315.0 * tau) * math.exp(-66.0 * tau)
            values[index] += weight * (0.07 * toe + 0.04 * sole[index] * math.exp(-105.0 * tau))
    return _finish(_compress_peaks(values, 0.28, 4.0))


def footsteps_subtle_grounded(seed: int) -> Signal:
    count = _frames(1.15)
    rng = _rng(seed, "footsteps-subtle-grounded")
    sole = _lowpass(_noise(count, rng), 2_700.0)
    scuff = _lowpass(_noise(count, rng), 1_200.0)
    values = [0.0] * count
    for start, weight in ((0.14, 1.0), (0.69, 0.86)):
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.13) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            contact_phase = 2.0 * math.pi * (255.0 * tau - 135.0 * tau * tau)
            contact = math.sin(contact_phase) * math.exp(-82.0 * tau)
            brush = sole[index] * math.exp(-118.0 * tau)
            drag = scuff[index] * _smooth_gate(tau, 0.014, 0.125, 0.018)
            values[index] += weight * (0.075 * contact + 0.11 * brush + 0.065 * drag)

        toe_start = start + 0.052
        for index in range(round(toe_start * SAMPLE_RATE), min(count, round((toe_start + 0.055) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - toe_start
            toe = math.sin(2.0 * math.pi * 345.0 * tau) * math.exp(-92.0 * tau)
            values[index] += weight * (0.025 * toe + 0.018 * sole[index] * math.exp(-135.0 * tau))
    compressed = _compress_peaks(values, 0.22, 5.0)
    return _finish_at_rms(compressed, SUBTLE_STEP_RMS_DBFS)


def footsteps_stylized(seed: int) -> Signal:
    count = _frames(1.15)
    rng = _rng(seed, "footsteps-stylized")
    ticks = _lowpass(_noise(count, rng), 3_400.0)
    values = [0.0] * count
    for start, pitch, weight in ((0.13, 138.0, 1.0), (0.67, 119.0, 0.9)):
        phase = 0.0
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.29) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            frequency = max(66.0, pitch - 250.0 * tau)
            phase += 2.0 * math.pi * frequency / SAMPLE_RATE
            body = (math.sin(phase) + 0.24 * math.sin(2.0 * phase)) * math.exp(-16.0 * tau)
            click = ticks[index] * math.exp(-68.0 * tau)
            values[index] += weight * (0.72 * body + 0.18 * click)
    return _finish(values)


def _stroller_wheels_grounded_raw(seed: int) -> Signal:
    count = _frames(2.2)
    rng = _rng(seed, "stroller-wheels-grounded")
    raw_noise = _noise(count, rng)
    rumble = _lowpass(raw_noise, 310.0)
    texture = _lowpass(raw_noise, 2_100.0)
    values = [0.0] * count
    for index in range(count):
        t = index / SAMPLE_RATE
        load = 0.76 + 0.16 * math.sin(2.0 * math.pi * 1.7 * t) + 0.08 * math.sin(2.0 * math.pi * 3.1 * t + 0.8)
        values[index] = load * (0.34 * rumble[index] + 0.10 * texture[index])
    for start, weight in ((0.34, 0.64), (0.83, 0.82), (1.39, 0.61), (1.92, 0.76)):
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.1) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            bump = math.sin(2.0 * math.pi * 104.0 * tau) * math.exp(-42.0 * tau)
            axle = math.sin(2.0 * math.pi * 610.0 * tau) * math.exp(-55.0 * tau)
            values[index] += weight * (0.48 * bump + 0.07 * axle)
    return values


def stroller_wheels_grounded(seed: int) -> Signal:
    return _finish(_stroller_wheels_grounded_raw(seed))


def stroller_wheels_original_grounded(seed: int) -> Signal:
    return _finish_peak_only(_stroller_wheels_grounded_raw(seed))


def stroller_wheels_revised_grounded(seed: int) -> Signal:
    count = _frames(2.2)
    rng = _rng(seed, "stroller-wheels-revised-grounded")
    contact = _lowpass(_noise(count, rng), 2_100.0)
    values = [0.0] * count

    for index in range(count):
        t = index / SAMPLE_RATE
        rotation = max(0.0, math.sin(2.0 * math.pi * 4.35 * t)) ** 8
        values[index] = 0.018 * rotation * math.sin(2.0 * math.pi * 92.0 * t)

    rolling_starts: list[float] = []
    start = 0.09
    while start < 2.11:
        rolling_starts.append(start + rng.uniform(-0.005, 0.005))
        start += 0.113 + rng.uniform(-0.004, 0.004)
    for contact_index, start in enumerate(rolling_starts):
        weight = 0.75 + 0.13 * (contact_index % 3)
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.047) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            tire = contact[index] * math.exp(-105.0 * tau)
            bump = math.sin(2.0 * math.pi * 142.0 * tau) * math.exp(-78.0 * tau)
            values[index] += weight * (0.12 * tire + 0.17 * bump)

    for start in (0.26, 0.62, 0.98, 1.35, 1.72, 2.03):
        for offset, pitch, weight in ((0.0, 730.0, 0.08), (0.017, 1_080.0, 0.052)):
            click_start = start + offset + rng.uniform(-0.002, 0.002)
            for index in range(
                round(click_start * SAMPLE_RATE), min(count, round((click_start + 0.028) * SAMPLE_RATE))
            ):
                tau = index / SAMPLE_RATE - click_start
                rattle = math.sin(2.0 * math.pi * pitch * tau) * math.exp(-135.0 * tau)
                values[index] += weight * rattle
    return _finish(values)


def stroller_wheels_quieter_grounded(seed: int) -> Signal:
    count = _frames(2.2)
    rng = _rng(seed, "stroller-wheels-quieter-grounded")
    contact = _lowpass(_noise(count, rng), 1_850.0)
    values = [0.0] * count

    for index in range(count):
        t = index / SAMPLE_RATE
        rotation = max(0.0, math.sin(2.0 * math.pi * 4.35 * t)) ** 10
        values[index] = 0.011 * rotation * math.sin(2.0 * math.pi * 96.0 * t)

    rolling_starts: list[float] = []
    start = 0.09
    while start < 2.11:
        rolling_starts.append(start + rng.uniform(-0.005, 0.005))
        start += 0.113 + rng.uniform(-0.004, 0.004)
    for contact_index, start in enumerate(rolling_starts):
        weight = 0.74 + 0.10 * (contact_index % 3)
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.04) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            tire = contact[index] * math.exp(-125.0 * tau)
            bump = math.sin(2.0 * math.pi * 148.0 * tau) * math.exp(-98.0 * tau)
            values[index] += weight * (0.085 * tire + 0.09 * bump)

    for start in (0.26, 0.62, 0.98, 1.35, 1.72, 2.03):
        click_start = start + rng.uniform(-0.002, 0.002)
        for index in range(round(click_start * SAMPLE_RATE), min(count, round((click_start + 0.022) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - click_start
            tick = math.sin(2.0 * math.pi * 760.0 * tau) * math.exp(-165.0 * tau)
            values[index] += 0.035 * tick
    return _finish_at_rms(_compress_peaks(values, 0.26, 4.0), QUIET_WHEEL_RMS_DBFS)


def stroller_wheels_stylized(seed: int) -> Signal:
    count = _frames(2.2)
    rng = _rng(seed, "stroller-wheels-stylized")
    pips = _lowpass(_noise(count, rng), 3_000.0)
    values = [0.0] * count
    phase = 0.0
    for index in range(count):
        t = index / SAMPLE_RATE
        wobble = 94.0 + 12.0 * math.sin(2.0 * math.pi * 2.7 * t)
        phase += 2.0 * math.pi * wobble / SAMPLE_RATE
        wheel = 0.18 * math.sin(phase) * (0.6 + 0.4 * math.sin(2.0 * math.pi * 3.2 * t) ** 2)
        rounded_pulse = max(0.0, math.sin(2.0 * math.pi * 3.2 * t)) ** 5
        values[index] = wheel + 0.16 * rounded_pulse * math.sin(2.0 * phase) + 0.035 * pips[index] * rounded_pulse
    for start in (0.31, 0.82, 1.36, 1.88):
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.07) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            values[index] += 0.23 * math.sin(2.0 * math.pi * (780.0 - 2_400.0 * tau) * tau) * math.exp(-60.0 * tau)
    return _finish(values)


def car_horn_grounded(seed: int) -> Signal:
    count = _frames(1.18)
    rng = _rng(seed, "car-horn-grounded")
    breath = _lowpass(_noise(count, rng), 1_500.0)
    values = [0.0] * count
    phase_a = 0.0
    phase_b = 0.0
    for index in range(count):
        t = index / SAMPLE_RATE
        envelope = _smooth_gate(t, 0.11, 1.01, 0.055)
        drift = 1.0 + 0.0025 * math.sin(2.0 * math.pi * 5.1 * t)
        phase_a += 2.0 * math.pi * 326.0 * drift / SAMPLE_RATE
        phase_b += 2.0 * math.pi * 389.0 * drift / SAMPLE_RATE
        dyad = math.sin(phase_a) + 0.86 * math.sin(phase_b)
        brass = 0.13 * math.sin(2.0 * phase_a) + 0.09 * math.sin(2.0 * phase_b)
        values[index] = envelope * (0.46 * dyad + brass + 0.035 * breath[index])
    return _finish(values)


def car_horn_stylized(seed: int) -> Signal:
    count = _frames(1.18)
    rng = _rng(seed, "car-horn-stylized")
    edge = _lowpass(_noise(count, rng), 2_100.0)
    values = [0.0] * count
    phase_a = 0.0
    phase_b = 0.0
    for index in range(count):
        t = index / SAMPLE_RATE
        envelope = _smooth_gate(t, 0.09, 1.02, 0.07)
        active_t = max(0.0, t - 0.09)
        scoop = 58.0 * math.exp(-8.0 * active_t)
        vibrato = 6.0 * math.sin(2.0 * math.pi * 6.2 * active_t)
        base = 356.0 + scoop + vibrato
        phase_a += 2.0 * math.pi * base / SAMPLE_RATE
        phase_b += 2.0 * math.pi * base * 1.24 / SAMPLE_RATE
        rounded = math.tanh(1.4 * (math.sin(phase_a) + 0.72 * math.sin(phase_b)))
        values[index] = envelope * (0.54 * rounded + 0.07 * math.sin(2.0 * phase_a) + 0.025 * edge[index])
    return _finish(values)


def loudspeaker_crackle_grounded(seed: int) -> Signal:
    count = _frames(1.85)
    rng = _rng(seed, "loudspeaker-crackle-grounded")
    raw = _noise(count, rng)
    hiss_low = _lowpass(raw, 3_400.0)
    hiss_body = _lowpass(raw, 420.0)
    values = [0.0] * count
    for index in range(count):
        t = index / SAMPLE_RATE
        gate = 0.22 + 0.16 * max(0.0, math.sin(2.0 * math.pi * 7.7 * t + 0.4))
        hum = 0.055 * math.sin(2.0 * math.pi * 60.0 * t) + 0.025 * math.sin(2.0 * math.pi * 120.0 * t)
        values[index] = gate * (0.17 * hiss_low[index] + 0.12 * hiss_body[index]) + hum
    pop_starts = sorted(rng.uniform(0.08, 1.69) for _ in range(21))
    for start in pop_starts:
        weight = rng.uniform(0.28, 0.85)
        resonance = rng.uniform(720.0, 1_650.0)
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.035) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            snap = (1.0 if tau < 0.0013 else 0.0) * rng.uniform(-1.0, 1.0)
            tail = math.sin(2.0 * math.pi * resonance * tau) * math.exp(-125.0 * tau)
            values[index] += weight * (0.35 * snap + 0.18 * tail)
    return _finish(values)


def loudspeaker_crackle_stylized(seed: int) -> Signal:
    count = _frames(1.85)
    rng = _rng(seed, "loudspeaker-crackle-stylized")
    held_noise = 0.0
    values = [0.0] * count
    phase = 0.0
    hold_frames = 48
    for index in range(count):
        t = index / SAMPLE_RATE
        if index % hold_frames == 0:
            held_noise = rng.uniform(-1.0, 1.0)
        phase += 2.0 * math.pi * (176.0 + 19.0 * math.sin(2.0 * math.pi * 2.3 * t)) / SAMPLE_RATE
        hard_gate = 1.0 if math.sin(2.0 * math.pi * 9.5 * t) > 0.18 else 0.14
        values[index] = hard_gate * (0.12 * held_noise + 0.09 * math.sin(phase) + 0.035 * math.sin(3.0 * phase))
    spit_starts = sorted(rng.uniform(0.06, 1.73) for _ in range(27))
    for start in spit_starts:
        weight = rng.uniform(0.22, 0.62)
        pitch = rng.choice((840.0, 1_120.0, 1_440.0, 1_760.0))
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.026) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            values[index] += weight * math.sin(2.0 * math.pi * pitch * tau) * math.exp(-145.0 * tau)
    return _finish(values)


class Layer(NamedTuple):
    """One named part of a sound: its signal and the level it is mixed at (linear gain)."""

    name: str
    signal: Signal
    level: float


class LayeredSound(NamedTuple):
    """A sound built from named layers; `build(seed, take)` makes one take, its layers in `layers` order."""

    title: str
    layers: tuple[str, ...]
    build: Callable[[int, int], list[Layer]]
    rms_dbfs: float
    note: str


TAKES: Final = 3
MAX_TRIM_DB: Final = 60.0


def _take_rng(seed: int, label: str, take: int) -> random.Random:
    """A take's own random source. The seed stays per recipe label, never per position in a file."""
    return _rng(seed, f"{label}#take-{take}")


def _rms(values: Sequence[float]) -> float:
    return math.sqrt(sum(value * value for value in values) / len(values))


def _trim_gain(trims: Mapping[str, float], key: str) -> float:
    return float(10.0 ** (trims.get(key, 0.0) / 20.0))


def _mix_layers(layers: Sequence[Layer], trims: Mapping[str, float], sound: str) -> Signal:
    """Sum the layers at their levels, each moved by its trim in dB (`<sound>/<layer>`)."""
    count = len(layers[0].signal)
    mixed = [0.0] * count
    for layer in layers:
        gain = layer.level * _trim_gain(trims, f"{sound}/{layer.name}")
        for index, value in enumerate(layer.signal):
            mixed[index] += gain * value
    return mixed


def _layer_report(
    layers: Sequence[Layer], trims: Mapping[str, float], sound: str, match: float
) -> list[dict[str, object]]:
    """Every layer's level and its RMS in the finished sound (`match` is the loudness match's gain), loudest first."""
    rows: list[dict[str, object]] = []
    for layer in layers:
        gain = layer.level * _trim_gain(trims, f"{sound}/{layer.name}")
        rms = match * math.sqrt(sum((gain * value) ** 2 for value in layer.signal) / len(layer.signal))
        rows.append(
            {
                "layer": layer.name,
                "level_db": round(20.0 * math.log10(gain), 2),
                "trim_db": trims.get(f"{sound}/{layer.name}", 0.0),
                "rms_dbfs": round(20.0 * math.log10(rms), 2) if rms > 0.0 else None,
            }
        )
    rows.sort(key=lambda row: float(row["rms_dbfs"]) if isinstance(row["rms_dbfs"], float) else -1e9, reverse=True)
    return rows


def _burst(count: int, start: float, length: float, shape: Callable[[float], float]) -> Signal:
    """A signal that is `shape(tau)` for `length` seconds from `start` and zero elsewhere."""
    result = [0.0] * count
    for index in range(round(start * SAMPLE_RATE), min(count, round((start + length) * SAMPLE_RATE))):
        result[index] = shape(index / SAMPLE_RATE - start)
    return result


def _footsteps_layered(seed: int, take: int) -> list[Layer]:
    count = _frames(1.15)
    rng = _take_rng(seed, "footsteps-layered", take)
    white = _noise(count, rng)
    transient_source = _biquad(white, "bandpass", 2_600.0, 1.4)
    scuff_source = _biquad(white, "bandpass", 1_150.0, 0.9)
    body = [0.0] * count
    transient = [0.0] * count
    scuff = [0.0] * count
    toe = [0.0] * count
    for base, weight in ((0.14, 1.0), (0.69, 0.86)):
        start = base + rng.uniform(-0.012, 0.012)
        weight *= rng.uniform(0.92, 1.08)
        pitch = 255.0 * rng.uniform(0.94, 1.06)
        for index in range(round(start * SAMPLE_RATE), min(count, round((start + 0.13) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - start
            body[index] += weight * math.sin(2.0 * math.pi * (pitch * tau - 135.0 * tau * tau)) * math.exp(-82.0 * tau)
            transient[index] += weight * transient_source[index] * math.exp(-118.0 * tau)
            scuff[index] += weight * scuff_source[index] * _smooth_gate(tau, 0.014, 0.125, 0.018)
        toe_start = start + 0.052
        for index in range(round(toe_start * SAMPLE_RATE), min(count, round((toe_start + 0.055) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - toe_start
            toe[index] += weight * math.sin(2.0 * math.pi * 345.0 * tau) * math.exp(-92.0 * tau)
    return [
        Layer("body", body, 0.075),
        Layer("transient", transient, 0.30),
        Layer("scuff", scuff, 0.08),
        Layer("toe", toe, 0.025),
    ]


def _stroller_wheels_layered(seed: int, take: int) -> list[Layer]:
    count = _frames(2.2)
    rng = _take_rng(seed, "stroller-wheels-layered", take)
    ticks_source = _biquad(_noise(count, rng), "bandpass", 1_900.0, 2.2)
    hum_source = _biquad(_brown_noise(count, rng), "lowpass", 180.0, 0.9)
    contacts: Signal = [0.0] * count
    bumps: Signal = [0.0] * count
    start = 0.09
    contact_index = 0
    while start < 2.11:
        at = start + rng.uniform(-0.005, 0.005)
        weight = 0.74 + 0.10 * (contact_index % 3)
        for index in range(round(at * SAMPLE_RATE), min(count, round((at + 0.04) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - at
            contacts[index] += weight * ticks_source[index] * math.exp(-125.0 * tau)
            bumps[index] += weight * math.sin(2.0 * math.pi * 148.0 * tau) * math.exp(-98.0 * tau)
        start += 0.113 + rng.uniform(-0.004, 0.004)
        contact_index += 1
    rattle: Signal = [0.0] * count
    for at_base in (0.26, 0.62, 0.98, 1.35, 1.72, 2.03):
        at = at_base + rng.uniform(-0.002, 0.002)
        for index in range(round(at * SAMPLE_RATE), min(count, round((at + 0.022) * SAMPLE_RATE))):
            tau = index / SAMPLE_RATE - at
            rattle[index] += math.sin(2.0 * math.pi * 760.0 * tau) * math.exp(-165.0 * tau)
    # Brown noise follows the wheel's own turn (4.35 Hz), never a slow swell, which reads as surf.
    hum = [
        hum_source[index] * max(0.0, math.sin(2.0 * math.pi * 4.35 * index / SAMPLE_RATE)) ** 10
        for index in range(count)
    ]
    return [
        Layer("contacts", contacts, 0.45),
        Layer("bumps", bumps, 0.07),
        Layer("rattle", rattle, 0.035),
        Layer("hum", hum, 0.02),
    ]


LAYERED_SOUNDS: Final[dict[str, LayeredSound]] = {
    "footsteps-layered": LayeredSound(
        "Footsteps",
        ("body", "transient", "scuff", "toe"),
        _footsteps_layered,
        SUBTLE_STEP_RMS_DBFS,
        "Two soft steps in four named layers: a short tonal body under a band-passed noise transient (RBJ "
        "biquad), a band-passed scuff and a toe tick; each take jitters timing, pitch and weight.",
    ),
    "stroller-wheels-layered": LayeredSound(
        "Stroller wheels",
        ("contacts", "bumps", "rattle", "hum"),
        _stroller_wheels_layered,
        QUIET_WHEEL_RMS_DBFS,
        "Discrete band-passed tire contacts and bumps, axle rattle and a low brown-noise hum gated to the "
        "wheel's turn, in four named layers; each take jitters the contact times and weights.",
    ),
}


def layered_filename(sound: str, take: int) -> str:
    return f"{sound}.take-{take}.wav"


LAYERED_PAIRS: Final[tuple[Pair, ...]] = tuple(
    (
        sound.title,
        "Take 1",
        layered_filename(name, 1),
        "Take 2",
        layered_filename(name, 2),
    )
    for name, sound in LAYERED_SOUNDS.items()
)
LAYERED_FILES: Final[tuple[str, ...]] = tuple(
    layered_filename(name, take) for name in LAYERED_SOUNDS for take in range(1, TAKES + 1)
)
LAYER_NAMES: Final[tuple[str, ...]] = tuple(
    f"{name}/{layer}" for name, sound in LAYERED_SOUNDS.items() for layer in sound.layers
)


FULL_RECIPES: Final[dict[str, Recipe]] = {
    "footsteps-grounded.wav": footsteps_grounded,
    "footsteps-stylized.wav": footsteps_stylized,
    "stroller-wheels-grounded.wav": stroller_wheels_grounded,
    "stroller-wheels-stylized.wav": stroller_wheels_stylized,
    "car-horn-grounded.wav": car_horn_grounded,
    "car-horn-stylized.wav": car_horn_stylized,
    "loudspeaker-crackle-grounded.wav": loudspeaker_crackle_grounded,
    "loudspeaker-crackle-stylized.wav": loudspeaker_crackle_stylized,
}

REVISION_RECIPES: Final[dict[str, Recipe]] = {
    "footsteps-old-grounded.wav": footsteps_original_grounded,
    "footsteps-revised-grounded.wav": footsteps_revised_grounded,
    "stroller-wheels-old-grounded.wav": stroller_wheels_original_grounded,
    "stroller-wheels-revised-grounded.wav": stroller_wheels_revised_grounded,
}

SUBTLE_RECIPES: Final[dict[str, Recipe]] = {
    "footsteps-pass-3-grounded.wav": footsteps_revised_grounded,
    "footsteps-subtle-grounded.wav": footsteps_subtle_grounded,
    "stroller-wheels-pass-3-grounded.wav": stroller_wheels_revised_grounded,
    "stroller-wheels-quieter-grounded.wav": stroller_wheels_quieter_grounded,
}


def _configuration(selection: str) -> tuple[tuple[Pair, ...], dict[str, Recipe]]:
    if selection == "subtle-revision":
        return SUBTLE_PAIRS, SUBTLE_RECIPES
    if selection == "grounded-revision":
        return REVISION_PAIRS, REVISION_RECIPES
    if selection == "layered-takes":
        return LAYERED_PAIRS, {}
    if selection == "full":
        return FULL_PAIRS, FULL_RECIPES
    raise ValueError(f"unknown selection: {selection}")


def _comparison(signals: dict[str, Signal], pairs: Sequence[Pair]) -> Signal:
    result: Signal = []
    pair_gap = [0.0] * _frames(0.45)
    subject_gap = [0.0] * _frames(1.0)
    for index, (_, _, first, _, second) in enumerate(pairs):
        result.extend(signals[first])
        result.extend(pair_gap)
        result.extend(signals[second])
        if index != len(pairs) - 1:
            result.extend(subject_gap)
    result[0] = 0.0
    result[-1] = 0.0
    return result


def _pcm_bytes(values: Sequence[float]) -> bytes:
    samples = array("h", (round(max(-1.0, min(1.0, value)) * PCM_MAX) for value in values))
    if samples.itemsize != 2:
        raise RuntimeError("platform short is not 16 bits")
    if __import__("sys").byteorder != "little":
        samples.byteswap()
    return samples.tobytes()


def _wav_bytes(values: Sequence[float]) -> bytes:
    destination = io.BytesIO()
    with wave.open(destination, "wb") as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(SAMPLE_RATE)
        wav_file.writeframes(_pcm_bytes(values))
    return destination.getvalue()


def _recipe_note(filename: str) -> str:
    if filename in RECIPE_NOTES:
        return RECIPE_NOTES[filename]
    for name, sound in LAYERED_SOUNDS.items():
        if filename.startswith(f"{name}.take-"):
            return sound.note
    raise KeyError(filename)


def _audio_metadata(filename: str, values: Sequence[float], data: bytes) -> dict[str, object]:
    peak = max(abs(value) for value in values)
    rms = math.sqrt(sum(value * value for value in values) / len(values))
    return {
        "duration_seconds": round(len(values) / SAMPLE_RATE, 6),
        "frames": len(values),
        "peak_dbfs": round(20.0 * math.log10(peak), 3),
        "peak_linear": round(peak, 6),
        "recipe": _recipe_note(filename),
        "rms_dbfs": round(20.0 * math.log10(rms), 3),
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def _comparison_order(pairs: Sequence[Pair]) -> list[str]:
    return [filename for _, _, first, _, second in pairs for filename in (first, second)]


def _readme(seed: int, selection: str, pairs: Sequence[Pair]) -> str:
    order = "\n".join(f"{index}. `{name}`" for index, name in enumerate(_comparison_order(pairs), 1))
    if selection == "subtle-revision":
        comparison_description = (
            "Open `index.html` for the focused controls. A is the byte-preserved pass-3 grounded "
            "take and B is the quieter pass-4 proposal."
        )
        level_description = (
            "The pass-3 WAVs are byte-identical to the submitted pass 3 and retain its -22.5 dBFS "
            "RMS target. The new footsteps target -31.0 dBFS RMS with a softer compressed contact; "
            "the new stroller wheels target -38.0 dBFS RMS with restrained mechanism ticks. Both "
            "retain the 0.70 peak ceiling."
        )
    elif selection == "layered-takes":
        comparison_description = (
            "Open `index.html` for the focused controls. A and B are the first two takes of each layered "
            f"sound; the other takes are listed in `manifest.json` and sit beside them ({TAKES} per sound)."
        )
        level_description = (
            "Each take sums its named layers at their levels (and any --trim), then is matched to -31 dBFS RMS "
            "for steps and -38 dBFS RMS for wheels under the 0.70 peak ceiling. `manifest.json` lists each "
            "take's layers, loudest first."
        )
    elif selection == "grounded-revision":
        comparison_description = (
            "Open `index.html` for the focused controls. A is the preserved old grounded take and "
            "B is its revised grounded take."
        )
        level_description = (
            "The revised WAVs are DC-centered, faded over 12 ms at both boundaries and set to "
            "-22.5 dBFS RMS unless their peak first reaches the 0.70 ceiling (about -3.1 dBFS). "
            "The OLD WAVs are byte-identical to pass 1 and retain its original 0.70 peak-only "
            "finishing stage."
        )
    else:
        comparison_description = "Open `index.html` for labeled A/B controls. A is grounded and B is stylized."
        level_description = (
            "Each WAV is DC-centered, faded over 12 ms at both boundaries and set to -22.5 dBFS "
            "RMS unless its peak first reaches the 0.70 ceiling (about -3.1 dBFS)."
        )
    return f"""# Copper lark sound lab

This folder is a listening audition. It is not installed in the game and makes no claim that the
sounds are realistic or approved. Every sound comes from the tracked Python recipe: oscillators,
seeded noise, envelopes and simple filters, with no recordings, downloads, sample libraries or
pretrained audio.

{comparison_description} `comparison.wav` plays this order, with 0.45 seconds between A and B and
1.0 second between subjects:

{order}

## Rebuild

Run `tools/sound-lab.sh` for the one pass `tools/sound-lab/passes.json` records; it rebuilds this
folder from the repository's tracked `tools/synthesize-sfx.py` and checks the result against the
recorded hashes. To rebuild by hand instead, or with a different seed or selection, run the tracked
generator through the locked Python 3.14 environment:

```sh
uv run python tools/synthesize-sfx.py \\
  --output /path/to/rebuilt-pass \\
  --seed {seed} \\
  --selection {selection}
```

It writes files only; it does not play audio. Rebuilding into a fresh directory keeps this one
intact.

## Format and level

All WAVs are 48 kHz, mono, signed PCM16. {level_description} The comparison preserves those levels.
This is not a perceptual loudness match, so listen at a comfortable device volume.

`manifest.json` records the seed, recipe chain, duration, measured peak and RMS, file hashes and
the generator's own hash. Floating-point math implementations can differ across operating systems,
so this is not a blanket promise of cross-platform bit identity.
"""


def _review_page(selection: str, pairs: Sequence[Pair]) -> str:
    cards = []
    for title, first_label, first, second_label, second in pairs:
        cards.append(
            f"""<section class="pair">
      <h2>{title}</h2>
      <div class="takes">
        <article><span>A</span><h3>{first_label}</h3>
          <audio controls preload="metadata" src="{first}"></audio>
          <img alt="waveform and spectrogram of {first}" src="{first[:-4]}.png">
          <a download href="{first}">Download WAV</a>
        </article>
        <article><span>B</span><h3>{second_label}</h3>
          <audio controls preload="metadata" src="{second}"></audio>
          <img alt="waveform and spectrogram of {second}" src="{second[:-4]}.png">
          <a download href="{second}">Download WAV</a>
        </article>
      </div>
    </section>"""
        )
    if selection == "subtle-revision":
        introduction = (
            "Two grounded level revisions. Compare each byte-preserved pass-3 take with a much "
            "subtler proposal; the new wheels sit below the new steps."
        )
        level_summary = "pass 3 preserved · new steps -31 dBFS RMS · new wheels -38 dBFS RMS"
    elif selection == "layered-takes":
        introduction = (
            "Sounds as named layers, each with its own level, and several seeded takes of what repeats. "
            "Compare take 1 with take 2; every take's layers are in the manifest."
        )
        level_summary = "layers summed, then steps -31 dBFS RMS · wheels -38 dBFS RMS · 0.70 peak ceiling"
    elif selection == "grounded-revision":
        introduction = (
            "Two grounded recognition revisions. Compare each preserved old take with a lighter or "
            "more mechanically distinct revision. No stylized sounds are included in this pass."
        )
        level_summary = "OLD is byte-identical pass 1 · revised uses a -22.5 dBFS RMS target and 0.70 peak ceiling"
    else:
        introduction = (
            "Four original procedural effects, each in a tactile grounded treatment and a clearly synthetic treatment."
        )
        level_summary = "common RMS target with a 0.70 peak ceiling"
    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Copper lark sound lab</title>
  <style>
    :root {{
      color-scheme: dark; font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      background: #171816; color: #f2ecdc;
    }}
    body {{ max-width: 920px; margin: 0 auto; padding: 40px 20px 72px; }}
    header {{ border: 1px solid #6f765e; padding: 24px; background: #20231f; box-shadow: 7px 7px 0 #0b0c0a; }}
    h1 {{ margin: 0 0 10px; font-size: clamp(2rem, 7vw, 4.5rem); line-height: .92; letter-spacing: -.07em; }}
    p {{ line-height: 1.55; max-width: 72ch; }}
    .actions {{ display: flex; flex-wrap: wrap; gap: 10px; margin-top: 20px; }}
    a {{ color: #ffd26d; }}
    .button {{ padding: 10px 14px; border: 1px solid #ffd26d; text-decoration: none; background: #323327; }}
    .pair {{ margin-top: 32px; }}
    .pair > h2 {{ font-size: 1.35rem; border-bottom: 1px solid #6f765e; padding-bottom: 8px; }}
    .takes {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 14px; }}
    article {{ position: relative; padding: 18px; background: #292c27; border: 1px solid #545a4b; }}
    article span {{
      float: right; display: grid; place-items: center; width: 34px; height: 34px;
      border-radius: 50%; background: #ca493d; color: white; font-weight: 800;
    }}
    h3 {{ margin: 0 0 18px; }}
    audio {{ display: block; width: 100%; margin-bottom: 12px; }}
    img {{ display: block; width: 100%; margin-bottom: 12px; image-rendering: auto; }}
    footer {{ margin-top: 38px; color: #c0bdaf; font-size: .9rem; }}
  </style>
</head>
<body>
  <header>
    <h1>Copper lark<br>sound lab</h1>
    <p>{introduction} These are listening auditions and are not installed in the game.</p>
    <div class="actions">
      <a class="button" href="comparison.wav">Play the ordered comparison</a>
      <a class="button" href="README.md">Read the recipe notes</a>
    </div>
  </header>
  {"".join(cards)}
  <footer>48 kHz mono PCM16 · {level_summary} · deterministic seed and
  hashes in <a href="manifest.json">manifest.json</a></footer>
  <script>
    const players = [...document.querySelectorAll("audio")];
    for (const player of players) {{
      player.addEventListener("play", () => {{
        for (const other of players) {{
          if (other !== player) {{ other.pause(); other.currentTime = 0; }}
        }}
      }});
    }}
  </script>
</body>
</html>
"""


def generate(output: Path, seed: int, selection: str, trims: Mapping[str, float] | None = None) -> None:
    output.mkdir(parents=True, exist_ok=True)
    trims = trims or {}
    pairs, recipes = _configuration(selection)
    signals = {filename: recipe(seed) for filename, recipe in recipes.items()}
    layer_reports: dict[str, list[dict[str, object]]] = {}
    if selection == "layered-takes":
        for name, sound in LAYERED_SOUNDS.items():
            for take in range(1, TAKES + 1):
                layers = sound.build(seed, take)
                filename = layered_filename(name, take)
                mixed = _mix_layers(layers, trims, name)
                signals[filename] = _finish_at_rms(mixed, sound.rms_dbfs)
                match = _rms(signals[filename]) / _rms(mixed)
                layer_reports[filename] = _layer_report(layers, trims, name, match)
    signals["comparison.wav"] = _comparison(signals, pairs)

    audio_metadata: dict[str, dict[str, object]] = {}
    for filename, values in signals.items():
        data = _wav_bytes(values)
        (output / filename).write_bytes(data)
        audio_metadata[filename] = _audio_metadata(filename, values, data)
        frames = _spectrogram(values)
        (output / Path(filename).with_suffix(".png")).write_bytes(_picture(values, frames))
        audio_metadata[filename]["picture"] = Path(filename).with_suffix(".png").name
        audio_metadata[filename]["analysis"] = _analysis(values, _pcm_bytes(values), frames)
        if filename in layer_reports:
            audio_metadata[filename]["layers_loudest_first"] = layer_reports[filename]

    generator_data = Path(__file__).read_bytes()
    manifest = {
        "comparison_order": _comparison_order(pairs),
        "files": audio_metadata,
        "generator": "tools/synthesize-sfx.py",
        "generator_sha256": hashlib.sha256(generator_data).hexdigest(),
        "method": (
            "Handwritten procedural synthesis using standard-library oscillators, seeded noise, envelopes and filters."
        ),
        "mix_peak_ceiling": TARGET_PEAK,
        "mix_target_rms_dbfs": (
            {
                "pass_3_preserved": TARGET_RMS_DBFS,
                "subtle_footsteps": SUBTLE_STEP_RMS_DBFS,
                "quieter_wheels": QUIET_WHEEL_RMS_DBFS,
            }
            if selection == "subtle-revision"
            else (
                {name: sound.rms_dbfs for name, sound in LAYERED_SOUNDS.items()}
                if selection == "layered-takes"
                else TARGET_RMS_DBFS
            )
        ),
        "takes": TAKES if selection == "layered-takes" else None,
        "trims_db": dict(sorted(trims.items())),
        "level_strategy": (
            "Each take's layers are summed at their levels and trims, then the sum is matched to the sound's own "
            "RMS target under the 0.70 peak ceiling."
            if selection == "layered-takes"
            else "Pass-3 files preserve their bytes; new footsteps and wheels use separate lower RMS targets, "
            "with wheels lower."
            if selection == "subtle-revision"
            else (
                "OLD files preserve pass 1 peak-only finishing; revised files use the RMS target and peak ceiling."
                if selection == "grounded-revision"
                else "Every file uses the RMS target and peak ceiling."
            )
        ),
        "reproducibility": {
            "guarantee": (
                "A rebuild from the tracked tools/synthesize-sfx.py is checked byte-for-byte "
                "against the generated package in the locked Python 3.14 environment."
            ),
            "limit": (
                "No blanket cross-platform bit-identical promise is made because platform math "
                "implementations may differ."
            ),
        },
        "sample_format": {"bits": 16, "channels": 1, "encoding": "signed PCM", "sample_rate_hz": SAMPLE_RATE},
        "selection": selection,
        "seed": seed,
        "status": "standalone audition; not installed in the game",
    }
    (output / "README.md").write_text(_readme(seed, selection, pairs), encoding="utf-8")
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    (output / "index.html").write_text(_review_page(selection, pairs), encoding="utf-8")


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv)
    _, recipes = _configuration(args.selection)
    generate(args.output, args.seed, args.selection, args.trims)
    count = len(recipes) + 1 if args.selection != "layered-takes" else len(LAYERED_FILES) + 1
    print(f"Generated {count} WAV files, each with its PNG picture, in {args.output}")
    # No edit hook sees a sound file being written, so the tool that writes one names its rules.
    print("The rules for a generated sound: .claude/skills/sound-effects/SKILL.md", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
