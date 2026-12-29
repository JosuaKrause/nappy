#!/usr/bin/env python3
"""Lists candidates for code nothing reaches among the tools. It lists; it never deletes.

The game's own code needs no such look: the compiler names what a crate does not use, and tools/game.sh check what only
tests name (tools/lib_game_members.py). What is looked at here is tools/, in two sections (--section names one):

- files: a file under tools/ that no other file names, by its file name, its path or its folder; read across tools/,
  scene-recipes/, assets/, art/, the root's Markdown, pyproject.toml, docs/*.md, .github/ and .claude/.
- tools: a Python or shell definition under tools/ named once in tools/, .github/, .claude/,
  CLAUDE.md and pyproject.toml, and a Python definition only the test_*.py files use.

Every row says where it was looked for. A name in a comment is not a use, a name in a string is, and a name two
files share is one word: a candidate is a place to look with rg, not a verdict.

  tools/dead_code.py
  tools/dead_code.py --section tools
  tools/dead_code.py --root /path/to/another/checkout
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import Counter
from collections.abc import Iterator, Sequence
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SECTIONS = ("files", "tools")
FILE_FOLDERS = ("tools", "scene-recipes", "assets", "art")
FILE_EXTENSIONS = (".json", ".py", ".sh", ".mjs", ".rs", ".cfg", ".txt", ".yml", ".toml", ".md")
TOOL_EXTENSIONS = (".py", ".sh", ".txt", ".json", ".md", ".yml")
SKIPPED_FOLDERS = frozenset({".venv", "__pycache__", "node_modules", "target"})
MAX_BYTES = 3_000_000
LOOKED_FILES = "tools scene-recipes assets art docs/*.md .github .claude CLAUDE.md README.md pyproject.toml"
LOOKED_TOOLS = "tools .github .claude CLAUDE.md pyproject.toml"

WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
PYTHON_DEFINITION = re.compile(r"^\s*(?:async\s+)?(?:def|class)\s+(\w+)|^([A-Z][A-Z0-9_]+)\s*(?::[^=]+)?=", re.M)
SHELL_DEFINITION = re.compile(r"^(\w+)\(\)\s*\{", re.M)
SKIPPED_TOOL_NAMES = frozenset({"main", "setUp", "tearDown", "setUpClass", "tearDownClass"})


@dataclass(frozen=True)
class Candidate:
    """One place to look: where it is defined, what it is, and where it was looked for."""

    section: str
    path: str
    line: int
    kind: str
    name: str
    note: str
    looked: str

    def render(self) -> str:
        where = f"{self.path}:{self.line}" if self.line else self.path
        return f"{where}\t{self.kind} {self.name}\t{self.note}\t(looked: {self.looked})"


def blank_comments(text: str) -> str:
    """The text with each line's trailing '#' comment removed; strings are kept, so a name in one is a use."""
    return "\n".join(_blank_line(line) for line in text.split("\n"))


def _blank_line(line: str) -> str:
    out: list[str] = []
    quote: str | None = None
    index = 0
    while index < len(line):
        char = line[index]
        if quote:
            out.append(char)
            if char == "\\" and index + 1 < len(line):
                out.append(line[index + 1])
                index += 1
            elif char == quote:
                quote = None
        elif char in "\"'":
            quote = char
            out.append(char)
        elif char == "#":
            break
        else:
            out.append(char)
        index += 1
    return "".join(out)


def is_code(path: str) -> bool:
    return path.endswith((".py", ".sh"))


class Corpus:
    """The text files of a checkout, by relative path, comments of code files blanked."""

    def __init__(
        self, root: Path, folders: Sequence[str], extensions: Sequence[str], extra: Sequence[str] = ()
    ) -> None:
        self.root = root
        self.text: dict[str, str] = {}
        for folder in folders:
            for path in sorted((root / folder).rglob("*")) if (root / folder).is_dir() else []:
                relative = path.relative_to(root)
                if SKIPPED_FOLDERS & set(relative.parts) or not path.is_file():
                    continue
                if path.name.endswith(tuple(extensions)):
                    self.add(relative.as_posix())
        for name in extra:
            if (root / name).is_file():
                self.add(name)
        self.words = {path: Counter(WORD.findall(text)) for path, text in self.text.items()}

    def add(self, relative: str) -> None:
        path = self.root / relative
        try:
            if path.stat().st_size > MAX_BYTES:
                return
            text = path.read_text(encoding="utf-8")
        except OSError, UnicodeDecodeError:
            return
        self.text[relative] = blank_comments(text) if is_code(relative) else text

    def count(self, name: str, where: Sequence[str] | None = None) -> int:
        return sum(c[name] for p, c in self.words.items() if where is None or p.startswith(tuple(where)))


