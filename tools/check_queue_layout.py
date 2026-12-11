#!/usr/bin/env python3
"""Fails a queue entry whose README names an item file that is gone, and a queue file that narrates work done.

The queue (docs/todo/) holds open work only: an item is a file, and finishing it deletes the file
(CLAUDE.md, "No quest logs outside the decision records"). Two mistakes survive a review round
because nothing reads them, and this reads both in every file of every entry (docs/todo/<entry>/*.md):

- **a README that names an item file that does not exist**: a backticked bare name ending in .md that is
  not a file of the entry's folder and is no file anywhere else in the repository either (so a skill's
  SKILL.md or CLAUDE.md is not an item), or a backticked path docs/todo/<entry>/<name>.md into its own
  entry that does not exist. A name right after "new", "no", "to be written" or "not yet written" says the
  file is to come or is not there, and is not read.
- **a narration of work done**: a line opening with a status word followed by a colon, a dash, a full stop
  or a place (Built:, Done:, Merged in #123), or a sentence that says work was merged, built, landed,
  shipped, implemented, fixed or finished in a pull request, a branch or a PR number (built in #123,
  merged in PR 123, PR #123 merged, landed in the branch).

Let through, so that a true statement is not a hit: a sentence in a future or conditional sense ("to be
built", "once it is built", "nothing is built before", "if"), a sentence that carries a citation of the
player's words (inbox #N in <name>, <name> #N, PLAYTEST-N) or sits in a double-quoted string, a quote
block, a fenced block, and a line carrying lint-allow in an HTML comment (the one marker tools/lint.sh has).

Not checked: an item file the README does not name. Of the entries that have item files, most do not list
them (the README is prose, and a single item is the entry's own), so a file the README leaves out is the
usual case and not a lie. An entry with no item files left is not checked either: an entry may be filed
with a README and no item files, and an emptied entry cannot be told from one that never had any.

This runs under the host's own python3 (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_queue_layout.py
  uv run python tools/check_queue_layout.py docs/todo/2026-12-10-golden-owl/README.md
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

import check_doc_paths
import check_test_paths

ROOT = Path(__file__).resolve().parent.parent
SPAN = check_doc_paths.SPAN
FENCE = check_doc_paths.FENCE
NOT_YET = check_doc_paths.NOT_YET
ITEM_NAME = re.compile(r"[A-Za-z0-9._-]+\.md")
ENTRY_PATH = re.compile(r"docs/todo/([^/\s]+)/([^/\s]+\.md)")
STATUS = "Built|Done|Merged|Shipped|Landed|Implemented|Finished"
LEAD = re.compile(
    r"^\s*(?:(?:[-*]|\d+[.)])\s+)?(?:\*\*|\*|_)?(?:" + STATUS + r")(?:\*\*|\*|_)?"
    r"(?:\s*(?::|[—]|\.|-\s)|\s*$|\s+(?:in|into|by|via|on|at|as)\b)",
    re.IGNORECASE,
)
PAST = r"(?:merged|built|landed|shipped|implemented|fixed|finished)"
PLACE = (
    r"(?:(?:PR|pull request)\s*#?\d+\b|#\d{3,5}\b|(?:the\s+)?branch\b"
    r"|`(?:tooling|game|rules|docs|art|fix|feature|agent)[-/][a-z0-9/-]+`)"
)
DONE_IN = re.compile(r"\b" + PAST + r"\b[^.;]{0,40}?\b(?:in|by|via|as|into|from)\s+" + PLACE, re.IGNORECASE)
PR_DONE = re.compile(r"\b(?:PR|pull request)\s*#?\d+\b[^.;]{0,30}?\b" + PAST + r"\b", re.IGNORECASE)
FUTURE = re.compile(
    r"\b(?:to be|once|until|before|after|when|will|would|should|must|if|unless|not yet|nothing is)\b", re.IGNORECASE
)
CITATION = re.compile(
    r"#\d+\s+in\s+[a-z]+-[a-z]+|\b[a-z]+-[a-z]+\s+#?\d+\b|\bPLAYTEST-\d+|\b(?:inbox|finding)\s+#?\d+", re.IGNORECASE
)
QUOTED = re.compile(r"\"[^\"\n]*\"|“[^”\n]*”")
SENTENCE_END = re.compile(r"(?<=[.!?;])\s+")


def entry_files(root: Path) -> list[str]:
    """Every Markdown file of every queue entry, relative to the root."""
    todo = root / "docs" / "todo"
    if not todo.is_dir():
        return []
    return sorted(p.relative_to(root).as_posix() for p in todo.glob("*/*.md"))


def in_scope(rel: str) -> bool:
    """Whether the file at rel (relative to the root) is a file of a queue entry."""
    return rel.startswith("docs/todo/") and rel.count("/") == 3 and rel.endswith(".md")


def names_in(line: str) -> list[tuple[str, str]]:
    """Each item-file name a line's backticked spans give, as (entry or "", file name)."""
    found: list[tuple[str, str]] = []
    for match in SPAN.finditer(line):
        words = match.group(1).split()
        if not words:
            continue
        token = words[0].split("#", 1)[0]
        if NOT_YET.search(line[: match.start()]):
            continue
        own = ENTRY_PATH.fullmatch(token)
        if own:
            found.append((own.group(1), own.group(2)))
        elif ITEM_NAME.fullmatch(token) and token != "README.md":
            found.append(("", token))
    return found


