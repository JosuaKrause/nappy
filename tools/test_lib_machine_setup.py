#!/usr/bin/env python3
"""Tests for tools/lib_machine_setup.py, the settings merge of tools/machine-setup.sh, and for what
tools/user-setup/ may hold: no path of one machine.

The pieces are merged into several settings files (none, only the player's own keys, the lines already
merged, a changed autoMode line, a statusLine of their own); the key order is kept, a second merge adds
nothing, and no output names the home folder of the machine that runs the test."""

from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

import lib_machine_setup as setup

TOOLS = Path(__file__).resolve().parent
USER_SETUP = TOOLS / "user-setup"
PIECES_FILE = USER_SETUP / "settings-pieces.json"
REPO = "~/projects/clone"

# A path only one machine has: a home folder's absolute path, or a fixed file in the system's temp folder
# (the status line once wrote its input to one). \`${TMPDIR:-/tmp}/x\` is the portable spelling and passes.
MACHINE_PATH = re.compile(r"(?<![\w.~-])(?:/Users/\w|/home/\w|/root/|/private/(?:tmp|var)/|/var/folders/|/tmp/)")

OWN_LINE = "**Primary use of Claude Code**: the player's own words about their own work"
OLD_REVIEW_LINE = "**PR review in nappy (~/old/place)**: an older text of the line"


def pieces() -> dict[str, Any]:
    loaded = json.loads(PIECES_FILE.read_text(encoding="utf-8"))
    assert isinstance(loaded, dict)
    return setup.fill(loaded, REPO)  # type: ignore[no-any-return]


def merged(settings: dict[str, Any], groups: frozenset[str] = frozenset(setup.GROUPS)) -> dict[str, Any]:
    return setup.merge(settings, pieces(), groups)[0]


def changes(settings: dict[str, Any], groups: frozenset[str] = frozenset(setup.GROUPS)) -> list[setup.Change]:
    return setup.merge(settings, pieces(), groups)[1]


