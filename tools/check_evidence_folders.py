#!/usr/bin/env python3
"""Fails an evidence folder that has no README or manifest, and a README whose footprint line states a
number of files that is not the folder's.

`docs/evidence/` holds one folder per piece of evidence, directly under it (`archive/` and the loose
files at its top are not folders of this kind). Two things about a folder are checkable without
reading the evidence:

- **a README or manifest**: a folder named for a day on or after RULE_DATE, the day the rule that a
  new evidence folder carries one landed (session-captures, "Where new evidence goes"), holds a
  `README.md`, a `GENERATION.md` or a `manifest.md`, `manifest.json` or `manifest.txt` at its top. A folder
  with no date in its name cannot be dated and is not judged.
- **its footprint**: a line of `README.md` that says "footprint" and then "N files" (a digit or a
  number word) states the folder's file count, which is the number of files under the folder, or
  that number less the README. A count after "about", "roughly", "around", "nearly", "almost",
  "some", "over" or "under" is an estimate and is not read; a count for a part of the folder ("of
  its 40 files, 12 are kept") is not on a footprint line and is not read.

The size of a file and the revision a README names are not checked: no written rule gives a size,
and a revision named by a README is on a branch that was squash-merged and deleted as often as not,
so whether it is fetchable depends on the clone that asks.

The folders are read from git (the index, plus files not ignored), never from the disk alone:
`docs/evidence/` is absent from an agent's sparse worktree and from CI's `gates` job, where a check
of the disk would pass for want of anything to read. A README is read from the disk when it is
there, else from the index.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_evidence_folders.py
  uv run python tools/check_evidence_folders.py docs/evidence/some-folder-2026-12-01
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EVIDENCE = "docs/evidence"
RULE_DATE = "2026-10-03"
ACCEPTED = re.compile(r"^(README\.md|GENERATION\.md|manifest\.(md|json|txt))$", re.IGNORECASE)
DATE = re.compile(r"(\d{4}-\d{2}-\d{2})")
NUMBERS = {
    "one": 1,
    "two": 2,
    "three": 3,
    "four": 4,
    "five": 5,
    "six": 6,
    "seven": 7,
    "eight": 8,
    "nine": 9,
    "ten": 10,
    "eleven": 11,
    "twelve": 12,
    "thirteen": 13,
    "fourteen": 14,
    "fifteen": 15,
    "sixteen": 16,
    "seventeen": 17,
    "eighteen": 18,
    "nineteen": 19,
    "twenty": 20,
}
FILES = re.compile(r"\b(\d[\d,]*|" + "|".join(NUMBERS) + r")\s+files\b", re.IGNORECASE)
ESTIMATE = re.compile(r"(?:about|roughly|around|nearly|almost|some|over|under|~)\s*$", re.IGNORECASE)


def tracked_files(root: Path) -> list[str]:
    """Every file under docs/evidence/ of the checkout: in the index, or untracked and not ignored."""
    found: set[str] = set()
    for flags in (["--cached"], ["--others", "--exclude-standard"]):
        try:
            listed = subprocess.run(
                ["git", "-C", str(root), "ls-files", *flags, "--", EVIDENCE],
                capture_output=True,
                text=True,
                check=False,
            )
        except OSError:
            return sorted(p.relative_to(root).as_posix() for p in (root / EVIDENCE).rglob("*") if p.is_file())
        if listed.returncode != 0:
            return sorted(p.relative_to(root).as_posix() for p in (root / EVIDENCE).rglob("*") if p.is_file())
        found |= {line for line in listed.stdout.splitlines() if line}
    return sorted(found)


def footprint_lines(root: Path, readmes: list[str]) -> dict[str, list[tuple[int, str]]]:
    """The lines saying "footprint" of each README (relative to the root), numbered from 1.

    A README on the disk is read from it. The others are those of a sparse checkout, which leaves
    docs/evidence/ out and holds the files as blobs in the index only: one `git grep --cached` asks
    for them all, since a partial clone fetches the blobs a search needs in one batch where a read
    of each README would fetch them one by one.
    """
    found: dict[str, list[tuple[int, str]]] = {}
    absent: list[str] = []
    for rel in readmes:
        path = root / rel
        if path.is_file():
            lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
            found[rel] = [(n, line) for n, line in enumerate(lines, start=1) if "footprint" in line.lower()]
        else:
            absent.append(rel)
    if not absent:
        return found
    try:
        searched = subprocess.run(
            ["git", "-C", str(root), "grep", "--cached", "-I", "-n", "-i", "-e", "footprint", "--", *absent],
            capture_output=True,
            text=True,
            errors="replace",
            check=False,
        )
    except OSError:
        return found
    for rel in absent:
        found[rel] = []
    for hit in searched.stdout.splitlines():
        rel, _, rest = hit.partition(":")
        number, _, line = rest.partition(":")
        if rel in found and number.isdigit():
            found[rel].append((int(number), line))
    return found


def folders_of(files: list[str]) -> dict[str, list[str]]:
    """The files of each folder directly under docs/evidence/, but archive/, by the folder's name."""
    folders: dict[str, list[str]] = {}
    for rel in files:
        parts = rel.split("/")
        if len(parts) < 4 or parts[2] == "archive":
            continue
        folders.setdefault(parts[2], []).append(rel)
    return folders


