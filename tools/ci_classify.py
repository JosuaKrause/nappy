#!/usr/bin/env python3
"""Sorts a pull request by the files it changes: queue-only, docs-only, touching code, leaving the Godot game be,
or leaving the new game's page be.

CI's first job runs this and every later job reads the five flags it sets, so which checks a pull
request gets is decided once, from its files, never from its title:

- **queue-only**: every file is under `docs/todo/`, `docs/review/` or `docs/playtests/`. It gets
  the queue update's mechanical checks (`tools/ci_queue_update.py`), and is docs-only as well.
- **docs-only**: every file is Markdown or under `docs/`, and none of it is under `src/` or
  `tests/` or one of the files under `docs/` the game itself reads -- `docs/TELEMETRY.md` (its
  table of telemetry kinds is compared with the code), `docs/COSTS.md` (`tools/cost-table.sh
  --check` regenerates it and compares) and `docs/.gdignore`, which keeps Godot from importing
  `docs/` at all, so an edit to it changes what the boot check and the suite load. A `.gdignore` anywhere is
  read the same way. It skips every test of the game and runs every check of the repository's own
  consistency. Nothing else under `docs/` reaches Godot: the scripts and scenes under
  `docs/evidence/` are behind that `.gdignore` and run only when somebody names them by hand.
- **touches-code**: some file is under `src/` or `tests/`. It is never docs-only, so a pull request
  that changes the game can never skip the game's tests, and it owes the queue its item
  (`tools/ci_code_pr_queue.py`).
- **skips-old-game**: every file is a doc in the sense above or belongs to the new game in Rust
  (`game/` and the scripts of `tools/game.sh`), which nothing of the Godot game reads. Its tests are skipped,
  as on a docs-only pull request, which is always one of these. `game/.gdignore` is what keeps Godot
  out of `game/`, so a change to it runs everything, as any `.gdignore` does.

- **skips-new-page**: no file is one the new game's page is built from or tried by, so CI's `page` job is skipped.
  Those are `game/`, `art/`, `assets/` and what the job itself is made of (`PAGE_PARTS`): the workflow, its action,
  the scripts that build and sort, and the Python they run on. A Markdown file is none of them, so a pull request of
  documents alone always skips the page.

An empty diff is none of the five, so it runs everything. In CI the flags go to `GITHUB_OUTPUT` as
`queue_only`, `docs_only`, `touches_code`, `skips_old_game` and `skips_new_page`, each `true` or `false`; anywhere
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
CODE_FOLDERS = ("src", "tests")
# The new game in Rust: its folder, and the one command that checks it.
NEW_GAME_FOLDER = "game"
NEW_GAME_TOOLS = (
    "tools/game.sh",
    "tools/lib_game_crates.py",
    "tools/test_game.sh",
    "tools/test_lib_game_crates.py",
)
# Files under docs/ that the game or a check of it reads, so a change to one runs everything.
GAME_READS = ("docs/TELEMETRY.md", "docs/COSTS.md", "docs/.gdignore")
# What the new game's page is built from: its code, its pictures and what the bake reads.
PAGE_INPUTS = (NEW_GAME_FOLDER, "art", "assets")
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
# Godot's own marker for a folder it does not import, read wherever it stands.
GODOT_IGNORE = ".gdignore"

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
    skips_old_game: bool
    skips_new_page: bool


def is_read_by_the_page(path: str) -> bool:
    if path.lower().endswith(".md"):
        return False
    return path in PAGE_PARTS or lib_ci.under(path, *PAGE_INPUTS, *PAGE_PARTS)


def is_doc(path: str) -> bool:
    if path in GAME_READS or path.split("/")[-1] == GODOT_IGNORE:
        return False
    return path.lower().endswith(".md") or lib_ci.under(path, "docs")


def is_new_game(path: str) -> bool:
    if path.split("/")[-1] == GODOT_IGNORE:
        return False
    return path in NEW_GAME_TOOLS or lib_ci.under(path, NEW_GAME_FOLDER)


def classify(paths: list[str]) -> Flags:
    touches_code = any(lib_ci.under(path, *CODE_FOLDERS) for path in paths)
    docs_only = bool(paths) and not touches_code and all(is_doc(path) for path in paths)
    queue_only = docs_only and all(lib_ci.under(path, *QUEUE_FOLDERS) for path in paths)
    skips_old_game = bool(paths) and not touches_code and all(is_doc(path) or is_new_game(path) for path in paths)
    skips_new_page = bool(paths) and not any(is_read_by_the_page(path) for path in paths)
    return Flags(
        queue_only=queue_only,
        docs_only=docs_only,
        touches_code=touches_code,
        skips_old_game=skips_old_game,
        skips_new_page=skips_new_page,
    )


def kind(path: str) -> str:
    if lib_ci.under(path, *CODE_FOLDERS):
        return "code"
    if lib_ci.under(path, *QUEUE_FOLDERS):
        return "queue"
    if path in GAME_READS or path.split("/")[-1] == GODOT_IGNORE:
        return "read by the game"
    if is_new_game(path):
        return "new game"
    if is_doc(path):
        return "docs"
    return "other"


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_classify.py",
        description=(
            "Lists the files a branch changes since it left BASE and sorts it: queue-only (every file under"
            " docs/todo/, docs/review/ or docs/playtests/), docs-only (every file Markdown or under docs/,"
            " none under src/ or tests/, none of docs/TELEMETRY.md, docs/COSTS.md, and no"
            " .gdignore), touches-code (a file under src/ or tests/)"
            " skips-old-game (docs and the new game in Rust alone: game/, tools/game.sh and its scripts)"
            " and skips-new-page (nothing the new game's page is built from or tried by: game/, art/, assets/"
            " and what CI's page job is made of)."
            " Writes queue_only, docs_only, touches_code, skips_old_game and skips_new_page to GITHUB_OUTPUT"
            " when CI sets it, and prints them. A rename counts as a deletion and an addition, and"
            " an empty diff is none of the five."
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
        "skips_old_game": flags.skips_old_game,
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
        "queue-only: the game's tests are skipped and the queue update's checks run"
        if flags.queue_only
        else "docs-only: the game's tests are skipped"
        if flags.docs_only
        else "the new game alone: the Godot game's tests are skipped"
        if flags.skips_old_game
        else "every check runs"
    )
    lib_ci.write_summary(f"### What this pull request changes\n\n{len(paths)} file(s); {verdict}.\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