class Merge(unittest.TestCase):
    def test_empty_settings_get_every_piece(self) -> None:
        result = merged({})
        self.assertEqual(result["statusLine"], pieces()["statusLine"])
        self.assertEqual(result["permissions"]["allow"], pieces()["permissions"]["allow"])
        self.assertEqual(result["autoMode"]["environment"][1:], pieces()["autoMode"]["environment"])
        self.assertEqual(result["autoMode"]["environment"][0], "$defaults")
        self.assertIn(REPO, result["autoMode"]["environment"][1])
        self.assertEqual(len(result["autoMode"]["environment"]), 2)

    def test_the_players_own_keys_are_kept_in_their_order(self) -> None:
        own = {
            "model": "their-model",
            "env": {"A": "1"},
            "permissions": {"allow": ["Bash(ls)"], "defaultMode": "auto"},
            "skillOverrides": {"x": "off"},
            "autoMode": {"environment": [OWN_LINE]},
            "tui": "fullscreen",
        }
        result = merged(own)
        self.assertEqual(list(result)[: len(own)], list(own))
        self.assertEqual(result["model"], "their-model")
        self.assertEqual(result["env"], {"A": "1"})
        self.assertEqual(result["permissions"]["defaultMode"], "auto")
        self.assertEqual(result["permissions"]["allow"][0], "Bash(ls)")
        self.assertEqual(result["autoMode"]["environment"][0], OWN_LINE)
        self.assertEqual(result["tui"], "fullscreen")
        self.assertEqual(result["skillOverrides"], {"x": "off"})

    def test_the_input_is_not_mutated(self) -> None:
        own: dict[str, Any] = {"permissions": {"allow": ["Bash(ls)"]}}
        merged(own)
        self.assertEqual(own, {"permissions": {"allow": ["Bash(ls)"]}})

    def test_lines_already_merged_change_nothing(self) -> None:
        once = merged({"model": "m"})
        self.assertEqual(changes(once), [])
        self.assertEqual(merged(once), once)

    def test_a_second_merge_is_the_first(self) -> None:
        starts: list[dict[str, Any]] = [
            {},
            {"model": "m", "permissions": {"allow": ["Bash(ls)"]}},
            {"autoMode": {"environment": [OWN_LINE, OLD_REVIEW_LINE]}},
            {"statusLine": {"type": "command", "command": "their-own.sh"}},
        ]
        for start in starts:
            with self.subTest(start=start):
                once = merged(start)
                self.assertEqual(merged(once), once)
                self.assertEqual([c for c in changes(once) if c.action != "keep"], [])

    def test_a_changed_autoMode_line_is_replaced_where_it_stands(self) -> None:
        result = merged({"autoMode": {"environment": [OWN_LINE, OLD_REVIEW_LINE, "last"]}})
        environment = result["autoMode"]["environment"]
        self.assertEqual(environment[0], OWN_LINE)
        self.assertEqual(environment[1], pieces()["autoMode"]["environment"][0])
        self.assertEqual(environment[2], "last")
        self.assertEqual(len(environment), 3)
        self.assertEqual(
            [(c.path, c.action) for c in changes({"autoMode": {"environment": [OLD_REVIEW_LINE]}})].count(
                ("autoMode.environment", "replace")
            ),
            1,
        )

    def test_the_defaults_entry_is_a_listed_change_only_where_the_list_is_made(self) -> None:
        made = [c.text for c in changes({}) if c.path == "autoMode.environment"]
        self.assertEqual(made[0], "$defaults")
        own = [c.text for c in changes({"autoMode": {"environment": [OWN_LINE]}}) if c.path == "autoMode.environment"]
        self.assertNotIn("$defaults", own)

    def test_a_list_the_person_has_gets_no_defaults_token(self) -> None:
        for own in ([OWN_LINE], [], ["$defaults", OWN_LINE]):
            with self.subTest(own=own):
                environment = merged({"autoMode": {"environment": list(own)}})["autoMode"]["environment"]
                self.assertEqual(environment[:-1], own)
                self.assertEqual(environment[-1], pieces()["autoMode"]["environment"][0])

    def test_a_replaced_line_reports_its_old_text(self) -> None:
        replaced = [c for c in changes({"autoMode": {"environment": [OLD_REVIEW_LINE]}}) if c.action == "replace"]
        self.assertEqual([c.old for c in replaced], [OLD_REVIEW_LINE])
        self.assertEqual(replaced[0].text, pieces()["autoMode"]["environment"][0])

    def test_an_absent_autoMode_line_is_added_at_the_end(self) -> None:
        environment = merged({"autoMode": {"environment": [OWN_LINE]}})["autoMode"]["environment"]
        self.assertEqual(environment[0], OWN_LINE)
        self.assertEqual(len(environment), 2)

    def test_a_statusLine_of_their_own_is_left_and_reported(self) -> None:
        own = {"statusLine": {"type": "command", "command": "their-own.sh"}}
        self.assertEqual(merged(own)["statusLine"], own["statusLine"])
        kept = [c for c in changes(own) if c.path == "statusLine"]
        self.assertEqual([c.action for c in kept], ["keep"])

    def test_a_statusLine_with_more_keys_than_the_piece_is_the_piece(self) -> None:
        own = {"statusLine": {**pieces()["statusLine"], "refreshInterval": 5}}
        self.assertEqual([c for c in changes(own) if c.path == "statusLine"], [])
        self.assertEqual(merged(own)["statusLine"], own["statusLine"])

    def test_groups_apply_only_what_was_given_consent(self) -> None:
        plain_only = merged({}, frozenset({setup.GROUP_PLAIN}))
        self.assertIn("statusLine", plain_only)
        self.assertNotIn("permissions", plain_only)
        self.assertNotIn("autoMode", plain_only)
        permissions_only = merged({}, frozenset({setup.GROUP_PERMISSIONS}))
        self.assertNotIn("statusLine", permissions_only)
        self.assertIn("permissions", permissions_only)
        self.assertEqual({c.group for c in changes({}, frozenset())}, {setup.GROUP_PLAIN, setup.GROUP_PERMISSIONS})
        self.assertEqual(merged({}, frozenset()), {})

    def test_a_settings_value_of_the_wrong_kind_stops(self) -> None:
        wrong: list[dict[str, Any]] = [
            {"permissions": []},
            {"permissions": {"allow": "x"}},
            {"autoMode": {"environment": 3}},
        ]
        for bad in wrong:
            with self.subTest(bad=bad), self.assertRaises(setup.SettingsError):
                merged(bad)

    def test_no_output_holds_the_home_folder_of_this_machine(self) -> None:
        home = Path.home()
        prose = setup.repo_prose(home / "workspace" / "nappy", home)
        self.assertEqual(prose, "~/workspace/nappy")
        filled = setup.fill(json.loads(PIECES_FILE.read_text(encoding="utf-8")), prose)
        result = setup.merge({}, filled)
        self.assertNotIn(str(home), json.dumps(result[0]))
        self.assertNotIn(str(home), json.dumps([c._asdict() for c in result[1]]))

    def test_a_clone_outside_the_home_folder_is_named_absolutely(self) -> None:
        self.assertEqual(setup.repo_prose(Path("/srv/clone"), Path("/home/someone")), "/srv/clone")
        self.assertEqual(setup.repo_prose(Path("/home/someone"), Path("/home/someone")), "~")

    def test_the_identity_of_a_line_is_its_opening_words(self) -> None:
        self.assertEqual(setup.line_identity("**PR review in nappy (~/x)**: text"), "**PR review in nappy")
        self.assertEqual(setup.line_identity("no parenthesis"), "no parenthesis")


