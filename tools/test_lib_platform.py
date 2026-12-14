#!/usr/bin/env python3
"""Tests for tools/lib_platform.py, the Python half of the platform layer, and that it answers as the
shell half (tools/lib_platform.sh) does: the same machine.env, read the same way."""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import lib_platform

TOOLS = Path(__file__).resolve().parent
SHELL_LIB = TOOLS / "lib_platform.sh"
MAC_GODOT = "/Applications/Godot.app/Contents/MacOS/Godot"
BASE_PATH = "/usr/bin:/bin"

MEMINFO = """MemTotal:       16384000 kB
MemFree:         1024000 kB
MemAvailable:    {available} kB
SwapTotal:       4194304 kB
SwapFree:        3145728 kB
"""

# What machine.env may hold and what both halves must read from it (None: no value).
MACHINE_ENV_CASES: list[tuple[str, str | None]] = [
    ("GODOT=/m/godot\n", "/m/godot"),
    ('export GODOT="/m/with space/godot"\n', "/m/with space/godot"),
    ("GODOT='/m/godot'\n", "/m/godot"),
    ("GODOT=~/g/Godot\n", "/home/someone/g/Godot"),
    ("GODOT=$HOME/g/Godot\n", "/home/someone/g/Godot"),
    ("GODOT=/first\n# note\nGODOT=/last\n", "/last"),
    ("  GODOT=/indented  \n", "/indented"),
    ("GODOT=\n", None),
    ("# GODOT=/m/godot\n", None),
    ("OTHER=/m/godot\n", None),
    ("GODOT=/no/newline", "/no/newline"),
]


class Environment(unittest.TestCase):
    """Every test runs with a home, a machine.env path and a platform of its own."""

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.env_file = self.root / "machine.env"
        patcher = mock.patch.dict(
            os.environ,
            {"HOME": "/home/someone", "NAPPY_MACHINE_ENV": str(self.env_file), "NAPPY_PLATFORM": "linux"},
        )
        patcher.start()
        self.addCleanup(patcher.stop)
        os.environ.pop("GODOT", None)
        os.environ.pop("PLATFORM_MEMINFO", None)


class PlatformNameTests(Environment):
    def test_the_override_decides(self) -> None:
        for name, expected in (("darwin", "darwin"), ("Darwin", "darwin"), ("linux", "linux"), ("freebsd", "linux")):
            with self.subTest(name=name), mock.patch.dict(os.environ, {"NAPPY_PLATFORM": name}):
                self.assertEqual(lib_platform.platform_name(), expected)

    def test_without_the_override_it_follows_the_interpreter(self) -> None:
        os.environ.pop("NAPPY_PLATFORM")
        with mock.patch.object(sys, "platform", "darwin"):
            self.assertEqual(lib_platform.platform_name(), "darwin")
        with mock.patch.object(sys, "platform", "linux"):
            self.assertEqual(lib_platform.platform_name(), "linux")


class MachineEnvTests(Environment):
    def test_the_default_path_is_under_xdg_config_home_or_dot_config(self) -> None:
        os.environ.pop("NAPPY_MACHINE_ENV")
        with mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": "/xdg"}):
            self.assertEqual(lib_platform.machine_env_path(), Path("/xdg/nappy/machine.env"))
        os.environ.pop("XDG_CONFIG_HOME", None)
        self.assertEqual(lib_platform.machine_env_path(), Path("/home/someone/.config/nappy/machine.env"))

    def test_a_missing_file_has_no_setting(self) -> None:
        self.assertIsNone(lib_platform.machine_setting("GODOT"))

    def test_a_key_the_layer_does_not_read_is_refused(self) -> None:
        with self.assertRaises(KeyError):
            lib_platform.machine_setting("OTHER")

    def test_the_shell_half_reads_every_form_alike(self) -> None:
        for text, expected in MACHINE_ENV_CASES:
            with self.subTest(text=text):
                self.env_file.write_text(text)
                self.assertEqual(lib_platform.machine_setting("GODOT"), expected, "python")
                shell = subprocess.run(
                    ["bash", "-c", f'source "{SHELL_LIB}"; platform_machine_setting GODOT'],
                    capture_output=True,
                    text=True,
                    env={**os.environ, "PATH": BASE_PATH},
                    check=False,
                )
                self.assertEqual(shell.stdout.strip() or None, expected, f"shell: {shell.stderr}")


ENV_KEY_NAMES = (
    "GALLIUM_DRIVER",
    "LD_LIBRARY_PATH",
    "MESA_D3D12_DEFAULT_ADAPTER_NAME",
    "MESA_LOADER_DRIVER_OVERRIDE",
    "LIBGL_ALWAYS_SOFTWARE",
)


