#!/usr/bin/env python3
"""Print a version tag's release notes as Markdown, computed from git alone.

    tools/release-notes.py v0.20.0
    tools/release-notes.py v0.20.1 --commit HEAD    # a tag that does not exist yet

No model and no network call anything here: the notes are one bullet for each change to the game,
from the commit's own subject line, the number of the other changes, and a compare link -- all of it
read out of the local git history.

**Range.** A patch tag (`vX.Y.Z`, `Z>0`) covers everything since the previous tag. A minor tag
(`vX.Y.0`) covers everything since the previous `.0` tag, so any patches in between are folded in;
a major tag (`vX.0.0`) is treated the same as a minor one -- since the previous `.0` tag -- which is
open to overturn (the player asked only about a minor and a patch release; a major one just
reuses the same rule rather than leaving it undefined). The "previous" tag is found with `git tag
--merged <commit>`, which lists every `v*` tag that is an ancestor of (or equal to) that commit, so
this needs no assumption that tags were created in version order. The first tag ever -- nothing
found by that search -- covers from the root of history.

**A release candidate's tag** (`vX.Y.Z-rc.N`, `tools/lib_release_tags.py`), one of those cut before
`/rc/` served the build of `main`, is never anybody's "previous" tag, so the notes of a release
cut after candidates are what they would have been without them; notes are printed for releases
alone.

**Content.** One bullet per commit on `main`'s first-parent history in the range, its subject line
verbatim -- this repository's own convention (see .claude/skills/committing/SKILL.md, "The squash
commit is the pull request's title and description") already ends every one in `(#N)`, which GitHub
turns into a pull request link wherever the notes are posted.

**The game's part is what a player reads, so it comes first and whole**, newest first, under
**Game**. The changes to the tools, tests and documents are not listed: **Tooling and docs** gives
their number, and the compare link under it is where they are.

**The category is the title's prefix.** A subject that starts `[game] ` or `[tooling] ` (any case)
is filed under **Game** or **Tooling and docs** accordingly, and the bracket is dropped from the
bullet. The prefix survives the squash because the pull request's title is the commit's subject.
`[docs]`, `[queue]`, `[test]`, `[tests]`, `[skills]`, `[rules]` and `[ci]` name documents, tests and
tools, so they are filed under **Tooling and docs** too. A subject with no such prefix -- a commit
from before the convention, and any title that forgot it -- falls back to the path rule below, and
any other bracket such as `[wip]` is not a category and stays in the text. The path rule: **Game**
for a commit that touched `game/`, `art/`, `assets/`, `src/`, `scenes/`, `project.godot` or
`icon.png`, **Tooling and docs** for everything else. An empty section is omitted entirely, and so is
the compare link when there is no previous tag to compare against.

**A rollup counts as each of its parts.** One commit whose title says `Rollup:` brought several pull
requests into main (tools/rollup.py), and the table in its message names them (tools/lib_rollup.py):
each is filed by its own title's prefix, or by the rollup's where it has none, and each part of the
game gets its own bullet, `(#its number, with #the rollup's)`.

**The notes fit what GitHub takes**, `MAX_CHARS` characters: a longer text is refused when the
release is published. Where the game's part is too long by itself, the notes keep its newest
bullets, each whole, and a sentence says how many more there are, with the compare link.

**Why these paths are "Game".** `game/` is the game's own code and what its page is built from
(`tools/game.sh page`). `art/` holds the drawn pictures, which are baked into the sheets the page
fetches and into the social card the deploy publishes, and `assets/` what the bake and the page read
beside them. `src/`, `scenes/`, `project.godot` and `icon.png` are the old game's, in Godot: the
notes are read from git's history, so a commit that changed the old game is filed by them whether or
not the tree still has them. Everything else -- `tools/`, `tests/`, `docs/`, `.claude/`, `.github/`,
`.codex/`, the repository's own top-level tooling files (`pyproject.toml`, `uv.lock`,
`.python-version`), `README.md`, the license files -- is Tooling and docs.

Run through the locked environment: `uv run python tools/release-notes.py <tag>`.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_release_tags as tags
import lib_rollup

ROOT = Path(__file__).resolve().parent.parent

Version = tags.Version

# See the module docstring's "Why these paths are 'Game'" for the reasoning behind each entry.
GAME_PREFIXES = ("game/", "art/", "assets/", "src/", "scenes/")
GAME_FILES = ("project.godot", "icon.png")

# GitHub refuses a release whose text is longer: its API answers 422 "body is too long (maximum is
# 125000 characters)". Its documentation states neither the number nor what a character is. A
# character is a Unicode code point, which is what `len` counts, by measurements another project
# made against the API (github.com/Replikanti/boneli/issues/441): an umlaut or a one-code-point
# emoji is 1 however many bytes it takes, an emoji joined from several code points is that many, and
# every line feed, the last one included, is 1.
MAX_CHARS = 125_000

# The brackets a title may open with that say its section; any other bracket is part of the title.
TOOLING_PREFIXES = ("tooling", "docs", "queue", "test", "tests", "skills", "rules", "ci")
CATEGORY_RE = re.compile(rf"^\[(game|{'|'.join(TOOLING_PREFIXES)})\]\s+", re.IGNORECASE)
ROLLUP_RE = re.compile(r"^Rollup: .*\(#(\d+)\)$")


class ReleaseNotesError(RuntimeError):
    """A refusal that should print a message and exit non-zero rather than a traceback."""


def run_git(args: list[str], *, cwd: Path = ROOT) -> str:
    result = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise ReleaseNotesError(f"git {' '.join(args)} failed: {result.stderr.strip()}")
    return result.stdout


def parse_tag(tag: str) -> Version:
    """The release `tag` is; anything else, a candidate's tag included, is refused."""
    release = tags.parse_release(tag)
    if release is not None:
        return release
    raise ReleaseNotesError(f"{tag!r} is not a vMAJOR.MINOR.PATCH release tag")


