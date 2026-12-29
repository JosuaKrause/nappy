#!/usr/bin/env python3
"""Every telemetry kind the code writes has a row in `docs/TELEMETRY.md`, and every row is still written.

The table in `docs/TELEMETRY.md`, "The entry kinds", is how a reader learns what a line of a run log
means. `chat` was written by `EventManager` with no row there for a whole milestone before anybody
noticed, because nothing compared the two lists. There is no enumeration of kinds in the code to
compare with instead (`Book::note()` takes any text),
so this reads both sides the way a person auditing the drift by hand would, and requires them to be
exactly equal: a kind written and undocumented, or documented and never written, both fail.

- **Written**: every `.note(<kind>, ...)` call in a file under `game/` that is no test's
  (`tests/`, `tests.rs`, `testing.rs`, `fakes.rs`, `old_game.rs`) on a receiver that holds lines of the
  log (`trace`, `book`, `made`, or a name ending in one of them), across lines, the kind a text of
  `[a-z_]+` or a `const` that holds one (`FAULT`, the page's `OF_THE_PAGE`), every one the first argument
  names. A call written by its type's path (`RunTrace::note(trace, ...)`) takes its first argument for the
  receiver and its second for the kind. `note.kind` hands a line on and names none. **What cannot be read
  fails**: such a call whose kind is something else than one of these, or an `if` with an arm that is
  something else, and a `note` on any other receiver that names a kind, but for
  `figures`, the page's own figures of what a frame cost, which are no log, as the file that keeps
  them is none (`shell`'s `figures.rs`). **A kind the log leaves
  out whole** (`base::run_trace::is_left_out_of_the_log`, the arm that answers `true`) is not written,
  whatever puts it on a trace.
- **Documented**: every backticked `[a-z_]+` in the first cell of a table line that opens with
  ``| `kind` ``, so a backticked word in the "Answers" prose is never taken for a row.

It is a check of the repository's own consistency, not of the game, so it runs on every pull
request, a docs-only one included; it needs nothing but Python.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# A call of `note` in Rust with its receiver, if it has one; `fn note(` is a definition.
RUST_CALL = re.compile(r"(?<!\w)(?<!fn )(?:([A-Za-z_]\w*)(?:\(\))?\s*\.\s*)?note\s*\(")
RUST_CONST = re.compile(r"\bconst\s+([A-Z_][A-Z0-9_]*)\s*:\s*&(?:'static\s+)?str\s*=\s*\"([a-z_]+)\"\s*;")
# The receivers that hold lines of the log, a name that ends in one of these too, and those that are no log.
LOG_HOLDERS = ("trace", "book", "made", "notes")
NOT_THE_LOG = ("figures",)
NOT_THE_LOG_FILES = ("game/crates/shell/src/figures.rs",)
TEST_FILES = ("tests.rs", "testing.rs", "fakes.rs", "old_game.rs")
LEFT_OUT = re.compile(r"fn is_left_out_of_the_log\b.*?\n\}", re.DOTALL)
WHOLE_ARM = re.compile(r"((?:\"[a-z_]+\"\s*\|?\s*)+)=>\s*true\b")
LEFT_OUT_IN = "game/crates/base/src/run_trace.rs"
NAME = re.compile(r"\s*[A-Za-z_]\w*\s*")
# A kind picked by a condition: each arm's text, and the rest of an `else if`.
PICKED = re.compile(r"if [^{}]*\{([^{}]*)\} else (?:\{([^{}]*)\}|(if .*))")
LITERAL = re.compile(r"\"([a-z_]+)\"")
DOC_WORD = re.compile(r"`([a-z_]+)`")

EPILOG = """\
examples:
  uv run python tools/ci_telemetry_kinds.py
