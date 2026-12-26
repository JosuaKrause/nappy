#!/usr/bin/env python3
"""Brings several approved pull requests into main together, with one run of the tests for all of them.

    make N N...   puts the approved head of each onto a branch from main, one merge after the other,
                  opens one pull request for them (the rollup) and asks GitHub for its tests once
                  (tools/request-ci.sh)
    check R       makes the same merges again and compares, for the reviewer who approves the rollup:
                  it says whether the rollup is the sum of approved heads and nothing else
    land R        once it is approved: checks again, turns auto-merge on (tools/land-prs.sh), waits for the
                  merge (tools/await-merge.sh) and meanwhile looks at the parts every 20 seconds
    finish R      once the rollup has merged: closes each part with a line that says where it went,
                  closes the inbox notes the parts file, and retires their branches and worktrees
                  (tools/prune-merged.sh --in-rollup)

**What may go in.** A pull request that is open, no draft, goes into main, has no auto-merge of its own,
is approved by a reviewer at the head it has now, passes on its own the checks CI's `gates` job makes of
a pull request's files, description and labels, and merges with main and with the parts before it without
a conflict. Any other is left out and named with the reason, and nothing is ever resolved here. With
fewer than two left nothing is made: a single one lands with tools/land-prs.sh.

**A part that is taken back stays out of main.** Between the opening and the merge lies a whole run of the
tests, and in that time a part can be closed, made a draft, pointed at another branch, pushed to or
turned down. So auto-merge is never on without `land` looking: when a part is no longer fit it turns
auto-merge off, stops and says which part and why. Two gaps are left. GitHub can merge in the up to 20
seconds between two looks, which `finish` names afterwards; and a `land` that is killed outright leaves
auto-merge on with nobody looking (one that is only ended turns it off first). After that run `land`
again: it takes the watch over, or turns auto-merge off when it refuses.

**Nothing is checked out.** The merges are made as objects (`git merge-tree`) and pushed by their hash,
so no worktree and no local branch is touched or made.

**What main's history keeps.** The repository allows squash merges alone, so a rollup is one commit in
main, and its message is the rollup's description: a table with each part's number, title, approved head
and review (tools/lib_rollup.py), then each part's own title and description. A search of main's log for
a part's number or words finds it, and tools/release-notes.py gives each part a line of its own. GitHub
takes at most 65536 characters, so where the descriptions are longer together the longest are cut, each
with a line that says so; the lines a check reads (`Filed from #N`, `Dropped:`, `No queue item:`) stay.
One commit for each part would need the repository's setting "Allow rebase merging".

**A red run.** The rollup's own history is main and one merge for each part, so the part that causes a
failure is found on one's own machine, with the failed suites alone, in a checkout of the rollup's head:

    git bisect start --first-parent <the rollup's head> <the commit of main it starts at>
    git bisect run sh -c 'test ! -e tests/<suite>.gd || ./tools/test.sh <suite>.gd'

(a suite that one of the parts adds is no failure before that part). It is taken out by making the rollup
anew without it, `make --instead-of R` and the other numbers. A failure that was the machine's is asked
for again with tools/request-ci.sh --again R.

Every write goes out as the role given (tools/agent-identity.py), each with a token of its own, so this
is run unwrapped, as tools/inbox.py is. `check` and every --dry-run write nothing to GitHub.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import signal
import subprocess
import sys
from collections.abc import Callable, Generator, Iterator, Sequence
from contextlib import closing, contextmanager
from dataclasses import dataclass, field
from pathlib import Path
from types import FrameType
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

import ci_classify
import inbox
import lib_ci
import lib_rollup

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
BASE = "main"
ROLES = ("claude-coder", "claude-orchestrator", "codex-coder")
# Whose approval counts: the reviewer identities and the player (pr-review).
APPROVERS = ("nappy-claude-reviewer[bot]", "nappy-codex-reviewer[bot]", inbox.PLAYER)
# The labels a check reads, which the rollup carries when one of its parts does.
CARRIED_LABELS = ("fable-only",)
# GitHub takes 65536 characters; the rest is room for what it may count otherwise.
BODY_LIMIT = 65000
TITLE_LIMIT = 200
CATEGORY = re.compile(r"^\[(game|tooling)\][ \t]+", re.IGNORECASE)
# The lines of a description that a check of the pull request reads, kept when a description is cut.
READ_LINE = re.compile(lib_ci.LIST_MARKER + r"(?:Filed from #\d|Dropped:|No queue item:)")
SHOWN_FILES = 6
# How often `land` looks at the parts while auto-merge is on, and how many looks in a row may fail to be read.
LOOK_SECONDS = 20.0
BLIND_LOOKS = 3


@dataclass(frozen=True)
class Check:
    """One check of CI's `gates` job on a pull request itself; tools/test_rollup.py holds the list to ci.yml."""

    script: str
    reads_pull: bool = True
    when: Callable[[ci_classify.Flags], bool] = lambda _flags: True


CHECKS = (
    Check("ci_no_handoff.py", reads_pull=False),
    Check("ci_queue_update.py", when=lambda flags: flags.queue_only),
    Check("ci_transcription.py"),
    Check("ci_code_pr_queue.py", when=lambda flags: flags.touches_code),
    Check("ci_fable_only.py"),
    Check("ci_model_items.py"),
    Check("ci_pr_questions.py"),
)


