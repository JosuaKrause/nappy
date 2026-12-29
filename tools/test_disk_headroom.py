#!/usr/bin/env python3
"""The disk-space preflight, against a stub `df`: no test fills, or needs, a real drive.

`tools/lib_disk_headroom.sh` is exercised directly through `bash -c` in its three bands (refuse
below the estimate, warn and run below estimate plus reserve, silent above). Then every tool that
sources it is run with a stub `df` reporting less than its estimate and a stub cargo, and must
refuse before it launches anything or writes its output; one tool is run in the warning band and
must warn and carry on.
"""

from __future__ import annotations

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "tools/lib_disk_headroom.sh"


class HeadroomFixture(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory(prefix="headroom-test-")
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve()
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.df_args = self.root / "df-args"
        self.launches = self.root / "launches"
        self.write_executable(
            "df",
            '#!/bin/sh\nprintf "%s\\n" "$@" > "$DF_ARGS"\n'
            '[ "$DF_FAIL" = 1 ] && exit 1\n'
            'echo "Filesystem 1024-blocks Used Available Capacity Mounted on"\n'
            'echo "/dev/fixture 100000000 1 $DF_AVAILABLE_KIB 1% /"\n',
        )
        self.write_executable("cargo", '#!/bin/sh\necho "cargo $*" >> "$LAUNCHES"\nexit 1\n')
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("NAPPY_HEADROOM_")}
        self.env.update(
            PATH=f"{self.bin}:{self.env['PATH']}",
            DF_ARGS=str(self.df_args),
            LAUNCHES=str(self.launches),
            NAPPY_RUST_TOOLS=str(self.root / "no-pinned-rust"),
            DF_AVAILABLE_KIB=str(1024 * 1024 * 1024),
        )

    def write_executable(self, name: str, content: str) -> Path:
        path = self.bin / name
        path.write_text(content)
        path.chmod(0o755)
        return path

    def available_mib(self, mib: int) -> None:
        self.env["DF_AVAILABLE_KIB"] = str(mib * 1024)

    def preflight(self, *args: str, **env: str) -> subprocess.CompletedProcess[str]:
        script = f'source "{LIB}"; headroom_preflight "$@"'
        return subprocess.run(
            ["bash", "-c", script, "preflight", *args],
            env={**self.env, **env},
            capture_output=True,
            text=True,
            check=False,
        )