class EnvironmentKeyTests(Environment):
    """machine.env's environment keys: what a tool's processes get before Godot renders."""

    def setUp(self) -> None:
        super().setUp()
        for key in (*ENV_KEY_NAMES, "UNLISTED_KEY"):
            os.environ.pop(key, None)

    def exported_by_shell(self) -> dict[str, str]:
        names = " ".join(ENV_KEY_NAMES)
        done = subprocess.run(
            [
                "bash",
                "-c",
                f'source "{SHELL_LIB}"; bash -c \'for k in {names} UNLISTED_KEY; do echo "$k=${{!k}}"; done\'',
            ],
            capture_output=True,
            text=True,
            env={**os.environ, "PATH": BASE_PATH},
            check=False,
        )
        return {k: v for k, v in (line.split("=", 1) for line in done.stdout.splitlines()) if v}

    def test_sourcing_exports_every_listed_key_the_file_sets(self) -> None:
        self.env_file.write_text(
            "GALLIUM_DRIVER=d3d12\n"
            "export LD_LIBRARY_PATH='/m/lib:/m/lib2'\n"
            'MESA_D3D12_DEFAULT_ADAPTER_NAME="A B"\n'
            "MESA_LOADER_DRIVER_OVERRIDE=zink\n"
            "LIBGL_ALWAYS_SOFTWARE=1\n"
        )
        self.assertEqual(
            self.exported_by_shell(),
            {
                "GALLIUM_DRIVER": "d3d12",
                "LD_LIBRARY_PATH": "/m/lib:/m/lib2",
                "MESA_D3D12_DEFAULT_ADAPTER_NAME": "A B",
                "MESA_LOADER_DRIVER_OVERRIDE": "zink",
                "LIBGL_ALWAYS_SOFTWARE": "1",
            },
        )

    def test_the_environment_wins_over_the_file(self) -> None:
        self.env_file.write_text("GALLIUM_DRIVER=d3d12\nLIBGL_ALWAYS_SOFTWARE=1\n")
        os.environ["GALLIUM_DRIVER"] = "llvmpipe"
        self.assertEqual(self.exported_by_shell(), {"GALLIUM_DRIVER": "llvmpipe", "LIBGL_ALWAYS_SOFTWARE": "1"})
        self.assertEqual(
            lib_platform.machine_environment()["GALLIUM_DRIVER"],
            "llvmpipe",
        )

    def test_an_unknown_key_does_nothing(self) -> None:
        self.env_file.write_text("UNLISTED_KEY=1\nGODOT=/m/godot\n")
        self.assertEqual(self.exported_by_shell(), {})
        self.assertNotIn("UNLISTED_KEY", lib_platform.machine_environment())

    def test_a_missing_file_exports_nothing(self) -> None:
        self.assertEqual(self.exported_by_shell(), {})
        self.assertEqual(lib_platform.machine_environment(), dict(os.environ))

    def test_the_two_halves_list_the_same_keys(self) -> None:
        done = subprocess.run(
            ["bash", "-c", f'source "{SHELL_LIB}"; echo $PLATFORM_ENV_KEYS'],
            capture_output=True,
            text=True,
            env={**os.environ, "PATH": BASE_PATH},
            check=False,
        )
        self.assertEqual(done.stdout.split(), list(lib_platform.ENV_KEYS))
        self.assertEqual(tuple(done.stdout.split()), ENV_KEY_NAMES)

    def test_the_two_halves_agree_on_every_form(self) -> None:
        for text, env_value in (
            ("LD_LIBRARY_PATH=~/lib\n", "LD_LIBRARY_PATH=/other"),
            ("LD_LIBRARY_PATH=$HOME/lib\nGALLIUM_DRIVER='x y'\n", None),
            ("LIBGL_ALWAYS_SOFTWARE=\n# GALLIUM_DRIVER=no\n", None),
            ("GALLIUM_DRIVER=a\nGALLIUM_DRIVER=b\n", "LIBGL_ALWAYS_SOFTWARE=0"),
        ):
            with self.subTest(text=text, env_value=env_value):
                for key in ENV_KEY_NAMES:
                    os.environ.pop(key, None)
                if env_value:
                    key, value = env_value.split("=", 1)
                    os.environ[key] = value
                self.env_file.write_text(text)
                python = {k: v for k, v in lib_platform.machine_environment().items() if k in ENV_KEY_NAMES and v}
                self.assertEqual(python, self.exported_by_shell())


