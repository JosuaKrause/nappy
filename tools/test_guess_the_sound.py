#!/usr/bin/env python3
"""Tests for the five sounds to guess: the physics the recipes stand on, the shared level, and the blind files."""

from __future__ import annotations

import contextlib
import hashlib
import importlib.util
import io
import json
import math
import random
import tempfile
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location("guess", Path(__file__).with_name("guess-the-sound.py"))
assert SPEC and SPEC.loader
guess = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(guess)

RATE: int = guess.RATE


def sine(hz: float, seconds: float, amplitude: float = 1.0) -> list[float]:
    return [amplitude * math.sin(math.tau * hz * index / RATE) for index in range(round(seconds * RATE))]


def rms(values: list[float]) -> float:
    return math.sqrt(sum(value * value for value in values) / len(values))


def level_at(values: list[float], hz: float) -> float:
    """How much of one frequency there is, under a Hann window."""
    count = len(values)
    real = imaginary = 0.0
    for index, value in enumerate(values):
        weighted = value * (0.5 - 0.5 * math.cos(math.tau * index / count))
        real += weighted * math.cos(math.tau * hz * index / RATE)
        imaginary += weighted * math.sin(math.tau * hz * index / RATE)
    return float(4.0 * math.hypot(real, imaginary) / count)


def crossings_hz(values: list[float]) -> float:
    ups = [index for index in range(1, len(values)) if values[index - 1] < 0.0 <= values[index]]
    return (len(ups) - 1) * RATE / (ups[-1] - ups[0])


