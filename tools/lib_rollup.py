"""What a rollup's description says of its parts, for the tool that writes it and those that read it.

A rollup is one pull request that brings several approved ones into main with one run of the tests
(tools/rollup.py). It reaches main as one squashed commit whose message is the rollup's description,
so that text is where main's history keeps each part: a table with one row for each, and below it each
part's own title and description, and a line for each commit of the rollup's own. tools/rollup.py
writes and reads them; tools/release-notes.py reads the table to give each part a line of its own.
"""

from __future__ import annotations

import re
from collections.abc import Sequence
from dataclasses import dataclass

TABLE_HEAD = "| Pull request | What it brings | Approved head | Its review |"
TABLE_RULE = "|---|---|---|---|"
ROW = re.compile(r" \| #(?P<number>\d+) \| (?P<title>.*?) \| (?P<head>[0-9a-f]{40}) \| (?P<review>\S+) \|")


@dataclass(frozen=True)
class Row:
    """One part as the table names it: its number, its title, the head that went in and the approval of that head."""

    number: int
    title: str
    head: str
    review: str


def own_line(commit: str, subject: str) -> str:
    """The line of the description that names a commit of the rollup's own, which no part holds."""
    return f"- Rollup's own commit: {commit} {subject}"


def table(rows: Sequence[Row]) -> str:
    lines = [TABLE_HEAD, TABLE_RULE]
    for row in rows:
        title = row.title.replace("|", "\\|")
        lines.append(f"| #{row.number} | {title} | {row.head} | {row.review} |")
    return "\n".join(lines)


def read_rows(text: str) -> list[Row]:
    """The parts the first such table of `text` names, in its order; none when it has no such table.

    Read across line breaks: GitHub wraps a squashed commit's message at 72 characters, the table's rows
    with it.
    """
    flat = " ".join(text.split())
    start = f"{TABLE_HEAD} {TABLE_RULE}"
    at = flat.find(start)
    if at < 0:
        return []
    at += len(start)
    found: list[Row] = []
    while match := ROW.match(flat, at):
        found.append(
            Row(
                number=int(match.group("number")),
                title=match.group("title").replace("\\|", "|"),
                head=match.group("head"),
                review=match.group("review"),
            )
        )
        at = match.end()
    return found
