#!/usr/bin/env python3
"""Prints how often each test file changes, against how often the modules it tests change.

The first measure of the test audit (.claude/skills/test-audit/SKILL.md): a count of commits per
test file and per module over a window, from `git log`, so two runs of the same history agree.
Every test file gets a count, paired with a module or not.

Which files are tests: tests/test_<x>.gd, and tools/test_<x>.py and tools/test_<x>.sh.

Which modules a test is paired with, by the first rule that finds one:
  name    tests/test_<x>.gd is paired with every src/**/<x>.gd, and a tools test with tools/<x>.py or
          tools/<x>.sh (a _ in <x> also as -); then the same with each word of <x> made singular
          (events_scheduler as event_scheduler)
  header  the modules the suite's own leading comment names as what it tests (writing-tests asks a
          combined suite to say which and why): a backticked src/ path, a backticked <name>.gd, or a
          backticked class name (EventManager is event_manager.gd). A .gd suite is read from the first
          paragraph of its `##` header (up to the first bare `##` line) only, so a suite that
          names its module later (test_resistance_arrow.gd, test_heat.gd, test_barrier_stays.gd) is
          unpaired and the judging step pairs it by hand; it pairs only with src/ modules, never a
          tools/ script; a tools test is read from its first 40 lines. The churn of the modules is counted together
  none    the header names none: the suite is unpaired, and its own churn is still shown
The pairing is printed beside each test so a reader knows how far to trust it; it is never read
from what a test imports.

How a commit is counted: the history is read along main's first-parent line
(git log --first-parent --diff-merges=first-parent), so a pull request merged with a merge commit
counts once, as a squashed one does, and not once per commit of its branch. Each commit counts once
for each file it touches, except a commit touching more than --mass files, which is a rename, a
formatting sweep or a bulk edit and says nothing about one test; those are left out of every count
and their number is printed. Renames are not followed (a renamed file counts under its new name).

What "often" is is relative to this history, not a number of commits: a count is often when it is
within the top --top share of its kind (default 0.1, the top tenth): test commits across all tests,
test commits without the module across paired tests, module commits across paired modules. A cutoff
is at least 1 and ties at the cutoff are all flagged. The printed cutoffs say what that came to.
  often   the test changed in a top-share number of commits
  alone   the test changed in a top-share number of commits that did not touch its modules: the test
          reads something other than the modules it is paired with, or is badly formulated
  both    often, and its modules changed in a top-share number of commits too: the test is bound to
          the implementation, or the modules are unsettled; which one to fix is a reading of the diffs
The window (--days, default 90), the share (--top) and the cutoff (--mass, default 50) are this
tool's own choices, nobody's rule.

Rows are printed for every test, most-changed first, with the smells it carries.

Read-only and offline. Exit status: 0 for any report; 2 for a bad argument or an unreadable history.

  uv run python tools/test-churn.py
  uv run python tools/test-churn.py --days 60 --top 0.05
"""

from __future__ import annotations

import argparse
import math
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RECORD = "\x1e"
HEADER_LINES = 40


@dataclass(frozen=True)
class Cutoffs:
    test: int
    alone: int
    module: int


@dataclass(frozen=True)
class Row:
    test: str
    pairing: str
    modules: tuple[str, ...]
    test_commits: int
    alone: int
    module_commits: int

    def smells(self, cut: Cutoffs) -> list[str]:
        found = []
        often = self.test_commits >= cut.test
        if often:
            found.append("often")
        if self.modules and self.alone >= cut.alone:
            found.append("alone")
        if self.modules and often and self.module_commits >= cut.module:
            found.append("both")
        return found


