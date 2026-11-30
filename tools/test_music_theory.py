#!/usr/bin/env python3
"""Tests for tools/music_theory.py: the helpers' arithmetic, and the trailer's frequencies."""

from __future__ import annotations

import contextlib
import io
import itertools
import json
import math
import sys
import unittest
from pathlib import Path

import music_theory as mt

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS / "trailer"))

import synthesize_score  # noqa: E402  (the trailer's renderer, which a helper's events must feed)


class NoteTests(unittest.TestCase):
    def test_parse_and_name_round_trip(self) -> None:
        self.assertEqual(mt.parse_note("C4"), 60)
        self.assertEqual(mt.parse_note("A4"), 69)
        self.assertEqual(mt.parse_note("Bb3"), 58)
        self.assertEqual(mt.parse_note("C-1"), 0)
        for midi in range(0, 128):
            self.assertEqual(mt.parse_note(mt.note_name(midi)), midi)

    def test_flat_and_sharp_agree(self) -> None:
        self.assertEqual(mt.parse_note("Eb3"), mt.parse_note("D#3"))
        self.assertEqual(mt.pitch_class("Gb"), 6)

    def test_bad_names_raise(self) -> None:
        for bad in ("H4", "C", "4C", "C##4", ""):
            with self.assertRaises(ValueError, msg=bad):
                mt.parse_note(bad)

    def test_frequency(self) -> None:
        self.assertEqual(mt.frequency(69), 440.0)
        self.assertAlmostEqual(mt.frequency(60), 261.6256, places=3)
        self.assertAlmostEqual(mt.frequency(81), 880.0, places=9)

    def test_trailer_frequencies_are_equal_temperament(self) -> None:
        """Every hand-listed trailer frequency is a note of 12-TET to within a hundredth of a hertz.

        The one exception is 1480.0 Hz, F#6's 1479.98 rounded by hand; 0.03 Hz admits it.
        """
        document = json.loads((TOOLS / "trailer" / "scores.json").read_text())
        listed = {event["frequency"] for option in document["options"] for event in option["events"]}
        self.assertTrue(listed)
        for hertz in listed:
            midi = round(69 + 12 * math.log2(hertz / 440.0))
            self.assertAlmostEqual(mt.frequency(midi), hertz, delta=0.03, msg=str(hertz))


class ScaleTests(unittest.TestCase):
    def test_c_major(self) -> None:
        self.assertEqual(mt.scale("C4", "major"), [60, 62, 64, 65, 67, 69, 71])

    def test_modes_are_rotations_of_major(self) -> None:
        major = mt.SCALES["major"]
        for rotation, name in enumerate(("major", "dorian", "phrygian", "lydian", "mixolydian", "minor", "locrian")):
            expected = tuple(sorted((step - major[rotation]) % 12 for step in major))
            self.assertEqual(mt.SCALES[name], expected, name)

    def test_every_scale_is_pinned(self) -> None:
        expected = {
            "major": "C D E F G A B", "minor": "C D D# F G G# A#", "dorian": "C D D# F G A A#",
            "phrygian": "C C# D# F G G# A#", "lydian": "C D E F# G A B", "mixolydian": "C D E F G A A#",
            "locrian": "C C# D# F F# G# A#", "harmonic-minor": "C D D# F G G# B",
            "melodic-minor": "C D D# F G A B", "major-pentatonic": "C D E G A", "minor-pentatonic": "C D# F G A#",
            "blues": "C D# F F# G A#", "whole-tone": "C D E F# G# A#",
        }  # fmt: skip
        self.assertEqual(set(expected), set(mt.SCALES))
        for name, spelled in expected.items():
            notes = mt.scale("C4", name)
            self.assertEqual(" ".join(mt.note_name(n)[:-1] for n in notes), spelled, msg=name)

    def test_every_scale_is_ascending_within_an_octave(self) -> None:
        for name, steps in mt.SCALES.items():
            self.assertEqual(steps[0], 0, name)
            self.assertEqual(list(steps), sorted(set(steps)), name)
            self.assertLess(steps[-1], 12, name)

    def test_octaves_and_top(self) -> None:
        notes = mt.scale("A3", "minor-pentatonic", 2, include_top=True)
        self.assertEqual(len(notes), 11)
        self.assertEqual(notes[-1], mt.parse_note("A5"))

    def test_unknown_scale(self) -> None:
        with self.assertRaises(ValueError):
            mt.scale("C4", "nope")
        with self.assertRaises(ValueError):
            mt.scale("C4", "major", 0)


