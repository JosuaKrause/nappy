#!/usr/bin/env python3
"""Says which old pictures under docs/evidence/ can be deleted because they can be made again.

It reads the tree of a commit of `main` (git objects only, so a sparse checkout reads like a full one)
and GitHub, and it deletes nothing: it writes a table. **Everything stays unless its folder proves that
it can go**, and only pictures and clips ever go. What a folder has to prove (`lacking` asks for each):

1. **A full recipe.** A commit that GitHub has and the command that made the picture, both written in the
   folder, with what the command runs in that commit. A folder that holds a script lacks this: what its
   script reads is not known here.
2. **A clean checkout.** A build line, a log or a run's name gives the game's version with that commit, and
   no paper, log or name in the folder says `-dirty`.
3. **Nobody was asked about it.** No playtest, inbox note, review item (open or answered) and no text of the
   page of pictures names the folder.
4. **Old and let go.** Its newest file is older than `--older-than` days on `--day`, and no code, tool, CI
   step, current document, open item, other folder's script or data, or open pull request names it.

And a person has read it: `tools/evidence-deletion-read.tsv` has a line for each capture that goes, with its
files, commit, command and what the papers say of who saw it, which no search can settle, and the reader has
looked at the pictures' own build lines. A line is checked against the folder and holds only while the folder
and what is written about it stay as they were read.

Records keep nothing: a deleted picture they link gets its link by commit.

  uv run python tools/evidence_deletion.py --out docs/evidence/<folder>/table.md --list /dev/stdout
  uv run python tools/evidence_deletion.py --unread /dev/stdout   # what lacks only the reading
"""

from __future__ import annotations

import argparse
import datetime
import fnmatch
import gzip
import hashlib
import json
import posixpath
import re
import subprocess
import sys
from collections.abc import Collection, Iterable, Mapping, Sequence
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
READ = Path(__file__).resolve().parent / "evidence-deletion-read.tsv"
PREFIX = "docs/evidence/"
MAIN = "origin/main"
MB = 1024 * 1024
OWNER, NAME = "JosuaKrause", "nappy"
PAGE = 2231  # the pull request that is the page of pictures

PICTURES = {
    *(".png", ".jpg", ".jpeg", ".webp", ".gif", ".apng", ".avif", ".bmp", ".tiff"),
    *(".mp4", ".mov", ".webm", ".wav", ".mp3", ".ogg"),
}
SCRIPTS = {".py", ".sh", ".gd", ".js", ".mjs", ".tscn"}
NO_TEXT = PICTURES | {".blend", ".res", ".ttf", ".otf", ".woff2"}

# A command that draws the game, and what a command runs that has to be in its commit.
COMMAND = re.compile(r"tools/(?:shot|run|record|scene-recipes)\.sh\b")
RUNS = re.compile(r"\b(?:tools|tests|scene-recipes|docs|art|src)/[\w./-]+\.\w+")
# The game's version with its commit, `v0.16.0-1-g867d2c4a`, and any version of a checkout with changes.
VERSION = re.compile(r"\bv0\.\d+\.\d+(?:-rc\.\d+)?-\d+-g([0-9a-f]{7,40})(?![\w-])")
CHANGED = "-dirty"
# What a play leaves, or a phone or a desktop names: the player's, whatever a paper says.
PLAYED = re.compile(r"(?:^|/)(?:run-\d|nappy-frames-|(?:IMG|PXL|Screenshot|Screen Shot)[-_ ]?\d)")
PLAY_LOG = "nappy run log"

# This tool and what it wrote name the folders it speaks of, so neither counts as naming one.
SELF = ("tools/evidence_deletion.py", "tools/test_evidence_deletion.py", "tools/evidence-deletion-read.tsv")
TABLE_FOLDER = PREFIX + "brisk-gecko-"
DATED = re.compile(r"\d{4}-\d{2}-\d{2}")
TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*")
PREFIX_GLOB = re.compile(r"evidence/([a-z0-9][a-z0-9-]*?-)(?:\*|\{|<)")


@dataclass(frozen=True)
class File:
    path: str  # inside its folder
    size: int
    blob: str


@dataclass(frozen=True)
class Folder:
    name: str
    files: tuple[File, ...]
    texts: Mapping[str, str]  # the text of each file that is no picture, by path


@dataclass(frozen=True)
class Reading:
    """A line of `tools/evidence-deletion-read.tsv`: a capture somebody read and found proven."""

    digest: str
    goes: tuple[str, ...]  # patterns on the path inside the folder
    commit: str  # in full
    command: str  # as the folder's paper writes it
    found: str


