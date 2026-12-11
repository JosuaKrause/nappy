#!/usr/bin/env python3
"""Fails a doc that names, in backticks, a path of this repository that does not exist.

A sentence that names the file holding a thing is how a reader finds it, and a file that was
moved, renamed or deleted leaves every such sentence pointing at nothing, with no error anywhere.
This reads the governed docs `tools/check_test_paths.py` reads (`AGENTS.md`, `CLAUDE.md`,
`README.md`, every Markdown file under `.claude/skills/` and every top-level `docs/*.md` but
`docs/DECISIONS.md`) and fails every backticked token that is shaped like a path of this
repository and names no file or folder:

- **a path**: a first segment that is one of the repository's top-level folders (`src/`, `tests/`,
  `tools/`, `docs/`, `art/`, `assets/`, `scenes/`, `scene-recipes/`, `.claude/`, `.github/`), with or
  without `res://`, a trailing `:<line>` or `:<line>-<line>` read off, and a trailing `/` naming a folder;
- **a command**: a span with whitespace is read by its first word when that is a path or a bare file name
  (`tools/nope.sh --help`), and a `#fragment` is read off the end;
- **a bare file name** with an extension the repository uses (`.gd`, `.md`, `.py`, `.sh`, `.tscn`,
  `.json`, `.svg`), which names a file of that name at any depth.

Only a repository-shaped token is read, so a game term is never one. A token holding a placeholder
or a wildcard (`<name>`, `*`, `...`, `{a,b}`, `$`) names no file and is not read, nor is anything in a
fenced code block, nor is a line carrying `lint-allow` in an HTML comment (the one marker
`tools/lint.sh` has), nor is a token right after "new", "to be written" or "not yet written" on
its line, which names a file the sentence says is to come, nor one right after "no" (as in "No
`hal.gd`"), which says there is none, nor a bare name starting with `_` (`_b.gd`, the tail of a family of
names), nor a path git ignores (`assets/atlases/baked/`, `.claude/briefs/`): a local or generated file a doc may
name. A `tests/` path is also read by `tools/check_test_paths.py`; it fails here as well, with this check's message.

It does not read the decision records, the playtests, the queue (`docs/todo/`) or the review items
(`docs/review/`): a record or a playtest says what was true then, and a queue entry or a review
item may name a file that is not written yet. A file is taken to exist when it is on disk or
tracked by git (or untracked and not ignored), so a sparse checkout reads the same as a full one.
Identifiers (`Class.method`, `func()`) are not read.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_doc_paths.py
  uv run python tools/check_doc_paths.py docs/EVENTS.md CLAUDE.md
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

import check_test_paths

ROOT = Path(__file__).resolve().parent.parent
FOLDERS = ("src", "tests", "tools", "docs", "art", "assets", "scenes", "scene-recipes", ".claude", ".github")
EXTENSIONS = (".gd", ".md", ".py", ".sh", ".tscn", ".json", ".svg")
SPAN = re.compile(r"`([^`\n]+)`")
FENCE = re.compile(r"^\s*(```|~~~)")
UNREAD = re.compile(r"[<>*{}$\[\]|]|\.\.\.|…")
LINE_SUFFIX = re.compile(r":\d+(?:-\d+)?$")
NOT_YET = re.compile(r"(?:\bnew|\bno|to be written|not yet written)\W*$", re.IGNORECASE)


def known_files(root: Path) -> set[str]:
    """Every file of the checkout, relative to the root: tracked, untracked but not ignored, else on disk."""
    found: set[str] = set()
    ok = True
    for flags in (["--cached"], ["--others", "--exclude-standard"]):
        try:
            listed = subprocess.run(
                ["git", "-C", str(root), "ls-files", *flags], capture_output=True, text=True, check=False
            )
        except OSError:
            ok = False
            break
        if listed.returncode != 0:
            ok = False
            break
        found |= {line for line in listed.stdout.splitlines() if line}
    if not ok:
        found = {p.relative_to(root).as_posix() for p in root.rglob("*") if p.is_file()}
    return found


class Tree:
    """What exists in a checkout: its files, its folders and the bare names of its files."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.files = known_files(root)
        self.folders: set[str] = set()
        for rel in self.files:
            parts = rel.split("/")[:-1]
            for end in range(1, len(parts) + 1):
                self.folders.add("/".join(parts[:end]))
        self.names = {rel.rsplit("/", 1)[-1] for rel in self.files}

    def has_path(self, path: str) -> bool:
        """Whether `path` (relative to the root, a trailing slash for a folder) is a file, a folder or ignored."""
        bare = path.rstrip("/")
        if bare in self.files or bare in self.folders or (self.root / bare).exists():
            return True
        return self.ignored(path)

    def ignored(self, path: str) -> bool:
        """Whether git ignores `path`: a local or generated file, which a checkout need not hold."""
        try:
            done = subprocess.run(
                ["git", "-C", str(self.root), "check-ignore", "-q", "--", path],
                capture_output=True,
                check=False,
            )
        except OSError:
            return False
        return done.returncode == 0

    def has_name(self, name: str) -> bool:
        """Whether a file of this bare name exists at any depth."""
        return name in self.names or (self.root / name).exists()


