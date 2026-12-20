#!/usr/bin/env python3
"""Unit tests for `tools/check_tile_arithmetic.py`, each against a small tree of `.gd` files in a temp folder."""

from __future__ import annotations

import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_tile_arithmetic

GRID = "class_name TileGrid\nextends RefCounted\n\nstatic func even() -> TileGrid:\n\treturn TileGrid.new()\n"
AXIS = (
    "class_name TileAxis\nextends RefCounted\n\nfunc index_at(place: float) -> int:\n"
    "\treturn floori(place / float(Tuning.TILE_SIZE))\n"
)


def hits(
    files: dict[str, str] | None = None,
    allowed: dict[tuple[str, str, str], str] | None = None,
    still_to_do: dict[str, str] | None = None,
    later: dict[tuple[str, str, str], str] | None = None,
) -> list[str]:
    """The check's findings on a tree of the grid's two files and `files`, with the tables given (empty by default)."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        tree = {"src/tile_grid.gd": GRID, "src/tile_axis.gd": AXIS}
        tree.update(files or {})
        for name, text in tree.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        with (
            mock.patch.object(check_tile_arithmetic, "ALLOWED", allowed or {}),
            mock.patch.object(check_tile_arithmetic, "STILL_TO_DO", still_to_do or {}),
            mock.patch.object(check_tile_arithmetic, "LATER", later or {}),
        ):
            return check_tile_arithmetic.scan(root)


def reader(line: str) -> str:
    return f"extends RefCounted\n\nfunc _ask() -> void:\n\t{line}\n"


class CheckTileArithmeticTests(unittest.TestCase):
    def test_the_grids_own_files_pass(self) -> None:
        self.assertEqual(hits(), [])

    def test_each_form_of_a_place_divided_and_floored_fails(self) -> None:
        for line in (
            "var tile := Vector2i(floori(at.x / Tuning.TILE_SIZE), floori(at.y / Tuning.TILE_SIZE))",
            "var tile := floori(at.x / float(Tuning.TILE_SIZE))",
            "var tile := Vector2i((at / Tuning.TILE_SIZE).floor())",
            "var into := fposmod(coordinate, float(Tuning.TILE_SIZE))",
            "var into := posmod(coordinate, Tuning.TILE_SIZE)",
        ):
            with self.subTest(line=line):
                found = hits({"src/ui/hud.gd": reader(line)})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/ui/hud.gd:4: divide", found[0])

    def test_each_form_of_a_tile_multiplied_fails(self) -> None:
        for line in (
            "var at := Vector2(tile) * Tuning.TILE_SIZE",
            "var at := float(tiles) * float(Tuning.TILE_SIZE)",
            "var at := (row + 0.5) * Tuning.TILE_SIZE",
            "var at := Tuning.TILE_SIZE * count",
            "var at := Vector2(rect.size) * Tuning.TILE_SIZE",
            "var at := float(count * Tuning.TILE_SIZE)",
            "var at := float(tile.x * Tuning.TILE_SIZE) * 0.5",
            "var at := Vector2(tile) * Tuning.TILE_SIZE * 1.0",
            "var at := Tuning.TILE_SIZE * 2 * tile.x",
        ):
            with self.subTest(line=line):
                found = hits({"src/ui/hud.gd": reader(line)})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/ui/hud.gd:4: multiply", found[0])

    def test_each_form_of_a_snap_or_a_literal_32_fails(self) -> None:
        for line in (
            "var into := fposmod(at.x - street.start_px(i), Tuning.TILE_SIZE)",
            "var into := fposmod(fposmod(at.x, 100.0) + 3.0, float(Tuning.TILE_SIZE))",
            "var into := fmod(at.x, Tuning.TILE_SIZE)",
            "var snapped := snappedf(at.x, Tuning.TILE_SIZE)",
            "var tile := floori(at.x / 32.0)",
            "var tile := Vector2i((at / 32).floor())",
        ):
            with self.subTest(line=line):
                found = hits(
                    {"src/ui/hud.gd": reader(line), "src/city/building.gd": "const TILE := float(Tuning.TILE_SIZE)\n"}
                )
                self.assertEqual([hit for hit in found if "hud.gd" in hit and "divide" in hit].__len__(), 1, found)

    def test_another_classes_copy_of_the_size_is_the_size(self) -> None:
        owner = "extends RefCounted\n\nconst TILE := float(Tuning.TILE_SIZE)\n"
        found = hits({"src/city/building.gd": owner, "src/ui/hud.gd": reader("var at := Building.TILE * count")})
        self.assertEqual([hit for hit in found if "hud.gd:4: multiply" in hit].__len__(), 1, found)

    def test_a_remainder_an_integer_division_and_a_product_assigned_fail(self) -> None:
        cases = {
            "var into := int(at.x) % Tuning.TILE_SIZE": "divide",
            "var tile := int(at.x) / Tuning.TILE_SIZE": "divide",
            "var tile := floori(at.x / (Tuning.TILE_SIZE))": "divide",
            "var into := wrapf(at.x, 0.0, Tuning.TILE_SIZE)": "divide",
            "place *= Tuning.TILE_SIZE": "multiply",
            "var at := Vector2(tile) * Vector2(Tuning.TILE_SIZE, Tuning.TILE_SIZE)": "multiply",
        }
        for line, kind in cases.items():
            with self.subTest(line=line):
                found = hits({"src/ui/hud.gd": reader(line)})
                self.assertEqual(len(found), 1, found)
                self.assertIn(f"src/ui/hud.gd:4: {kind}", found[0])

    def test_tile_of_on_any_receiver_is_the_even_kind(self) -> None:
        for line in ("var tile := CityMap.tile_of(at)", "var tile := _map.tile_of(at)"):
            with self.subTest(line=line):
                found = hits({"src/ui/hud.gd": reader(line)})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/ui/hud.gd:4: even", found[0])

    def test_the_help_names_what_the_check_cannot_see(self) -> None:
        text = check_tile_arithmetic.__doc__ or ""
        for phrase in ("Half a tile and a tile's far edge", "What it cannot see", "roundi()", "Tuning.get"):
            self.assertIn(phrase, text)
        with self.assertRaises(SystemExit) as raised, mock.patch("sys.stdout", new_callable=io.StringIO) as out:
            check_tile_arithmetic.main(["--help"])
        self.assertEqual(raised.exception.code, 0)
        self.assertIn("What it cannot see", out.getvalue())

    def test_the_even_grid_and_the_static_tile_of_are_a_kind_of_their_own(self) -> None:
        for line in ("var grid := TileGrid.even()", "var tile := WorldMap.tile_of(at)"):
            with self.subTest(line=line):
                found = hits({"src/ui/hud.gd": reader(line)})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/ui/hud.gd:4: even", found[0])

    def test_the_size_copied_into_a_name_fails(self) -> None:
        for text in ("const TILE := float(Tuning.TILE_SIZE)\n", "const TILE := Tuning.TILE_SIZE\n"):
            with self.subTest(text=text):
                found = hits({"src/ui/hud.gd": "extends RefCounted\n\n" + text})
                self.assertEqual(len(found), 1, found)
                self.assertIn("src/ui/hud.gd:3: alias of a tile's size in TILE", found[0])
        found = hits({"src/ui/hud.gd": reader("var tile := float(Tuning.TILE_SIZE)")})
        self.assertEqual(len(found), 1, found)
        self.assertIn("alias of a tile's size in _ask", found[0])

    def test_a_length_written_in_tiles_or_a_count_of_tiles_passes(self) -> None:
        for line in (
            "var half := Tuning.TILE_SIZE * 0.5",
            "var two := 2.0 * Tuning.TILE_SIZE",
            "var reach := ceili(radius / float(Tuning.TILE_SIZE))",
            "var tiles := roundi(distance / Tuning.TILE_SIZE)",
            "var step := Tuning.TILE_SIZE / 8.0",
            "var farther := reach + Tuning.TILE_SIZE",
            "var near := at.distance_to(there) < Tuning.TILE_SIZE",
        ):
            with self.subTest(line=line):
                self.assertEqual(hits({"src/ui/hud.gd": reader(line)}), [])

    def test_comments_strings_and_another_constants_name_are_not_read(self) -> None:
        line = reader('print("floori(x / Tuning.TILE_SIZE)")  # Vector2(tile) * Tuning.TILE_SIZE')
        self.assertEqual(hits({"src/ui/hud.gd": line}), [])
        self.assertEqual(hits({"src/ui/hud.gd": reader("var side := Tuning.TILE_SIZE_OF_A_PAGE * count")}), [])

    def test_the_declaration_in_tuning_is_not_scanned(self) -> None:
        text = "extends Node\n\nconst TILE_SIZE := 32\nconst DEPTH := float(Tuning.TILE_SIZE) * count\n"
        self.assertEqual(hits({check_tile_arithmetic.TUNING: text}), [])

    def test_a_listed_site_passes_and_an_unlisted_one_fails(self) -> None:
        text = reader("var at := Vector2(tile) * Tuning.TILE_SIZE")
        allowed = {("src/ui/hud.gd", "_ask", "multiply"): "a reason"}
        self.assertEqual(hits({"src/ui/hud.gd": text}, allowed=allowed), [])
        self.assertEqual(len(hits({"src/ui/hud.gd": text, "src/ui/map.gd": text}, allowed=allowed)), 1)
        other = {("src/ui/hud.gd", "_ask", "divide"): "a reason"}
        self.assertEqual(len(hits({"src/ui/hud.gd": text}, allowed=other)), 2)

    def test_a_listed_site_that_holds_no_such_line_fails(self) -> None:
        allowed = {("src/ui/hud.gd", "_ask", "multiply"): "a reason"}
        found = hits({"src/ui/hud.gd": reader("var at := Vector2.ZERO")}, allowed=allowed)
        self.assertEqual(len(found), 1, found)
        self.assertTrue(found[0].startswith("src/ui/hud.gd: _ask no longer holds a multiply line"), found)

    def test_a_site_for_later_passes_until_it_holds_no_such_line(self) -> None:
        text = reader("var at := Vector2(tile) * Tuning.TILE_SIZE")
        later = {("src/ui/hud.gd", "_ask", "multiply"): "W3"}
        self.assertEqual(hits({"src/ui/hud.gd": text}, later=later), [])
        found = hits({"src/ui/hud.gd": reader("var at := Vector2.ZERO")}, later=later)
        self.assertEqual(len(found), 1, found)
        self.assertIn("take it out of LATER", found[0])

    def test_a_file_still_to_do_passes_until_it_holds_no_line(self) -> None:
        text = reader("var at := Vector2(tile) * Tuning.TILE_SIZE")
        todo = {"src/crowd/crowd.gd": "W2"}
        self.assertEqual(hits({"src/crowd/crowd.gd": text}, still_to_do=todo), [])
        found = hits({"src/crowd/crowd.gd": reader("var at := Vector2.ZERO")}, still_to_do=todo)
        self.assertEqual(len(found), 1, found)
        self.assertTrue(found[0].startswith("src/crowd/crowd.gd: no longer holds a line"), found)

    def test_the_help_prints_each_percent_sign_once(self) -> None:
        out = io.StringIO()
        with mock.patch.object(sys, "stdout", out), self.assertRaises(SystemExit) as stopped:
            check_tile_arithmetic.main(["--help"])
        self.assertEqual(stopped.exception.code, 0)
        self.assertIn("int(at.x) % Tuning.TILE_SIZE", out.getvalue())
        self.assertNotIn("%%", out.getvalue())

    def test_a_checkout_with_no_grid_passes(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            self.assertEqual(check_tile_arithmetic.scan(Path(raw)), [])

    def test_the_real_tree_passes(self) -> None:
        self.assertEqual(check_tile_arithmetic.scan(check_tile_arithmetic.ROOT), [])


if __name__ == "__main__":
    unittest.main()