@dataclass(frozen=True)
class Known:
    """What is known of the folders from outside them, each by the folder's name."""

    held: Mapping[str, str] = field(default_factory=dict)  # what still needs or names it, or how young it is
    asked: Mapping[str, str] = field(default_factory=dict)  # where it was put before the player
    about: Mapping[str, Sequence[str]] = field(default_factory=dict)  # what records and other papers say of it
    readings: Mapping[str, Sequence[Reading]] = field(default_factory=dict)
    on_github: Collection[str] = ()  # `<commit>` and `<commit>:<path>` that GitHub has


def suffix(path: str) -> str:
    return posixpath.splitext(path.removesuffix(".gz"))[1].lower()


def plain(text: str) -> str:
    """A text on one line, its line continuations joined, so that a command reads as it is typed."""
    return re.sub(r"\s+", " ", text.replace("\\\n", " "))


def papers(folder: Folder) -> str:
    return "\n\n".join(text for path, text in folder.texts.items() if path.endswith(".md"))


def digest(folder: Folder, about: Iterable[str]) -> str:
    """Stands for the folder and for what is written about it elsewhere, as they were read."""
    held = [f"{f.path} {f.blob}" for f in folder.files] + sorted(about)
    return hashlib.sha256("\n".join(held).encode()).hexdigest()[:12]


def names_and_texts(folder: Folder) -> list[tuple[str, str]]:
    """Each file's path with the path itself, then each text's path with the text."""
    return [*((f.path, f.path) for f in folder.files), *folder.texts.items()]


def versions(folder: Folder) -> dict[str, str]:
    """The commits that a clean version in the folder names, each with that version and the file it stands in, a
    log before a paper and a paper before a file's name."""
    found: dict[str, str] = {}
    texts_first = sorted(folder.texts.items(), key=lambda item: (item[0].endswith(".md"), item[0]))
    for path, text in [*texts_first, *names_and_texts(folder)]:
        for match in VERSION.finditer(text):
            found.setdefault(match.group(1), f"`{match.group(0)}` in {path}")
    return found


def faults(folder: Folder, reading: Reading, known: Known) -> list[str]:
    """What the folder and GitHub do not bear out of a line of the reading."""
    found = []
    if reading.digest != digest(folder, known.about.get(folder.name, ())):
        found.append("read: it or what is written about it has changed since it was read")
    if reading.command not in plain(papers(folder)):
        found.append(f"1: its papers do not write `{reading.command}`")
    runs = RUNS.findall(reading.command)
    if not runs:
        found.append(f"1: `{reading.command}` runs nothing that a commit holds")
    for needed in [reading.commit, *(f"{reading.commit}:{path}" for path in runs)]:
        if needed not in known.on_github:
            found.append(f"1: GitHub does not have {needed}")
    if not any(reading.commit.startswith(commit) for commit in versions(folder)):
        found.append(f"2: no clean version in it names {reading.commit}")
    if not proven(folder, [reading]):
        found.append("read: the line names no picture of it")
    return found


def lacking(folder: Folder, known: Known) -> list[str]:
    """The proofs a folder lacks, each with its number. A folder with none gives up what `proven` says."""
    found = []
    if folder.name in known.held:
        found.append(f"4: {known.held[folder.name]}")
    written = papers(folder)
    if not COMMAND.search(written):
        found.append(f"1: {'its papers write no command that draws the game' if written else 'it has no paper'}")
    scripts = [f.path for f in folder.files if suffix(f.path) in SCRIPTS]
    if scripts:
        found.append(f"1: what its script {scripts[0]} reads is not known")
    said = names_and_texts(folder)
    changed = next((path for path, text in said if CHANGED in text), None)
    if changed is not None:
        found.append(f"2: {changed} names a checkout with changes")
    if not versions(folder):
        found.append("2: nothing in it names a clean version of the game with its commit")
    played = next((path for path, text in said if PLAYED.search(path) or text.lstrip().startswith(PLAY_LOG)), None)
    if played is not None:
        found.append(f"3: {played} is the player's by its name or its first line")
    if folder.name in known.asked:
        found.append(f"3: named in {known.asked[folder.name]}")
    readings = known.readings.get(folder.name, ())
    if not readings:
        found.append("read: nobody has read it and found all of it proven")
    for reading in readings:
        found += faults(folder, reading, known)
    return list(dict.fromkeys(found))


