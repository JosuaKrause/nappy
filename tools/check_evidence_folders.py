#!/usr/bin/env python3
"""Fails an evidence folder that has no README or manifest, a README whose footprint line states a
number of files that is not the folder's, and a recent README that names no commit in full.

`docs/evidence/` holds one folder per piece of evidence, directly under it (`archive/` and the loose
files at its top are not folders of this kind). Two things about a folder are checkable without
reading the evidence:

- **a README or manifest**: a folder named for a day on or after RULE_DATE, the day the rule that a
  new evidence folder carries one landed (session-captures, "Where new evidence goes"), holds a
  `README.md`, a `GENERATION.md` or a `manifest.md`, `manifest.json` or `manifest.txt` at its top. A folder
  with no date in its name cannot be dated and is not judged.
- **its footprint**: a line of `README.md` that says "footprint" and then "N files" (a digit or a
  number word) states the folder's file count, which is the number of files under the folder, or
  that number less the README. A count after "about", "roughly", "around", "nearly", "almost",
  "some", "over" or "under" is an estimate and is not read; a count for a part of the folder ("of
  its 40 files, 12 are kept") is not on a footprint line and is not read.

A third check is about the README of a folder dated COMMIT_RULE_DATE or later, and reads no evidence:

- **its commit**: the README (or GENERATION.md or a manifest) says where the pictures and numbers came
  from, and "where" names the commit in full, 40 hex digits, with `refs/pull/N/head` beside it for a
  pull request's head (the player's answer: the README explains where, why and how the evidence came
  to be, inbox #2138 in amber-lynx). The check reads the commit and nothing else. That a README says
  *why* and *how* is not a thing a pattern can tell, since READMEs here have no fixed headings, so
  session-captures states it and the review reads it. A folder whose README names no 40-hex commit
  fails, and so does a README that names a short hash (seven to thirty-nine hex digits that mix digits
  with the letters a to f and stand alone, not in a path, a file name or a longer word), since a short
  hash can stop being unique and cannot be fetched by a ref. Reachability is not checked: the revision
  is on a branch that was squash-merged and deleted as often as not, so whether it is fetchable depends
  on the clone that asks, and the check must pass the same locally and in CI.

A fourth check is about the evidence added from SIZE_RULE_DATE on, and has no exemption list:

- **its size**: a file is at most MAX_FILE_BYTES (a million bytes) *as stored*, so a `.gz` counts at
  its compressed size, and a folder has no cap. The player asked for small evidence, a `.gz` as an
  option, and only what is relevant to the item kept, and said the files already in the repository
  are left as they are, since a rewritten file is a new blob beside the old one in history and even
  zipping them would use more space (inbox #2137 in azure-kestrel). The million bytes and the absence
  of a folder cap are the orchestrating session's choices (golden-owl-olive-bison). What is judged: every
  file in a folder directly under `docs/evidence/` whose name is dated SIZE_RULE_DATE or later, and, in a
  pull request, every file the branch added or changed (a rewritten old file is a new blob, so it is
  held to the cap). `archive/`, the loose files and the folders dated before are not swept.

What can be sized depends on the clone. A file on the disk, or in the index of a clone that holds its
blob, is sized from there. CI's `gates` job is a blobless sparse clone that must not download the
evidence (decision M201), so it sizes the files a pull request changed (`--base`, whose blobs are
fetched) and, on a push to `main`, the swept files from GitHub's tree of the pushed commit
(`--github`), which lists each blob's size and downloads none. A base or a tree that cannot be read
is a failure.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
EVIDENCE = "docs/evidence"
RULE_DATE = "2026-10-03"
MAX_FILE_BYTES = 1_000_000
SIZE_RULE_DATE = "2026-12-12"  # the day the size cap landed; older evidence is not swept
COMMIT_RULE_DATE = "2026-12-12"  # the day the full-commit rule landed; older folders are not read for it
FULL_HASH = re.compile(r"(?<!\w)[0-9a-f]{40}(?!\w)")
# a run of 7 to 39 hex digits with a digit and a letter in it, standing alone: not in a path, a file name, a number
# or a word (a 64-digit digest is one run too long to match)
SHORT_HASH = re.compile(r"(?<![\w./-])(?=[0-9a-f]*\d)(?=[0-9a-f]*[a-f])[0-9a-f]{7,39}(?!\w|[./-]\w)")
HEX_RUN = "[0-9a-f]{7,}"
ACCEPTED = re.compile(r"^(README\.md|GENERATION\.md|manifest\.(md|json|txt))$", re.IGNORECASE)
DATE = re.compile(r"(\d{4}-\d{2}-\d{2})")
NUMBERS = {
    "one": 1,
    "two": 2,
    "three": 3,
    "four": 4,
    "five": 5,
    "six": 6,
    "seven": 7,
    "eight": 8,
    "nine": 9,
    "ten": 10,
    "eleven": 11,
    "twelve": 12,
    "thirteen": 13,
    "fourteen": 14,
    "fifteen": 15,
    "sixteen": 16,
    "seventeen": 17,
    "eighteen": 18,
    "nineteen": 19,
    "twenty": 20,
}
FILES = re.compile(r"\b(\d[\d,]*|" + "|".join(NUMBERS) + r")\s+files\b", re.IGNORECASE)
ESTIMATE = re.compile(r"(?:about|roughly|around|nearly|almost|some|over|under|~)\s*$", re.IGNORECASE)


def tracked_files(root: Path) -> list[str]:
    """Every file under docs/evidence/ of the checkout: in the index, or untracked and not ignored."""
    found: set[str] = set()
    for flags in (["--cached"], ["--others", "--exclude-standard"]):
        try:
            listed = subprocess.run(
                ["git", "-C", str(root), "ls-files", *flags, "--", EVIDENCE],
                capture_output=True,
                text=True,
                check=False,
            )
        except OSError:
            return sorted(p.relative_to(root).as_posix() for p in (root / EVIDENCE).rglob("*") if p.is_file())
        if listed.returncode != 0:
            return sorted(p.relative_to(root).as_posix() for p in (root / EVIDENCE).rglob("*") if p.is_file())
        found |= {line for line in listed.stdout.splitlines() if line}
    return sorted(found)


def index_blobs(root: Path) -> dict[str, str]:
    """The object of each file under docs/evidence/ in the index, by path (stage 0)."""
    try:
        listed = subprocess.run(
            ["git", "-C", str(root), "ls-files", "--cached", "-s", "--", EVIDENCE],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return {}
    blobs: dict[str, str] = {}
    for line in listed.stdout.splitlines():
        meta, _, rel = line.partition("\t")
        fields = meta.split()
        if len(fields) == 3 and fields[2] == "0":
            blobs[rel] = fields[1]
    return blobs


def object_sizes(root: Path, shas: list[str], fetch: bool) -> dict[str, int]:
    """The size of each object in `shas` the repository holds; `fetch` lets a partial clone fetch the rest."""
    if not shas:
        return {}
    env = dict(os.environ)
    if not fetch:
        env["GIT_NO_LAZY_FETCH"] = "1"
    try:
        asked = subprocess.run(
            ["git", "-C", str(root), "cat-file", "--batch-check=%(objectname) %(objectsize)"],
            input="\n".join(shas) + "\n",
            capture_output=True,
            text=True,
            check=False,
            env=env,
        )
    except OSError:
        return {}
    sizes: dict[str, int] = {}
    for line in asked.stdout.splitlines():
        sha, _, size = line.partition(" ")
        if size.isdigit():
            sizes[sha] = int(size)
    return sizes


def changed_since(root: Path, base: str) -> set[str] | None:
    """The files under docs/evidence/ that HEAD added or changed since `base` and whose blob `base` does not hold.

    A move, a copy or a change of mode alone writes no new blob, so the file is not listed: only a blob that
    is new beside the old ones in history counts as evidence added. None when it cannot be told.
    """
    try:
        diffed = subprocess.run(
            [
                "git",
                "-C",
                str(root),
                "diff",
                "--raw",
                "--no-abbrev",
                "--diff-filter=ACMRT",
                f"{base}...HEAD",
                "--",
                EVIDENCE,
            ],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return None
    if diffed.returncode != 0:
        return None
    candidates: dict[str, str] = {}
    for line in diffed.stdout.splitlines():
        meta, _, paths = line.partition("\t")
        fields = meta.lstrip(":").split()
        if len(fields) < 5 or not paths:
            continue
        old_sha, new_sha = fields[2], fields[3]
        if new_sha != old_sha:
            candidates[paths.split("\t")[-1]] = new_sha
    if not candidates:
        return set()
    try:
        listed = subprocess.run(
            ["git", "-C", str(root), "ls-tree", "-r", base, "--", EVIDENCE],
            capture_output=True,
            text=True,
            check=False,
        )
    except OSError:
        return None
    if listed.returncode != 0:
        return None
    held = {line.partition("\t")[0].split()[2] for line in listed.stdout.splitlines() if line.count(" ") >= 2}
    return {path for path, sha in candidates.items() if sha not in held}


def gh_api(path: str) -> dict[str, Any]:
    """The JSON of one GitHub API read through `gh`, or a RuntimeError saying why there is none."""
    try:
        done = subprocess.run(["gh", "api", path], capture_output=True, text=True, check=False)
    except OSError as error:
        raise RuntimeError(f"gh could not be run: {error}") from error
    if done.returncode != 0:
        raise RuntimeError(f"gh api {path} failed: {done.stderr.strip() or done.stdout.strip()}")
    try:
        body = json.loads(done.stdout)
    except ValueError as error:
        raise RuntimeError(f"gh api {path} did not answer JSON") from error
    if not isinstance(body, dict):
        raise RuntimeError(f"gh api {path} did not answer an object")
    return body


def github_sizes(repo: str, commit: str) -> dict[str, int]:
    """The size of every file under docs/evidence/ in `commit` of `repo` (OWNER/NAME), read from GitHub's tree.

    The tree lists each blob's size, so no blob is downloaded. A tree GitHub cut short (its `truncated`
    flag) is a RuntimeError, not a partial answer: a file past the cut would go unsized.
    """
    node = gh_api(f"repos/{repo}/git/commits/{commit}")["tree"]
    tree = gh_api(f"repos/{repo}/git/trees/{node['sha']}")
    for part in EVIDENCE.split("/"):
        entry = next((e for e in tree.get("tree", []) if e.get("path") == part and e.get("type") == "tree"), None)
        if entry is None:
            raise RuntimeError(f"the tree of {commit} has no {part}/")
        last = part == EVIDENCE.split("/")[-1]
        tree = gh_api(f"repos/{repo}/git/trees/{entry['sha']}" + ("?recursive=1" if last else ""))
    if tree.get("truncated"):
        raise RuntimeError(f"GitHub cut the tree of {EVIDENCE}/ short, so not every file is sized")
    return {f"{EVIDENCE}/{e['path']}": int(e["size"]) for e in tree.get("tree", []) if e.get("type") == "blob"}


def file_sizes(root: Path, files: list[str], fetch: set[str], remote: dict[str, int] | None = None) -> dict[str, int]:
    """The size as stored of each file in `files` whose size can be read: on the disk, else in the index.

    A file whose blob the clone does not hold is left out, unless it is in `fetch`, whose blobs are fetched.
    With `remote` (the sizes GitHub's tree gives) a file off the disk is read from it and the clone's own
    objects are not asked.
    """
    sizes: dict[str, int] = {}
    absent: list[str] = []
    for rel in files:
        path = root / rel
        if path.is_file():
            sizes[rel] = path.stat().st_size
        else:
            absent.append(rel)
    if not absent:
        return sizes
    if remote is not None:
        sizes.update({rel: remote[rel] for rel in absent if rel in remote})
        return sizes
    blobs = index_blobs(root)
    held = object_sizes(root, [blobs[rel] for rel in absent if rel in blobs and rel not in fetch], False)
    wanted = object_sizes(root, [blobs[rel] for rel in absent if rel in blobs and rel in fetch], True)
    for rel in absent:
        sha = blobs.get(rel)
        if sha is None:
            continue
        if rel in fetch and sha in wanted:
            sizes[rel] = wanted[sha]
        elif sha in held:
            sizes[rel] = held[sha]
    return sizes


def footprint_lines(root: Path, readmes: list[str]) -> dict[str, list[tuple[int, str]]]:
    """The lines saying "footprint" of each README (relative to the root), numbered from 1."""
    return matching_lines(root, readmes, "footprint")


def hash_lines(root: Path, files: list[str]) -> dict[str, list[tuple[int, str]]]:
    """The lines holding a run of seven or more hex digits of each file (relative to the root), numbered from 1."""
    return matching_lines(root, files, HEX_RUN)


def matching_lines(root: Path, readmes: list[str], pattern: str) -> dict[str, list[tuple[int, str]]]:
    """The lines matching the extended regex `pattern`, ignoring case, of each file (relative to the root).

    A README on the disk is read from it. The others are those of a sparse checkout, which leaves
    docs/evidence/ out and holds the files as blobs in the index only: one `git grep --cached` asks
    for them all, since a partial clone fetches the blobs a search needs in one batch where a read
    of each README would fetch them one by one.
    """
    found: dict[str, list[tuple[int, str]]] = {}
    absent: list[str] = []
    grep = re.compile(pattern, re.IGNORECASE)
    for rel in readmes:
        path = root / rel
        if path.is_file():
            lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
            found[rel] = [(n, line) for n, line in enumerate(lines, start=1) if grep.search(line)]
        else:
            absent.append(rel)
    if not absent:
        return found
    try:
        searched = subprocess.run(
            ["git", "-C", str(root), "grep", "--cached", "-I", "-n", "-i", "-E", "-e", pattern, "--", *absent],
            capture_output=True,
            text=True,
            errors="replace",
            check=False,
        )
    except OSError:
        return found
    for rel in absent:
        found[rel] = []
    for hit in searched.stdout.splitlines():
        rel, _, rest = hit.partition(":")
        number, _, line = rest.partition(":")
        if rel in found and number.isdigit():
            found[rel].append((int(number), line))
    return found


def folders_of(files: list[str]) -> dict[str, list[str]]:
    """The files of each folder directly under docs/evidence/, but archive/, by the folder's name."""
    folders: dict[str, list[str]] = {}
    for rel in files:
        parts = rel.split("/")
        if len(parts) < 4 or parts[2] == "archive":
            continue
        folders.setdefault(parts[2], []).append(rel)
    return folders


def stated_count(line: str) -> int | None:
    """The number of files a footprint line states, or None when it states none or only an estimate."""
    if "footprint" not in line.lower():
        return None
    match = FILES.search(line)
    if match is None or ESTIMATE.search(line[: match.start()]):
        return None
    word = match.group(1).lower()
    return NUMBERS[word] if word in NUMBERS else int(word.replace(",", ""))


def commit_failures(name: str, top: list[str], hashes: dict[str, list[tuple[int, str]]]) -> list[str]:
    """What the README of the folder `name` (its accepted top-level files, `top`) lacks of a commit named in full.

    A folder with no such file is already a failure of its own and is not reported twice.
    """
    base = f"{EVIDENCE}/{name}/"
    papers = [base + t for t in top if ACCEPTED.match(t)]
    failures: list[str] = []
    full = False
    for rel in papers:
        for number, line in hashes.get(rel, []):
            full = full or FULL_HASH.search(line) is not None
            failures += [
                f"{rel}:{number}: `{short.group(0)}` is a short hash; name the commit in full (40 hex digits)"
                for short in SHORT_HASH.finditer(line)
            ]
    if papers and not full:
        failures.append(
            f"{papers[0]}: names no commit in full (40 hex digits) in a folder dated {COMMIT_RULE_DATE} or later:"
            " say where the evidence came from, the commit and, for a pull request's head, refs/pull/N/head"
        )
    return failures


def check_folder(
    name: str,
    files: list[str],
    footprints: dict[str, list[tuple[int, str]]],
    hashes: dict[str, list[tuple[int, str]]] | None = None,
) -> list[str]:
    """Every failure of the folder `name`, whose files (relative to the root) are `files`."""
    base = f"{EVIDENCE}/{name}/"
    top = [rel[len(base) :] for rel in files if "/" not in rel[len(base) :]]
    dated = DATE.search(name)
    failures: list[str] = []
    if dated and dated.group(1) >= RULE_DATE and not any(ACCEPTED.match(t) for t in top):
        failures.append(
            f"{EVIDENCE}/{name}: no README.md, GENERATION.md or manifest at the top of a folder dated {dated.group(1)}"
        )
    readme = base + "README.md"
    for number, line in footprints.get(readme, []):
        stated = stated_count(line)
        if stated is not None and stated not in (len(files), len(files) - 1):
            failures.append(
                f"{readme}:{number}: the footprint says {stated} files, the folder holds {len(files)}"
                f" ({len(files) - 1} without its README)"
            )
    if dated and dated.group(1) >= COMMIT_RULE_DATE and hashes is not None:
        failures += commit_failures(name, top, hashes)
    return failures


def committed(name: str) -> bool:
    """Whether the folder `name` is dated COMMIT_RULE_DATE or later, so that its README is read for its commit."""
    dated = DATE.search(name)
    return dated is not None and dated.group(1) >= COMMIT_RULE_DATE


def swept(rel: str) -> bool:
    """Whether a file is sized though no pull request changed it: its folder is dated SIZE_RULE_DATE or later."""
    parts = rel.split("/")
    dated = DATE.search(parts[2]) if len(parts) > 3 else None
    return dated is not None and dated.group(1) >= SIZE_RULE_DATE


def check_sizes(root: Path, files: list[str], fetch: set[str], remote: dict[str, int] | None = None) -> list[str]:
    """Every file of `files` that is over MAX_FILE_BYTES as stored, by path.

    With `remote`, a file the checkout lacks that the remote sizes do not list is a failure too.
    """
    failures: list[str] = []
    sized = file_sizes(root, files, fetch, remote)
    if remote is not None:
        failures += [
            f"{rel}: GitHub's tree lists no size for it, so it is not judged" for rel in files if rel not in sized
        ]
    for rel, size in sorted(sized.items()):
        if size > MAX_FILE_BYTES:
            failures.append(
                f"{rel}: {size:,} bytes as stored, over the {MAX_FILE_BYTES:,}-byte cap of a file under {EVIDENCE}/"
                " (gzip text, crop or shrink a picture, or drop a file the README does not rely on)"
            )
    return failures


def check(root: Path, only: list[str] | None = None, base: str | None = None, github: str | None = None) -> list[str]:
    """Every failure in the checkout at `root`, over the folders named in `only` or all of them.

    `base` names the revision the checkout branched from: the blobs of the files changed since it are
    fetched when the clone lacks them, so that their sizes are judged too. `github` (OWNER/NAME@COMMIT)
    sizes every file off the disk from GitHub's tree of that commit instead, the sweep of a push to
    `main`, which downloads no blob.
    """
    every = tracked_files(root)
    fetch: set[str] = set()
    remote: dict[str, int] | None = None
    if github is not None:
        repo, _, commit = github.partition("@")
        if not repo or not commit:
            return [f"{EVIDENCE}: --github takes OWNER/NAME@COMMIT, not {github!r}"]
        try:
            remote = github_sizes(repo, commit)
        except (RuntimeError, KeyError, ValueError) as error:
            return [f"{EVIDENCE}: cannot read the file sizes of {commit} from GitHub: {error}"]
    if base is not None:
        changed = changed_since(root, base)
        if changed is None:
            return [f"{EVIDENCE}: cannot tell what changed since {base}, so the sizes of a new file are not judged"]
        fetch = changed
    folders = folders_of(every)
    names = sorted(folders)
    if only is not None:
        wanted = set(only)
        names = [name for name in names if name in wanted]
    readmes = [f"{EVIDENCE}/{name}/README.md" for name in names if f"{EVIDENCE}/{name}/README.md" in folders[name]]
    footprints = footprint_lines(root, readmes)
    papers = [
        rel
        for name in names
        if committed(name)
        for rel in folders[name]
        if rel.count("/") == 3 and ACCEPTED.match(rel.rsplit("/", 1)[1])
    ]
    hashes = hash_lines(root, papers)
    failures: list[str] = []
    for name in names:
        failures += check_folder(name, folders[name], footprints, hashes)
    wanted_names = set(only) if only is not None else None
    sized = [
        rel
        for rel in every
        if (wanted_names is None or rel.split("/")[2] in wanted_names) and (rel in fetch or swept(rel))
    ]
    return failures + check_sizes(root, sized, fetch, remote)


def folder_name(arg: str) -> str:
    """The evidence folder an argument names: a folder's name, its path, or the path of a file inside it."""
    text = arg.rstrip("/")
    if text.startswith(EVIDENCE + "/"):
        text = text[len(EVIDENCE) + 1 :]
    return text.split("/", 1)[0]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_evidence_folders.py",
        description="Fails an evidence folder directly under docs/evidence/ (not archive/) that is dated on or "
        "after " + RULE_DATE + " and has no README.md, GENERATION.md or manifest, a README footprint line "
        "whose 'N files' is not the folder's file count, a README of a folder dated " + COMMIT_RULE_DATE + " or later "
        "that names no commit in full (40 hex digits) or names a short hash, and any file over "
        + f"{MAX_FILE_BYTES:,}"
        + " bytes as stored in a folder dated "
        + SIZE_RULE_DATE
        + " or later or added or changed since --base. Reads the folders from git, so a sparse "
        "checkout reads the same as a full one; a file whose blob the clone lacks is not sized unless --base "
        "names the files to fetch. Given folders or files in them, reads only those folders.",
        epilog="example: uv run python tools/check_evidence_folders.py --base origin/main "
        "docs/evidence/some-folder-2026-12-01",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    parser.add_argument(
        "--base",
        metavar="REF",
        help="the revision this checkout branched from: also size the files changed since it, fetching their "
        "blobs if the clone lacks them (default: only files the clone holds are sized)",
    )
    parser.add_argument(
        "--github",
        metavar="OWNER/NAME@COMMIT",
        help="size the swept files the checkout lacks from GitHub's tree of that commit, which lists each blob's size "
        "and downloads none: the sweep of a push to main (needs gh and a token; a failure to read it is a failure)",
    )
    parser.add_argument("paths", nargs="*", help="evidence folders (or files in them) to read (default: all)")
    args = parser.parse_args(argv)
    only = [folder_name(arg) for arg in args.paths] if args.paths else None
    failures = check(args.root.resolve(), only, args.base, args.github)
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_evidence_folders.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
