#!/usr/bin/env python3
"""A pull request that deletes a model's work item keeps every word the player said of the model.

A model's work item (`docs/todo/<entry>/<item>.md`) holds a section `## What the player said of it`:
what the player has asked for, corrected, approved or turned down in the model, quoted, with its
citation (playtest-feedback). When the model is in the game the item is deleted, and its record takes
the section over, each sentence with how it was met (committing). This makes that a check
(inbox #2788 in olive-lemur), of every deleted file under `docs/todo/` that has the section and of nothing else: an
item without one owes nothing here.

A sentence is a quotation in the section with its citation, the first one behind it in its bullet, so
several quotations may share one:

    - 2026-12-14: "<a sentence>" · "<another>" (inbox #N in <playtest>). <what became of them>

Each has to stand word for word (`lib_ci.normalize`), within quotation marks and with that citation,
either

- in a bullet or a table row of a record the branch adds or changes under `docs/decisions/`, which
  says something of its own besides the quotations, their citations and the dates; or
- in a section whose heading starts `What the player said of`, in a file the branch adds or changes
  under `docs/todo/`: an item that was split, moved or filed fresh, whose words are still open there.

A quotation with no citation behind it is asked for without one, unless it only repeats words of a
sentence that has one, as a remark on that sentence does. An item that is dropped and not built
is accounted for as in a queue update (`tools/ci_queue_update.py`), by a line of the description that
names the file or its entry's folder: `Dropped: <path> — "<the player's words>"`.

What a script cannot see is the reviewer's still: that what stands beside a sentence is an answer and
is true, and that the section held all the player said.
"""

from __future__ import annotations

import argparse
import re
import sys
from collections.abc import Callable, Iterable
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import ci_queue_update
import lib_ci
from lib_ci import Change

TODO = "docs/todo"
DECISIONS = "docs/decisions"
ITEM_SECTION = "What the player said of it"
# The items' own heading, and the one an entry's README puts over what holds for several models.
OPEN_SECTION = "What the player said of"

HEADING = re.compile(r"^(#{1,6})[ \t]+(.*?)[ \t#]*$")
LIST_ITEM = re.compile(r"^([ \t]*)(?:[-*+]|\d+[.)])[ \t]+(.*)$")
BLOCK_QUOTE = re.compile(r"^[ \t]*>")
OPENS_QUOTATION = re.compile(r"(?<![\w\"\u201c\u201d])[\"\u201c](?=\S)")
# An opening mark stands at the start of a word and a closing one at the end of one, so an inch
# mark or a stray quote inside a word opens nothing.
QUOTATION = re.compile(OPENS_QUOTATION.pattern + r"(.+?)(?<=\S)[\"\u201d](?=[\s.,;:!?)\]|*_\u2014\u2013-]|$)")
# What names a source: an inbox note, a numbered playtest, a file's name of two or more words, which
# counts right behind a parenthesis or in front of a note's number alone, or `(the record <name>`,
# the name being that of a file under docs/decisions/, or its path.
NAME = r"[a-z]+(?:-[a-z]+)+"
NOTES = r"#\d+(?:(?:, and |, | and )#\d+)*"
RECORD = r"(?<=\()the record `?(?:docs/decisions/)?(?:\d{4}-\d\d-\d\d-)?(?P<record>[\w-]+)"
SOURCE = re.compile(rf"inbox {NOTES}(?: in {NAME})?|PLAYTEST-\d+|{NAME} {NOTES}|(?<=\(){NAME}(?=[),;]| \d)|{RECORD}")
SOURCE_NAME = re.compile(rf"#\d+|PLAYTEST-\d+|{NAME}")
PARENTHESIS = re.compile(r"\([^()]*\)")
DATE = re.compile(r"\b\d{4}-\d\d-\d\d\b")
WORD = re.compile(r"\w")

EPILOG = """\
examples:
  uv run python tools/ci_model_items.py
  uv run python tools/ci_model_items.py --base origin/main --head HEAD --pr 2789
"""


@dataclass(frozen=True)
class Sentence:
    """One quoted sentence of an item's section, and the names and note numbers its citation has."""

    words: str
    cited: frozenset[str]

    def __str__(self) -> str:
        return f'"{self.words}"' + (f" ({', '.join(sorted(self.cited))})" if self.cited else "")


@dataclass(frozen=True)
class Block:
    """One bullet, table row, heading or paragraph, as one line of words."""

    text: str
    is_entry: bool  # a bullet or a table row
    is_quote: bool = False