def proven(folder: Folder, readings: Iterable[Reading]) -> list[File]:
    """The pictures and clips the readings of a folder name."""
    patterns = [pattern for reading in readings for pattern in reading.goes]
    return [
        f
        for f in folder.files
        if suffix(f.path) in PICTURES and any(fnmatch.fnmatchcase(f.path, pattern) for pattern in patterns)
    ]


def read_readings(path: Path = READ) -> dict[str, list[Reading]]:
    readings: dict[str, list[Reading]] = {}
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) != 6 or not re.fullmatch(r"[0-9a-f]{40}", cells[3]) or not all(cells):
            raise ValueError(f"{path.name}:{number}: not a folder, a digest, files, a full commit, a command and words")
        name, stamp, goes, commit, command, found = cells
        readings.setdefault(name, []).append(Reading(stamp, tuple(goes.split(",")), commit, command, found))
    return readings


def names_in(text: str, folders: Iterable[str]) -> set[str]:
    """The folders a text names: a dated one by its name alone, any other as `evidence/<name>`, and all that
    start as `evidence/<start>*` does."""
    tokens = {match.group(0).rstrip(".") for match in TOKEN.finditer(text)}
    starts = tuple(match.group(1) for match in PREFIX_GLOB.finditer(text))
    return {
        name
        for name in folders
        if (name in tokens if DATED.search(name) else f"evidence/{name}" in text)
        or (starts and name.startswith(starts))
    }


def role(path: str) -> str:
    """What it means that a tracked text file names a folder: it "holds" the folder, says that the player was
    "asked", is only "about" it, or means "nothing"."""
    if path in SELF or path.startswith(TABLE_FOLDER):
        return "nothing"
    if path.startswith("docs/playtests/"):
        return "asked"
    if path.startswith("docs/decisions/"):
        return "about"
    if path.startswith(PREFIX) and path.endswith(".md") and path != PREFIX + "README.md":
        return "about"
    return "holds"


def git(*args: str, data: bytes | None = None) -> bytes:
    return subprocess.run(["git", "-C", str(ROOT), *args], input=data, capture_output=True, check=True).stdout


def tree(ref: str) -> dict[str, tuple[int, str]]:
    """Every file of a commit: path to size and blob."""
    files = {}
    for entry in git("ls-tree", "-r", "-l", "-z", ref).decode().split("\0"):
        if entry:
            meta, path = entry.split("\t", 1)
            _, kind, blob, size = meta.split()
            if kind == "blob":
                files[path] = (int(size), blob)
    return files


def texts(blobs: Mapping[str, str]) -> dict[str, str]:
    """The text of each blob by its path, a gzipped one unpacked."""
    out = git("cat-file", "--batch", data="".join(blob + "\n" for blob in blobs.values()).encode())
    read, at = {}, 0
    for path in blobs:
        end = out.index(b"\n", at)
        size = int(out[at:end].split()[2])
        body = out[end + 1 : end + 1 + size]
        at = end + 2 + size
        read[path] = (gzip.decompress(body) if body[:2] == b"\x1f\x8b" else body).decode("utf-8", "replace")
    return read


def github(*args: str) -> str:
    return subprocess.run(["gh", *args], cwd=ROOT, capture_output=True, check=True, text=True).stdout


def graphql(query: str) -> dict[str, object]:
    asked = f'{{repository(owner: "{OWNER}", name: "{NAME}") {{{query}}}}}'
    answer: dict[str, object] = json.loads(github("api", "graphql", "-f", f"query={asked}"))["data"]["repository"]
    return answer


def on_github(readings: Mapping[str, Sequence[Reading]]) -> set[str]:
    """The commits of the readings, and what their commands run at them, that GitHub has."""
    lines = [reading for held in readings.values() for reading in held]
    wanted = {r.commit for r in lines} | {f"{r.commit}:{path}" for r in lines for path in RUNS.findall(r.command)}
    ordered = sorted(wanted)
    query = " ".join(f"o{i}: object(expression: {json.dumps(name)}) {{oid}}" for i, name in enumerate(ordered))
    told = graphql(query) if ordered else {}
    return {name for i, name in enumerate(ordered) if told[f"o{i}"]}


