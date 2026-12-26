#!/usr/bin/env python3
"""Says which old evidence under docs/evidence/ can be deleted because it can be made again.

It reads the tree of a commit of `main` (git objects only, so a sparse checkout reads like a full one),
and it deletes nothing: it writes a table, and with `--list` a line for every file. What a file is kept
for, in the order it is judged:

1. **player**: what came from the player, which nothing makes again: by its name (`PLAYER_PATTERNS`), by
   a paper of its folder that calls it theirs, or by a log of a play (`nappy run log`) beside it.
2. **rejected**: the archive of rejected artwork, which rejected-graphics keeps.
3. **named**: its folder is named by the code, the tools, CI, a current document, an open item, an
   open review item, a playtest or an open pull request, or changed by one. The folder stays whole.
4. **young**: the newest file of its folder is not older than `--older-than` days on `--day`.
5. **source**: a README, a script, a `.blend`, an SVG or a patch, and a scene recipe of any size.
6. **small**: any other file that is no picture and at most `SMALL` bytes. What a kept README needs to be
   followed is among these, and the whole class weighs next to nothing.
7. **input**: a frozen input, or a data file that a script of or for the folder names (the tables a
   family of `tools/render_models.py` reads are among them).
8. **doubt**: it stays, and one sentence says what is not settled. A word about the folder that may
   mean it cannot be made again, is the player's or was put before them makes one, until somebody has
   read it (`tools/lib_evidence_reading.py`).
9. **goes**: a picture, clip, sheet, log or measurement of a folder that says how it is made again:
   by a script in it, a command in its README, or a command a record writes where it names it.

Records keep nothing: a deleted picture they link gets its link by commit.

  uv run python tools/evidence_deletion.py --out docs/evidence/<folder>/table.md
  uv run python tools/evidence_deletion.py --no-prs --list /dev/stdout
  uv run python tools/evidence_deletion.py --passages /dev/stdout   # what is still to be read
"""

from __future__ import annotations

import argparse
import datetime
import gzip
import json
import posixpath
import re
import subprocess
import sys
from collections.abc import Collection, Iterable, Mapping, Sequence
from dataclasses import dataclass, field
from pathlib import Path

from check_evidence_folders import stated_count
from lib_evidence_reading import Passage, Settled, called_theirs, digest, passages, read_settled
from render_models import FAMILIES

ROOT = Path(__file__).resolve().parent.parent
PREFIX = "docs/evidence/"
MB = 1024 * 1024
SMALL = 64 * 1024
MAIN = "origin/main"

# What came from the player: a pattern on the path under docs/evidence/, and what it is.
PLAYER_PATTERNS: tuple[tuple[str, str], ...] = (
    (
        r"(^|/)run-(\d{6}|\d{4}-\d{2}-\d{2}T\d{6})-seed[^/]*(/|$)",
        "a run log of a play, with what was saved in that run",
    ),
    (r"(^|/)nappy-frames-[^/]*$", "a frame record saved from the game's page"),
    (r"(^|/)(?:IMG|PXL|Screenshot|Screen Shot)[-_ ]?\d[^/]*$", "a picture named as a phone or a desktop names it"),
    (r"^playtest-\d+[^/]*(/|$)", "what the player sent with a playtest: screenshots and run logs"),
    (r"^freckled-goose-zzz-south-2026-10-04(/|$)", "the player's phone screenshots"),
    (r"^gentle-sparrow-four-screenshots-2026-12-25(/|$)", "the player's screenshots"),
    (r"^reference-[^/]*\.jpeg$", "a reference picture the player sent"),
    (r"(^|/)graphics-reference-[^/]*\.jpeg$", "a copy of a style reference the player sent"),
    (r"^stair-layout-reference-2026-09-10(/|$)", "the player's supplied stair illustrations"),
    (r"^m158-stair-tile-prototype-2026-09-19/reference-sideview\.png$", "the player's reference"),
    (r"^m158-stair-tile-prototype-2026-09-19/[^/]*annotation[^/]*$", "the player's annotation"),
    (r"(^|/)carrying-corrections-annotated\.jpg$", "an annotated correction picture"),
    (r"^male-player-2026-09-19/reference-male-scene\.jpeg$", "a supplied generated scene"),
)

REJECTED = "archive/rejected-graphics/"
LOOSE = "(loose files)"
SESSIONS = "archive/session-captures/"

