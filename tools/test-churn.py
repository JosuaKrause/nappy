#!/usr/bin/env python3
"""Prints how often each test file changes, against how often the modules it tests change.

The first measure of the test audit (.claude/skills/test-audit/SKILL.md): a count of commits per
test file and per module over a window, from `git log`, so two runs of the same history agree.
Every test file gets a count, paired with a module or not.

Which files are tests: tests/test_<x>.gd, tools/test_<x>.py and tools/test_<x>.sh, and in game/ every tests.rs,
every <x>_tests.rs and every Rust file under a folder named tests.

Which modules a test is paired with, by the first rule that finds one:
  name    tests/test_<x>.gd is paired with every src/**/<x>.gd, and a tools test with tools/<x>.py or
          tools/<x>.sh (a _ in <x> also as -); then the same with each word of <x> made singular
          (events_scheduler as event_scheduler). A Rust test is paired with the module it stands beside:
          x/tests.rs and x/tests/*.rs with x.rs, x/y_tests.rs with x/y.rs where there is one and else with x.rs,
          src/tests.rs with src/lib.rs, and a crate's own tests/ folder with every file of its src/, counted
          together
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

A finished programme (one conversion of every suite, in commits too small for --mass) can make up
most of a window's test commits, and then alone and both measure the programme, not a badly
formulated test. Two flags count around it:
  --exclude-subject REGEX  leaves out every commit whose subject matches the regular expression
                           (re.search, so a programme's record name is enough); the number left out
                           is printed
  --since DATE             starts the window on DATE (YYYY-MM-DD, that day included), after a
                           programme closes; with --days too the window starts at the later of the two

After the table the tool prints, for each commit that touched a flagged test, the classification
the judging step makes: the commit's subject, the lines changed in its test files, the test files
and the flagged tests it touched, the functions added and removed (a `func`, `def` or `fn` line, or a
shell `name() {` or `function name` line),
and the seed or golden names edited in place (a name containing seed or golden that a file's diff both
removes and adds an assignment to; a new constant counts nothing).
So the judge reads every such commit, not a sample; what a commit was for is still read from its
diff. --no-commits leaves the listing out.

Rows are printed for every test, most-changed first, with the smells it carries.

Read-only and offline. Exit status: 0 for any report; 2 for a bad argument or an unreadable history.

  uv run python tools/test-churn.py
  uv run python tools/test-churn.py --days 60 --top 0.05
  uv run python tools/test-churn.py --since 2026-11-20 --exclude-subject 'conversion|renamed-suites'
"""

from __future__ import annotations

import argparse
import datetime
import math
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RECORD = "\x1e"
FIELD = "\x1f"
HEADER_LINES = 40
DEFAULT_DAYS = 90
FUNC = re.compile(
    r"^[+-]\s*(?:(?:static\s+)?(?:func|def)\s|(?:pub(?:\([^)]*\))?\s+)?(?:const\s+)?fn\s|function\s+\w"
    r"|[A-Za-z_][\w-]*\s*\(\)\s*\{)"
)
SEED = re.compile(r"(?i)^[+-]\s*(?:(?:const|var|let(?:\s+mut)?)\s+)?(\w*(?:seed|golden)\w*)\s*(?::[^=]*)?=(?!=)")
TEST_PATHS = (
    "tests/test_*.gd",
    "tools/test_*.py",
    "tools/test_*.sh",
    "game/crates/*/tests.rs",
    "game/crates/*_tests.rs",
    "game/crates/*/tests/*.rs",
)


@dataclass(frozen=True)
class Cutoffs:
    test: int
    alone: int
    module: int


@dataclass(frozen=True)
class Commit:
    sha: str
    subject: str
    lines: dict[str, int]

    @property
    def files(self) -> frozenset[str]:
        return frozenset(self.lines)


@dataclass(frozen=True)
class Window:
    """What a read of the history kept and what it left out, and why."""

    commits: list[Commit]
    mass: int
    excluded: int


@dataclass(frozen=True)
class Classified:
    commit: Commit
    flagged: tuple[str, ...]
    test_files: int
    test_lines: int
    funcs_added: int
    funcs_removed: int
    seeds: int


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


def window_start(days: int | None, since: datetime.date | None) -> datetime.datetime:
    """The window's first moment: --days back from now, or --since's day, the later of the two."""
    starts = []
    if days is not None or since is None:
        starts.append(datetime.datetime.now().astimezone() - datetime.timedelta(days=days or DEFAULT_DAYS))
    if since is not None:
        starts.append(datetime.datetime.combine(since, datetime.time.min).astimezone())
    return max(starts)