def sections(text: str, title: str) -> str:
    """What stands under each heading that starts with `title`, up to the next one of its level or above."""
    kept: list[str] = []
    level = 0
    for line in text.replace("\r\n", "\n").split("\n"):
        heading = HEADING.match(line)
        if heading and (not level or len(heading.group(1)) <= level):
            level = len(heading.group(1)) if heading.group(2).lower().startswith(title.lower()) else 0
            continue
        if level:
            kept.append(line)
    return "\n".join(kept)


def blocks(text: str) -> list[Block]:
    """The text's bullets, table rows, headings and paragraphs.

    A bullet holds what is indented under it, except a bullet there with a quotation of its own.
    """
    found: list[tuple[list[str], bool]] = []
    blank = True
    base: int | None = None  # the indentation of the bullet the lines belong to, None outside one
    for line in text.replace("\r\n", "\n").split("\n"):
        if not line.strip():
            blank = True
            continue
        item = LIST_ITEM.match(line)
        indent = len(line) - len(line.lstrip())
        if HEADING.match(line) or line.lstrip().startswith("|"):
            found.append(([line], not HEADING.match(line)))
            base = None
        elif item and (base is None or indent <= base or OPENS_QUOTATION.search(item.group(2))):
            found.append(([item.group(2)], True))
            base = indent if base is None else min(base, indent)
        elif blank and (base is None or indent <= base):
            found.append(([line], False))
            base = None
        else:
            found[-1][0].append(line)
        blank = False
    return [
        Block(lib_ci.normalize("\n".join(lines)), entry, bool(BLOCK_QUOTE.match(lines[0]))) for lines, entry in found
    ]


def without_quotations(text: str) -> str:
    """The text with every quotation blanked, so that nothing the player said is read as a citation or an answer."""
    return QUOTATION.sub(lambda match: " " * len(match.group()), text)


def first_citation(text: str) -> tuple[frozenset[str], int, int] | None:
    """What the first citation in a text without quotations names, and where it starts and ends."""
    source = SOURCE.search(text)
    if source is None:
        return None
    start, end = source.span()
    for parenthesis in PARENTHESIS.finditer(text):
        if parenthesis.start() < start < parenthesis.end():
            start, end = parenthesis.span()
    names = (
        name
        for found in SOURCE.finditer(text, start, end)
        for name in ([found["record"]] if found["record"] else SOURCE_NAME.findall(found.group()))
    )
    return frozenset(names), start, end


def cited(text: str) -> frozenset[str]:
    citation = first_citation(without_quotations(text))
    return citation[0] if citation else frozenset()


def sentences(section: str) -> list[Sentence]:
    """Every quoted sentence of a section, in order, each once, without the uncited ones that repeat a cited one."""
    found: dict[Sentence, None] = {}
    for block in blocks(section):
        quotations = list(QUOTATION.finditer(block.text))
        for match in quotations:
            found.setdefault(Sentence(match.group(1), cited(block.text[match.end() :])))
        if block.is_quote and not quotations:
            found.setdefault(Sentence(block.text.strip('"\u201c\u201d '), frozenset()))
    sourced = [sentence.words for sentence in found if sentence.cited]
    return [one for one in found if one.cited or not any(one.words in words for words in sourced)]


def says_more(block: Block) -> bool:
    """Whether a block has a word besides its quotations, their citations and the dates."""
    text = DATE.sub(" ", without_quotations(block.text))
    while citation := first_citation(text):
        text = text[: citation[1]] + " " + text[citation[2] :]
    return WORD.search(text) is not None


def holds(block: Block, sentence: Sentence) -> bool:
    """Whether the block quotes the sentence, alone or in a longer quotation, with its citation.

    The citation is the first one behind the quotation or, where none is, the first in front of it.
    """
    words = re.escape(sentence.words)
    whole = re.compile(rf"[\"\u201c]{words}[\"\u201d]")
    part = re.compile(rf"(?<!\w){words}(?!\w)")
    quoting = [match for match in QUOTATION.finditer(block.text) if part.search(match.group(1))]
    return any(
        sentence.cited <= (cited(block.text[match.end() :]) or cited(block.text[: match.start()]))
        for match in [*whole.finditer(block.text), *quoting]
    )


def lost(sentence: Sentence, still_open: list[Block], record: list[Block]) -> str:
    """Why the sentence is lost, or "" where it is kept."""
    if any(holds(block, sentence) for block in still_open):
        return ""
    holding = [block for block in record if holds(block, sentence)]
    if any(block.is_entry and says_more(block) for block in holding):
        return ""
    if any(block.is_entry for block in holding):
        return "the record holds it and says nothing beside it of how it was met"
    if holding:
        return "the record quotes it in running text; it stands in a bullet or a table row, with how it was met"
    if any(sentence.words in block.text for block in record):
        return (
            "a record has the words, but not as a bullet or a table row that holds them within quotation marks and"
            " with that citation"
        )
    return f"no record this pull request adds or changes under {DECISIONS}/ holds it"


