#!/usr/bin/env python3
"""`tools/game.sh serve` and `shot` (`tools/game_run.py`): what they take and refuse, when they build, and a
page really served, all in copies of what they read and with no browser.

A stand-in `tools/game.sh` builds the page and a stand-in `node` takes the picture, so that nothing here
compiles or opens anything. The server alone is the real one, and its test is skipped where there is no node.
"""

from __future__ import annotations

import gzip
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import time
import unittest
import urllib.error
import urllib.request
from pathlib import Path
from unittest import mock

import game_run

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
COPIED = (
    "tools/game_run.py",
    "tools/ci_classify.py",
    "tools/lib_ci.py",
    "tools/lib_platform.py",
    "tools/evidence_picture.py",
    "tools/check_evidence_folders.py",
    "tools/lib_picture_metadata.py",
    game_run.DEV_FLAGS,
    f"{game_run.PAGE_SCRIPTS}/serve.mjs",
)
PAGE = "<!DOCTYPE html><title>a page</title>"


def program(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(textwrap.dedent(text).lstrip())
    path.chmod(0o755)


def checkout(into: Path) -> Path:
    """A tree of what the two commands read, with a `tools/game.sh` that writes a page and counts its calls."""
    for name in COPIED:
        (into / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, into / name)
    program(
        into / "tools" / "game.sh",
        f"""
        #!/usr/bin/env bash
        out="$(dirname "$0")/../game/target/page/game"
        echo built >> "$(dirname "$0")/../builds"
        mkdir -p "$out" && printf '%s' '{PAGE}' > "$out/index.html"
        """,
    )
    return into


def builds(root: Path) -> int:
    return len((root / "builds").read_text().split()) if (root / "builds").exists() else 0


class Words(unittest.TestCase):
    def query(self, *words: str) -> str:
        return game_run.query_of(game_run.read_command(list(words)))

    def test_the_old_flags_become_words_of_the_address(self) -> None:
        self.assertEqual(
            self.query("serve", "--day", "6", "--seed", "4711", "--invincible"), "day=6&seed=4711&invincible=1"
        )
        self.assertEqual(self.query("serve", "--meters", "20", "60", "--layers", "1,3"), "meters=20,60&layers=1,3")
        self.assertEqual(
            self.query("serve", "--streets-up", "80,128", "--up-the-screen", "0.643", "1"),
            "streets-up=80,128&up-the-screen=0.643,1",
        )
        self.assertEqual(
            self.query("serve", "--lead-grows", "110", "45", "--block", "10x13"), "lead-grows=110,45&block=10x13"
        )
        self.assertEqual(self.query("serve", "--", "--debug"), "debug=1")

    def test_the_escape_is_started_where_its_word_says(self) -> None:
        for typed, query in (
            ("--start-escape", "start-escape"),
            ("--start-escape lobby", "start-escape=lobby"),
            ("--start-escape stairwell:left --invincible", "start-escape=stairwell:left&invincible=1"),
            ("--start-escape --invincible", "start-escape&invincible=1"),
            ("--start-escape seed=7", "start-escape&seed=7"),
            ("start-escape=city", "start-escape=city"),
            ("start-escape", "start-escape"),
            ("escape=1", "escape=1"),
        ):
            with self.subTest(typed=typed):
                self.assertEqual(self.query("serve", *typed.split()), query)
        self.assertEqual(
            self.query("shot", "a.webp", "4", "--start-escape", "basement"), "start-escape=basement&no-title=1"
        )

    def test_what_stages_a_moment_or_the_escape_is_handed_on(self) -> None:
        for typed, query in (
            ("--escape-bag B", "escape-bag=B"),
            ("escapebag=B", "escapebag=B"),
            ("--building-flash-gap 0.4", "building-flash-gap=0.4"),
            ("--force cyclist", "force=cyclist"),
            ("--force cyclist 3", "force=cyclist,3"),
            ("--pelican", "pelican=1"),
            ("--frame-trace", "frame-trace=1"),
        ):
            with self.subTest(typed=typed):
                self.assertEqual(self.query("serve", *typed.split()), query)

    def test_words_of_the_address_are_taken_as_they_are(self) -> None:
        given = "day=6&seed=4711&at=700,1000&daylength=40&starttimes=1&up-the-screen=0.643,1"
        self.assertEqual(self.query("serve", f"?{given}"), given)
        self.assertEqual(self.query("serve", "invincible", "streets-up=80,128"), "invincible&streets-up=80,128")
        self.assertEqual(self.query("serve"), "")

    def test_a_picture_is_of_her_walk_unless_the_title_is_asked_for(self) -> None:
        self.assertEqual(self.query("shot", "a.webp", "4", "--seed", "7"), "seed=7&no-title=1")
        self.assertEqual(self.query("shot", "a.webp", "--title"), "title=1")

    def test_what_shot_takes_of_its_own(self) -> None:
        asked = game_run.read_command(
            ["shot", "--png", "a.png", "4", "--walk", "2s3e", "--no-build", "--browser", "b", "--touch"]
        )
        self.assertEqual(
            (asked.png, asked.out, asked.seconds, asked.walk, asked.build, asked.browser, asked.words),
            (True, Path("a.png"), 4.0, "2s3e", False, "b", ["touch=1"]),
        )
        self.assertEqual(game_run.read_command(["shot", "a.webp"]).seconds, 1.5)

    def test_what_is_not_understood_or_not_done_yet_is_refused(self) -> None:
        for words in (
            [],
            ["serve", "--bogus"],
            ["serve", "stray"],
            ["serve", "--seed"],
            ["serve", "--seed", "--invincible"],
            ["serve", "--block", "3x3"],
            ["serve", "block=3x3"],
            ["serve", "seed=1&x=2"],
            ["serve", "at"],
            ["serve", "seed"],
            ["serve", "--png"],
            ["serve", "--walk", "north"],
            ["serve", "--browser", "b"],
            ["serve", "--skip", "shadows"],
            ["serve", "--spawn", "arterial"],
            ["serve", "spawn=arterial"],
            ["serve", "escape"],
            ["serve", "escape=lobby"],
            ["serve", "force"],
            ["serve", "--force"],
            ["serve", "--escape-bag"],
            ["serve", "--ending", "bad"],
            ["serve", "--reloaded"],
            ["shot"],
            ["shot", "--seed", "1"],
            ["shot", "a.png"],
            ["shot", "--png", "a.webp"],
            ["shot", "a.webp", "--open"],
            ["shot", "a.webp", "--browser"],
            ["shot", "a.webp", "soon"],
            ["shot", "a.webp", "--walk"],
            ["shot", "a.webp", "--walk", "up"],
            ["shot", "a.webp", "--walk", "3@30@"],
            ["shot", "a.webp", "--walk", "0s"],
            ["shot", "a.webp", "--follow", "cyclist"],
            ["shot", "a.webp", "--press", "pause", "3"],
            ["shot", "a.webp", "--after", "3"],
            ["shot", "a.webp", "--screenshot", "b.png"],
        ):
            with self.subTest(words=words), self.assertRaises(game_run.Refused):
                game_run.read_command(words)

    def test_the_names_held_here_are_flags_of_the_rows(self) -> None:
        flags = game_run.known_flags()
        self.assertEqual((flags["--seed"], flags["--meters"], flags["--lead-grows"]), ("1", "2", "1?"))
        self.assertEqual(set(game_run.NOT_YET) - set(flags), set())
        self.assertEqual(set(game_run.ADDRESS_NAMES.values()) - set(flags), set())
        self.assertIn("--block", game_run.value_forms())


class Walk(unittest.TestCase):
    def test_a_word_holds_its_way_for_the_whole_time(self) -> None:
        self.assertEqual(game_run.walk_legs("north", 1.5), [("ArrowUp", 1500)])
        self.assertEqual(game_run.walk_legs(None, 2), [("Stand", 2000)])
        self.assertEqual(game_run.walk_legs("west", 0), [])

    def test_a_script_is_cut_where_the_time_ends_and_she_stands_after_it(self) -> None:
        self.assertEqual(game_run.walk_legs("2s3e", 4), [("ArrowDown", 2000), ("ArrowRight", 2000)])
        self.assertEqual(
            game_run.walk_legs("1.5p3@45@1W", 6),
            [("Stand", 1500), ("ArrowUp+ArrowRight", 3000), ("ArrowLeft+ShiftLeft", 1000), ("Stand", 500)],
        )


class Commands(unittest.TestCase):
    """The two commands as they are typed, and the built page behind them."""

    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.work = Path(folder.name)
        self.tree = checkout(self.work / "tree")

    def test_help_and_a_refusal_come_before_any_work(self) -> None:
        tools = self.work / "rust"
        environment = {**os.environ, "NAPPY_RUST_TOOLS": str(tools)}
        for words, code, says in (
            (["serve", "--help"], 0, "usage: tools/game.sh serve"),
            (["shot", "-h"], 0, "tools/game.sh shot"),
            (["serve", "--bogus"], 2, "unknown flag: --bogus"),
            (["shot", str(self.work / "a.webp"), "--spawn", "arterial"], 2, "does not do this yet"),
        ):
            with self.subTest(words=words):
                done = subprocess.run(
                    ["bash", str(ROOT / "tools" / "game.sh"), *words],
                    env=environment,
                    capture_output=True,
                    text=True,
                    check=False,
                )
                self.assertEqual(done.returncode, code, done.stderr)
                self.assertIn(says, done.stdout + done.stderr)
        self.assertFalse(tools.exists(), "no Rust is installed for a help or a refusal")
        self.assertFalse((self.work / "a.webp").exists())

    def test_the_page_is_built_when_what_it_is_made_of_has_changed(self) -> None:
        source = self.tree / "game" / "crates" / "one.rs"
        source.write_text("first")

        def get() -> str:
            with game_run.built_page(True, self.tree) as page:
                return (page / "index.html").read_text()

        self.assertEqual(get(), PAGE)
        self.assertEqual(get(), PAGE)
        self.assertEqual(builds(self.tree), 1, "nothing changed")
        (self.tree / "game" / "target" / "made").write_text("by the compiler")
        (self.tree / "game" / "notes.md").write_text("no part of the page")
        get()
        self.assertEqual(builds(self.tree), 1)
        source.write_text("second")
        get()
        self.assertEqual(builds(self.tree), 2)
        # A page somebody else built, or half built, over it.
        (self.tree / "game" / "target" / "page" / "game" / "index.html").write_text("half")
        os.utime(self.tree / "game" / "target" / "page" / "game" / "index.html", ns=(1, 1))
        get()
        self.assertEqual(builds(self.tree), 3)

    def test_the_page_is_built_anew_for_another_version_commit_or_channel(self) -> None:
        words = ("NAPPY_BUILD", "NAPPY_COMMIT", "NAPPY_CHANNEL")

        def get() -> None:
            with game_run.built_page(True, self.tree):
                pass

        with mock.patch.dict(os.environ):
            for word in words:
                os.environ.pop(word, None)
            get()
            for built, word in enumerate(words, start=2):
                with self.subTest(word=word):
                    os.environ[word] = "rc"
                    get()
                    get()
                    self.assertEqual(builds(self.tree), built)

    def test_no_build_takes_the_page_as_it_is_or_says_there_is_none(self) -> None:
        with self.assertRaises(game_run.Failed), game_run.built_page(False, self.tree):
            pass
        self.assertEqual(builds(self.tree), 0)

    def test_a_build_that_fails_serves_nothing(self) -> None:
        program(self.tree / "tools" / "game.sh", "#!/usr/bin/env bash\nexit 1\n")
        with self.assertRaisesRegex(game_run.Failed, "not built"), game_run.built_page(True, self.tree):
            pass

    def test_on_a_mac_the_chrome_of_the_applications_is_found(self) -> None:
        chrome = self.work / "Google Chrome"
        program(chrome, "#!/bin/sh\n")
        with (
            mock.patch.dict(os.environ, {"NAPPY_PLATFORM": "darwin", "NAPPY_CHROME": "", "PATH": str(self.work / "x")}),
            mock.patch.object(game_run, "MAC_CHROMES", (str(chrome),)),
        ):
            self.assertEqual(game_run.chrome(None), str(chrome))

    def test_a_server_that_ends_by_itself_fails_serve(self) -> None:
        subprocess.run(["bash", str(self.tree / "tools" / "game.sh"), "page"], check=True)
        program(self.work / "bin" / "node", "#!/bin/sh\necho http://127.0.0.1:1\nexit 3\n")
        done = subprocess.run(
            [sys.executable, str(self.tree / "tools" / "game_run.py"), "serve", "--no-build"],
            env={**os.environ, "PATH": f"{self.work / 'bin'}{os.pathsep}{os.environ['PATH']}"},
            capture_output=True,
            text=True,
            check=False,
            timeout=60,
        )
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("the server ended by itself (status 3)", done.stderr)

    @unittest.skipIf(shutil.which("uv", path="/usr/bin:/bin"), "uv is among the system's own programs")
    def test_without_uv_the_help_is_there_and_a_start_says_what_to_install(self) -> None:
        for words, code, says in (
            (["serve", "--help"], 0, "usage: tools/game.sh serve"),
            (["shot", "-h"], 0, "--walk SCRIPT"),
            (["serve"], 127, "brew install uv"),
        ):
            with self.subTest(words=words):
                done = subprocess.run(
                    ["bash", str(ROOT / "tools" / "game.sh"), *words],
                    env={**os.environ, "PATH": "/usr/bin:/bin"},
                    capture_output=True,
                    text=True,
                    check=False,
                )
                self.assertEqual(done.returncode, code, done.stderr)
                self.assertIn(says, done.stdout + done.stderr)

    @unittest.skipUnless(shutil.which("node"), "no node to serve the page with")
    def test_the_page_is_served_packed_and_a_second_start_serves_beside_the_first(self) -> None:
        subprocess.run(["bash", str(self.tree / "tools" / "game.sh"), "page"], check=True)
        opened = self.work / "opened"
        for opener in ("open", "xdg-open"):
            program(self.work / "bin" / opener, f'#!/bin/sh\necho "{opener} $1" > "{opened}"\n')
        # As on the Mac the player plays on, whose program for this is `open`.
        path = f"{self.work / 'bin'}{os.pathsep}{os.environ['PATH']}"
        environment = {**os.environ, "PATH": path, "NAPPY_PLATFORM": "darwin"}

        def start(*words: str) -> tuple[subprocess.Popen[str], str]:
            running = subprocess.Popen(
                [sys.executable, str(self.tree / "tools" / "game_run.py"), "serve", "--no-build", *words],
                env=environment,
                stdout=subprocess.PIPE,
                text=True,
            )
            self.addCleanup(running.wait, 30)
            self.addCleanup(running.stdout.close)  # type: ignore[union-attr]
            self.addCleanup(running.terminate)
            assert running.stdout is not None
            return running, running.stdout.readline().split()[-1]

        first, address = start("--open", "--day", "6")
        _, other = start()
        self.assertRegex(address, r"^http://127\.0\.0\.1:\d+/\?day=6$")
        self.assertNotEqual(address.split("/")[2], other.split("/")[2])
        for one in (address, other):
            with urllib.request.urlopen(one, timeout=30) as answer:
                self.assertEqual(answer.headers["content-encoding"], "gzip")
                self.assertEqual(gzip.decompress(answer.read()).decode(), PAGE)
        for _ in range(100):
            if opened.exists() and opened.read_text():
                break
            time.sleep(0.05)
        self.assertEqual(opened.read_text().strip(), f"open {address}")
        # An address that is none is not found, and the server goes on.
        with self.assertRaises(urllib.error.HTTPError) as none:
            urllib.request.urlopen(f"{address.split('/?')[0]}//", timeout=30)
        self.assertEqual(none.exception.code, 404)
        none.exception.close()
        with urllib.request.urlopen(address, timeout=30) as answer:
            self.assertEqual(answer.status, 200)
        # Ended from outside, it takes its server with it.
        first.terminate()
        self.assertEqual(first.wait(30), 0)
        with self.assertRaises(urllib.error.URLError):
            urllib.request.urlopen(address, timeout=5)

    def test_shot_hands_the_walk_and_the_words_to_look_and_writes_a_webp(self) -> None:
        said = self.work / "said"
        program(
            self.work / "bin" / "node",
            f"""
            #!{sys.executable}
            import sys
            from pathlib import Path
            from PIL import Image
            if sys.argv[1] == "--version":
                print("v22.0.0")
                raise SystemExit
            Path({str(said)!r}).write_text("\\n".join(sys.argv[1:]))
            Image.new("RGB", (8, 6), "red").save(sys.argv[sys.argv.index("--picture") + 1])
            """,
        )
        program(self.work / "bin" / "chrome", "#!/bin/sh\n")
        out = self.work / "still.webp"
        typed = "shot still.webp 4 --seed 7 --walk 2s3e --touch"
        environment = {
            **os.environ,
            "PATH": f"{self.work / 'bin'}{os.pathsep}{os.environ['PATH']}",
            "NAPPY_CHROME": str(self.work / "bin" / "chrome"),
            "RESOLUTION": "720x1280",
        }
        done = subprocess.run(
            [sys.executable, str(self.tree / "tools" / "game_run.py"), *typed.split()],
            cwd=self.work,
            env=environment,
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(out.read_bytes()[8:12], b"WEBP")
        self.assertEqual(builds(self.tree), 1)
        words = said.read_text().split("\n")

        def after(flag: str) -> str:
            return words[words.index(flag) + 1]

        self.assertEqual(Path(words[0]).name, "look.mjs")
        self.assertEqual(after("--query"), "seed=7&touch=1&no-title=1")
        self.assertEqual(after("--walk"), "ArrowDown:2000,ArrowRight:2000")
        self.assertEqual(after("--size"), "720x1280")
        self.assertTrue({"--touch", "--game-time", "--bare"} <= set(words))


if __name__ == "__main__":
    unittest.main()
