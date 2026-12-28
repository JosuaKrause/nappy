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