# Folders holding the output of an image model, which no script here can make again.
IMAGE_MODEL = re.compile(
    r"^(comic-[^/]*|male-player-2026-09-19|style-transfer-[^/]*|plaza-paving-2026-09-12"
    r"|quiet-square-2026-09-12|sidewalk-continuity-2026-09-12|stroller-hidden-handle-2026-10-07"
    r"|obstruction-pngs-2026-09-30|roof-obstruction-pngs-2026-09-30)/"
)
INPUT_DIRS = {"frozen-inputs", "source-references", "historical-inputs", "inputs"}
SOURCE_SUFFIXES = {
    *(".md", ".py", ".sh", ".gd", ".gdshader", ".js", ".mjs", ".jq", ".awk", ".tscn", ".godot"),
    *(".cfg", ".h", ".cpp", ".patch", ".diff", ".svg", ".blend", ".uid", ".import"),
}
SCRIPT_SUFFIXES = {".py", ".sh", ".gd", ".js", ".mjs", ".tscn"}
PICTURE_SUFFIXES = {
    *(".png", ".jpg", ".jpeg", ".webp", ".gif", ".apng", ".avif", ".bmp", ".tiff"),
    *(".mp4", ".mov", ".webm", ".wav", ".mp3", ".ogg"),
}
DATA_SUFFIXES = {".json", ".jsonl", ".csv", ".tsv", ".txt", ".toml"}
# A script or a patch stored as text.
STORED_SCRIPT = re.compile(r"\.(?:gd|py|sh|patch)\.txt(?:\.gz)?$")
# A script that opens a picture.
OPENS_PICTURE = re.compile(r"Image\.open|\.open\(|imread|load_from_file|Image\.load|load_image|images\.load")
# A version of the game built from a checkout with changes: `v0.16.0-1-g867d2c4a-dirty`, `a9b5a1e9e-dirty`.
CHANGED = re.compile(r"\b(?:v\d+\.\d+[\w.-]*|g?[0-9a-f]{7,40})-dirty\b")
# A script that builds a path from its own folder: `HERE / "last"`, `Path(__file__).parent / "a.png"`.
OWN_PATH = re.compile(r"""(?:\bHERE|\bFOLDER|__file__\)(?:\.resolve\(\))?\.parent\)?)\s*/\s*f?["']([^"']+)["']""")

# Text that keeps what it names. Records are history: they keep nothing. A playtest keeps, since what it
# names may be the player's own, and since it is never rewritten.
NOT_KEEPERS = ("docs/decisions/",)
# This tool and what it wrote name every folder, so neither counts as naming one.
SELF = (
    "tools/evidence_deletion.py",
    "tools/test_evidence_deletion.py",
    "tools/lib_evidence_reading.py",
    "tools/evidence-deletion-read.tsv",
)
TABLE_FOLDER = PREFIX + "brisk-gecko-"
TEXT_SUFFIXES = {
    *(".md", ".py", ".sh", ".gd", ".gdshader", ".js", ".mjs", ".json", ".yml", ".yaml", ".toml"),
    *(".txt", ".cfg", ".godot", ".tscn", ".tres", ".csv", ".tsv", ".jq", ".awk", ".html", ""),
}

TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*")
PREFIX_GLOB = re.compile(r"evidence/([a-z0-9][a-z0-9-]*?-)(?:\*|\{|<)")
DATED = re.compile(r"\d{4}-\d{2}-\d{2}")
# A command or a flag in a record or README: something to run that makes the pictures. `tools/test.sh`
# is none, since it draws nothing, but a probe it is given is.
RECIPE = re.compile(
    r"tools/(?:shot|run|record|scene-recipes|svg-preview|clip|trailer|render-models"
    r"|synthesize-sfx|sound-lab|bake-atlases|export-web)\.(?:sh|py)"
    r"|\bprobes/[a-z0-9_]+\.(?:gd|tscn)|--(?:seed|spawn|walk|press)\b"
)


@dataclass(frozen=True)
class File:
    path: str  # under docs/evidence/
    size: int
    blob: str


@dataclass(frozen=True)
class Verdict:
    kind: str
    reason: str

    @property
    def goes(self) -> bool:
        return self.kind == "goes"


def suffix(path: str) -> str:
    name = path.rsplit("/", 1)[-1]
    if name.endswith(".gz"):
        name = name[: -len(".gz")]
    return "." + name.rsplit(".", 1)[1].lower() if "." in name[1:] else ""


def name_unit(path: str) -> str:
    """The piece a document names as a whole: a folder, a loose file, or one capture of the archive."""
    parts = path.split("/")
    if path.startswith(REJECTED):
        return REJECTED.rstrip("/")
    if path.startswith(SESSIONS):
        return "/".join(parts[:4])
    return parts[0]


def table_row(path: str) -> str:
    """The folder whose line of the table a file is counted on."""
    parts = path.split("/")
    if len(parts) == 1:
        return LOOSE
    if path.startswith(REJECTED):
        return REJECTED.rstrip("/")
    if path.startswith(SESSIONS):
        return "/".join(parts[:3]) if len(parts) > 3 else SESSIONS.rstrip("/")
    return parts[0]


def player_reason(path: str) -> str | None:
    for pattern, reason in PLAYER_PATTERNS:
        if re.search(pattern, path):
            return reason
    return None


def player_root(path: str) -> str:
    """The highest folder of a player's file that is the player's whole, else the file."""
    reason = player_reason(path)
    parts = path.split("/")
    for depth in range(1, len(parts)):
        folder = "/".join(parts[:depth])
        if player_reason(folder) == reason:
            return folder + "/"
    return path


def names_in(text: str, units: Iterable[str]) -> set[str]:
    """The units a text names.

    A dated folder or a long file name is found by its name alone. A name too plain for that (an
    undated folder, a short capture name) is found only with the folder above it.
    """
    tokens = {match.group(0).rstrip(".") for match in TOKEN.finditer(text)}
    prefixes = tuple(match.group(1) for match in PREFIX_GLOB.finditer(text))
    found = set()
    for unit in units:
        parent, _, name = unit.rpartition("/")
        archived = unit.startswith("archive/")
        distinct = bool(DATED.search(name)) or (not archived and suffix(name) != "")
        if archived:
            distinct = distinct and name.startswith(("run-", "rig-", "shot-"))
        if distinct:
            if name in tokens:
                found.add(unit)
        elif archived:
            if f"{parent.rsplit('/', 1)[-1]}/{name}" in text:
                found.add(unit)
        elif f"evidence/{name}" in text:
            found.add(unit)
        if prefixes and not archived and name.startswith(prefixes):
            found.add(unit)
    return found


