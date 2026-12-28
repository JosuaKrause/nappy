"""The grammar of this repository's version tags, and which tags the site is built from.

Two kinds of tag start with `v`:

- **a release**, `vX.Y.Z`: what `tools/release.sh <part>` cuts;
- **a release candidate (RC)**, `vX.Y.Z-rc.N`: the tags cut for `/rc/` before `/rc/` served the
  build of `main`. None is cut any more, but the ones already pushed stay, so every reader of tags
  reads them through here and an RC is never taken for a release: the next release number
  (`tools/release.sh`), the previous release a tag's notes start from (`tools/release-notes.py`)
  and the windows `tools/goatcounter.py --by-release` cuts.

**What a deploy publishes** (`tools/release-tags.py site`): at the root, the release
`tools/root-release.txt` names, which a pull request moves (the player's: the release from before
the refactor for now, as the comparison to the candidate); at `/rc/`, the build of `main`, named
by `git describe` against the newest release reachable from it, never against a candidate; and at
`/old/`, the old game, built from the tag `tools/old-game.txt` names, which need not be a release.
The release the root served before this one is read from the file's history, and kept built by a
workflow of its own.
"""

from __future__ import annotations

import re
import subprocess
from collections.abc import Iterable
from pathlib import Path

RELEASE_RE = re.compile(r"v(\d+)\.(\d+)\.(\d+)")
CANDIDATE_RE = re.compile(r"v(\d+)\.(\d+)\.(\d+)-rc\.(\d+)")

PARTS = ("major", "minor", "patch")

# The file naming the release the site's root serves, relative to the repository.
ROOT_RELEASE_FILE = Path("tools") / "root-release.txt"
# The file naming the tag the old game is built from, for /old/.
OLD_GAME_FILE = Path("tools") / "old-game.txt"
# A tag name that is safe as a folder of the site, in a cache's key and on a line of $GITHUB_OUTPUT.
PLAIN_NAME_RE = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]*")

Version = tuple[int, int, int]
Candidate = tuple[Version, int]


class TagError(RuntimeError):
    """A refusal that should print a message and exit non-zero rather than a traceback."""


def parse_release(name: str) -> Version | None:
    """`vX.Y.Z`'s three numbers, or None for any other name (an RC included)."""
    match = RELEASE_RE.fullmatch(name)
    if not match:
        return None
    return (int(match.group(1)), int(match.group(2)), int(match.group(3)))


def parse_candidate(name: str) -> Candidate | None:
    """`vX.Y.Z-rc.N`'s target and counter, or None for any other name (a release included)."""
    match = CANDIDATE_RE.fullmatch(name)
    if not match:
        return None
    target = (int(match.group(1)), int(match.group(2)), int(match.group(3)))
    return (target, int(match.group(4)))


def release_name(version: Version) -> str:
    return f"v{version[0]}.{version[1]}.{version[2]}"


def releases(names: Iterable[str]) -> list[Version]:
    return sorted(v for v in (parse_release(n) for n in names) if v is not None)


def latest_release(names: Iterable[str]) -> Version | None:
    found = releases(names)
    return found[-1] if found else None


def bump(version: Version, part: str) -> Version:
    if part == "major":
        return (version[0] + 1, 0, 0)
    if part == "minor":
        return (version[0], version[1] + 1, 0)
    if part == "patch":
        return (version[0], version[1], version[2] + 1)
    raise TagError(f"{part!r} is not one of {', '.join(PARTS)}")


def next_release(names: Iterable[str], part: str) -> Version:
    """The latest release bumped by `part`, from `v0.0.0` when there is none."""
    return bump(latest_release(names) or (0, 0, 0), part)


def named_lines(text: str) -> list[str]:
    """The lines of `text` that are neither blank nor a `#` comment, stripped."""
    lines = [line.strip() for line in text.splitlines()]
    return [line for line in lines if line and not line.startswith("#")]