class RollupError(RuntimeError):
    """Why the command stops; what it had done by then is in the message or printed before it."""


@dataclass(frozen=True)
class Done:
    code: int
    out: str
    err: str = ""


class Shell:
    """Runs commands in the repository. Tests hand in one whose GitHub is made up."""

    def __init__(self, root: Path = ROOT) -> None:
        self.root = root

    def run(self, args: Sequence[str], stdin: str | None = None, env: dict[str, str] | None = None) -> Done:
        done = subprocess.run(
            list(args),
            cwd=self.root,
            input=stdin,
            env={**os.environ, **env} if env else None,
            capture_output=True,
            text=True,
            check=False,
        )
        return Done(done.returncode, done.stdout, done.stderr)

    def out(self, args: Sequence[str], stdin: str | None = None, env: dict[str, str] | None = None) -> str:
        done = self.run(args, stdin, env)
        if done.code != 0:
            shown = " ".join(args[args.index("--") + 1 :] if "agent-identity.py" in " ".join(args[:2]) else args)
            raise RollupError(f"`{shown}` failed: {done.err.strip() or done.out.strip()}")
        return done.out

    def beside(self, args: Sequence[str], every: float) -> Generator[Done | None]:
        """Runs a command and yields None every so many seconds while it runs, first at once, then how it
        ended. The command is ended when the caller stops asking."""
        with subprocess.Popen(
            list(args),
            cwd=self.root,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            start_new_session=True,
        ) as process:
            try:
                yield None
                while True:
                    try:
                        said, _nothing = process.communicate(timeout=every)
                    except subprocess.TimeoutExpired:
                        yield None
                        continue
                    yield Done(process.returncode, said)
                    return
            finally:
                if process.poll() is None:
                    # The whole group: a shell that sleeps ends only with its sleep.
                    os.killpg(process.pid, signal.SIGTERM)

    def git(self, *args: str) -> str:
        return self.out(["git", *args]).strip()

    def as_role(self, role: str, *command: str) -> list[str]:
        return [sys.executable, str(TOOLS / "agent-identity.py"), "run", role, "--", *command]


@dataclass(frozen=True)
class Pull:
    number: int
    title: str
    body: str
    state: str
    merged: bool
    draft: bool
    base: str
    branch: str
    head: str
    author: str
    auto_merge: bool
    labels: frozenset[str]
    merge_commit: str
    # When it was closed, merged or not, as GitHub writes a time; "" while it is open.
    closed_at: str

    @property
    def text(self) -> str:
        return self.body.replace("\r\n", "\n").strip()


@dataclass(frozen=True)
class Look:
    """What a look at a pull request between the check and the merge shows."""

    state: str
    draft: bool
    base: str
    head: str
    approved: bool
    auto_merge: bool


@dataclass(frozen=True)
class Review:
    author: str
    state: str
    commit: str
    url: str


@dataclass(frozen=True)
class Part:
    """A pull request that goes in, with the approval of its head and the files it changes."""

    pull: Pull
    review: str
    files: frozenset[str]

    @property
    def row(self) -> lib_rollup.Row:
        return lib_rollup.Row(self.pull.number, self.pull.title, self.pull.head, self.review)


@dataclass
class Plan:
    """What `make` would push: the commit of main it starts at, the parts, its head, and who stays out and why."""

    main: str
    head: str
    parts: list[Part] = field(default_factory=list)
    left_out: list[tuple[int, str]] = field(default_factory=list)


# ------------------------------------------------------------------------------------------ GitHub ---


class GitHub:
    def __init__(self, shell: Shell, repo: str) -> None:
        self.shell = shell
        self.repo = repo

    def _get(self, endpoint: str) -> Any:
        return json.loads(self.shell.out(["gh", "api", endpoint]))

    def pull(self, number: int) -> Pull:
        data = self._get(f"repos/{self.repo}/pulls/{number}")
        return Pull(
            number=number,
            title=str(data["title"]).strip(),
            body=str(data.get("body") or ""),
            state=str(data["state"]),
            merged=bool(data.get("merged")),
            draft=bool(data.get("draft")),
            base=str(data["base"]["ref"]),
            branch=str(data["head"]["ref"]),
            head=str(data["head"]["sha"]),
            author=str((data.get("user") or {}).get("login", "")),
            auto_merge=data.get("auto_merge") is not None,
            labels=frozenset(str(label["name"]) for label in data.get("labels") or []),
            merge_commit=str(data.get("merge_commit_sha") or ""),
            closed_at=str(data.get("closed_at") or ""),
        )

    def look(self, numbers: Sequence[int]) -> dict[int, Look]:
        """All of them in one read, so that looking often costs little."""
        owner, name = self.repo.split("/")
        asked = "state isDraft baseRefName headRefOid reviewDecision autoMergeRequest{enabledAt}"
        pulls = " ".join(f"p{number}:pullRequest(number:{number}){{{asked}}}" for number in numbers)
        query = f'query{{repository(owner:"{owner}",name:"{name}"){{{pulls}}}}}'
        said = self.shell.out(["gh", "api", "graphql", "-f", f"query={query}"])
        try:
            found = json.loads(said)["data"]["repository"]
            return {
                number: Look(
                    state=str(found[f"p{number}"]["state"]),
                    draft=bool(found[f"p{number}"]["isDraft"]),
                    base=str(found[f"p{number}"]["baseRefName"]),
                    head=str(found[f"p{number}"]["headRefOid"]),
                    approved=found[f"p{number}"]["reviewDecision"] == "APPROVED",
                    auto_merge=found[f"p{number}"]["autoMergeRequest"] is not None,
                )
                for number in numbers
            }
        except (ValueError, KeyError, TypeError) as error:
            raise RollupError(f"GitHub's answer about the parts could not be read: {said[:200]}") from error

    def reviews(self, number: int) -> list[Review]:
        """Every review of the pull request, oldest first."""
        found: list[Review] = []
        page = 1
        while True:
            data = self._get(f"repos/{self.repo}/pulls/{number}/reviews?per_page=100&page={page}")
            for item in data:
                found.append(
                    Review(
                        author=str((item.get("user") or {}).get("login", "")),
                        state=str(item.get("state", "")),
                        commit=str(item.get("commit_id") or ""),
                        url=str(item.get("html_url", "")),
                    )
                )
            if len(data) < 100:
                return found
            page += 1