def is_keeper(path: str) -> bool:
    """Whether a tracked text file keeps what it names."""
    if path.startswith(NOT_KEEPERS) or path in SELF:
        return False
    if path.startswith(PREFIX):
        return path == PREFIX + "README.md"
    return suffix(path) in TEXT_SUFFIXES


@dataclass
class Known:
    """What was found out about the tree before a file is judged. A unit is `name_unit`'s."""

    named: dict[str, list[str]] = field(default_factory=dict)  # unit -> what names it
    script_names: dict[str, set[str]] = field(default_factory=dict)  # folder -> names its scripts write out
    recipes: Collection[str] = ()  # the units that say how they were made
    theirs: Mapping[str, str] = field(default_factory=dict)  # file -> why it is the player's
    scenes: Collection[str] = ()  # the files that are scene recipes
    changed: Mapping[str, str] = field(default_factory=dict)  # file -> the log beside it of a changed checkout
    young: Mapping[str, str] = field(default_factory=dict)  # unit -> the day of its newest file
    passages: Mapping[str, list[Passage]] = field(default_factory=dict)  # unit -> what puts it in doubt
    settled: Mapping[str, Settled] = field(default_factory=dict)  # unit -> what was read of those


def unsettled(path: str, unit: str, known: Known) -> str | None:
    """The doubt the words about a folder leave about a file of it, or None."""
    settled = known.settled.get(unit)
    if settled is not None and settled.keeps(path[len(unit) + 1 :]):
        return f"Read: {settled.found}"
    held = known.passages.get(unit, [])
    if not held:
        return None
    if settled is None or settled.digest != digest(held):
        kinds = ", ".join(sorted({p.about for p in held}))
        return f"Words about it are not read yet ({kinds})."
    return None if settled.goes else f"Read: {settled.found}"


def judge(path: str, size: int, known: Known) -> Verdict:
    """What happens to one file."""
    name = path.rsplit("/", 1)[-1]
    folder = path.split("/")[0]
    mine = player_reason(path) or known.theirs.get(path)
    if mine is not None:
        return Verdict("player", mine)
    if path.startswith(REJECTED):
        return Verdict("rejected", "rejected artwork, which its archive keeps")
    unit = name_unit(path)
    if unit in known.named:
        return Verdict("named", "named by " + known.named[unit][0])
    if unit in known.young:
        return Verdict("young", f"its folder's newest file is of {known.young[unit]}")
    if suffix(path) in SOURCE_SUFFIXES or name.startswith("manifest") or STORED_SCRIPT.search(name):
        return Verdict("source", "a recipe, a script, a model or a source")
    if path in known.scenes:
        return Verdict("source", "a scene recipe")
    if suffix(path) not in PICTURE_SUFFIXES and size <= SMALL:
        return Verdict("small", "a small file that is no picture, which a recipe may need")
    if set(path.split("/")[:-1]) & INPUT_DIRS:
        return Verdict("input", "a frozen input of its recipe")
    if suffix(path) in DATA_SUFFIXES and name in known.script_names.get(folder, set()):
        return Verdict("input", "a script of or for this folder names it")
    if IMAGE_MODEL.search(path):
        return Verdict(
            "doubt",
            "The folder holds an image model's output, which no script makes again, and which of its "
            "other files are derived from that is not settled.",
        )
    if name.endswith((".record.json", ".record.json.gz")):
        return Verdict("doubt", "A frame record, which the list of what stays names.")
    if "-dirty" in path:
        return Verdict("doubt", "Made from a changed checkout (`-dirty` in its name), which no commit holds.")
    if path in known.changed:
        return Verdict("doubt", "Made from a changed checkout (`-dirty` in the log beside it), which no commit holds.")
    if unit not in known.recipes:
        return Verdict(
            "doubt",
            "Neither the folder nor a record that names it says which command or script makes it again.",
        )
    doubt = unsettled(path, unit, known)
    if doubt is not None:
        return Verdict("doubt", doubt)
    return Verdict("goes", "made again by the folder's recipe at its commit")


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


def texts(blobs: Sequence[str]) -> list[str]:
    """The text of each blob, a gzipped one unpacked."""
    if not blobs:
        return []
    out = git("cat-file", "--batch", data="".join(b + "\n" for b in blobs).encode())
    read, at = [], 0
    for _ in blobs:
        end = out.index(b"\n", at)
        size = int(out[at:end].split()[2])
        body = out[end + 1 : end + 1 + size]
        at = end + 2 + size
        if body[:2] == b"\x1f\x8b":
            body = gzip.decompress(body)
        read.append(body.decode("utf-8", "replace"))
    return read


@dataclass(frozen=True)
class Change:
    commit: str
    day: str
    age: int  # how many commits before the newest


def changes(ref: str) -> dict[str, Change]:
    """For each evidence file, the newest commit of the first-parent line of `ref` that changed it. A merge
    counts as what it brought, so the commit always holds the file."""
    log = git(
        *("log", "-z", "--first-parent", "--diff-merges=first-parent", "--no-renames"),
        *("--format=commit %H %cs", "--name-only", ref, "--", "docs/evidence"),
    )
    newest: dict[str, Change] = {}
    change = Change("", "", 0)
    for line in re.split(r"[\0\n]", log.decode("utf-8", "replace")):
        if line.startswith("commit "):
            _, commit, day = line.split()
            change = Change(commit, day, change.age + 1)
        elif line.startswith(PREFIX):
            newest.setdefault(line[len(PREFIX) :], change)
    return newest