def tag_str(version: Version) -> str:
    return tags.release_name(version)


def resolve_commit(tag: str, commit: str | None, *, cwd: Path) -> str:
    """The commit `tag` should be read as: `commit` when the tag does not exist yet (a dry run
    previewing a release before it is tagged), else `tag`'s own commit, dereferencing an annotated
    tag the same way `tools/release.sh` does."""
    if commit is not None:
        return run_git(["rev-parse", commit], cwd=cwd).strip()
    try:
        return run_git(["rev-parse", f"{tag}^{{commit}}"], cwd=cwd).strip()
    except ReleaseNotesError as error:
        raise ReleaseNotesError(
            f"no tag {tag!r} in this repository -- pass --commit for a tag that does not exist yet"
        ) from error


def ancestor_version_tags(until: str, *, exclude: str, cwd: Path) -> list[Version]:
    """Every release tag (`vX.Y.Z`, never a candidate) that is `until` itself or an ancestor of it,
    parsed, `exclude` left out by name. `git tag --merged` is the ancestor test."""
    output = run_git(["tag", "--merged", until, "-l", "v[0-9]*"], cwd=cwd)
    versions = []
    for line in output.splitlines():
        name = line.strip()
        if not name or name == exclude:
            continue
        version = tags.parse_release(name)
        if version is not None:
            versions.append(version)
    return versions


def find_predecessor(versions: list[Version], level: str) -> Version | None:
    pool = versions if level == "patch" else [v for v in versions if v[2] == 0]
    return max(pool) if pool else None