def approval(head: str, author: str, reviews: Sequence[Review]) -> tuple[str, str]:
    """The approval of commit `head` as (its link, ""), or ("", why there is none).

    Each approver's last review that gives a verdict is the one that counts, and one that asks for changes
    stands against another's approval. An author's approval of their own pull request never counts.
    """
    last: dict[str, Review] = {}
    for review in reviews:
        if review.author in APPROVERS and review.author != author and review.state not in ("COMMENTED", "PENDING"):
            last[review.author] = review
    against = [review.author for review in last.values() if review.state == "CHANGES_REQUESTED"]
    if against:
        return "", f"{against[0]} asks for changes"
    approvals = [review for review in last.values() if review.state == "APPROVED"]
    for review in approvals:
        if review.commit == head:
            return review.url, ""
    if approvals:
        return "", f"it was approved at {approvals[-1].commit[:9]} and its head is {head[:9]}: it needs a new review"
    return "", "no reviewer has approved it"


def why_not(pull: Pull) -> str:
    """Why this pull request cannot go in as it stands at GitHub, its approval aside; "" when it can."""
    if pull.merged:
        return "it is merged already"
    if pull.state != "open":
        return "it is closed"
    if pull.draft:
        return "it is a draft"
    if pull.base != BASE:
        return f"it goes into {pull.base} and not into {BASE}"
    if pull.auto_merge:
        return "its own auto-merge is on, so it lands by itself (`gh pr merge --disable-auto` takes that back)"
    if lib_rollup.read_rows(pull.body):
        return "it is a rollup itself"
    return ""


# ---------------------------------------------------------------------------------------- the merges ---


def fetch(shell: Shell, numbers: Sequence[int]) -> None:
    """Main and the head of each pull request, as objects: the refs they come under are removed again."""
    refs = {number: f"refs/rollup/{os.getpid()}/{number}" for number in numbers}
    shell.git(
        "fetch",
        "--quiet",
        "--no-tags",
        "origin",
        f"+refs/heads/{BASE}:refs/remotes/origin/{BASE}",
        *(f"+refs/pull/{number}/head:{ref}" for number, ref in refs.items()),
    )
    for ref in refs.values():
        shell.git("update-ref", "-d", ref)


def is_ancestor(shell: Shell, older: str, newer: str) -> bool:
    done = shell.run(["git", "merge-base", "--is-ancestor", older, newer])
    if done.code not in (0, 1):
        raise RollupError(f"could not compare {older[:9]} with {newer[:9]}: {done.err.strip()}")
    return done.code == 0


def merge(shell: Shell, onto: str, head: str) -> tuple[str, list[str]]:
    """The tree git makes of merging `head` into `onto`, and the files it cannot merge."""
    done = shell.run(["git", "merge-tree", "--write-tree", "--name-only", "--no-messages", onto, head])
    lines = [line for line in done.out.split("\n") if line]
    if done.code not in (0, 1) or not lines:
        raise RollupError(f"could not merge {head[:9]} into {onto[:9]}: {done.err.strip()}")
    return lines[0], sorted(set(lines[1:])) if done.code == 1 else []


def some(files: Sequence[str]) -> str:
    more = len(files) - SHOWN_FILES
    return ", ".join(files[:SHOWN_FILES]) + (f" and {more} more" if more > 0 else "")


def failed_checks(shell: Shell, repo: str, base: str, pull: Pull, files: frozenset[str]) -> list[str]:
    """What CI's checks of a pull request itself say against this one, taken alone."""
    flags = ci_classify.classify(sorted(files))
    failures: list[str] = []
    for check in CHECKS:
        if not check.when(flags):
            continue
        args = [sys.executable, str(TOOLS / check.script), "--base", base, "--head", pull.head]
        if check.reads_pull:
            args += ["--pr", str(pull.number), "--repo", repo]
        done = shell.run(args)
        if done.code != 0:
            said = [line for line in (done.out + done.err).split("\n") if line.strip()]
            failures.append(f"tools/{check.script}: {said[0].removeprefix('FAILED: ') if said else 'failed'}")
    return failures


