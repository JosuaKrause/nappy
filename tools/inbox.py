#!/usr/bin/env python3
"""The player's inbox on GitHub Issues: capture a note, add to it, read it, ask on it, close or reopen a batch.

GitHub Issues are the player's inbox and nothing else (leafy-finch; bouncy-heron, statements 5, 6
and 22): a note is an open issue carrying the label `inbox`, the player edits it until it is
filed, and the orchestrating session on its own, periodically, or when the player asks,
copies a batch of notes word for word into a playtest file and files the queue from it in one pull
request whose description names each note on a line of its own, `Filed from #N`. The inbox skill
(`.claude/skills/inbox/SKILL.md`) is the workflow; this is its tool, and the one sanctioned way
an agent writes an issue (statement 14: "if it goes
through a script it's safe ... an agent shouldn't use gh issue directly"), so
`.claude/hooks/github-write-guard.sh` denies a direct `gh issue` write, wrapped or not, and an
issue write through `gh api` (all but a comment, which pull requests share) the same way.

    capture                  opens a note in one call (statements 2 and 13), labelled `inbox` and
                             `captured` and, with --band, its band. Its body is a run of blocks, each
                             under a visible mark the tool writes: --quote-file (--body-file, or
                             standard input when no block is named) is the player's words, a direct
                             quote; --context-file, --reading-file (shown as `Read as:`) and
                             --note-file are the agent's. Each is repeatable and kept in order, and a
                             lone quote is marked like the rest
    append N                 adds the player's further words on a captured note's topic to note N as a
                             comment marked so the tool tells it from a question; the same blocks,
                             or the agent's only (a reading, a note, a context: no words of the
                             player's)
    correct N --line-file F  posts on note N a comment marking the line in F as not the player's
                             (refused unless it is one whole line of N's body or appended words),
                             with --context-file, --reading-file or --note-file blocks
    draft N M ...            prints the playtest sections of those notes in the filed layout: the
                             player's quote blocks as `> ` lines, every other block labelled the
                             assistant's, a corrected line flagged right after its quoted block
    list                     every open note, oldest first, with its band; every other issue
                             labelled `inbox` is skipped with a line saying why
    show N                   one note in full: its body as it stands now, then the comments in
                             order -- the player's, the appended words (the player's, on a captured
                             note), the agent's (a question, a filing note), and a line for each
                             skipped one
    ask N                    posts a question on note N (dotted-quail, statement 1), its text from
                             --body-file or standard input
    close --pr P             right after filing pull request P is pushed, or once it has merged,
                             closes every note its description names, in one call (statement 22),
                             and none unless each note's body, the player's comments and the words
                             appended to it are word for word in one playtest file P adds -- read
                             at P's head while it is open, at its merge commit on main once merged
                             (a note with no body is refused, as CI refuses it); refused for a P
                             closed without merging
    reopen --pr P            when P was closed without merging, reopens the notes `close --pr P`
                             closed: each one still closed whose last close came from an inbox
                             identity after P was opened and whose last filing note names P
    cite [N ...] [--pr P]    in the working tree, puts the playtest a filed note is in beside every
                             existing citation of it outside docs/playtests/ -- `inbox #N` becomes
                             `inbox #N in name`, the playtest's bare name, in every file (never a
                             link) -- and lists every other form for a hand fix; local only. Without --write
                             (or with --dry-run) it prints the diff and the hand-fix list and edits
                             nothing. A run wrapped across a line is one run. It matches a `#N` only
                             where no digit or letter follows, so a hex color never matches

`ask`, `capture`, `append` and `correct` refuse text holding one of the tool's own mark lines, a
look-alike included (another heading level, a curly apostrophe), and write nothing.

**Only a quote block is the player's words.** On a captured note, a body or an appended comment whose
first line is a mark is a run of blocks (`MARKS`); on any other note, and in a comment the player
wrote, the whole text is the player's, marks or not. `close --pr` and the transcription check need
the quote blocks word for word in a playtest file, and the rest need not be copied.

**Only the player's notes count** (statements 19 and 23): an issue the player (`PLAYER`) opened,
or one the capture script opened as one of `CAPTURE_BOTS` with its tag, the label `captured`. The
repository is public and the label alone admits anybody, so every other issue is skipped here and
fails `tools/ci_transcription.py`, the CI check that reads a filing pull request's `Filed from #N`
lines; these constants and that check's must agree, and `tools/test_inbox.py` compares them
whenever the check is present. A comment holds the player's words only when the player wrote
it, or in the quote blocks of an `append` comment on a captured note: a comment by a capture identity
whose first line is `APPEND_MARKER`, which only `append` writes and which counts on a note opened by
a capture identity alone (a note the player wrote gets the player's own comments). The rest of an
`append` comment is the agent's. The marker is an HTML comment, so it does not show on the issue; it
is not part of the words.

**A band is a label** (dotted-quail, statement 2): `queue_now`, `queue_next`, `queue_later` or
`queue_parked` (and `queue_bug`, above `now`), read by that exact pattern, so a label outside it is
never taken for a band. A note with two band labels is filed under neither and asked about.

**Every write goes out as an agent identity, never as the player**: the role comes from `--role`
or `NAPPY_AGENT_ROLE` (which `tools/agent-identity.py run <role> --` sets), and each write runs
through `tools/agent-identity.py run <role> -- gh ...` with a fresh token, the way
`tools/lib_agent_role.sh`'s `agent_run` does for the land and prune scripts. Unlike those, a write
here refuses to run with no role at all, rather than falling back to the invoking user's own
login: a note written under the player's account would read as the player's own words. The role is
`claude-orchestrator` in Claude Code and `codex-coder` in Codex, the two identities whose captures
count (committing, "Who a commit and a pull request are from"). Reads run on whatever `gh` is
logged in as.
"""

from __future__ import annotations

import argparse
import base64
import difflib
import json
import os
import re
import subprocess
import sys
from collections.abc import Callable, Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Any

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent

PLAYER = "JosuaKrause"
# The capture script's identities, and the tag only it sets: a label rather than a line in the
# body, so the body stays the player's words alone. `tools/ci_transcription.py` holds the same.
CAPTURE_BOTS = ("nappy-claude-orchestrator[bot]", "nappy-codex-coder[bot]")
CAPTURE_LABEL = "captured"
# The first line of a comment `append` writes on a captured note (the player's further words, the
# agent's blocks, or both), told from an `ask` question. `tools/ci_transcription.py` holds the same.
APPEND_MARKER = "<!-- inbox-append: the player's further words, added by tools/inbox.py append -->"
# Separates what the words answered (above it) from the words (below it) in one append comment, so a
# failed post can never leave the context alone on the issue or duplicate it on a retry.
WORDS_MARKER = "<!-- inbox-append: the player's words follow -->"
# The marks of the blocks a captured note holds: one line each, visible on the issue, written only by
# this tool and read by it and by `tools/ci_transcription.py` (which holds the same). A captured note
# or an appended comment is a run of blocks, each under the mark of its kind; only a `quote` block is
# the player's words. Text with no mark at its start is all the player's (a note they wrote themselves,
# and a note captured before the marks).
MARKS = {
    "quote": "### The player's words (direct quote)",
    "context": "### Context (the agent's)",
    "reading": "### Read as (the agent's interpretation)",
    "note": "### Note (the agent's)",
    "correction": "### Correction (the line below is not the player's)",
}
MARK_KIND = {mark: kind for kind, mark in MARKS.items()}
INBOX_LABEL = "inbox"
BANDS = ("bug", "now", "next", "later", "parked")
BAND_LABEL = re.compile(r"^queue_(bug|now|next|later|parked)$")
# The roles an issue write may go out as, and the login each shows as.
WRITE_ROLES = {"claude-orchestrator": "nappy-claude-orchestrator[bot]", "codex-coder": "nappy-codex-coder[bot]"}
PLAYTESTS = "docs/playtests/"
PAGE = 100

