#!/usr/bin/env python3
"""The settings merge of tools/machine-setup.sh: the common pieces of the Claude Code user setup, merged
into a person's own `~/.claude/settings.json` without touching anything else in it.

The pieces are `tools/user-setup/settings-pieces.json`: the `statusLine`, the `permissions.allow` rules and
the `autoMode.environment` line that carry the player's standing permissions. A piece holds no path: the
placeholder `@NAPPY_REPO@` stands for the clone, and is written `~`-relative when the clone is under the
home folder (the player's settings name it that way) and as its absolute path otherwise.

The merge is by key and by the identity of the line:

- an `allow` rule is added when no equal string is there;
- an `autoMode.environment` line is found by its fixed opening words (the text before its first " (") and
  replaced in place when its text differs, added when it is absent;
- a `statusLine` that already says what the piece says is left, and one set to something else is left
  and reported, since its owner may have their own;
- a missing `autoMode.environment` is created as `["$defaults", <line>]`, so Claude Code's built-in entries stay;
  a list the person has is left alone apart from the one line;
- every other key, and the order of every key, is kept.

A change belongs to a group: `plain` (the status line) or `permissions` (the allow rules and the
autoMode line, a consent the caller asks for before writing it). `merge` prints the changes as JSON and,
with `--write`, writes the chosen groups, saving the old file as `settings.json.bak-<stamp>` beside it
only when something changes. A file that does not parse stops with its position and nothing is written.

This runs under the host's own `python3` (tools/machine-setup.sh calls it before any program is
installed), so it stays 3.9-compatible.

  python3 tools/lib_machine_setup.py render tools/user-setup/orchestrator-helpers.js --repo /path/to/clone
  python3 tools/lib_machine_setup.py merge --settings ~/.claude/settings.json \\
      --pieces tools/user-setup/settings-pieces.json --repo /path/to/clone --home ~
"""

from __future__ import annotations

import argparse
import copy
import json
import os
import shutil
import sys
from datetime import datetime
from pathlib import Path
from typing import Any, NamedTuple

PLACEHOLDER = "@NAPPY_REPO@"
GROUP_PLAIN = "plain"
GROUP_PERMISSIONS = "permissions"
GROUPS = (GROUP_PLAIN, GROUP_PERMISSIONS)
DEFAULTS_TOKEN = "$defaults"
EXIT_UNREADABLE = 4


class SettingsError(Exception):
    """A settings file that cannot be merged into; the message says where."""


class Change(NamedTuple):
    """One difference between a settings file and the pieces. `keep` is a report only: nothing is written."""

    group: str
    action: str  # add, replace or keep
    path: str
    text: str
    old: str = ""  # a replaced line's earlier text


def repo_prose(repo: Path, home: Path) -> str:
    """The clone as a settings line names it: `~/...` under the home folder, else its absolute path."""
    for base in (home, home.resolve()):
        for target in (repo, repo.resolve()):
            try:
                relative = target.relative_to(base)
            except ValueError:
                continue
            return "~" if str(relative) == "." else "~/" + relative.as_posix()
    return str(repo)


def fill(value: Any, repo_text: str) -> Any:
    """`value` with the placeholder replaced in every string it holds."""
    if isinstance(value, str):
        return value.replace(PLACEHOLDER, repo_text)
    if isinstance(value, list):
        return [fill(item, repo_text) for item in value]
    if isinstance(value, dict):
        return {key: fill(item, repo_text) for key, item in value.items()}
    return value


def line_identity(line: str) -> str:
    """The fixed opening words of an autoMode line: what comes before its first " (" (the whole line if none)."""
    return line.split(" (", 1)[0]


def load_settings(path: Path) -> dict[str, Any]:
    """The settings file as an object; {} when it is absent or blank. A file that is not JSON raises."""
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return {}
    if not text.strip():
        return {}
    try:
        loaded = json.loads(text)
    except json.JSONDecodeError as error:
        raise SettingsError(
            f"{path} is not valid JSON: line {error.lineno}, column {error.colno}: {error.msg}"
        ) from error
    if not isinstance(loaded, dict):
        raise SettingsError(f"{path} holds {type(loaded).__name__}, not a JSON object")
    return loaded