def missing_at(commit: str, files: Sequence[File]) -> list[str]:
    """The files that `git show <commit>:<path>` does not give back as they are."""
    asked = "".join(f"{commit}:{PREFIX}{f.path}\n" for f in files).encode()
    told = git("cat-file", "--batch-check", data=asked).decode().splitlines()
    return [f.path for f, line in zip(files, told, strict=True) if line.split()[0] != f.blob]


def holding_commit(ref: str, files: Sequence[File], newest: Mapping[str, Change]) -> str:
    """The commit that brought the last of `files` to `main`, where it holds them all as they are; else
    `ref`. Stops where `ref` lacks one too, so that a commit written holds every file."""
    last = min((newest[f.path] for f in files if f.path in newest), key=lambda c: c.age, default=None)
    if last is not None and not missing_at(last.commit, files):
        return last.commit
    lost = missing_at(ref, files)
    if lost:
        raise SystemExit(f"{ref} does not hold {PREFIX}{lost[0]}")
    return ref


@dataclass(frozen=True)
class PullRequest:
    head: str
    text: str  # its title and description


def open_pull_requests() -> dict[int, PullRequest]:
    """Every open pull request by its number, its head fetched."""
    listed = subprocess.run(
        ["gh", "pr", "list", "--limit", "200", "--json", "number,headRefOid,title,body"],
        cwd=ROOT,
        capture_output=True,
        check=True,
        text=True,
    ).stdout
    found = {
        row["number"]: PullRequest(row["headRefOid"], f"{row['title']}\n{row['body']}") for row in json.loads(listed)
    }
    git("fetch", "--quiet", "origin", *(f"refs/pull/{number}/head" for number in found))
    return found


def pull_request_names(ref: str, asked: PullRequest, units: Collection[str]) -> dict[str, str]:
    """The units an open pull request names or changes, and where. Its description counts too, but not
    that of the one that carries this tool, which speaks of the folders its table lists."""
    base = git("merge-base", ref, asked.head).decode().strip()
    changed = [p for p in git("diff", "--name-only", "-z", base, asked.head).decode().split("\0") if p]
    there = tree(asked.head)
    found: dict[str, str] = {}
    for path in changed:
        unit = name_unit(path[len(PREFIX) :]) if path.startswith(PREFIX) else ""
        if unit in units:
            found.setdefault(unit, path)
    wanted = [
        path
        for path in changed
        if path in there
        and not path.startswith(NOT_KEEPERS)
        and path not in SELF
        and not path.startswith(TABLE_FOLDER)
        and suffix(path) in TEXT_SUFFIXES
        and not (path.startswith(PREFIX) and suffix(path) in DATA_SUFFIXES)
        and there[path][0] < 2 * MB
    ]
    read = list(zip(wanted, texts([there[path][1] for path in wanted]), strict=True))
    if not set(changed) & set(SELF):
        read.append(("its description", asked.text))
    for path, text in read:
        for unit in names_in(text, units):
            found.setdefault(unit, path)
    return found


def young_units(
    newest: Mapping[str, Change], units: Iterable[str], day: datetime.date, older_than: int
) -> dict[str, str]:
    """The units whose newest file is not older than `older_than` days on `day`, with that file's day: the
    later of the day it reached `main` and the day in the unit's name."""
    days: dict[str, str] = {}
    for path, change in newest.items():
        unit = name_unit(path)
        days[unit] = max(days.get(unit, ""), change.day)
    young = {}
    for unit in units:
        dates = [days.get(unit, ""), *DATED.findall(unit.rsplit("/", 1)[-1])]
        latest = max(dates)
        if not latest or (day - datetime.date.fromisoformat(latest)).days <= older_than:
            young[unit] = latest or "no known day"
    return young


def is_scene(text: str) -> bool:
    """Whether a JSON text is a scene recipe: what stands where, or how it is played."""
    try:
        held = json.loads(text)
    except ValueError:
        return False
    return isinstance(held, dict) and bool({"setup", "playback"} & set(held))


def tells_how(record: str, units: Collection[str]) -> dict[str, str]:
    """The units a record names in a paragraph that also writes a command, with the first such paragraph."""
    told: dict[str, str] = {}
    for paragraph in re.split(r"\n\s*\n", record):
        if RECIPE.search(paragraph):
            for unit in names_in(paragraph, units):
                told.setdefault(unit, re.sub(r"\s+", " ", paragraph))
    return told


def runs_one(papers: str, scripts: Iterable[str]) -> bool:
    """Whether the papers of a folder write a command line that runs one of its scripts."""
    said = papers.replace("\\\n", " ").splitlines()
    names = [script.rsplit("/", 1)[-1] for script in scripts]
    runner = re.compile(r"\b(?:blender|python3?|godot|node|bash|sh)\b|\$\{?[A-Z]+", re.I)
    return any(name in line and runner.search(line) for line in said for name in names)


