#!/usr/bin/env python3
"""Brings several approved pull requests into main together, with one run of the tests for all of them.

    make N N...   puts the approved head of each onto a branch from main, one merge after the other,
                  opens one pull request for them (the rollup) and asks GitHub for its tests once
                  (tools/request-ci.sh); `--with COMMIT` puts a commit of the rollup's own on top
    check R       makes the same merges again and compares, for the reviewer who approves the rollup:
                  it says whether the rollup is the sum of approved heads and nothing else
    land R        once it is approved: checks again, asks for the tests if its head has none, waits for
                  them while it looks at the parts, and merges it
    finish R      once the rollup has merged: closes each part with a line that says where it went,
                  closes the inbox notes the parts file, and retires their branches and worktrees
                  (tools/prune-merged.sh --in-rollup)
    bring-main B  merges main into branch B in its own worktree, reading the landed rollups as below,
                  and commits nothing; a conflict stays in the working tree for a person

**What may go in.** A pull request that is open, no draft, goes into main, has no auto-merge of its own,
is approved by a reviewer at the head it has now, passes on its own the checks CI's `gates` job makes of
a pull request's files, description and labels, and merges with main and with the parts before it without
a conflict. Any other is left out and named with the reason, and nothing is ever resolved here. With
fewer than two left nothing is made: a single one lands with tools/land-prs.sh.

**A part that holds another** (its history has that one's head) takes it into main: where the description
names it, `finish` closes it too.

**A rollup's own commits** are what no part's review covers: two parts right alone and wrong together, a
folder a CI job needs. `make --with COMMIT` applies each commit's change after the parts, the
description names it on a line of its own, and `check` lists it for the reviewer to read.

**Main's history is read as if what it squashed had been merged.** A branch built on a rollup or on a part
of one shares those commits with the rollup's head, and main holds one squashed commit in their place, so
git's own common base is older than what both have, and every file conflicts or, worse, an undone change
comes back without a word. So for every merge here the squashed commit of each rollup in main's log, and of
each single pull request that shares commits with a branch here, counts its head as a second parent, for this
tool's git alone (replace refs under GIT_REPLACE_REF_BASE, removed again). **Every rollup, also one a
branch holds already**: its squash would else stand beside a part of it as a second base that knows nothing
of the first. Git then takes the common base from what the branch really holds, the whole rollup or one part
of it. The rollup's head itself is no base for a branch that holds only some parts: it would undo the others
there, with no conflict. A conflict that is left is a real one, and the merge's message names the base. A
commit that is not what git makes of its parent and that head is read as it is, and named.

**No change is lost without a word**, whatever the way the merges were made. A file that only commits in one
part's history changed, or only commits of main, has to be that part's own, or main's own, in the result:
`make`, `check`, `land` and `bring-main` look at every file and stop where one is not. A file that two sides
changed since they parted is listed by `check`, main counted as a side, for the reviewer to read as merged.

**GitHub makes the last merge itself, from the plain history.** That is the same merge until something the
rollup is built on lands after it was made. So `check` and `land` make GitHub's merge into main as it is now
and the right one, `land` again each time main moves while it waits, and stop where the two differ: the
rollup is then made anew (`make --instead-of`). `finish` compares the commit that main got.

**A part that is taken back stays out of main.** Between the opening and the merge lies a whole run of the
tests, and in that time a part can be closed, made a draft, pointed at another branch, pushed to or
turned down. So a rollup never has auto-merge. `land` looks at it and every part each 20 seconds while
the tests run, once more when `test` is green, and merges at once, squashed and tied to the approved head;
else it stops and says which part and why. It leaves nothing on at GitHub, so it can be ended and run
again. A rollup that has auto-merge on is refused. One gap is left, the second or so between that look and
the merge: a part taken back in it still goes in, and `finish` names one that was closed then, and says so
when main moved in it and GitHub's merge came out wrong.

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
import contextlib
import itertools
import json
import os
import re
import subprocess
import sys
import time
from collections.abc import Callable, Iterator, Sequence
from dataclasses import dataclass, field
from pathlib import Path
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
# The number GitHub ends a squashed commit's subject with, and any mention of an issue or pull request.
SQUASHED = re.compile(r"\(#([1-9]\d*)\)$")
MENTION = re.compile(r"(?<![\w/&])#([1-9]\d*)\b")
# How often `land` looks while it waits, how many looks in a row may fail to be read, and how many in a row
# may show no run that counts, since GitHub lists an asked run's checks late.
LOOK_SECONDS = 20.0
BLIND_LOOKS = 3
NO_RUN_LOOKS = 9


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

    def pause(self, seconds: float) -> None:
        time.sleep(seconds)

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
    # What merging it into main changes.
    files: frozenset[str]
    # What its merge's message says of a common base that is not git's own; "" when it is.
    note: str = ""

    @property
    def row(self) -> lib_rollup.Row:
        return lib_rollup.Row(self.pull.number, self.pull.title, self.pull.head, self.review)


@dataclass(frozen=True)
class Own:
    """A commit of the rollup's own, as it stands in the rollup's branch."""

    commit: str
    subject: str


@dataclass(frozen=True)
class Landed:
    """What main holds as one squashed commit: that commit, the pull request's number and its branch's head."""

    commit: str
    number: int
    head: str
    rollup: bool

    def __str__(self) -> str:
        return f"{'the rollup ' if self.rollup else ''}#{self.number} (head {self.head})"


@dataclass
class Plan:
    """What `make` would push: the commit of main it starts at, the parts, its head, and who stays out and why."""

    main: str
    head: str
    parts: list[Part] = field(default_factory=list)
    left_out: list[tuple[int, str]] = field(default_factory=list)
    own: list[Own] = field(default_factory=list)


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

    def tests(self, number: int) -> str:
        """How the head's tests stand, in tools/lib_pr_tests.sh's word: none, replaced, running, green or red."""
        seen = self.shell.out(["gh", "pr", "view", str(number), "-R", self.repo, "--json", "statusCheckRollup"])
        script = '. "$1" && pr_tests_state "$2"'
        return self.shell.out(["bash", "-c", script, "bash", str(TOOLS / "lib_pr_tests.sh"), seen]).strip()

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


def fetch(shell: Shell, numbers: Sequence[int]) -> dict[int, str]:
    """Main and the head of each pull request, as objects, with each head's hash: the refs they come under
    are removed again."""
    refs = {number: f"refs/rollup/{os.getpid()}/{number}" for number in numbers}
    shell.git(
        "fetch",
        "--quiet",
        "--no-tags",
        "origin",
        f"+refs/heads/{BASE}:refs/remotes/origin/{BASE}",
        *(f"+refs/pull/{number}/head:{ref}" for number, ref in refs.items()),
    )
    heads = {number: shell.git("rev-parse", ref) for number, ref in refs.items()}
    for ref in refs.values():
        shell.git("update-ref", "-d", ref)
    return heads


def is_ancestor(shell: Shell, older: str, newer: str) -> bool:
    done = shell.run(["git", "merge-base", "--is-ancestor", older, newer])
    if done.code not in (0, 1):
        raise RollupError(f"could not compare {older[:9]} with {newer[:9]}: {done.err.strip()}")
    return done.code == 0


def main_now(shell: Shell) -> str:
    return shell.git("rev-parse", f"refs/remotes/origin/{BASE}")


def pull_heads(shell: Shell) -> dict[int, str]:
    """The last head of every pull request GitHub keeps, open or not, read without its commits."""
    found: dict[int, str] = {}
    for line in shell.git("ls-remote", "origin", "refs/pull/*/head").split("\n"):
        if match := re.fullmatch(r"([0-9a-f]+)\s+refs/pull/(\d+)/head", line):
            found[int(match.group(2))] = match.group(1)
    return found


def own_history(shell: Shell, heads: Sequence[str], main: str) -> set[str]:
    """The commits that `heads` hold and `main` does not."""
    return set(shell.git("rev-list", *heads, "--not", main).split())


def landed_on(shell: Shell, main: str, heads: Sequence[str]) -> list[Landed]:
    """What `main` holds squashed and is to be read as merged: every rollup, whether or not one of `heads` has
    taken it from main, and each single pull request that shares commits with one of them which main has not."""
    log = shell.git("log", "--first-parent", "--format=%H%x00%B%x00", main).split("\0")
    history = own_history(shell, heads, main)
    # Where those histories leave main. What shares commits with them landed after the oldest of these.
    leaves = {line[1:] for line in shell.git("rev-list", "--boundary", *heads, "--not", main).split() if line[0] == "-"}
    commits = [commit.strip() for commit in log[::2]]
    since = max((at for at, commit in enumerate(commits) if commit in leaves), default=0)
    tips = pull_heads(shell)
    found: list[tuple[str, int, list[lib_rollup.Row]]] = []
    for at, (commit, message) in enumerate(zip(commits, log[1::2], strict=False)):
        subject = SQUASHED.search(message.split("\n", 1)[0].rstrip())
        number = int(subject.group(1)) if subject else 0
        rows = lib_rollup.read_rows(message)
        if number in tips and (rows or at < since):
            found.append((commit, number, rows))
    if found:
        fetch(shell, sorted({number for _commit, number, _rows in found}))
    landed: list[Landed] = []
    for commit, number, rows in found:
        if not rows and not own_history(shell, [tips[number]], main) & history:
            continue
        tree, conflicts = merge(shell, f"{commit}^", tips[number])
        if conflicts or tree != tree_of(shell, commit):
            print(f"note: {commit[:9]} is read as it is: it is not what git makes of its parent and #{number}'s head")
            continue
        landed.append(Landed(commit, number, tips[number], bool(rows)))
        for row in rows:
            if shell.run(["git", "merge-base", "--is-ancestor", row.head, tips[number]]).code != 0:
                print(
                    f"note: #{number} does not hold the head it names for #{row.number}, so a branch on that is plain"
                )
    return landed


@contextlib.contextmanager
def as_merged(shell: Shell, landed: Sequence[Landed]) -> Iterator[dict[str, str]]:
    """The environment in which git reads each of those as merged into main, its head a second parent of
    its commit there. Replace refs of this process's own say so, which no other git sees."""
    if not landed:
        yield {}
        return
    prefix = f"refs/rollup/{os.getpid()}/replace/"
    env = {"GIT_REPLACE_REF_BASE": prefix}
    try:
        for one in landed:
            parents = shell.git("rev-list", "--parents", "-n", "1", one.commit).split()[1:]
            shell.out(["git", "replace", "--force", "--graft", one.commit, *parents, one.head], env=env)
        yield env
    finally:
        for one in landed:
            shell.run(["git", "update-ref", "-d", prefix + one.commit])