def asked_texts(ref: str) -> dict[str, str]:
    """What was put before the player outside the playtests: every review item there ever was, every inbox
    note with its comments, and the texts of the page of pictures that GitHub still has."""
    history = git(
        *("log", "-p", "--first-parent", "--diff-merges=first-parent", "--format=", ref),
        *("--", "docs/review", "docs/REVIEW.md"),
    )
    found = {"a review item, open or answered": history.decode("utf-8", "replace")}
    fields = ("--state", "all", "--limit", "10000", "--json", "number,title,body,comments")
    for issue in json.loads(github("issue", "list", *fields)):
        said = [issue["title"], issue["body"], *(comment["body"] for comment in issue["comments"])]
        found[f"inbox note #{issue['number']}"] = "\n".join(said)
    page = graphql(
        f"pullRequest(number: {PAGE}) {{body userContentEdits(first: 100) {{nodes {{diff}}}} "
        "comments(first: 100) {nodes {body}} reviews(first: 100) {nodes {body}}}"
    )
    found[f"the page of pictures (#{PAGE})"] = json.dumps(page["pullRequest"], ensure_ascii=False)
    return found


def pull_request_names(ref: str, folders: Collection[str]) -> dict[str, str]:
    """The folders an open pull request changes, or names in a file it changes or in its description. The
    description of the one that carries this tool does not count, since it speaks of the table."""
    found: dict[str, str] = {}
    listed = json.loads(github("pr", "list", "--limit", "500", "--json", "number,headRefOid,title,body"))
    git("fetch", "--quiet", "origin", *(f"refs/pull/{asked['number']}/head" for asked in listed))
    for asked in listed:
        head = asked["headRefOid"]
        base = git("merge-base", ref, head).decode().strip()
        changed = {p for p in git("diff", "--name-only", "-z", base, head).decode().split("\0") if p}
        there = tree(head)
        read = {p: there[p][1] for p in changed if p in there and suffix(p) not in NO_TEXT and role(p) != "nothing"}
        words = [text for path, text in texts(read).items() if not path.startswith("docs/decisions/")]
        if not changed & set(SELF):
            words.append(f"{asked['title']}\n{asked['body']}")
        named = {path[len(PREFIX) :].split("/")[0] for path in changed if path.startswith(PREFIX)} & set(folders)
        for name in named.union(*(names_in(text, folders) for text in words)):
            found.setdefault(name, f"open pull request #{asked['number']} names or changes it")
    return found


def newest_days(ref: str) -> dict[str, str]:
    """The day each evidence folder last changed on `main`."""
    log = git(
        *("log", "-z", "--first-parent", "--diff-merges=first-parent", "--no-renames"),
        *("--format=day %cs", "--name-only", ref, "--", PREFIX),
    )
    days: dict[str, str] = {}
    day = ""
    for line in re.split(r"[\0\n]", log.decode("utf-8", "replace")):
        if line.startswith("day "):
            day = line[len("day ") :]
        elif line.startswith(PREFIX):
            name = line[len(PREFIX) :].split("/")[0]
            days[name] = max(days.get(name, ""), day)
    return days


def young(name: str, changed: str, day: datetime.date, older_than: int) -> str | None:
    """Why a folder is too young to go, by the day it last changed and the day in its name, or None."""
    latest = max(changed, *DATED.findall(name), "")
    if latest and (day - datetime.date.fromisoformat(latest)).days > older_than:
        return None
    return f"its newest file is of {latest or 'no known day'}"


@dataclass(frozen=True)
class Survey:
    ref: str
    day: datetime.date
    older_than: int
    folders: list[Folder]
    known: Known
    lacks: dict[str, list[str]]  # folder -> the proofs it lacks
    goes: dict[str, list[File]]  # folder -> its files that go, for a folder that lacks none
    links: dict[str, list[str]]  # folder that loses files -> the papers and records that name it
    everything: dict[str, tuple[int, str]]


def evidence_folders(everything: Mapping[str, tuple[int, str]], read: Mapping[str, str]) -> list[Folder]:
    """What lies directly under docs/evidence/, the loose files there as one more folder."""
    held: dict[str, list[File]] = {}
    for path, (size, blob) in everything.items():
        if path.startswith(PREFIX) and not path.startswith(TABLE_FOLDER):
            name, _, inside = path[len(PREFIX) :].partition("/")
            held.setdefault(name if inside else "", []).append(File(inside or name, size, blob))
    folders = []
    for name, files in sorted(held.items()):
        above = PREFIX + (f"{name}/" if name else "")
        own = {f.path: read[above + f.path] for f in files if above + f.path in read}
        folders.append(Folder(name or "(loose files)", tuple(files), own))
    return folders


