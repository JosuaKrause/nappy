#!/usr/bin/env python3
"""A pull request that deletes a model's work item keeps every word the player said of the model.

A model's work item (`docs/todo/<entry>/<item>.md`) holds a section `## What the player said of it`:
each sentence of the player's that asks for, corrects, approves or turns down something in the
model, quoted, with its citation (playtest-feedback). When the model is in the game the item is
deleted, and its record takes the section over, each sentence with how it was met (committing). This
makes that a check (inbox #2788): for every item file the branch deletes that has the section, each
quoted sentence has to stand, word for word (`lib_ci.normalize`), either

- in a record the branch adds or changes under `docs/decisions/`, with an answer beside it: words of
  its own after the quotation and its citation, in the same list item, table row or paragraph; or
- in the same section of an item the branch adds or changes under `docs/todo/`, which is an item
  moved, split or filed fresh: the sentence is still open there.

An item is written, and a record answers it, as a list with one sentence to an entry:

    - "<the player's sentence>" (inbox #N in <playtest>)
    - "<the player's sentence>" (inbox #N in <playtest>): <how it was met, and what shows it>

A block quote (`> `) in the item's section is read as one quoted sentence too.

A deleted item with no quoted sentence in such a section fails as well, whatever it was an item of,
unless a record says in a line that the player said nothing of it, naming the item's file:

    - `the-item.md`: the player said nothing of it.

An entry's `README.md`, `plan.md` and `design.md` are no items, and neither is a file whose text the
branch adds again elsewhere under `docs/todo/`, which is moved and not deleted.

What a script cannot see is the reviewer's still: that an answer is true, that the section held all
the player said, and that they said nothing where a record says so.
"""

from __future__ import annotations

import argparse
import re
import sys
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_ci
from lib_ci import Change

TODO = "docs/todo"
DECISIONS = "docs/decisions"
SECTION = "What the player said of it"

HEADING = re.compile(r"^(#{1,6})[ \t]+(.*?)[ \t#]*$")
SECTION_TITLE = re.compile(re.escape(SECTION) + r"\b", re.IGNORECASE)
LIST_ITEM = re.compile(r"^([ \t]*)(?:[-*+]|\d+[.)])[ \t]+(.*)$")
BLOCK_QUOTE = re.compile(r"^[ \t]*>")
# An opening mark stands at the start of a word and a closing one at the end of one, so an inch
# mark or a stray quote inside a word opens nothing.
QUOTATION = re.compile(
    r"(?<![\w\"\u201c\u201d])[\"\u201c](?=\S)(.+?)(?<=\S)[\"\u201d](?=[\s.,;:!?)\]|*_\u2014\u2013-]|$)"
)
NOT_ITEMS = {"README.md", "plan.md", "design.md"}
SAID_NOTHING = re.compile(r"\bthe player said nothing of it\b", re.IGNORECASE)
CITATION = re.compile(r"\((?=[^()]*(?:#\d|PLAYTEST-\d|\b[a-z]+-[a-z]+\b))[^()]*\)")
WORD = re.compile(r"\w")

EPILOG = """\
examples:
  uv run python tools/ci_model_items.py
  uv run python tools/ci_model_items.py --base origin/main --head HEAD
"""


@dataclass(frozen=True)
class Sentence:
    """One quoted sentence of an item's section, and what the item itself writes after it."""

    words: str
    remark: str


def section(text: str) -> str:
    """The text under the heading `What the player said of it`, up to the next heading of its level or above."""
    kept: list[str] = []
    level = 0
    for line in text.replace("\r\n", "\n").split("\n"):
        heading = HEADING.match(line)
        if heading and (not level or len(heading.group(1)) <= level):
            level = len(heading.group(1)) if SECTION_TITLE.match(heading.group(2)) else 0
            continue
        if level:
            kept.append(line)
    return "\n".join(kept)


def blocks(text: str) -> list[str]:
    """The text's list items (with what is indented under each), table rows and paragraphs."""
    found: list[list[str]] = []
    blank = True
    base: int | None = None  # the indentation of the list item the lines belong to, None outside one
    for line in text.replace("\r\n", "\n").split("\n"):
        if not line.strip():
            blank = True
            continue
        item = LIST_ITEM.match(line)
        indent = len(line) - len(line.lstrip())
        if HEADING.match(line) or line.lstrip().startswith("|"):
            found.append([line])
            base = None
        elif item and (base is None or indent <= base):
            found.append([item.group(2)])
            base = indent
        elif blank and (base is None or indent <= base):
            found.append([line])
            base = None
        else:
            found[-1].append(line)
        blank = False
    return ["\n".join(block) for block in found]


def after_citation(text: str) -> str:
    """The text without the citation it opens with, if it opens with one."""
    text = text.lstrip()
    match = CITATION.match(text)
    return text[match.end() :].lstrip() if match else text


