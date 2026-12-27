#!/usr/bin/env python3
"""How `tools/page-files.py` names what the new game's page fetches, on the shell's real `index.html` and made-up files.

Two versions in one browser never mix because a file that changed has another name, and `index.html`
alone keeps its own.
"""

from __future__ import annotations

import importlib.util
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
INDEX = TOOLS.parent / "game" / "crates" / "shell" / "page" / "index.html"

spec = importlib.util.spec_from_file_location("page_files", TOOLS / "page-files.py")
assert spec and spec.loader
page_files = importlib.util.module_from_spec(spec)
# Its workers find it by this name.
sys.modules["page_files"] = page_files
spec.loader.exec_module(page_files)

FILES = {"page.js": "a program", "page_bg.wasm": "its code", "pictures.txt": "a table", "sheets/ui.webp": "a sheet"}


class Names(unittest.TestCase):
    def lay(self, files: dict[str, str], index: str | None = None) -> tuple[set[str], str, dict[str, str]]:
        """The files there are in the end, the page, and what it says of the names."""
        with tempfile.TemporaryDirectory() as folder:
            into = Path(folder)
            (into / "sheets").mkdir()
            for name, text in files.items():
                (into / name).write_text(text)
            (into / "index.html").write_text(index or INDEX.read_text())
            page_files.ask_ahead(into / "index.html")
            page_files.tell_the_names(into / "index.html", page_files.name_by_content(into))
            page = (into / "index.html").read_text()
            there = {path.relative_to(into).as_posix() for path in into.rglob("*") if path.is_file()}
        told = re.findall(r'<script type="application/json" id="names">(.*?)</script>', page)
        self.assertEqual(len(told), 1)
        return there, page, json.loads(told[0])

    def test_every_file_but_the_page_lies_under_the_name_the_page_says(self) -> None:
        there, _, told = self.lay(FILES)
        self.assertEqual({told[name] for name in FILES} | {"index.html"}, there)
        self.assertFalse(there & set(FILES), "nothing lies under its plain name any more")

    def test_what_the_page_asks_for_ahead_is_asked_for_by_those_names(self) -> None:
        _, page, told = self.lay(FILES)
        asked = set(re.findall(r'<link rel="\w+" href="([^"]+)"', page))
        self.assertEqual(asked, {told["page.js"], told["page_bg.wasm"], told["pictures.txt"]})

    def test_a_file_that_changed_has_another_name_and_the_others_keep_theirs(self) -> None:
        _, _, before = self.lay(FILES)
        _, _, after = self.lay({**FILES, "sheets/ui.webp": "another sheet"})
        self.assertEqual({name for name in before if before[name] != after[name]}, {"sheets/ui.webp"})

    def test_a_page_that_changed_alone_is_another_version(self) -> None:
        _, _, before = self.lay(FILES)
        _, _, after = self.lay(FILES, INDEX.read_text().replace("Loading the game", "Loading"))
        self.assertEqual({name for name in before if before[name] != after[name]}, {"index.html"})


if __name__ == "__main__":
    unittest.main()