def check(
    deleted: dict[str, str],
    queue: Iterable[str],
    records: Iterable[str],
    dropped: Callable[[str], bool] = lambda path: False,
) -> tuple[list[str], str]:
    """The failures, and a line saying what passed.

    `deleted` is each deleted file's text by its path, `queue` and `records` the texts of the files
    the branch adds or changes in the queue and among the records, and `dropped` whether the
    description accounts for a path; it is asked only of an item with a sentence that is lost.
    """
    still_open = [block for text in queue for block in blocks(sections(text, OPEN_SECTION))]
    record = [block for text in records for block in blocks(text)]
    failures: list[str] = []
    kept = 0
    for path, text in sorted(deleted.items()):
        reasons = {sentence: lost(sentence, still_open, record) for sentence in sentences(sections(text, ITEM_SECTION))}
        kept += sum(not reason for reason in reasons.values())
        if any(reasons.values()) and not dropped(path):
            failures.extend(
                f"{path}: deleted, and the player's sentence {sentence} is lost: {reason}"
                for sentence, reason in reasons.items()
                if reason
            )
    if not kept:
        return failures, f"the pull request deletes no item whose `## {ITEM_SECTION}` has a sentence to answer"
    return failures, f"{kept} sentence(s) of the player's in the deleted items are kept"


def texts(changes: list[Change], folder: str, statuses: str) -> dict[str, str]:
    """The text of each Markdown file under `folder` with one of `statuses`: the old text of a deleted one."""
    return {
        change.path: lib_ci.read_blob(change.old_blob if change.status == "D" else change.new_blob)
        for change in changes
        if change.status in statuses and lib_ci.under(change.path, folder) and change.path.endswith(".md")
    }


def drop_reader(number: int | None, repo: str | None, head: str) -> Callable[[str], bool]:
    """Answers whether the pull request's description drops a path, reading it at the first question."""
    accounted: list[ci_queue_update.Dropped] | None = None

    def dropped(path: str) -> bool:
        nonlocal accounted
        if accounted is None:
            if number is None:
                print("no pull request given (--pr or $PR_NUMBER), so no `Dropped:` line is read")
                accounted = []
            else:
                description = lib_ci.pr_description(repo or lib_ci.default_repo(), number)
                playtests = [lib_ci.normalize(text) for text in lib_ci.playtest_texts(head).values()]
                accounted = [
                    drop for drop in ci_queue_update.parse_dropped(description)[0] if drop.quoted_in(playtests)
                ]
        return any(drop.covers(path) for drop in accounted)

    return dropped


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_model_items.py",
        description=(
            f"Fails when the branch deletes a file under {TODO}/ whose section `## {ITEM_SECTION}` quotes a"
            " sentence of the player's that is then lost, naming the sentence. It is kept where a bullet or a table"
            f" row of a record the branch adds or changes under {DECISIONS}/ quotes it with its citation and says"
            f" something beside it, or where a section `## {OPEN_SECTION} ...` of a file the branch adds or changes"
            f" under {TODO}/ quotes it with its citation. An item that the pull request's description accounts for"
            f" in a line {ci_queue_update.DROPPED_FORM} passes, as does one without the section."
        ),
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("--base", default=lib_ci.DEFAULT_BASE, help="where the branch started (default origin/main)")
    parser.add_argument("--head", default="HEAD", help="the branch's tip (default HEAD)")
    parser.add_argument(
        "--pr",
        type=int,
        default=None,
        help="the pull request whose description to read for `Dropped:` lines (default $PR_NUMBER), read only"
        " when a sentence would be lost",
    )
    parser.add_argument("--repo", default=None, help="owner/name (default $GITHUB_REPOSITORY, or gh's own)")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse(argv)
    number = args.pr if args.pr is not None else lib_ci.default_pr()
    try:
        changes = lib_ci.changed_files(args.base, args.head)
        deleted = texts(changes, TODO, "D")
        queue = texts(changes, TODO, "AMT") if deleted else {}
        records = texts(changes, DECISIONS, "AMT") if deleted else {}
        failures, passed = check(deleted, queue.values(), records.values(), drop_reader(number, args.repo, args.head))
    except lib_ci.CiError as error:
        print(f"tools/ci_model_items.py: {error}", file=sys.stderr)
        return 1
    return lib_ci.report("tools/ci_model_items.py", failures, passed)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