def commit_range(since: str | None, until: str, *, cwd: Path) -> list[tuple[str, str]]:
    """`[(commit hash, subject)]` on `until`'s first-parent history, newest first, since `since`
    exclusive -- or from the root when `since` is None (the first tag ever). Each subject is one
    line, whatever line breaks a title carries."""
    range_arg = f"{since}..{until}" if since else until
    output = run_git(["log", "-z", "--first-parent", "--format=%H%x1f%s", range_arg], cwd=cwd)
    commits = []
    # Records end at a NUL: `splitlines` would also break a subject at a form feed or U+2028.
    for record in output.split("\0"):
        if not record:
            continue
        commit_hash, _, subject = record.partition("\x1f")
        commits.append((commit_hash, " ".join(subject.split())))
    return commits


def changed_paths(commit_hash: str, *, cwd: Path) -> list[str]:
    """The paths `commit_hash` changed. Plain `git diff-tree -r` prints nothing for a merge commit
    (it needs `-m --first-parent` to diff against the first parent instead of showing no combined
    diff) or for the repository's own root commit (it needs `--root` to be diffed against the
    empty tree instead of being treated as having no parent to diff against at all) -- either gap
    would sort that commit as Tooling regardless of what it actually changed."""
    output = run_git(
        ["diff-tree", "--root", "-m", "--first-parent", "--no-commit-id", "--name-only", "-r", commit_hash],
        cwd=cwd,
    )
    return [line for line in output.splitlines() if line]


def is_game_change(paths: list[str]) -> bool:
    return any(path in GAME_FILES or any(path.startswith(prefix) for prefix in GAME_PREFIXES) for path in paths)


def split_category(subject: str) -> tuple[str | None, str]:
    """`("game" or "tooling", subject without its prefix)` for a subject that opens with `[game]` or
    one of `TOOLING_PREFIXES`, or `(None, subject)` unchanged when it names no known category."""
    match = CATEGORY_RE.match(subject)
    if not match:
        return None, subject
    category = "game" if match.group(1).lower() == "game" else "tooling"
    return category, subject[match.end() :]


def entries(commit_hash: str, subject: str, *, cwd: Path) -> list[tuple[str, str]]:
    """The bullets of one commit as `(category, text)`: one, or for a rollup one for each of its parts."""
    category, text = split_category(subject)
    if category is None:
        category = "game" if is_game_change(changed_paths(commit_hash, cwd=cwd)) else "tooling"
    rollup = ROLLUP_RE.match(text)
    if rollup is None:
        return [(category, text)]
    found = []
    for row in lib_rollup.read_rows(run_git(["log", "-1", "--format=%b", commit_hash], cwd=cwd)):
        own, title = split_category(row.title)
        found.append((own or category, f"{title} (#{row.number}, with #{rollup.group(1)})"))
    return found or [(category, text)]


def default_repo_slug(*, cwd: Path) -> str | None:
    try:
        url = run_git(["remote", "get-url", "origin"], cwd=cwd).strip()
    except ReleaseNotesError:
        return None
    match = re.search(r"github\.com[:/]([^/]+/[^/.]+)(?:\.git)?/?$", url)
    return match.group(1) if match else None


def counted(number: int, more: str = "") -> str:
    """`1 change`, `7 changes`, `7 more changes`."""
    return f"{number} {more}change{'' if number == 1 else 's'}"


def compose(game_lines: list[str], *, left_out: int, others: int, compare_url: str | None) -> str:
    """The notes with `game_lines` listed, `left_out` further changes to the game only counted, and
    the `others`, which are not of the game, only counted."""
    sections = []
    game = ["## Game", *game_lines] if game_lines or left_out else []
    if left_out:
        if game_lines:
            game.append("")  # or Markdown reads the sentence as part of the last bullet
        verb = "is" if left_out == 1 else "are"
        link = f" Compare the two releases: {compare_url}" if compare_url else ""
        game.append(f"{counted(left_out, 'more ')} to the game {verb} not listed here.{link}")
    if game:
        sections.append("\n".join(game))
    if others:
        verb = "is" if others == 1 else "are"
        rest = f"{counted(others)} to the tools, tests and documents {verb} not listed here."
        sections.append(f"## Tooling and docs\n{rest}")
    if compare_url:
        sections.append(f"**Full Changelog**: {compare_url}")
    body = "\n\n".join(sections)
    return f"{body}\n" if body else ""