def sentences(item_section: str) -> list[Sentence]:
    """Every quoted sentence of a section, in order, each once."""
    found: dict[str, Sentence] = {}
    for block in blocks(item_section):
        text = lib_ci.normalize(block)
        if BLOCK_QUOTE.match(block):
            words = text.strip('"\u201c\u201d ')
            found.setdefault(words, Sentence(words=words, remark=""))
            continue
        quotations = list(QUOTATION.finditer(text))
        for index, match in enumerate(quotations):
            end = quotations[index + 1].start() if index + 1 < len(quotations) else len(text)
            words = match.group(1)
            found.setdefault(words, Sentence(words=words, remark=after_citation(text[match.end() : end]).strip()))
    return list(found.values())


def answered(sentence: Sentence, others: Iterable[str], record_blocks: list[str]) -> bool | None:
    """Whether a record's block holds the sentence with an answer beside it; None when none holds the sentence.

    The answer is what follows the sentence, up to the item's next sentence in the same block. What
    the item itself wrote after the sentence is no answer: it was there before the work.
    """
    standing: bool | None = None
    for block in record_blocks:
        start = block.find(sentence.words)
        if start < 0:
            continue
        rest = block[start + len(sentence.words) :]
        ends = [position for other in others if other != sentence.words and (position := rest.find(other)) >= 0]
        rest = after_citation((rest[: min(ends)] if ends else rest).lstrip('"\u201c\u201d*_ '))
        if sentence.remark and rest.startswith(sentence.remark):
            rest = rest[len(sentence.remark) :]
        if WORD.search(rest):
            return True
        standing = False
    return standing


def check(deleted: dict[str, str], open_items: dict[str, str], records: dict[str, str]) -> tuple[list[str], str]:
    """The failures, and a line saying what passed.

    `deleted` is each deleted item's text by its path, `open_items` and `records` the texts of the
    items and the records the branch adds or changes.
    """
    still_open = {found.words for text in open_items.values() for found in sentences(section(text))}
    record_blocks = [lib_ci.normalize(block) for text in records.values() for block in blocks(text)]
    failures: list[str] = []
    checked = 0
    for path, text in sorted(deleted.items()):
        name = path.rsplit("/", 1)[-1]
        if name in NOT_ITEMS or text in open_items.values():
            continue
        said = sentences(section(text))
        if not said and not any(
            SAID_NOTHING.search(block) and re.search(rf"(?<![\w.-]){re.escape(name)}", block) for block in record_blocks
        ):
            failures.append(
                f"{path}: deleted with no sentence of the player's under `## {SECTION}`; search their words for it."
                " What they said goes into the item by a filing and is answered in the record; where there is"
                f" nothing, a record this pull request adds or changes under {DECISIONS}/ says:"
                f" `{name}`: the player said nothing of it"
            )
        for sentence in said:
            checked += 1
            if sentence.words in still_open:
                continue
            state = answered(sentence, [other.words for other in said], record_blocks)
            if state:
                continue
            problem = (
                f"no record this pull request adds or changes under {DECISIONS}/ holds it"
                if state is None
                else "the record holds it with no answer beside it, saying how it was met"
            )
            failures.append(f'{path}: deleted, and the player\'s sentence "{sentence.words}" is lost: {problem}')
    if not checked:
        return failures, f"the pull request deletes no item whose `## {SECTION}` has a sentence to answer"
    return failures, f"every one of the {checked} sentence(s) of the player's in the deleted items is kept"


def texts(changes: list[Change], folder: str, statuses: str) -> dict[str, str]:
    """The text of each Markdown file under `folder` with one of `statuses`: the old text of a deleted one."""
    return {
        change.path: lib_ci.read_blob(change.old_blob if change.status == "D" else change.new_blob)
        for change in changes
        if change.status in statuses and lib_ci.under(change.path, folder) and change.path.endswith(".md")
    }


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_model_items.py",
        description=(
            f"Fails when the branch deletes a work item under {TODO}/ whose section `## {SECTION}` quotes a"
            f" sentence of the player's that no record the branch adds or changes under {DECISIONS}/ holds with"
            " an answer beside it, naming the sentence. A sentence that stands in the same section of an item"
            " the branch adds or changes is still open and passes. An item deleted with no such sentence fails"
            " unless such a record says, naming its file, that the player said nothing of it."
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
        changes = lib_ci.changed_files(args.base, args.head)
        deleted = texts(changes, TODO, "D")
        open_items = texts(changes, TODO, "AMT") if deleted else {}
        records = texts(changes, DECISIONS, "AMT") if deleted else {}
    except lib_ci.CiError as error:
        print(f"tools/ci_model_items.py: {error}", file=sys.stderr)
        return 1
    failures, passed = check(deleted, open_items, records)
    return lib_ci.report("tools/ci_model_items.py", failures, passed)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
