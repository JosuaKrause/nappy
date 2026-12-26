"""tools/swap-street-picks.py against a small tree and a stub runner: its finding and its swapping, no engine."""

from __future__ import annotations

import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from types import ModuleType
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools" / "swap-street-picks.py"


def load_tool() -> ModuleType:
    spec = importlib.util.spec_from_file_location("swap_street_picks", TOOL)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules["swap_street_picks"] = module
    spec.loader.exec_module(module)
    return module


tool = load_tool()

# A stand-in for tools/test.sh. Each suite fails on one swapped pick of READER, and takes a time of its own so that
# the suites' order by their baseline is test_other, test_broken, test_up. Every call is logged in order.
STUB_RUNNER = """#!/usr/bin/env bash
suite="${@: -1}"
set -- "$suite"
echo "$1" >> "$SWAP_STUB_LOG"
echo "-- $1  1 ms"
[ "$1" = test_broken.gd ] && sleep 0.15
[ "$1" = test_up.gd ] && sleep 0.4
if [ "$1" = test_up.gd ] && grep -q 'var up := lattice.across()' src/reader.gd; then
    echo "FAIL  test_up.gd: the street up is wide (got 6, want 7)"
    echo "3 checks, 1 failures"
    exit 1
fi
if [ "$1" = test_other.gd ] && grep -q 'var street := _map.lattice().cross_streets(vertical)' src/reader.gd; then
    echo "FAIL  test_other.gd: the street is narrow (got 7, want 6)"
    echo "3 checks, 1 failures"
    exit 1
fi
if [ "$1" = test_broken.gd ] && grep -q 'var both := lattice.streets(vertical)' src/reader.gd; then
    echo "FAIL  res://tests/test_broken.gd failed to load (parse error or missing script)"
    echo "0 checks, 1 failures"
    exit 1
fi
if [ "$1" = test_up.gd ] && grep -q 'catches_last' tests/test_up.gd \
    && grep -q 'cross_streets(vertical).width() + lattice.across().width()' src/reader.gd; then
    echo "FAIL  test_up.gd: the sum is off (got 12, want 13)"
    echo "3 checks, 1 failures"
    exit 1
fi
echo "3 checks, 0 failures"
"""

READER = """class_name Reader
extends RefCounted
# lattice.across() in a comment is no pick, and neither is "lattice.up()" in a string.

func ask(lattice: StreetLattice, vertical: bool) -> void:
	var up := lattice.up()
	var street := _map.lattice().streets(vertical)
	var both := lattice.cross_streets(vertical).width() + lattice.up().width()
	var text := "lattice.across()"
	var hers := world.streets()
	var tape := stretch.across()
	var none := lattice.streets()
"""

LATTICES = """class_name Lattices
extends RefCounted

static func game() -> StreetLattice:
	return StreetLattice.new(CitySizes.of_the_game())

static func seven_up_six_across(block: int, sidewalk: int) -> StreetLattice:
	return of(block, sidewalk, 6 - 2 * sidewalk, 7 - 2 * sidewalk)
"""


