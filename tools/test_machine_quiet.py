#!/usr/bin/env python3
"""Tests for tools/machine-quiet.py: what counts as busy, how a reading is parsed, the exit status."""

from __future__ import annotations

import importlib.util
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

TOOL = Path(__file__).resolve().parent / "machine-quiet.py"
SPEC = importlib.util.spec_from_file_location("machine_quiet", TOOL)
assert SPEC and SPEC.loader
mq: Any = importlib.util.module_from_spec(SPEC)
sys.modules["machine_quiet"] = mq
SPEC.loader.exec_module(mq)

PS = """ 95.7 77199 /Applications/Godot.app/Contents/MacOS/Godot
 80.5 70884 /Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper (Renderer)
  3.0 1 /sbin/launchd
"""


def reading(load: float = 1.0, cores: int = 8, level: int | None = 1) -> mq.Reading:
    return mq.Reading(load_1min=load, cores=cores, memory_level=level, memory_free_percent=50)


class ThresholdTests(unittest.TestCase):
    def test_quiet_below_the_default_load_per_core(self) -> None:
        self.assertEqual(mq.reasons_busy(reading(load=2.0), mq.Thresholds()), [])

    def test_busy_above_the_default_load_per_core(self) -> None:
        reasons = mq.reasons_busy(reading(load=2.1), mq.Thresholds())
        self.assertEqual(len(reasons), 1)
        self.assertIn("per core", reasons[0])

    def test_the_load_threshold_is_a_flag_value(self) -> None:
        self.assertEqual(mq.reasons_busy(reading(load=5.0), mq.Thresholds(max_load_per_core=1.0)), [])

    def test_memory_warning_is_busy_by_default_and_not_when_allowed(self) -> None:
        self.assertEqual(len(mq.reasons_busy(reading(level=2), mq.Thresholds())), 1)
        self.assertEqual(mq.reasons_busy(reading(level=2), mq.Thresholds(max_memory_level=2)), [])

    def test_unknown_memory_level_is_not_busy(self) -> None:
        self.assertEqual(mq.reasons_busy(reading(level=None), mq.Thresholds()), [])


class ParseTests(unittest.TestCase):
    def test_processes_are_named_by_basename_and_godot_is_marked(self) -> None:
        found = mq.parse_processes(PS, limit=2)
        self.assertEqual([p.name for p in found], ["Godot", "Google Chrome Helper (Renderer)"])
        self.assertEqual([p.godot for p in found], [True, False])

    def test_free_percentage(self) -> None:
        self.assertEqual(mq.parse_free_percent("System-wide memory free percentage: 57%"), 57)
        self.assertIsNone(mq.parse_free_percent("nothing"))


class CliTests(unittest.TestCase):
    def run_tool(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(TOOL), *args], capture_output=True, text=True)

    def test_busy_machine_still_exits_zero_with_a_warning(self) -> None:
        done = self.run_tool("--max-load-per-core", "0.000001")
        self.assertEqual(done.returncode, 0)
        self.assertIn("WARNING", done.stderr)

    def test_strict_makes_busy_exit_one(self) -> None:
        self.assertEqual(self.run_tool("--strict", "--max-load-per-core", "0.000001").returncode, 1)

    def test_quiet_with_a_huge_threshold_has_no_warning(self) -> None:
        done = self.run_tool("--strict", "--max-load-per-core", "1000", "--max-memory-level", "4")
        self.assertEqual(done.returncode, 0)
        self.assertNotIn("WARNING", done.stderr)

    def test_wait_is_bounded(self) -> None:
        done = self.run_tool("--wait", "--timeout", "0", "--max-load-per-core", "0.000001")
        self.assertEqual(done.returncode, 0)
        self.assertIn("WARNING", done.stderr)

    def test_record_writes_the_reading_as_json(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "r.json"
            self.run_tool("--record", str(out))
            data = json.loads(out.read_text())
            self.assertIn("load_1min", data)
            self.assertIn("quiet", data)

    def test_bad_values_are_usage_errors(self) -> None:
        self.assertEqual(self.run_tool("--timeout", "-1").returncode, 2)
        self.assertEqual(self.run_tool("--max-memory-level", "3").returncode, 2)
        self.assertEqual(self.run_tool("stray").returncode, 2)


LIB = Path(__file__).resolve().parent / "lib_quiet_machine.sh"
BASH = "/bin/bash"  # macOS's is 3.2, where an empty array is unbound under set -u


class GateLibraryTests(unittest.TestCase):
    """tools/lib_quiet_machine.sh under /bin/bash with set -euo pipefail, as run.sh sources it."""

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)
        # A stand-in for uv: it writes the --record file, so no real machine is read.
        fake = self.root / "bin"
        fake.mkdir()
        script = fake / "uv"
        script.write_text('#!/bin/sh\nwhile [ $# -gt 0 ]; do [ "$1" = --record ] && echo "{}" > "$2"; shift; done\n')
        script.chmod(script.stat().st_mode | stat.S_IXUSR)
        self.env = {**os.environ, "PATH": f"{fake}:{os.environ['PATH']}", "TMPDIR": str(self.root)}
        self.env.pop("QUIET_MACHINE_WAIT", None)
        self.records = self.root / "frame-records"
        self.records.mkdir()

    def run_gate(self, log_lines: str) -> subprocess.CompletedProcess[str]:
        """before, a game that wrote its log, after, then a line proving the shell went on."""
        script = f"""set -euo pipefail
source {LIB}
quiet_machine_before {self.root}
printf '%s' '{log_lines}' > "$QUIET_MACHINE_GAME_LOG"
quiet_machine_after {self.root}
echo still-running
"""
        return subprocess.run([BASH, "-c", script], capture_output=True, text=True, env=self.env)

    def test_runs_under_bash_with_no_wait_set_and_names_this_runs_record(self) -> None:
        own, sibling = self.records / "own.json", self.records / "sibling.json"
        own.write_text("{}")
        sibling.write_text("{}")  # newer than own, in the same folder
        done = self.run_gate(f"booting\nFrame record: {own}\n")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("still-running", done.stdout)
        self.assertTrue((self.records / "own.machine-before.json").exists())
        self.assertTrue((self.records / "own.machine-after.json").exists())
        self.assertFalse((self.records / "sibling.machine-before.json").exists())

    def test_a_trace_path_is_read_the_same_way(self) -> None:
        trace = self.records / "t.json"
        trace.write_text("{}")
        self.run_gate(f"Frame trace: {trace}\n")
        self.assertTrue((self.records / "t.machine-after.json").exists())

    def test_no_printed_path_or_unwritable_folder_never_fails_the_run(self) -> None:
        done = self.run_gate("nothing here\n")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("still-running", done.stdout)
        self.records.chmod(0o500)
        self.addCleanup(self.records.chmod, 0o700)
        done = self.run_gate(f"Frame record: {self.records}/x.json\n")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("still-running", done.stdout)

    def test_wait_is_passed_when_asked(self) -> None:
        self.env["QUIET_MACHINE_WAIT"] = "5"
        done = self.run_gate("")
        self.assertEqual(done.returncode, 0, done.stderr)


if __name__ == "__main__":
    unittest.main()
