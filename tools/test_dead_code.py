#!/usr/bin/env python3
"""Unit tests for `tools/dead_code.py`, against a small checkout written here."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import dead_code

TOOL = """def used() -> None:
    pass


def lonely_tool() -> None:
    pass


used()
"""


def write(root: Path, files: dict[str, str]) -> None:
    for name, text in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


class DeadCodeTests(unittest.TestCase):
    def survey(self, section: str) -> set[tuple[str, str]]:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            write(
                root,
                {
                    "tools/helper.py": TOOL,
                    "tools/orphan.txt": "x\n",
                    "pyproject.toml": "# tools/helper.py\n",
                },
            )
            found = dead_code.FINDERS[section](root)
        return {(c.kind, c.name) for c in found}

    def test_a_file_no_other_file_names_is_listed(self) -> None:
        found = {name for _, name in self.survey("files")}
        self.assertIn("orphan.txt", found)
        self.assertNotIn("helper.py", found)

    def test_a_tool_definition_used_nowhere_is_listed(self) -> None:
        found = self.survey("tools")
        self.assertIn(("def", "lonely_tool"), found)
        self.assertNotIn(("def", "used"), found)

    def test_a_comment_is_not_a_use(self) -> None:
        self.assertEqual(dead_code.blank_comments('x = "# kept"  # gone'), 'x = "# kept"  ')


def candidates(files: dict[str, str], section: str) -> list[dead_code.Candidate]:
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        write(root, files)
        return dead_code.FINDERS[section](root)


class BranchTests(unittest.TestCase):
    def test_a_file_named_through_its_folder_by_a_test_is_named(self) -> None:
        files = {
            "tools/test_thing.py": 'RECORDINGS = TOOLS / "thing_recordings"\n',
            "tools/thing_recordings/ok-0.txt": "x\n",
            "tools/lonely_recordings/ok-0.txt": "x\n",
        }
        names = {c.path for c in candidates(files, "files")}
        self.assertIn("tools/lonely_recordings/ok-0.txt", names)
        self.assertNotIn("tools/thing_recordings/ok-0.txt", names)

    def test_a_tool_definition_only_a_test_uses_is_listed_with_its_test_uses(self) -> None:
        files = {
            "tools/helper.py": "def only_tested() -> None:\n    pass\n",
            "tools/test_helper.py": "import helper\nhelper.only_tested()\n",
        }
        found = candidates(files, "tools")
        self.assertEqual([(c.name, c.note) for c in found], [("only_tested", "used only by tests (1 words)")])

    def test_a_root_with_no_tools_is_refused_with_2(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            self.assertEqual(dead_code.main(["--root", temporary]), 2)

    def test_an_abbreviated_flag_is_refused(self) -> None:
        with self.assertRaises(SystemExit) as raised:
            dead_code.parse(["--sec", "files"])
        self.assertEqual(raised.exception.code, 2)


if __name__ == "__main__":
    unittest.main()