def merge(
    shell: Shell, onto: str, head: str, env: dict[str, str] | None = None, base: str | None = None
) -> tuple[str, list[str]]:
    """The tree git makes of merging `head` into `onto`, and the files it cannot merge."""
    command = ["git", "merge-tree", "--write-tree", "--name-only", "--no-messages"]
    if base is not None:
        command.append(f"--merge-base={base}")
    done = shell.run([*command, onto, head], env=env)
    lines = [line for line in done.out.split("\n") if line]
    if done.code not in (0, 1) or not lines:
        raise RollupError(f"could not merge {head[:9]} into {onto[:9]}: {done.err.strip()}")
    return lines[0], sorted(set(lines[1:])) if done.code == 1 else []


def tree_of(shell: Shell, commit: str) -> str:
    return shell.git("rev-parse", f"{commit}^{{tree}}")


def paths(text: str) -> set[str]:
    return {path for path in text.split("\0") if path}


def bases(shell: Shell, one: str, other: str, env: dict[str, str] | None = None) -> list[str]:
    done = shell.run(["git", "merge-base", "--all", one, other], env=env)
    if done.code not in (0, 1):
        raise RollupError(f"no common base of {one[:9]} and {other[:9]}: {done.err.strip()}")
    return sorted(done.out.split())


