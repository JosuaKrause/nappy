#!/usr/bin/env python3
"""Tests for tools/suites_table.py, each on a small checkout made for the case."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

import suites_table as st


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

    def check(self) -> list[str]:
        return st.check(self.root)

    def judge(self) -> None:
        self.assertEqual(st.apply(self.root, "test_baby_wakes.gd|her|-|carried over|The baby wakes."), [])

    def test_fill_counts_and_guesses(self) -> None:
        (row,) = self.fill()
        self.assertEqual((row.lines, row.checks, row.part, row.becomes), (3, 2, "her", "carried over"))
        self.assertFalse(row.judged())

    def test_fill_keeps_a_judged_row_and_recounts_it(self) -> None:
        self.fill()
        self.assertEqual(st.apply(self.root, "test_baby_wakes.gd|rows|her|gone|About the engine.\n"), [])
        self.write("tests/test_baby_wakes.gd", "func run(t):\n\tt.check(true, 'x')\n")
        (row,) = self.fill()
        self.assertEqual((row.part, row.also, row.becomes, row.why), ("rows", "her", "gone", "About the engine."))
        self.assertEqual((row.lines, row.checks), (2, 1))

    def test_a_suite_without_a_row_and_a_row_without_a_suite_fail(self) -> None:
        self.fill()
        self.judge()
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

    def test_parts_that_are_one_crate_go_by_its_name(self) -> None:
        (self.root / "game" / "crates" / "walkers").mkdir()
        self.fill()
        self.assertEqual(st.apply(self.root, "test_baby_wakes.gd|crowd|her|carried over|The baby wakes."), [])
        self.assertEqual(
            st.apply(self.root, "test_baby_wakes.gd|walkers|-|carried over|The baby wakes."),
            ["line 1: test_baby_wakes.gd: unknown part 'walkers'"],
        )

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
        self.fill()
        self.judge()
        (row,) = st.read_table(self.root)[0]
        st.write_table(self.root, [row, row])
        self.assertEqual(self.check(), ["test_baby_wakes.gd: more than one row"])

    def test_a_row_not_judged_fails(self) -> None:
        self.fill()
        self.assertEqual(self.check(), ["test_baby_wakes.gd: not judged yet"])
        self.judge()
        self.assertEqual(self.check(), [])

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

    def doubtful(self, opening: str, body: str = "\tpass\n") -> list[str]:
        self.write("src/world/way.gd", "class_name Navigator\n")
        self.write("src/city/city_map.gd", "class_name CityMap\n")
        for part in ("finding-the-way", "facts"):
            (self.root / "game" / "crates" / part).mkdir(parents=True, exist_ok=True)
        self.write("tests/test_baby_wakes.gd", f"{opening}\nfunc run(t):\n{body}")
        self.fill()
        self.judge()
        return self.check()

    def reason(self, part: str) -> None:
        self.write("game/suites-not-owed.tsv", f"suite\tpart\twhy\ntest_baby_wakes.gd\t{part}\tOnly stood.\n")

    def test_a_part_that_owns_a_script_the_opening_names_is_doubtful(self) -> None:
        self.assertEqual(
            self.doubtful("## Asks `Navigator`."),
            [
                "test_baby_wakes.gd: doubtful: names neither as part nor as also 'finding-the-way', "
                "which owns Navigator x0"
            ],
        )

    def test_a_script_called_often_or_preloaded_is_doubtful(self) -> None:
        often = "\tNavigator.a()\n" * st.USED_OFTEN
        self.assertEqual(len(self.doubtful("## The baby.", often)), 1)
        preload = '\tvar way = preload("res://src/world/way.gd")\n'
        self.assertEqual(len(self.doubtful("## The baby.", preload)), 1)
        self.assertEqual(self.doubtful("## The baby.", "\tNavigator.a()\n"), [])

    def test_a_script_named_in_a_text_is_no_preload(self) -> None:
        self.assertEqual(self.doubtful("## The baby.", '\tvar allowed = "res://src/world/way.gd"\n'), [])

    def test_a_contracts_script_is_never_doubtful(self) -> None:
        self.assertEqual(self.doubtful("## Stands on a `CityMap`."), [])

    def test_a_reason_or_the_part_in_the_row_answers_a_doubt(self) -> None:
        self.doubtful("## Asks `Navigator`.")
        self.reason("finding-the-way")
        self.assertEqual(self.check(), [])
        st.apply(self.root, "test_baby_wakes.gd|her|finding-the-way|carried over|The baby wakes.")
        self.assertEqual(
            self.check(),
            ["test_baby_wakes.gd: a reason why 'finding-the-way' owes nothing, which nothing asks for"],
        )

    def test_a_script_that_many_suites_name_is_left_out(self) -> None:
        self.write("src/world/way.gd", "class_name Navigator\n")
        for number in range(st.NAMED_BY_MANY + 1):
            self.write(f"tests/test_many_{number}.gd", "## Asks `Navigator`.\nfunc run(t):\n\tpass\n")
        self.assertEqual(st.open_doubts(self.root, self.fill()), [])

    def test_the_checked_in_table_passes(self) -> None:
        self.assertEqual(st.check(st.ROOT), [])


if __name__ == "__main__":
    unittest.main()