# The `Filed from #N` line, read exactly as `tools/ci_transcription.py` reads it: after an optional
# list marker, outside fenced code blocks; a line that starts with "filed from" in any case but is
# not that form is a near miss, and fails rather than leaving its note unchecked.
LIST_MARKER = r"^[ \t]*(?:(?:[-*+]|\d+[.)])[ \t]+)?"
FILED = re.compile(LIST_MARKER + r"Filed from #(\d+)\b")
FILED_ANY = re.compile(r"^\W*(?:\d+[.)]\W*)?filed\s+from\b", re.IGNORECASE)
FENCE = re.compile(r"^[ \t]{0,3}(`{3,}|~{3,})")

EPILOG = """\
examples:
  uv run python tools/inbox.py --role claude-orchestrator capture --band next < /tmp/words.md
  uv run python tools/inbox.py --role claude-orchestrator append 423 --quote-file /tmp/more.md --reading-file /tmp/r.md
  uv run python tools/inbox.py --role claude-orchestrator correct 423 --line-file /tmp/line.md --note-file /tmp/why.md
  uv run python tools/inbox.py draft 423 424 > /tmp/sections.md
  uv run python tools/inbox.py list
  uv run python tools/inbox.py show 423
  uv run python tools/inbox.py --role claude-orchestrator ask 423 --body-file /tmp/question.md
  uv run python tools/inbox.py --role claude-orchestrator close --pr 430
  uv run python tools/inbox.py close --pr 430 --dry-run
  uv run python tools/inbox.py cite --pr 430 --dry-run
  uv run python tools/inbox.py cite 497 498
  uv run python tools/inbox.py cite 497 498 --write
"""


class InboxError(Exception):
    """A read or a write failed, or the inbox is not in the state the command needs; nothing more is done."""


# Runs one command with an optional standard input and returns its standard output; raises
# InboxError when it fails. Tests pass a fake.
Runner = Callable[[Sequence[str], str | None], str]


def run_command(args: Sequence[str], stdin: str | None) -> str:
    result = subprocess.run(list(args), input=stdin, capture_output=True, text=True, check=False, cwd=ROOT)
    if result.returncode != 0:
        shown = " ".join(args[args.index("gh") :] if "gh" in args else args)
        raise InboxError(f"`{shown}` failed: {result.stderr.strip() or result.stdout.strip()}")
    return result.stdout


@dataclass(frozen=True)
class Note:
    number: int
    title: str
    author: str
    labels: tuple[str, ...]
    body: str
    state: str
    url: str
    is_pull_request: bool


@dataclass(frozen=True)
class Comment:
    author: str
    created: str
    body: str


def login(data: dict[str, Any]) -> str:
    user = data.get("user")
    return str(user.get("login", "")) if isinstance(user, dict) else ""


def note_from_api(data: dict[str, Any]) -> Note:
    labels = data.get("labels")
    body = data.get("body")
    return Note(
        number=int(data.get("number", 0)),
        title=str(data.get("title", "")),
        author=login(data),
        labels=tuple(
            str(label.get("name", ""))
            for label in (labels if isinstance(labels, list) else [])
            if isinstance(label, dict)
        ),
        body=body if isinstance(body, str) else "",
        state=str(data.get("state", "")),
        url=str(data.get("html_url", "")),
        is_pull_request="pull_request" in data,
    )


def comment_from_api(data: dict[str, Any]) -> Comment:
    body = data.get("body")
    return Comment(
        author=login(data), created=str(data.get("created_at", "")), body=body if isinstance(body, str) else ""
    )


def skip_reason(note: Note) -> str | None:
    """Why the issue is not one of the player's notes, or None when it is."""
    if note.is_pull_request:
        return "a pull request, not a note"
    if INBOX_LABEL not in note.labels:
        return f"not labelled `{INBOX_LABEL}`"
    if note.author.lower() == PLAYER.lower():
        return None
    if note.author in CAPTURE_BOTS:
        if CAPTURE_LABEL in note.labels:
            return None
        return f"opened by {note.author} without the `{CAPTURE_LABEL}` label the capture script sets"
    return (
        f"opened by {note.author or 'an unknown account'}, not by the player ({PLAYER}) or the capture script;"
        " an issue from anybody else is something to look at, never an inbox note"
    )


def is_captured(note: Note) -> bool:
    """Whether the capture script opened the note: opened by a capture identity, with its tag."""
    return note.author in CAPTURE_BOTS and CAPTURE_LABEL in note.labels


def split_append(body: str) -> tuple[str, str] | None:
    """(what the words answered, the words) of a comment `append` wrote, markers removed; None when it is not one.

    The comment starts with `APPEND_MARKER`; when it carries context, a line `WORDS_MARKER` ends it
    and the words follow.
    """
    first, _, rest = body.replace("\r\n", "\n").partition("\n")
    if first.strip() != APPEND_MARKER:
        return None
    lines = rest.split("\n")
    for index, line in enumerate(lines):
        if line.strip() == WORDS_MARKER:
            return "\n".join(lines[:index]).strip(), "\n".join(lines[index + 1 :]).strip()
    return "", rest.strip()


def appended_parts(note: Note, comment: Comment) -> tuple[str, str] | None:
    """`split_append` of `comment`, only when a capture identity wrote it on a captured note."""
    if not is_captured(note) or comment.author not in CAPTURE_BOTS:
        return None
    return split_append(comment.body)


Block = tuple[str, str]  # (kind, text); kind is a key of MARKS


def parse_blocks(text: str) -> list[Block] | None:
    """The blocks of marked text, or None when its first non-blank line is not a mark (all the player's words)."""
    lines = text.replace("\r\n", "\n").split("\n")
    first = next((line.strip() for line in lines if line.strip()), "")
    if first not in MARK_KIND:
        return None
    blocks: list[Block] = []
    kind = ""
    current: list[str] = []
    for line in lines:
        if line.strip() in MARK_KIND:
            if kind and "\n".join(current).strip():
                blocks.append((kind, "\n".join(current).strip()))
            kind, current = MARK_KIND[line.strip()], []
        else:
            current.append(line)
    if kind and "\n".join(current).strip():
        blocks.append((kind, "\n".join(current).strip()))
    return blocks


def format_blocks(blocks: Sequence[Block]) -> str:
    """Marked text for `blocks`, each under the mark of its kind; the format never varies."""
    return "\n\n".join(f"{MARKS[kind]}\n\n{text.strip()}" for kind, text in blocks) + "\n"


def mark_title(line: str) -> str:
    """A line without its leading `#`s and spaces, curly quotes straightened, in lower case."""
    straight = line
    for curly, plain in (("\u2018", "'"), ("\u2019", "'"), ("\u201c", '"'), ("\u201d", '"')):
        straight = straight.replace(curly, plain)
    return " ".join(straight.lstrip("# \t").split()).casefold()


MARK_TITLES = {mark_title(mark) for mark in MARKS.values()}


def refuse_markers(text: str, what: str) -> None:
    """Only this tool writes a mark or a marker line; text for any block, comment or question may not carry one.

    A look-alike is refused too (another heading level, a curly apostrophe, no space after the `#`s),
    since on the issue it reads as the real mark.
    """
    for line in text.replace("\r\n", "\n").split("\n"):
        if line.strip() in MARK_KIND or line.strip().startswith("<!-- inbox-") or mark_title(line) in MARK_TITLES:
            raise InboxError(
                f"{what} has a line that is an append marker or a mark only this tool writes ({line.strip()[:50]!r});"
                " nothing was written"
            )


