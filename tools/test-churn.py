#!/usr/bin/env python3
"""Prints how often each test file changes, against how often the module it is named for does.

The first measure of the test audit (.claude/skills/test-audit/SKILL.md): a count of commits per
test file and per module over a window, from `git log`, so two runs of the same history agree.

Which files are tests, and which are their modules (a test is named for one module,
.claude/skills/writing-tests/SKILL.md):
  tests/test_<x>.gd   the module is every src/**/<x>.gd
  tools/test_<x>.py   the module is tools/<x>.py, or tools/<x with _ as ->.py or .sh
  tools/test_<x>.sh   the same
A test whose module is found nowhere is "unmapped": it has no churn smell here, and the audit reads
it by hand. A module is found by its name alone, never by what a test imports.

How a commit is counted: every non-merge commit in the window counts once for each file it
touches, except a commit touching more than --mass files, which is a rename, a formatting sweep or
a bulk edit and says nothing about one test; those are left out of every count and their number is
printed. History here is squash-merged, so one commit is one pull request. Renames are not followed
(a renamed file counts under its new name), so a test moved inside the window shows only its new life.

Two smells, each a count against --often:
  alone   the test changed in --often commits or more that did not touch its module: the test is
          badly formulated, or it reads something other than the module it is named for.
  both    the test and its module each changed in --often commits or more: the test is bound to the
          implementation, or the module is unsettled. Which one to fix is a reading of the diffs.
A test can carry both. The default window (--days 90) and --often (5, a change a fortnight) are
this tool's own choice, nobody's rule; the report states them.

By default only flagged tests are printed, worst first; --all prints every mapped test.

Read-only and offline. Exit status: 0 for any report; 2 for a bad argument or an unreadable history.

  uv run python tools/test-churn.py
  uv run python tools/test-churn.py --days 60 --often 4 --all
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RECORD = "\x1e"


@dataclass(frozen=True)
class Row:
    test: str
    modules: tuple[str, ...]
    test_commits: int
    alone: int
    module_commits: int

    def smells(self, often: int) -> list[str]:
        found = []
        if self.alone >= often:
            found.append("alone")
        if self.test_commits >= often and self.module_commits >= often:
            found.append("both")
        return found


def commits(days: int, mass: int, root: Path) -> tuple[list[frozenset[str]], int]:
    """The file sets of the window's non-merge commits, and how many mass commits were left out."""
    out = subprocess.run(
        [
            "git",
            "log",
            "--no-merges",
            "--no-renames",
            f"--since={days} days ago",
            "--name-only",
            f"--format={RECORD}%H",
        ],
        cwd=root,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    kept: list[frozenset[str]] = []
    dropped = 0
    for block in out.split(RECORD)[1:]:
        files = frozenset(line for line in block.splitlines()[1:] if line)
        if len(files) > mass:
            dropped += 1
        else:
            kept.append(files)
    return kept, dropped


def tracked(root: Path) -> list[str]:
    out = subprocess.run(["git", "ls-files"], cwd=root, capture_output=True, text=True, check=True).stdout
    return out.splitlines()


def is_test(f: str) -> bool:
    name = Path(f).name
    if f.startswith("tests/"):
        return f.count("/") == 1 and re.fullmatch(r"test_.*\.gd", name) is not None
    return f.startswith("tools/") and f.count("/") == 1 and re.fullmatch(r"test_.*\.(py|sh)", name) is not None


def modules_of(test: str, files: list[str]) -> tuple[str, ...]:
    """The tracked files a test is named for, by name alone."""
    stem = Path(test).stem.removeprefix("test_")
    if test.startswith("tests/"):
        return tuple(f for f in files if f.startswith("src/") and Path(f).name == f"{stem}.gd")
    names = {f"{stem}.py", f"{stem.replace('_', '-')}.py", f"{stem}.sh", f"{stem.replace('_', '-')}.sh"}
    return tuple(
        f for f in files if f.startswith("tools/") and f.count("/") == 1 and Path(f).name in names and f != test
    )


def measure(days: int, mass: int, root: Path) -> tuple[list[Row], list[str], int, int]:
    sets, dropped = commits(days, mass, root)
    files = tracked(root)
    rows: list[Row] = []
    unmapped: list[str] = []
    for test in sorted(f for f in files if is_test(f)):
        modules = modules_of(test, files)
        if not modules:
            unmapped.append(test)
            continue
        with_test = [s for s in sets if test in s]
        alone = sum(1 for s in with_test if not any(m in s for m in modules))
        rows.append(Row(test, modules, len(with_test), alone, sum(1 for s in sets if any(m in s for m in modules))))
    return rows, unmapped, dropped, len(sets)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog="test-churn.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--days", type=int, default=90, help="the window, in days back from now (default 90)")
    parser.add_argument("--often", type=int, default=5, help="commits that make a change often (default 5)")
    parser.add_argument("--mass", type=int, default=50, help="a commit touching more files is left out (default 50)")
    parser.add_argument("--all", action="store_true", help="print every mapped test, not only the flagged")
    args = parser.parse_args(argv)
    if args.days < 1 or args.often < 1 or args.mass < 1:
        parser.error("--days, --often and --mass are each at least 1")
    try:
        rows, unmapped, dropped, counted = measure(args.days, args.mass, ROOT)
    except (subprocess.CalledProcessError, OSError) as e:
        print(f"test-churn.py: cannot read the git history: {e}", file=sys.stderr)
        return 2
    print(
        f"window: last {args.days} days; often: {args.often} commits; commits counted: {counted}; "
        f"left out as mass (more than {args.mass} files): {dropped}"
    )
    shown = [r for r in rows if args.all or r.smells(args.often)]
    shown.sort(key=lambda r: (-len(r.smells(args.often)), -r.test_commits, r.test))
    print("| test | smell | test commits | of them without the module | module commits | module |")
    print("|---|---|---|---|---|---|")
    for r in shown:
        smell = "+".join(r.smells(args.often)) or "-"
        print(f"| {r.test} | {smell} | {r.test_commits} | {r.alone} | {r.module_commits} | {', '.join(r.modules)} |")
    flagged = sum(1 for r in rows if r.smells(args.often))
    print(f"mapped tests: {len(rows)}; flagged: {flagged}; unmapped: {len(unmapped)}")
    if args.all:
        for t in unmapped:
            print(f"unmapped: {t}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
