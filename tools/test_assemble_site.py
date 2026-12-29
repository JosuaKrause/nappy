#!/usr/bin/env python3
"""A dry run of tools/assemble-site.py: the deploy's layout of the Pages site, on stand-in builds.

Each build is a directory with an `index.html` at its top naming a file beside it by a relative path,
as `build/web/` is left by the recipe of either game, made in $TMPDIR, so the layout, the forwarding
pages, the going back of the root and the refusals are checked without a build or a deploy.
"""

from __future__ import annotations

import importlib.util
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from types import ModuleType

TOOLS = Path(__file__).resolve().parent


def load(name: str, file: str) -> ModuleType:
    spec = importlib.util.spec_from_file_location(name, TOOLS / file)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


site = load("assemble_site", "assemble-site.py")


class AssembleSiteTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.card = self.root / "social-card.png"
        self.card.write_bytes(b"png")

    def export(self, tag: str) -> Path:
        directory = self.root / tag
        (directory / tag).mkdir(parents=True)
        (directory / tag / "index.pck").write_text(tag)
        (directory / "index.html").write_text(
            f'<!DOCTYPE html><html><head><meta charset="utf-8"></head>'
            f'<body><script src="{tag}/index.js"></script></body></html>'
        )
        return directory

    def run_tool(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(TOOLS / "assemble-site.py"), *args], capture_output=True, text=True)

    def test_the_release_is_at_the_root_and_main_under_rc(self) -> None:
        out = self.root / "site"
        result = self.run_tool(
            "--release", str(self.export("v0.30.0")),
            "--main", str(self.export("v0.30.0-4-gab12cd3")),
            "--social-card", str(self.card),
            "--out", str(out),
        )  # fmt: skip
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((out / "v0.30.0" / "index.pck").read_text(), "v0.30.0")
        self.assertEqual((out / "rc" / "v0.30.0-4-gab12cd3" / "index.pck").read_text(), "v0.30.0-4-gab12cd3")
        self.assertIn('src="v0.30.0-4-gab12cd3/index.js"', (out / "rc" / "index.html").read_text())
        self.assertEqual((out / "social-card.png").read_bytes(), b"png")

    def test_the_root_page_forwards_rc_1_before_anything_else_in_its_head(self) -> None:
        out = self.root / "site"
        site.assemble(self.export("v0.30.0"), self.export("v0.30.0-4-gab12cd3"), self.card, out)
        root_page = (out / "index.html").read_text()
        self.assertIn("<head><script>if (new URLSearchParams(location.search).get('rc') === '1')", root_page)
        self.assertIn("location.replace('rc/' + location.search + location.hash)", root_page)
        self.assertNotIn("URLSearchParams", (out / "rc" / "index.html").read_text(), "only the root forwards")

    def test_with_no_build_of_main_rc_forwards_to_the_root_without_the_rc_parameter(self) -> None:
        out = self.root / "site"
        site.assemble(self.export("v0.30.0"), None, self.card, out)
        page = (out / "rc" / "index.html").read_text()
        self.assertIn("query.delete('rc')", page, "keeping rc=1 would send the page straight back here")
        self.assertIn("location.replace('../'", page)
        self.assertIn("get('rc') === '1'", (out / "index.html").read_text(), "the root still forwards")

    def test_refuses_an_export_without_a_page_a_used_out_dir_and_a_missing_card(self) -> None:
        release = self.export("v0.30.0")
        with self.assertRaises(site.AssembleError):
            site.assemble(self.root / "nothing", None, self.card, self.root / "a")
        used = self.root / "used"
        used.mkdir()
        (used / "old.txt").write_text("x")
        with self.assertRaises(site.AssembleError):
            site.assemble(release, None, self.card, used)
        with self.assertRaises(site.AssembleError):
            site.assemble(release, None, self.root / "no-card.png", self.root / "b")

    def test_refuses_a_page_whose_head_cannot_be_found_once(self) -> None:
        release = self.export("v0.30.0")
        (release / "index.html").write_text("<html><body>no head</body></html>")
        with self.assertRaises(site.AssembleError):
            site.assemble(release, None, self.card, self.root / "site")

    def test_a_failed_build_of_main_on_a_push_that_moved_the_root_publishes_the_root_alone(self) -> None:
        """The deploy hands in main's directory whether or not it built; a failed build has none to
        download, so on a push that moved the root, its release is laid out with rc/ forwarding."""
        for build in ("failure", "cancelled", "skipped"):
            out = self.root / f"site-{build}"
            result = self.run_tool(
                "--release", str(self.export(f"v0.29.2-{build}")),
                "--main", str(self.root / "never-downloaded"),
                "--main-build", build,
                "--root-moved",
                "--social-card", str(self.card),
                "--out", str(out),
            )  # fmt: skip
            self.assertEqual(result.returncode, 0, f"{build}: {result.stderr}")
            self.assertEqual((out / f"v0.29.2-{build}" / "index.pck").read_text(), f"v0.29.2-{build}")
            self.assertIn("query.delete('rc')", (out / "rc" / "index.html").read_text(), "rc/ forwards to the root")
            self.assertIn("published without it", result.stdout, "the notice the deploy's summary carries")

    def test_a_failed_build_of_main_on_a_push_that_left_the_root_publishes_nothing(self) -> None:
        """The root is the one already live, so the working /rc/ stays rather than a forward."""
        out = self.root / "site"
        for build in ("failure", "cancelled", "skipped"):
            result = self.run_tool(
                "--release", str(self.export(f"v0.29.2-{build}")),
                "--main", str(self.root / "never-downloaded"),
                "--main-build", build,
                "--social-card", str(self.card),
                "--out", str(out),
            )  # fmt: skip
            self.assertEqual(result.returncode, 1, build)
            self.assertIn("nothing new is published", result.stderr, build)
            self.assertFalse(out.exists(), f"{build}: nothing is laid out to upload")

    def test_a_build_of_main_that_built_is_laid_out_whether_or_not_the_root_moved(self) -> None:
        main = self.root / "main"
        for moved in (True, False):
            self.assertEqual(site.main_to_lay_out(main, "success", moved), (main, None))
            self.assertEqual(site.main_to_lay_out(None, "success", moved), (None, None), "none was handed in")

    def site_of(self, name: str, *more: str) -> tuple[subprocess.CompletedProcess[str], Path]:
        """The site with v0.30.0 at the root and main under rc/, and whatever else `more` hands in."""
        out = self.root / name
        for tag in ("v0.30.0", "v0.30.0-4-gab12cd3"):
            if not (self.root / tag).exists():
                self.export(tag)
        return self.run_tool(
            "--release", str(self.root / "v0.30.0"),
            "--main", str(self.root / "v0.30.0-4-gab12cd3"),
            "--social-card", str(self.card),
            "--out", str(out),
            *more,
        ), out  # fmt: skip

    def test_rc_next_forwards_to_rc_with_its_query_whether_or_not_main_built(self) -> None:
        _, out = self.site_of("site")
        forward = "location.replace('../' + location.search + location.hash)"
        self.assertIn(forward, (out / "rc" / "next" / "index.html").read_text())
        alone = self.root / "alone"
        site.assemble(self.root / "v0.30.0", None, self.card, alone)
        self.assertIn(forward, (alone / "rc" / "next" / "index.html").read_text())

    def test_a_build_of_main_with_a_next_of_its_own_is_refused(self) -> None:
        main = self.export("v0.30.0-4-gab12cd3")
        (main / "next").mkdir()
        with self.assertRaises(site.AssembleError):
            site.assemble(self.export("v0.30.0"), main, self.card, self.root / "site")

    # What is laid beside the two builds: the word that hands it in, and its folder of the site.
    BESIDE = (("--trial", "rc/trial"), ("--old", "old"))

    def test_what_is_laid_beside_goes_under_a_folder_of_its_own_and_leaves_the_builds_as_they_are(self) -> None:
        pages = self.root / "built"
        (pages / "sub").mkdir(parents=True)
        (pages / "index.html").write_text("start")
        (pages / "sub" / "walk.wasm").write_bytes(b"wasm")
        for word, folder in self.BESIDE:
            with self.subTest(word):
                result, out = self.site_of(f"site{word}", word, str(pages))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual((out / folder / "index.html").read_text(), "start", "as it was built, no forward")
                self.assertEqual((out / folder / "sub" / "walk.wasm").read_bytes(), b"wasm")
                main_page = self.root / "v0.30.0-4-gab12cd3" / "index.html"
                self.assertEqual((out / "rc" / "index.html").read_text(), main_page.read_text())

    def test_what_is_laid_beside_and_cannot_be_holds_nothing_back(self) -> None:
        for word, folder in self.BESIDE:
            with self.subTest(word):
                result, out = self.site_of(f"site{word}", word, str(self.root / "nowhere"))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("left out", result.stdout)
                self.assertTrue((out / "rc" / "index.html").is_file())
                self.assertFalse((out / folder).exists())

    def test_a_release_with_an_old_folder_of_its_own_keeps_it_and_says_so(self) -> None:
        release = self.export("v0.30.0")
        (release / "old").mkdir()
        (release / "old" / "its.txt").write_text("its own")
        result, out = self.site_of("site", "--old", str(self.export("v0.29.2")))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("left out", result.stdout)
        self.assertEqual((out / "old" / "its.txt").read_text(), "its own")

    def test_with_no_build_of_main_the_old_game_is_laid_out_and_the_trials_are_not(self) -> None:
        pages = self.root / "built"
        pages.mkdir()
        (pages / "index.html").write_text("start")
        out = self.root / "site"
        result = self.run_tool(
            "--release", str(self.export("v0.30.0")),
            "--main", str(self.root / "never-downloaded"),
            "--main-build", "failure",
            "--root-moved",
            "--trial", str(pages),
            "--old", str(pages),
            "--social-card", str(self.card),
            "--out", str(out),
        )  # fmt: skip
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((out / "old" / "index.html").read_text(), "start")
        self.assertIn("query.delete('rc')", (out / "rc" / "index.html").read_text(), "rc/ still forwards to the root")
        self.assertFalse((out / "rc" / "trial").exists())

    def test_the_root_goes_back_to_an_earlier_release_and_forward_again_with_nothing_else_changed(self) -> None:
        """The going back is the root's build alone: main and the old game stand where they stood."""
        old = self.export("v0.29.2")
        sites = []
        for number, root in enumerate(("v0.30.0", "v0.29.2", "v0.30.0")):
            if not (self.root / root).exists():
                self.export(root)
            out = self.root / f"deploy-{number}"
            main = self.root / "main" if (self.root / "main").exists() else self.export("main")
            result = self.run_tool(
                "--release", str(self.root / root), "--main", str(main), "--old", str(old),
                "--social-card", str(self.card), "--out", str(out),
            )  # fmt: skip
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(f'src="{root}/index.js"', (out / "index.html").read_text())
            sites.append(out)
        for out in sites:
            self.assertEqual((out / "old" / "v0.29.2" / "index.pck").read_text(), "v0.29.2")
            self.assertEqual((out / "rc" / "main" / "index.pck").read_text(), "main")
        self.assertEqual((sites[0] / "index.html").read_text(), (sites[2] / "index.html").read_text())

    def test_a_refusal_exits_non_zero_with_its_reason(self) -> None:
        result = self.run_tool(
            "--release", str(self.root / "nothing"), "--social-card", str(self.card), "--out", str(self.root / "s")
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("refusing: the release build", result.stderr)


if __name__ == "__main__":
    unittest.main()
