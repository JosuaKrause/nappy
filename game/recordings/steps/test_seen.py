#!/usr/bin/env python3
"""What `seen.py`, beside this file, leaves out of two recorded walks, on made-up lines of `drawn`.

    uv run python game/recordings/steps/test_seen.py

The tool stands between a person and the difference a player would see, so what it passes over is held
here: it is the named part of a line, never the line that says it.
"""

from __future__ import annotations

import importlib.util
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().with_name("seen.py")

spec = importlib.util.spec_from_file_location("seen", TOOL)
assert spec and spec.loader
seen = importlib.util.module_from_spec(spec)
spec.loader.exec_module(seen)


def line(name: str, layer: int, across: float, down: float = 40.0, tint: int = 0xFFFFFFFF) -> tuple[object, ...]:
    """One thing of `drawn`: its picture or words, no part of a sheet, its layer, its place and size, unturned."""
    return (name, 0.0, 0.0, 0.0, 0.0, layer, across, down, 0.0, 16.0, 0.0, 0, -1, tint)


def differences(old: tuple[object, ...], new: tuple[object, ...]) -> int:
    """How many lines one game has alone, the camera in the middle of nothing."""
    steps = [{"camera": [(0.0, 0.0)], "drawn": [thing]} for thing in (old, new)]
    missing, extra = seen.differs(*(seen.seen(step) for step in steps))
    return len(missing) + len(extra)


def picture(name: str, layer: int, box: tuple[float, float, float, float]) -> tuple[object, ...]:
    return (name, 0.0, 0.0, 0.0, 0.0, layer, *box, 0.0, 0, -1, 0xFFFFFFFF)


def all_differences(old: list[tuple[object, ...]], new: list[tuple[object, ...]]) -> list[str]:
    steps = [{"camera": [(0.0, 0.0)], "drawn": things} for things in (old, new)]
    missing, extra = seen.differs(*(seen.seen(step) for step in steps))
    return [str(thing[0]) for thing in missing + extra]


OLD_THOUGHT = [
    picture("ui/thought_bubble", seen.OVER_HER, (10.0, 10.0, 66.0, 46.0)),
    picture("props/tree_a", seen.OVER_HER, (20.0, 20.0, 17.0, 20.0)),
]
NEW_THOUGHT = [
    picture("ui/thought_dot", seen.OVER_HER, (40.0, 60.0, 12.0, 12.0)),
    picture("ui/thought_park", seen.OVER_HER, (12.0, 5.0, 44.0, 44.0)),
]


class TheSigns(unittest.TestCase):
    def test_of_a_thought_are_one_thing_that_is_up_or_not(self) -> None:
        self.assertEqual(all_differences(OLD_THOUGHT, NEW_THOUGHT), [])
        self.assertEqual(all_differences(OLD_THOUGHT, []), ["a thought"])
        self.assertEqual(all_differences([], NEW_THOUGHT), ["a thought"])

    def test_take_in_nothing_that_lies_beside_a_thought(self) -> None:
        asleep = picture("props/baby_zzz", seen.OVER_HER, (100.0, 100.0, 32.0, 28.0))
        self.assertEqual(all_differences([*OLD_THOUGHT, asleep], NEW_THOUGHT), ["props/baby_zzz"])

    def test_of_a_badge_are_one_thing_at_its_place(self) -> None:
        old = [
            picture("illustrated/robber/lunge_east", seen.SCREEN, (24.0, 99.0, 32.0, 34.0)),
            picture("16 m", seen.SCREEN, (0.0, 157.0, 0.0, 14.0)),
        ]
        new = [
            picture("ui/edge_robber", seen.SCREEN, (21.0, 97.0, 38.0, 38.0)),
            picture("ui/edge_sign_solid", seen.SCREEN, (20.0, 146.0, 38.0, 35.0)),
        ]
        self.assertEqual(all_differences(old, new), [])
        self.assertEqual(all_differences(old, []), ["a badge with a sign"])
        elsewhere = [picture("ui/edge_robber", seen.SCREEN, (21.0, 197.0, 38.0, 38.0))]
        self.assertEqual(len(all_differences(old, elsewhere)), 2)

    def test_of_the_dogs_badge_are_one_thing_too_and_the_dog_itself_is_none(self) -> None:
        old = [picture("illustrated/charging-dog/badge", seen.SCREEN, (24.0, 99.0, 32.0, 34.0))]
        new = [picture("ui/edge_dog", seen.SCREEN, (21.0, 97.0, 38.0, 38.0))]
        self.assertEqual(all_differences(old, new), [])
        dog = picture("illustrated/charging-dog/sprint_north_1", seen.STANDING, (24.0, 99.0, 32.0, 34.0))
        self.assertEqual(all_differences([*old, dog], new), ["illustrated/charging-dog/sprint_north_1"])

    def test_leave_the_distance_under_the_arrow_home(self) -> None:
        arrow = picture("16 m", seen.SCREEN, (0.0, 157.0, 0.0, 12.0))
        self.assertEqual(all_differences([arrow], []), ["16 m"])


class ANumber(unittest.TestCase):
    def test_begins_wherever_its_box_does(self) -> None:
        for words in ("11", " 240 m", "home"):
            self.assertEqual(differences(line(words, seen.SCREEN, 90.0), line(words, seen.SCREEN, 90.5)), 0, words)
            self.assertEqual(differences(line(words, seen.SCREEN, 90.0), line(words, seen.SCREEN, 140.0)), 0, words)

    def test_says_what_it_says(self) -> None:
        for old, new in (("11", "5"), ("240 m", "139 m")):
            self.assertEqual(differences(line(old, seen.SCREEN, 90.0), line(new, seen.SCREEN, 90.0)), 2, old)

    def test_stands_at_its_height_in_its_color(self) -> None:
        meter = line("11", seen.SCREEN, 90.0)
        self.assertEqual(differences(meter, line("11", seen.SCREEN, 90.0, down=60.0)), 2)
        self.assertEqual(differences(meter, line("11", seen.SCREEN, 90.0, tint=0xFF0000FF)), 2)


class AnOutline(unittest.TestCase):
    def test_of_the_shade_among_what_stands_is_left_out(self) -> None:
        shade = line("outline", seen.STANDING, 10.0, tint=seen.SHADE)
        self.assertEqual(differences(shade, line("outline", seen.STANDING, 30.0, tint=seen.SHADE)), 0)

    def test_of_another_color_is_compared(self) -> None:
        flash = line("outline", seen.STANDING, 10.0, tint=0xFF33CCFF)
        self.assertEqual(differences(flash, line("outline", seen.STANDING, 30.0, tint=0xFF33CCFF)), 2)


if __name__ == "__main__":
    unittest.main()
