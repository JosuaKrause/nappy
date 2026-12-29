#!/usr/bin/env python3
"""Sorts a pull request by the files it changes: queue-only, docs-only, touching code, or leaving the game's page be.

CI's first job runs this and every later job reads the four flags it sets, so which checks a pull
request gets is decided once, from its files, never from its title:

- **queue-only**: every file is under `docs/todo/`, `docs/review/` or `docs/playtests/`. It gets
  the queue update's mechanical checks (`tools/ci_queue_update.py`), and is docs-only as well.
- **docs-only**: every file is Markdown or under `docs/`. It skips every test of the game (the job `rust`, and
  the page, below) and runs every check of the repository's own consistency (bouncy-heron 20). The flag also says who
  writes on such a pull request (committing, "Who a commit and a pull request are from").
- **touches-code**: some file is under `game/` and is no Markdown. It is never docs-only, and it owes the queue its
  item (`tools/ci_code_pr_queue.py`).
- **skips-new-page**: no file is one the game's page is built from or tried by, so CI's `page` job is skipped.
  Those are `game/`, `art/`, `assets/` and what the job itself is made of (`PAGE_PARTS`): the workflow, its action,
  the scripts that build and sort, and the Python they run on. A Markdown file is none of them, so a pull request of
  documents alone always skips the page.

An empty diff is none of the four, so it runs everything. In CI the flags go to `GITHUB_OUTPUT` as
`queue_only`, `docs_only`, `touches_code` and `skips_new_page`, each `true` or `false`; anywhere
else they print.
"""

from __future__ import annotations

import argparse
import os
import sys
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_ci

QUEUE_FOLDERS = ("docs/todo", "docs/review", "docs/playtests")
# The game: its folder.
GAME_FOLDER = "game"
# What the game's page is built from: its code, its pictures and what the bake reads.
PAGE_INPUTS = (GAME_FOLDER, "art", "assets")
# What the `page` job itself is made of, outside those folders.
PAGE_PARTS = (
    ".github/workflows/ci.yml",
    ".github/actions/new-page",
    ".github/actions/web-browser-check",
    "tools/game.sh",
    "tools/lib_platform.sh",
    "tools/lib_disk_headroom.sh",
    "tools/lib_baker_cargo.sh",
    "tools/bake-atlases.sh",
    "tools/bake-without-godot",
    "tools/page-files.py",
    "tools/ci_classify.py",
    "tools/lib_ci.py",
    "icon.png",
    "pyproject.toml",
    "uv.lock",
    ".python-version",
)

EPILOG = """\
examples:
  uv run python tools/ci_classify.py
  uv run python tools/ci_classify.py --base origin/main --head feature-branch
"""


@dataclass(frozen=True)
class Flags:
    queue_only: bool
    docs_only: bool
    touches_code: bool
    skips_new_page: bool


def is_read_by_the_page(path: str) -> bool:
    if path.lower().endswith(".md"):
        return False
    return path in PAGE_PARTS or lib_ci.under(path, *PAGE_INPUTS, *PAGE_PARTS)


def is_doc(path: str) -> bool:
    return path.lower().endswith(".md") or lib_ci.under(path, "docs")


def is_code(path: str) -> bool:
    return lib_ci.under(path, GAME_FOLDER) and not path.lower().endswith(".md")


def classify(paths: list[str]) -> Flags:
    docs_only = bool(paths) and all(is_doc(path) for path in paths)
    return Flags(
        queue_only=docs_only and all(lib_ci.under(path, *QUEUE_FOLDERS) for path in paths),
        docs_only=docs_only,
        touches_code=any(is_code(path) for path in paths),
        skips_new_page=bool(paths) and not any(is_read_by_the_page(path) for path in paths),
    )


def kind(path: str) -> str:
    if is_code(path):
        return "code"
    if lib_ci.under(path, *QUEUE_FOLDERS):
        return "queue"
    if is_doc(path):
        return "docs"
    return "other"


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_classify.py",
        description=(
            "Lists the files a branch changes since it left BASE and sorts it: queue-only (every file under"
            " docs/todo/, docs/review/ or docs/playtests/), docs-only (every file Markdown or under docs/;"
            " no test of the game runs),"
            " touches-code (a file under game/ that is no Markdown)"
            " and skips-new-page (nothing the game's page is built from or tried by: game/, art/, assets/"
            " and what CI's page job is made of)."
            " Writes queue_only, docs_only, touches_code and skips_new_page to GITHUB_OUTPUT"
            " when CI sets it, and prints them. A rename counts as a deletion and an addition, and"
            " an empty diff is none of the four."
        ),
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("--base", default=lib_ci.DEFAULT_BASE, help="where the branch started (default origin/main)")
    parser.add_argument("--head", default="HEAD", help="the branch's tip (default HEAD)")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse(argv)
    try:
        paths = [change.path for change in lib_ci.changed_files(args.base, args.head)]
    except lib_ci.CiError as error:
        print(f"tools/ci_classify.py: {error}", file=sys.stderr)
        return 1
    flags = classify(paths)
    values = {
        "queue_only": flags.queue_only,
        "docs_only": flags.docs_only,
        "touches_code": flags.touches_code,
        "skips_new_page": flags.skips_new_page,
    }
    for path in paths:
        print(f"{kind(path):<26} {path}")
    lines = [f"{name}={'true' if value else 'false'}" for name, value in values.items()]
    print("\n".join(lines))
    output = os.environ.get("GITHUB_OUTPUT", "")
    if output:
        with Path(output).open("a", encoding="utf-8") as handle:
            handle.write("\n".join(lines) + "\n")
    verdict = (
        "queue-only: no test of the game runs, and the queue update's checks do"
        if flags.queue_only
        else "docs-only: no test of the game runs"
        if flags.docs_only
        else "the game's page is not built"
        if flags.skips_new_page
        else "every check runs"
    )
    lib_ci.write_summary(f"### What this pull request changes\n\n{len(paths)} file(s); {verdict}.\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