def played(logs: Mapping[str, str]) -> tuple[dict[str, str], dict[str, str]]:
    """Of the logs, by path: the folders that hold a log of a play, with a slash at the end, and those that
    lie loose in an evidence folder's top, where the rest of the folder may be something else."""
    folders, loose = {}, {}
    for path, text in logs.items():
        if text.lstrip().startswith("nappy run log"):
            above = path.rpartition("/")[0]
            if "/" in above:
                folders[above + "/"] = path
            else:
                loose[path] = above
    return folders, loose


def beside_changed(texts_of: Mapping[str, str], paths: Iterable[str]) -> dict[str, str]:
    """The files that lie beside or below a log, or an excerpt or a record of a run, that names a version of
    a changed checkout, each with that log. A capture's folder may have a plain name while its log says so."""
    marked: dict[str, str] = {}
    for path, text in texts_of.items():
        if CHANGED.search(text):
            above = path.rpartition("/")[0]
            unit = name_unit(path)
            marked.setdefault(unit if len(above) < len(unit) else above + "/", path)
    found: dict[str, str] = {}
    for path in paths:
        for folder, log in marked.items():
            if path == folder or (folder.endswith("/") and path.startswith(folder)):
                found.setdefault(path, log)
    return found


@dataclass
class Survey:
    ref: str
    day: datetime.date
    older_than: int
    files: list[File]
    known: Known
    verdicts: dict[str, Verdict]
    linked: dict[str, set[str]]  # table row -> records and playtests that name it
    recipes: dict[str, str]
    newest: dict[str, Change]
    heads: dict[int, PullRequest]
    footprints: list[str]
    links: dict[str, list[str]]  # a paper that stays -> the files that go it links
    checkout_bytes: int
    checkout_files: int


def linked_files(paper: str, text: str) -> set[str]:
    """The paths under docs/evidence/ that a paper of a folder links, relative to where it lies."""
    found = set()
    for target in re.findall(r"\]\(<?([^)>#\s]+)", text):
        if "://" not in target:
            found.add(posixpath.normpath(posixpath.join(posixpath.dirname(paper), target)))
    return found


