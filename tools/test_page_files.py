#!/usr/bin/env python3
"""How `tools/page-files.py` names what the new game's page fetches, on the shell's real `index.html` and made-up files.

Two versions in one browser never mix because a file that changed has another name, and `index.html`
alone keeps its own.
"""

from __future__ import annotations

import importlib.util
import json
import re
import shutil
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest import mock

from PIL import Image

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


class Laid(unittest.TestCase):
    """What the tool puts beside the program, from a made-up bake of one sheet and the sheet of letters."""

    def lay(self, folder: str, table_of_the_letters: str) -> tuple[int, Path]:
        root = Path(folder)
        baked, into = root / "baked", root / "into"
        baked.mkdir()
        into.mkdir()
        # Two pictures that differ, since a sheet is packed under the checksum of what is in it.
        for name, wide in (("ui", 2), ("letters", 3)):
            Image.new("RGBA", (wide, 2)).save(baked / f"{name}.png")
        (baked / "letters.txt").write_text(table_of_the_letters)
        (baked / "regions.json").write_text('{"pages": ["ui"]}')
        (baked / "pictures.txt").write_text("a table\n")
        (root / "sizes.json").write_text('{"pictures": {}}')
        shutil.copyfile(INDEX, into / "index.html")
        made_up = mock.patch.multiple(
            page_files,
            BAKED=baked,
            PACKED=root / "packed",
            SIZES=root / "sizes.json",
            # A thread sees what is made up here, as a process of its own would not.
            ProcessPoolExecutor=ThreadPoolExecutor,
        )
        with made_up, mock.patch.object(sys, "argv", ["page-files.py", "--into", str(into)]):
            return page_files.main(), into

    def test_the_letters_lie_beside_the_sheets_with_the_license_of_their_font(self) -> None:
        fonts = TOOLS.parent / "game" / "fonts" / "open-sans"
        carried = TOOLS.parent / "game" / "crates" / "text-and-menus" / "src" / "letter_sheet" / "letters.txt"
        with tempfile.TemporaryDirectory() as folder:
            answer, into = self.lay(folder, carried.read_text())
            self.assertEqual(answer, 0)
            sheets = sorted(path.name.split(".")[0] for path in (into / "sheets").iterdir())
            self.assertEqual(sheets, ["letters", "ui"])
            beside = next(into.glob("letters-license.*.txt"))
            self.assertEqual(beside.read_text(), (fonts / "OFL.txt").read_text())

    def test_a_sheet_of_letters_the_program_does_not_carry_the_table_of_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            answer, _ = self.lay(folder, "letters 1\n")
            self.assertEqual(answer, 1)


if __name__ == "__main__":
    unittest.main()
