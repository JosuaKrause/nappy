#!/usr/bin/env python3
"""Unit tests for `tools/check_lattice_readers.py`, each against a small tree of `.gd` files in a temp folder."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_lattice_readers

TUNING = (
    "extends Node\n\nconst BLOCK_SIZE := 8\nconst SIDEWALK_WIDTH := 2\n"
    "const ROAD_TILES_ACROSS := 2\nconst ROAD_TILES_UP := 2\n"
    "const SIDEWALK_PX_ACROSS := 64\nconst ROAD_PX_ACROSS := 64\n"
    "const SIDEWALK_PX_UP := 64\nconst ROAD_PX_UP := 64\n"
)
LATTICE = (
    "class_name StreetLattice\nextends RefCounted\n\nstatic func of_the_game() -> StreetLattice:\n"
    "\treturn StreetLattice.new(Tuning.BLOCK_SIZE, Tuning.SIDEWALK_WIDTH, Tuning.ROAD_TILES_ACROSS,\n"
    "\t\t\tTuning.ROAD_TILES_UP, Tuning.SIDEWALK_PX_ACROSS, Tuning.ROAD_PX_ACROSS,\n"
    "\t\t\tTuning.SIDEWALK_PX_UP, Tuning.ROAD_PX_UP)\n"
)


def hits(files: dict[str, str] | None = None) -> list[str]:
    """The check's findings on a tree of the two real files and `files`, by path, written to a temp folder."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        tree = {check_lattice_readers.TUNING: TUNING, check_lattice_readers.LATTICE: LATTICE}
        tree.update(files or {})
        for name, text in tree.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return check_lattice_readers.scan(root)


def reader(line: str) -> str:
    return f"extends RefCounted\n\nfunc _ask() -> void:\n\t{line}\n"


class CheckLatticeReadersTests(unittest.TestCase):
    def test_the_lattice_and_the_declarations_pass(self) -> None:
        self.assertEqual(hits(), [])

    def test_each_number_read_elsewhere_fails(self) -> None:
        for name in check_lattice_readers.NAMES:
            with self.subTest(name=name):
                found = hits({"src/crowd/crowd.gd": reader(f"var tiles := Tuning.{name} * 2")})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/crowd/crowd.gd:4:", found[0])
                self.assertIn(name, found[0])

    def test_the_games_lattice_made_under_src_outside_the_root_fails(self) -> None:
        line = reader("var lattice := StreetLattice.of_the_game()")
        found = hits({"src/crowd/crowd.gd": line})
        self.assertEqual(len(found), 1, found)
        self.assertIn("src/crowd/crowd.gd:4:", found[0])
        self.assertIn("of_the_game", found[0])

    def test_the_composition_root_a_suite_and_a_tool_may_make_it(self) -> None:
        line = reader("var lattice := StreetLattice.of_the_game()")
        files = {check_lattice_readers.COMPOSITION_ROOT: line, "tests/lattices.gd": line, "tools/table.gd": line}
        self.assertEqual(hits(files), [])

    def test_a_test_and_a_tool_are_read_too(self) -> None:
        line = reader("var tiles := Tuning.BLOCK_SIZE")
        self.assertEqual(len(hits({"tests/probes/probe.gd": line, "tools/table.gd": line})), 2)

    def test_the_constant_read_inside_tuning_fails(self) -> None:
        for line in (
            "const HALF := BLOCK_SIZE / 2",
            "const ROAD_TILES_UP := SIDEWALK_WIDTH",
            "const ROAD_PX_UP := SIDEWALK_PX_UP",
        ):
            with self.subTest(line=line):
                found = hits({check_lattice_readers.TUNING: TUNING + line + "\n"})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/autoload/tuning.gd:11:", found[0])

    def test_a_name_of_the_same_words_elsewhere_passes(self) -> None:
        line = reader("var tiles := BLOCK_SIZE + Tuning.BLOCK_SIZE_OF_THE_PARK + Other.SIDEWALK_WIDTH")
        self.assertEqual(hits({"src/ui/hud.gd": line}), [])

    def test_comments_and_strings_are_not_read(self) -> None:
        line = reader('print("Tuning.BLOCK_SIZE")  # Tuning.SIDEWALK_WIDTH is the lattice\'s')
        self.assertEqual(hits({"src/ui/hud.gd": line}), [])

    def test_a_number_the_lattice_no_longer_reads_fails(self) -> None:
        found = hits({check_lattice_readers.LATTICE: LATTICE.replace("Tuning.ROAD_TILES_UP", "2")})
        self.assertEqual(len(found), 1, found)
        self.assertIn("no longer reads Tuning.ROAD_TILES_UP", found[0])

    def test_a_checkout_with_no_lattice_passes(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            self.assertEqual(check_lattice_readers.scan(Path(raw)), [])

    def test_the_real_tree_passes(self) -> None:
        self.assertEqual(check_lattice_readers.scan(check_lattice_readers.ROOT), [])


if __name__ == "__main__":
    unittest.main()