class LevelTests(unittest.TestCase):
    def test_loudness_of_the_standards_own_tone(self) -> None:
        """BS.1770: a full-scale 997 Hz sine in one channel reads -3.01."""
        self.assertAlmostEqual(guess.loudness_lufs(sine(997.0, 2.0)), -3.01, delta=0.05)

    def test_silence_between_sounds_does_not_count(self) -> None:
        tone = sine(997.0, 2.0, 0.1)
        self.assertAlmostEqual(guess.loudness_lufs(tone + [0.0] * (3 * RATE)), guess.loudness_lufs(tone), delta=0.4)

    def test_finished_sounds_share_loudness_and_length_and_end_clean(self) -> None:
        for source in (sine(300.0, 1.0, 0.9), sine(2_000.0, 5.0, 0.01)):
            done = guess.finish(source)
            self.assertAlmostEqual(guess.loudness_lufs(done), guess.TARGET_LUFS, delta=0.1)
            self.assertEqual(len(done), round(guess.FILE_SECONDS * RATE))
            self.assertEqual((done[0], done[-1]), (0.0, 0.0))
            self.assertLessEqual(max(map(abs, done)), guess.PEAK_CEILING)

    def test_a_sound_too_spiky_or_too_long_is_refused(self) -> None:
        clicks = [0.0] * (2 * RATE)
        for index in range(2_000, len(clicks), RATE // 4):
            clicks[index] = 1.0
        with self.assertRaisesRegex(ValueError, "ceiling"):
            guess.finish(clicks)
        with self.assertRaisesRegex(ValueError, "longer"):
            guess.finish(sine(300.0, guess.FILE_SECONDS + 0.1))


class BodyTests(unittest.TestCase):
    def test_a_mode_rings_at_its_pitch_and_falls_60_db_in_its_time(self) -> None:
        tone = guess._ring([1.0], [guess.Mode(1_000.0, 0.4, 1.0)], 0.5)
        self.assertAlmostEqual(crossings_hz(tone[: RATE // 5]), 1_000.0, delta=5.0)
        fallen = 20.0 * math.log10(rms(tone[: RATE // 50]) / rms(tone[RATE // 5 : RATE // 5 + RATE // 50]))
        self.assertAlmostEqual(fallen, 30.0, delta=0.5)

    def test_the_shove_itself_makes_no_thump(self) -> None:
        """A steady push excites nothing: what is left after the ring has died is silence."""
        pushed = guess._ring([1.0] * (RATE // 2), [guess.Mode(500.0, 0.03, 1.0)], 0.5)
        self.assertLess(rms(pushed[RATE // 4 :]), 1e-6)

    def test_the_horn_runs_at_its_note_with_its_second_harmonic_well_under_it(self) -> None:
        for hz in guess.HORN_PAIR:
            tone = guess._membrane(hz, [(0.0, 0.5)], 0.5, random.Random(1))[RATE // 4 :]
            found = max((hz * (0.97 + 0.002 * step) for step in range(31)), key=lambda f: level_at(tone, f))
            self.assertAlmostEqual(found / hz, 1.0, delta=0.015)
            second = 20.0 * math.log10(level_at(tone, 2.0 * found) / level_at(tone, found))
            self.assertLess(second, -10.0)
            self.assertGreater(second, -30.0)

    def test_the_folds_keep_the_pitch_they_are_given_through_the_worst_of_a_cry(self) -> None:
        """Roughness weakens every other period, a tone at half the pitch, and never moves the beat itself."""

        def folds(rough: float) -> list[float]:
            sound = guess.Voiced(0.0, 0.4, [(0.0, 450.0)], [(0.0, 1.0)], [(0.0, 1.0)], [(0.0, rough)], 0.0)
            flow: list[float] = guess._folds(sound, random.Random(4))
            return flow[RATE // 10 : 3 * RATE // 10]

        def nearest(values: list[float], hz: float) -> float:
            return max(level_at(values, hz * (0.94 + 0.01 * step)) for step in range(13))

        calm, hard = folds(0.0), folds(1.0)
        for flow in (calm, hard):
            self.assertGreater(nearest(flow, 450.0), 3.0 * nearest(flow, 560.0))
        self.assertGreater(nearest(hard, 225.0), 3.0 * nearest(calm, 225.0))


class StepTests(unittest.TestCase):
    """What the recorded steps have in common, which the first ones of this tool lacked."""

    @staticmethod
    def steps(count: int) -> list[list[float]]:
        rng = random.Random(3)
        shoe = guess.Shoe(470.0, 2.0, 0.74, 0.10, guess.GRIT_LEVEL)
        return [guess._footfall(rng, shoe) for _ in range(count)]

    def test_after_the_heel_the_sole_goes_on_quietly_for_a_fifth_of_a_second(self) -> None:
        for step in self.steps(4):
            heel, sole, after = (
                rms(step[round(start * RATE) : round(end * RATE)])
                for start, end in ((0, 0.012), (0.03, 0.2), (0.46, 0.5))
            )
            under = 20.0 * math.log10(heel / sole)
            self.assertGreater(under, 10.0)
            self.assertLess(under, 35.0)
            self.assertLess(after, 0.1 * sole)

    def test_nothing_in_a_step_rings_on_at_one_pitch(self) -> None:
        """Two steps of one shoe share no tone once the heel and the ball are down, the one 0.1 s after the other: what
        is left of them has nothing to do with each other."""
        first, second = (step[round(0.14 * RATE) : round(0.3 * RATE)] for step in self.steps(2))
        together = sum(a * b for a, b in zip(first, second, strict=True)) / len(first)
        self.assertLess(abs(together), 0.2 * rms(first) * rms(second))

    def test_she_walks_at_a_pace_people_walk_at(self) -> None:
        """1.25 to 2.08 steps a second (Visell and others, 2009)."""
        self.assertGreater(guess.STEPS_PER_SECOND, 1.25)
        self.assertLess(guess.STEPS_PER_SECOND, 2.08)


class WheelTests(unittest.TestCase):
    """What recorded wheels on concrete have in common, which reads as a thing that rolls and not as hiss."""

    wheels: list[float]

    @classmethod
    def setUpClass(cls) -> None:
        cls.wheels = guess._wheels(4.0, random.Random(2))

    def test_the_rolling_is_low(self) -> None:
        """Small wheels on concrete are loudest under 500 Hz; what is over 2 kHz is 10 dB and more under it."""
        low = guess.sfx._biquad(self.wheels, "lowpass", 500.0)
        high = guess.sfx._biquad(self.wheels, "highpass", 2_000.0)
        self.assertGreater(20.0 * math.log10(rms(low) / rms(high)), 10.0)

    def test_each_axle_clicks_at_each_joint(self) -> None:
        loud = guess.sfx._biquad(self.wheels, "highpass", 200.0)
        slab, wheelbase = (px / guess.PX_PER_METRE / guess.ROLLING_SPEED * RATE for px in (guess.SLAB, guess.WHEELBASE))
        middle = sorted(rms(loud[start : start + RATE // 50]) for start in range(0, len(loud), RATE // 50))[100]
        for joint in range(2):
            for axle in range(2):
                at = round(0.33 * RATE + joint * slab + axle * wheelbase)
                click = max(
                    rms(loud[at + late : at + late + RATE // 100]) for late in range(0, RATE // 40, RATE // 200)
                )
                self.assertGreater(20.0 * math.log10(click / middle), 8.0)

    def test_nothing_swells_slowly(self) -> None:
        """Quarter seconds in a row are about as loud as each other, their clicks aside: a slow swell is surf."""
        block = RATE // 100
        levels = [rms(self.wheels[start : start + block]) for start in range(0, len(self.wheels), block)]
        middles = [sorted(levels[start : start + 25])[12] for start in range(0, len(levels), 25)]
        self.assertLess(20.0 * math.log10(max(middles) / min(middles)), 5.0)


class StreetTests(unittest.TestCase):
    def test_air_takes_what_iso_9613_says(self) -> None:
        """ISO 9613-1, 20 degrees and 50 percent: 4.66 dB a kilometre at 1 kHz, 9.86 at 2 kHz, 29.4 at 4 kHz."""
        for hz, expected in ((1_000.0, 4.66), (2_000.0, 9.86), (4_000.0, 29.4)):
            self.assertAlmostEqual(guess.air_loss_db(hz, 1_000.0), expected, delta=0.05 * expected)

    def test_distance_is_delay_and_level(self) -> None:
        click = [0.0] * (RATE // 2)
        click[0] = 1.0
        near = guess._heard_from(click, lambda _t: 10.0, 1.5, 0, 0.0)
        far = guess._heard_from(click, lambda _t: 40.0, 1.5, 0, 0.0)
        near_at = max(range(len(near)), key=lambda index: abs(near[index]))
        far_at = max(range(len(far)), key=lambda index: abs(far[index]))
        self.assertAlmostEqual((far_at - near_at) / RATE, 30.0 / guess.SPEED_OF_SOUND, delta=0.0002)
        low = sine(300.0, 0.5)
        close, away = (rms(guess._heard_from(low, lambda _t, m=m: m, 1.5, 0, 0.0)[RATE // 4 :]) for m in (10.0, 40.0))
        self.assertAlmostEqual(close / away, 4.0, delta=0.05)

    def test_a_source_that_comes_nearer_is_higher(self) -> None:
        heard = guess._heard_from(sine(1_000.0, 1.0), lambda t: 60.0 - 20.0 * t, 1.5, 0, 0.0)
        expected = 1_000.0 * (1.0 + 20.0 / guess.SPEED_OF_SOUND)
        self.assertAlmostEqual(crossings_hz(heard[RATE // 3 :]), expected, delta=3.0)

    def test_a_front_adds_its_echo(self) -> None:
        click = [0.0] * RATE
        click[0] = 1.0
        bare = guess._heard_from(click, lambda _t: 10.0, 1.5, 0, 0.0)
        street = guess._heard_from(click, lambda _t: 10.0, 1.5, 6, 0.05)
        late = slice(round(0.1 * RATE), None)
        self.assertEqual(max(map(abs, bare[late])), 0.0)
        self.assertGreater(max(map(abs, street[late])), 0.0)


class TakeTests(unittest.TestCase):
    """A file the player chose is made again as they heard it."""

    @staticmethod
    def tone(rng: random.Random) -> list[float]:
        return sine(400.0 + 100.0 * rng.random(), 1.0, 0.1)

    def test_the_default_seed_makes_the_take_from_its_own_source_at_its_own_peak(self) -> None:
        real = guess.SOUNDS["her-steps"]
        try:
            guess.SOUNDS["her-steps"] = guess.Recipe(self.tone, take=guess.Take(3, 0.25))
            chosen = guess.make("her-steps", guess.DEFAULT_SEED)
            other = guess.make("her-steps", guess.DEFAULT_SEED + 1)
        finally:
            guess.SOUNDS["her-steps"] = real
        heard = self.tone(random.Random(3))
        scale = 0.25 / max(map(abs, heard))
        self.assertEqual(chosen[: len(heard)], [value * scale for value in heard])
        self.assertEqual(len(chosen), round(guess.FILE_SECONDS * RATE))
        self.assertEqual(max(map(abs, chosen[len(heard) :])), 0.0)
        self.assertAlmostEqual(guess.loudness_lufs(other), guess.TARGET_LUFS, delta=0.1)


class ApprovedTests(unittest.TestCase):
    """The five files the player approved, as written at the default seed (inbox #3089 in plush-sparrow)."""

    files: dict[str, str]
    game_db: dict[str, float]

    @classmethod
    def setUpClass(cls) -> None:
        with tempfile.TemporaryDirectory() as temporary, contextlib.redirect_stdout(io.StringIO()):
            listen, key = Path(temporary) / "listen", Path(temporary) / "key"
            guess.main(["--output", str(listen), "--key", str(key)])
            letters = json.loads((key / "key.json").read_text())["letters"]
            cls.files = {
                entry["sound"]: hashlib.sha256((listen / f"{letter}.wav").read_bytes()).hexdigest()
                for letter, entry in letters.items()
            }
            cls.game_db = {entry["sound"]: entry["game_db"] for entry in letters.values()}

    def test_each_file_is_the_one_the_player_approved(self) -> None:
        for name, recipe in guess.SOUNDS.items():
            with self.subTest(name):
                self.assertEqual(self.files[name], recipe.approved)

    def test_the_game_is_told_to_play_the_wheels_under_the_steps_as_in_the_mix_the_player_chose(self) -> None:
        """Their "mix 2" (inbox #3089 in plush-sparrow): the wheels' file 7.4 dB under the steps' file."""
        self.assertAlmostEqual(self.game_db["stroller-wheels"] - self.game_db["her-steps"], -7.4)


class BlindTests(unittest.TestCase):
    def test_every_sound_has_one_letter_and_the_seed_decides_which(self) -> None:
        for seed in range(5):
            letters = guess.letters_for(seed)
            self.assertEqual(tuple(letters), guess.LETTERS)
            self.assertEqual(sorted(letters.values()), sorted(guess.SOUNDS))
            self.assertEqual(letters, guess.letters_for(seed))
        self.assertGreater(len({tuple(guess.letters_for(seed).values()) for seed in range(20)}), 5)

    def test_the_wavs_stand_alone_and_the_key_stands_elsewhere(self) -> None:
        real = dict(guess.SOUNDS)
        try:
            for step, name in enumerate(real):
                guess.SOUNDS[name] = guess.Recipe(
                    lambda rng, step=step: sine(400.0 + 100.0 * step + rng.random(), 1.0, 0.1)
                )
            with tempfile.TemporaryDirectory() as temporary, contextlib.redirect_stdout(io.StringIO()) as said:
                listen, key = Path(temporary) / "listen", Path(temporary) / "key"
                self.assertEqual(guess.main(["--output", str(listen), "--key", str(key)]), 0)
                self.assertEqual(
                    sorted(path.name for path in listen.iterdir()), sorted(f"{letter}.wav" for letter in guess.LETTERS)
                )
                self.assertEqual(len({path.stat().st_size for path in listen.iterdir()}), 1)
                self.assertTrue((key / "key.json").is_file())
                for name in real:
                    self.assertNotIn(name, said.getvalue())
        finally:
            guess.SOUNDS.update(real)

    def test_the_key_may_not_lie_beside_the_wavs(self) -> None:
        with contextlib.redirect_stderr(io.StringIO()) as said, self.assertRaises(SystemExit) as stop:
            guess.parse_args(["--output", "build/x", "--key", "build/x"])
        self.assertEqual(stop.exception.code, 2)
        self.assertIn("what each letter is", said.getvalue())

    def test_a_recipe_is_the_same_from_the_same_seed_only(self) -> None:
        name = "her-steps"
        first = guess.make(name, 7)
        self.assertEqual(first, guess.make(name, 7))
        self.assertNotEqual(first, guess.make(name, 8))


if __name__ == "__main__":
    unittest.main()