def file_candidates(root: Path) -> list[Candidate]:
    extra = ["pyproject.toml", "CLAUDE.md", "README.md"]
    corpus = Corpus(root, FILE_FOLDERS, FILE_EXTENSIONS, extra)
    for folder in (".github", ".claude"):
        for path in sorted((root / folder).rglob("*")) if (root / folder).is_dir() else []:
            if path.is_file() and not SKIPPED_FOLDERS & set(path.parts):
                corpus.add(path.relative_to(root).as_posix())
    for path in sorted((root / "docs").glob("*.md")):
        corpus.add(path.relative_to(root).as_posix())
    big = "\n".join(corpus.text.values())
    found: list[Candidate] = []
    for relative in sorted(corpus.text):
        # A Rust file is found by cargo or named by its module, and the compiler says which is not.
        if not relative.startswith("tools/") or relative.endswith(".rs"):
            continue
        base = relative.rsplit("/", 1)[-1]
        own = corpus.text[relative]
        if big.count(base) - own.count(base) > 0 or big.count(relative) - own.count(relative) > 0:
            continue
        if folder_named(corpus, relative):
            continue
        found.append(Candidate("files", relative, 0, "file", base, "named by no other file", LOOKED_FILES))
    return found


def folder_named(corpus: Corpus, relative: str) -> bool:
    """Whether another file names the file's folder, whole, as a path or a quoted name (a test reading the folder)."""
    folder = relative.rsplit("/", 1)[0]
    leaf = folder.rsplit("/", 1)[-1]
    distinctive = "_" in leaf or "-" in leaf  # a plain word such as "dev" would name every folder of that name
    names = re.escape(folder) + (rf"|[\"']{re.escape(leaf)}" if distinctive else "")
    whole = re.compile(rf"(?:{names})/?(?=[\"'\s)`,]|$)")
    return any(whole.search(text) for path, text in corpus.text.items() if path != relative)


def tool_corpus(root: Path) -> Corpus:
    corpus = Corpus(root, ("tools",), TOOL_EXTENSIONS, ("CLAUDE.md", "pyproject.toml"))
    for folder in (".github", ".claude/hooks", ".claude/skills"):
        for path in sorted((root / folder).rglob("*")) if (root / folder).is_dir() else []:
            if path.is_file() and not SKIPPED_FOLDERS & set(path.parts):
                corpus.add(path.relative_to(root).as_posix())
    return corpus


def tool_definitions(path: str, text: str) -> Iterator[tuple[int, str]]:
    if path.endswith(".py"):
        pattern = PYTHON_DEFINITION
    elif path.endswith(".sh"):
        pattern = SHELL_DEFINITION
    else:
        return
    for match in pattern.finditer(text):
        name = next((g for g in match.groups() if g), "")
        if name and not (name.startswith(("test_", "__")) or name in SKIPPED_TOOL_NAMES):
            yield text.count("\n", 0, match.start()) + 1 + (1 if text[match.start()] == "\n" else 0), name


def is_test(path: str) -> bool:
    return path.rsplit("/", 1)[-1].startswith("test_")


def tool_candidates(root: Path) -> list[Candidate]:
    corpus = tool_corpus(root)
    defined: Counter[tuple[str, str]] = Counter()
    sites: list[tuple[str, int, str]] = []
    for path, text in corpus.text.items():
        if not path.startswith("tools/"):
            continue
        for line, name in tool_definitions(path, text):
            defined[(path, name)] += 1
            sites.append((path, line, name))
    found: list[Candidate] = []
    seen: set[tuple[str, str]] = set()
    for path, line, name in sites:
        if is_test(path) or (path, name) in seen:
            continue
        seen.add((path, name))
        definitions_here = sum(n for (p, nm), n in defined.items() if nm == name and is_test(p) == is_test(path))
        elsewhere_tests = sum(n for (p, nm), n in defined.items() if nm == name and is_test(p))
        outside_tests = sum(c[name] for p, c in corpus.words.items() if not is_test(p)) - definitions_here
        in_tests = sum(c[name] for p, c in corpus.words.items() if is_test(p)) - elsewhere_tests
        kind = "def" if path.endswith(".py") else "function"
        if outside_tests > 0:
            continue
        if in_tests > 0 and path.endswith(".py"):
            found.append(
                Candidate("tools", path, line, kind, name, f"used only by tests ({in_tests} words)", LOOKED_TOOLS)
            )
        elif in_tests == 0:
            found.append(Candidate("tools", path, line, kind, name, "no use anywhere", LOOKED_TOOLS))
    return found


FINDERS = {"files": file_candidates, "tools": tool_candidates}


def parse(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/dead_code.py",
        description="Lists candidates for code nothing reaches in tools/. It lists and never deletes.",
        epilog=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    parser.add_argument("--section", action="append", choices=SECTIONS, help="a section to run (default: all)")
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to survey (default: this one)")
    return parser.parse_args(argv)


def main(argv: Sequence[str]) -> int:
    args = parse(argv)
    root = args.root.resolve()
    if not (root / "tools").is_dir():
        print(f"{root} has no tools/ folder", file=sys.stderr)
        return 2
    chosen = [s for s in SECTIONS if not args.section or s in args.section]
    for section in chosen:
        found = sorted(FINDERS[section](root), key=lambda c: (c.path, c.line, c.name))
        print(f"== {section}: {len(found)} candidates")
        for candidate in found:
            print(candidate.render())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
