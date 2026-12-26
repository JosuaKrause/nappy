#!/usr/bin/env python3
"""Tests for tools/lib_game_crates.py: a workspace of a few crates that is right, and one break at a time.

Run directly, or through `tools/pycheck.sh`:

    uv run python tools/test_lib_game_crates.py
"""

from __future__ import annotations

import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_game_crates as tool


class WorkspaceCase(unittest.TestCase):
    """The game's own workspace files over crates that are made here."""

    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.game = Path(self.folder.name)
        for name in ("Cargo.toml", "clippy.toml", "crates/base/clippy.toml", "crates/shell/clippy.toml"):
            (self.game / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(tool.ROOT / "game" / name, self.game / name)
        for crate, named in tool.CONTRACTS.items():
            self.crate(crate, *named)
        self.crate("her", *tool.CONTRACTS)
        self.crate("cars", *tool.CONTRACTS)
        self.crate("shell", *tool.CONTRACTS, "web-sys")
        self.crate("the-game", *tool.CONTRACTS, "her", "cars", "shell")

    def crate(self, name: str, *named: str, more: str = "", lints: str = "[lints]\nworkspace = true\n") -> None:
        lines = "".join(f"{other}.workspace = true\n" for other in named)
        self.manifest(name, f'[package]\nname = "{name}"\n\n[dependencies]\n{lines}{more}\n{lints}')

    def manifest(self, name: str, text: str) -> None:
        path = self.game / "crates" / name / "Cargo.toml"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def replace(self, name: str, old: str, new: str) -> None:
        path = self.game / name
        text = path.read_text()
        self.assertIn(old, text)
        path.write_text(text.replace(old, new))

    def assert_fails(self, *words: str) -> None:
        failures = tool.check(self.game)
        self.assertEqual(len(failures), 1, failures)
        for word in words:
            self.assertIn(word, failures[0])


class NamesTests(WorkspaceCase):
    def test_a_workspace_that_is_right_passes(self) -> None:
        self.assertEqual(tool.check(self.game), [])

    def test_the_game_itself_passes(self) -> None:
        self.assertEqual(tool.check(tool.ROOT / "game"), [])

    def test_a_part_names_no_other_part_wherever_it_lists_it(self) -> None:
        tables = ("dev-dependencies", "build-dependencies", "target.'cfg(unix)'.dependencies")
        self.crate("her", "base", "cars")
        self.assert_fails("crates/her/", "cars is a part")
        for table in tables:
            with self.subTest(table=table):
                self.crate("her", "base", more=f"[{table}]\ncars.workspace = true\n")
                self.assert_fails("crates/her/", "dependencies] cars is a part")

    def test_a_contract_names_only_those_before_it(self) -> None:
        for crate, other in (("base", "rows"), ("rows", "facts"), ("facts", "ports"), ("paint", "ports")):
            with self.subTest(crate=crate):
                self.crate(crate, *tool.CONTRACTS[crate], other)
                self.assert_fails(f"crates/{crate}/", f"{other} is not before {crate}")
                self.crate(crate, *tool.CONTRACTS[crate])

    def test_a_contract_names_no_part(self) -> None:
        self.crate("facts", "base", "her")
        self.assert_fails("crates/facts/", "a contract names no part")

    def test_no_part_names_the_root(self) -> None:
        self.crate("her", "base", "the-game")
        self.assert_fails("crates/her/", "the-game is a part")

    def test_a_crate_from_outside_is_on_the_list_and_in_its_place(self) -> None:
        self.crate("her", "base", "serde")
        self.assert_fails("serde is no crate of the game")
        self.crate("her", "base", "web-sys")
        self.assert_fails("only shell may name it")

    def test_a_dependency_is_written_one_way(self) -> None:
        # Each would let a crate stand under a name that is not its own, or in a version of its own.
        for value in ('{ path = "../cars" }', '"1"', '{ workspace = true, package = "cars" }'):
            with self.subTest(value=value):
                self.crate("her", more=f"base = {value}\n")
                self.assert_fails("base.workspace = true")

    def test_a_folder_is_named_as_its_crate(self) -> None:
        self.replace("crates/her/Cargo.toml", 'name = "her"', 'name = "him"')
        self.assert_fails("named as its folder")

    def test_the_workspace_holds_outside_crates_to_one_version(self) -> None:
        for new in ('"0.2"', '{ version = "=0.2.16", git = "https://example.test/libm" }'):
            with self.subTest(new=new):
                old = (self.game / "Cargo.toml").read_text()
                self.replace("Cargo.toml", 'libm = "=0.2.16"', f"libm = {new}")
                self.assert_fails("libm is from outside")
                (self.game / "Cargo.toml").write_text(old)

    def test_the_workspace_lists_no_crate_off_the_plan(self) -> None:
        self.replace("Cargo.toml", "[workspace.dependencies]\n", '[workspace.dependencies]\nserde = "=1.0.0"\n')
        self.assert_fails("serde")

    def test_one_crate_can_be_checked_alone(self) -> None:
        self.crate("her", "base", "cars")
        self.assertEqual(tool.check(self.game, "cars"), [])
        self.assertEqual(len(tool.check(self.game, "her")), 1)


class LintsTests(WorkspaceCase):
    def test_every_crate_takes_the_lints(self) -> None:
        for lints in ("", '[lints.rust]\nunsafe_code = "allow"\n'):
            with self.subTest(lints=lints):
                self.crate("her", "base", lints=lints)
                self.assert_fails("crates/her/", "the workspace's lints")

    def test_no_lint_of_the_workspace_is_lowered(self) -> None:
        self.replace("Cargo.toml", 'unsafe_code = "forbid"', 'unsafe_code = "warn"')
        self.assert_fails("rust::unsafe_code")

    def test_only_base_and_the_shell_have_a_list_of_their_own(self) -> None:
        for name in ("clippy.toml", ".clippy.toml"):
            with self.subTest(name=name):
                path = self.game / "crates" / "her" / name
                path.write_text("")
                self.assert_fails("crates/her/", name)
                path.unlink()

    def test_the_two_lists_leave_out_their_own_group_and_nothing_else(self) -> None:
        self.replace("clippy.toml", "disallowed-types = [\n", 'disallowed-types = [\n    { path = "std::rc::Weak" },\n')
        failures = tool.check(self.game)
        self.assertEqual(
            [failure.split(":")[0] for failure in failures], ["crates/base/clippy.toml", "crates/shell/clippy.toml"]
        )

    def test_the_floats_and_the_clock_are_kept_from_everybody_else(self) -> None:
        # Without these the two lists of their own would leave out nothing.
        paths = {entry["path"] for key in tool.CLIPPY_LISTS for entry in tool.read(self.game / "clippy.toml")[key]}
        for path in ("std::collections::HashMap", "std::collections::HashSet", "std::time::Instant", "f32::sin"):
            self.assertIn(path, paths)


class SourceTests(unittest.TestCase):
    def assert_found(self, text: str, line: int, word: str) -> None:
        found = tool.check_source(text)
        self.assertEqual([at for at, _message in found], [line], found)
        self.assertIn(word, found[0][1])

    def test_no_lint_is_let_pass(self) -> None:
        for attribute in (
            "#[allow(clippy::disallowed_methods)]",
            "#![allow(clippy::disallowed_types)]",
            '#[expect(dead_code, clippy::partial_pub_fields, reason = "a")]',
            "#[allow(clippy::all)]",
            "#[cfg_attr(test, allow(clippy::style))]",
            "#![allow(warnings)]",
        ):
            with self.subTest(attribute=attribute):
                self.assert_found(f"\n{attribute}\nfn f() {{}}\n", 2, "let pass")

    def test_other_lints_and_mere_words_pass(self) -> None:
        text = """
            #[allow(clippy::too_many_arguments)]
            // #[allow(clippy::all)]
            /* outer /* #[allow(warnings)] */ #[allow(warnings)] */
            fn f<'a>(x: &'a str) -> &'a str { "#[allow(clippy::all)]"; r#"" #[allow(warnings)]"#; x }
        """
        self.assertEqual(tool.check_source(text), [])

    def test_what_is_lent_for_a_call_may_be_open_and_what_owns_one_thing_beside_may_not(self) -> None:
        lent = "pub struct Around<'a> { pub her: &'a Her, pub told: &'a mut Vec<Told>, pub on: Ground<'a> }"
        self.assertEqual(tool.check_source(lent), [])
        self.assertEqual(len(tool.check_source(lent.replace("pub on: Ground<'a>", "pub steps: u32"))), 1)
        # A list of words that live for ever is owned all the same.
        owned = "pub struct Table { pub names: Vec<&'static str> }"
        self.assertEqual(len(tool.check_source(owned)), 1)

    def test_an_open_field_stands_only_on_a_plain_value(self) -> None:
        for text in (
            "\npub struct Crowd { pub walkers: Vec<u8> }",
            '\n#[derive(Debug)]\npub struct Crowd<T: Fn(u8) -> u8> where T: Copy { #[doc = "a"] pub made_by: T }',
            "\nstruct Crowd(pub Vec<(u8, u8)>);",
        ):
            with self.subTest(text=text):
                line = 3 if "derive" in text else 2
                self.assert_found(text, line, "Crowd")

    def test_a_plain_value_and_a_closed_struct_pass(self) -> None:
        text = """
            #[derive(Clone, Copy, Debug)]
            #[must_use]
            pub struct Place { pub x: f32, pub y: f32 }
            /// pub here is a word: `pub x`
            pub struct Crowd { walkers: Vec<(u8, u8)>, pub(crate) told: Box<dyn Fn(u8) -> u8> }
            #[derive(Clone)] pub(crate) struct Id(pub u32);
            pub struct Nothing;
            fn f() { let struct_like = '{'; pub_like(struct_like) }
        """
        self.assertEqual(tool.check_source(text), [])


if __name__ == "__main__":
    unittest.main()