def body_blocks(note: Note) -> list[Block]:
    """The blocks of the note's body: marked on a captured note that has marks, else all the player's words."""
    if is_captured(note):
        marked = parse_blocks(note.body)
        if marked is not None:
            return marked
    return [("quote", note.body.strip())] if note.body.strip() else []


def comment_blocks(note: Note, comment: Comment) -> list[Block] | None:
    """The blocks of a comment worth reading: the player's words, an appended comment, or the agent's side.

    A kind `agent` block is an unmarked comment by a capture identity that is no append (a question, a
    context from before the marks); None is a comment of anybody else.
    """
    if comment.author.lower() == PLAYER.lower():
        return [("quote", comment.body.strip())] if comment.body.strip() else []
    if comment.author not in CAPTURE_BOTS:
        return None
    parts = appended_parts(note, comment)
    if parts is not None:
        _, _, rest = comment.body.replace("\r\n", "\n").partition("\n")
        marked = parse_blocks(rest) if WORDS_MARKER not in rest else None
        if marked is not None:
            return marked
        blocks: list[Block] = [("context", parts[0])] if parts[0] else []
        return blocks + ([("quote", parts[1])] if parts[1] else [])
    marked = parse_blocks(comment.body)
    if marked is None:
        return [("agent", comment.body.strip())]
    # Only an append or the player's own comment holds the player's words; a mark of that kind elsewhere is not one.
    return [("agent" if kind == "quote" else kind, text) for kind, text in marked]


def corrected_lines(blocks: Sequence[Block]) -> list[str]:
    """The lines a comment's blocks say are not the player's."""
    return [text for kind, text in blocks if kind == "correction"]


def holds_line(text: str, line: str) -> bool:
    """Whether `text` has `line` as a whole line, each compared after `normalize`; never a part of a line."""
    wanted = normalize(line)
    return bool(wanted) and any(normalize(each) == wanted for each in text.replace("\r\n", "\n").split("\n"))


def flags_for(text: str, lines: Sequence[str]) -> list[str]:
    """The corrected lines that `text` holds as whole lines."""
    return [line for line in lines if holds_line(text, line)]


def bands(labels: Sequence[str]) -> list[str]:
    return [match.group(1) for label in labels if (match := BAND_LABEL.match(label))]


def band_text(labels: Sequence[str]) -> str:
    found = bands(labels)
    if not found:
        return "no band"
    if len(found) == 1:
        return f"band {found[0]}"
    return f"two bands ({', '.join(found)}): filed under neither until the player says which"


def without_fences(description: str) -> str:
    """The description with every fenced code block blanked, the same reading `tools/lib_ci.py` gives."""
    kept: list[str] = []
    fence = ""
    for line in description.replace("\r\n", "\n").split("\n"):
        match = FENCE.match(line)
        if not fence:
            if match:
                fence = match.group(1)
                kept.append("")
            else:
                kept.append(line)
            continue
        closes = match is not None and match.group(1)[0] == fence[0] and len(match.group(1)) >= len(fence)
        if closes and not line.strip().lstrip(fence[0]):
            fence = ""
        kept.append("")
    return "\n".join(kept)


def filed_numbers(description: str) -> tuple[list[int], list[str]]:
    """Every `Filed from #N` line's N, once each, in order, and every near miss."""
    numbers: list[int] = []
    malformed: list[str] = []
    for line in without_fences(description).split("\n"):
        match = FILED.match(line)
        if match is None:
            if FILED_ANY.match(line):
                malformed.append(line.strip())
            continue
        number = int(match.group(1))
        if number not in numbers:
            numbers.append(number)
    return numbers, malformed


def normalize(text: str) -> str:
    """Words only: blockquote markers dropped from each line's start, every run of whitespace one space.

    The same reading `tools/lib_ci.py`'s `normalize` gives, so a copy this accepts is one the
    transcription check accepts.
    """
    lines = [re.sub(r"^[ \t]*(?:>[ \t]?)+", "", line) for line in text.replace("\r\n", "\n").split("\n")]
    return " ".join(" ".join(lines).split())


@dataclass
class GitHub:
    repo: str
    runner: Runner = run_command

    def get(self, endpoint: str) -> Any:
        return json.loads(self.runner(["gh", "api", endpoint], None))

    def get_all(self, endpoint: str) -> list[dict[str, Any]]:
        """Every item of a list endpoint, a page of `PAGE` at a time."""
        items: list[dict[str, Any]] = []
        joiner = "&" if "?" in endpoint else "?"
        page = 1
        while True:
            batch = self.get(f"{endpoint}{joiner}per_page={PAGE}&page={page}")
            if not isinstance(batch, list):
                raise InboxError(f"gh api {endpoint} did not return a list")
            items.extend(item for item in batch if isinstance(item, dict))
            if len(batch) < PAGE:
                return items
            page += 1

    def note(self, number: int) -> Note:
        data = self.get(f"repos/{self.repo}/issues/{number}")
        if not isinstance(data, dict):
            raise InboxError(f"issue #{number} could not be read")
        return note_from_api(data)

    def comments(self, number: int) -> list[Comment]:
        return [comment_from_api(item) for item in self.get_all(f"repos/{self.repo}/issues/{number}/comments")]

    def write(self, role: str, args: Sequence[str], stdin: str | None = None) -> str:
        """One `gh` write as `role`, through `tools/agent-identity.py run`, with a token of its own."""
        wrapper = [sys.executable, str(TOOLS / "agent-identity.py"), "run", role, "--"]
        return self.runner([*wrapper, "gh", *args], stdin)


def write_role(explicit: str | None) -> str:
    role = explicit or os.environ.get("NAPPY_AGENT_ROLE", "")
    if not role:
        raise InboxError(
            "an issue write needs an agent identity: pass --role claude-orchestrator (Codex: codex-coder), or run"
            " this through `tools/agent-identity.py run <role> --`; it never writes as the player"
        )
    if role not in WRITE_ROLES:
        raise InboxError(
            f"an issue write goes out as {' or '.join(WRITE_ROLES)}, not {role}: only those identities' captures"
            " count as the player's notes (committing, 'Who a commit and a pull request are from')"
        )
    return role


def open_note(github: GitHub, number: int) -> Note:
    """Note `number`, which must be one of the player's open notes."""
    note = github.note(number)
    reason = skip_reason(note)
    if reason is not None:
        raise InboxError(f"#{number} is not an inbox note: {reason}")
    if note.state != "open":
        raise InboxError(f"#{number} is {note.state}; a filed note is closed, and a later thought is a new note")
    return note


def cmd_list(github: GitHub) -> int:
    issues = github.get_all(f"repos/{github.repo}/issues?labels={INBOX_LABEL}&state=open&direction=asc&sort=created")
    notes = sorted((note_from_api(item) for item in issues), key=lambda note: note.number)
    kept = 0
    for note in notes:
        reason = skip_reason(note)
        if reason is not None:
            print(f"skipped #{note.number}: {reason}")
            continue
        kept += 1
        captured = f", captured by {note.author}" if note.author in CAPTURE_BOTS else ""
        print(f"#{note.number}  {band_text(note.labels)}  {note.title}  ({note.url}{captured})")
    if kept == 0:
        print("The inbox is empty: no open note from the player.")
    else:
        print(f"{kept} open note(s); `uv run python tools/inbox.py show N` prints one in full.")
    return 0


