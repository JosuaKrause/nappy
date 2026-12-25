#!/usr/bin/env python3
"""Puts files of evidence on the page of pictures' branch without checking it out.

The pictures made for the page of pictures live on that branch, so that they do not go into main
(inbox #2834 in bouncy-bunny); the page links each one by the commit that holds it. Each file goes to
`docs/evidence/<folder>/` there, as it would in main.

Nothing is checked out: the files are written as objects, the branch's tree is read into a temporary
index, one commit is made on the branch's head and pushed, never forced. The commit and the push run
as the GitHub role given (tools/agent-identity.py). A lock in the repository's git folder keeps the
builders of one clone apart, since several write at once, and a push refused because the branch moved
is made again on the new head.

The branch is public, so a file goes there only when it carries nothing beyond what shows it
(tools/lib_picture_metadata.py): a picture or clip with camera data, a place, XMP, a comment or a color
profile its colors do not need is refused, and so is a file that is neither a picture nor text.
tools/evidence_picture.py writes a clean copy.

The branch is never merged, deleted or force-pushed while its pictures are linked.

  uv run python tools/page-branch.py --role claude-coder \\
      --folder brisk-gecko-the-door-2026-12-28 door.webp walk.clip.webp
"""

from __future__ import annotations

import argparse
import fcntl
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.parse
from collections.abc import Callable, Iterator, Sequence
from contextlib import contextmanager
from dataclasses import dataclass
from pathlib import Path

import check_evidence_folders
import lib_picture_metadata

ROOT = Path(__file__).resolve().parent.parent
BRANCH = "art-brisk-toad-every-new-model"
REMOTE = "origin"
ROLES = ("claude-coder", "claude-orchestrator", "codex-coder")
FOLDER = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*-\d{4}-\d{2}-\d{2}$")
ATTEMPTS = 8
LOCK_WAIT_SECONDS = 600.0
GIT_TIMEOUT_SECONDS = 600

Wrap = Callable[[list[str]], list[str]]
"""Turns a git command that writes into the command that runs it as a GitHub role."""


class PageError(RuntimeError):
    """Why nothing was put on the branch."""


@dataclass(frozen=True)
class Put:
    """What a call did: the commit that holds the files, whether it is new, and each file's path there."""

    commit: str
    new: bool
    paths: list[str]


def identity_wrap(role: str) -> Wrap:
    """Runs a command as `role` through tools/agent-identity.py."""
    wrapper = [sys.executable, str(ROOT / "tools" / "agent-identity.py"), "run", role, "--"]
    return lambda command: [*wrapper, *command]