def changed(shell: Shell, base: str, head: str) -> frozenset[str]:
    return frozenset(change.path for change in lib_ci.changed_files(base, head, shell.root))


def build(shell: Shell, github: GitHub, numbers: Sequence[int], role: str | None) -> Plan:
    """Makes the merges, one part after the other, and says who stays out. With no role the commits are for
    looking at only, by nobody."""
    pulls = [github.pull(number) for number in numbers]
    fetch(shell, numbers)
    main = shell.git("rev-parse", f"refs/remotes/origin/{BASE}")
    plan = Plan(main=main, head=main)
    for pull in pulls:
        reason = why_not(pull)
        review = ""
        if not reason:
            review, reason = approval(pull.head, pull.author, github.reviews(pull.number))
        if not reason:
            files = changed(shell, main, pull.head)
            failures = failed_checks(shell, github.repo, main, pull, files)
            reason = "; ".join(failures)
        if not reason:
            tree, conflicts = merge(shell, plan.head, pull.head)
            reason = conflict(shell, plan, pull, conflicts)
        if reason:
            plan.left_out.append((pull.number, reason))
            continue
        message = f"#{pull.number}: {pull.title}\n\nIts approved head {pull.head}, merged into the rollup.\n"
        command = ["git", "commit-tree", tree, "-p", plan.head, "-p", pull.head]
        if role is None:
            nobody = {
                f"GIT_{who}_{what}": value
                for who in ("AUTHOR", "COMMITTER")
                for what, value in (("NAME", "dry run"), ("EMAIL", "dry-run@example.invalid"))
            }
            plan.head = shell.out(command, message, nobody).strip()
        else:
            plan.head = shell.out(shell.as_role(role, *command), message).strip()
        plan.parts.append(Part(pull, review, files))
    return plan


def conflict(shell: Shell, plan: Plan, pull: Pull, conflicts: list[str]) -> str:
    """Whom the pull request conflicts with and where; "" when it does not."""
    if not conflicts:
        return ""
    alone = merge(shell, plan.main, pull.head)[1]
    if alone:
        return f"it conflicts with {BASE} in {some(alone)}"
    others = [f"#{part.pull.number}" for part in plan.parts if part.files & set(conflicts)]
    return f"it conflicts with {' and '.join(others) or 'the parts before it'} in {some(conflicts)}"


# ------------------------------------------------------------------------------------------ the text ---


def closed_fence(text: str) -> str:
    """The text with a code fence that is left open closed, so that it does not swallow what comes after it."""
    fence = ""
    for line in text.split("\n"):
        match = lib_ci.FENCE.match(line)
        if match is None:
            continue
        mark = match.group(1)
        if not fence:
            fence = mark
        elif mark[0] == fence[0] and len(mark) >= len(fence) and not line.strip().lstrip(fence[0]):
            fence = ""
    return f"{text}\n{fence}" if fence else text


def cut(text: str, limit: int, number: int) -> str:
    """The text in at most `limit` characters: its beginning, the lines a check reads, and where the rest is."""
    if len(text) <= limit:
        return text
    kept = [line for line in lib_ci.without_fences(text).split("\n") if READ_LINE.match(line)]
    tail = "\n".join([*kept, "", f"(Cut here to fit; the whole description is in #{number}.)"])
    # Eight more for the line breaks and a fence to close.
    room = max(limit - len(tail) - 8, 0)
    start = text[:room]
    start = start[: start.rfind("\n\n")] if "\n\n" in start else ""
    return f"{closed_fence(start)}\n\n{tail}".strip()


def fitted(texts: dict[int, str], limit: int) -> dict[int, str]:
    """The texts in at most `limit` characters together: the longest are cut, to one common length."""
    left = limit
    waiting = sorted(texts, key=lambda number: len(texts[number]))
    longest = 0
    while waiting:
        longest = left // len(waiting)
        if len(texts[waiting[0]]) > longest:
            break
        left -= len(texts[waiting.pop(0)])
    return {number: cut(text, longest, number) if number in waiting else text for number, text in texts.items()}


def category(titles: Sequence[str]) -> str:
    found = [match.group(1).lower() for title in titles if (match := CATEGORY.match(title))]
    return "tooling" if found and set(found) == {"tooling"} and len(found) == len(titles) else "game"


def compose_title(parts: Sequence[Part], about: str | None) -> str:
    titles = [part.pull.title for part in parts]
    text = about or "; ".join(CATEGORY.sub("", title) for title in titles)
    if len(text) > TITLE_LIMIT:
        text = ", ".join(f"#{part.pull.number}" for part in parts)
    return f"[{category(titles)}] Rollup: {text}"