def commits(start: datetime.datetime, mass: int, exclude: re.Pattern[str] | None, root: Path) -> Window:
    """The window's first-parent commits with their lines changed per file, less those left out."""
    out = subprocess.run(
        [
            "git",
            "log",
            "--first-parent",
            "--diff-merges=first-parent",
            "--no-renames",
            f"--since={start.isoformat()}",
            "--numstat",
            f"--format={RECORD}%H{FIELD}%s",
        ],
        cwd=root,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    kept: list[Commit] = []
    dropped = 0
    excluded = 0
    for block in out.split(RECORD)[1:]:
        head, *rows = block.splitlines()
        sha, _, subject = head.partition(FIELD)
        lines: dict[str, int] = {}
        for row in rows:
            parts = row.split("\t", 2)
            if len(parts) == 3:
                added, deleted, path = parts
                lines[path] = (int(added) + int(deleted)) if added.isdigit() and deleted.isdigit() else 0
        if exclude is not None and exclude.search(subject):
            excluded += 1
        elif len(lines) > mass:
            dropped += 1
        else:
            kept.append(Commit(sha, subject, lines))
    return Window(kept, dropped, excluded)


def tracked(root: Path) -> list[str]:
    out = subprocess.run(["git", "ls-files"], cwd=root, capture_output=True, text=True, check=True).stdout
    return out.splitlines()


def rust_test(f: str) -> bool:
    parts = Path(f).parts
    # game/crates/<crate>/ and then src/ or tests/.
    if parts[:2] != ("game", "crates") or not f.endswith(".rs"):
        return False
    return "tests" in parts[3:-1] or parts[-1] == "tests.rs" or parts[-1].endswith("_tests.rs")


def is_test(f: str) -> bool:
    name = Path(f).name
    if f.startswith("game/"):
        return rust_test(f)
    if f.startswith("tests/"):
        return f.count("/") == 1 and re.fullmatch(r"test_.*\.gd", name) is not None
    return f.startswith("tools/") and f.count("/") == 1 and re.fullmatch(r"test_.*\.(py|sh)", name) is not None


def is_module_file(f: str) -> bool:
    if f.startswith("game/crates/"):
        return f.endswith(".rs") and Path(f).parts[3:4] == ("src",) and not rust_test(f)
    return f.startswith("src/") or (f.startswith("tools/") and f.count("/") == 1 and not is_test(f))


def beside(test: str, files: list[str]) -> tuple[str, ...]:
    """The modules a Rust test stands beside: the file of the folder it is in, or a crate's whole source."""
    parts = Path(test).parts
    crate, rest = "/".join(parts[:3]), parts[3:]
    if rest[0] == "tests":
        return tuple(f for f in files if is_module_file(f) and f.startswith(f"{crate}/src/"))
    under = rest[: rest.index("tests")] if "tests" in rest[:-1] else rest[:-1]
    folder = "/".join((crate, *under))
    names = (f"{folder}/lib.rs",) if under == ("src",) else (f"{folder}.rs", f"{folder}/mod.rs")
    if rest[-1].endswith("_tests.rs"):
        own = f"{folder}/{rest[-1].removesuffix('_tests.rs')}.rs"
        names = (own,) if own in files else names
    return tuple(f for f in files if f in names)


def by_name(test: str, files: list[str]) -> tuple[str, ...]:
    if test.startswith("game/"):
        return beside(test, files)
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


@dataclass(frozen=True)
class Report:
    rows: list[Row]
    cut: Cutoffs
    window: Window
    start: datetime.datetime


def measure(
    start: datetime.datetime, top: float, mass: int, root: Path, exclude: re.Pattern[str] | None = None
) -> Report:
    window = commits(start, mass, exclude, root)
    sets = [c.files for c in window.commits]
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
    return Report(rows, cut, window, start)


def parameter_line(line: str) -> bool:
    """A line of a signature's parameters, not an assignment: it ends in a comma or closes a bracket it never opened."""
    return line.rstrip().endswith(",") or line.count(")") > line.count("(")


def count_patch(patch: str) -> tuple[int, int, int]:
    """The functions added and removed, and the seed or golden names edited in place, in one commit's diff.

    A function is a `func` or `def` line or a shell `name() {` or `function name` line. A name is edited
    in place when one file's diff removes an assignment to it and adds one, a changed value (a parameter line
    of a signature is no assignment); a name only added or only removed is a new constant or a dropped one
    and counts nothing.
    """
    added = removed = seeds = 0
    gone: set[str] = set()
    came: set[str] = set()
    for line in [*patch.splitlines(), "diff --git"]:
        if line.startswith("diff --git"):
            seeds += len(gone & came)
            gone, came = set(), set()
        elif line[:1] in "+-" and not line.startswith(("+++", "---")):
            if FUNC.match(line):
                added, removed = (added + 1, removed) if line[0] == "+" else (added, removed + 1)
            if (m := SEED.match(line)) is not None and not parameter_line(line):
                (came if line[0] == "+" else gone).add(m.group(1))
    return added, removed, seeds


def patches(start: datetime.datetime, root: Path) -> dict[str, str]:
    """Every window commit's diff of the test files, from one `git log -p` pass."""
    out = subprocess.run(
        [
            "git",
            "log",
            "--first-parent",
            "--diff-merges=first-parent",
            "--no-renames",
            f"--since={start.isoformat()}",
            "-p",
            "-U0",
            f"--format={RECORD}%H",
            "--",
            *TEST_PATHS,
        ],
        cwd=root,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    found = {}
    for block in out.split(RECORD)[1:]:
        sha, _, patch = block.partition("\n")
        found[sha] = patch
    return found


def classify(report: Report, root: Path) -> list[Classified]:
    """Every counted commit that touched a flagged test, with what the judging step reads first."""
    flagged = {r.test for r in report.rows if r.smells(report.cut)}
    patch_of = patches(report.start, root)
    found = []
    for commit in report.window.commits:
        tests = sorted(f for f in commit.files if is_test(f))
        hit = tuple(t for t in tests if t in flagged)
        if not hit:
            continue
        added, removed, seeds = count_patch(patch_of.get(commit.sha, ""))
        found.append(Classified(commit, hit, len(tests), sum(commit.lines[t] for t in tests), added, removed, seeds))
    return found


def cell(text: str) -> str:
    return text.replace("|", "/")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog="test-churn.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--days", type=int, help=f"the window, in days back from now (default {DEFAULT_DAYS})")
    parser.add_argument(
        "--since", help="the window starts on this day, YYYY-MM-DD, included (after a programme closes)"
    )
    parser.add_argument("--top", type=float, default=0.1, help="the share of each count that is often (default 0.1)")
    parser.add_argument("--mass", type=int, default=50, help="a commit touching more files is left out (default 50)")
    parser.add_argument("--exclude-subject", metavar="REGEX", help="leave out the commits whose subject matches")
    parser.add_argument("--no-commits", action="store_true", help="do not list the commits that touched a flagged test")
    args = parser.parse_args(argv)
    if (args.days is not None and args.days < 1) or args.mass < 1 or not 0 < args.top <= 1:
        parser.error("--days and --mass are each at least 1, and --top is above 0 and at most 1")
    since = None
    if args.since is not None:
        try:
            since = datetime.date.fromisoformat(args.since)
        except ValueError:
            parser.error("--since is a day, YYYY-MM-DD")
    exclude = None
    if args.exclude_subject is not None:
        try:
            exclude = re.compile(args.exclude_subject)
        except re.error as e:
            parser.error(f"--exclude-subject is not a regular expression: {e}")
    start = window_start(args.days, since)
    try:
        report = measure(start, args.top, args.mass, ROOT, exclude)
        listing = [] if args.no_commits else classify(report, ROOT)
    except (subprocess.CalledProcessError, OSError) as e:
        print(f"test-churn.py: cannot read the git history: {e}", file=sys.stderr)
        return 2
    rows, cut, window = report.rows, report.cut, report.window
    print(
        f"window: from {start.date().isoformat()}; commits counted: {len(window.commits)}; "
        f"left out as mass (more than {args.mass} files): {window.mass}; "
        f"left out by --exclude-subject: {window.excluded}"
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
    if not args.no_commits:
        print()
        print(f"commits that touched a flagged test: {len(listing)}")
        print(
            "| commit | subject | test lines | test files | flagged tests touched | funcs +/- | seed or golden edited |"
        )
        print("|---|---|---|---|---|---|---|")
        for c in listing:
            print(
                f"| {c.commit.sha[:9]} | {cell(c.commit.subject)} | {c.test_lines} | {c.test_files} | "
                f"{', '.join(c.flagged)} | +{c.funcs_added}/-{c.funcs_removed} | {c.seeds} |"
            )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