def run(root: Path, command: list[str], env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    try:
        return subprocess.run(
            command, cwd=root, env=env, capture_output=True, text=True, check=False, timeout=GIT_TIMEOUT_SECONDS
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise PageError(f"{' '.join(command)}: {error}") from error


def git(root: Path, *args: str, env: dict[str, str] | None = None) -> str:
    done = run(root, ["git", *args], env)
    if done.returncode != 0:
        raise PageError(f"git {' '.join(args)} failed: {done.stderr.strip()}")
    return done.stdout.strip()


@contextmanager
def locked(path: Path, wait: float) -> Iterator[None]:
    """Holds an exclusive lock on the file `path`, waiting at most `wait` seconds for it."""
    with path.open("a") as handle:
        deadline = time.monotonic() + wait
        while True:
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError as error:
                if time.monotonic() >= deadline:
                    raise PageError(f"another run held {path} for {wait:.0f} seconds") from error
                time.sleep(0.2)
        try:
            yield
        finally:
            fcntl.flock(handle, fcntl.LOCK_UN)


def head_of(root: Path, remote: str, branch: str) -> str:
    """The branch's head on the remote, fetched; a branch the remote lacks is an error, never made here."""
    ref = f"refs/page-branch/{branch}"
    git(root, "fetch", "--quiet", "--no-tags", remote, f"+refs/heads/{branch}:{ref}")
    return git(root, "rev-parse", "--verify", ref)


def tree_with(root: Path, head: str, blobs: dict[str, str], replace: bool) -> str | None:
    """The tree of `head` with each file of `blobs` (path -> object) in it, or None when it holds them all."""
    changed: dict[str, str] = {}
    for path, sha in blobs.items():
        entry = git(root, "ls-tree", head, "--", path)
        if entry:
            _mode, kind, held = entry.split("\t")[0].split()
            if kind == "blob" and held == sha:
                continue
            grows = check_evidence_folders.ACCEPTED.match(path.rsplit("/", 1)[1])
            if kind != "blob" or not (replace and grows):
                raise PageError(
                    f"{path} is on the branch already with other content: a delivered file stays as it is, so give"
                    " the new one another name (--replace is for a README, GENERATION.md or manifest that grew)"
                )
        changed[path] = sha
    if not changed:
        return None
    with tempfile.TemporaryDirectory(prefix="nappy-page-") as scratch:
        env = {**os.environ, "GIT_INDEX_FILE": str(Path(scratch) / "index")}
        git(root, "read-tree", head, env=env)
        for path, sha in changed.items():
            git(root, "update-index", "--add", "--cacheinfo", f"100644,{sha},{path}", env=env)
        return git(root, "write-tree", "--missing-ok", env=env)


def put(
    root: Path,
    files: Sequence[Path],
    folder: str,
    message: str,
    wrap: Wrap,
    *,
    branch: str = BRANCH,
    remote: str = REMOTE,
    replace: bool = False,
    attempts: int = ATTEMPTS,
    lock_wait: float = LOCK_WAIT_SECONDS,
) -> Put:
    """Commits `files` into docs/evidence/<folder>/ on the branch's head and pushes, never forced."""
    common = Path(git(root, "rev-parse", "--git-common-dir"))
    common = common if common.is_absolute() else root / common
    with locked(common / "page-branch.lock", lock_wait), tempfile.TemporaryDirectory(prefix="nappy-page-") as scratch:
        blobs = {
            f"{check_evidence_folders.EVIDENCE}/{folder}/{file.name}": git(
                root, "hash-object", "-w", "--no-filters", str(file.resolve())
            )
            for file in files
        }
        message_file = Path(scratch) / "message"
        message_file.write_text(message.rstrip("\n") + "\n", encoding="utf-8")
        for _ in range(attempts):
            head = head_of(root, remote, branch)
            tree = tree_with(root, head, blobs, replace)
            if tree is None:
                return Put(head, False, list(blobs))
            committed = run(root, wrap(["git", "commit-tree", tree, "-p", head, "-F", str(message_file)]))
            if committed.returncode != 0:
                raise PageError(f"the commit was not made: {committed.stderr.strip()}")
            commit = committed.stdout.strip()
            pushed = run(root, wrap(["git", "push", "--quiet", remote, f"{commit}:refs/heads/{branch}"]))
            if pushed.returncode == 0:
                return Put(commit, True, list(blobs))
            if head_of(root, remote, branch) == head:
                raise PageError(f"the push was refused: {pushed.stderr.strip()}")
    raise PageError(f"{branch} moved under each of {attempts} attempts; nothing was pushed, run it again")


def link(root: Path, remote: str, commit: str, path: str) -> str:
    """The address of `path` as `commit` holds it, from the remote's owner and repository."""
    url = git(root, "remote", "get-url", remote)
    found = re.search(r"([^/:]+)/([^/]+?)(?:\.git)?/?$", url)
    if found is None:
        raise PageError(f"cannot read an owner and a repository from the remote {url!r}")
    owner, repo = found.groups()
    return f"https://raw.githubusercontent.com/{owner}/{repo}/{commit}/{urllib.parse.quote(path)}"


def lacks_a_readme(root: Path, commit: str, folder: str) -> bool:
    """Whether the folder, as `commit` holds it, has no README or manifest, which the evidence check fails."""
    base = f"{check_evidence_folders.EVIDENCE}/{folder}/"
    held = git(root, "ls-tree", "--name-only", commit, "--", base).splitlines()
    return not any(check_evidence_folders.ACCEPTED.match(path.removeprefix(base)) for path in held)


def size_notes(folder: str, files: Sequence[Path]) -> list[str]:
    """What the picture rules would say of these files in that folder: warned of here, failed by the check."""
    if not check_evidence_folders.picture_rules(folder):
        return []
    notes = []
    for file in files:
        if check_evidence_folders.needs_reason(file.name):
            notes.append(f"{file.name}: not a WebP, so the folder's README names it with its reason")
        cap = check_evidence_folders.size_cap(file.name)
        if cap is not None and file.stat().st_size > cap:
            notes.append(f"{file.name}: {file.stat().st_size:,} bytes, over the {cap:,}-byte cap of its kind")
    return notes


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/page-branch.py",
        description=f"Commits files into docs/evidence/<folder>/ on {BRANCH}, the page of pictures' branch, "
        "without checking it out, pushes (never forced) as the GitHub role given and prints each file's link "
        "by the new commit. A picture or clip that carries camera data, a place, XMP, a comment or a color profile "
        "it does not need is refused, and so is a file that is neither a picture nor text "
        "(tools/evidence_picture.py writes a clean copy). The branch is never merged, deleted or force-pushed "
        "while its pictures are linked.",
        epilog="example: tools/page-branch.py --role claude-coder --folder brisk-gecko-the-door-2026-12-28 door.webp",
        allow_abbrev=False,
    )
    parser.add_argument("--role", required=True, choices=ROLES, help="the GitHub role the commit and push run as")
    parser.add_argument("--folder", required=True, help="the evidence folder's name, <words>-<slug>-<date>")
    parser.add_argument("--message-file", type=Path, help="the commit message (default: names the folder and files)")
    parser.add_argument(
        "--replace",
        action="store_true",
        help="let a README, GENERATION.md or manifest take the place of the one the branch holds, for one that "
        "grew; every other delivered file keeps its content and a new attempt takes a new name",
    )
    parser.add_argument("files", nargs="+", type=Path, help="the files to put there, under their own names")
    return parser


def main(argv: list[str] | None = None, *, root: Path = ROOT, wrap: Wrap | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if not FOLDER.match(args.folder):
        parser.error(f"--folder is a new evidence folder's name, <words>-<slug>-<date>, got {args.folder!r}")
    names = [file.name for file in args.files]
    for file in args.files:
        if not file.is_file():
            parser.error(f"{file}: no such file")
        if file.stat().st_size > check_evidence_folders.MAX_FILE_BYTES:
            parser.error(
                f"{file}: {file.stat().st_size:,} bytes, over the {check_evidence_folders.MAX_FILE_BYTES:,}-byte cap"
                " of an evidence file"
            )
    for file in args.files:
        why = lib_picture_metadata.refusal(file.read_bytes(), file.name)
        if why:
            parser.error(f"{file}: {why}")
    if len(set(names)) != len(names):
        parser.error("two files of one name would go to one path")
    if args.message_file is None:
        message = f"Evidence: {args.folder}: {', '.join(names)}"
    elif args.message_file.is_file():
        message = args.message_file.read_text(encoding="utf-8")
    else:
        parser.error(f"{args.message_file}: no such file")
    if not message.strip():
        parser.error("the commit message is empty")
    for note in size_notes(args.folder, args.files):
        print(f"page-branch: {note}", file=sys.stderr)
    try:
        done = put(
            root,
            args.files,
            args.folder,
            message,
            wrap or identity_wrap(args.role),
            replace=args.replace,
        )
        links = [link(root, REMOTE, done.commit, path) for path in done.paths]
        if lacks_a_readme(root, done.commit, args.folder):
            print(
                f"page-branch: {args.folder} has no README on the branch: put one there too, with the"
                " recipe and the commit, or the check fails the page's pull request",
                file=sys.stderr,
            )
    except PageError as error:
        print(f"page-branch: {error}", file=sys.stderr)
        return 1
    print(f"{'pushed' if done.new else 'already there'}: {done.commit} on {BRANCH}")
    for address in links:
        print(address)
    return 0


if __name__ == "__main__":
    sys.exit(main())