def compose_body(parts: Sequence[Part], main: str) -> str:
    """The rollup's description, which becomes the one commit's message: everything in it follows from the
    parts and the commit of main, so that `check` can make it again."""
    head = "\n\n".join(
        [
            f"{len(parts)} approved pull requests go into {BASE} together, with one run of the tests for all of them.",
            lib_rollup.table([part.row for part in parts]),
            f"The branch is {BASE} at {main} and one merge for each approved head above, in that order, none with a"
            " conflict, and nothing else; `tools/rollup.py check` makes the same merges again and compares.",
            "## Architecture questions",
            "No new piece or dependency: the merges add nothing, and each part answers for itself below.",
            "Below are the title and the description of each part.",
        ]
    )
    headings = {part.pull.number: f"# {part.pull.title} (#{part.pull.number})" for part in parts}
    room = BODY_LIMIT - len(head) - sum(len(heading) + 6 for heading in headings.values())
    texts = fitted({part.pull.number: closed_fence(part.pull.text) for part in parts}, room)
    return "\n\n".join([head, *(f"{headings[number]}\n\n{text}".rstrip() for number, text in texts.items())])


# ---------------------------------------------------------------------------------------------- make ---


def branch_name(plan: Plan) -> str:
    return "rollup-" + "-".join(str(part.pull.number) for part in plan.parts) + f"-{plan.head[:9]}"


def cmd_make(
    shell: Shell,
    github: GitHub,
    numbers: Sequence[int],
    *,
    role: str | None,
    about: str | None,
    instead_of: int | None,
    open_only: bool,
    dry_run: bool,
) -> int:
    old = None
    if instead_of is not None:
        old = github.pull(instead_of)
        if old.state != "open" or not lib_rollup.read_rows(old.body):
            raise RollupError(f"#{instead_of} is no open rollup, so nothing can be made in its place")
    if not dry_run and role is None:
        raise RollupError("this writes to GitHub: pass --role (claude-coder, or claude-orchestrator for docs alone)")
    plan = build(shell, github, numbers, None if dry_run else role)
    for part in plan.parts:
        print(f"in:       #{part.pull.number} at {part.pull.head[:9]}  {part.pull.title}")
    for number, reason in plan.left_out:
        print(f"left out: #{number}: {reason}")
    if len(plan.parts) < 2:
        raise RollupError(
            "fewer than two can go in, so there is no rollup and nothing was written"
            + (f"; land #{plan.parts[0].pull.number} alone with tools/land-prs.sh" if plan.parts else "")
        )
    title = compose_title(plan.parts, about)
    body = compose_body(plan.parts, plan.main)
    branch = branch_name(plan)
    short = [part.pull.number for part in plan.parts if closed_fence(part.pull.text) not in body]
    if short:
        print(f"cut:      the description of {', '.join(f'#{number}' for number in short)}, to fit GitHub's limit")
    labels = sorted({label for part in plan.parts for label in part.pull.labels if label in CARRIED_LABELS})
    if dry_run:
        print(f"\nwould push {plan.main[:9]} and {len(plan.parts)} merges as {branch}")
        if old is not None:
            print(f"would close #{old.number}, which this takes the place of, and delete its branch")
        print(f"would open: {title}" + (f"  (labels: {', '.join(labels)})" if labels else ""))
        print("would ask for no tests (--open-only)" if open_only else "would ask for its tests once")
        print(f"\n{body}\n\ndry run: nothing was written")
        return 0
    assert role is not None
    if old is not None:
        kept = {part.pull.number for part in plan.parts}
        gone = [row.number for row in lib_rollup.read_rows(old.body) if row.number not in kept]
        without = f" without {', '.join(f'#{number}' for number in gone)}" if gone else ""
        close_rollup(shell, github, role, old, f"This rollup is made anew{without}, so it does not go in.")
    shell.out(shell.as_role(role, "git", "push", "--quiet", "origin", f"{plan.head}:refs/heads/{branch}"))
    create = ["gh", "pr", "create", "-R", github.repo, "--base", BASE, "--head", branch, "--title", title]
    for label in labels:
        create += ["--label", label]
    said = shell.out(shell.as_role(role, *create, "--body-file", "-"), body)
    match = re.search(r"/pull/(\d+)", said)
    if match is None:
        raise RollupError(f"{branch} is pushed, but GitHub named no pull request: {said.strip()}")
    rollup = match.group(1)
    print(f"\nopened:   #{rollup} {title}")
    if not open_only:
        # Before the approval, so that the tests run beside the reviewer's check. Nothing merges by it.
        done = shell.run(shell.as_role(role, str(TOOLS / "request-ci.sh"), rollup))
        if show(done):
            raise RollupError(f"#{rollup} is open, but its tests could not be asked for")
    print("\nnext:")
    print(f"  1. a reviewer runs `uv run python tools/rollup.py check {rollup}`, then approves #{rollup}")
    print(f"  2. once it is approved, in the background: uv run python tools/rollup.py land --role {role} {rollup}")
    print(f"  3. once it has merged: uv run python tools/rollup.py finish --role {role} {rollup}")
    return 0


def close_rollup(shell: Shell, github: GitHub, role: str, old: Pull, comment: str) -> None:
    shell.out(shell.as_role(role, "gh", "pr", "close", str(old.number), "-R", github.repo, "--comment", comment))
    lease = f"--force-with-lease=refs/heads/{old.branch}:{old.head}"
    done = shell.run(shell.as_role(role, "git", "push", "--quiet", lease, "origin", "--delete", old.branch))
    print(f"closed:   #{old.number}" + ("" if done.code == 0 else f", its branch stays: {done.err.strip()}"))


# --------------------------------------------------------------------------------------------- check ---