SHOWN = {
    "quote": "the player's words (direct quote)",
    "context": "context (the agent's)",
    "note": "note (the agent's)",
    "correction": "correction: this line is not the player's",
    "agent": "the agent's side, not the player's words",
}


def show_blocks(blocks: Sequence[Block], lines: Sequence[str], header: str) -> None:
    """Prints each block under its kind; a quote holding a corrected line is flagged right after it."""
    for kind, text in blocks:
        if kind == "reading":
            print(f"--- {header} ---")
            print(f"Read as: {text}")
            print("(the agent's interpretation, not the player's words)")
            continue
        print(f"--- {header}: {SHOWN[kind]} ---")
        print(text)
        if kind == "quote":
            for line in flags_for(text, lines):
                print(f"[this line is not the player's, a correction on this note says so: {line}]")


def cmd_show(github: GitHub, number: int) -> int:
    note = github.note(number)
    reason = skip_reason(note)
    if reason is not None:
        raise InboxError(f"#{number} is not an inbox note: {reason}")
    comments = github.comments(number)
    lines = [
        line
        for comment in comments
        if (blocks := comment_blocks(note, comment)) is not None
        for line in corrected_lines(blocks)
    ]
    print(f"#{note.number} {note.title}")
    print(f"opened by {note.author} · {note.state} · {band_text(note.labels)} · labels {', '.join(note.labels)}")
    print(note.url)
    print()
    marked = parse_blocks(note.body) if is_captured(note) else None
    if marked is None:
        print("--- the note, as it stands now (the player's words) ---")
        print(note.body)
        for line in flags_for(note.body, lines):
            print(f"[this line is not the player's, a correction on this note says so: {line}]")
    else:
        show_blocks(marked, lines, "the note, as it stands now")
    for comment in comments:
        print()
        parts = appended_parts(note, comment)
        when = f"comment by {comment.author}, {comment.created}"
        if (
            parts is not None
            and (blocks := comment_blocks(note, comment)) is not None
            and (parse_blocks(comment.body.partition("\n")[2]) is not None)
        ):
            show_blocks(blocks, lines, f"{when} (appended)")
        elif parts is not None:
            if parts[0]:
                print(f"--- {when} (appended: what the words answered) ---")
                print(parts[0])
                print()
            print(f"--- {when} (appended: the player's words) ---")
            print(parts[1])
            for line in flags_for(parts[1], lines):
                print(f"[this line is not the player's, a correction on this note says so: {line}]")
        elif comment.author.lower() == PLAYER.lower():
            print(f"--- {when} (the player's words) ---")
            print(comment.body)
        elif comment.author in CAPTURE_BOTS:
            blocks = comment_blocks(note, comment) or []
            if blocks and blocks[0][0] != "agent":
                show_blocks(blocks, lines, when)
            else:
                print(f"--- {when} (the agent's side, not the player's words) ---")
                print(comment.body)
        else:
            print(f"skipped a comment by {comment.author or 'an unknown account'}, {comment.created}: not the player's")
    return 0


def read_text(body_file: str | None, what: str) -> str:
    try:
        text = Path(body_file).read_text(encoding="utf-8") if body_file else sys.stdin.read()
    except (OSError, UnicodeDecodeError) as error:
        raise InboxError(f"{what}: {body_file} cannot be read ({error}); nothing was written") from error
    if not text.strip():
        raise InboxError(f"{what} is empty; nothing was written")
    return text


TITLE_LENGTH = 70


def default_title(text: str) -> str:
    """The first line of the words, cut at a word boundary: the note's title when none is given."""
    first = next(line.strip() for line in text.splitlines() if line.strip())
    first = re.sub(r"^[>\s]+", "", first)
    if len(first) <= TITLE_LENGTH:
        return first
    cut = first.rfind(" ", 0, TITLE_LENGTH)
    return first[: cut if cut > 0 else TITLE_LENGTH] + "…"


def check_blocks(blocks: Sequence[Block], what: str, *, quote_needed: bool = True) -> None:
    """Refuses a mark in any block, and, when `quote_needed`, blocks holding no quote of the player's words."""
    for _, text in blocks:
        refuse_markers(text, what)
    if quote_needed and not any(kind == "quote" for kind, _ in blocks):
        raise InboxError(
            f"{what} has no block of the player's words (--quote-file or --body-file); nothing was written"
        )


def cmd_capture(github: GitHub, role: str, blocks: Sequence[Block], title: str | None, band: str | None) -> int:
    """Opens a note whose body is `blocks`, tagged so it counts as the player's.

    The body is a run of blocks, each under the mark of its kind, a lone quote included; only the
    quote blocks are the player's words.
    """
    check_blocks(blocks, "the note")
    first = next(text for kind, text in blocks if kind == "quote")
    labels = [INBOX_LABEL, CAPTURE_LABEL] + ([f"queue_{band}"] if band else [])
    args = ["issue", "create", "-R", github.repo, "--title", title or default_title(first), "--body-file", "-"]
    for label in labels:
        args += ["--label", label]
    print(github.write(role, args, format_blocks(blocks)).strip())
    return 0


def cmd_ask(github: GitHub, role: str, number: int, text: str) -> int:
    open_note(github, number)
    refuse_markers(text, "the question")
    print(github.write(role, ["issue", "comment", str(number), "-R", github.repo, "--body-file", "-"], text).strip())
    return 0


def cmd_append(github: GitHub, role: str, number: int, blocks: Sequence[Block]) -> int:
    """Adds `blocks` to captured note `number`, marked as `append`'s.

    The blocks are the player's further words, or the agent's only (a reading, a note, a context), which
    hold no words of the player's to copy anywhere. The comment is a run of marked blocks under the marker
    line. A note the player wrote gets the player's own comments, and a closed note is filed.
    """
    note = open_note(github, number)
    if not is_captured(note):
        raise InboxError(
            f"#{number} was not opened by the capture script, so it takes the player's own comments;"
            " words are appended only to a captured note"
        )
    check_blocks(blocks, "the appended comment", quote_needed=False)
    comment = ["issue", "comment", str(number), "-R", github.repo, "--body-file", "-"]
    print(github.write(role, comment, f"{APPEND_MARKER}\n\n{format_blocks(blocks)}").strip())
    return 0


def cmd_correct(github: GitHub, role: str, number: int, line: str, blocks: Sequence[Block]) -> int:
    """Posts, on note `number`, a comment marking `line` as not the player's, with any blocks of the agent's.

    The line must be in the note's body or in words appended to it, word for word, or nothing is written:
    a correction of a line the note does not hold would flag nothing.
    """
    note = open_note(github, number)
    refuse_markers(line, "the line")
    for _, text in blocks:
        refuse_markers(text, "the correction's note")
    if any(kind == "quote" for kind, _ in blocks):
        raise InboxError("a correction holds the agent's blocks only; the player's words are appended, not corrected")
    held = [text for kind, text in body_blocks(note) if kind == "quote"]
    for comment in github.comments(number):
        found = comment_blocks(note, comment)
        if found is not None and (comment.author.lower() == PLAYER.lower() or appended_parts(note, comment)):
            held += [text for kind, text in found if kind == "quote"]
    if "\n" in line.strip() or not any(holds_line(text, line) for text in held):
        raise InboxError(
            f"that is not one whole line of #{number}'s body or of the words appended to it; nothing was written"
        )
    posted = format_blocks([("correction", line), *blocks])
    print(github.write(role, ["issue", "comment", str(number), "-R", github.repo, "--body-file", "-"], posted).strip())
    return 0