def read_root_release(text: str) -> str:
    """The release a `tools/root-release.txt` text names: its one line that is neither blank nor a
    `#` comment, which must be a `vX.Y.Z` release (never a candidate)."""
    named = named_lines(text)
    if len(named) != 1:
        raise TagError(f"{ROOT_RELEASE_FILE} names {len(named)} releases; it names exactly one")
    if parse_release(named[0]) is None:
        raise TagError(f"{ROOT_RELEASE_FILE} names {named[0]!r}, which is no vX.Y.Z release")
    return named[0]


def read_old_game(text: str) -> str:
    """The tag a `tools/old-game.txt` text names: its one line that is neither blank nor a `#`
    comment, a release or any other plainly named tag."""
    named = named_lines(text)
    if len(named) != 1:
        raise TagError(f"{OLD_GAME_FILE} names {len(named)} tags; it names exactly one")
    if PLAIN_NAME_RE.fullmatch(named[0]) is None:
        raise TagError(f"{OLD_GAME_FILE} names {named[0]!r}, which is no plain tag name")
    return named[0]


# ------------------------------------------------------------------ git ---


def run_git(args: list[str], *, cwd: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=False)


def tag_names(cwd: Path) -> list[str]:
    """Every tag starting with `v`, as git lists it."""
    result = run_git(["tag", "-l", "v*"], cwd=cwd)
    if result.returncode != 0:
        raise TagError(f"git tag -l failed: {result.stderr.strip()}")
    return [line.strip() for line in result.stdout.splitlines() if line.strip()]


def tag_commit(cwd: Path, name: str) -> str:
    """The full hash of the commit tag `name` points at, refusing a tag that does not exist."""
    result = run_git(["rev-parse", "--verify", "--quiet", f"refs/tags/{name}^{{commit}}"], cwd=cwd)
    commit = result.stdout.strip()
    if result.returncode != 0 or not commit:
        raise TagError(f"there is no tag {name!r} in this repository")
    return commit


def root_release_at(cwd: Path, commit: str) -> str | None:
    """The release `tools/root-release.txt` names at `commit`, or None where the commit has no such
    file (or there is no such commit)."""
    shown = run_git(["show", f"{commit}:{ROOT_RELEASE_FILE.as_posix()}"], cwd=cwd)
    if shown.returncode != 0:
        return None
    return read_root_release(shown.stdout)


def root_release_before(cwd: Path, commit: str, release: str) -> str | None:
    """The release the root served before `release`: the newest one `tools/root-release.txt` names in
    `commit`'s history that is another and whose tag exists, or None where it never named another."""
    path = ROOT_RELEASE_FILE.as_posix()
    log = run_git(["log", "--first-parent", "--format=%H", commit, "--", path], cwd=cwd)
    if log.returncode != 0:
        raise TagError(f"git log of {path} failed: {log.stderr.strip()}")
    for changed in log.stdout.split():
        try:
            named = root_release_at(cwd, changed)
            if named is None or named == release:
                continue
            tag_commit(cwd, named)
        except TagError:
            # A state of the file that names nothing that can be built is no release to go back to.
            continue
        return named
    return None


def describe_past_release(cwd: Path, commit: str) -> str:
    """`commit` named as `git describe` names it against the newest release tag reachable from it,
    never a candidate (`v0.29.3-215-gab12cd3`, or the bare tag on a released commit), and as its
    abbreviated hash where no release is reachable."""
    result = run_git(
        ["describe", "--tags", "--abbrev=7", "--match", "v[0-9]*", "--exclude", "*-rc.*", commit],
        cwd=cwd,
    )
    if result.returncode == 0 and result.stdout.strip():
        return result.stdout.strip()
    short = run_git(["rev-parse", "--short=7", "--verify", f"{commit}^{{commit}}"], cwd=cwd)
    if short.returncode != 0 or not short.stdout.strip():
        raise TagError(f"{commit!r} is no commit in this repository")
    return short.stdout.strip()
