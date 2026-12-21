#!/usr/bin/env python3
"""Tests of tools/render_models.py's table and its command line. No Blender and no Godot runs."""

from __future__ import annotations

import fnmatch
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import render_models as models

ROOT = models.ROOT
# Under art/illustrated/ and not rendered from a model by a script: generated pictures.
NOT_MODELLED = ("roof-equipment/*", "svg-transfer/*")


def tracked(*paths: str) -> list[str]:
    """What the index holds, so a sparse checkout answers as a full one."""
    done = subprocess.run(["git", "ls-files", "--", *paths], cwd=ROOT, capture_output=True, text=True, check=True)
    return done.stdout.splitlines()


class TableTests(unittest.TestCase):
    def test_every_script_is_there(self) -> None:
        scripts = {step.script for family in models.FAMILIES for step in family.steps}
        self.assertEqual(set(tracked(*scripts)), scripts)

    def test_every_picture_a_family_holds_is_in_the_membership_file(self) -> None:
        text = (ROOT / "assets/atlases/membership.json").read_text(encoding="utf-8")
        members = {
            member
            for group in json.loads(text)["groups"].values()
            for key in ("members", "members_png", "members_svg")
            for member in group.get(key, [])
        }
        pictures = [name.removeprefix("art/illustrated/") for name in tracked("art/illustrated/*.png")]
        for family in models.FAMILIES:
            for pattern in family.owns:
                held = fnmatch.filter(pictures, pattern)
                self.assertTrue(held, f"{family.name} holds nothing under {pattern}")
                for name in held:
                    # A transfer is named in the membership file by the SVG it stands in for.
                    svg = f"art/{name.removeprefix('svg-transfer/').removesuffix('.png')}.svg"
                    self.assertTrue(f"art/illustrated/{name}" in members or svg in members, f"{name} is in no group")

    def test_every_modelled_picture_has_one_family(self) -> None:
        pictures = [name.removeprefix("art/illustrated/") for name in tracked("art/illustrated/*.png")]
        for name in pictures:
            holders = [f.name for f in models.FAMILIES if any(fnmatch.fnmatch(name, p) for p in f.owns)]
            if holders or any(fnmatch.fnmatch(name, p) for p in NOT_MODELLED):
                self.assertLessEqual(len(holders), 1, name)
                continue
            self.fail(f"{name} is in no family")

    def test_names_are_unique(self) -> None:
        names = [family.name for family in models.FAMILIES]
        self.assertEqual(len(names), len(set(names)))

    def test_chosen_keeps_the_table_order_and_refuses_the_unknown(self) -> None:
        self.assertEqual([f.name for f in models.chosen(["stroller", "guard"], False)], ["guard", "stroller"])
        self.assertEqual(models.chosen([], True), list(models.FAMILIES))
        for names, every in ((["nobody"], False), (["guard", "nobody"], False), (["guard"], True), (["g*"], False)):
            with self.assertRaises(ValueError):
                models.chosen(names, every)


class CommandLineTests(unittest.TestCase):
    def run_tool(self, *args: str) -> subprocess.CompletedProcess[str]:
        # A Blender that is not there: any path that reached a render would exit 127.
        environment = {"PATH": "/usr/bin:/bin", "BLENDER": "/nonexistent/blender"}
        script = str(ROOT / "tools/render_models.py")
        return subprocess.run(
            [sys.executable, script, *args], cwd=ROOT, env=environment, capture_output=True, text=True, check=False
        )

    def test_help_and_the_list_do_no_work(self) -> None:
        for args in (("--help",), ("-h",), ()):
            done = self.run_tool(*args)
            self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("street-fixtures", self.run_tool().stdout)

    def test_what_it_does_not_know_is_refused(self) -> None:
        for args in (("nobody",), ("--nothing",), ("guard", "nobody"), ("--chec", "guard"), ("--check",)):
            done = self.run_tool(*args)
            self.assertEqual(done.returncode, 2, f"{args}: {done.stdout}{done.stderr}")


class CompareTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.made, self.art = Path(temporary.name) / "made", Path(temporary.name) / "art"
        for folder in (self.made / "one", self.art / "one", self.art / "long-shadows"):
            folder.mkdir(parents=True)
        self.family = models.Family("one", "", (), (), ("one/*.png",))
        (self.art / models.SHADOWS_JSON).write_text('{\n "length": 0.5,\n "one": {\n  "a": 1\n }\n}\n')

    def picture(self, folder: Path, name: str, red: int, level: int = 6) -> None:
        image = Image.new("RGBA", (2, 2), (0, 0, 0, 255))
        image.putpixel((0, 0), (red, 0, 0, 255))
        image.save(folder / "one" / name, compress_level=level)

    def test_it_counts_pixels_and_installs_only_what_differs(self) -> None:
        for name, made, kept in (("same.png", 1, 1), ("moved.png", 9, 1)):
            self.picture(self.made, name, made)
            self.picture(self.art, name, kept)
        self.picture(self.made, "packed.png", 1, level=0)
        self.picture(self.art, "packed.png", 1)
        self.picture(self.made, "new.png", 1)
        self.picture(self.art, "gone.png", 1)
        entries: dict[str, object] = {"one": {"a": 2}}
        found = models.compare(self.family, self.made, entries, self.art)
        self.assertEqual(found.changed, [("one/moved.png", "1 pixels, by at most 8 of 255")])
        self.assertEqual(found.other_bytes, ["one/packed.png"])
        self.assertEqual((found.new, found.not_made, found.entries), (["one/new.png"], ["one/gone.png"], ["one"]))
        packed = (self.art / "one/packed.png").read_bytes()
        self.assertEqual(models.install(found, self.made, entries, self.art), 3)
        self.assertEqual((self.art / "one/packed.png").read_bytes(), packed)
        self.assertTrue((self.art / "one/gone.png").is_file())
        self.assertEqual(
            (self.art / models.SHADOWS_JSON).read_text(), '{\n "length": 0.5,\n "one": {\n  "a": 2\n }\n}\n'
        )


if __name__ == "__main__":
    unittest.main()