def base_note(shell: Shell, onto: str, head: str, landed: Sequence[Landed], env: dict[str, str]) -> str:
    """What a merge's message says of its common base; "" when git takes that base by itself."""
    taken = bases(shell, onto, head, env)
    plain = bases(shell, onto, head)
    new = [base for base in taken if base not in plain]
    if not new:
        return ""
    read = [str(one) for one in landed if any(is_ancestor(shell, base, one.head) for base in new)]
    return (
        f"Common base: {' and '.join(taken)}. {BASE} holds {' and '.join(sorted(read))} as one squashed commit,"
        " which is read here as a merge of that head."
    )


def brings(shell: Shell, main: str, head: str, env: dict[str, str]) -> frozenset[str]:
    """The files that merging `head` into `main` changes."""
    tree = merge(shell, main, head, env)[0]
    return frozenset(paths(shell.out(["git", "diff", "--name-only", "-z", main, tree])))


def some(files: Sequence[str]) -> str:
    more = len(files) - SHOWN_FILES
    return ", ".join(files[:SHOWN_FILES]) + (f" and {more} more" if more > 0 else "")


def touched(shell: Shell, tips: Sequence[str], without: str, env: dict[str, str], skip: Sequence[str] = ()) -> set[str]:
    """The files that commits in the history of `tips` and not of `without` change, those in `skip` aside. A merge
    changes a file where it holds neither side's version, which no choice of a common base has a say in."""
    listing = ["git", "log", "-c", "--name-only", "--no-renames", "-z", "--format=%x01%H%x00"]
    found: set[str] = set()
    for entry in shell.out([*listing, *tips, "--not", without], env=env).split("\x01"):
        commit, _, names = entry.partition("\0")
        if commit not in skip:
            found |= paths(names.lstrip("\0").removeprefix("\n"))
    return found


def renames(shell: Shell, merges: Sequence[tuple[str, str]], env: dict[str, str]) -> dict[str, set[str]]:
    """Every name of each file that a side of one of these merges renamed since their common base, by each of
    them: git carries the other side's change over to the new name."""
    names: dict[str, set[str]] = {}
    for merged in merges:
        for base in bases(shell, *merged, env):
            for side in merged:
                listing = ["git", "diff", "-M", "-l0", "--diff-filter=R", "--name-status", "-z", base, side]
                said = shell.out(listing, env=env).split("\0")
                for old, new in zip(said[1::3], said[2::3], strict=False):
                    together = names.get(old, {old}) | names.get(new, {new})
                    names.update(dict.fromkeys(together, together))
    return names


@dataclass(frozen=True)
class Joined:
    """A result to look at: its tree or commit, the tips whose histories it joins, the merges that made it as
    (onto, head), the commits those merges are, and each side by its name: main and the parts."""

    result: str
    tips: list[str]
    merges: list[tuple[str, str]]
    made: list[str]
    sides: dict[str, str]


def lost(shell: Shell, joined: Joined, env: dict[str, str]) -> list[str]:
    """What the result lacks of a side: files that only commits in that side's history changed, and that are
    not as it has them."""
    found: list[str] = []
    for name, head in joined.sides.items():
        differs = paths(shell.out(["git", "diff", "--name-only", "--no-renames", "-z", head, joined.result]))
        others = touched(shell, joined.tips, head, env, joined.made)
        gone = differs - others
        if gone:
            names = renames(shell, joined.merges, env)
            gone = {path for path in gone if not names.get(path, set()) & others}
        if gone:
            found.append(f"a change is lost: nothing but {name} changed {some(sorted(gone))}, and it is not as there")
    return found