class Tree:
    """A git repository of one reader under `src/`, three suites under `tests/` and the stub runner."""

    def __init__(self, base: Path) -> None:
        self.base = base
        self.root = base / "tree"
        self.scratch = base / "scratch"
        self.out = base / "out"
        self.log = base / "runs.log"
        files = {
            "src/reader.gd": READER,
            "src/city/street_lattice.gd": "class_name StreetLattice\nfunc f(lattice):\n\tlattice.up()\n",
            "tests/lattices.gd": LATTICES,
            "tests/test_up.gd": "extends RefCounted\nfunc run(t):\n\tvar l := Lattices.seven_up_six_across(8, 2)\n",
            "tests/test_other.gd": "extends RefCounted\nfunc run(t):\n\tvar l := StreetLattice.new(8, 2, 2, 3)\n",
            "tests/test_broken.gd": "extends RefCounted\nfunc run(t):\n\tvar l := Lattices.seven_up_six_across(8, 2)\n",
            "tests/test_game.gd": "extends RefCounted\nfunc run(t):\n\tvar l := Lattices.game()\n",
            "tests/suite_costs.txt": "test_up.gd 3000\ntest_other.gd 9000\ntest_broken.gd 1000\n",
        }
        for name, text in files.items():
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        runner = self.root / "tools" / "test.sh"
        runner.parent.mkdir()
        runner.write_text(STUB_RUNNER, encoding="utf-8")
        runner.chmod(0o755)
        subprocess.run(["git", "init", "-q", str(self.root)], check=True, capture_output=True)
        subprocess.run(["git", "-C", str(self.root), "add", "-A"], check=True, capture_output=True)
        self.marks = base / "marks.json"
        self.marks.write_text("[]", encoding="utf-8")

    def run(self, *args: str) -> subprocess.CompletedProcess[str]:
        env = {"PATH": "/usr/bin:/bin", "SWAP_STUB_LOG": str(self.log)}
        return subprocess.run(
            [sys.executable, str(TOOL), "--root", str(self.root), "--marks", str(self.marks), *args],
            capture_output=True,
            text=True,
            env=env,
            check=False,
        )

    def swap(self, *args: str) -> subprocess.CompletedProcess[str]:
        engine = str(self.root / "tools" / "test.sh")
        return self.run("--scratch", str(self.scratch), "--out", str(self.out), "--engine", engine, *args)

    def rows(self) -> list[dict[str, Any]]:
        """The picks' rows, in order of line and column."""
        path = self.out / "results.jsonl"
        rows = [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []
        return sorted((r for r in rows if r["kind"] == "pick"), key=lambda r: (r["line"], r["column"]))

    def results(self) -> list[str]:
        return [r["result"] for r in self.rows()]

    def runs(self) -> list[str]:
        return self.log.read_text().split() if self.log.exists() else []


class FindingTests(unittest.TestCase):
    def test_a_pick_is_a_call_on_a_lattice_and_nothing_else(self) -> None:
        picks = tool.picks_in("src/reader.gd", READER)
        self.assertEqual(
            [(p.line, p.name) for p in picks],
            [(6, "up"), (7, "streets"), (8, "cross_streets"), (8, "up")],
        )

    def test_a_pick_is_swapped_to_the_other_direction_and_nothing_else_moves(self) -> None:
        pairs = {"up": "across", "across": "up", "streets": "cross_streets", "cross_streets": "streets"}
        for name, other in pairs.items():
            with self.subTest(name=name):
                args = "()" if name in ("up", "across") else "(v)"
                raw = f"\tvar x := a.lattice().{name}{args}.width() + b.lattice().{name}{args}.width()"
                first = tool.picks_in("src/x.gd", raw)[0]
                self.assertEqual(first.name, name)
                self.assertEqual(
                    first.swapped_text(raw),
                    f"var x := a.lattice().{other}{args}.width() + b.lattice().{name}{args}.width()",
                )

    def test_a_lattice_named_in_other_words_is_found_and_a_section_is_not(self) -> None:
        text = (
            "\tvar a := def.drafted_lattice().across()\n\tvar b := section.up()\n\tvar c := _lattice.streets(not h)\n"
        )
        self.assertEqual([p.name for p in tool.picks_in("src/x.gd", text)], ["across", "streets"])

    def test_the_lattices_own_two_files_are_left_out(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            self.assertEqual({p.file for p in tool.find_picks(tree.root)}, {"src/reader.gd"})

    def test_the_suites_are_those_that_stand_on_two_widths_and_the_makers_helpers_are_not_one(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            self.assertEqual(tool.suites_on_two_widths(tree.root), ["test_broken.gd", "test_other.gd", "test_up.gd"])
            self.assertEqual(
                tool.ordered(tree.root, ["test_broken.gd", "test_other.gd", "test_up.gd"], {}),
                ["test_broken.gd", "test_up.gd", "test_other.gd"],
            )

    def test_a_suite_naming_a_helper_that_makes_a_lattice_is_one_too(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            (tree.root / "tests" / "rig.gd").write_text(
                "class_name Rig\nstatic func odd() -> StreetLattice:\n\treturn StreetLattice.new(8, 2, 2, 3)\n"
            )
            (tree.root / "tests" / "test_rigged.gd").write_text(
                "extends RefCounted\nfunc run(t):\n\tvar l := Rig.odd()\n"
            )
            self.assertIn("test_rigged.gd", tool.suites_on_two_widths(tree.root))


class CommandLineTests(unittest.TestCase):
    def test_list_prints_the_picks_and_runs_nothing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            done = tree.run("--list")
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertIn("src/reader.gd:6:", done.stdout)
            self.assertIn("var up := lattice.across()", done.stdout)
            self.assertEqual(tree.runs(), [])
            self.assertFalse(tree.scratch.exists())

    def test_suites_prints_the_list_shortest_first(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            done = tree.run("--suites")
            lines = [line.split("\t")[0].strip() for line in done.stdout.splitlines() if line.startswith("  test_")]
            self.assertEqual(lines, ["test_broken.gd", "test_up.gd", "test_other.gd"])

    def test_a_run_without_a_scratch_folder_or_with_one_inside_the_tree_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            tree = Tree(Path(raw))
            self.assertEqual(tree.run().returncode, 2)
            inside = tree.run("--scratch", str(tree.root / "scratch"))
            self.assertEqual(inside.returncode, 2)
            self.assertEqual(tree.runs(), [])


class RefusalTests(unittest.TestCase):
    def setUp(self) -> None:
        raw = tempfile.TemporaryDirectory(prefix="swap-street-picks-test-")
        self.addCleanup(raw.cleanup)
        self.tree = Tree(Path(raw.name))

    def test_a_results_folder_inside_the_tree_is_refused(self) -> None:
        done = self.tree.run("--scratch", str(self.tree.scratch), "--out", str(self.tree.root / "out"))
        self.assertEqual(done.returncode, 2)
        self.assertIn("--out", done.stderr)
        self.assertFalse((self.tree.root / "out").exists())
        self.assertEqual(self.tree.runs(), [])

    def test_a_file_that_is_not_in_the_tree_is_refused_before_any_work(self) -> None:
        for args in (("--list",), ("--scratch", str(self.tree.scratch))):
            for name in ("src/nope.gd", "tests/test_up.gd"):
                with self.subTest(args=args, name=name):
                    done = self.tree.run(*args, "--files", name)
                    self.assertEqual(done.returncode, 2)
                    self.assertIn(name, done.stderr)
        self.assertEqual(self.tree.runs(), [])
        self.assertFalse(self.tree.scratch.exists())


class SwappingTests(unittest.TestCase):
    def setUp(self) -> None:
        raw = tempfile.TemporaryDirectory(prefix="swap-street-picks-test-")
        self.addCleanup(raw.cleanup)
        self.tree = Tree(Path(raw.name))

    def test_each_pick_gets_its_row_and_the_copy_is_left_as_it_was(self) -> None:
        done = self.tree.swap()
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(
            self.tree.results(),
            ["caught by test_up.gd", "caught by test_other.gd", "does not run (test_broken.gd)", "nothing noticed"],
        )
        self.assertIn("var up := lattice.across()", self.tree.rows()[0]["swapped"])
        self.assertEqual(
            (self.tree.scratch / "src" / "reader.gd").read_bytes(), (self.tree.root / "src" / "reader.gd").read_bytes()
        )
        self.assertFalse((self.tree.scratch / tool.SWAPPING).exists())

    def test_the_suites_run_shortest_first_by_their_baseline_and_the_first_failure_ends_a_pick(self) -> None:
        self.tree.swap()
        runs = self.tree.runs()
        self.assertEqual(runs[:3], ["test_broken.gd", "test_up.gd", "test_other.gd"], "the baseline, by the cost table")
        self.assertEqual(
            runs[3:],
            [
                *["test_other.gd", "test_broken.gd", "test_up.gd"],  # caught by the last
                *["test_other.gd"],  # caught by the first
                *["test_other.gd", "test_broken.gd"],  # caught by the second
                *["test_other.gd", "test_broken.gd", "test_up.gd"],  # caught by none
            ],
        )

    def test_a_pick_marked_by_hand_is_not_run_and_says_why(self) -> None:
        self.tree.marks.write_text(
            json.dumps([{"file": "src/reader.gd", "text": "var up := lattice.up()", "reason": "sum over both"}])
        )
        self.tree.swap()
        row = self.tree.rows()[0]
        self.assertEqual((row["result"], row["reason"]), ("marked by hand", "sum over both"))

    def test_a_second_run_skips_what_has_its_row_and_does_not_measure_the_baseline_again(self) -> None:
        self.tree.swap()
        before = self.tree.runs()
        done = self.tree.swap()
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.tree.runs(), before)
        self.assertIn("0 picks to try", done.stdout)

    def test_a_swap_a_killed_run_left_is_put_back_before_the_next_one(self) -> None:
        self.tree.swap("--budget-hours", "0")
        copy = self.tree.scratch / "src" / "reader.gd"
        copy.write_text("swapped and left\n")
        (self.tree.scratch / tool.SWAPPING).write_text("src/reader.gd\n")
        self.tree.swap("--budget-hours", "0")
        self.assertEqual(copy.read_bytes(), (self.tree.root / "src" / "reader.gd").read_bytes())
        self.assertFalse((self.tree.scratch / tool.SWAPPING).exists())

    def test_a_suite_that_fails_on_the_unswapped_copy_stops_the_run(self) -> None:
        (self.tree.root / "src" / "reader.gd").write_text(
            READER.replace("var up := lattice.up()", "var up := lattice.across()")
        )
        done = self.tree.swap()
        self.assertEqual(done.returncode, 2)
        self.assertIn("does not pass on the unswapped copy", done.stderr)

    def test_the_budget_stops_the_run_and_a_later_run_goes_on(self) -> None:
        done = self.tree.swap("--budget-hours", "0")
        self.assertEqual(done.returncode, 3, done.stderr)
        self.assertEqual(self.tree.rows(), [])
        self.assertEqual(self.tree.swap().returncode, 0)
        self.assertEqual(len(self.tree.rows()), 4)

    def test_a_copy_older_than_the_tree_is_brought_up_to_date_before_the_picks_are_tried(self) -> None:
        self.tree.swap()
        self.assertEqual(self.tree.results()[-1], "nothing noticed")
        suite = self.tree.root / "tests" / "test_up.gd"
        suite.write_text(suite.read_text() + "# catches_last\n")
        done = self.tree.swap("--redo")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("brought up to date", done.stdout)
        self.assertEqual(self.tree.results()[-1], "caught by test_up.gd")

    def test_a_line_added_above_the_picks_moves_them_and_the_swaps_follow(self) -> None:
        self.tree.swap()
        reader = self.tree.root / "src" / "reader.gd"
        reader.write_text("# a line more\n" + reader.read_text())
        self.assertEqual(self.tree.swap("--redo").returncode, 0)
        rows = [json.loads(line) for line in (self.tree.out / "results.jsonl").read_text().splitlines()]
        picks = [r for r in rows if r["kind"] == "pick"]
        self.assertEqual([r["line"] for r in picks[4:]], [7, 8, 9, 9])
        self.assertEqual([r["result"] for r in picks[4:]], [r["result"] for r in picks[:4]])

    def test_a_copy_whose_line_is_not_the_picks_is_refused_and_not_swapped(self) -> None:
        pick = tool.picks_in("src/reader.gd", READER)[0]
        lines = READER.split("\n")
        self.assertEqual(tool.line_of(pick, lines), lines[pick.line - 1])
        with self.assertRaises(tool.Refusal):
            tool.line_of(pick, ["# a line more", *lines])
        with self.assertRaises(tool.Refusal):
            tool.line_of(pick, lines[:2])

    def test_a_folder_that_holds_something_else_is_not_copied_into(self) -> None:
        self.tree.scratch.mkdir()
        mine = self.tree.scratch / "src" / "reader.gd"
        mine.parent.mkdir()
        mine.write_text("somebody else's\n")
        done = self.tree.swap()
        self.assertEqual(done.returncode, 2)
        self.assertIn("not a scratch copy", done.stderr)
        self.assertEqual(mine.read_text(), "somebody else's\n")
        self.assertEqual(self.tree.runs(), [])

    def test_an_empty_folder_is_a_fine_scratch_copy(self) -> None:
        self.tree.scratch.mkdir()
        self.assertEqual(self.tree.swap("--budget-hours", "0").returncode, 3)
        self.assertTrue((self.tree.scratch / tool.MARKER).exists())

    def test_the_table_counts_a_pick_once_after_redo(self) -> None:
        self.tree.swap()
        self.tree.swap("--redo")
        table = self.tree.swap("--table").stdout
        self.assertEqual(table.count("| `src/reader.gd` |"), 4)
        self.assertIn("4 picks; 1 nothing noticed.", table)

    def test_the_table_lists_every_row_and_counts_the_silent_ones(self) -> None:
        self.tree.swap()
        table = self.tree.swap("--table").stdout
        self.assertIn("| `src/reader.gd` | 6 |", table)
        self.assertIn("4 picks; 1 nothing noticed.", table)


if __name__ == "__main__":
    unittest.main()