class ChordTests(unittest.TestCase):
    def test_triads_and_sevenths(self) -> None:
        self.assertEqual(mt.chord("C4"), [60, 64, 67])
        self.assertEqual(mt.chord("A3", "m7"), [57, 60, 64, 67])
        self.assertEqual(mt.chord("B3", "m7b5"), [59, 62, 65, 69])

    def test_inversion_keeps_pitch_classes(self) -> None:
        first = mt.chord("C4", inversion=1)
        self.assertEqual(first, [64, 67, 72])
        self.assertEqual({n % 12 for n in first}, {n % 12 for n in mt.chord("C4")})
        with self.assertRaises(ValueError):
            mt.chord("C4", inversion=3)

    def test_symbol(self) -> None:
        self.assertEqual(mt.chord_from_symbol("Am7"), mt.chord("A3", "m7"))
        self.assertEqual(mt.chord_from_symbol("F#m7b5", 2), mt.chord("F#2", "m7b5"))
        self.assertEqual(mt.chord_from_symbol("C", 4), [60, 64, 67])
        with self.assertRaises(ValueError):
            mt.chord_from_symbol("Hm")
        with self.assertRaises(ValueError):
            mt.chord_from_symbol("Cwhat")

    def test_diatonic_triads_in_major(self) -> None:
        qualities = []
        for degree in range(1, 8):
            notes = mt.diatonic_chord("C4", "major", degree)
            shape = tuple(n - notes[0] for n in notes)
            qualities.append({(0, 4, 7): "M", (0, 3, 7): "m", (0, 3, 6): "d"}[(shape[0], shape[1], shape[2])])
        self.assertEqual(qualities, ["M", "m", "m", "M", "M", "m", "d"])

    def test_diatonic_sevenths_in_major(self) -> None:
        self.assertEqual(mt.diatonic_chord("C4", "major", 1, size=4), mt.chord("C4", "maj7"))
        self.assertEqual(mt.diatonic_chord("C4", "major", 5, size=4), mt.chord("G4", "7"))
        self.assertEqual(mt.diatonic_chord("C4", "major", 7, size=4), mt.chord("B4", "m7b5"))

    def test_diatonic_needs_seven_notes(self) -> None:
        with self.assertRaises(ValueError):
            mt.diatonic_chord("C4", "blues", 1)
        with self.assertRaises(ValueError):
            mt.diatonic_chord("C4", "nope", 1)


class ProgressionTests(unittest.TestCase):
    def test_pop_progression(self) -> None:
        chords = mt.progression("C3", "major", "I V vi IV")
        self.assertEqual(chords, [mt.chord("C3"), mt.chord("G3"), mt.chord("A3", "m"), mt.chord("F3")])

    def test_minor_progression_with_borrowed_numerals(self) -> None:
        self.assertEqual(
            mt.progression("A3", "minor", "i VI III VII"), self.named("A3", "m", "F4", "", "C4", "", "G4", "")
        )
        # The Andalusian cadence in A minor is Am G F E: the numerals count from the minor scale itself.
        self.assertEqual(
            mt.progression("A3", "minor", "i VII VI V"), self.named("A3", "m", "G4", "", "F4", "", "E4", "")
        )
        # A "b" lowers the minor scale's own flat seventh again.
        self.assertEqual(mt.progression("A3", "minor", "bVII")[0], mt.chord("F#4"))
        self.assertEqual(mt.progression("C3", "major", "bVII")[0], mt.chord("A#3"))

    def named(self, *pairs: str) -> list[list[int]]:
        return [mt.chord(pairs[i], pairs[i + 1]) for i in range(0, len(pairs), 2)]

    def test_minor_key_triads(self) -> None:
        shapes = {(0, 4, 7): "", (0, 3, 7): "m", (0, 3, 6): "dim"}
        spelled = []
        for degree in range(1, 8):
            notes = mt.diatonic_chord("A3", "minor", degree)
            spelled.append(mt.note_name(notes[0])[:-1] + shapes[(0, notes[1] - notes[0], notes[2] - notes[0])])
        self.assertEqual(spelled, ["Am", "Bdim", "C", "Dm", "Em", "F", "G"])

    def test_suffixes(self) -> None:
        self.assertEqual(mt.chord_for_numeral("C3", "major", "V7"), mt.chord("G3", "7"))
        self.assertEqual(mt.chord_for_numeral("C3", "major", "vii°"), mt.chord("B3", "dim"))
        self.assertEqual(mt.chord_for_numeral("C3", "major", "Imaj7"), mt.chord("C3", "maj7"))
        self.assertEqual(mt.chord_for_numeral("C3", "major", "ii7"), mt.chord("D3", "m7"))
        self.assertEqual(mt.chord_for_numeral("C3", "major", "III+"), mt.chord("E3", "aug"))
        self.assertEqual(
            mt.chord_for_numeral("C3", "major", "vii°7"), [59, 62, 65, 68]
        )  # B D F Ab: a diminished seventh

    def test_every_chord_quality_is_pinned(self) -> None:
        expected = {
            "": (0, 4, 7), "m": (0, 3, 7), "dim": (0, 3, 6), "aug": (0, 4, 8),
            "sus2": (0, 2, 7), "sus4": (0, 5, 7), "5": (0, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9),
            "7": (0, 4, 7, 10), "maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "m7b5": (0, 3, 6, 10),
            "dim7": (0, 3, 6, 9), "mMaj7": (0, 3, 7, 11), "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14),
            "9": (0, 4, 7, 10, 14), "maj9": (0, 4, 7, 11, 14), "m9": (0, 3, 7, 10, 14),
        }  # fmt: skip
        self.assertEqual(set(expected), set(mt.CHORD_QUALITIES))
        for quality, steps in expected.items():
            self.assertEqual(mt.chord("C4", quality), [60 + s for s in steps], msg=quality)

    def test_bad_numeral(self) -> None:
        for bad in ("VIII", "x", "Ixyz"):
            with self.assertRaises(ValueError, msg=bad):
                mt.chord_for_numeral("C3", "major", bad)
        with self.assertRaises(ValueError):
            mt.progression("C3", "blues", "I")

    def test_voice_lead_keeps_pitch_classes_and_moves_little(self) -> None:
        chords = mt.progression("C3", "major", "I V vi IV")
        voiced = mt.voice_lead(chords)
        for original, led in zip(chords, voiced, strict=True):
            self.assertEqual({n % 12 for n in original}, {n % 12 for n in led})
        movement = sum(abs(a - b) for x, y in itertools.pairwise(voiced) for a, b in zip(x, y, strict=True))
        plain = sum(abs(a - b) for x, y in itertools.pairwise(chords) for a, b in zip(x, y, strict=True))
        self.assertLess(movement, plain)
        self.assertEqual(mt.voice_lead([]), [])