def commits(days: int, mass: int, root: Path) -> tuple[list[frozenset[str]], int]:
    """The file sets of the window's first-parent commits, and how many mass commits were left out."""
    out = subprocess.run(
        [
            "git",
            "log",
            "--first-parent",
            "--diff-merges=first-parent",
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


def is_module_file(f: str) -> bool:
    return f.startswith("src/") or (f.startswith("tools/") and f.count("/") == 1 and not is_test(f))


def by_name(test: str, files: list[str]) -> tuple[str, ...]:
    stem = Path(test).stem.removeprefix("test_")
    singular = re.sub(r"(?<=[a-z])s(?=_|$)", "", stem)
    stems = {stem, stem.replace("_", "-"), singular, singular.replace("_", "-")}
    names = {f"{s}.{ext}" for s in stems for ext in (("gd",) if test.startswith("tests/") else ("py", "sh"))}
    return tuple(f for f in files if is_module_file(f) and f != test and Path(f).name in names)


def header_of(test: str, root: Path) -> list[str]:
    try:
        lines = (root / test).read_text(errors="replace").splitlines()
    except OSError:
        return []
    if test.endswith(".gd"):
        block: list[str] = []
        for line in lines:
            if not line.startswith("##"):
                if block:
                    break
                continue
            if line.strip() == "##" and block:
                break
            block.append(line)
        return block
    return lines[:HEADER_LINES]


def by_header(test: str, files: list[str], root: Path) -> tuple[str, ...]:
    found: set[str] = set()
    for line in header_of(test, root):
        for token in re.findall(r"`([^`]+)`", line):
            head = re.match(r"[A-Za-z0-9_./-]+", token)
            if head is None:
                continue
            word = head.group(0)
            if word.endswith("/") or word.startswith("tests/"):
                continue
            if re.fullmatch(r"[A-Z][A-Za-z0-9]*", word.split(".")[0]) and "/" not in word:
                word = re.sub(r"(?<!^)(?=[A-Z])", "_", word.split(".")[0]).lower() + ".gd"
            for f in files:
                if not is_module_file(f) or f == test or not (f == word or Path(f).name == Path(word).name):
                    continue
                if not test.endswith(".gd") or f.startswith("src/"):
                    found.add(f)
    return tuple(sorted(found))


def percentile_cutoff(counts: list[int], top: float) -> int:
    """The count at the edge of the top share of counts, at least 1."""
    if not counts:
        return 1
    ordered = sorted(counts, reverse=True)
    index = max(1, math.ceil(len(ordered) * top)) - 1
    return max(1, ordered[index])


def measure(days: int, top: float, mass: int, root: Path) -> tuple[list[Row], Cutoffs, int, int]:
    sets, dropped = commits(days, mass, root)
    files = tracked(root)
    rows: list[Row] = []
    for test in sorted(f for f in files if is_test(f)):
        modules = by_name(test, files)
        pairing = "name"
        if not modules:
            modules = by_header(test, files, root)
            pairing = "header"
        if not modules:
            pairing = "none"
        with_test = [s for s in sets if test in s]
        alone = sum(1 for s in with_test if not any(m in s for m in modules))
        module_commits = sum(1 for s in sets if any(m in s for m in modules))
        rows.append(Row(test, pairing, modules, len(with_test), alone if modules else 0, module_commits))
    paired = [r for r in rows if r.modules]
    cut = Cutoffs(
        percentile_cutoff([r.test_commits for r in rows], top),
        percentile_cutoff([r.alone for r in paired], top),
        percentile_cutoff([r.module_commits for r in paired], top),
    )
    return rows, cut, dropped, len(sets)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog="test-churn.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--days", type=int, default=90, help="the window, in days back from now (default 90)")
    parser.add_argument("--top", type=float, default=0.1, help="the share of each count that is often (default 0.1)")
    parser.add_argument("--mass", type=int, default=50, help="a commit touching more files is left out (default 50)")
    args = parser.parse_args(argv)
    if args.days < 1 or args.mass < 1 or not 0 < args.top <= 1:
        parser.error("--days and --mass are each at least 1, and --top is above 0 and at most 1")
    try:
        rows, cut, dropped, counted = measure(args.days, args.top, args.mass, ROOT)
    except (subprocess.CalledProcessError, OSError) as e:
        print(f"test-churn.py: cannot read the git history: {e}", file=sys.stderr)
        return 2
    print(
        f"window: last {args.days} days; commits counted: {counted}; "
        f"left out as mass (more than {args.mass} files): {dropped}"
    )
    print(
        f"often: top {args.top:g} of each count; cutoffs: test commits {cut.test}, "
        f"test commits without the module {cut.alone}, module commits {cut.module}"
    )
    rows.sort(key=lambda r: (-r.test_commits, r.test))
    print("| test | pairing | smell | test commits | without the modules | module commits | modules |")
    print("|---|---|---|---|---|---|---|")
    for r in rows:
        smell = "+".join(r.smells(cut)) or "-"
        paired = r.modules
        print(
            f"| {r.test} | {r.pairing} | {smell} | {r.test_commits} | "
            f"{r.alone if paired else '-'} | {r.module_commits if paired else '-'} | {', '.join(paired) or '-'} |"
        )
    flagged = sum(1 for r in rows if r.smells(cut))
    unpaired = sum(1 for r in rows if not r.modules)
    print(f"tests: {len(rows)}; flagged: {flagged}; unpaired: {unpaired}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
