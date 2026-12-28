#!/usr/bin/env python3
"""Tests for tools/lib_game_members.py: a few crates written here, their list, and one case at a time.

Run directly, or through `tools/pycheck.sh`:

    uv run python tools/test_lib_game_members.py
"""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_game_members as tool


class Case(unittest.TestCase):
    """A part `her`, the root `the-game` beside it, and the list."""

    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        for crate in ("her", "the-game", "ports"):
            self.write(f"game/crates/{crate}/Cargo.toml", "")

    def write(self, name: str, text: str) -> None:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def her(self, text: str, name: str = "lib.rs") -> None:
        self.write(f"game/crates/her/src/{name}", text)

    def listed(self, text: str) -> None:
        self.write(tool.LIST, text)

    def assert_fails(self, *words: str) -> None:
        failures = tool.check(self.root)
        self.assertEqual(len(failures), 1, failures)
        for word in words:
            self.assertIn(word, failures[0])


class NamingTests(Case):
    def test_a_pub_item_only_tests_name_is_refused(self) -> None:
        self.her("pub fn only_tested() {}\n#[cfg(test)]\nmod tests;\n")
        self.her("fn a() { only_tested(); }\n", "tests.rs")
        self.write("game/crates/her/tests/walk.rs", "fn a() { only_tested(); }\n")
        self.assert_fails("game/crates/her/src/lib.rs:1", "names the `pub` item only_tested", "[kept]")

    def test_every_kind_of_item_is_asked_about(self) -> None:
        for text in (
            "pub fn it() {}",
            "pub const fn it() {}",
            "pub const it: u8 = 0;",
            "pub static it: u8 = 0;",
            "pub struct it;",
            "pub enum it {}",
            "pub trait it {}",
            "pub type it = u8;",
            "pub struct Held; impl Held { pub fn it(&self) {} }\nfn a() -> Held { Held }",
        ):
            with self.subTest(text=text):
                self.her(text)
                self.assert_fails("item it;")

    def test_what_the_game_names_passes(self) -> None:
        for name, text in (
            ("its own file", "pub fn it() {}\nfn a() { it() }\n"),
            ("handed on as a value", "pub fn it() {}\nfn a(list: &[u8]) { list.map(it) }\n"),
            ("in a format string", 'pub const it: u8 = 0;\nfn a() { format!("{it:>3}"); }\n'),
            ("brought in under another name", "pub fn it() {}\nuse crate::it as other;\n"),
            ("not pub", "pub(crate) fn it() {}\nfn other() {}\n"),
            ("for the tests alone", "#[cfg(test)]\npub fn it() {}\n"),
        ):
            with self.subTest(name=name):
                self.her(text)
                self.assertEqual(tool.check(self.root), [])

    def test_another_crate_and_a_program_built_on_the_crates_name_an_item(self) -> None:
        self.her("pub fn it() {}\n")
        self.write("game/crates/the-game/src/lib.rs", "fn a() { her::it() }\n")
        self.assertEqual(tool.check(self.root), [])
        self.write("game/crates/the-game/src/lib.rs", "")
        program = tool.CALLERS[0]
        self.write(f"{program}/Cargo.toml", "")
        self.write(f"{program}/src/main.rs", "fn main() { her::it() }\n")
        self.assertEqual(tool.check(self.root), [])

    def test_a_definition_a_use_line_and_the_head_of_an_impl_name_nothing(self) -> None:
        self.her(
            "mod other;\npub use other::{\n    Held, other_thing,\n};\npub struct Held<'a>;\n"
            "impl<'a> Default for Held<'a> { fn default() -> Self { Self } }\n"
            "impl Held<'_> { fn other_thing(&self) {} }\n"
        )
        self.her("use super::Held;\n", "other.rs")
        self.assert_fails("item Held;")

    def test_a_word_in_a_comment_or_a_string_names_nothing(self) -> None:
        self.her('pub fn it() {}\n// it()\n/* it */\nfn a() { say("it") }\n')
        self.assert_fails("item it;")

    def test_a_trait_named_by_a_return_is_named(self) -> None:
        self.her("pub trait Held {}\nfn a() -> impl Held { 0 }\nfn b(x: u8, y: impl Held) {}\n")
        self.assertEqual(tool.check(self.root), [])

    def test_a_fake_is_not_asked_about(self) -> None:
        self.write(
            "game/crates/ports/src/lib.rs",
            "pub struct FakeWays;\nimpl Default for FakeWays { fn default() -> Self { Self } }\n"
            "impl FakeWays { pub fn say_at(&self) {} }\n",
        )
        self.assertEqual(tool.check(self.root), [])