@dataclass
class Walk:
    """The rollup's own history: where it leaves main, its merges oldest first, and every other commit."""

    main: str
    merges: list[tuple[str, str, str]]
    others: list[str]


def walk(shell: Shell, head: str) -> Walk:
    merges: list[tuple[str, str, str]] = []
    others: list[str] = []
    commit = head
    while not is_ancestor(shell, commit, f"refs/remotes/origin/{BASE}"):
        parents = shell.git("rev-list", "--parents", "-n", "1", commit).split()[1:]
        if len(parents) == 2:
            merges.append((commit, parents[0], parents[1]))
        else:
            others.append(commit)
        if not parents:
            raise RollupError(f"the history of {head[:9]} never meets {BASE}")
        commit = parents[0]
    return Walk(main=commit, merges=merges[::-1], others=others[::-1])


def cmd_check(shell: Shell, github: GitHub, number: int, text_file: Path | None) -> int:
    rollup = github.pull(number)
    rows = lib_rollup.read_rows(rollup.body)
    if not rows:
        raise RollupError(f"#{number}'s description has no table of parts, so it is no rollup")
    pulls = [github.pull(row.number) for row in rows]
    fetch(shell, [number, *(row.number for row in rows)])
    way = walk(shell, rollup.head)
    wrong: list[str] = []
    parts: list[Part] = []

    print(f"#{number} at {rollup.head}: {rollup.title}")
    print(f"- starts at {BASE} {way.main}")
    if rollup.auto_merge and not rollup.merged:
        print("- AUTO-MERGE IS ON: unless a `land` is running nobody watches the parts; run `land` to watch or stop it")
    if rollup.base != BASE:
        wrong.append(f"it goes into {rollup.base} and not into {BASE}")
    if rollup.author in APPROVERS:
        wrong.append(f"its author {rollup.author} is one who approves, and nobody approves their own work")
    for commit in way.others:
        wrong.append(f"commit {commit[:9]} is no merge of a part: {shell.git('log', '-1', '--format=%s', commit)}")
    if [head for _commit, _onto, head in way.merges] != [row.head for row in rows]:
        wrong.append("its merges are not the table's heads, one for each and in that order")
    for commit, onto, head in way.merges:
        tree, conflicts = merge(shell, onto, head)
        if conflicts:
            wrong.append(f"merge {commit[:9]} resolves a conflict in {some(conflicts)}")
        elif tree != shell.git("rev-parse", f"{commit}^{{tree}}"):
            wrong.append(f"merge {commit[:9]} holds something git's own merge of {head[:9]} does not")
    for row, pull in zip(rows, pulls, strict=True):
        review, reason = approval(row.head, pull.author, github.reviews(row.number))
        files = changed(shell, way.main, row.head)
        if pull.head != row.head:
            reason = f"its head is now {pull.head[:9]}, not the {row.head[:9]} that went in"
        if not rollup.merged:
            reason = why_not(pull) or reason
        if not reason:
            reason = "; ".join(failed_checks(shell, github.repo, way.main, pull, files))
        print(f"- #{row.number} at {row.head}: {reason or f'approved there, {review}'}")
        if reason:
            wrong.append(f"#{row.number}: {reason}")
        parts.append(Part(pull, review, files))
        for label in sorted(pull.labels & set(CARRIED_LABELS) - rollup.labels):
            wrong.append(f"#{row.number} has the label {label} and the rollup has not")
    print(f"- merged again from those heads: tree {shell.git('rev-parse', f'{rollup.head}^{{tree}}')}")
    counts: dict[str, list[int]] = {}
    for part in parts:
        for path in part.files:
            counts.setdefault(path, []).append(part.pull.number)
    shared = {path: numbers for path, numbers in sorted(counts.items()) if len(numbers) > 1}
    print("- files more than one part changes, to be read as they are merged:" + ("" if shared else " none"))
    for path, numbers in shared.items():
        print(f"    {path} ({', '.join(f'#{n}' for n in numbers)})")

    body = compose_body(parts, way.main)
    if body != rollup.text:
        wrong.append("its description is not the one its parts give now (`--text FILE` writes that one)")
    if text_file is not None:
        text_file.write_text(body + "\n", encoding="utf-8")
    if wrong:
        print("\nNOT the sum of approved heads:")
        for line in wrong:
            print(f"- {line}")
        return 1
    print("\nThe sum of approved heads and nothing else.")
    return 0


# ---------------------------------------------------------------------------------------------- land ---


def unfit(github: GitHub, rollup: Pull, heads: dict[int, str]) -> str:
    """What has changed since the check so that the rollup must not merge; "" when nothing has."""
    seen = github.look([rollup.number, *heads])
    if seen[rollup.number].state == "MERGED":
        return ""
    if seen[rollup.number].head != rollup.head:
        return f"#{rollup.number} has another head than the one that was checked"
    for number, head in heads.items():
        part = seen[number]
        if part.state != "OPEN":
            return f"#{number} was {part.state.lower()}"
        if part.draft:
            return f"#{number} is a draft"
        if part.base != BASE:
            return f"#{number} goes into {part.base} and not into {BASE}"
        if part.head != head:
            return f"#{number}'s head is now {part.head[:9]}, not the {head[:9]} that went in"
        if not part.approved:
            return f"#{number} is no longer approved"
    return ""


