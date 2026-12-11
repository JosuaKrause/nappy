#!/usr/bin/env python3
"""Fails a committed doc that points at a file only one machine has.

A reader of the repository cannot open a path on the author's own disk, so a sentence that says
where something can be read has to name a file the repository holds (CLAUDE.md, "Notes belong in the
repo"; **playtest-feedback**: evidence a doc points at is copied into `docs/evidence/`). Nothing
else checked it. This reads the history and the docs and fails every place that names one of:

- an absolute path on a machine: `/Users/<name>`, `/private/tmp/`, `/private/var/`, `/var/folders/`
  and `/tmp/`;
- `$CLAUDE_JOB_DIR`, the folder of a job's scratch files;
- a file or folder inside `.claude/briefs/` (`.claude/briefs/designs/<name>.md`), which is git-ignored,
  the orchestrator's and local to its checkout. The folder's own name, written as the convention
  (`.claude/briefs/` with nothing after it), is not a pointer and is not read.

The scope is what a reader opens as a source: `README.md`, the top-level `docs/*.md` but
`docs/DECISIONS.md`, `docs/decisions/`, `docs/review/` and the queue's files (`docs/todo/<entry>/*.md`). It
does not read `CLAUDE.md`, the skills and their references, which teach these conventions; `docs/playtests/`,
which are the player's words as the note was written; nor `~/` anywhere (a path under `~` is no
machine path), since every `~/` the docs hold names where the game, a tool or the player's settings
keep their own files on a user's machine, which is the subject of the sentence and no pointer to read.
No check asks `git check-ignore` about a backticked path: measured over the scope, the only
git-ignored backticked paths were `.godot/`, a convention, and a `.claude/briefs/` path this check
already reads. A Markdown line carrying `lint-allow` in an HTML comment is a deliberate exception, as in
`tools/lint.sh`.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_local_paths.py
  uv run python tools/check_local_paths.py docs/decisions/2026-09-25-M204.md
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIPPED_DOCS = frozenset({"docs/DECISIONS.md"})
FOLDERS = ("docs/decisions", "docs/review")
QUEUE = "docs/todo"
# A machine's own path, a job's scratch folder, or a path into the briefs folder (a name after its
# slash, also when the line wraps there). The lookbehind keeps `build/tmp/` and `a.tmp/` out.
LOCAL = re.compile(
    r"(?<![\w.~-])(?:/Users/\w|/private/(?:tmp|var)/|/var/folders/|/tmp/)"
    r"|\$\{?CLAUDE_JOB_DIR\b"
    r"|(?<![\w.~-])\.claude/briefs/(?:[\w.-]|\n[ \t]*[\w.-]+/)"
)
ALLOW = re.compile(r"<!--[^>]*lint-allow")


def in_scope(rel: str) -> bool:
    """Whether the file at `rel` (relative to the root) is one this check reads."""
    if rel == "README.md":
        return True
    if not rel.endswith(".md") or rel in SKIPPED_DOCS:
        return False
    if rel.startswith("docs/") and rel.count("/") == 1:
        return True
    if rel.startswith(QUEUE + "/") and rel.count("/") == 3:
        return True
    return any(rel.startswith(folder + "/") and rel.count("/") == folder.count("/") + 1 for folder in FOLDERS)


def scope(root: Path) -> list[str]:
    """Every file this check reads in the checkout at `root`, relative to it."""
    found: list[str] = ["README.md"] if (root / "README.md").is_file() else []
    docs = root / "docs"
    if docs.is_dir():
        found += sorted(p.relative_to(root).as_posix() for p in docs.glob("*.md"))
    for folder in FOLDERS:
        base = root / folder
        if base.is_dir():
            found += sorted(p.relative_to(root).as_posix() for p in base.glob("*.md"))
    base = root / QUEUE
    if base.is_dir():
        found += sorted(p.relative_to(root).as_posix() for p in base.glob("*/*.md"))
    return [rel for rel in found if in_scope(rel)]


def check_file(root: Path, rel: str) -> list[str]:
    """Every local path in the file at `rel`, as `path:line: message`."""
    text = (root / rel).read_text(encoding="utf-8")
    lines = text.splitlines()
    failures: list[str] = []
    for match in LOCAL.finditer(text):
        number = text.count("\n", 0, match.start()) + 1
        if ALLOW.search(lines[number - 1]):
            continue
        tail = re.match(r"[^\s`'\")(,;]*", text[match.start() :].replace("\n", "")).group(0)  # type: ignore[union-attr]
        failures.append(f"{rel}:{number}: {tail} is a path only one machine has; name a file the repository holds")
    return failures


def check(root: Path, files: list[str] | None = None) -> list[str]:
    """Every failure in the checkout at `root`, in `files` (relative to it) or in the whole scope."""
    failures: list[str] = []
    targets = scope(root) if files is None else [rel for rel in files if in_scope(rel)]
    for rel in targets:
        failures += check_file(root, rel)
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_local_paths.py",
        description="Fails a path only one machine has (/Users/<name>, /tmp/, /private/tmp/, /private/var/, "
        "/var/folders/, $CLAUDE_JOB_DIR, a file inside the git-ignored .claude/briefs/) in README.md, the "
        "top-level docs/*.md but DECISIONS.md, docs/decisions/, docs/review/ and the queue's files. "
        "Given files, reads only those of them it covers.",
        epilog="example: uv run python tools/check_local_paths.py docs/decisions/2026-09-25-M204.md",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    parser.add_argument("files", nargs="*", help="files to read, relative to the root (default: all it covers)")
    args = parser.parse_args(argv)
    root = args.root.resolve()
    missing = [rel for rel in args.files if not (root / rel).is_file()]
    if missing:
        for rel in missing:
            print(f"tools/check_local_paths.py: no such file: {rel}", file=sys.stderr)
        return 2
    failures = check(root, args.files or None)
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_local_paths.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