def _list_at(
    settings: dict[str, Any], outer: str, inner: str, *, create: bool, seed: tuple[str, ...] = ()
) -> list[Any]:
    """The list at settings[outer][inner]; empty when absent (made there, holding `seed`, when `create`)."""
    section = settings.get(outer)
    if section is None:
        if not create:
            return []
        section = settings[outer] = {}
    if not isinstance(section, dict):
        raise SettingsError(f"{outer} is not an object")
    items = section.get(inner)
    if items is None:
        if not create:
            return []
        items = section[inner] = list(seed)
    if not isinstance(items, list):
        raise SettingsError(f"{outer}.{inner} is not a list")
    return items


def _put_line(items: list[Any], line: str) -> tuple[str, str] | None:
    """Adds an autoMode line to `items`, or replaces the one with the same opening words.

    Returns the action and the replaced text, or None if the line is there."""
    identity = line_identity(line)
    found = next((i for i, item in enumerate(items) if isinstance(item, str) and item.startswith(identity)), None)
    if found is None:
        items.append(line)
        return "add", ""
    if items[found] == line:
        return None
    old = str(items[found])
    items[found] = line
    return "replace", old


def merge(
    settings: dict[str, Any], pieces: dict[str, Any], groups: frozenset[str] = frozenset(GROUPS)
) -> tuple[dict[str, Any], list[Change]]:
    """The settings with the pieces merged in for `groups`, and every change the pieces call for.

    `pieces` has its placeholder filled already. The changes of a group not in `groups` are listed and not
    applied, so one call plans everything and writes what the caller was given consent for.
    """
    merged = copy.deepcopy(settings)
    planned = copy.deepcopy(settings)  # every group applied: what the changes are measured against
    changes: list[Change] = []
    allowed = GROUP_PERMISSIONS in groups

    status_line = pieces.get("statusLine")
    if status_line is not None:
        current = merged.get("statusLine")
        if current is None:
            changes.append(Change(GROUP_PLAIN, "add", "statusLine", json.dumps(status_line)))
            if GROUP_PLAIN in groups:
                merged["statusLine"] = copy.deepcopy(status_line)
        elif not (isinstance(current, dict) and all(current.get(key) == value for key, value in status_line.items())):
            note = f"already set to {json.dumps(current)}; left as it is"
            changes.append(Change(GROUP_PLAIN, "keep", "statusLine", note))

    present = _list_at(planned, "permissions", "allow", create=True)
    for rule in pieces.get("permissions", {}).get("allow", []):
        if rule in present:
            continue
        present.append(rule)
        changes.append(Change(GROUP_PERMISSIONS, "add", "permissions.allow", rule))
        if allowed:
            _list_at(merged, "permissions", "allow", create=True).append(rule)

    # A list made here keeps Claude Code's built-in entries (trusted repos, source control) by naming them:
    # without "$defaults" a custom list replaces them. A list the person has is left as it is.
    lines = pieces.get("autoMode", {}).get("environment", [])
    auto_mode = planned.get("autoMode")
    if lines and not (isinstance(auto_mode, dict) and auto_mode.get("environment") is not None):
        # The list is made here, so the entry that keeps the built-in ones is a change to show, too.
        changes.append(Change(GROUP_PERMISSIONS, "add", "autoMode.environment", DEFAULTS_TOKEN))
    environment = _list_at(planned, "autoMode", "environment", create=True, seed=(DEFAULTS_TOKEN,))
    for line in lines:
        put = _put_line(environment, line)
        if put is None:
            continue
        changes.append(Change(GROUP_PERMISSIONS, put[0], "autoMode.environment", line, put[1]))
        if allowed:
            _put_line(_list_at(merged, "autoMode", "environment", create=True, seed=(DEFAULTS_TOKEN,)), line)
    return merged, changes