def survey(
    ref: str,
    heads: dict[int, PullRequest],
    day: datetime.date,
    older_than: int,
    settled: Mapping[str, Settled],
) -> Survey:
    everything = tree(ref)
    files = [
        File(path[len(PREFIX) :], size, blob)
        for path, (size, blob) in sorted(everything.items())
        if path.startswith(PREFIX) and not path.startswith(TABLE_FOLDER)
    ]
    read = [f for f in files if not f.path.startswith(REJECTED)]
    units = sorted({name_unit(f.path) for f in read})
    newest = changes(ref)

    # Who names what: the keepers on the commit, then the open pull requests.
    keepers = [p for p, (size, _) in everything.items() if is_keeper(p) and size < 4 * MB]
    named: dict[str, list[str]] = {}
    for path, text in zip(keepers, texts([everything[p][1] for p in keepers]), strict=True):
        for unit in names_in(text, units):
            named.setdefault(unit, []).append(path)
    for number, asked in sorted(heads.items()):
        for unit, where in pull_request_names(ref, asked, set(units)).items():
            named.setdefault(unit, []).append(f"pull request #{number} ({where})")

    doubts: dict[str, list[Passage]] = {}

    # The file names each folder's scripts write out, and the scripts of other folders that name it.
    scripts = [f for f in read if suffix(f.path) in SCRIPT_SUFFIXES and not f.path.startswith(SESSIONS)]
    folders = {f.path.split("/")[0] for f in files if "/" in f.path}
    script_names: dict[str, set[str]] = {}
    for script, text in zip(scripts, texts([f.blob for f in scripts]), strict=True):
        tokens = {m.group(0).rstrip(".") for m in TOKEN.finditer(text)}
        home = script.path.split("/")[0]
        if OPENS_PICTURE.search(text):
            read_here = sorted({name.split("/")[0] for name in OWN_PATH.findall(text)} - INPUT_DIRS)
            read_here = [name for name in read_here if suffix(name) in PICTURE_SUFFIXES or not suffix(name)]
            if read_here:
                said = f"{script.path} opens pictures and names {', '.join(read_here)} in its own folder."
                doubts.setdefault(home, []).append(Passage(script.path, "its own script's input", said))
        for folder in {home, *(tokens & folders)}:
            script_names.setdefault(folder, set()).update(tokens)
            if folder != home and OPENS_PICTURE.search(text):
                said = f"The script {script.path} names this folder and opens pictures."
                doubts.setdefault(folder, []).append(Passage(script.path, "another folder's input", said))

    # What the papers of a folder say of it, and what the logs in it are.
    papers = [f for f in read if f.path.endswith(".md")]
    paper_texts = dict(zip((p.path for p in papers), texts([f.blob for f in papers]), strict=True))
    own: dict[str, list[str]] = {}
    for f in read:
        own.setdefault(name_unit(f.path), []).append(f.path)
    theirs: dict[str, str] = {}
    for path, text in paper_texts.items():
        unit = name_unit(path)
        inside = {p[len(unit) + 1 :]: p for p in own[unit] if not p.endswith(".md")}
        for name in called_theirs(text, inside):
            theirs[inside[name]] = f"{path.rsplit('/', 1)[-1]} names it where it speaks of something of the player's"
        doubts.setdefault(unit, []).extend(passages(path[len(unit) + 1 :], text))
    logs = [f for f in read if suffix(f.path) in (".log", ".txt") and f.size < 4 * MB]
    plays, loose = played(dict(zip((f.path for f in logs), texts([f.blob for f in logs]), strict=True)))
    for f in read:
        for folder in plays:
            if f.path.startswith(folder):
                theirs.setdefault(f.path, "a log of a play, with what was saved beside it")
    for path, folder in loose.items():
        theirs.setdefault(path, "a log of a play")
        said = f"It holds a log of a play, {path.rsplit('/', 1)[-1]}."
        doubts.setdefault(folder, []).append(Passage(path, "the player's", said))
    runs = [f for f in read if suffix(f.path) in {*DATA_SUFFIXES, ".log"} and f.size < 4 * MB]
    run_texts = dict(zip((f.path for f in runs), texts([f.blob for f in runs]), strict=True))
    changed = beside_changed(run_texts, [f.path for f in read])
    large = [f for f in read if suffix(f.path) == ".json" and SMALL < f.size < 4 * MB]
    scenes = {f.path for f, text in zip(large, texts([f.blob for f in large]), strict=True) if is_scene(text)}

    # How each unit is made again, and what the records and playtests that name it say.
    records = [p for p in everything if p.startswith(("docs/decisions/", "docs/playtests/")) and p.endswith(".md")]
    linked: dict[str, set[str]] = {}
    told: dict[str, dict[str, str]] = {}  # unit -> record -> the paragraph that names it with a command
    for path, text in zip(records, texts([everything[p][1] for p in records]), strict=True):
        spoken_of = names_in(text, units)
        for unit in spoken_of:
            linked.setdefault(table_row(unit + "/x" if "/" in unit else unit), set()).add(path)
        if path.startswith("docs/playtests/"):
            continue
        record = path.rsplit("/", 1)[-1]
        for unit, paragraph in tells_how(text, spoken_of).items():
            told.setdefault(unit, {})[record] = paragraph
        for paragraph in re.split(r"\n\s*\n", text):
            for unit in names_in(paragraph, spoken_of):
                doubts.setdefault(unit, []).extend(passages(record, paragraph))
    families: dict[str, set[str]] = {}
    for family in FAMILIES:
        for step in family.steps:
            if step.script.startswith(PREFIX):
                families.setdefault(step.script[len(PREFIX) :].split("/")[0], set()).add(family.name)
    commands: dict[str, list[str]] = {}
    own_papers: dict[str, str] = {}
    for path, text in paper_texts.items():
        commands.setdefault(name_unit(path), []).extend(dict.fromkeys(RECIPE.findall(text)))
        own_papers[name_unit(path)] = own_papers.get(name_unit(path), "") + text
    recipes: dict[str, str] = {}
    for unit, paths in own.items():
        scripts_there = sorted({p[len(unit) + 1 :] for p in paths if suffix(p) in SCRIPT_SUFFIXES and p != unit})
        said_there = []
        if unit in families:
            said_there.append("tools/render-models.sh " + " ".join(sorted(families[unit])))
        elif scripts_there:
            more = f" and {len(scripts_there) - 3} more" if len(scripts_there) > 3 else ""
            said_there.append(", ".join(scripts_there[:3]) + more)
        if commands.get(unit):
            said_there.append("README: " + ", ".join(list(dict.fromkeys(commands[unit]))[:3]))
        elif scripts_there and unit not in families and not runs_one(own_papers.get(unit, ""), scripts_there):
            said = f"No paper writes a command; it holds {said_there[0]}."
            doubts.setdefault(unit, []).append(Passage("", "its recipe", said))
        if not said_there and unit in told:
            record = sorted(told[unit])[0]
            said_there.append("the command in " + record)
            doubts.setdefault(unit, []).append(Passage(record, "its recipe", told[unit][record]))
        if said_there:
            recipes[unit] = "; ".join(said_there)

    known = Known(
        named=named,
        script_names=script_names,
        recipes=set(recipes),
        theirs=theirs,
        scenes=scenes,
        changed=changed,
        young=young_units(newest, units, day, older_than),
        passages={unit: list(dict.fromkeys(held)) for unit, held in doubts.items() if held},
        settled=settled,
    )
    verdicts = {f.path: judge(f.path, f.size, known) for f in files}

    gone = {f.path for f in files if verdicts[f.path].goes}
    going = {table_row(path) for path in gone}
    footprints = [
        path
        for path, text in paper_texts.items()
        if path.endswith("README.md")
        and table_row(path) in going
        and any(stated_count(line) is not None for line in text.splitlines())
    ]
    links = {path: sorted(linked_files(path, text) & gone) for path, text in paper_texts.items()}
    return Survey(
        ref=ref,
        day=day,
        older_than=older_than,
        files=files,
        known=known,
        verdicts=verdicts,
        linked=linked,
        recipes=recipes,
        newest=newest,
        heads=heads,
        footprints=footprints,
        links={path: found for path, found in links.items() if found},
        checkout_bytes=sum(size for size, _ in everything.values()),
        checkout_files=len(everything),
    )


def mb(size: int) -> str:
    return f"{size / MB:.1f}"


def total(files: Iterable[File]) -> tuple[int, int]:
    listed = list(files)
    return sum(f.size for f in listed), len(listed)


def cell(text: str) -> str:
    return text.replace("|", "\\|")


def grouped(files: Iterable[File], key: dict[str, str]) -> list[tuple[str, list[File]]]:
    """The files by `key[path]`, the largest group first."""
    groups: dict[str, list[File]] = {}
    for f in files:
        groups.setdefault(key[f.path], []).append(f)
    return sorted(groups.items(), key=lambda item: (-total(item[1])[0], item[0]))