def check_readme(root: Path, rel: str, anywhere: set[str]) -> list[str]:
    """Every item file the README at rel names that is gone, as path:line: message."""
    entry = rel.split("/")[2]
    folder = root / "docs" / "todo" / entry
    failures: list[str] = []
    fenced = False
    for number, line in enumerate((root / rel).read_text(encoding="utf-8").splitlines(), start=1):
        if FENCE.match(line):
            fenced = not fenced
            continue
        if fenced or check_test_paths.ALLOW.search(line):
            continue
        for owner, name in names_in(line):
            if owner and owner != entry:
                continue
            if (folder / name).is_file() or (not owner and name in anywhere):
                continue
            failures.append(f"{rel}:{number}: {name} is no item file of this entry (the file is gone)")
    return failures


def narrates(line: str) -> bool:
    """Whether the line says work was done in a pull request or a branch, or opens with a status word."""
    if line.lstrip().startswith(">"):
        return False
    if LEAD.match(line):
        return True
    for sentence in SENTENCE_END.split(QUOTED.sub("", line)):
        if FUTURE.search(sentence) or CITATION.search(sentence):
            continue
        if DONE_IN.search(sentence) or PR_DONE.search(sentence):
            return True
    return False


def check_narration(root: Path, rel: str) -> list[str]:
    """Every line of the file at rel that narrates work done, as path:line: message."""
    failures: list[str] = []
    fenced = False
    for number, line in enumerate((root / rel).read_text(encoding="utf-8").splitlines(), start=1):
        if FENCE.match(line):
            fenced = not fenced
            continue
        if fenced or check_test_paths.ALLOW.search(line):
            continue
        if narrates(line):
            failures.append(f"{rel}:{number}: narrates work done (the queue holds open work only)")
    return failures


def check(root: Path, files: list[str] | None = None) -> list[str]:
    """Every failure in the checkout at root, in files (relative to it) or in every file of the queue."""
    targets = entry_files(root)
    if files is not None:
        targets = [rel for rel in files if in_scope(rel)]
    anywhere = check_doc_paths.Tree(root).names
    failures: list[str] = []
    for rel in targets:
        if rel.endswith("/README.md"):
            failures += check_readme(root, rel, anywhere)
        failures += check_narration(root, rel)
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_queue_layout.py",
        description="Fails a queue entry's README that names, in backticks, an item file that is gone, and a "
        "line of any queue file (docs/todo/<entry>/*.md) that narrates work done: a leading status word "
        "(Built:, Done:, Merged in #N) or a sentence saying work was merged or built in a PR, a PR number or "
        "a branch. A future or conditional sense, a sentence citing the player's words, a quote and a line "
        "carrying lint-allow in an HTML comment are let through. Given files, reads only those in a queue entry.",
        epilog="example: uv run python tools/check_queue_layout.py docs/todo/2026-12-10-golden-owl/README.md",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    parser.add_argument("files", nargs="*", help="files to read, relative to the root (default: the whole queue)")
    args = parser.parse_args(argv)
    root = args.root.resolve()
    missing = [rel for rel in args.files if not (root / rel).is_file()]
    if missing:
        for rel in missing:
            print(f"tools/check_queue_layout.py: no such file: {rel}", file=sys.stderr)
        return 2
    failures = check(root, args.files or None)
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_queue_layout.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