def write_settings(path: Path, merged: dict[str, Any], stamp: str) -> Path | None:
    """Writes `merged` over `path`, saving the old file as <name>.bak-<stamp> first; the backup, if any."""
    backup: Path | None = None
    indent = 2
    newline = "\n"
    if path.exists():
        old = path.read_text(encoding="utf-8")
        newline = "\n" if old.endswith("\n") or not old.strip() else ""
        for candidate in (f"{path.name}.bak-{stamp}", *(f"{path.name}.bak-{stamp}-{n}" for n in range(1, 100))):
            if not (path.parent / candidate).exists():
                backup = path.parent / candidate
                break
        if backup is None:
            raise SettingsError(f"no free backup name beside {path}")
        shutil.copy2(path, backup)
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.parent / f"{path.name}.tmp-{os.getpid()}"
    temporary.write_text(json.dumps(merged, indent=indent, ensure_ascii=False) + newline, encoding="utf-8")
    temporary.replace(path)
    return backup


def command_render(arguments: argparse.Namespace) -> int:
    """Prints a template with the placeholder replaced by the clone's path."""
    repo = Path(arguments.repo)
    text = repo_prose(repo, Path(arguments.home)) if arguments.prose else str(repo)
    sys.stdout.write(Path(arguments.file).read_text(encoding="utf-8").replace(PLACEHOLDER, text))
    return 0


def command_merge(arguments: argparse.Namespace) -> int:
    """Prints the changes the pieces call for as JSON; with --write, writes the chosen groups."""
    chosen = frozenset(name for name in arguments.groups.split(",") if name)
    unknown = chosen - frozenset(GROUPS)
    if unknown:
        print(
            f"lib_machine_setup: no such group: {', '.join(sorted(unknown))} (groups: {', '.join(GROUPS)})",
            file=sys.stderr,
        )
        return 2
    settings_path = Path(arguments.settings)
    try:
        settings = load_settings(settings_path)
        pieces = fill(
            json.loads(Path(arguments.pieces).read_text(encoding="utf-8")),
            repo_prose(Path(arguments.repo), Path(arguments.home)),
        )
        merged, changes = merge(settings, pieces, chosen)
        written = any(change.action != "keep" and change.group in chosen for change in changes)
        if arguments.write and written:
            write_settings(settings_path, merged, arguments.stamp or datetime.now().strftime("%Y%m%d-%H%M%S"))
    except SettingsError as error:
        print(f"lib_machine_setup: {error}", file=sys.stderr)
        return EXIT_UNREADABLE
    rows = [
        {**change._asdict(), "applied": arguments.write and change.group in chosen and change.action != "keep"}
        for change in changes
    ]
    print(json.dumps(rows))
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=__doc__.split("\n\n")[0], formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(dest="command", required=True)
    render = commands.add_parser("render", help="print a template with the placeholder replaced")
    render.add_argument("file")
    render.add_argument("--repo", required=True, help="the clone the placeholder stands for")
    render.add_argument(
        "--prose", action="store_true", help="write it ~-relative under --home, as a settings line does"
    )
    render.add_argument("--home", default=str(Path.home()))
    render.set_defaults(run=command_render)
    merge_command = commands.add_parser("merge", help="print the changes the pieces call for; --write makes them")
    merge_command.add_argument("--settings", required=True, help="the settings file (absent is empty)")
    merge_command.add_argument("--pieces", required=True)
    merge_command.add_argument("--repo", required=True)
    merge_command.add_argument("--home", default=str(Path.home()))
    merge_command.add_argument("--groups", default=",".join(GROUPS), help="the groups to apply (default: both)")
    merge_command.add_argument("--write", action="store_true")
    merge_command.add_argument("--stamp", default="", help="the backup's suffix (default: the time now)")
    merge_command.set_defaults(run=command_merge)
    return parser


def main(argv: list[str] | None = None) -> int:
    arguments = build_parser().parse_args(argv)
    return int(arguments.run(arguments))


if __name__ == "__main__":
    sys.exit(main())