@dataclass(frozen=True)
class Batch:
    pr: int
    state: str
    merged: bool
    notes: list[Note]
    created: str = ""


def read_batch(github: GitHub, pr: int) -> Batch:
    """Filing pull request `pr` and every note its description names, each checked to be the player's."""
    data = github.get(f"repos/{github.repo}/pulls/{pr}")
    if not isinstance(data, dict):
        raise InboxError(f"pull request #{pr} could not be read")
    body = data.get("body")
    numbers, malformed = filed_numbers(body if isinstance(body, str) else "")
    if malformed:
        raise InboxError(
            f"#{pr}'s description has lines that are not the form `Filed from #N`: {malformed}; fix them first"
        )
    if not numbers:
        raise InboxError(f"#{pr}'s description names no note: it has no `Filed from #N` line")
    notes = [github.note(number) for number in numbers]
    failures = [f"#{note.number}: {reason}" for note in notes if (reason := skip_reason(note)) is not None]
    if failures:
        raise InboxError("not every note the description names is the player's: " + "; ".join(failures))
    return Batch(
        pr=pr,
        state=str(data.get("state", "")),
        merged=bool(data.get("merged")),
        notes=notes,
        created=str(data.get("created_at", "")),
    )


def added_playtests(github: GitHub, pr: int) -> dict[str, str]:
    """The text of every file under docs/playtests/ that pull request `pr` adds.

    Read at its head while it is open, and at the merge commit on main once it is merged, the
    tree that can no longer change.
    """
    data = github.get(f"repos/{github.repo}/pulls/{pr}")
    if not isinstance(data, dict):
        raise InboxError(f"pull request #{pr} could not be read")
    head = str(data.get("head", {}).get("sha", ""))
    if data.get("merged"):
        head = str(data.get("merge_commit_sha") or "")
        if not head:
            raise InboxError(f"#{pr} is merged and names no merge commit to read its playtest file from")
    texts: dict[str, str] = {}
    for item in github.get_all(f"repos/{github.repo}/pulls/{pr}/files"):
        path = str(item.get("filename", ""))
        if item.get("status") != "added" or not path.startswith(PLAYTESTS):
            continue
        content = github.get(f"repos/{github.repo}/contents/{path}?ref={head}")
        encoded = content.get("content", "") if isinstance(content, dict) else ""
        texts[path] = base64.b64decode(str(encoded)).decode("utf-8")
    return texts


def unfiled_words(note: Note, comments: Sequence[Comment], playtests: dict[str, str]) -> list[str]:
    """What of the player's words on `note` is not yet word for word in one added playtest file.

    `playtests` maps each file a filing pull request adds to its `normalize`d text. The note's
    current body, every comment the player wrote on it (the answers the inbox skill copies with
    it) and every comment of words `append` added to a captured note must all be in the same file; a
    comment by anybody else, the agent's own question included, is not the player's words and is not
    required. A note with no body has nothing to transcribe, and fails here with the words
    `tools/ci_transcription.py` fails it with, since an empty body is in every text and would
    otherwise be closed for a filing CI then rejects.
    """
    quotes = [words for kind, text in body_blocks(note) if kind == "quote" and (words := normalize(text))]
    if not quotes:
        return [f"#{note.number}: the note has no body to transcribe"]
    holding = [path for path, text in sorted(playtests.items()) if all(words in text for words in quotes)]
    if not holding:
        return [f"the current text of #{note.number} is not word for word there"]
    said: list[tuple[Comment, str]] = []  # the player's words only; an appended comment's context is the agent's
    for comment in comments:
        found = comment_blocks(note, comment)
        if found is None or not (comment.author.lower() == PLAYER.lower() or appended_parts(note, comment)):
            continue
        said += [(comment, words) for kind, text in found if kind == "quote" and (words := normalize(text))]
    if any(all(words in playtests[path] for _, words in said) for path in holding):
        return []
    in_one = ", ".join(holding)
    missing = [comment for comment, words in said if not all(words in playtests[path] for path in holding)]
    return [
        f"the player's comment on #{note.number} of {comment.created} is not word for word in {in_one}"
        for comment in missing
    ]


def indented(text: str, prefix: str = "   ") -> str:
    return "\n".join(prefix + line if line.strip() else prefix.rstrip() for line in text.split("\n"))


def draft_note(note: Note, comments: Sequence[Comment]) -> str:
    """The playtest section for `note`, in the filed layout, each kind of block labelled.

    The player's words are `> ` blocks, the only lines that are the player's; context, a reading
    (`Read as:`), a further note and a correction are the assistant's sentences. A corrected line is
    flagged in a sentence right after the quoted block, never inside it, since the transcription check
    needs the words as one unbroken run.
    """
    pieces: list[tuple[str, list[Block]]] = [("body", body_blocks(note))]
    answered: list[Block] = []
    unmarked = is_captured(note) and parse_blocks(note.body) is None
    kept = 0
    for comment in comments:
        found = comment_blocks(note, comment)
        if found is None:
            continue
        kept += 1
        if kept == 1 and unmarked and found and found[0][0] == "agent":
            answered = [("context", found[0][1])]  # a context posted before the marks existed
            continue
        pieces.append(("comment", found))
    lines = [line for _, blocks in pieces for line in corrected_lines(blocks)]
    out = [f"## #{note.number}", ""]
    count = 0

    def item(label: str, text: str) -> None:
        nonlocal count
        count += 1
        out.extend([f"{count}. {label}", "", indented(text, " " * len(f"{count}. ")), ""])

    def quote(label: str, text: str) -> None:
        nonlocal count
        count += 1
        pad = " " * len(f"{count}. ")  # a list item's paragraphs are indented by the width of its number
        quoted = "\n".join("> " + line if line.strip() else ">" for line in text.split("\n"))
        out.extend([f"{count}. {label}", "", indented(quoted, pad)])
        for line in flags_for(text, lines):
            flag = f"The line \u201c{line}\u201d above is not the player's: a correction on this note says so."
            out.extend(["", f"{pad}{flag}"])
        out.append("")

    if answered:
        item("**What the note answered** (the assistant):", answered[0][1])
    for origin, blocks in pieces:
        first_quote = True
        for kind, text in blocks:
            if kind == "quote":
                quote("**The note.**" if origin == "body" and first_quote else "**The player's words.**", text)
                first_quote = False
            elif kind == "reading":
                item("**Read as:** (the assistant's interpretation, not the player's words)", text)
            elif kind == "correction":
                item(
                    "**Correction** (the assistant's): this line is not the player's, and the note holds it anyway:",
                    text,
                )
            elif kind == "note":
                item("**Note** (the assistant's):", text)
            elif kind == "context":
                item("**Context** (the assistant's):", text)
            else:
                item("**The assistant's comment:**", text)
    return "\n".join(out).rstrip() + "\n"


def cmd_draft(github: GitHub, numbers: Sequence[int]) -> int:
    """Prints the playtest sections of notes `numbers`, one `## #N` each; reads only."""
    sections = []
    for number in numbers:
        note = github.note(number)
        reason = skip_reason(note)
        if reason is not None:
            raise InboxError(f"#{number} is not an inbox note: {reason}")
        sections.append(draft_note(note, github.comments(number)))
    print("\n".join(sections), end="")
    return 0


