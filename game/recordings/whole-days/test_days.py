#!/usr/bin/env python3
"""How `days.py`, beside this file, says by their row which events of two walks differ, on made-up ones.

    uv run python game/recordings/whole-days/test_days.py

A line of differs.tsv lets the events of one row differ, so what is held here is that a difference of
another row stands under that row's own name and under no other.
"""

from __future__ import annotations

import importlib.util
import struct
import sys
import unittest
from pathlib import Path
from types import ModuleType

TOOL = Path(__file__).resolve().with_name("days.py")


def module(name: str, path: Path) -> ModuleType:
    spec = importlib.util.spec_from_file_location(name, path)
    assert spec and spec.loader
    loaded = importlib.util.module_from_spec(spec)
    sys.modules[name] = loaded
    spec.loader.exec_module(loaded)
    return loaded


days = module("days", TOOL)

DOG, ROBBER, CAT = ("dog", b"d1"), ("robber", b"r1"), ("cat", b"c1")


def walk(steps: list[list[str]]) -> bytes:
    """A walk with a group it does not say and the events whole, each event a row and the number 7."""
    head = b"group\tanswers\tturn:u8\ngroup\tevents\trow:word\tclock:u32\nsteps\t%d\n" % len(steps)
    made = bytearray(b"NWLK" + struct.pack("<II", 1, len(head)) + head)
    numbers: dict[str, int] = {}
    for number, rows in enumerate(steps, 1):
        for row in rows:
            if row not in numbers:
                numbers[row] = len(numbers) + 1
                made += b"W" + struct.pack("<IH", numbers[row], len(row)) + row.encode()
        made += b"S" + struct.pack("<I", number) + b"\x02" + b"\x01" + struct.pack("<I", len(rows))
        made += b"".join(struct.pack("<II", numbers[row], 7) for row in rows)
    return bytes(made + b"E" + struct.pack("<I", len(steps)) + bytes(16))


class EventsByRow(unittest.TestCase):
    def test_each_row_that_differs_stands_alone(self) -> None:
        old = [[DOG, ROBBER, CAT], [DOG, ROBBER, CAT], [ROBBER, CAT]]
        new = [[DOG, ROBBER, CAT], [DOG, ("robber", b"r2"), CAT], [ROBBER, CAT, DOG]]
        found, many = days.events_by_row(old, new)
        self.assertEqual(list(found), ["events: dog", "events: robber"])
        self.assertEqual((found["events: robber"].first, found["events: robber"].differ), (2, 1))
        self.assertEqual((found["events: dog"].first, found["events: dog"].differ), (3, 1))
        self.assertEqual(many, 2)

    def test_a_line_of_one_row_passes_over_no_other(self) -> None:
        found, _ = days.events_by_row([[DOG, ROBBER]], [[("dog", b"d2"), ("robber", b"r2")]])
        of_the_robber = days.Known("a-day", "events: robber", 1, 99, "why")
        passed = [name for name, group in found.items() if of_the_robber.is_of("a-day", name, group)]
        self.assertEqual(passed, ["events: robber"])

    def test_another_order_is_said_as_that(self) -> None:
        found, _ = days.events_by_row([[DOG, ROBBER]], [[ROBBER, DOG]])
        self.assertEqual(list(found), [f"events: {days.ORDER}"])
        # Also behind a row that differs in the same step.
        found, _ = days.events_by_row([[DOG, ROBBER, CAT]], [[ROBBER, DOG]])
        self.assertEqual(list(found), ["events: cat", f"events: {days.ORDER}"])

    def test_the_events_are_read_by_their_rows_without_those_left_out(self) -> None:
        steps = days.events_of(walk([["dog", days.LEFT_OUT[0]], ["robber", "dog"]]))
        self.assertEqual([[row for row, _ in step] for step in steps], [["dog"], ["robber", "dog"]])
        self.assertEqual(steps[0][0], steps[1][1])


if __name__ == "__main__":
    unittest.main()