def read_token(span: str) -> str | None:
    """The path a backticked span names, or None when the span is not shaped like a path of the repository.

    A span with whitespace is a command or a phrase: its first word is read when it is path-shaped
    (`tools/nope.sh --help`), and the rest is not. A `#fragment` is read off the end.
    """
    words = span.split()
    if not words:
        return None
    token = words[0]
    if token.startswith("res://"):
        token = token[len("res://") :]
    token = token.split("#", 1)[0]
    if not token or UNREAD.search(token):
        return None
    token = LINE_SUFFIX.sub("", token)
    first = token.split("/", 1)[0]
    if "/" in token and first in FOLDERS:
        return token
    if "/" not in token and token.lower().endswith(EXTENSIONS) and not token.startswith((".", "_")):
        return token
    return None


def check_file(tree: Tree, rel: str) -> list[str]:
    """Every backticked path in the file at `rel` that names nothing, as `path:line: message`."""
    failures: list[str] = []
    fenced = False
    text = (tree.root / rel).read_text(encoding="utf-8")
    for number, line in enumerate(text.splitlines(), start=1):
        if FENCE.match(line):
            fenced = not fenced
            continue
        if fenced or check_test_paths.ALLOW.search(line):
            continue
        for match in SPAN.finditer(line):
            token = read_token(match.group(1))
            if token is None or NOT_YET.search(line[: match.start()]):
                continue
            exists = tree.has_path(token) if "/" in token else tree.has_name(token)
            if not exists:
                failures.append(f"{rel}:{number}: {token} names no file or folder of the repository")
    return failures


def in_scope(rel: str) -> bool:
    """Whether the file at `rel` (relative to the root) is a doc this check reads."""
    return rel.endswith(".md") and check_test_paths.in_scope(rel)


def check(root: Path, files: list[str] | None = None) -> list[str]:
    """Every failure in the checkout at `root`, in `files` (relative to it) or in the whole scope."""
    tree = Tree(root)
    targets = [rel for rel in check_test_paths.scope(root) if in_scope(rel)]
    if files is not None:
        targets = [rel for rel in files if in_scope(rel)]
    failures: list[str] = []
    for rel in targets:
        failures += check_file(tree, rel)
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_doc_paths.py",
        description="Fails a backticked path of this repository (a top-level folder's path, or a bare file "
        "name with a repository extension) that names no file or folder, in the governed docs (AGENTS.md, "
        "CLAUDE.md, README.md, the skills, the top-level docs/*.md but DECISIONS.md). Given files, reads "
        "only those of them it covers. A line carrying lint-allow in an HTML comment is skipped.",
        epilog="example: uv run python tools/check_doc_paths.py docs/EVENTS.md",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    parser.add_argument("files", nargs="*", help="files to read, relative to the root (default: all it covers)")
    args = parser.parse_args(argv)
    root = args.root.resolve()
    missing = [rel for rel in args.files if not (root / rel).is_file()]
    if missing:
        for rel in missing:
            print(f"tools/check_doc_paths.py: no such file: {rel}", file=sys.stderr)
        return 2
    failures = check(root, args.files or None)
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_doc_paths.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