class ListTests(Case):
    def setUp(self) -> None:
        super().setUp()
        self.her("pub fn only_tested() {}\npub fn called() {}\nfn a() { called() }\n")

    def test_a_listed_item_passes_in_each_group(self) -> None:
        for text in (
            "# [after the switch] why\nher/lib.rs only_tested\n",
            "# [meeting] why\nher/lib.rs only_tested\n",
            "# [kept] why\nher/lib.rs only_tested  # nothing else tells it\n",
        ):
            with self.subTest(text=text):
                self.listed(text)
                self.assertEqual(tool.check(self.root), [])

    def test_a_line_that_has_outlived_its_item_is_named(self) -> None:
        for group, name in (("after the switch", "called"), ("after the switch", "gone"), ("kept", "gone")):
            with self.subTest(group=group, name=name):
                self.listed(f"# [{group}]\nher/lib.rs only_tested  # r\nher/lib.rs {name}  # r\n")
                self.assert_fails(f"REMOVE her/lib.rs {name}")

    def test_a_line_of_the_meeting_group_may_wait_for_its_item(self) -> None:
        self.listed("# [meeting]\nher/lib.rs only_tested\nher/lib.rs called\nher/lib.rs coming\n")
        self.assertEqual(tool.check(self.root), [])

    def test_a_kept_line_carries_its_reason(self) -> None:
        self.listed("# [kept]\nher/lib.rs only_tested\n")
        self.assert_fails("carries its reason")

    def test_a_list_that_is_not_of_that_form_is_named(self) -> None:
        for text, words in (
            ("her/lib.rs only_tested\n", "under a group's heading"),
            ("# [after the switch]\nher/lib.rs\n", "under a group's heading"),
            ("# [later]\n", "no group is tagged [later]"),
            ("# [meeting]\nher/lib.rs only_tested\nher/lib.rs only_tested\n", "listed twice"),
        ):
            with self.subTest(text=text):
                self.listed(text)
                self.assertTrue(any(words in failure for failure in tool.check(self.root)), tool.check(self.root))

    def test_one_crate_is_asked_about_its_own_items_and_lines(self) -> None:
        self.write("game/crates/the-game/src/lib.rs", "pub fn also_only_tested() {}\n")
        self.listed("# [after the switch]\nthe-game/lib.rs gone\n")
        failures = tool.check(self.root, "her")
        self.assertEqual(len(failures), 1, failures)
        self.assertIn("only_tested", failures[0])


class ShrinkTests(Case):
    LIST = "# [after the switch]\nher/a.rs one\n# [meeting]\nher/a.rs two\n# [kept]\nher/a.rs three  # r\n"

    def test_a_line_added_to_a_group_that_shrinks_is_refused(self) -> None:
        for group in tool.SHRINKS:
            with self.subTest(group=group):
                failures = tool.grown(self.LIST, f"{self.LIST}# [{group}]\nher/a.rs new\n")
                self.assertEqual(len(failures), 1, failures)
                self.assertIn(f"[{group}] only shrinks, and her/a.rs new", failures[0])

    def test_a_kept_line_is_added_and_a_line_moves_with_its_item(self) -> None:
        for head in (
            f"{self.LIST}# [kept]\nher/a.rs new  # r\n",
            self.LIST.replace("her/a.rs one", "her/b.rs one"),
            self.LIST.replace("# [meeting]\nher/a.rs two", "her/a.rs two"),
            "",
        ):
            with self.subTest(head=head):
                self.assertEqual(tool.grown(self.LIST, head), [])

    def test_one_line_that_left_lets_one_in(self) -> None:
        head = self.LIST.replace("her/a.rs one", "her/b.rs one\nher/c.rs one")
        self.assertEqual(len(tool.grown(self.LIST, head)), 1)

    def commit(self) -> str:
        for args in (["add", "-A"], ["-c", "user.name=a", "-c", "user.email=a@b.c", "commit", "-qm", "a"]):
            subprocess.run(["git", "-C", str(self.root), *args], check=True)
        return tool.git(self.root, "rev-parse", "HEAD").stdout.strip()

    def test_the_base_is_read_with_git_and_a_changed_look_may_add(self) -> None:
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        self.write(tool.SCRIPT, "a look\n")
        empty = self.commit()
        self.listed(self.LIST)
        base = self.commit()
        # No list at the base: nothing to compare with.
        self.assertEqual(tool.check_base(self.root, empty), [])
        self.listed(f"{self.LIST}# [meeting]\nher/a.rs new\n")
        self.assertEqual(len(tool.check_base(self.root, base)), 1)
        self.write(tool.SCRIPT, "a better look\n")
        self.assertEqual(tool.check_base(self.root, base), [])


class RealTests(unittest.TestCase):
    def test_the_game_itself_passes(self) -> None:
        self.assertEqual(tool.check(tool.ROOT), [])


if __name__ == "__main__":
    unittest.main()
