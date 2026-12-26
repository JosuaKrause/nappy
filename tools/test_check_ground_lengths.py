#!/usr/bin/env python3
"""Unit tests for `tools/check_ground_lengths.py`, each against a small tree of `.gd` files in a temp folder."""

from __future__ import annotations

import io
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_ground_lengths


def hits(
    files: dict[str, str],
    seen: dict[tuple[str, str], str] | None = None,
    folders: dict[str, str] | None = None,
    still_to_do: dict[str, str] | None = None,
    ground_files: tuple[str, ...] = check_ground_lengths.GROUND_FILES,
) -> list[str]:
    """The check's findings on a tree of `ground_files` and `files`, with the tables given (empty by default)."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        ground = "class_name Ground\n\nfunc length(way: Vector2) -> float:\n\treturn way.length()\n"
        tree = dict.fromkeys(ground_files, ground)
        for name, text in {**tree, **files}.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        with (
            mock.patch.object(check_ground_lengths, "SEEN", seen or {}),
            mock.patch.object(check_ground_lengths, "SEEN_FOLDERS", folders or {}),
            mock.patch.object(check_ground_lengths, "STILL_TO_DO", still_to_do or {}),
        ):
            return check_ground_lengths.scan(root)


def reader(line: str) -> str:
    return f"extends RefCounted\n\nfunc _ask() -> void:\n\t{line}\n"


class CheckGroundLengthsTests(unittest.TestCase):
    def test_each_way_of_measuring_a_way_by_itself_fails_and_names_its_function(self) -> None:
        for line in (
            "if at.distance_to(her) <= reach:",
            "var near := at.distance_squared_to(her) < 4.0",
            "var way := at.direction_to(her)",
            "var speed := velocity.length()",
            "var speed := (a - b).length_squared()",
        ):
            with self.subTest(line=line):
                found = hits({"src/a.gd": reader(line)})
                self.assertEqual(len(found), 1)
                self.assertTrue(found[0].startswith("src/a.gd:4: "))
                self.assertIn("_ask", found[0])

    def test_the_rules_own_answer_a_comment_and_a_string_pass(self) -> None:
        for line in (
            "var covered := travel.length(velocity)",
            "# at.distance_to(her)",
            'print("at.distance_to(her)")',
        ):
            with self.subTest(line=line):
                self.assertEqual(hits({"src/a.gd": reader(line)}), [])

    def test_the_two_ground_files_are_not_read(self) -> None:
        self.assertEqual(hits({}), [])

    def test_a_listed_line_passes_and_only_where_it_is_listed(self) -> None:
        files = {"src/a.gd": reader("var far := at.distance_to(her)") + "\nfunc _other() -> void:\n\tway.length()\n"}
        self.assertEqual(hits(files, still_to_do={"src/a.gd": "step 4"}), [])
        self.assertEqual(hits(files, folders={"src/": "why"}), [])
        only_one = hits(files, seen={("src/a.gd", "_ask"): "why"})
        self.assertEqual(len(only_one), 1)
        self.assertIn("_other", only_one[0])

    def test_an_entry_that_holds_no_line_fails(self) -> None:
        files = {"src/a.gd": reader("pass")}
        for found, table in (
            (hits(files, still_to_do={"src/a.gd": "step 4"}), "STILL_TO_DO"),
            (hits(files, seen={("src/a.gd", "_ask"): "why"}), "SEEN"),
            (hits(files, folders={"src/ui/": "why"}), "SEEN_FOLDERS"),
        ):
            self.assertEqual(len(found), 1)
            self.assertIn(f"take it out of {table} ", found[0])

    def test_a_file_that_waits_and_is_sorted_as_well_fails(self) -> None:
        files = {"src/dev/a.gd": reader("way.length()")}
        waits = {"src/dev/a.gd": "step 4"}
        for found, table in (
            (hits(files, still_to_do=waits, seen={("src/dev/a.gd", "_ask"): "why"}), "SEEN"),
            (hits(files, still_to_do=waits, folders={"src/dev/": "why"}), "SEEN_FOLDERS"),
        ):
            self.assertEqual([line for line in found if f"stands in {table} too" in line], found[:1])

    def test_every_file_still_to_do_fails_once_it_is_taken_off_the_list_as_it_is(self) -> None:
        with mock.patch.object(check_ground_lengths, "STILL_TO_DO", {}):
            found = check_ground_lengths.scan(check_ground_lengths.ROOT)
        lost = [name for name in check_ground_lengths.STILL_TO_DO if not any(f.startswith(f"{name}:") for f in found)]
        self.assertEqual(lost, [])

    def test_a_ground_file_renamed_or_gone_fails_even_with_nothing_left_to_do(self) -> None:
        rule, shares = check_ground_lengths.GROUND_FILES
        for missing, there in ((rule, shares), (shares, rule)):
            for files in ({}, {"src/a.gd": reader("pass")}, {"src/model/renamed.gd": reader("pass")}):
                with self.subTest(missing=missing, files=sorted(files)):
                    found = hits(files, ground_files=(there,))
                    self.assertEqual(len(found), 1)
                    self.assertTrue(found[0].startswith(f"{missing}: not there"))

    def test_with_the_ground_files_gone_the_lengths_are_still_read(self) -> None:
        found = hits({"src/a.gd": reader("way.length()")}, ground_files=())
        self.assertEqual(len(found), 3)
        self.assertTrue(found[2].startswith("src/a.gd:4: "))

    def test_a_checkout_with_no_script_has_no_length_to_ask_about(self) -> None:
        self.assertEqual(hits({"README.md": "# Fixture\n"}, ground_files=()), [])

    def test_the_run_prints_each_failure_and_exits_by_it(self) -> None:
        out, err = io.StringIO(), io.StringIO()
        with (
            mock.patch.object(check_ground_lengths, "scan", return_value=["src/a.gd:4: x"]),
            redirect_stdout(out),
            redirect_stderr(err),
        ):
            self.assertEqual(check_ground_lengths.main([]), 1)
        self.assertEqual(out.getvalue(), "src/a.gd:4: x\n")
        self.assertIn("1 failure(s)", err.getvalue())
        with mock.patch.object(check_ground_lengths, "scan", return_value=[]):
            self.assertEqual(check_ground_lengths.main([]), 0)


if __name__ == "__main__":
    unittest.main()