class GodotTests(Environment):
    def shell_answer(self) -> str:
        done = subprocess.run(
            ["bash", "-c", f'source "{SHELL_LIB}"; platform_godot'],
            capture_output=True,
            text=True,
            env={**os.environ, "PATH": BASE_PATH},
            check=False,
        )
        return done.stdout.strip()

    def test_macos_defaults_to_the_application_bundle(self) -> None:
        os.environ["NAPPY_PLATFORM"] = "darwin"
        self.assertEqual(lib_platform.godot_default(), MAC_GODOT)
        self.assertEqual(lib_platform.godot_binary(), MAC_GODOT)

    def test_the_environment_wins_over_machine_env_which_wins_over_the_default(self) -> None:
        os.environ["NAPPY_PLATFORM"] = "darwin"
        self.env_file.write_text("GODOT=/from/file\n")
        self.assertEqual(lib_platform.godot_from_settings(), ("/from/file", str(self.env_file)))
        self.assertEqual(lib_platform.godot_binary(), "/from/file")
        os.environ["GODOT"] = "/from/env"
        self.assertEqual(lib_platform.godot_from_settings(), ("/from/env", "GODOT"))
        self.assertEqual(lib_platform.godot_binary(), "/from/env")

    def test_linux_looks_on_path_then_in_local_bin_then_gives_the_bare_word(self) -> None:
        path_dir, home = self.root / "bin", self.root / "home"
        (home / ".local" / "bin").mkdir(parents=True)
        path_dir.mkdir()
        with mock.patch.dict(os.environ, {"HOME": str(home), "PATH": str(path_dir)}):
            self.assertIsNone(lib_platform.godot_default())
            self.assertEqual(lib_platform.godot_binary(), "godot")
            local = home / ".local" / "bin" / "godot4"
            local.write_text("#!/bin/sh\n")
            local.chmod(0o755)
            self.assertEqual(lib_platform.godot_default(), str(local))
            on_path = path_dir / "godot"
            on_path.write_text("#!/bin/sh\n")
            on_path.chmod(0o755)
            self.assertEqual(lib_platform.godot_default(), str(on_path))

    def test_both_halves_give_the_same_binary(self) -> None:
        for platform, text, env_godot in (
            ("darwin", None, None),
            ("darwin", "GODOT=~/g/Godot\n", None),
            ("darwin", "GODOT=/from/file\n", "/from/env"),
            ("linux", "GODOT='/q r/godot'\n", None),
        ):
            with self.subTest(platform=platform, text=text, env_godot=env_godot):
                os.environ["NAPPY_PLATFORM"] = platform
                if env_godot:
                    os.environ["GODOT"] = env_godot
                else:
                    os.environ.pop("GODOT", None)
                if text is None:
                    self.env_file.unlink(missing_ok=True)
                else:
                    self.env_file.write_text(text)
                self.assertEqual(lib_platform.godot_binary(), self.shell_answer())


class MemoryTests(Environment):
    def write_meminfo(self, available_kb: int) -> None:
        path = self.root / "meminfo"
        path.write_text(MEMINFO.format(available=available_kb))
        os.environ["PLATFORM_MEMINFO"] = str(path)

    def test_linux_free_percent_is_available_over_total(self) -> None:
        self.write_meminfo(8192000)
        self.assertEqual(lib_platform.memory_free_percent(), 50)

    def test_linux_levels_follow_the_free_share(self) -> None:
        for available_kb, level in ((8192000, 1), (3000000, 1), (2000000, 2), (900000, 2), (700000, 4), (0, 4)):
            with self.subTest(available_kb=available_kb):
                self.write_meminfo(available_kb)
                self.assertEqual(lib_platform.memory_pressure_level(), level)

    def test_linux_without_meminfo_is_unknown_and_not_busy(self) -> None:
        os.environ["PLATFORM_MEMINFO"] = str(self.root / "missing")
        self.assertIsNone(lib_platform.memory_free_percent())
        self.assertIsNone(lib_platform.memory_pressure_level())

    def test_macos_reads_its_own_level_and_percentage(self) -> None:
        os.environ["NAPPY_PLATFORM"] = "darwin"
        answers = {"sysctl": "2\n", "memory_pressure": "System-wide memory free percentage: 57%\n"}
        with mock.patch.object(lib_platform, "run_command", side_effect=lambda *command: answers.get(command[0])):
            self.assertEqual(lib_platform.memory_pressure_level(), 2)
            self.assertEqual(lib_platform.memory_free_percent(), 57)
        with mock.patch.object(lib_platform, "run_command", return_value=None):
            self.assertIsNone(lib_platform.memory_pressure_level())
            self.assertIsNone(lib_platform.memory_free_percent())

    def test_the_free_percentage_is_parsed_from_memory_pressure(self) -> None:
        self.assertEqual(lib_platform.parse_free_percent("System-wide memory free percentage: 57%"), 57)
        self.assertIsNone(lib_platform.parse_free_percent("nothing"))


class ProcessListTests(Environment):
    def test_macos_sorts_with_bsd_r_and_linux_with_sort(self) -> None:
        os.environ["NAPPY_PLATFORM"] = "darwin"
        self.assertEqual(lib_platform.busiest_processes_command()[-1], "-r")
        os.environ["NAPPY_PLATFORM"] = "linux"
        self.assertEqual(lib_platform.busiest_processes_command()[-1], "--sort=-pcpu")

    def test_the_host_command_lists_processes(self) -> None:
        os.environ.pop("NAPPY_PLATFORM")
        text = lib_platform.run_command(*lib_platform.busiest_processes_command())
        self.assertIsNotNone(text)
        self.assertIn(str(os.getpid()), text or "")


if __name__ == "__main__":
    unittest.main()