class PreflightTests(HeadroomFixture):
    def test_enough_space_passes_silently(self) -> None:
        self.available_mib(3072 + 32)
        result = self.preflight("tool", str(self.root), "", "worktree-sparse")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")

    def test_below_the_estimate_refuses_naming_the_numbers_the_hint_and_the_cleanup(self) -> None:
        self.available_mib(31)
        result = self.preflight("tool", str(self.root), "photograph fewer", "worktree-sparse")
        self.assertEqual(result.returncode, 1)
        for expected in (
            "tool: refusing to start",
            "31 MiB available",
            "needed: estimated peak 32 MiB (worktree-sparse 32 MiB)",
            "short by: 1 MiB",
            "smaller batch: photograph fewer",
            "tools/prune-merged.sh --all",
        ):
            self.assertIn(expected, result.stderr)

    def test_inside_the_reserve_warns_and_runs(self) -> None:
        for available in (32, 3072 + 31):
            with self.subTest(available=available):
                self.available_mib(available)
                result = self.preflight("tool", str(self.root), "photograph fewer", "worktree-sparse")
                self.assertEqual(result.returncode, 0, result.stderr)
                for expected in (
                    "tool: WARNING: low disk space",
                    f"{available} MiB available",
                    "estimated peak 32 MiB (worktree-sparse 32 MiB); with the reserve 3104 MiB",
                    f"below the reserve by: {3104 - available} MiB",
                    "start no new task or agent",
                    "tools/prune-merged.sh --all",
                ):
                    self.assertIn(expected, result.stderr)
                self.assertNotIn("refusing", result.stderr)

    def test_counts_multiply_and_jobs_add(self) -> None:
        self.available_mib(0)
        result = self.preflight("tool", str(self.root), "", "model-render:10", "bake-without-godot")
        self.assertIn("estimated peak 576 MiB (model-render 32 MiB x 10 + bake-without-godot 256 MiB)", result.stderr)

    def test_an_unmeasured_job_is_refused_rather_than_guessed(self) -> None:
        result = self.preflight("tool", str(self.root), "", "never-measured")
        self.assertEqual(result.returncode, 1)
        self.assertIn("no measured peak for 'never-measured'", result.stderr)
        self.assertIn("NAPPY_HEADROOM_PEAK_MIB_NEVER_MEASURED", result.stderr)
        self.assertFalse(self.df_args.exists(), "an unknown estimate must refuse before asking df")

    def test_an_override_supplies_or_replaces_an_estimate(self) -> None:
        self.available_mib(3072 + 10)
        result = self.preflight(
            "tool", str(self.root), "", "never-measured", NAPPY_HEADROOM_PEAK_MIB_NEVER_MEASURED="10"
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        result = self.preflight(
            "tool", str(self.root), "", "worktree-sparse", NAPPY_HEADROOM_PEAK_MIB_WORKTREE_SPARSE="11"
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("WARNING", result.stderr)
        self.assertIn("worktree-sparse 11 MiB", result.stderr)

    def test_a_malformed_value_is_refused_never_read_as_zero(self) -> None:
        for variable in ("NAPPY_HEADROOM_PEAK_MIB_WORKTREE_SPARSE", "NAPPY_HEADROOM_RESERVE_MIB"):
            for value in ("-1", "1.5", "lots"):
                result = self.preflight("tool", str(self.root), "", "worktree-sparse", **{variable: value})
                self.assertEqual(result.returncode, 1, f"{variable}={value}")
                self.assertIn(variable, result.stderr)

    def test_the_reserve_is_configurable(self) -> None:
        self.available_mib(33)
        result = self.preflight("tool", str(self.root), "", "worktree-sparse", NAPPY_HEADROOM_RESERVE_MIB="1")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_the_check_can_be_switched_off_but_not_misspelt(self) -> None:
        self.available_mib(0)
        result = self.preflight("tool", str(self.root), "", "worktree-sparse", NAPPY_HEADROOM_CHECK="off")
        self.assertEqual(result.returncode, 0)
        self.assertIn("skipped", result.stderr)
        result = self.preflight("tool", str(self.root), "", "worktree-sparse", NAPPY_HEADROOM_CHECK="of")
        self.assertEqual(result.returncode, 1)

    def test_unreadable_free_space_is_refused(self) -> None:
        result = self.preflight("tool", str(self.root), "", "worktree-sparse", DF_FAIL="1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("could not read the free space", result.stderr)
        self.env["DF_AVAILABLE_KIB"] = "unknown"
        result = self.preflight("tool", str(self.root), "", "worktree-sparse")
        self.assertEqual(result.returncode, 1)
        self.assertIn("could not read the free space", result.stderr)

    def test_a_destination_not_created_yet_is_measured_on_its_nearest_ancestor(self) -> None:
        destination = self.root / "not" / "yet" / "made"
        result = self.preflight("tool", str(destination), "", "worktree-sparse")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.df_args.read_text().split(), ["-Pk", str(self.root)])
        self.assertFalse((self.root / "not").exists())

    def test_every_measured_job_has_a_whole_number_estimate(self) -> None:
        jobs = [
            "worktree-full",
            "worktree-sparse",
            "bake-without-godot",
            "model-render",
            "rust-toolchain",
        ]
        for job in jobs:
            result = subprocess.run(
                ["bash", "-c", f'source "{LIB}"; headroom_measured_peak_mib "$1"', "peak", job],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(result.returncode, 0, job)
            self.assertRegex(result.stdout.strip(), r"^[1-9][0-9]*$", job)


class ToolRefusalTests(HeadroomFixture):
    """Each wired tool refuses on a full volume before it launches or writes anything."""

    def setUp(self) -> None:
        super().setUp()
        self.available_mib(1)

    def run_tool(self, *command: str, cwd: Path = ROOT) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            list(command), cwd=cwd, env=self.env, capture_output=True, text=True, check=False, timeout=120
        )

    def assert_refused(self, result: subprocess.CompletedProcess[str], tool: str) -> None:
        self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(f"{tool}: refusing to start", result.stderr)
        if self.launches.exists():
            self.fail(f"{tool} launched {self.launches.read_text()!r}")

    def test_a_tool_in_the_warning_band_warns_and_carries_on(self) -> None:
        self.available_mib(300)
        result = self.run_tool("tools/bake-atlases.sh", "--force")
        self.assertIn("tools/bake-atlases.sh: WARNING: low disk space", result.stderr)
        self.assertNotIn("refusing", result.stderr)
        self.assertTrue(self.launches.exists(), "the bake should have started after the warning")

    def test_bake_atlases(self) -> None:
        self.assert_refused(self.run_tool("tools/bake-atlases.sh", "--force"), "tools/bake-atlases.sh")

    def test_help_and_rejection_never_ask_for_space(self) -> None:
        tools = ("tools/bake-atlases.sh", "tools/svg-preview.sh")
        for tool in tools:
            for flag, expect_zero in (("--help", True), ("-h", True), ("--bogus", False)):
                with self.subTest(tool=tool, flag=flag):
                    self.df_args.unlink(missing_ok=True)
                    self.launches.unlink(missing_ok=True)
                    result = self.run_tool(tool, flag)
                    self.assertEqual(result.returncode == 0, expect_zero, result.stdout + result.stderr)
                    self.assertFalse(self.df_args.exists())
                    self.assertFalse(self.launches.exists())


if __name__ == "__main__":
    unittest.main()