def shared(shell: Shell, sides: dict[str, str], env: dict[str, str]) -> dict[str, list[str]]:
    """The files that two sides changed since they parted, each with the names of those sides."""
    found: dict[str, set[str]] = {}
    for (one, its), (other, others) in itertools.combinations(sides.items(), 2):
        for path in touched(shell, [its], others, env) & touched(shell, [others], its, env):
            found.setdefault(path, set()).update((one, other))
    return {path: [name for name in sides if name in found[path]] for path in sorted(found)}


def failed_checks(
    shell: Shell, repo: str, base: str, pull: Pull, files: frozenset[str], env: dict[str, str]
) -> list[str]:
    """What CI's checks of a pull request itself say against this one, taken alone. `env` has each take the
    common base the merge takes, so that a landed rollup's files do not count as the pull request's."""
    flags = ci_classify.classify(sorted(files))
    failures: list[str] = []
    for check in CHECKS:
        if not check.when(flags):
            continue
        args = [sys.executable, str(TOOLS / check.script), "--base", base, "--head", pull.head]
        if check.reads_pull:
            args += ["--pr", str(pull.number), "--repo", repo]
        done = shell.run(args, env=env)
        if done.code != 0:
            said = [line for line in (done.out + done.err).split("\n") if line.strip()]
            failures.append(f"tools/{check.script}: {said[0].removeprefix('FAILED: ') if said else 'failed'}")
    return failures


def commit_tree(shell: Shell, role: str | None, message: str, tree: str, *parents: str) -> str:
    """A commit of `tree`. With no role it is for looking at only, by nobody."""
    command = ["git", "commit-tree", tree, *(word for parent in parents for word in ("-p", parent))]
    if role is not None:
        return shell.out(shell.as_role(role, *command), message).strip()
    nobody = {
        f"GIT_{who}_{what}": value
        for who in ("AUTHOR", "COMMITTER")
        for what, value in (("NAME", "dry run"), ("EMAIL", "dry-run@example.invalid"))
    }
    return shell.out(command, message, nobody).strip()


def add_own(shell: Shell, plan: Plan, given: str, role: str | None) -> None:
    """Puts the change that commit `given` makes on top of the rollup, as a commit of the rollup's own."""
    found = shell.run(["git", "rev-parse", "--verify", "--quiet", f"{given}^{{commit}}"])
    if found.code != 0:
        raise RollupError(f"--with {given}: there is no such commit here")
    original = found.out.strip()
    parents = shell.git("rev-list", "--parents", "-n", "1", original).split()[1:]
    if len(parents) != 1:
        raise RollupError(f"--with {given}: it has {len(parents)} parents, and a commit of the rollup's own has one")
    tree, conflicts = merge(shell, plan.head, original, base=parents[0])
    if conflicts:
        raise RollupError(f"--with {given}: it conflicts with the rollup in {some(conflicts)}")
    if tree == tree_of(shell, plan.head):
        raise RollupError(f"--with {given}: it changes nothing in the rollup")
    message = shell.git("log", "-1", "--format=%B", original)
    message += f"\n\nA commit of the rollup's own, which no part holds; taken from {original}.\n"
    plan.head = commit_tree(shell, role, message, tree, plan.head)
    plan.own.append(Own(plan.head, shell.git("log", "-1", "--format=%s", plan.head)))


def build(shell: Shell, github: GitHub, numbers: Sequence[int], role: str | None, own: Sequence[str] = ()) -> Plan:
    """Makes the merges, one part after the other, then the rollup's own commits, and says who stays out."""
    pulls = [github.pull(number) for number in numbers]
    heads = fetch(shell, numbers)
    main = main_now(shell)
    plan = Plan(main=main, head=main)
    landed = landed_on(shell, main, list(heads.values()))
    merges: list[tuple[str, str]] = []
    made: list[str] = []
    with as_merged(shell, landed) as env:
        for pull in pulls:
            reason = why_not(pull)
            review = ""
            if not reason:
                review, reason = approval(pull.head, pull.author, github.reviews(pull.number))
            files: frozenset[str] = frozenset()
            if not reason:
                files = brings(shell, main, pull.head, env)
                reason = "; ".join(failed_checks(shell, github.repo, main, pull, files, env))
            if not reason:
                tree, conflicts = merge(shell, plan.head, pull.head, env)
                reason = conflict(shell, plan, pull, conflicts, env)
            if reason:
                plan.left_out.append((pull.number, reason))
                continue
            note = base_note(shell, plan.head, pull.head, landed, env)
            message = f"#{pull.number}: {pull.title}\n\nIts approved head {pull.head}, merged into the rollup.\n"
            message += f"{note}\n" if note else ""
            merges.append((plan.head, pull.head))
            plan.head = commit_tree(shell, role, message, tree, plan.head, pull.head)
            made.append(plan.head)
            plan.parts.append(Part(pull, review, files, note))
        sides = {BASE: main, **{f"#{part.pull.number}": part.pull.head for part in plan.parts}}
        gone = lost(shell, Joined(plan.head, [plan.head], merges, made, sides), env)
    if gone:
        raise RollupError(f"nothing was written, since the merges are not right: {'; '.join(gone)}")
    for given in own:
        add_own(shell, plan, given, role)
    return plan