class Files(unittest.TestCase):
    def setUp(self) -> None:
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name) / ".claude" / "settings.json"

    def run_merge(self, *extra: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable,
                str(TOOLS / "lib_machine_setup.py"),
                "merge",
                "--settings",
                str(self.path),
                "--pieces",
                str(PIECES_FILE),
                "--repo",
                "/srv/clone",
                "--home",
                self.directory.name,
                *extra,
            ],
            capture_output=True,
            text=True,
            check=False,
        )

    def backups(self) -> list[Path]:
        return sorted(self.path.parent.glob("settings.json.bak-*"))

    def test_a_missing_file_is_made_with_no_backup(self) -> None:
        done = self.run_merge("--write", "--stamp", "t1")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.backups(), [])
        written = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertIn("/srv/clone", written["autoMode"]["environment"][1])

    def test_a_change_saves_the_old_file_once_and_a_second_run_changes_nothing(self) -> None:
        self.path.parent.mkdir()
        original = json.dumps({"model": "m", "tui": "x"}, indent=2) + "\n"
        self.path.write_text(original, encoding="utf-8")
        self.assertEqual(self.run_merge("--write", "--stamp", "t1").returncode, 0)
        self.assertEqual([b.name for b in self.backups()], ["settings.json.bak-t1"])
        self.assertEqual(self.backups()[0].read_text(encoding="utf-8"), original)
        after = self.path.read_text(encoding="utf-8")
        self.assertEqual(list(json.loads(after))[:2], ["model", "tui"])
        mtime = self.path.stat().st_mtime_ns
        self.assertEqual(self.run_merge("--write", "--stamp", "t2").returncode, 0)
        self.assertEqual(self.path.read_text(encoding="utf-8"), after)
        self.assertEqual(self.path.stat().st_mtime_ns, mtime)
        self.assertEqual(len(self.backups()), 1)

    def test_only_the_chosen_groups_are_written(self) -> None:
        self.assertEqual(self.run_merge("--write", "--groups", "plain").returncode, 0)
        written = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertEqual(list(written), ["statusLine"])

    def test_a_file_that_is_not_json_stops_with_its_position_and_is_left_alone(self) -> None:
        self.path.parent.mkdir()
        self.path.write_text('{\n  "model": "m",\n  oops\n}\n', encoding="utf-8")
        done = self.run_merge("--write")
        self.assertEqual(done.returncode, setup.EXIT_UNREADABLE)
        self.assertIn("line 3", done.stderr)
        self.assertEqual(self.path.read_text(encoding="utf-8"), '{\n  "model": "m",\n  oops\n}\n')
        self.assertEqual(self.backups(), [])

    def test_a_file_that_is_not_an_object_stops(self) -> None:
        self.path.parent.mkdir()
        self.path.write_text("[1]", encoding="utf-8")
        self.assertEqual(self.run_merge("--write").returncode, setup.EXIT_UNREADABLE)

    def test_an_unknown_group_is_refused(self) -> None:
        self.assertEqual(self.run_merge("--groups", "everything").returncode, 2)
        self.assertFalse(self.path.exists())

    def test_render_puts_the_clone_in_the_placeholder(self) -> None:
        template = Path(self.directory.name) / "t.js"
        template.write_text("R = '@NAPPY_REPO@';\n", encoding="utf-8")
        done = subprocess.run(
            [sys.executable, str(TOOLS / "lib_machine_setup.py"), "render", str(template), "--repo", "/srv/clone"],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(done.stdout, "R = '/srv/clone';\n")


class Templates(unittest.TestCase):
    def test_the_check_catches_a_path_of_one_machine(self) -> None:
        for bad in (
            "/Users/someone/work",
            "/home/someone/work",
            "> /tmp/statusline_input.json",
            "/private/var/x",
            "/var/folders/ab/c",
            "/root/x",
        ):
            with self.subTest(bad=bad):
                self.assertTrue(MACHINE_PATH.search(bad))
        for good in (
            '> "${TMPDIR:-/tmp}/statusline_input.json"',
            "~/.claude/statusline.sh",
            "@NAPPY_REPO@",
            "build/tmp/x",
            "a/home/b",
        ):
            with self.subTest(good=good):
                self.assertFalse(MACHINE_PATH.search(good))

    def test_no_template_holds_a_home_folder_or_a_fixed_temp_path(self) -> None:
        # tools/check_local_paths.py does not read tools/user-setup/, so this is where it is held.
        files = sorted(p for p in USER_SETUP.iterdir() if p.is_file())
        self.assertEqual([p.name for p in files], ["orchestrator-helpers.js", "settings-pieces.json", "statusline.sh"])
        for path in files:
            with self.subTest(path=path.name):
                self.assertEqual(MACHINE_PATH.findall(path.read_text(encoding="utf-8")), [])

    def test_the_only_placeholder_is_the_clone(self) -> None:
        for path in USER_SETUP.iterdir():
            found = set(re.findall(r"@[A-Z_]+@", path.read_text(encoding="utf-8")))
            self.assertLessEqual(found, {setup.PLACEHOLDER}, path.name)

    def test_the_pieces_name_only_the_common_set(self) -> None:
        loaded = json.loads(PIECES_FILE.read_text(encoding="utf-8"))
        self.assertEqual(sorted(loaded), ["autoMode", "permissions", "statusLine"])
        self.assertEqual(sorted(loaded["permissions"]), ["allow"])
        self.assertEqual(sorted(loaded["autoMode"]), ["environment"])
        self.assertEqual(loaded["statusLine"]["command"], "bash ~/.claude/statusline.sh")
        for rule in loaded["permissions"]["allow"]:
            self.assertTrue(rule.startswith("Bash(uv run python tools/agent-identity.py run claude-"), rule)
        for line in loaded["autoMode"]["environment"]:
            self.assertTrue(line.startswith("**PR review in nappy"), line)


if __name__ == "__main__":
    unittest.main()
