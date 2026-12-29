#!/usr/bin/env python3
"""What `seen.py`, beside this file, leaves out of two recorded walks, on made-up lines of `drawn`.

    uv run python game/recordings/steps/test_seen.py

The tool stands between a person and the difference a player would see, so what it passes over is held
here: it is the named part of a line, never the line that says it.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import re
import sys
import unittest
from pathlib import Path
from types import ModuleType
from unittest import mock

TOOL = Path(__file__).resolve().with_name("seen.py")
# Where the new game declares the pictograms a row can name for its badge.
PICTOGRAMS = TOOL.parents[2] / "crates" / "rows" / "src" / "pictogram.rs"


def module(name: str, path: Path) -> ModuleType:
    spec = importlib.util.spec_from_file_location(name, path)
    assert spec and spec.loader
    loaded = importlib.util.module_from_spec(spec)
    sys.modules[name] = loaded
    spec.loader.exec_module(loaded)
    return loaded


seen = module("seen", TOOL)
# The whole days, whose differs.tsv says by patterns over the names what may differ.
days = module("days", TOOL.parents[1] / "whole-days" / "days.py")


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


def unexplained(day: str, old: list[tuple[object, ...]], new: list[tuple[object, ...]], steps: int) -> list[str]:
    """What differs of two made-up walks, the same in each of their steps, that no line of differs.tsv has for the
    walk `day`: seen.py's own report, read and matched as days.py does."""
    walks = [{step: {"camera": [(0.0, 0.0)], "drawn": drawn} for step in range(1, steps + 1)} for drawn in (old, new)]
    report = io.StringIO()
    with (
        mock.patch.object(seen, "read", side_effect=walks),
        mock.patch.object(sys, "argv", ["seen.py", "old", "new"]),
        contextlib.redirect_stdout(report),
    ):
        seen.main()
    lines = days.known()
    return [
        name
        for name, group in days.drawn_of(report.getvalue()).items()
        if group.differ and not any(line.is_of(day, name, group) for line in lines)
    ]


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
        self.assertEqual(all_differences(OLD_THOUGHT, []), ["thought"])
        self.assertEqual(all_differences([], NEW_THOUGHT), ["thought"])

    def test_of_a_thought_have_a_name_that_no_line_for_words_takes(self) -> None:
        self.assertNotIn(" ", seen.A_THOUGHT[0])

    def test_take_in_nothing_that_lies_beside_a_thought(self) -> None:
        asleep = picture("props/baby_zzz", seen.OVER_HER, (100.0, 100.0, 32.0, 28.0))
        self.assertEqual(all_differences([*OLD_THOUGHT, asleep], NEW_THOUGHT), ["props/baby_zzz"])

    def test_leave_the_distance_under_the_arrow_home(self) -> None:
        arrow = picture("16 m", seen.SCREEN, (0.0, 157.0, 0.0, 12.0))
        self.assertEqual(all_differences([arrow], []), ["16 m"])


def badge(name: str, down: float = 97.0) -> tuple[object, ...]:
    """A picture in a badge: its middle is the badge's, whatever its size."""
    return picture(name, seen.SCREEN, (21.0, down, 38.0, 38.0))


# A picture the old game draws in a badge for each thing that comes, with the wheels of a vehicle that has them apart.
OLD_BADGES = {
    "robber": ["illustrated/robber/lunge_south-east"],
    "fire_truck": ["illustrated/event-vehicles/fire_truck_east", "illustrated/event-vehicles/fire_truck_east_wheels"],
    "dog": ["illustrated/charging-dog/badge"],
    "bicycle": ["events/cyclist"],
    "policeman": ["illustrated/policeman/lunge_east"],
    "soldier": ["illustrated/guard/lunge_north"],
    "army_truck": ["events/army_truck", "events/army_truck_wheels"],
    "van": ["events/unmarked_van", "events/unmarked_van_wheels"],
    "explosion": ["events/explosion"],
}


class ABadge(unittest.TestCase):
    def test_holds_the_same_thing_in_both_games(self) -> None:
        self.assertEqual(sorted(OLD_BADGES), sorted(seen.IN_A_BADGE.values()))
        for coming, names in OLD_BADGES.items():
            old = [badge(name) for name in names]
            new = [badge(f"ui/edge_{coming}"), picture("ui/edge_sign_solid", seen.SCREEN, (20.0, 49.0, 38.0, 35.0))]
            self.assertEqual(all_differences(old, new), [], coming)
            self.assertEqual(all_differences(old, []), [f"badge:{coming}"], coming)
            self.assertEqual(all_differences([], new), [f"badge:{coming}"], coming)

    def test_says_no_distance(self) -> None:
        old = [badge("illustrated/robber/lunge_east"), picture("16 m", seen.SCREEN, (0.0, 157.0, 0.0, 14.0))]
        self.assertEqual(all_differences(old, [badge("ui/edge_robber")]), [])

    def test_stands_where_it_stands_and_says_which_thing_comes(self) -> None:
        old = [badge("events/unmarked_van")]
        self.assertEqual(len(all_differences(old, [badge("ui/edge_van", down=197.0)])), 2)
        self.assertEqual(all_differences(old, [badge("ui/edge_soldier")]), ["badge:van", "badge:soldier"])
        # A pictogram that the table does not know is shown by its name, never passed over.
        self.assertEqual(all_differences(old, [badge("ui/edge_tank")]), ["badge:van", "ui/edge_tank"])

    def test_is_on_the_screen_and_the_thing_itself_is_none(self) -> None:
        for coming, names in OLD_BADGES.items():
            dog = [picture(names[0], seen.STANDING, (24.0, 99.0, 32.0, 34.0))]
            self.assertEqual(all_differences(dog, [badge(f"ui/edge_{coming}")]), [names[0], f"badge:{coming}"])

    def test_that_stands_elsewhere_is_a_difference_the_whole_days_do_not_pass(self) -> None:
        for day in ("4242-day-07", "escape-by-the-tunnel"):
            for coming, names in OLD_BADGES.items():
                old, there = [badge(names[0])], [badge(f"ui/edge_{coming}")]
                self.assertEqual(unexplained(day, old, there, 100), [], coming)
                for by in (5.0, 100.0):
                    elsewhere = [badge(f"ui/edge_{coming}", down=97.0 + by)]
                    self.assertEqual(unexplained(day, old, elsewhere, 100), [f"drawn, both: badge:{coming}"], by)

    def test_has_a_line_for_every_pictogram_the_rows_can_name(self) -> None:
        declared = re.findall(r'"ui/edge_(\w+)"', PICTOGRAMS.read_text())
        self.assertEqual(sorted(declared), sorted(seen.IN_A_BADGE.values()))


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