def survey(ref: str, day: datetime.date, older_than: int) -> Survey:
    everything = tree(ref)
    read = texts({p: blob for p, (_, blob) in everything.items() if suffix(p) not in NO_TEXT})
    folders = evidence_folders(everything, read)
    names = {folder.name for folder in folders}
    held: dict[str, str] = {}
    asked: dict[str, str] = {}
    about: dict[str, list[str]] = {}
    links: dict[str, list[str]] = {}
    for path, text in read.items():
        means = role(path)
        for name in names_in(text, names) if means != "nothing" else ():
            if path.startswith(f"{PREFIX}{name}/"):
                continue
            if means == "holds":
                held.setdefault(name, f"{path} names it")
            elif means == "asked":
                asked.setdefault(name, path)
            else:
                said = [plain(paragraph) for paragraph in re.split(r"\n\s*\n", text) if name in paragraph]
                about.setdefault(name, []).extend(f"{path}: {paragraph}" for paragraph in said)
                links.setdefault(name, []).append(path)
    for where, text in asked_texts(ref).items():
        for name in names_in(text, names):
            asked.setdefault(name, where)
    for name, says in pull_request_names(ref, names).items():
        held.setdefault(name, says)
    days = newest_days(ref)
    for name in names:
        age = young(name, days.get(name, ""), day, older_than)
        if age is not None:
            held.setdefault(name, age)
    readings = read_readings()
    known = Known(held, asked, about, readings, on_github(readings))
    lacks = {folder.name: lacking(folder, known) for folder in folders}
    goes = {f.name: proven(f, readings[f.name]) for f in folders if not lacks[f.name]}
    links = {name: sorted(links.get(name, [])) for name in goes}
    return Survey(ref, day, older_than, folders, known, lacks, goes, links, everything)


def total(files: Iterable[File]) -> tuple[float, int]:
    sizes = [f.size for f in files]
    return sum(sizes) / MB, len(sizes)


def cell(text: str) -> str:
    return text.replace("|", "\\|")


PROOFS = {
    "1": "a full recipe",
    "2": "a clean checkout",
    "3": "that nobody was asked about it",
    "4": "that it is old and nothing needs it",
    "read": "the reading, by a person who found all of it proven",
}


def render(found: Survey) -> str:
    size, count = total(f for folder in found.folders for f in folder.files)
    gone, gone_count = total(f for files in found.goes.values() for f in files)
    checkout = sum(s for s, _ in found.everything.values()) / MB
    out = [
        "# The evidence that can be made again: the table",
        "",
        f"**{gone:.1f} MB in {gone_count} files go, {size - gone:.1f} MB in {count - gone_count} files stay. "
        "Nothing you gave is among what goes, and nothing that any text still shows you were asked about.**",
        "",
        "Everything stays unless its folder proves that it can go, and only pictures and clips go. Nothing is "
        "deleted by this table. It is read from commit "
        f"{found.ref} of `main`, which holds every file named here as it is: "
        "`git show <that commit>:docs/evidence/<folder>/<file>` gives one back. Written by "
        f"`uv run python tools/evidence_deletion.py` for {found.day}, with folders older than "
        f"{found.older_than} days. MB is 1024 by 1024 bytes.",
        "",
        "## Folders with files that go, and what proves it",
        "",
        "One line for each capture. No playtest, review item, inbox note or text of the page of pictures that "
        "is left names any of these folders, and nothing else needs one; the last column is what a reader found.",
        "",
        "| folder | files that go | MB | 1: the commit, and the command | 2: the clean version | 3: read |",
        "|---|---|---:|---|---|---|",
    ]
    folders = {folder.name: folder for folder in found.folders}
    for name in found.goes:
        for reading in found.known.readings[name]:
            mb, files = total(proven(folders[name], [reading]))
            clean = next(says for c, says in versions(folders[name]).items() if reading.commit.startswith(c))
            patterns = ", ".join(f"`{pattern}`" for pattern in reading.goes)
            out.append(
                f"| {name} | {files}: {cell(patterns)} | {mb:.1f} | {reading.commit}, `{cell(reading.command)}` | "
                f"{cell(clean)} | {cell(reading.found)} |"
            )

    kept = [folder for folder in found.folders if folder.name not in found.goes]
    out += [
        "",
        "## What the folders that stay lack",
        "",
        "A folder is counted under every proof it lacks. The last two columns are the folders that lack this one "
        "alone, the reading aside, which a folder is given once it lacks nothing else.",
        "",
        "| the proof | folders that lack it | MB | that lack it alone | MB |",
        "|---|---:|---:|---:|---:|",
    ]
    lacks = {folder.name: {lack.split(":")[0] for lack in found.lacks[folder.name]} for folder in kept}
    for proof, words in PROOFS.items():
        lacking_it = [folder for folder in kept if proof in lacks[folder.name]]
        alone = [folder for folder in lacking_it if lacks[folder.name] <= {proof, "read"}]
        sizes = [total(f for folder in some for f in folder.files)[0] for some in (lacking_it, alone)]
        out.append(f"| {proof}: {words} | {len(lacking_it)} | {sizes[0]:.1f} | {len(alone)} | {sizes[1]:.1f} |")
    out += ["", "## Folders that stay", "", "The largest first.", "", "| folder | MB | files | lacks |"]
    out.append("|---|---:|---:|---|")
    for folder in sorted(kept, key=lambda folder: (-total(folder.files)[0], folder.name)):
        mb, files = total(folder.files)
        out.append(f"| {folder.name} | {mb:.1f} | {files} | {cell('; '.join(sorted(found.lacks[folder.name])))} |")
    out += [
        "",
        "## Papers to change when the files go",
        "",
        "They name a folder that loses files; a link to a file that goes becomes one by commit. The folder's own "
        "README changes too.",
        "",
        *(f"- {name}: {', '.join(papers_there) or 'none'}" for name, papers_there in found.links.items()),
        "",
        "## Sums",
        "",
        "| what | MB | files |",
        "|---|---:|---:|",
        f"| goes | {gone:.1f} | {gone_count} |",
        f"| docs/evidence now | {size:.1f} | {count} |",
        f"| docs/evidence after | {size - gone:.1f} | {count - gone_count} |",
        f"| a full checkout now | {checkout:.1f} | {len(found.everything)} |",
        f"| a full checkout after | {checkout - gone:.1f} | {len(found.everything) - gone_count} |",
        "",
    ]
    return "\n".join(out)