def stays_words(files: list[File], verdicts: dict[str, Verdict]) -> str:
    counts: dict[str, int] = {}
    for f in files:
        kind = verdicts[f.path].kind
        if kind != "goes":
            counts[kind] = counts.get(kind, 0) + 1
    return ", ".join(f"{count} {kind}" for kind, count in sorted(counts.items())) or "nothing"


def recipe_words(found: Survey, gone: list[File]) -> str:
    """How the files that go are made again, for a line of the table."""
    said = list(dict.fromkeys(found.recipes[name_unit(f.path)] for f in gone))
    more = f" (and {len(said) - 3} more captures' own)" if len(said) > 3 else ""
    return " / ".join(said[:3]) + more


def kinds_of_file(files: list[File]) -> str:
    """ "png 40, mp4 3": the files by extension, the most numerous first."""
    counts: dict[str, int] = {}
    for f in files:
        word = suffix(f.path).lstrip(".") or "no extension"
        counts[word] = counts.get(word, 0) + 1
    ordered = sorted(counts.items(), key=lambda item: (-item[1], item[0]))
    return ", ".join(f"{word} {count}" for word, count in ordered)


def render(found: Survey) -> str:
    files, verdicts = found.files, found.verdicts
    rows: dict[str, list[File]] = {}
    for f in files:
        rows.setdefault(table_row(f.path), []).append(f)
    going = [f for f in files if verdicts[f.path].goes]
    going_rows = {table_row(f.path) for f in going}
    gone_size, gone_count = total(going)
    size, count = total(files)
    lost = missing_at(found.ref, files)
    if lost:
        raise SystemExit(f"{found.ref} does not hold {PREFIX}{lost[0]}")
    out = [
        "# The evidence that can be made again: the table",
        "",
        f"**{mb(gone_size)} MB in {gone_count} files go, {mb(size - gone_size)} MB in {count - gone_count} files "
        f"stay. Nothing you gave is among what goes**: no photo, no recording, no log or picture of a play, no "
        "drawing, and nothing you turned down.",
        "",
        f"Read from commit {found.ref} of `main`, which holds every file named here as it is; written by "
        "`uv run python tools/evidence_deletion.py`. Nothing is deleted by this table. "
        "`git show <commit>:docs/evidence/<folder>/<file>` gives a file back, with that commit or with the one "
        "on the folder's line, which is the one that brought the files that go to `main` and was asked for each "
        f"of them. A folder goes only if its newest file is older than {found.older_than} days on {found.day}. "
        "MB is 1024 by 1024 bytes of the files as they are.",
        "",
    ]
    if found.heads:
        heads = ", ".join(f"#{n} at {asked.head}" for n, asked in sorted(found.heads.items()))
        out += [f"Open pull requests searched: {heads}.", ""]

    out += [
        "## From the player, kept",
        "",
        "Everything here stays, whatever else is true of it. Where a paper of the folder only speaks of "
        "something of the player's beside a file's name, the file is here too.",
        "",
        "| folder or file | MB | files | what it is |",
        "|---|---:|---:|---|",
    ]
    mine: dict[tuple[str, str], list[File]] = {}
    for f in files:
        if verdicts[f.path].kind == "player":
            mine.setdefault((player_root(f.path), verdicts[f.path].reason), []).append(f)
    for (where, reason), held in sorted(mine.items()):
        size, count = total(held)
        out.append(f"| {cell(where)} | {mb(size)} | {count} | {reason} |")

    out += [
        "",
        "## Folders with files that go",
        "",
        "| folder | MB | goes: MB, and files by kind | stays: files by why | made again by | commit that holds it |",
        "|---|---:|---:|---|---|---|",
    ]
    for row in sorted(going_rows):
        held = rows[row]
        gone = [f for f in held if verdicts[f.path].goes]
        row_size, _ = total(gone)
        recipe = recipe_words(found, gone)
        out.append(
            f"| {cell(row)} | {mb(total(held)[0])} | {mb(row_size)}: {kinds_of_file(gone)} | "
            f"{stays_words(held, verdicts)} | {cell(recipe)} | {holding_commit(found.ref, gone, found.newest)} |"
        )

    out += [
        "",
        "## Folders that stay whole",
        "",
        "| folder | MB | files | why | named by, or the doubt |",
        "|---|---:|---:|---|---|",
    ]
    for row, held in sorted(rows.items()):
        if row in going_rows:
            continue
        size, count = total(held)
        doubts = sorted({verdicts[f.path].reason for f in held if verdicts[f.path].kind == "doubt"})
        keepers = list(dict.fromkeys(k for f in held for k in found.known.named.get(name_unit(f.path), [])))
        note = ""
        if keepers:
            more = f" and {len(keepers) - 1} more" if len(keepers) > 1 else ""
            note = keepers[0] + more + ". "
        if doubts:
            note += "Doubt: " + " ".join(doubts)
        out.append(f"| {cell(row)} | {mb(size)} | {count} | {stays_words(held, verdicts)} | {cell(note.strip())} |")

    lent: dict[str, list[File]] = {}
    for f in files:
        keepers = found.known.named.get(name_unit(f.path), [])
        if verdicts[f.path].kind == "named" and all(k.startswith("pull request") for k in keepers):
            lent.setdefault(name_unit(f.path), []).append(f)
    if lent:
        size, count = total(f for held in lent.values() for f in held)
        out += [
            "",
            "## Held by open pull requests alone",
            "",
            f"{len(lent)} folders, {mb(size)} MB in {count} files: nothing on the commit read names "
            "them, only a branch does, so this table is read again once those pull requests are "
            "merged or closed.",
            "",
            "| folder | MB | first pull request that names it |",
            "|---|---:|---|",
        ]
        for unit, held in sorted(lent.items(), key=lambda item: -total(item[1])[0]):
            out.append(f"| {cell(unit)} | {mb(total(held)[0])} | {cell(found.known.named[unit][0])} |")

    out += [
        "",
        "## Doubts",
        "",
        "Each stays until somebody settles it.",
        "",
        "| the doubt | MB | files | folders |",
        "|---|---:|---:|---|",
    ]
    reasons = {p: v.reason for p, v in verdicts.items()}
    for reason, held in grouped((f for f in files if verdicts[f.path].kind == "doubt"), reasons):
        size, count = total(held)
        folders = ", ".join(sorted({table_row(f.path) for f in held}))
        out.append(f"| {reason} | {mb(size)} | {count} | {folders} |")

    out += [
        "",
        "## Links to rewrite when the files go",
        "",
        "Records and playtests that name a folder with files that go. A record's link becomes one by "
        "commit; a playtest is never rewritten.",
        "",
        "| folder | named by |",
        "|---|---|",
    ]
    for row in sorted(going_rows):
        if found.linked.get(row):
            out.append(f"| {cell(row)} | {', '.join(sorted(found.linked[row]))} |")
    if found.links:
        out += ["", "Papers that stay and link files that go:", "", "| paper | links |", "|---|---:|"]
        out += [f"| {cell(path)} | {len(held)} |" for path, held in sorted(found.links.items())]
    if found.footprints:
        out += [
            "",
            "READMEs whose footprint line counts files that go, which "
            "`tools/check_evidence_folders.py` fails until the line is rewritten: " + ", ".join(found.footprints) + ".",
        ]

    out += ["", "## Sums", "", "| what | MB | files |", "|---|---:|---:|"]
    kinds = {p: v.kind for p, v in verdicts.items()}
    for kind, held in grouped(files, kinds):
        size, count = total(held)
        out.append(f"| {kind} | {mb(size)} | {count} |")
    size, count = total(files)
    out += [
        f"| docs/evidence now | {mb(size)} | {count} |",
        f"| docs/evidence after | {mb(size - gone_size)} | {count - gone_count} |",
        f"| a full checkout now | {mb(found.checkout_bytes)} | {found.checkout_files} |",
        f"| a full checkout after | {mb(found.checkout_bytes - gone_size)} | {found.checkout_files - gone_count} |",
        "",
    ]
    return "\n".join(out)