def stated_count(line: str) -> int | None:
    """The number of files a footprint line states, or None when it states none or only an estimate."""
    if "footprint" not in line.lower():
        return None
    match = FILES.search(line)
    if match is None or ESTIMATE.search(line[: match.start()]):
        return None
    word = match.group(1).lower()
    return NUMBERS[word] if word in NUMBERS else int(word.replace(",", ""))


def check_folder(name: str, files: list[str], footprints: dict[str, list[tuple[int, str]]]) -> list[str]:
    """Every failure of the folder `name`, whose files (relative to the root) are `files`."""
    base = f"{EVIDENCE}/{name}/"
    top = [rel[len(base) :] for rel in files if "/" not in rel[len(base) :]]
    dated = DATE.search(name)
    failures: list[str] = []
    if dated and dated.group(1) >= RULE_DATE and not any(ACCEPTED.match(t) for t in top):
        failures.append(
            f"{EVIDENCE}/{name}: no README.md, GENERATION.md or manifest at the top of a folder dated {dated.group(1)}"
        )
    readme = base + "README.md"
    for number, line in footprints.get(readme, []):
        stated = stated_count(line)
        if stated is not None and stated not in (len(files), len(files) - 1):
            failures.append(
                f"{readme}:{number}: the footprint says {stated} files, the folder holds {len(files)}"
                f" ({len(files) - 1} without its README)"
            )
    return failures


def check(root: Path, only: list[str] | None = None) -> list[str]:
    """Every failure in the checkout at `root`, over the folders named in `only` or all of them."""
    folders = folders_of(tracked_files(root))
    names = sorted(folders)
    if only is not None:
        wanted = set(only)
        names = [name for name in names if name in wanted]
    readmes = [f"{EVIDENCE}/{name}/README.md" for name in names if f"{EVIDENCE}/{name}/README.md" in folders[name]]
    footprints = footprint_lines(root, readmes)
    failures: list[str] = []
    for name in names:
        failures += check_folder(name, folders[name], footprints)
    return failures


def folder_name(arg: str) -> str:
    """The evidence folder an argument names: a folder's name, its path, or the path of a file inside it."""
    text = arg.rstrip("/")
    if text.startswith(EVIDENCE + "/"):
        text = text[len(EVIDENCE) + 1 :]
    return text.split("/", 1)[0]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_evidence_folders.py",
        description="Fails an evidence folder directly under docs/evidence/ (not archive/) that is dated on or "
        "after " + RULE_DATE + " and has no README.md, GENERATION.md or manifest, and a README footprint line "
        "whose 'N files' is not the folder's file count. Reads the folders from git, so a sparse checkout "
        "reads the same as a full one. Given folders or files in them, reads only those folders.",
        epilog="example: uv run python tools/check_evidence_folders.py docs/evidence/some-folder-2026-12-01",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    parser.add_argument("paths", nargs="*", help="evidence folders (or files in them) to read (default: all)")
    args = parser.parse_args(argv)
    only = [folder_name(arg) for arg in args.paths] if args.paths else None
    failures = check(args.root.resolve(), only)
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_evidence_folders.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
