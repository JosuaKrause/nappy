#!/usr/bin/env python3
"""Tests for tools/suites_table.py, each on a small checkout made for the case."""

from __future__ import annotations

import datetime
import tempfile
import unittest
from pathlib import Path

import suites_table as st

TODAY = datetime.date(2030, 1, 2)


class SuitesTableTests(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        for part in ("her", "rows", "base"):
            (self.root / "game" / "crates" / part).mkdir(parents=True)
        self.write("src/player/baby.gd", "class_name Baby\n")
        self.write(
            "tests/test_baby_wakes.gd",
            "## The baby wakes.\nfunc run(t):\n\t# a comment\n\n\tt.check(Baby.new(), 'x')\n\tt.close_to(1, 1, 'y')\n",
        )

    def write(self, name: str, text: str) -> None:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def fill(self) -> list[st.Row]:
        rows = st.fill(self.root)[0]
        st.write_table(self.root, rows)
        return rows

    def check(self, passes_until: datetime.date | None = None) -> list[str]:
        return st.check(self.root, TODAY, passes_until)

    def test_fill_counts_and_guesses(self) -> None:
        (row,) = self.fill()
        self.assertEqual((row.lines, row.checks, row.part, row.becomes), (3, 2, "her", "carried over"))
        self.assertFalse(row.judged())
        self.assertEqual(self.check(), [])

    def test_fill_keeps_a_judged_row_and_recounts_it(self) -> None:
        self.fill()
        self.assertEqual(st.apply(self.root, "test_baby_wakes.gd|rows|her|gone|About the engine.\n"), [])
        self.write("tests/test_baby_wakes.gd", "func run(t):\n\tt.check(true, 'x')\n")
        (row,) = self.fill()
        self.assertEqual((row.part, row.also, row.becomes, row.why), ("rows", "her", "gone", "About the engine."))
        self.assertEqual((row.lines, row.checks), (2, 1))

    def test_a_suite_without_a_row_and_a_row_without_a_suite_fail(self) -> None:
        self.fill()
        self.write("tests/test_new.gd", "func run(t):\n\tpass\n")
        (self.root / "tests" / "test_baby_wakes.gd").unlink()
        self.assertEqual(
            self.check(),
            ["test_new.gd: a suite without a row", "test_baby_wakes.gd: a row without a suite"],
        )

    def test_fill_drops_the_row_of_a_suite_that_is_gone(self) -> None:
        self.fill()
        (self.root / "tests" / "test_baby_wakes.gd").unlink()
        self.assertEqual(st.fill(self.root), ([], ["test_baby_wakes.gd"]))

    def test_an_unknown_part_kind_or_an_empty_reason_fails(self) -> None:
        (row,) = self.fill()
        row.part, row.also, row.becomes, row.why = "nowhere", "her,elsewhere", "kept", " "
        st.write_table(self.root, [row])
        self.assertEqual(
            self.check(),
            [
                "test_baby_wakes.gd: unknown part 'nowhere'",
                "test_baby_wakes.gd: unknown part 'elsewhere'",
                "test_baby_wakes.gd: unknown kind 'kept'",
                "test_baby_wakes.gd: empty reason",
            ],
        )

    def test_a_row_given_twice_fails(self) -> None:
        (row,) = self.fill()
        st.write_table(self.root, [row, row])
        self.assertEqual(self.check(), ["test_baby_wakes.gd: more than one row"])

    def test_a_row_not_judged_passes_until_the_date(self) -> None:
        self.fill()
        self.assertEqual(self.check(passes_until=TODAY), [])
        self.assertEqual(len(self.check(passes_until=TODAY - datetime.timedelta(days=1))), 1)

    def test_apply_writes_nothing_when_a_line_is_wrong(self) -> None:
        self.fill()
        before = st.table_path(self.root).read_text(encoding="utf-8")
        problems = st.apply(self.root, "test_baby_wakes.gd|her|-|carried over|Fine.\ntest_no.gd|her|-|gone|No.\n")
        self.assertEqual(problems, ["line 2: no row for test_no.gd"])
        self.assertEqual(st.table_path(self.root).read_text(encoding="utf-8"), before)

    def test_digest_prints_only_the_rows_not_judged(self) -> None:
        self.fill()
        self.assertIn("The baby wakes.", st.digest(self.root, ["her"], 100))
        self.assertEqual(st.digest(self.root, ["rows"], 100), "")
        st.apply(self.root, "test_baby_wakes.gd|her|-|carried over|The baby wakes.")
        self.assertEqual(st.digest(self.root, [], 100), "")

    def test_the_checked_in_table_passes(self) -> None:
        self.assertEqual(st.check(st.ROOT, datetime.date.today(), st.NOT_JUDGED_PASSES_UNTIL), [])


if __name__ == "__main__":
    unittest.main()