def fit_notes(game_lines: list[str], *, others: int, compare_url: str | None) -> str:
    """The notes with every line of the game where that fits `MAX_CHARS`, else with as many of the
    first (newest) lines, each whole, as fit beside the sentence that counts the rest."""
    notes = compose(game_lines, left_out=0, others=others, compare_url=compare_url)
    if len(notes) <= MAX_CHARS:
        return notes
    kept = 0
    listed_chars = 0  # the kept lines, each with its line feed
    while kept < len(game_lines) - 1:
        more_chars = listed_chars + len(game_lines[kept]) + 1
        rest = compose([], left_out=len(game_lines) - kept - 1, others=others, compare_url=compare_url)
        # The one more is the blank line between the last bullet and the sentence.
        if len(rest) + more_chars + 1 > MAX_CHARS:
            break
        kept += 1
        listed_chars = more_chars
    return compose(game_lines[:kept], left_out=len(game_lines) - kept, others=others, compare_url=compare_url)


def render_notes(
    commits: list[tuple[str, str]],
    *,
    since: str | None,
    until_tag: str,
    repo_slug: str | None,
    cwd: Path,
) -> str:
    game_lines: list[str] = []
    others = 0
    for commit_hash, subject in commits:
        for category, text in entries(commit_hash, subject, cwd=cwd):
            if category == "game":
                game_lines.append(f"- {text}")
            else:
                others += 1
    compare_url = None
    if since and repo_slug:
        compare_url = f"https://github.com/{repo_slug}/compare/{since}...{until_tag}"
    return fit_notes(game_lines, others=others, compare_url=compare_url)


def build_notes(tag: str, *, commit: str | None = None, repo: str | None = None, cwd: Path = ROOT) -> str:
    version = parse_tag(tag)
    until = resolve_commit(tag, commit, cwd=cwd)
    level = "patch" if version[2] > 0 else "minor-or-major"
    versions = ancestor_version_tags(until, exclude=tag, cwd=cwd)
    predecessor = find_predecessor(versions, level)
    since = tag_str(predecessor) if predecessor else None
    commits = commit_range(since, until, cwd=cwd)
    repo_slug = repo or default_repo_slug(cwd=cwd)
    return render_notes(commits, since=since, until_tag=tag, repo_slug=repo_slug, cwd=cwd)


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/release-notes.py",
        description=(
            "Prints TAG's release notes as Markdown: one bullet for each change to the game since the"
            " previous tag (folding in every patch since the previous .0 tag for a minor or major"
            " tag), the number of the changes to tools, tests and documents, and a compare link."
            " The title's [game] or [tooling] prefix says which is which (the paths the commit changed"
            " when there is none). A rollup (tools/rollup.py) counts as each pull request it brought"
            f" in. The text is at most the {MAX_CHARS} characters GitHub takes for a release: the oldest"
            " bullets give way to a sentence that counts them. Computed from the local git history"
            " alone -- no model, no network call."
        ),
        epilog="  tools/release-notes.py v0.20.0\n  tools/release-notes.py v0.20.1 --commit HEAD\n",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "tag",
        help="the vMAJOR.MINOR.PATCH release tag to print notes for",
    )
    parser.add_argument(
        "--commit",
        metavar="COMMITTISH",
        help="the commit TAG would point at, for a tag that does not exist yet (tools/release.sh's dry run)",
    )
    parser.add_argument(
        "--repo",
        metavar="OWNER/REPO",
        help="the compare link's repository slug, instead of parsing origin's remote URL",
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    try:
        notes = build_notes(args.tag, commit=args.commit, repo=args.repo)
    except ReleaseNotesError as error:
        print(f"refusing: {error}", file=sys.stderr)
        return 1
    sys.stdout.write(notes)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
