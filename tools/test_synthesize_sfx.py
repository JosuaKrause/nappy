#!/usr/bin/env python3
"""Tests for the sound recipes' building blocks: the filters, the noise colours and the pictures."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import math
import random
import struct
import tempfile
import unittest
import zlib
from pathlib import Path

SPEC = importlib.util.spec_from_file_location("synth", Path(__file__).with_name("synthesize-sfx.py"))
assert SPEC and SPEC.loader
synth = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(synth)

RATE = synth.SAMPLE_RATE


def sine(hz: float, seconds: float, amplitude: float = 0.5) -> list[float]:
    return [amplitude * math.sin(2.0 * math.pi * hz * i / RATE) for i in range(round(seconds * RATE))]


def rms(values: list[float]) -> float:
    return math.sqrt(sum(v * v for v in values) / len(values))


def band_db(values: list[float], low_hz: float, high_hz: float) -> float:
    """Mean power in dB of the Hann-windowed spectra between two frequencies."""
    frames = synth._spectrogram(values)
    low, high = round(synth._bin_of(low_hz)), round(synth._bin_of(high_hz))
    power = [sum(m * m for m in frame[low : high + 1]) / (high - low + 1) for frame in frames]
    return 10.0 * math.log10(sum(power) / len(power))


class FftTests(unittest.TestCase):
    def test_fft_matches_a_direct_transform(self) -> None:
        data = [math.sin(0.7 * i) + 0.3 * math.cos(2.1 * i) for i in range(16)]
        fast = synth._fft([complex(v) for v in data])
        for k in range(16):
            direct = sum(
                data[n] * complex(math.cos(2 * math.pi * k * n / 16), -math.sin(2 * math.pi * k * n / 16))
                for n in range(16)
            )
            self.assertAlmostEqual(abs(fast[k] - direct), 0.0, places=9)


class BiquadTests(unittest.TestCase):
    def test_lowpass_passes_low_and_cuts_high(self) -> None:
        low = synth._biquad(sine(200.0, 0.3), "lowpass", 1_000.0)
        high = synth._biquad(sine(8_000.0, 0.3), "lowpass", 1_000.0)
        self.assertGreater(rms(low[RATE // 10 :]), 0.9 * rms(sine(200.0, 0.2)))
        self.assertLess(rms(high[RATE // 10 :]), 0.02)

    def test_highpass_passes_high_and_cuts_low(self) -> None:
        low = synth._biquad(sine(100.0, 0.3), "highpass", 2_000.0)
        high = synth._biquad(sine(8_000.0, 0.3), "highpass", 2_000.0)
        self.assertLess(rms(low[RATE // 10 :]), 0.01)
        self.assertGreater(rms(high[RATE // 10 :]), 0.9 * rms(sine(8_000.0, 0.2)))

    def test_bandpass_has_unity_gain_at_its_centre_and_q_narrows_it(self) -> None:
        centre = rms(synth._biquad(sine(1_000.0, 0.3), "bandpass", 1_000.0, 4.0)[RATE // 10 :])
        self.assertAlmostEqual(centre / rms(sine(1_000.0, 0.2)), 1.0, delta=0.03)
        off_narrow = rms(synth._biquad(sine(1_500.0, 0.3), "bandpass", 1_000.0, 8.0)[RATE // 10 :])
        off_wide = rms(synth._biquad(sine(1_500.0, 0.3), "bandpass", 1_000.0, 0.7)[RATE // 10 :])
        self.assertLess(off_narrow, off_wide)

    def test_the_corner_is_minus_3_db_at_q_0_7071_and_q_lifts_it_by_20_log_q(self) -> None:
        def gain_db(kind: str, hz: float, cutoff: float, q: float) -> float:
            out = synth._biquad(sine(hz, 0.5), kind, cutoff, q)[RATE // 4 :]
            return 20.0 * math.log10(rms(out) / rms(sine(hz, 0.25)))

        for kind in ("lowpass", "highpass"):
            self.assertAlmostEqual(gain_db(kind, 1_000.0, 1_000.0, 0.7071), -3.01, delta=0.1, msg=kind)
            self.assertAlmostEqual(gain_db(kind, 1_000.0, 1_000.0, 2.0), 20.0 * math.log10(2.0), delta=0.1, msg=kind)
        # the band-pass is 0 dB at its centre for any Q and -3 dB at the edges f0*(sqrt(1 + 1/(4Q^2)) -+ 1/(2Q))
        q = 2.0
        for edge in (1_000.0 * (math.sqrt(1.0 + 1.0 / (4.0 * q * q)) + sign / (2.0 * q)) for sign in (-1.0, 1.0)):
            self.assertAlmostEqual(gain_db("bandpass", edge, 1_000.0, q), -3.01, delta=0.2)
        self.assertAlmostEqual(gain_db("bandpass", 1_000.0, 1_000.0, q), 0.0, delta=0.1)

    def test_a_sweep_moves_the_cutoff(self) -> None:
        noise = synth._noise(RATE, random.Random(1))
        swept = synth._biquad(noise, "lowpass", synth._sweep(300.0, 6_000.0, RATE))
        first, last = swept[: RATE // 4], swept[-RATE // 4 :]
        self.assertGreater(rms(last), 2.0 * rms(first))

    def test_unknown_kind_is_refused(self) -> None:
        with self.assertRaises(ValueError):
            synth._biquad([0.0], "notch", 1_000.0)


class NoiseColourTests(unittest.TestCase):
    def octave_drop(self, values: list[float]) -> float:
        """dB lost per octave between 200-400 Hz and 3200-6400 Hz (four octaves apart)."""
        return (band_db(values, 200.0, 400.0) - band_db(values, 3_200.0, 6_400.0)) / 4.0

    def test_slopes_are_white_flat_pink_three_and_brown_six_db_per_octave(self) -> None:
        count = RATE * 2
        white = synth._noise(count, random.Random(3))
        pink = synth._pink_noise(count, random.Random(3))
        brown = synth._brown_noise(count, random.Random(3))
        self.assertAlmostEqual(self.octave_drop(white), 0.0, delta=0.6)
        # a band of power per Hz: a band of noise a factor 16 wider holds 12 dB more, but
        # band_db is a per-bin mean, so the drop per octave is the slope itself
        self.assertAlmostEqual(self.octave_drop(pink), 3.0, delta=0.8)
        self.assertAlmostEqual(self.octave_drop(brown), 6.0, delta=1.2)

    def test_noise_is_deterministic_and_matches_white_rms(self) -> None:
        a = synth._pink_noise(5_000, random.Random(9))
        b = synth._pink_noise(5_000, random.Random(9))
        self.assertEqual(a, b)
        self.assertAlmostEqual(rms(a), 0.577, places=3)
        self.assertAlmostEqual(rms(synth._brown_noise(5_000, random.Random(9))), 0.577, places=3)


class PictureTests(unittest.TestCase):
    def test_analysis_finds_pitch_peak_and_clipping(self) -> None:
        values = sine(440.0, 0.5, 1.0)
        pcm = synth._pcm_bytes(values)
        report = synth._analysis(values, pcm, synth._spectrogram(values))
        self.assertAlmostEqual(report["pitch_median_hz"], 440.0, delta=3.0)
        self.assertAlmostEqual(report["centroid_hz"], 440.0, delta=40.0)
        self.assertGreater(report["clipped_samples"], 0)
        self.assertAlmostEqual(report["peak_dbfs"], 0.0, places=2)
        self.assertAlmostEqual(report["rms_dbfs"], -3.01, delta=0.05)

    def test_noise_has_no_pitch_and_no_clipping(self) -> None:
        values = [0.3 * v for v in synth._noise(RATE // 2, random.Random(5))]
        report = synth._analysis(values, synth._pcm_bytes(values), synth._spectrogram(values))
        self.assertEqual(report["clipped_samples"], 0)
        self.assertLess(report["pitch_voiced_fraction"], 0.2)

    def test_picture_is_a_valid_png_of_the_documented_size(self) -> None:
        values = sine(1_000.0, 0.3)
        png = synth._picture(values, synth._spectrogram(values))
        self.assertEqual(png[:8], b"\x89PNG\r\n\x1a\n")
        width, height, depth, colour = struct.unpack(">IIBB", png[16:26])
        self.assertEqual((width, depth, colour), (synth.PICTURE_WIDTH, 8, 2))
        self.assertEqual(height, synth.WAVE_HEIGHT + synth.SPECTRUM_HEIGHT + 4)
        # the IDAT chunk inflates to one filter byte plus the pixels, per row
        length = struct.unpack(">I", png[33:37])[0]
        raw = zlib.decompress(png[41 : 41 + length])
        self.assertEqual(len(raw), height * (1 + 3 * width))
        self.assertEqual(png, synth._picture(values, synth._spectrogram(values)), "pictures are deterministic")


class LayerTests(unittest.TestCase):
    def test_a_trim_moves_one_layer_and_only_that_one(self) -> None:
        layers = [synth.Layer("a", [1.0, -1.0, 1.0, -1.0], 0.5), synth.Layer("b", [1.0, 1.0, 1.0, 1.0], 0.25)]
        flat = synth._mix_layers(layers, {}, "s")
        trimmed = synth._mix_layers(layers, {"s/a": -6.0206}, "s")
        self.assertEqual(flat, [0.75, -0.25, 0.75, -0.25])
        for got, want in zip(trimmed, [0.5, 0.0, 0.5, 0.0], strict=True):
            self.assertAlmostEqual(got, want, places=3)

    def test_the_report_lists_the_loudest_layer_first_and_follows_the_trim(self) -> None:
        loud = synth.Layer("loud", [1.0, -1.0] * 100, 0.5)
        quiet = synth.Layer("quiet", [1.0, -1.0] * 100, 0.1)
        report = synth._layer_report([quiet, loud], {}, "s", 1.0)
        self.assertEqual([row["layer"] for row in report], ["loud", "quiet"])
        self.assertAlmostEqual(report[0]["rms_dbfs"], 20.0 * math.log10(0.5), places=1)
        trimmed = synth._layer_report([quiet, loud], {"s/loud": -20.0}, "s", 1.0)
        self.assertEqual([row["layer"] for row in trimmed], ["quiet", "loud"])
        self.assertEqual(trimmed[1]["trim_db"], -20.0)

    def test_every_declared_layer_is_built_under_its_declared_name(self) -> None:
        for name, sound in synth.LAYERED_SOUNDS.items():
            layers = sound.build(synth.DEFAULT_SEED, 1)
            self.assertEqual(tuple(layer.name for layer in layers), sound.layers, name)
            self.assertEqual(len({len(layer.signal) for layer in layers}), 1, f"{name}: layers share one length")


class TakeTests(unittest.TestCase):
    def test_a_take_is_reproducible_and_takes_differ(self) -> None:
        build = synth.LAYERED_SOUNDS["footsteps-layered"].build
        first, again, second = build(1, 1), build(1, 1), build(1, 2)
        self.assertEqual([layer.signal for layer in first], [layer.signal for layer in again])
        self.assertNotEqual(first[0].signal, second[0].signal)

    def test_a_take_seed_depends_on_the_label_and_take_never_on_position(self) -> None:
        self.assertEqual(synth._take_rng(7, "x", 2).random(), synth._take_rng(7, "x", 2).random())
        self.assertNotEqual(synth._take_rng(7, "x", 1).random(), synth._take_rng(7, "x", 2).random())
        self.assertNotEqual(synth._take_rng(7, "x", 1).random(), synth._take_rng(7, "y", 1).random())
        self.assertEqual(synth._take_rng(7, "x", 3).random(), synth._rng(7, "x#take-3").random())


class LayeredSelectionTests(unittest.TestCase):
    def run_main(self, *argv: str) -> tuple[int, str]:
        err = io.StringIO()
        code = 0
        with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
            try:
                code = synth.main(list(argv))
            except SystemExit as exit_:
                code = int(exit_.code or 0)
        return code, err.getvalue()

    def test_a_trim_naming_no_layer_or_no_layered_selection_is_rejected_before_any_work(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            out = Path(temporary) / "out"
            for argv in (
                ("--selection", "layered-takes", "--trim", "footsteps-layered/nope=1"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=loud"),
                ("--trim", "footsteps-layered/scuff=-3"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=nan"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=inf"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=-inf"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=1e999"),
                ("--selection", "layered-takes", "--trim", "footsteps-layered/scuff=61"),
                (
                    "--selection",
                    "layered-takes",
                    "--trim",
                    "footsteps-layered/scuff=-3",
                    "--trim",
                    "footsteps-layered/scuff=3",
                ),
            ):
                code, message = self.run_main("--output", str(out), *argv)
                self.assertEqual(code, 2, argv)
                self.assertIn("--trim", message)
                self.assertFalse(out.exists(), f"{argv} wrote before rejecting")

    def test_the_layered_selection_writes_every_take_with_its_layers_and_the_trim(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            first, second = Path(temporary) / "a", Path(temporary) / "b"
            self.assertEqual(self.run_main("--output", str(first), "--selection", "layered-takes")[0], 0)
            self.assertEqual(
                self.run_main(
                    "--output", str(second), "--selection", "layered-takes", "--trim", "footsteps-layered/scuff=-6"
                )[0],
                0,
            )
            manifest = json.loads((first / "manifest.json").read_text())
            trimmed = json.loads((second / "manifest.json").read_text())
            self.assertEqual(manifest["takes"], synth.TAKES)
            for filename in synth.LAYERED_FILES:
                self.assertTrue((first / filename).exists())
                self.assertTrue((first / filename.replace(".wav", ".png")).exists())
                self.assertAlmostEqual(
                    manifest["files"][filename]["rms_dbfs"], -31.0 if "steps" in filename else -38.0, delta=0.05
                )
            plain = {
                row["layer"]: row for row in manifest["files"]["footsteps-layered.take-1.wav"]["layers_loudest_first"]
            }
            moved = {
                row["layer"]: row for row in trimmed["files"]["footsteps-layered.take-1.wav"]["layers_loudest_first"]
            }
            self.assertEqual(moved["scuff"]["trim_db"], -6.0)
            self.assertLess(
                moved["scuff"]["rms_dbfs"] - moved["body"]["rms_dbfs"],
                plain["scuff"]["rms_dbfs"] - plain["body"]["rms_dbfs"] - 5.0,
            )
            self.assertNotEqual(
                (first / "footsteps-layered.take-1.wav").read_bytes(),
                (second / "footsteps-layered.take-1.wav").read_bytes(),
            )
            self.assertEqual(
                (first / "stroller-wheels-layered.take-1.wav").read_bytes(),
                (second / "stroller-wheels-layered.take-1.wav").read_bytes(),
                "a trim on one sound leaves the other byte-identical",
            )


if __name__ == "__main__":
    unittest.main()