def unread(found: Survey) -> str:
    """What is to be read of the folders that lack only the reading, each with the digest its lines carry."""
    out = []
    for folder in found.folders:
        lacks = found.lacks[folder.name]
        if lacks and all(lack.startswith("read") for lack in lacks):
            about = found.known.about.get(folder.name, ())
            out.append(f"## {folder.name}\t{digest(folder, about)}\t{total(folder.files)[0]:.1f} MB\n")
            out += [papers(folder), *about, ""]
    return "\n".join(out)


def commit_of_main(ref: str) -> str | None:
    """The full hash of a commit that is on `main`, or None: any other is gone once its branch is."""
    try:
        commit = git("rev-parse", "--verify", "--quiet", f"{ref}^{{commit}}").decode().strip()
        git("merge-base", "--is-ancestor", commit, MAIN)
    except subprocess.CalledProcessError:
        return None
    return commit


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Says which pictures under docs/evidence/ can be made again and so deleted. Deletes nothing.",
        epilog="example: uv run python tools/evidence_deletion.py --out table.md",
        allow_abbrev=False,
    )
    parser.add_argument("--ref", default=MAIN, help=f"the commit of main to read (default: {MAIN}, as last fetched)")
    parser.add_argument("--out", type=Path, help="write the table here (default: standard output)")
    parser.add_argument("--list", type=Path, help="write the path of every file that goes here")
    parser.add_argument("--unread", type=Path, help="write here what to read of the folders that lack only that")
    parser.add_argument(
        "--day",
        type=datetime.date.fromisoformat,
        default=datetime.date.today(),
        help="the day of the deletion, YYYY-MM-DD (default: today)",
    )
    parser.add_argument(
        "--older-than",
        type=int,
        default=7,
        metavar="DAYS",
        help="a folder goes only if its newest file is older than this on that day (default: 7)",
    )
    options = parser.parse_args(argv)
    for path in (options.out, options.list, options.unread):
        if path is not None and not path.parent.is_dir():
            parser.error(f"no folder {path.parent} to write {path.name} into")
    ref = commit_of_main(options.ref)
    if ref is None:
        parser.error(f"--ref {options.ref} is no commit of {MAIN}")
    found = survey(ref, options.day, options.older_than)
    if options.out is None:
        sys.stdout.write(render(found))
    else:
        options.out.write_text(render(found))
    if options.list is not None:
        gone = [f"{PREFIX}{name}/{f.path}\n" for name, files in found.goes.items() for f in files]
        options.list.write_text("".join(gone))
    if options.unread is not None:
        options.unread.write_text(unread(found))
    return 0


if __name__ == "__main__":
    sys.exit(main())