def cmd_close(github: GitHub, role: str | None, pr: int, dry_run: bool) -> int:
    batch = read_batch(github, pr)
    if batch.state != "open" and not batch.merged:
        raise InboxError(
            f"#{pr} was closed without merging; a batch is closed while its filing pull request is open"
            " or once it is merged"
        )
    pending = [note for note in batch.notes if note.state == "open"]
    for note in batch.notes:
        if note.state != "open":
            print(f"#{note.number} is already {note.state}")
    playtests = {path: normalize(text) for path, text in added_playtests(github, pr).items()}
    failures = [failure for note in pending for failure in unfiled_words(note, github.comments(note.number), playtests)]
    if failures:
        where = ", ".join(sorted(playtests)) or f"no file under {PLAYTESTS}"
        landed = " on main" if batch.merged else ""
        raise InboxError(
            f"not closing anything, checked against what #{pr} adds{landed} ({where}): {'; '.join(failures)}."
            " A note that changed since it was copied is copied again; a wrong copy is fixed"
        )
    comment = f"Filed in #{pr}. From here on the playtest file is the record; a later thought is a new note."
    for note in pending:
        if dry_run:
            print(f"would close #{note.number} ({note.title}), its text found word for word in #{pr}")
            continue
        github.write(
            write_role(role),
            ["issue", "close", str(note.number), "-R", github.repo, "--reason", "completed", "--comment", comment],
        )
        print(f"closed #{note.number} ({note.title})")
    return 0


FILED_IN = re.compile(r"^Filed in #(\d+)\.")


def not_closed_by(github: GitHub, number: int, batch: Batch) -> str | None:
    """Why closed note `number` was not last closed by `close --pr` for this batch, or None when it was.

    It was when its last close came from an inbox identity (`WRITE_ROLES`) at or after the filing
    pull request was opened, and the last `Filed in #N.` comment such an identity left on it names
    this pull request. A note the player closed, or one a later filing closed again, is left alone.
    """
    closes = [
        event
        for event in github.get_all(f"repos/{github.repo}/issues/{number}/events")
        if event.get("event") == "closed"
    ]
    if not closes:
        return "it has no close event to read"
    last = closes[-1]
    actor = login({"user": last.get("actor")})
    if actor not in WRITE_ROLES.values():
        return f"it was last closed by {actor or 'an unknown account'}, not by the inbox"
    if str(last.get("created_at", "")) < batch.created:
        return f"it was last closed before #{batch.pr} was opened"
    filings = [
        match.group(1)
        for comment in github.comments(number)
        if comment.author in WRITE_ROLES.values() and (match := FILED_IN.match(comment.body))
    ]
    if not filings or filings[-1] != str(batch.pr):
        return f"its last filing note names {'#' + filings[-1] if filings else 'no pull request'}, not #{batch.pr}"
    return None


def cmd_reopen(github: GitHub, role: str | None, pr: int, dry_run: bool) -> int:
    batch = read_batch(github, pr)
    if batch.merged or batch.state != "closed":
        raise InboxError(
            f"#{pr} is {'merged' if batch.merged else batch.state}; notes are reopened only when their filing pull"
            " request was closed without merging"
        )
    comment = f"Reopened: #{pr}, which filed this note, was closed without merging, so the note is back in the inbox."
    for note in batch.notes:
        if note.state == "open":
            print(f"#{note.number} is already open")
            continue
        reason = not_closed_by(github, note.number, batch)
        if reason is not None:
            print(f"left #{note.number} closed: {reason}")
        elif dry_run:
            print(f"would reopen #{note.number} ({note.title})")
        else:
            github.write(
                write_role(role), ["issue", "reopen", str(note.number), "-R", github.repo, "--comment", comment]
            )
            print(f"reopened #{note.number} ({note.title})")
    return 0


# Citations: after a batch is filed, a note is cited by its playtest file as well as by its number.
PLAYTEST_FILE = re.compile(r"^\d{4}-\d{2}-\d{2}-(.+)\.md$")
PLAYTEST_HEADING = re.compile(r"^##[ \t]+#(\d+)\b", re.MULTILINE)
# A note's number as the tool takes it: `#N` not followed by another digit or a letter, so the
# hex colours `#504a46` and `#486b77` that share issue numbers never match.
NUMBER = re.compile(r"(?<![0-9A-Za-z&])#(\d+)(?![0-9A-Za-z])")
ISSUE_PATH = re.compile(r"/issues/(\d+)(?![0-9A-Za-z])")
RANGE = re.compile(r"#(\d+)[ \t]*(?:\u2013|\u2014|-|\.\.|to)[ \t]*#?(\d+)(?![0-9A-Za-z])")
# The regular form, the only one edited: `inbox #N` or a run of numbers after one.
CITATION = re.compile(r"\binbox #\d+(?![0-9A-Za-z])(?:(?:, and |, | and )#\d+(?![0-9A-Za-z]))*", re.IGNORECASE)

# ` in name` right after a citation, or the ` in [name](link)` an older run of `cite` wrote.
ALREADY_IN = re.compile(r" in (?:\[([^\]]*)\]\([^)]*\)|([A-Za-z][\w-]*))")


@dataclass(frozen=True)
class Playtest:
    name: str  # the two words, the file's name without its date
    path: str  # relative to the repository root, forward slashes


def playtests_by_number(root: Path) -> dict[int, list[Playtest]]:
    """Every playtest file under docs/playtests/ that has a `## #N` heading, by N."""
    found: dict[int, list[Playtest]] = {}
    for file in sorted((root / PLAYTESTS).glob("*.md")):
        match = PLAYTEST_FILE.match(file.name)
        if match is None:
            continue
        playtest = Playtest(match.group(1), f"{PLAYTESTS}{file.name}")
        for number in {int(n) for n in PLAYTEST_HEADING.findall(file.read_text(encoding="utf-8"))}:
            found.setdefault(number, []).append(playtest)
    return found


def names_playtest(line: str, playtest: Playtest) -> bool:
    return re.search(rf"(?<![\w-]){re.escape(playtest.name)}(?![\w-])", line) is not None


# A run wrapped across a line: the first line ends inside the run (`inbox #N and`), the next one opens
# with the rest of it (`#1156 in name`); or a line ends on the citation's own ` in`, the name opening the next.
RUN_CONTINUES = re.compile(r"(?:,|,? and)\s*$")
HEAD_OF_RUN = re.compile(CITATION.pattern + RUN_CONTINUES.pattern, re.IGNORECASE)
# A continued line may sit inside a Markdown quote, so its leading `>` markers are skipped.
RUN_TAIL = re.compile(r"\s*(?:>\s*)*(#\d+(?![0-9A-Za-z])(?:(?:, and |, | and )#\d+(?![0-9A-Za-z]))*)")
IN_ENDS_LINE = re.compile(r" in\s*$")
NAME_OPENS_LINE = re.compile(r"\s*(?:>\s*)*(?:\[([^\]]*)\]\([^)]*\)|([A-Za-z][\w-]*))")