class PatternTests(unittest.TestCase):
    def test_notes_rests_and_holds(self) -> None:
        events = mt.parse_pattern("C4 - . E4 | G4", step_seconds=0.5)
        self.assertEqual(
            [(e.at, e.duration, e.midi) for e in events],
            [(0.0, 1.0, 60), (1.5, 0.5, 64), (2.0, 0.5, 67)],
        )

    def test_holds_are_valid_at_every_tempo(self) -> None:
        """A hold is judged in whole steps, so no tempo makes a legal pattern fail (float sums did)."""
        for bpm in range(20, 241):
            for steps_per_beat in range(1, 9):
                step = mt.beats_to_seconds(1.0, float(bpm)) / steps_per_beat
                events = mt.parse_pattern("C4 - - - - - - - E4 - - . G4 - -", step_seconds=step)
                self.assertEqual([e.midi for e in events], [60, 64, 67], msg=f"{bpm} bpm, {steps_per_beat}/beat")
                self.assertAlmostEqual(events[0].duration, 8 * step)
                self.assertAlmostEqual(events[2].at, 12 * step)

    def test_hold_after_a_rest_still_fails_at_an_awkward_tempo(self) -> None:
        with self.assertRaises(ValueError):
            mt.parse_pattern("C4 . -", step_seconds=60.0 / 43)

    def test_repeat(self) -> None:
        events = mt.parse_pattern("C4 x3", step_seconds=1.0)
        self.assertEqual([e.at for e in events], [0.0, 1.0, 2.0])

    def test_hold_after_rest_is_an_error(self) -> None:
        for bad in ("-", "C4 . -", "x2", "C4 H5", "C4 q"):
            with self.assertRaises(ValueError, msg=bad):
                mt.parse_pattern(bad, step_seconds=1.0)
        with self.assertRaises(ValueError):
            mt.parse_pattern("C4", step_seconds=0)

    def test_arpeggio_orders(self) -> None:
        notes = [60, 64, 67]
        self.assertEqual([e.midi for e in mt.arpeggiate(notes, start=0, step_seconds=1, steps=4)], [60, 64, 67, 60])
        self.assertEqual(
            [e.midi for e in mt.arpeggiate(notes, start=0, step_seconds=1, steps=3, order="down")], [67, 64, 60]
        )
        self.assertEqual(
            [e.midi for e in mt.arpeggiate(notes, start=0, step_seconds=1, steps=4, order="updown")], [60, 64, 67, 64]
        )
        self.assertEqual(
            [e.midi for e in mt.arpeggiate(notes, start=2, step_seconds=1, steps=4, order="alberti")], [60, 67, 64, 67]
        )
        self.assertEqual(mt.arpeggiate(notes, start=2, step_seconds=1, steps=1)[0].at, 2.0)
        with self.assertRaises(ValueError):
            mt.arpeggiate(notes, start=0, step_seconds=1, steps=1, order="sideways")
        with self.assertRaises(ValueError):
            mt.arpeggiate([60, 64], start=0, step_seconds=1, steps=1, order="alberti")

    def test_timing_and_loop(self) -> None:
        self.assertEqual(mt.beats_to_seconds(4, 120), 2.0)
        with self.assertRaises(ValueError):
            mt.beats_to_seconds(1, 0)
        phrase = mt.parse_pattern("C4 E4", step_seconds=1.0)
        looped = mt.loop_events(phrase, 4.0, 3)
        self.assertEqual([e.at for e in looped], [0.0, 1.0, 4.0, 5.0, 8.0, 9.0])
        with self.assertRaises(ValueError):
            mt.loop_events(phrase, 0.0, 1)

    def test_score_events_shape(self) -> None:
        events = mt.parse_pattern("A3", step_seconds=0.5)
        self.assertEqual(
            mt.to_score_events(events, texture="pluck", gain=0.5, offset=1.0),
            [{"at": 1.0, "duration": 0.5, "frequency": 220.0, "gain": 0.5, "texture": "pluck"}],
        )


