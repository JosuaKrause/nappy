#!/usr/bin/env python3
"""Unit tests for `tools/check_lattice_readers.py`, each against a small tree of `.gd` files in a temp folder."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_lattice_readers

TUNING = "extends Node\n\n" + "".join(f"const {name} := 2\n" for name in check_lattice_readers.NAMES)
SIZES = (
    "class_name CitySizes\nextends RefCounted\n\nstatic func of_the_game() -> CitySizes:\n\treturn CitySizes.new([\n"
    + "".join(f"\t\t\tTuning.{name},\n" for name in check_lattice_readers.NAMES)
    + "\t\t\t])\n"
)


def hits(files: dict[str, str] | None = None) -> list[str]:
    """The check's findings on a tree of the two real files and `files`, by path, written to a temp folder."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        tree = {check_lattice_readers.TUNING: TUNING, check_lattice_readers.SIZES: SIZES}
        tree.update(files or {})
        for name, text in tree.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return check_lattice_readers.scan(root)


def reader(line: str) -> str:
    return f"extends RefCounted\n\nfunc _ask() -> void:\n\t{line}\n"


class CheckLatticeReadersTests(unittest.TestCase):
    def test_the_sizes_and_the_declarations_pass(self) -> None:
        self.assertEqual(hits(), [])

    def test_each_number_read_elsewhere_fails(self) -> None:
        for name in check_lattice_readers.NAMES:
            with self.subTest(name=name):
                found = hits({"src/crowd/crowd.gd": reader(f"var tiles := Tuning.{name} * 2")})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/crowd/crowd.gd:4:", found[0])
                self.assertIn(name, found[0])

    def test_a_lattice_or_the_games_sizes_made_under_src_by_anybody_else_fail(self) -> None:
        for call in (
            "StreetLattice.new(sizes)",
            "CitySizes.of_the_game()",
            "CitySizes.read({})",
            "CitySizes.new(block, tile, up, across, 2, 1, 16)",
        ):
            with self.subTest(call=call):
                found = hits({"src/crowd/crowd.gd": reader(f"var made := {call}")})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/crowd/crowd.gd:4:", found[0])
                self.assertIn(call.split("(")[0], found[0])

    def test_their_makers_a_suite_and_a_tool_may_make_them(self) -> None:
        lattice = reader("var lattice := StreetLattice.new(sizes)")
        sizes = reader("var sizes := CitySizes.read({}) if asked else CitySizes.of_the_game()")
        files = {
            check_lattice_readers.COMPOSITION_ROOT: lattice,
            check_lattice_readers.RUN_CONFIG: sizes,
            "tests/lattices.gd": lattice,
            "tests/sizes.gd": reader("var sizes := CitySizes.new(block, tile, up, across, 2, 1, 16)"),
            "tools/table.gd": sizes,
        }
        self.assertEqual(hits(files), [])

    def test_a_test_and_a_tool_are_read_too(self) -> None:
        line = reader("var tiles := Tuning.BLOCK_TILES_WIDE")
        self.assertEqual(len(hits({"tests/probes/probe.gd": line, "tools/table.gd": line})), 2)

    def test_the_constant_read_inside_tuning_fails(self) -> None:
        for line in (
            "const HALF := BLOCK_TILES_WIDE / 2",
            "const ROAD_TILES_UP := SIDEWALK_WIDTH",
            "const ROAD_PX_UP := SIDEWALK_PX_UP",
        ):
            with self.subTest(line=line):
                found = hits({check_lattice_readers.TUNING: TUNING + line + "\n"})
                self.assertEqual(len(found), 1, found)
                self.assertIn(f"src/autoload/tuning.gd:{len(check_lattice_readers.NAMES) + 3}:", found[0])

    def test_a_name_of_the_same_words_elsewhere_passes(self) -> None:
        line = reader("var tiles := BLOCK_TILES_WIDE + Tuning.BLOCK_TILES_WIDE_OF_THE_PARK + Other.SIDEWALK_WIDTH")
        self.assertEqual(hits({"src/ui/hud.gd": line}), [])

    def test_comments_and_strings_are_not_read(self) -> None:
        line = reader('print("Tuning.BLOCK_TILES_WIDE")  # Tuning.SIDEWALK_WIDTH is the lattice\'s')
        self.assertEqual(hits({"src/ui/hud.gd": line}), [])

    def test_a_number_the_lattice_no_longer_reads_fails(self) -> None:
        found = hits({check_lattice_readers.SIZES: SIZES.replace("Tuning.ROAD_TILES_UP", "2")})
        self.assertEqual(len(found), 1, found)
        self.assertIn("no longer reads Tuning.ROAD_TILES_UP", found[0])

    def test_a_checkout_with_no_lattice_passes(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            self.assertEqual(check_lattice_readers.scan(Path(raw)), [])

    def test_the_real_tree_passes(self) -> None:
        self.assertEqual(check_lattice_readers.scan(check_lattice_readers.ROOT), [])


if __name__ == "__main__":
    unittest.main()