def listing(found: Survey) -> str:
    """One line a file: verdict, size, path, reason."""
    return "".join(
        f"{found.verdicts[f.path].kind}\t{f.size}\t{PREFIX}{f.path}\t{found.verdicts[f.path].reason}\n"
        for f in found.files
    )


def unread(found: Survey) -> str:
    """The passages nobody has read yet, the largest folder first, each folder with the digest its line in
    `tools/evidence-deletion-read.tsv` carries."""
    held: dict[str, list[File]] = {}
    for f in found.files:
        if found.verdicts[f.path].reason.startswith("Words about it are not read yet"):
            held.setdefault(name_unit(f.path), []).append(f)
    out = []
    for unit, waiting in sorted(held.items(), key=lambda item: (-total(item[1])[0], item[0])):
        said = found.known.passages[unit]
        size, count = total(waiting)
        out.append(f"## {unit}\t{digest(said)}\t{mb(size)} MB in {count} files\t{found.recipes[unit]}\n")
        out += [f"  {p.about} [{p.where}] {p.text}\n" for p in said]
    return "".join(out)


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
        description="Says which evidence under docs/evidence/ can be made again and so deleted. Deletes nothing.",
        epilog="example: uv run python tools/evidence_deletion.py --out table.md",
        allow_abbrev=False,
    )
    parser.add_argument("--ref", default=MAIN, help=f"the commit of main to read (default: {MAIN}, as last fetched)")
    parser.add_argument("--out", type=Path, help="write the table here (default: standard output)")
    parser.add_argument("--list", type=Path, help="write a line for every file here")
    parser.add_argument("--passages", type=Path, help="write the sentences here that nobody has read yet")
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
    parser.add_argument(
        "--no-prs",
        action="store_true",
        help="do not search the open pull requests (which needs `gh` and the network)",
    )
    options = parser.parse_args(argv)
    for path in (options.out, options.list, options.passages):
        if path is not None and not path.parent.is_dir():
            parser.error(f"no folder {path.parent} to write {path.name} into")
    ref = commit_of_main(options.ref)
    if ref is None:
        parser.error(f"--ref {options.ref} is no commit of {MAIN}")
    heads = {} if options.no_prs else open_pull_requests()
    found = survey(ref, heads, options.day, options.older_than, read_settled())
    table = render(found)
    if options.out is None:
        sys.stdout.write(table)
    else:
        options.out.write_text(table)
    if options.list is not None:
        options.list.write_text(listing(found))
    if options.passages is not None:
        options.passages.write_text(unread(found))
    return 0


if __name__ == "__main__":
    sys.exit(main())