class RenderTests(unittest.TestCase):
    def test_a_progression_renders_through_the_trailer_synthesizer(self) -> None:
        """The events a score is authored as are the ones the trailer's renderer plays, end to end."""
        step = mt.beats_to_seconds(1.0, 120.0)
        chords = mt.voice_lead(mt.progression("A3", "minor", "i VI III VII"))
        events: list[mt.NoteEvent] = []
        for index, notes in enumerate(chords):
            for note in notes:
                events.append(mt.NoteEvent(index * 2 * step, 2 * step, note, 1.0))
        total = 8 * step
        scored = mt.to_score_events(events, texture="pluck", gain=0.1)
        resolved = TOOLS / "__music_theory_render_test__.json"
        try:
            resolved.write_text(json.dumps({"total_seconds": total, "options": [{"id": "x", "events": scored}]}))
            seconds, loaded = synthesize_score.load_option(resolved, "x")
        finally:
            resolved.unlink(missing_ok=True)
        signal = synthesize_score.synthesize(seconds, loaded)
        self.assertEqual(len(loaded), 12)
        self.assertEqual(len(signal), round(total * synthesize_score.SAMPLE_RATE))
        self.assertGreater(max(abs(sample) for sample in signal), 0.01)


class CommandTests(unittest.TestCase):
    def lines(self, *argv: str) -> list[str]:
        return mt.run(mt.parse_args(argv))

    def test_commands(self) -> None:
        self.assertIn("A3(220.00Hz)", self.lines("scale", "A3", "dorian")[0])
        self.assertTrue(self.lines("chord", "Am7", "--inversion", "1")[0].startswith("C4"))
        self.assertEqual(len(self.lines("progression", "C3", "major", "I V", "--voice-lead")), 2)
        self.assertEqual(len(self.lines("pattern", "C4 - E4", "--bpm", "120", "--steps-per-beat", "1")), 2)

    def test_a_long_hold_at_43_bpm_prints(self) -> None:
        lines = self.lines("pattern", "C4 - - - - - - -", "--bpm", "43", "--steps-per-beat", "1")
        self.assertEqual(len(lines), 1)

    def test_non_positive_numbers_are_rejected_with_usage(self) -> None:
        for argv in (
            ["pattern", "C4", "--steps-per-beat", "0"],
            ["pattern", "C4", "--steps-per-beat", "-2"],
            ["pattern", "C4", "--bpm", "0"],
            ["pattern", "C4", "--bpm", "-90"],
            ["pattern", "C4", "--bpm", "nan"],
            ["scale", "A3", "major", "--octaves", "0"],
        ):
            err = io.StringIO()
            with contextlib.redirect_stderr(err), self.assertRaises(SystemExit) as raised:
                mt.main(argv)
            self.assertEqual(raised.exception.code, 2, msg=" ".join(argv))
            self.assertIn("usage:", err.getvalue())

    def test_main_reports_a_bad_name(self) -> None:
        self.assertEqual(mt.main(["chord", "Hm"]), 2)
        self.assertEqual(mt.main(["scale", "A3", "major"]), 0)


if __name__ == "__main__":
    unittest.main()
