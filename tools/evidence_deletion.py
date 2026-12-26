#!/usr/bin/env python3
"""Says which old evidence under docs/evidence/ can be deleted because it can be made again.

It reads the tree of a commit (git objects only, so a sparse checkout reads like a full one), and it
deletes nothing: it writes a table, and with `--list` a line for every file. What a file is kept for,
in the order it is judged:

1. **player**: what came from the player, which nothing makes again (`PLAYER_PATTERNS`).
2. **rejected**: the archive of rejected artwork, which rejected-graphics keeps.
3. **named**: its folder is named by the code, the tools, CI, a current document, an open item, an
   open review item or an open pull request's branch. The folder stays whole.
4. **source**: a recipe, a README, a script, a `.blend`, an SVG or a patch.
5. **input**: a frozen input, or a data file that a script of or for the folder names (the tables a
   family of `tools/render_models.py` reads are among them).
6. **doubt**: it stays, and one sentence says what is not settled.
7. **goes**: a picture, clip, sheet, log or measurement of a folder that says how it is made again:
   by a script in it, a command in its README, or a command a record writes where it names it.

Records and playtests keep nothing: a deleted picture they link gets its link by commit.

  uv run python tools/evidence_deletion.py --out docs/evidence/<folder>/table.md
  uv run python tools/evidence_deletion.py --no-prs --list /dev/stdout
"""

from __future__ import annotations

import argparse
import gzip
import json
import re
import subprocess
import sys
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from pathlib import Path

from check_evidence_folders import stated_count
from render_models import FAMILIES

ROOT = Path(__file__).resolve().parent.parent
PREFIX = "docs/evidence/"
MB = 1024 * 1024

