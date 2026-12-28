#!/usr/bin/env python3
"""Tests for tools/lib_game_crates.py: a workspace of a few crates that is right, and one break at a time.

Run directly, or through `tools/pycheck.sh`:

    uv run python tools/test_lib_game_crates.py
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_game_crates as tool

SHELL_LINTS = "".join(
    f"[lints.{table}]\n" + "".join(f'{lint} = "{level}"\n' for lint, level in lints.items())
    for table, lints in tool.SHELL_LINTS.items()
)


class WorkspaceCase(unittest.TestCase):
    """The game's own workspace files over crates that are made here."""

    def setUp(self) -> None:
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.game = Path(self.folder.name) / "game"
        for name in (
            "Cargo.toml",
            "clippy.toml",
            "rustfmt.toml",
            "crates/base/clippy.toml",
            "crates/shell/clippy.toml",
        ):
            (self.game / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(tool.ROOT / "game" / name, self.game / name)
        for crate, named in tool.CONTRACTS.items():
            self.crate(crate, *named)
        self.crate("her", *tool.CONTRACTS)
        self.crate("cars", *tool.CONTRACTS)
        self.crate("shell", *tool.CONTRACTS, "web-sys", lints=SHELL_LINTS)
        self.crate("the-game", *tool.CONTRACTS, "her", "cars", "shell")

    def crate(self, name: str, *named: str, more: str = "", lints: str = "[lints]\nworkspace = true\n") -> None:
        lines = "".join(f"{other}.workspace = true\n" for other in named)
        inherited = "".join(f"{key}.workspace = true\n" for key in tool.INHERITED)
        self.manifest(name, f'[package]\nname = "{name}"\n{inherited}\n[dependencies]\n{lines}{more}\n{lints}')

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
        self.crate("her", "base", "cars")
        self.assert_fails("crates/her/", "cars is a part")
        self.crate("her", "base", more="[dev-dependencies]\ncars.workspace = true\n")
        self.assert_fails("crates/her/", "[dev-dependencies] cars is a part")

    def test_a_manifest_holds_only_what_the_check_knows(self) -> None:
        for more in (
            "[dev_dependencies]\ncars.workspace = true\n",
            "[build-dependencies]\ncars.workspace = true\n",
            "[target.'cfg(unix)'.dependencies]\ncars.workspace = true\n",
            '[lib]\npath = "../cars/src/lib.rs"\n',
            '[[test]]\nname = "x"\npath = "../cars/src/lib.rs"\n',
        ):
            with self.subTest(more=more):
                self.crate("her", "base", more=more)
                self.assert_fails("crates/her/", "is nothing this check knows")

    def test_a_crate_takes_the_workspaces_edition(self) -> None:
        self.replace("crates/her/Cargo.toml", "edition.workspace = true", 'edition = "2021"')
        self.assert_fails("crates/her/", "edition.workspace = true")

    def test_the_workspace_holds_only_what_the_check_knows(self) -> None:
        text = (self.game / "Cargo.toml").read_text()
        for more in (
            '[patch.crates-io]\nlibm = { path = "vendor/libm" }\n',
            '[replace]\n"libm:0.2.16" = { path = "vendor/libm" }\n',
            "[profile.dev]\noverflow-checks = false\n",
            '[workspace.metadata]\na = "b"\n',
        ):
            with self.subTest(more=more):
                (self.game / "Cargo.toml").write_text(f"{text}\n{more}")
                self.assert_fails("Cargo.toml", "is nothing this check knows")

    def test_no_unknown_file_sets_a_tool(self) -> None:
        for name in (
            ".clippy.toml",
            ".cargo/config.toml",
            "crates/her/clippy.toml",
            "crates/her/.clippy.toml",
            "crates/her/src/rustfmt.toml",
            "crates/shell/.clippy.toml",
        ):
            with self.subTest(name=name):
                path = self.game / name
                path.parent.mkdir(exist_ok=True)
                path.write_text("")
                self.assertTrue(any(name in failure for failure in tool.check(self.game)))
                path.unlink()
                if path.parent.name in (".cargo", "src"):
                    path.parent.rmdir()
        self.assertEqual(tool.check(self.game), [])

    def test_what_a_file_manager_or_an_editor_leaves_is_let_be(self) -> None:
        subprocess.run(["git", "init", "--quiet", self.folder.name], check=True)
        shutil.copy(tool.ROOT / ".gitignore", Path(self.folder.name) / ".gitignore")
        (self.game / "crates" / "her" / "src").mkdir()
        for name in (".DS_Store", "crates/her/.DS_Store", "crates/her/src/.lib.rs.swp"):
            (self.game / name).write_text("")
        self.assertEqual(tool.check(self.game), [])
        (self.game / "crates" / "her" / ".clippy.toml").write_text("")
        self.assert_fails("crates/her/.clippy.toml", "sets a tool")

    def test_a_link_leads_nowhere(self) -> None:
        (self.game / "crates" / "her" / "src").symlink_to("../cars")
        self.assert_fails("crates/her/src", "link")

    def test_what_is_compiled_is_not_looked_at(self) -> None:
        (self.game / "target").mkdir()
        (self.game / "target" / ".rustc_info.json").write_text("")
        self.assertEqual(tool.check(self.game), [])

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

    def test_no_manifest_switches_on_a_feature_of_a_contract(self) -> None:
        for more in (
            'base = { workspace = true, features = ["old-game-angles"] }\n',
            "base = { workspace = true, default-features = false }\n",
        ):
            with self.subTest(more=more):
                self.crate("her", more=more)
                self.assert_fails("crates/her/", "which features base has")
                self.assertEqual(len(tool.check(self.game, "cars")), 1)
        self.crate("her", "base", more='[features]\nexact = ["base/old-game-angles"]\n')
        self.assert_fails("crates/her/", "the feature exact")
        self.crate("her", *tool.CONTRACTS)
        self.crate("base", more='[features]\ndefault = ["old-game-angles"]\nold-game-angles = []\n')
        self.assert_fails("crates/base/", "the feature default")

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

    def test_no_lint_is_lowered(self) -> None:
        self.replace("Cargo.toml", 'disallowed_types = "forbid"', 'disallowed_types = "deny"')
        self.assert_fails("the lints have to stand as")
        self.replace("Cargo.toml", 'disallowed_types = "deny"', 'disallowed_types = "forbid"')
        self.replace("crates/shell/Cargo.toml", 'disallowed_types = "deny"', 'disallowed_types = "warn"')
        self.assert_fails("crates/shell/", "the shell's lints")

    def test_the_two_lists_leave_out_their_own_group_and_nothing_else(self) -> None:
        self.replace("clippy.toml", "disallowed-types = [\n", 'disallowed-types = [\n    { path = "std::rc::Weak" },\n')
        failures = tool.check(self.game)
        self.assertEqual(
            [failure.split(":")[0] for failure in failures], ["crates/base/clippy.toml", "crates/shell/clippy.toml"]
        )

    def test_every_list_names_what_it_has_to(self) -> None:
        # Listed here, not read back: the lists could lose a name together, and nothing else would say so.
        paths = {entry["path"] for key in tool.CLIPPY_LISTS for entry in tool.read(self.game / "clippy.toml")[key]}
        self.assertEqual(paths, {f"{number}::{name}" for number in ("f32", "f64") for name in FLOATS} | set(OTHERS))


# The functions of a float whose result Rust does not promise: "Unspecified precision" in its documentation, and
# the `algebraic_` ones, which it may reckon in another order.
FLOATS = [
    "acos",
    "acosh",
    "asin",
    "asinh",
    "atan",
    "atan2",
    "atanh",
    "cbrt",
    "cos",
    "cosh",
    "exp",
    "exp2",
    "exp_m1",
    "hypot",
    "ln",
    "ln_1p",
    "log",
    "log10",
    "log2",
    "powf",
    "powi",
    "sin",
    "sin_cos",
    "sinh",
    "tan",
    "tanh",
    "to_degrees",
    "to_radians",
    "algebraic_add",
    "algebraic_sub",
    "algebraic_mul",
    "algebraic_div",
    "algebraic_rem",
]
OTHERS = [
    "std::collections::HashMap",
    "std::collections::HashSet",
    "std::hash::RandomState",
    "std::time::Instant",
    "std::time::SystemTime",
    "std::time::SystemTime::elapsed",
    "std::time::SystemTime::duration_since",
    "std::fs::Metadata::modified",
    "std::fs::Metadata::accessed",
    "std::fs::Metadata::created",
]


class SourceTests(unittest.TestCase):
    def assert_found(self, text: str, line: int, word: str, crate: str = "her") -> None:
        found = tool.check_source(text, crate=crate)
        self.assertEqual([at for at, _message in found], [line], found)
        self.assertIn(word, found[0][1])

    def test_the_shell_lets_only_known_lints_pass(self) -> None:
        for attribute in (
            "#[allow(clippy::disallowed_methods)]",
            "#![allow(renamed_and_removed_lints, clippy::disallowed_type)]",
            "#[allow(clippy :: disallowed_types)]",
            "#[allow(clippy /* a */ ::disallowed_types)]",
            "#[cfg_attr(test, allow(clippy::style))]",
            "macro_rules! m { ($lint:ident) => { #[expect(clippy::$lint)] fn f() {} } }",
        ):
            with self.subTest(attribute=attribute):
                self.assert_found(f"\n{attribute}\nfn f() {{}}\n", 2, "let pass", crate="shell")
        passed = '#[allow(dead_code, clippy::too_many_arguments, reason = "a, b")]\nfn f() {}'
        self.assertEqual(tool.check_source(passed, crate="shell"), [])

    def test_nobody_lets_every_warning_pass(self) -> None:
        self.assert_found("\n#![allow(warnings)]", 2, "warnings")

    def test_other_lints_and_mere_words_pass(self) -> None:
        text = """
            #[allow(clippy::needless_range_loop)]
            // #[allow(warnings)] include!("a")
            /* outer /* #[allow(warnings)] */ #[path = "a"] */
            fn f<'a>(x: &'a str) -> &'a str { "#[allow(warnings)]"; r#"" #[path = "a"]"#; x }
        """
        self.assertEqual(tool.check_source(text), [])

    def test_what_is_lent_for_a_call_may_be_open_and_what_owns_one_thing_beside_may_not(self) -> None:
        lent = "pub struct Around<'a> { pub her: &'a Her, pub told: &'a mut Vec<Told>, pub on: Ground<'a> }"
        self.assertEqual(tool.check_source(lent), [])
        self.assertEqual(len(tool.check_source(lent.replace("pub on: Ground<'a>", "pub steps: u32"))), 1)
        # A list of words that live for ever is owned all the same.
        owned = "pub struct Table { pub names: Vec<&'static str> }"
        self.assertEqual(len(tool.check_source(owned)), 1)

    def test_a_file_of_rust_is_reached_by_a_plain_mod(self) -> None:
        for text in (
            '\n#[path = "../../cars/src/lib.rs"] mod cars;',
            '\n#[cfg_attr(test, path = "../../cars/src/lib.rs")] mod cars;',
            '\ninclude!("../../cars/src/lib.rs");',
            '\ninclude!("own.rs");',
            "\nuse std::include as other;",
            '\nconst A: &str = include_str!("../../cars/src/lib.rs");',
            '\nconst A: &str = include_str!(concat!("../", "../cars/src/lib.rs"));',
            '\nconst A: &[u8] = include_bytes!("/cars");',
        ):
            with self.subTest(text=text):
                self.assert_found(text, 2, "")
        self.assertEqual(tool.check_source('const A: &str = include_str!("../data/a.json"); mod walk;'), [])
        self.assertEqual(len(tool.check_source("fn main() {}", Path("build.rs"))), 1)

    def test_an_open_field_stands_only_on_a_plain_value(self) -> None:
        for text in (
            "\npub struct Crowd { pub walkers: Vec<u8> }",
            '\n#[derive(Debug)]\npub struct Crowd<T: Fn(u8) -> u8> where T: Copy { #[doc = "a"] pub made_by: T }',
            "\nstruct Crowd(pub Vec<(u8, u8)>);",
            "\nstruct Crowd<T> where T: Fn(u8) -> u8 { pub made_by: T }",
            "\nstruct Crowd<T>(pub T) where T: Fn(u8) -> u8;",
            "\nunion Crowd { pub a: u8, b: u8 }",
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


class FewFilesTests(WorkspaceCase):
    """What a few files alone may do (`tool.RULES`)."""

    def source(self, crate: str, name: str, text: str) -> None:
        path = self.game / "crates" / crate / "src" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def test_each_thing_a_few_files_do_is_refused_elsewhere_with_the_way_out(self) -> None:
        size = "base::tuning::TILE_SIZE"
        for text, words in (
            ("fn a(t: &mut Today) { t.close_streets(map, &[], &[]) }", "shuts a street; a street is shut only as"),
            ("fn a(t: &mut Today) { t.shut_as_recorded(closed, fenced) }", "shuts a street"),
            ("fn a() { RoadClosure::of_a_street(kind, segment); }", "builds a closure; ask the closure planner"),
            ("fn a() { list.map(RoadClosure::of_a_park); }", "builds a closure"),
            ("fn a() { ParkFence::fence(map, block); }", "builds a closure"),
            ("fn a() { StreetLattice::new(&sizes, None); }", "makes a street lattice; take the StreetLattice"),
            ("fn a() { base::CitySizes::of_the_game(); }", "makes the city's sizes; ask the sizes"),
            ("fn a() { CitySizes::read(&asked); }", "makes the city's sizes"),
            (f"fn a() {{ (at.x()\n / {size} as f64)\n .floor(); }}", "turns a place into a tile by"),
            ("fn a() { floori(at.x() / 32.0); }", "turns a place into a tile by"),
            (f"fn a() {{ x.rem_euclid({size} as f64); }}", "turns a place into a tile by"),
            (f"fn a() {{ at.x as i64 / {size}; }}", "turns a place into a tile by"),
            (f"const CELL: f64 = {size} as f64;\nfn a() {{ (x / CELL).floor(); }}", "turns a place into a tile by"),
            (f"fn a() {{ (f64::from(tile.x) + 0.5) * {size} as f64; }}", "turns a tile into a place by"),
            ("fn a() { tile.to_vec2() * TILE; }", "turns a tile into a place by"),
            ("fn a() { TILE * tile.y as f64; }", "turns a tile into a place by"),
            ("fn a() { TileGrid::even(); }", "takes the grid of no map; take the grid of the map"),
            # The forms a tile's number and a px are written in by habit: through a cast, a `::from(`, brackets.
            ("fn a() { (tile.x as f64) * TILE; }", "turns a tile into a place by"),
            ("fn a() { TILE * (tile.x as f64); }", "turns a tile into a place by"),
            (f"fn a() {{ {size} as f64 * (f64::from(tile.x) + 0.5); }}", "turns a tile into a place by"),
            (f"fn a() {{ i64::from(tile.x) * {size}; }}", "turns a tile into a place by"),
            ("fn a() { (f64::from(tile.x + 1)) * TILE; }", "turns a tile into a place by"),
            ("fn a() { cell.y * 32; }", "turns a tile into a place by"),
            (f"fn a() {{ px / {size}; }}", "turns a place into a tile by"),
            (f"fn a() {{ px % {size}; }}", "turns a place into a tile by"),
            ("fn a() { px % 32; }", "turns a place into a tile by"),
            ("fn a() { px / 32; }", "turns a place into a tile by"),
            ("fn a() { px.div_euclid(32); }", "turns a place into a tile by"),
            ("fn a() { (at.x() / TILE) as i32; }", "turns a place into a tile by"),
            ("fn a() { ((at.y() - top) / TILE).ceil(); }", "turns a place into a tile by"),
            (f"fn a() {{ (at / {size} as f32).to_cell(); }}", "turns a place into a tile by"),
            # What is written while the game runs.
            ("pub static SEEN: AtomicU64 = AtomicU64::new(0);", "keeps state in a static"),
            ("static SEEN: std::sync::Mutex<Vec<u8>> = Mutex::new(Vec::new());", "keeps state in a static"),
            ("static SEEN: LazyLock<OnceLock<u8>> = LazyLock::new(OnceLock::new);", "keeps state in a static"),
            ("static mut SEEN: u8 = 0;", "keeps state in a static"),
            ("thread_local! { static SEEN: Cell<u8> = const { Cell::new(0) }; }", "keeps state in a static"),
        ):
            with self.subTest(text=text):
                self.source("her", "lib.rs", text)
                self.assert_fails("crates/her/src/lib.rs:", words)

    def test_a_length_a_word_and_a_definition_pass(self) -> None:
        self.source(
            "her",
            "lib.rs",
            """
            /// close_streets(), StreetLattice::new and TileGrid::even are words here.
            const TILE: f64 = tuning::TILE_SIZE as f64;
            const REACH: f64 = 3.0 * TILE;
            static NAMES: &[&str] = &["Cell"];
            static MADE: LazyLock<Vec<Cell>> = LazyLock::new(Vec::new);
            static SHARE: f64 = 0.5;
            fn close_streets() -> &'static str { "CitySizes::read(" }
            fn a(count: f64) { count * TILE; (REACH / TILE).round(); (at.x() / 2.0).floor(); }
            fn b() { at.y() + count * TILE; (to.x() - from) / 2.0; roundi(distance / TILE * 1.5); }
            """,
        )
        self.assertEqual(tool.check(self.game), [])

    def test_what_is_for_the_tests_alone_is_not_read(self) -> None:
        make = "fn a() { CitySizes::of_the_game(); }"
        self.source(
            "her",
            "lib.rs",
            "mod walk;\n#[cfg(test)]\nmod rig;\n#[cfg(test)]\n#[must_use]\nfn b() -> Grid { TileGrid::even() }\n"
            "#[cfg(all(test, unix))]\nmod inline { fn a() { StreetLattice::new(); } }\n",
        )
        self.source("her", "walk.rs", "#[cfg(test)]\nmod tests;\n")
        self.source("her", "walk/tests.rs", make)
        self.source("her", "rig.rs", f"mod ground;\n{make}")
        self.source("her", "rig/ground.rs", make)
        self.assertEqual(tool.check(self.game), [])
        # The same file, built into the game.
        self.source("her", "walk.rs", "mod tests;\n")
        self.assert_fails("crates/her/src/walk/tests.rs:1", "makes the city's sizes")

    def test_a_part_of_something_for_the_tests_alone_hides_nothing_after_it(self) -> None:
        make = "pub fn sizes() { CitySizes::of_the_game(); }"
        for text in (
            "struct Counted { #[cfg(test)] seen: BTreeMap<u32, u32>, at: u8 }\n",
            "struct Counted {\n    #[cfg(test)]\n    pub(crate) seen: u32\n}\n",
            "enum Kind { One, #[cfg(test)] Two { at: u8 }, Three }\n",
            "enum Kind { #[cfg(test)] Two(u8, u8) }\n",
            "fn a() { Counted { #[cfg(test)] seen: 0, at: 1 }; }\n",
            "fn a(one: u8) { match one { #[cfg(test)] 0 => {} _ => {} } }\n",
            "fn a() { #[cfg(test)] self.seen.push((1, 2)); }\n",
            "fn a(#[cfg(test)] seen: u32) {}\n",
            # One under another: the second is blanked with the first, and takes no other attribute's place.
            "#[cfg(test)]\nmod rig { #[cfg(test)] fn b() {} }\nconst A: [u8; 1] = [0];\n",
        ):
            with self.subTest(text=text):
                self.source("her", "lib.rs", f"{text}{make}\n")
                self.assert_fails("crates/her/src/lib.rs:", "makes the city's sizes")

    def test_a_file_an_open_pull_request_writes_may_be_listed_before_it_does_its_thing(self) -> None:
        self.source("rigs", "lib.rs", "")
        self.crate("rigs", *tool.CONTRACTS)
        self.assertEqual(tool.check(self.game), [])
        for place in tool.MEETING:
            self.assertTrue(any(place in rule.may for rule in tool.RULES), place)

    def test_a_listed_file_that_is_gone_is_named(self) -> None:
        failures = tool.check_listed(self.game)
        self.assertEqual(len(failures), sum(len(set(rule.may) - tool.MEETING) for rule in tool.RULES))
        self.assertIn("crates/the-game/src/day.rs: is gone", failures[0])
        self.source("the-game", "day.rs", "")
        self.assertEqual(len(tool.check_listed(self.game)), len(failures) - 1)
        self.assertEqual(tool.check_listed(tool.ROOT / "game"), [])

    def test_a_listed_file_does_its_thing_and_one_that_no_longer_does_is_named(self) -> None:
        self.source("the-game", "city.rs", "fn a() { StreetLattice::new(sizes, None); }")
        self.source("the-game", "day.rs", "fn a() { today.close_streets(map, closures, dug_up) }")
        self.assertEqual(tool.check(self.game), [])
        self.source("the-game", "day.rs", "fn a() {}")
        self.assert_fails("crates/the-game/src/day.rs: no longer shuts a street", "take it out of RULES")


if __name__ == "__main__":
    unittest.main()