def turned_off(shell: Shell, github: GitHub, role: str, number: int) -> bool:
    """Turns the rollup's auto-merge off and says how it stands; False when GitHub had merged it by then."""
    shell.run(shell.as_role(role, "gh", "pr", "merge", str(number), "-R", github.repo, "--disable-auto"))
    try:
        now = github.look([number])[number]
    except RollupError:
        now = None
    if now is not None and now.state == "MERGED":
        print(f"#{number} had MERGED by then")
        return False
    if now is not None and not now.auto_merge:
        print(f"#{number}'s auto-merge is off: land it again, or make it anew (--instead-of {number})")
    else:
        print(f"#{number}'s auto-merge could NOT be confirmed off: turn it off by hand, or it merges unwatched")
    return True


@contextmanager
def ended_in_order() -> Iterator[None]:
    """Being told to end is an exception while this holds, so that what has to be done at the end is done."""

    def end(_signal: int, _frame: FrameType | None) -> None:
        raise KeyboardInterrupt

    kinds = (signal.SIGTERM, signal.SIGHUP)
    before = [signal.signal(kind, end) for kind in kinds]
    try:
        yield
    finally:
        for kind, handler in zip(kinds, before, strict=True):
            signal.signal(kind, handler)


def cmd_land(shell: Shell, github: GitHub, number: int, *, role: str | None) -> int:
    if role is None:
        raise RollupError("this writes to GitHub: pass --role, the one the rollup was made with")
    rollup = github.pull(number)
    if rollup.state != "open":
        raise RollupError(f"#{number} is not open")
    heads = {row.number: row.head for row in lib_rollup.read_rows(rollup.body)}
    merged = False
    # On already when a `land` before this one was killed: then a refusal turns it off too.
    on = rollup.auto_merge
    with ended_in_order():
        try:
            reason = approval(rollup.head, rollup.author, github.reviews(number))[1]
            if reason:
                raise RollupError(f"#{number} cannot land: {reason}")
            if cmd_check(shell, github, number, None) != 0:
                return 1
            reason = unfit(github, rollup, heads)
            on = on or not reason
            if not reason and show(shell.run(shell.as_role(role, str(TOOLS / "land-prs.sh"), str(number)))):
                reason = "it could not be landed"
            if not reason:
                merged, reason = watch(shell, github, rollup, heads)
        except KeyboardInterrupt:
            reason = "this was told to end"
        finally:
            if on and not merged:
                merged = not turned_off(shell, github, role, number)
    if reason:
        print(f"stopped: {reason}")
    return 0 if merged and not reason else 1


def watch(shell: Shell, github: GitHub, rollup: Pull, heads: dict[int, str]) -> tuple[bool, str]:
    """Waits for the merge and looks at the parts meanwhile: whether it merged, and why it must not."""
    blind = 0
    waiting = shell.beside([str(TOOLS / "await-merge.sh"), str(rollup.number)], LOOK_SECONDS)
    with closing(waiting):
        for done in waiting:
            if done is not None:
                failed = show(done)
                return not failed, "the wait ended without a merge" if failed else ""
            try:
                reason = unfit(github, rollup, heads)
                blind = 0
            except RollupError as error:
                blind += 1
                reason = f"the parts could not be looked at: {error}" if blind >= BLIND_LOOKS else ""
            if reason:
                return False, reason
    return False, "the wait ended without a result"


# -------------------------------------------------------------------------------------------- finish ---


def cmd_finish(shell: Shell, github: GitHub, number: int, *, role: str | None, dry_run: bool) -> int:
    rollup = github.pull(number)
    rows = lib_rollup.read_rows(rollup.body)
    if not rows:
        raise RollupError(f"#{number}'s description has no table of parts, so it is no rollup")
    if not rollup.merged or rollup.base != BASE:
        raise RollupError(f"#{number} has not merged into {BASE}, so nothing of its parts is finished")
    if not dry_run and role is None:
        raise RollupError("this writes to GitHub: pass --role, the one the rollup was made with")
    fetch(shell, [number, *(row.number for row in rows)])
    if not is_ancestor(shell, rollup.merge_commit, f"refs/remotes/origin/{BASE}"):
        raise RollupError(f"#{number}'s commit {rollup.merge_commit[:9]} is not in {BASE}")
    failed = False
    branches: list[str] = []
    parts: list[Part] = []
    for row in rows:
        pull = github.pull(row.number)
        review, reason = approval(row.head, pull.author, github.reviews(row.number))
        parts.append(Part(pull, review, frozenset()))
        if pull.merged:
            reason = "it merged by itself"
        elif pull.head != row.head:
            reason = f"its head {pull.head[:9]} is not the {row.head[:9]} that went in"
        elif not is_ancestor(shell, row.head, rollup.head):
            reason = f"its head {row.head[:9]} is not in the rollup's branch"
        elif pull.state != "open" and pull.closed_at < rollup.closed_at:
            reason = f"it was closed before #{number} merged, and is in {BASE} all the same: is it wanted there?"
        if reason:
            print(f"left as it is: #{row.number}: {reason}")
            failed = True
            continue
        if pull.state != "open":
            print(f"closed already: #{row.number}, in {BASE} with #{number}")
            branches.append(pull.branch)
            continue
        if dry_run:
            print(f"would close #{row.number} and retire {pull.branch}")
            continue
        assert role is not None
        comment = f"In {BASE} with the rollup #{number}, at its approved head {row.head[:9]}."
        shell.out(shell.as_role(role, "gh", "pr", "close", str(row.number), "-R", github.repo, "--comment", comment))
        print(f"closed: #{row.number}, in {BASE} with #{number}")
        branches.append(pull.branch)
    if compose_body(parts, walk(shell, rollup.head).main) != rollup.text:
        print(f"note: the description of #{number}, which {BASE} keeps, is not the one its parts give now")
    if inbox.filed_numbers(rollup.body)[0]:
        writer = "codex-coder" if role == "codex-coder" else "claude-orchestrator"
        close = [sys.executable, str(TOOLS / "inbox.py"), "--repo", github.repo, "close", "--pr", str(number)]
        failed |= show(shell.run([*close, "--dry-run"] if dry_run else [*close, "--role", writer]))
    if branches:
        prune = [str(TOOLS / "prune-merged.sh"), "--in-rollup", str(number), *branches]
        if dry_run:
            failed |= show(shell.run([prune[0], "--dry-run", *prune[1:]]))
        elif role is not None:
            failed |= show(shell.run(shell.as_role(role, *prune)))
    return 1 if failed else 0