def conflict(shell: Shell, plan: Plan, pull: Pull, conflicts: list[str], env: dict[str, str]) -> str:
    """Whom the pull request conflicts with and where; "" when it does not."""
    if not conflicts:
        return ""
    alone = merge(shell, plan.main, pull.head, env)[1]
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


def compose_body(parts: Sequence[Part], main: str, own: Sequence[Own] = ()) -> str:
    """The rollup's description, which becomes the one commit's message: everything in it follows from the
    parts, the commit of main and the rollup's own commits, so that `check` can make it again."""
    made = f"The branch is {BASE} at {main} and one merge for each approved head above, in that order, none with a"
    made += " conflict"
    added = "the merges add nothing"
    if own:
        made += ", and the commits of the rollup's own named below, which no part holds"
        added += ", what the rollup's own commits add is for its reviewer to read"
    made += ", and nothing else; `tools/rollup.py check` makes the same merges again and compares."
    head = "\n\n".join(
        [
            f"{len(parts)} approved pull requests go into {BASE} together, with one run of the tests for all of them.",
            lib_rollup.table([part.row for part in parts]),
            made,
            *(["\n".join(lib_rollup.own_line(one.commit, one.subject) for one in own)] if own else []),
            "## Architecture questions",
            f"No new piece or dependency: {added}, and each part answers for itself below.",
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
    own: Sequence[str] = (),
) -> int:
    old = None
    if instead_of is not None:
        old = github.pull(instead_of)
        if old.state != "open" or not lib_rollup.read_rows(old.body):
            raise RollupError(f"#{instead_of} is no open rollup, so nothing can be made in its place")
    if not dry_run and role is None:
        raise RollupError("this writes to GitHub: pass --role (claude-coder, or claude-orchestrator for docs alone)")
    plan = build(shell, github, numbers, None if dry_run else role, own)
    for part in plan.parts:
        print(f"in:       #{part.pull.number} at {part.pull.head[:9]}  {part.pull.title}")
        if part.note:
            print(f"          {part.note}")
    for number, reason in plan.left_out:
        print(f"left out: #{number}: {reason}")
    if len(plan.parts) < 2:
        raise RollupError(
            "fewer than two can go in, so there is no rollup and nothing was written"
            + (f"; land #{plan.parts[0].pull.number} alone with tools/land-prs.sh" if plan.parts else "")
        )
    for one in plan.own:
        print(f"its own:  {one.commit[:9]}  {one.subject}")
    title = compose_title(plan.parts, about)
    body = compose_body(plan.parts, plan.main, plan.own)
    branch = branch_name(plan)
    short = [part.pull.number for part in plan.parts if closed_fence(part.pull.text) not in body]
    if short:
        print(f"cut:      the description of {', '.join(f'#{number}' for number in short)}, to fit GitHub's limit")
    labels = sorted({label for part in plan.parts for label in part.pull.labels if label in CARRIED_LABELS})
    if dry_run:
        with_own = f" and {len(plan.own)} of its own" if plan.own else ""
        print(f"\nwould push {plan.main[:9]} and {len(plan.parts)} merges{with_own} as {branch}")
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


def own_commits(shell: Shell, way: Walk, text: str) -> list[Own]:
    """The commits of the rollup's own: those of its history that are no merge and that `text` names."""
    lines = set(text.split("\n"))
    found: list[Own] = []
    for commit in way.others:
        subject = shell.git("log", "-1", "--format=%s", commit)
        parents = shell.git("rev-list", "--parents", "-n", "1", commit).split()[1:]
        if len(parents) == 1 and lib_rollup.own_line(commit, subject) in lines:
            found.append(Own(commit, subject))
    return found


def by_name(way: Walk, rows: Sequence[lib_rollup.Row]) -> dict[str, str]:
    """Main where the rollup starts and each head it merges, by the name a person knows it under."""
    numbers = {row.head: f"#{row.number}" for row in rows}
    return {BASE: way.main, **{numbers.get(head, head[:9]): head for _commit, _onto, head in way.merges}}


def beside_main(shell: Shell, head: str, way: Walk, sides: dict[str, str], main: str, env: dict[str, str]) -> str:
    """Why GitHub's own merge of the rollup into `main`, main as it is by now, would not be the right one; ""
    when it is. GitHub reads the plain history, `env` the one with what main holds squashed read as merged."""
    if main == way.main:
        return ""
    anew = "so make the rollup anew (`make --instead-of`)"
    plain, conflicts = merge(shell, main, head)
    if conflicts:
        return f"{BASE} is at {main[:9]} by now and GitHub cannot merge it there, for {some(conflicts)}, {anew}"
    right = merge(shell, main, head, env)[0]
    if plain != right:
        wrong = paths(shell.out(["git", "diff", "--name-only", "--no-renames", "-z", plain, right]))
        return (
            f"{BASE} has taken something since that this rollup is built on, and GitHub's merge would get"
            f" {some(sorted(wrong))} wrong with no conflict, {anew}"
        )
    merges = [*((onto, part) for _commit, onto, part in way.merges), (main, head)]
    made = [commit for commit, _onto, _part in way.merges]
    gone = lost(shell, Joined(plain, [main, head], merges, made, {**sides, BASE: main}), env)
    return f"merged into {BASE} at {main[:9]}, {'; '.join(gone)}, {anew}" if gone else ""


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
        wrong.append(auto_merging(number))
    if rollup.base != BASE:
        wrong.append(f"it goes into {rollup.base} and not into {BASE}")
    if rollup.author in APPROVERS:
        wrong.append(f"its author {rollup.author} is one who approves, and nobody approves their own work")
    own = own_commits(shell, way, rollup.text)
    for commit in way.others:
        if commit not in {one.commit for one in own}:
            wrong.append(f"commit {commit[:9]} is no merge of a part: {shell.git('log', '-1', '--format=%s', commit)}")
    if [head for _commit, _onto, head in way.merges] != [row.head for row in rows]:
        wrong.append("its merges are not the table's heads, one for each and in that order")
    main = main_now(shell)
    sides = by_name(way, rows)
    landed = landed_on(shell, main, [rollup.head])
    with as_merged(shell, landed) as env:
        for commit, onto, head in way.merges:
            tree, conflicts = merge(shell, onto, head, env)
            if conflicts:
                wrong.append(f"merge {commit[:9]} resolves a conflict in {some(conflicts)}")
            elif tree != tree_of(shell, commit):
                wrong.append(f"merge {commit[:9]} holds something git's own merge of {head[:9]} does not")
            note = base_note(shell, onto, head, landed, env)
            if note:
                print(f"- merge {commit[:9]}: {note}")
        for row, pull in zip(rows, pulls, strict=True):
            review, reason = approval(row.head, pull.author, github.reviews(row.number))
            files = brings(shell, way.main, row.head, env)
            if pull.head != row.head:
                reason = f"its head is now {pull.head[:9]}, not the {row.head[:9]} that went in"
            if not rollup.merged:
                reason = why_not(pull) or reason
            if not reason:
                reason = "; ".join(failed_checks(shell, github.repo, way.main, pull, files, env))
            print(f"- #{row.number} at {row.head}: {reason or f'approved there, {review}'}")
            if reason:
                wrong.append(f"#{row.number}: {reason}")
            parts.append(Part(pull, review, files))
            for label in sorted(pull.labels & set(CARRIED_LABELS) - rollup.labels):
                wrong.append(f"#{row.number} has the label {label} and the rollup has not")
        merges = [(onto, head) for _commit, onto, head in way.merges]
        made = [commit for commit, _onto, _head in way.merges]
        wrong += lost(shell, Joined(rollup.head, [rollup.head], merges, made, sides), env)
        if not rollup.merged:
            print(f"- {BASE} is at {main} now")
            stale = beside_main(shell, rollup.head, way, sides, main, env)
            wrong += [stale] if stale else []
        both = shared(shell, sides, env)
    for one in own:
        touched = shell.out(["git", "diff", "--name-only", f"{one.commit}^", one.commit]).split()
        print(f"- a commit of the rollup's own, to be read by the reviewer: {one.commit} {one.subject}")
        print(f"    {some(touched)}")
    print(f"- merged again from those heads: tree {tree_of(shell, rollup.head)}")
    print("- files more than one side changes, to be read as they are merged:" + ("" if both else " none"))
    for path, names in both.items():
        print(f"    {path} ({', '.join(names)})")

    body = compose_body(parts, way.main, own)
    if body != rollup.text:
        wrong.append("its description is not the one its parts give now (`--text FILE` writes that one)")
    if text_file is not None:
        text_file.write_text(body + "\n", encoding="utf-8")
    if wrong:
        print("\nNOT the sum of approved heads:")
        for line in wrong:
            print(f"- {line}")
        return 1
    if own:
        print(f"\nThe sum of approved heads and {len(own)} of its own, listed above, which no part's review covers.")
    else:
        print("\nThe sum of approved heads and nothing else.")
    return 0


# ---------------------------------------------------------------------------------------------- land ---


def auto_merging(number: int) -> str:
    return (
        f"#{number} has auto-merge on, which merges it with nobody looking at its parts: turn it off"
        f" (`gh pr merge {number} --disable-auto`, as the identity that opened it), then run `land`"
    )


def unfit(github: GitHub, rollup: Pull, heads: dict[int, str]) -> str:
    """Why the rollup must not merge, as it and its parts stand at GitHub now; "" when nothing speaks against it."""
    seen = github.look([rollup.number, *heads])
    if seen[rollup.number].auto_merge:
        return auto_merging(rollup.number)
    for number, head in {rollup.number: rollup.head, **heads}.items():
        pull = seen[number]
        if pull.state != "OPEN":
            return f"#{number} was {pull.state.lower()}"
        if pull.draft:
            return f"#{number} is a draft"
        if pull.base != BASE:
            return f"#{number} goes into {pull.base} and not into {BASE}"
        if pull.head != head:
            return f"#{number}'s head is now {pull.head[:9]}, not the {head[:9]} that was checked"
        if not pull.approved:
            return f"#{number} is no longer approved"
    return ""


def moved(shell: Shell, rollup: Pull, main: str) -> str:
    """What `beside_main` says of the rollup and the commit main is at now."""
    way = walk(shell, rollup.head)
    with as_merged(shell, landed_on(shell, main, [rollup.head])) as env:
        return beside_main(shell, rollup.head, way, by_name(way, lib_rollup.read_rows(rollup.body)), main, env)


def wait(shell: Shell, github: GitHub, rollup: Pull, heads: dict[int, str]) -> str:
    """Waits until `test` is green and the look made right after still finds nothing against the rollup: ""
    then, for the merge to follow at once, else why it must not merge."""
    blind = absent = 0
    looked_at = ""
    while True:
        try:
            tests = github.tests(rollup.number)
            fetch(shell, [])
            main = main_now(shell)
            reason = moved(shell, rollup, main) if main != looked_at else ""
            looked_at = main
            # Read last: the merge follows this look.
            reason = reason or unfit(github, rollup, heads)
        except RollupError as error:
            blind += 1
            if blind >= BLIND_LOOKS:
                return f"GitHub could not be read: {error}"
        else:
            blind = 0
            absent = absent + 1 if tests in ("none", "replaced") else 0
            if reason or tests == "green":
                return reason
            if tests == "red":
                return "its `test` check is red"
            if absent >= NO_RUN_LOOKS:
                return f"no run of its tests counts on its head ({tests}); `land`, run again, asks for one"
        shell.pause(LOOK_SECONDS)


def cmd_land(shell: Shell, github: GitHub, number: int, *, role: str | None) -> int:
    if role is None:
        raise RollupError("this writes to GitHub: pass --role, the one the rollup was made with")
    rollup = github.pull(number)
    heads = {row.number: row.head for row in lib_rollup.read_rows(rollup.body)}
    # Before anything else: any other number is left as it is.
    if not heads:
        raise RollupError(f"#{number}'s description has no table of parts, so it is no rollup")
    if rollup.merged:
        raise RollupError(f"#{number} has merged: `finish` is next")
    if rollup.state != "open":
        raise RollupError(f"#{number} is not open")
    reason = approval(rollup.head, rollup.author, github.reviews(number))[1]
    if reason:
        raise RollupError(f"#{number} cannot land: {reason}")
    if cmd_check(shell, github, number, None) != 0:
        return 1
    # It leaves a run under way and a green `test` as they are, and refuses a red one.
    if show(shell.run(shell.as_role(role, str(TOOLS / "request-ci.sh"), str(number)))):
        reason = "its tests could not be asked for"
    else:
        reason = wait(shell, github, rollup, heads)
    if reason:
        print(f"stopped: {reason}")
        return 1
    merging = ["gh", "pr", "merge", str(number), "-R", github.repo, "--squash", "--match-head-commit", rollup.head]
    shell.out(shell.as_role(role, *merging))
    # Merged by now, so this waits for nothing: it names `finish` and main's run.
    show(shell.run([str(TOOLS / "await-merge.sh"), str(number)]))
    return 0


# -------------------------------------------------------------------------------------------- finish ---


def carried(
    shell: Shell, github: GitHub, rollup: Pull, parts: Sequence[Part], main: str, rows: Sequence[lib_rollup.Row]
) -> list[tuple[Pull, int]]:
    """The pull requests the description names that did not merge by themselves and whose head is in the history
    of a part's, and so in main inside that part; with each comes the part's number. `parts` are those that are
    proved to be in, and a head that `main`, where the rollup starts, had before owes it nothing."""
    texts = [rollup.text, *(part.pull.text for part in parts)]
    named = {int(found) for text in texts for found in MENTION.findall(text)}
    named -= {rollup.number, *(row.number for row in rows)}
    if not named or not parts:
        return []
    histories = {part.pull.number: own_history(shell, [part.pull.head], main) for part in parts}
    found: list[tuple[Pull, int]] = []
    for number, head in sorted(pull_heads(shell).items()):
        holder = next((part for part, history in histories.items() if head in history), None)
        if number not in named or holder is None:
            continue
        pull = github.pull(number)
        if not pull.merged and pull.head == head:
            found.append((pull, holder))
    return found


def as_it_should(shell: Shell, rollup: Pull) -> bool:
    """Whether the commit main got is the right merge of the rollup into the main it met there."""
    before = f"{rollup.merge_commit}^"
    with as_merged(shell, landed_on(shell, before, [rollup.head])) as env:
        tree, conflicts = merge(shell, before, rollup.head, env)
    return not conflicts and tree == tree_of(shell, rollup.merge_commit)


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
    failed = not as_it_should(shell, rollup)
    if failed:
        print(f"WRONG: {rollup.merge_commit[:9]} in {BASE} is not the right merge of #{number}, whose head is")
        print(f"{rollup.head}: something it is built on landed just before it. Compare the two and mend {BASE}.")
    branches: list[str] = []
    parts: list[Part] = []
    proved: list[Part] = []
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
        proved.append(parts[-1])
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
    way = walk(shell, rollup.head)
    for pull, holder in carried(shell, github, rollup, proved, way.main, rows):
        if pull.state != "open":
            if pull.closed_at < rollup.closed_at:
                print(f"left as it is: #{pull.number}, held by #{holder}: it was closed before #{number} merged")
                continue
            # A finish that failed later on closed it, and its branch is still to be retired.
            print(f"closed already: #{pull.number}, in {BASE} inside #{holder}")
            branches.append(pull.branch)
            continue
        if dry_run:
            print(f"would close #{pull.number}, held by #{holder}, and retire {pull.branch}")
            continue
        assert role is not None
        comment = (
            f"In {BASE} with the rollup #{number}, inside #{holder}, whose history holds its head {pull.head[:9]}."
        )
        shell.out(shell.as_role(role, "gh", "pr", "close", str(pull.number), "-R", github.repo, "--comment", comment))
        print(f"closed: #{pull.number}, in {BASE} inside #{holder}")
        branches.append(pull.branch)
    if compose_body(parts, way.main, own_commits(shell, way, rollup.text)) != rollup.text:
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


def worktree_of(shell: Shell, branch: str) -> str:
    """The worktree that has the branch checked out, or ""."""
    path = ""
    for line in shell.git("worktree", "list", "--porcelain").split("\n"):
        if line.startswith("worktree "):
            path = line.removeprefix("worktree ")
        elif line == f"branch refs/heads/{branch}":
            return path
    return ""


def cmd_bring_main(shell: Shell, branch: str, *, dry_run: bool) -> int:
    tree = worktree_of(shell, branch)
    if not tree:
        raise RollupError(f"no worktree has {branch} checked out, and main is merged into it there")
    there = ["git", "-C", tree]
    under_way = shell.run([*there, "rev-parse", "--verify", "--quiet", "MERGE_HEAD"]).code == 0
    if under_way or shell.out([*there, "status", "--porcelain", "--untracked-files=no"]).strip():
        raise RollupError(f"{tree} has uncommitted changes or a merge under way, which are left as they are")
    fetch(shell, [])
    main = main_now(shell)
    head = shell.git("rev-parse", f"refs/heads/{branch}")
    if is_ancestor(shell, main, head):
        print(f"{branch} has {BASE} at {main[:9]} already")
        return 0
    landed = landed_on(shell, main, [head])
    with as_merged(shell, landed) as env:
        note = base_note(shell, head, main, landed, env)
        if note:
            print(note)
        result, conflicts = merge(shell, head, main, env)
        sides = {BASE: main, branch: head}
        gone = [] if conflicts else lost(shell, Joined(result, [head, main], [(head, main)], [], sides), env)
        if gone:
            raise RollupError(f"nothing was merged, since the merge is not right: {'; '.join(gone)}")
        if dry_run:
            said = f"with conflicts in {', '.join(conflicts)}" if conflicts else "without a conflict"
            print(f"would merge {BASE} at {main[:9]} into {branch} in {tree}, {said}; dry run: nothing was merged")
            return 0
        message = f"Merge {BASE} ({main[:9]}) into {branch}" + (f"\n\n{note}" if note else "")
        merging = [*there, "-c", "rerere.enabled=false", "merge", "--no-ff", "--no-commit", "-m", message, main]
        done = shell.run(merging, env=env)
        if shell.run([*there, "rev-parse", "--verify", "--quiet", "MERGE_HEAD"]).code != 0:
            raise RollupError(f"git did not merge: {done.err.strip() or done.out.strip()}")
    conflicts = shell.out([*there, "diff", "--name-only", "--diff-filter=U"]).split()
    print(f"merged {BASE} at {main[:9]} into {branch} in {tree}, and committed nothing")
    if conflicts:
        print("conflicts, left in the working tree for a person:")
        for path in conflicts:
            print(f"    {path}")
    print(f"next: {'resolve them, ' if conflicts else ''}review the merge (merging-main), then `git -C {tree} commit`")
    return 1 if conflicts else 0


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
  uv run python tools/rollup.py make --role claude-coder --with 1a2b3c4d5 2889 2780
  uv run python tools/rollup.py bring-main --dry-run feature-quiet-yak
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
        "--with",
        dest="own",
        metavar="COMMIT",
        action="append",
        default=[],
        help="put this commit's change on top, as a commit of the rollup's own (may be repeated)",
    )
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
    bring = commands.add_parser("bring-main", help="merge main into a branch in its worktree", allow_abbrev=False)
    bring.add_argument("branch", metavar="BRANCH", help="a local branch that a worktree has checked out")
    for writer in (make, finish, bring):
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
        if args.command == "bring-main":
            return cmd_bring_main(shell, args.branch, dry_run=args.dry_run)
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
            own=args.own,
        )
    except (RollupError, lib_ci.CiError) as error:
        print(f"tools/rollup.py: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