"""


def without_comments(text: str) -> str:
    return "\n".join(line for line in text.splitlines() if not line.strip().startswith("//"))


def argument_from(text: str, start: int) -> tuple[str, int]:
    """What stands from `start`, behind a call's `(` or a comma, to the comma or `)` that ends the argument, and
    where that one stands."""
    depth = 0
    in_text = False
    at = start
    while at < len(text):
        char = text[at]
        if in_text:
            if char == "\\":
                at += 1
            elif char == '"':
                in_text = False
        elif char == '"':
            in_text = True
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            if depth == 0:
                break
            depth -= 1
        elif char == "," and depth == 0:
            break
        at += 1
    return " ".join(text[start:at].split()), at


def every_kind_is_told(argument: str, constants: dict[str, set[str]]) -> bool:
    """Whether each kind the argument can come to is written in it, as a text or a `const` that holds one."""
    picked = PICKED.fullmatch(argument)
    if picked is not None:
        return all(every_kind_is_told(arm.strip(), constants) for arm in picked.groups() if arm is not None)
    return bool(LITERAL.fullmatch(argument)) or argument.rsplit("::", 1)[-1] in constants


def left_out_whole(sources: dict[str, str]) -> tuple[set[str], list[str]]:
    """The kinds the log drops whatever the line says, and why they cannot be read, if they cannot."""
    found = LEFT_OUT.search(without_comments(sources.get(LEFT_OUT_IN, "")))
    if found is None:
        return set(), [f"{LEFT_OUT_IN}: `is_left_out_of_the_log` was not found, so what the log drops is unknown"]
    return {kind for arm in WHOLE_ARM.findall(found.group(0)) for kind in LITERAL.findall(arm)}, []


def rust_kinds_written(sources: dict[str, str]) -> tuple[set[str], list[str]]:
    """The kinds the log can hold, and every call whose kind cannot be told."""
    texts = {path: without_comments(text) for path, text in sources.items()}
    constants: dict[str, set[str]] = {}
    for text in texts.values():
        for name, value in RUST_CONST.findall(text):
            constants.setdefault(name, set()).add(value)
    kinds: set[str] = set()
    unread: list[str] = []
    for path, text in texts.items():
        for call in RUST_CALL.finditer(text):
            receiver = call.group(1) or ""
            argument, end = argument_from(text, call.end())
            # `Type::note(receiver, kind, ...)`: a path in front and a second argument behind.
            if not receiver and text.endswith("::", 0, call.start()) and text.startswith(",", end):
                receiver = re.split(r"[\s.&]", argument.removesuffix("()"))[-1]
                argument, _ = argument_from(text, end + 1)
            if receiver in NOT_THE_LOG:
                continue
            named = set(LITERAL.findall(argument))
            for word in re.findall(r"[A-Za-z_]\w*", argument):
                named.update(constants.get(word, ()))
            if receiver.endswith(LOG_HOLDERS):
                kinds.update(named)
                if not argument.endswith(".kind") and not every_kind_is_told(argument, constants):
                    unread.append(f"{path}: `{receiver}.note({argument}, ...)`: the kind cannot be read from the call")
            elif named:
                who = f"{receiver}." if receiver else ""
                unread.append(
                    f"{path}: `{who}note({argument}, ...)`: is this a line of the log? A receiver that holds one is"
                    " listed in LOG_HOLDERS, one that does not in NOT_THE_LOG"
                )
    dropped, why = left_out_whole(sources)
    return kinds - dropped, unread + why


def kinds_documented(table: str) -> set[str]:
    kinds: set[str] = set()
    for line in table.splitlines():
        if not line.startswith("| `"):
            continue
        kinds.update(DOC_WORD.findall(line.split("|")[1]))
    return kinds


def check(sources: dict[str, str], table: str) -> list[str]:
    documented = kinds_documented(table)
    written, failures = rust_kinds_written(sources)
    # A guard that a scan was not vacuous: a pattern that stopped matching would pass both sets empty.
    if len(written) <= 10:
        failures.append(f"game/: the scan found only {len(written)} telemetry kind(s) written; the pattern broke")
    if len(documented) <= 10:
        failures.append(f"docs/TELEMETRY.md: the scan found only {len(documented)} row(s); the table's shape moved")
    for missing in sorted(written - documented):
        failures.append(f"docs/TELEMETRY.md: game/ writes the kind `{missing}` and the table has no row for it")
    for stale in sorted(documented - written):
        failures.append(f"docs/TELEMETRY.md: the table has a row for `{stale}` and nothing under game/ writes it")
    return failures


def rust_sources(root: Path) -> dict[str, str]:
    folder = root / "game"
    sources: dict[str, str] = {}
    for path in sorted(folder.glob("crates/*/src/**/*.rs")):
        relative = path.relative_to(root)
        if "tests" in relative.parts or path.name in TEST_FILES or relative.as_posix() in NOT_THE_LOG_FILES:
            continue
        sources[relative.as_posix()] = path.read_text(encoding="utf-8")
    return sources


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_telemetry_kinds.py",
        description=(
            "Fails unless the telemetry kinds written under game/"
            ' (a .note("kind", ...) call on a trace or the log, without what the log leaves out whole)'
            " and the rows of docs/TELEMETRY.md's entry-kinds table are the same set. Reads both as text,"
            " so it needs no Rust. Takes no arguments."
        ),
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    parse(argv)
    table = (ROOT / "docs" / "TELEMETRY.md").read_text(encoding="utf-8")
    failures = check(rust_sources(ROOT), table)
    for failure in failures:
        print(f"FAILED: {failure}")
    if failures:
        return 1
    print("OK: every telemetry kind the code writes has a row in docs/TELEMETRY.md, and every row is written")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