def show(done: Done) -> bool:
    """Prints what a tool said and tells whether it failed."""
    for text in (done.out.strip(), done.err.strip() if done.code != 0 else ""):
        if text:
            print(text)
    return done.code != 0


# ------------------------------------------------------------------------------------- the arguments ---

EPILOG = """\
examples:
  uv run python tools/rollup.py make --dry-run 2889 2894 2780
  uv run python tools/rollup.py make --role claude-coder --about "sixteen directions and the basement" 2889 2780
  uv run python tools/rollup.py check 2904
  uv run python tools/rollup.py land --role claude-coder 2904
  uv run python tools/rollup.py finish --role claude-coder 2904
  uv run python tools/rollup.py make --role claude-coder --instead-of 2904 2889 2780
"""


def number(text: str) -> int:
    if not re.fullmatch(r"[1-9][0-9]*", text):
        raise argparse.ArgumentTypeError(f"not a pull request's number: {text}")
    return int(text)


def build_parser() -> argparse.ArgumentParser:
    raw = argparse.RawDescriptionHelpFormatter
    parser = argparse.ArgumentParser(
        prog="tools/rollup.py", description=__doc__, epilog=EPILOG, formatter_class=raw, allow_abbrev=False
    )
    parser.add_argument("--repo", metavar="OWNER/NAME", help="default $GITHUB_REPOSITORY, or gh's own")
    commands = parser.add_subparsers(dest="command", required=True)
    make = commands.add_parser("make", help="open a rollup of approved pull requests", allow_abbrev=False)
    make.add_argument("numbers", metavar="N", type=number, nargs="+", help="the pull requests, in the order they go in")
    make.add_argument(
        "--about", metavar="TEXT", help="what the title says after `Rollup:` (default: the parts' titles)"
    )
    make.add_argument("--instead-of", metavar="R", type=number, help="close the open rollup R, which this one replaces")
    make.add_argument(
        "--open-only",
        action="store_true",
        help="open it and ask for no tests",
    )
    check = commands.add_parser("check", help="compare a rollup with its parts, for its reviewer", allow_abbrev=False)
    check.add_argument("number", metavar="R", type=number)
    check.add_argument("--text", metavar="FILE", type=Path, help="write the description its parts give now to FILE")
    land = commands.add_parser("land", help="merge an approved rollup, watching its parts", allow_abbrev=False)
    land.add_argument("number", metavar="R", type=number)
    finish = commands.add_parser("finish", help="close and retire the parts of a merged rollup", allow_abbrev=False)
    finish.add_argument("number", metavar="R", type=number)
    for writer in (make, finish):
        writer.add_argument("--dry-run", action="store_true", help="say what would be done and write nothing")
    for writer in (make, land, finish):
        writer.add_argument(
            "--role", choices=ROLES, help="the identity every write goes out as (default $NAPPY_AGENT_ROLE)"
        )
    return parser


def main(argv: list[str], shell: Shell | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if args.command == "make" and len(set(args.numbers)) != len(args.numbers):
        parser.error("a pull request is named twice")
    shell = shell or Shell()
    try:
        github = GitHub(shell, args.repo or lib_ci.default_repo())
        if args.command == "check":
            return cmd_check(shell, github, args.number, args.text)
        role = args.role or os.environ.get("NAPPY_AGENT_ROLE") or None
        if role is not None and role not in ROLES:
            raise RollupError(f"a rollup is made as {', '.join(ROLES)}, not as {role}")
        if args.command == "land":
            return cmd_land(shell, github, args.number, role=role)
        if args.command == "finish":
            return cmd_finish(shell, github, args.number, role=role, dry_run=args.dry_run)
        return cmd_make(
            shell,
            github,
            args.numbers,
            role=role,
            about=args.about,
            instead_of=args.instead_of,
            open_only=args.open_only,
            dry_run=args.dry_run,
        )
    except (RollupError, lib_ci.CiError) as error:
        print(f"tools/rollup.py: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