# What came from the player: a pattern on the path under docs/evidence/, and what it is.
PLAYER_PATTERNS: tuple[tuple[str, str], ...] = (
    (
        r"(^|/)run-(\d{6}|\d{4}-\d{2}-\d{2}T\d{6})-seed[^/]*(/|$)",
        "a run log of a play, with what was saved in that run",
    ),
    (r"(^|/)nappy-frames-[^/]*$", "a frame record saved from the game's page"),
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
DATA_SUFFIXES = {".json", ".jsonl", ".csv", ".tsv", ".txt", ".toml"}
# A script or a patch stored as text, and a small data file whose name says it holds what to run:
# a command, a walk script, the settings, the conditions or where the run came from.
STORED_SCRIPT = re.compile(r"\.(?:gd|py|sh|patch)\.txt(?:\.gz)?$")
RECIPE_NAME = re.compile(r"command|^cmd|provenance|conditions|invocation|settings|recipe|(?:^|[-_])walks?(?=[-_.])")

# Text that keeps what it names. Records and playtests are history: they keep nothing.
NOT_KEEPERS = ("docs/decisions/", "docs/playtests/")
# This tool and what it wrote name every folder, so neither counts as naming one.
SELF = ("tools/evidence_deletion.py", "tools/test_evidence_deletion.py")
TABLE_FOLDER = PREFIX + "brisk-gecko-"
TEXT_SUFFIXES = {
    *(".md", ".py", ".sh", ".gd", ".gdshader", ".js", ".mjs", ".json", ".yml", ".yaml", ".toml"),
    *(".txt", ".cfg", ".godot", ".tscn", ".tres", ".csv", ".tsv", ".jq", ".awk", ".html", ""),
}

TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*")
PREFIX_GLOB = re.compile(r"evidence/([a-z0-9][a-z0-9-]*?-)(?:\*|\{|<)")
DATED = re.compile(r"\d{4}-\d{2}-\d{2}")
# A command or a flag in a record or README: something to run that makes the pictures.
RECIPE = re.compile(
    r"tools/(?:shot|run|record|scene-recipes|svg-preview|clip|trailer|test|render-models"
    r"|synthesize-sfx|sound-lab|bake-atlases|export-web)\.(?:sh|py)"
    r"|tests/probes/[a-z0-9_]+\.gd|--(?:seed|spawn|walk|press)\b"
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


def judge(
    path: str,
    size: int,
    named: dict[str, list[str]],
    script_names: dict[str, set[str]],
    recipes: set[str],
) -> Verdict:
    """What happens to one file. `named` is the keepers of each unit, `script_names` the file names
    the scripts that belong to a folder write out, `recipes` the units that say how they were made."""
    name = path.rsplit("/", 1)[-1]
    folder = path.split("/")[0]
    mine = player_reason(path)
    if mine is not None:
        return Verdict("player", mine)
    if path.startswith(REJECTED):
        return Verdict("rejected", "rejected artwork, which its archive keeps")
    unit = name_unit(path)
    if unit in named:
        return Verdict("named", "named by " + named[unit][0])
    if suffix(path) in SOURCE_SUFFIXES or name.startswith("manifest") or STORED_SCRIPT.search(name):
        return Verdict("source", "a recipe, a script, a model or a source")
    if suffix(path) in DATA_SUFFIXES and size <= 64 * 1024 and RECIPE_NAME.search(name):
        return Verdict("source", "a small file that says what was run")
    if set(path.split("/")[:-1]) & INPUT_DIRS:
        return Verdict("input", "a frozen input of its recipe")
    if suffix(path) in DATA_SUFFIXES and name in script_names.get(folder, set()):
        return Verdict("input", "a script of or for this folder names it")
    if IMAGE_MODEL.search(path):
        return Verdict(
            "doubt",
            "The folder holds an image model's output, which no script makes again, and which of its "
            "other files are derived from that is not settled.",
        )
    if name.endswith((".record.json", ".record.json.gz")):
        return Verdict("doubt", "A frame record, which the list of what stays names.")
    if unit not in recipes:
        return Verdict(
            "doubt",
            "Neither the folder nor a record that names it says which command or script makes it again.",
        )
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


def last_commits(ref: str) -> dict[str, str]:
    """For each table row, the newest commit of `ref` that changed a file in it."""
    log = git("log", "--format=commit %H", "--name-only", "--no-renames", ref, "--", "docs/evidence")
    newest: dict[str, str] = {}
    commit = ""
    for line in log.decode("utf-8", "replace").splitlines():
        if line.startswith("commit "):
            commit = line.split()[1]
        elif line.startswith(PREFIX):
            newest.setdefault(table_row(line[len(PREFIX) :]), commit)
    return newest


def open_pull_requests() -> dict[int, str]:
    """The number and head commit of every open pull request, fetched."""
    listed = subprocess.run(
        ["gh", "pr", "list", "--limit", "200", "--json", "number,headRefOid"],
        cwd=ROOT,
        capture_output=True,
        check=True,
        text=True,
    ).stdout
    heads = {row["number"]: row["headRefOid"] for row in json.loads(listed)}
    git("fetch", "--quiet", "origin", *(f"refs/pull/{number}/head" for number in heads))
    return heads


def branch_texts(ref: str, head: str) -> list[tuple[str, str]]:
    """The keeper texts a branch changes, its evidence folders' recipes among them."""
    base = git("merge-base", ref, head).decode().strip()
    changed = git("diff", "--name-only", "-z", "--diff-filter=AMR", base, head).decode().split("\0")
    there = tree(head)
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
    return list(zip(wanted, texts([there[path][1] for path in wanted]), strict=True))


@dataclass
class Survey:
    ref: str
    files: list[File]
    verdicts: dict[str, Verdict]
    named: dict[str, list[str]]
    linked: dict[str, set[str]]  # table row -> records and playtests that name it
    recipes: dict[str, str]
    commits: dict[str, str]
    heads: dict[int, str]
    footprints: list[str]
    checkout_bytes: int
    checkout_files: int


def survey(ref: str, heads: dict[int, str]) -> Survey:
    ref = git("rev-parse", ref).decode().strip()
    everything = tree(ref)
    files = [
        File(path[len(PREFIX) :], size, blob)
        for path, (size, blob) in sorted(everything.items())
        if path.startswith(PREFIX) and not path.startswith(TABLE_FOLDER)
    ]
    units = sorted({name_unit(f.path) for f in files if not f.path.startswith(REJECTED)})

    # Who names what: the keepers on the commit, then the open pull requests.
    keepers = [p for p, (size, _) in everything.items() if is_keeper(p) and size < 4 * MB]
    named: dict[str, list[str]] = {}
    for path, text in zip(keepers, texts([everything[p][1] for p in keepers]), strict=True):
        for unit in names_in(text, units):
            named.setdefault(unit, []).append(path)
    for number, head in sorted(heads.items()):
        for path, text in branch_texts(ref, head):
            for unit in names_in(text, units):
                # A branch's edit inside a folder does not make the folder named.
                if not path.startswith(PREFIX + unit):
                    named.setdefault(unit, []).append(f"pull request #{number} ({path})")

    # The file names each folder's scripts write out, and the scripts of other folders that name it.
    scripts = [f for f in files if suffix(f.path) in SCRIPT_SUFFIXES and not f.path.startswith((REJECTED, SESSIONS))]
    folders = {f.path.split("/")[0] for f in files if "/" in f.path}
    script_names: dict[str, set[str]] = {}
    for script, text in zip(scripts, texts([f.blob for f in scripts]), strict=True):
        tokens = {m.group(0).rstrip(".") for m in TOKEN.finditer(text)}
        for folder in {script.path.split("/")[0], *(tokens & folders)}:
            script_names.setdefault(folder, set()).update(tokens)

    # How each unit is made again, and which records and playtests name each row.
    records = [p for p in everything if p.startswith(NOT_KEEPERS) and p.endswith(".md")]
    linked: dict[str, set[str]] = {}
    told: dict[str, set[str]] = {}  # unit -> records that write a command where they name it
    for path, text in zip(records, texts([everything[p][1] for p in records]), strict=True):
        for unit in names_in(text, units):
            linked.setdefault(table_row(unit + "/x" if "/" in unit else unit), set()).add(path)
        for paragraph in re.split(r"\n\s*\n", text):
            if RECIPE.search(paragraph):
                for unit in names_in(paragraph, units):
                    told.setdefault(unit, set()).add(path)
    families: dict[str, set[str]] = {}
    for family in FAMILIES:
        for step in family.steps:
            if step.script.startswith(PREFIX):
                families.setdefault(step.script[len(PREFIX) :].split("/")[0], set()).add(family.name)
    papers = [f for f in files if f.path.rsplit("/", 1)[-1] in ("README.md", "GENERATION.md", "PROMPTS.md")]
    paper_texts = dict(zip((p.path for p in papers), texts([f.blob for f in papers]), strict=True))
    paper_commands: dict[str, list[str]] = {}
    for path, text in paper_texts.items():
        commands = paper_commands.setdefault(name_unit(path), [])
        commands.extend(c for c in dict.fromkeys(RECIPE.findall(text)) if c not in commands)
    own: dict[str, list[str]] = {}
    for f in files:
        own.setdefault(name_unit(f.path), []).append(f.path)
    recipes: dict[str, str] = {}
    for unit, paths in own.items():
        scripts_there = sorted({p[len(unit) + 1 :] for p in paths if suffix(p) in SCRIPT_SUFFIXES and p != unit})
        said = []
        if unit in families:
            said.append("tools/render-models.sh " + " ".join(sorted(families[unit])))
        elif scripts_there:
            more = f" and {len(scripts_there) - 3} more" if len(scripts_there) > 3 else ""
            said.append(", ".join(scripts_there[:3]) + more)
        if paper_commands.get(unit):
            said.append("README: " + ", ".join(paper_commands[unit][:3]))
        if not said and unit in told:
            said.append("the command in " + sorted(told[unit])[0].rsplit("/", 1)[-1])
        if said:
            recipes[unit] = "; ".join(said)

    said_how = set(recipes)
    verdicts = {f.path: judge(f.path, f.size, named, script_names, said_how) for f in files}

    going = {table_row(f.path) for f in files if verdicts[f.path].goes}
    footprints = [
        path
        for path, text in paper_texts.items()
        if path.endswith("README.md")
        and table_row(path) in going
        and any(stated_count(line) is not None for line in text.splitlines())
    ]
    return Survey(
        ref,
        files,
        verdicts,
        named,
        linked,
        recipes,
        last_commits(ref),
        heads,
        footprints,
        sum(size for size, _ in everything.values()),
        len(everything),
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
    out = [
        "# The evidence that can be made again: the table",
        "",
        f"Read from commit {found.ref}, which holds every file named here; written by "
        "`uv run python tools/evidence_deletion.py`. Nothing is deleted by this table. A folder's "
        "commit is the newest one that changed it, and `git show <commit>:docs/evidence/<folder>/<file>` "
        "gives a file back. MB is 1024 by 1024 bytes of the files as they are.",
        "",
    ]
    if found.heads:
        heads = ", ".join(f"#{n} at {head}" for n, head in sorted(found.heads.items()))
        out += [f"Open pull requests searched: {heads}.", ""]

    out += [
        "## From the player, kept",
        "",
        "Everything here stays, whatever else is true of it.",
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
        "| folder | MB | goes: MB, and files by kind | stays: files by why | made again by | commit |",
        "|---|---:|---:|---|---|---|",
    ]
    for row in sorted(going_rows):
        held = rows[row]
        gone = [f for f in held if verdicts[f.path].goes]
        gone_size, gone_count = total(gone)
        recipe = recipe_words(found, gone)
        out.append(
            f"| {cell(row)} | {mb(total(held)[0])} | {mb(gone_size)}: {kinds_of_file(gone)} | "
            f"{stays_words(held, verdicts)} | {cell(recipe)} | {found.commits.get(row, found.ref)} |"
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
        keepers = list(dict.fromkeys(k for f in held for k in found.named.get(name_unit(f.path), [])))
        note = ""
        if keepers:
            more = f" and {len(keepers) - 1} more" if len(keepers) > 1 else ""
            note = keepers[0] + more + ". "
        if doubts:
            note += "Doubt: " + " ".join(doubts)
        out.append(f"| {cell(row)} | {mb(size)} | {count} | {stays_words(held, verdicts)} | {cell(note.strip())} |")

    lent: dict[str, list[File]] = {}
    for f in files:
        keepers = found.named.get(name_unit(f.path), [])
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
            out.append(f"| {cell(unit)} | {mb(total(held)[0])} | {cell(found.named[unit][0])} |")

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
    gone_size, gone_count = total(going)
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


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Says which evidence under docs/evidence/ can be made again and so deleted. Deletes nothing.",
        epilog="example: uv run python tools/evidence_deletion.py --out table.md",
        allow_abbrev=False,
    )
    parser.add_argument("--ref", default="HEAD", help="the commit to read (default: HEAD)")
    parser.add_argument("--out", type=Path, help="write the table here (default: standard output)")
    parser.add_argument("--list", type=Path, help="write a line for every file here")
    parser.add_argument(
        "--no-prs",
        action="store_true",
        help="do not search the open pull requests (which needs `gh` and the network)",
    )
    options = parser.parse_args(argv)
    found = survey(options.ref, {} if options.no_prs else open_pull_requests())
    table = render(found)
    if options.out is None:
        sys.stdout.write(table)
    else:
        options.out.write_text(table)
    if options.list is not None:
        options.list.write_text(listing(found))
    return 0


if __name__ == "__main__":
    sys.exit(main())
