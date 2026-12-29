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


class Counted(unittest.TestCase):
    """Which page has the visit counter, on the shell's real `index.html`."""

    def page(self, channel: str | None, taken_over: bool) -> str:
        with tempfile.TemporaryDirectory() as folder:
            index = Path(folder) / "index.html"
            index.write_text(INDEX.read_text())
            page_files.count_the_visits(index, channel, taken_over)
            return index.read_text()

    def test_the_release_counts_from_the_switch_on(self) -> None:
        page = self.page("release", True)
        for said in (
            "https://nappy.goatcounter.com/count",
            "https://gc.zgo.at/count.js",
            "return location.host + location.pathname",
            "if (!/[?&]debug=1(&|$)/.test(location.search))",
        ):
            self.assertEqual(page.count(said), 1, said)
        self.assertLess(page.index("count.js'"), page.index("</head>"))

    def test_no_other_page_has_anything_of_the_counter_to_load(self) -> None:
        for channel, taken_over in (("release", False), ("rc", True), (None, True), ("next", True), ("rc", False)):
            page = self.page(channel, taken_over)
            self.assertNotIn("gc.zgo.at", page, f"{channel} {taken_over}")
            self.assertNotIn("goatcounter.com", page, f"{channel} {taken_over}")
            self.assertNotIn(page_files.COUNTED, page)

    @unittest.skipUnless((TOOLS.parent / "export_presets.cfg").is_file(), "the old game's page is gone")
    def test_the_script_is_the_old_pages_own(self) -> None:
        self.assertIn(page_files.COUNTER, (TOOLS.parent / "export_presets.cfg").read_text())

    def test_what_the_switch_says_is_read_from_the_programs_source(self) -> None:
        line = "pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = "
        self.assertTrue(page_files.has_taken_over(f"//! A part.\n{line}true;\n"))
        self.assertFalse(page_files.has_taken_over(f"{line}false;\n"))
        for source in ("", f"// {line}true;\n", f"{line}true;\n{line}false;\n"):
            with self.assertRaises(ValueError):
                page_files.has_taken_over(source)
        # The source there is says it in the form that is read.
        page_files.has_taken_over(page_files.SWITCH.read_text())


class Head(unittest.TestCase):
    """What the page says of itself to a search, a pasted link and a browser's tab."""

    def test_the_card_and_the_address_are_whole_and_the_icon_lies_beside_the_page(self) -> None:
        page = INDEX.read_text()
        said = dict(re.findall(r'<meta (?:property|name)="((?:og|twitter):[a-z:_]+)" content="([^"]*)">', page))
        self.assertEqual(said["og:image"], "https://nappy.josuakrause.com/social-card.png")
        self.assertEqual(said["twitter:image"], said["og:image"])
        self.assertEqual(said["og:url"], "https://nappy.josuakrause.com/")
        self.assertEqual(said["twitter:card"], "summary_large_image")
        self.assertIn('<link rel="icon" type="image/png" href="icon.png">', page)
        self.assertIn('<link rel="apple-touch-icon" href="icon.png">', page)
        self.assertIn(f'<meta name="description" content="{said["og:description"]}">', page)
        # The root's page is given the forward to /rc/ at the top of its one head (tools/assemble-site.py).
        self.assertEqual(len(re.findall(r"<head(\s[^>]*)?>", page)), 1)

    @unittest.skipUnless((TOOLS.parent / "export_presets.cfg").is_file(), "the old game's page is gone")
    def test_what_a_search_and_a_pasted_link_read_is_the_old_pages_own(self) -> None:
        presets = (TOOLS.parent / "export_presets.cfg").read_text()
        old = dict(re.findall(r"<meta (?:name|property)='([^']+)' content='([^']*)'>", presets))
        new = dict(re.findall(r'<meta (?:name|property)="([^"]+)" content="([^"]*)">', INDEX.read_text()))
        del new["viewport"]
        self.assertIn("description", old)
        self.assertEqual(new, old)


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
            icon = next(into.glob("icon.*.png"))
            page = (into / "index.html").read_text()
            icons = re.findall(r'<link rel="(icon|apple-touch-icon)"[^>]* href="([^"]+)">', page)
            self.assertEqual(icons, [("icon", icon.name), ("apple-touch-icon", icon.name)])
            self.assertNotIn(page_files.COUNTED, (into / "index.html").read_text())
            beside = next(into.glob("letters-license.*.txt"))
            self.assertEqual(beside.read_text(), (fonts / "OFL.txt").read_text())

    def test_a_sheet_of_letters_the_program_does_not_carry_the_table_of_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            answer, _ = self.lay(folder, "letters 1\n")
            self.assertEqual(answer, 1)


if __name__ == "__main__":
    unittest.main()