def cite_line(
    line: str, path: str, targets: dict[int, Playtest], before: str = "", after: str = "", before2: str = ""
) -> tuple[str, bool]:
    """`line` with the regular citations of `targets` edited, and whether any other form of one is left.

    `before` and `after` are the neighbouring lines (`before2` the one above `before`): a run that wraps
    across the line break, over two or three lines, is one run read from the line that ends it, and a
    citation whose ` in` ends a line is named by the next. A run over more lines is listed for a hand fix.
    """

    def named(number: int) -> bool:
        return names_playtest(line, targets[number])

    covered: list[tuple[int, int]] = []
    edits: list[tuple[int, str]] = []
    irregular = False

    def cite_run(numbers: list[int], end: int, span: tuple[int, int], following: str, next_line: str) -> None:
        """One run, `numbers` of it, ending at `end`: `following` is what comes after on this line."""
        nonlocal irregular
        mine = [n for n in numbers if n in targets]
        if not mine:
            return
        covered.append(span)
        if all(named(n) for n in mine):
            return
        playtest = targets[mine[0]]
        already = ALREADY_IN.match(line, end)
        if already is None and IN_ENDS_LINE.match(following):
            already = NAME_OPENS_LINE.match(next_line)
        if already is not None:
            # An ` in <name or link>` right after the citation is a citation already made; a different
            # playtest there is for a hand fix, and never gets a second "in".
            if (already.group(1) or already.group(2)) != playtest.name:
                irregular = True
            return
        regular = len(mine) == len(numbers) and all(targets[n] == playtest for n in mine)
        if regular and line[end : end + 1] != "]":
            # The bare name in every file, Markdown included: CLAUDE.md says once how a name is found.
            edits.append((end, f" in {playtest.name}"))
        else:
            irregular = True

    def head_numbers() -> list[int] | None:
        """The numbers of the run that `before` (or `before2` and `before`) opens and leaves open, if any."""
        head = HEAD_OF_RUN.search(before)
        if head is not None:
            return [int(n) for n in re.findall(r"#(\d+)", head.group(0))]
        middle = RUN_TAIL.match(before)
        top = HEAD_OF_RUN.search(before2)
        if middle is None or top is None or RUN_CONTINUES.match(before, middle.end()) is None:
            return None
        return [int(n) for n in re.findall(r"#(\d+)", top.group(0) + middle.group(1))]

    tail = RUN_TAIL.match(line) if before else None
    opened = head_numbers() if tail is not None else None
    if tail is not None and opened is not None:
        tail_numbers = [int(n) for n in re.findall(r"#(\d+)", tail.group(1))]
        if RUN_CONTINUES.match(line, tail.end()) and RUN_TAIL.match(after):
            # The middle line of a run over three: the line that ends it edits it.
            covered.append((tail.start(1), tail.end()))
        else:
            cite_run(opened + tail_numbers, tail.end(), (tail.start(1), tail.end()), line[tail.end() :], after)
    for match in CITATION.finditer(line):
        rest = line[match.end() :]
        if RUN_CONTINUES.match(rest) and RUN_TAIL.match(after):
            # The first line of a wrapped run: the line that ends it edits it.
            covered.append(match.span())
            continue
        numbers = [int(n) for n in re.findall(r"#(\d+)", match.group(0))]
        cite_run(numbers, match.end(), match.span(), rest, after)

    def uncovered(start: int) -> bool:
        return not any(low <= start < high for low, high in covered)

    for pattern in (NUMBER, ISSUE_PATH):
        for match in pattern.finditer(line):
            number = int(match.group(1))
            if number in targets and not named(number) and uncovered(match.start()):
                irregular = True
    for match in RANGE.finditer(line):
        low, high = sorted((int(match.group(1)), int(match.group(2))))
        if any(low <= n <= high and not named(n) for n in targets) and uncovered(match.start()):
            irregular = True
    for start, text in sorted(edits, reverse=True):
        line = line[:start] + text + line[start:]
    return line, irregular


def cite_text(path: str, text: str, targets: dict[int, Playtest]) -> tuple[str, list[int]]:
    """`text` of file `path` with its regular citations edited, and the 1-based lines left for a hand fix."""
    lines = text.split("\n")
    hand: list[int] = []
    original = list(lines)
    for index, line in enumerate(original):
        before = original[index - 1] if index > 0 else ""
        after = original[index + 1] if index + 1 < len(original) else ""
        before2 = original[index - 2] if index > 1 else ""
        lines[index], irregular = cite_line(line, path, targets, before, after, before2)
        if irregular:
            hand.append(index + 1)
    return "\n".join(lines), hand


def tracked_text_files(root: Path) -> list[str]:
    """Every tracked file here that is text and outside docs/playtests/, as a path relative to `root`.

    Read from the index rather than searched with `git grep`, which has to be bounded; a file git
    lists but this checkout does not hold (a sparse one), a link, and a file with a NUL byte or
    that is not UTF-8 are left out.
    """
    listed = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=False, cwd=root)
    if listed.returncode != 0:
        raise InboxError(f"`git ls-files` failed in {root}: {listed.stderr.decode(errors='replace').strip()}")
    kept: list[str] = []
    for name in listed.stdout.decode("utf-8").split("\0"):
        file = root / name
        if not name or name.startswith(PLAYTESTS) or file.is_symlink() or not file.is_file():
            continue
        raw = file.read_bytes()
        if b"\0" in raw:
            continue
        try:
            raw.decode("utf-8")
        except UnicodeDecodeError:
            continue
        kept.append(name)
    return kept


def cmd_cite(github: GitHub | None, root: Path, numbers: Sequence[int], pr: int | None, dry_run: bool) -> int:
    wanted = list(numbers)
    if pr is not None:
        assert github is not None
        data = github.get(f"repos/{github.repo}/pulls/{pr}")
        body = data.get("body") if isinstance(data, dict) else ""
        named, malformed = filed_numbers(body if isinstance(body, str) else "")
        if malformed:
            raise InboxError(f"#{pr}'s description has lines that are not the form `Filed from #N`: {malformed}")
        if not named:
            raise InboxError(f"#{pr}'s description names no note: it has no `Filed from #N` line")
        wanted += [n for n in named if n not in wanted]
    by_number = playtests_by_number(root)
    targets: dict[int, Playtest] = {}
    for number in wanted:
        held = by_number.get(number, [])
        if len(held) != 1:
            where = "no playtest" if not held else "more than one: " + ", ".join(p.path for p in held)
            raise InboxError(
                f"#{number} is in {where} (a `## #{number}` heading under {PLAYTESTS}); "
                f"copy the notes first, or leave #{number} out"
            )
        targets[number] = held[0]
    changed = 0
    hand: list[str] = []
    for name in tracked_text_files(root):
        file = root / name
        old = file.read_bytes().decode("utf-8")
        new, lines = cite_text(name, old, targets)
        old_lines = old.split("\n")
        hand += [f"{name}:{n}: {old_lines[n - 1].strip()}" for n in lines]
        if new == old:
            continue
        changed += 1
        sys.stdout.writelines(
            line if line.endswith("\n") else line + "\n"
            for line in difflib.unified_diff(
                old.splitlines(keepends=True), new.splitlines(keepends=True), f"a/{name}", f"b/{name}", n=0
            )
        )
        if not dry_run:
            file.write_bytes(new.encode("utf-8"))
    verb = "would edit" if dry_run else "edited"
    print(f"\n{verb} {changed} file(s) for {len(targets)} note(s).")
    if hand:
        print(f"{len(hand)} line(s) cite a note in another form and are not edited; fix each by hand:")
        for item in hand:
            print(f"  {item}")
    else:
        print("No other form of a citation was found.")
    if not dry_run:
        print(
            "Read `git diff` before committing: a `#N` that is not a note"
            " (an SVG colour, a pull request) shows up there."
        )
    return 0


def default_repo(runner: Runner) -> str:
    repo = os.environ.get("GITHUB_REPOSITORY", "")
    if repo:
        return repo
    repo = runner(["gh", "repo", "view", "--json", "nameWithOwner", "-q", ".nameWithOwner"], None).strip()
    if not repo:
        raise InboxError("could not tell which repository this is; pass --repo OWNER/NAME")
    return repo


def add_role(parser: argparse.ArgumentParser, *, top: bool) -> None:
    """`--role`, before the subcommand or after it; the subcommand's own leaves the top one's value alone."""
    parser.add_argument(
        "--role",
        default=None if top else argparse.SUPPRESS,
        choices=sorted(WRITE_ROLES),
        help="the identity a write goes out as (default $NAPPY_AGENT_ROLE); a write refuses to run without one",
    )


class BlockAction(argparse.Action):
    """Collects `--quote-file F`, `--context-file F` and so on into one ordered list of (kind, file)."""

    def __init__(self, *args: Any, kind: str, **kwargs: Any) -> None:
        super().__init__(*args, **kwargs)
        self.kind = kind

    def __call__(
        self,
        parser: argparse.ArgumentParser,
        namespace: argparse.Namespace,
        values: Any,
        option_string: str | None = None,
    ) -> None:
        found = list(getattr(namespace, self.dest, None) or [])
        found.append((self.kind, str(values)))
        setattr(namespace, self.dest, found)


def add_blocks(parser: argparse.ArgumentParser, what: str) -> None:
    """The block options, repeatable and kept in command-line order; `--body-file` is a quote block."""
    helps = {
        "quote": "the player's words, a direct quote (default with no block at all: standard input)",
        "context": "context the filer needs, the agent's",
        "reading": "the agent's reading of the words, shown as `Read as:`",
        "note": "a further note, the agent's",
    }
    for kind, text in helps.items():
        parser.add_argument(f"--{kind}-file", action=BlockAction, dest="blocks", kind=kind, help=f"{text}; repeatable")
    parser.add_argument("--body-file", action=BlockAction, dest="blocks", kind="quote", help="same as --quote-file")


def read_blocks(chosen: Sequence[tuple[str, str]] | None, what: str) -> list[Block]:
    """The blocks named on the command line, read in order; with none, standard input is one quote."""
    if not chosen:
        return [("quote", read_text(None, what))]
    return [(kind, read_text(path, f"the {kind} block").strip()) for kind, path in chosen]


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/inbox.py",
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=EPILOG,
    )
    parser.add_argument("--repo", default=None, metavar="OWNER/NAME", help="default $GITHUB_REPOSITORY, or gh's own")
    add_role(parser, top=True)
    commands = parser.add_subparsers(
        dest="command", required=True, metavar="{capture,append,correct,draft,list,show,ask,close,reopen,cite}"
    )
    capture = commands.add_parser("capture", help="open a note holding the player's words verbatim")
    add_blocks(capture, "the note")
    capture.add_argument("--title", default=None, help="the note's title (default: the words' first line, cut short)")
    capture.add_argument("--band", default=None, choices=BANDS, help="the band the player named, as its queue_ label")
    add_role(capture, top=False)
    append = commands.add_parser("append", help="add the player's further words to a captured note")
    append.add_argument("number", type=int)
    add_blocks(append, "the comment")
    add_role(append, top=False)
    correct = commands.add_parser("correct", help="mark a line of a note as not the player's, in a comment on it")
    correct.add_argument("number", type=int)
    correct.add_argument("--line-file", required=True, help="the line that is not the player's, word for word")
    for kind in ("context", "reading", "note"):
        correct.add_argument(
            f"--{kind}-file", action=BlockAction, dest="blocks", kind=kind, help=f"a {kind} block (the agent's)"
        )
    add_role(correct, top=False)
    draft = commands.add_parser("draft", help="print the playtest sections of notes, each kind of block labelled")
    draft.add_argument("numbers", nargs="+", type=int, metavar="N")
    commands.add_parser("list", help="every open note, and a line for each issue skipped")
    show = commands.add_parser("show", help="one note in full, with its comments in order")
    show.add_argument("number", type=int)
    ask = commands.add_parser("ask", help="post a question on a note")
    ask.add_argument("number", type=int)
    ask.add_argument("--body-file", default=None, help="the question's text (default: standard input)")
    add_role(ask, top=False)
    for name, text in (
        ("close", "close every note a filing pull request names, right after it is pushed"),
        ("reopen", "reopen them when the filing pull request was closed without merging"),
    ):
        sub = commands.add_parser(name, help=text)
        sub.add_argument("--pr", type=int, required=True, help="the filing pull request")
        sub.add_argument("--dry-run", action="store_true", help="check and print what would change; write nothing")
        add_role(sub, top=False)
    cite = commands.add_parser(
        "cite",
        help="put the playtest beside every citation of a filed note, and list the forms left for a hand fix",
        description=(
            "For each note, N given here or named by --pr's `Filed from #N` lines, finds its playtest (the file"
            " under docs/playtests/ with a `## #N` heading) and, in every tracked text file outside"
            " docs/playtests/, edits the plain `inbox #N` form (or `inbox #N, #M and #K`) to carry the playtest:"
            " ` in name`, the playtest's bare name, in every file and never a link. A bare `(#N)`, a range,"
            " an issue URL or a link text is listed as file:line for a hand fix, never edited; a line already"
            " naming the playtest is left alone, so a second run changes nothing. A run wrapped across a line is one"
            " run. Without --write it prints the diff and the hand-fix list and writes nothing; --write edits"
            " this checkout only."
        ),
    )
    cite.add_argument("numbers", nargs="*", type=int, metavar="N", help="a filed note's number")
    cite.add_argument(
        "--pr", type=int, default=None, help="the filing pull request, whose `Filed from #N` lines name notes"
    )
    cite.add_argument(
        "--write",
        action="store_true",
        help="edit the files; without it, the diff and the hand-fix list are printed and nothing is written",
    )
    cite.add_argument(
        "--dry-run",
        action="store_true",
        help="print the diff and the hand-fix list; write nothing (what no flag does as well)",
    )
    cite.add_argument("--root", default=None, help="the checkout to edit (default: the one this tool is in)")
    return parser


def main(argv: Sequence[str], runner: Runner = run_command) -> int:
    parser = build_parser()
    args = parser.parse_args(list(argv))
    if args.command == "cite" and not args.numbers and args.pr is None:
        parser.error("cite needs a note number or --pr")
    if args.command == "cite" and args.write and args.dry_run:
        parser.error("cite takes --write or --dry-run, not both")
    try:
        if args.command == "cite":
            github = GitHub(args.repo or default_repo(runner), runner) if args.pr is not None else None
            return cmd_cite(
                github, Path(args.root).resolve() if args.root else ROOT, args.numbers, args.pr, not args.write
            )
        github = GitHub(args.repo or default_repo(runner), runner)
        if args.command == "capture":
            writer = write_role(args.role)
            return cmd_capture(github, writer, read_blocks(args.blocks, "the player's words"), args.title, args.band)
        if args.command == "append":
            writer = write_role(args.role)
            return cmd_append(github, writer, args.number, read_blocks(args.blocks, "the player's words"))
        if args.command == "correct":
            writer = write_role(args.role)
            line = read_text(args.line_file, "the line").strip()
            return cmd_correct(
                github, writer, args.number, line, read_blocks(args.blocks, "the note") if args.blocks else []
            )
        if args.command == "draft":
            return cmd_draft(github, args.numbers)
        if args.command == "list":
            return cmd_list(github)
        if args.command == "show":
            return cmd_show(github, args.number)
        if args.command == "ask":
            return cmd_ask(github, write_role(args.role), args.number, read_text(args.body_file, "the question"))
        if args.command == "close":
            role = None if args.dry_run else write_role(args.role)
            return cmd_close(github, role, args.pr, args.dry_run)
        role = None if args.dry_run else write_role(args.role)
        return cmd_reopen(github, role, args.pr, args.dry_run)
    except InboxError as error:
        print(f"tools/inbox.py: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
