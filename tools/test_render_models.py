#!/usr/bin/env python3
"""Tests of tools/render_models.py's table and its command line. No Blender and no Godot runs."""

from __future__ import annotations

import ast
import contextlib
import fnmatch
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

from PIL import Image, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
import render_models as models

ROOT = models.ROOT
# Under art/illustrated/ and not rendered from a model by a script: generated pictures.
NOT_MODELLED = ("roof-equipment/*", "svg-transfer/*")


def tracked(*paths: str) -> list[str]:
    """What the index holds, so a sparse checkout answers as a full one."""
    done = subprocess.run(["git", "ls-files", "--", *paths], cwd=ROOT, capture_output=True, text=True, check=True)
    return done.stdout.splitlines()


def indexed(path: str) -> bytes:
    """A tracked file's bytes out of the index, so a sparse checkout answers as a full one."""
    done = subprocess.run(["git", "cat-file", "blob", f":{path}"], cwd=ROOT, capture_output=True, check=True)
    return done.stdout


class TableTests(unittest.TestCase):
    def test_a_wreck_is_named_for_the_way_its_model_is_turned(self) -> None:
        # The model turns each wreck's end view 90 degrees one way or the other from heading east (`KINDS`, read from
        # the script's source since it imports Blender), and the installed picture of that way is that render.
        script = "docs/evidence/brisk-toad-blender-crashed-cars-2026-12-14/burnt_out_cars.py"
        kinds = next(
            node.value
            for node in ast.parse(indexed(script)).body
            if isinstance(node, ast.Assign) and ast.unparse(node.targets[0]) == "KINDS"
        )
        assert isinstance(kinds, ast.Dict)
        for key, kind in zip(kinds.keys, kinds.values, strict=True):
            assert key is not None and isinstance(kind, ast.Call)
            name, way = ast.literal_eval(key), {90.0: "north", -90.0: "south"}[ast.literal_eval(kind.args[1])]
            renders = f"docs/evidence/{models.REAL_SIZE}/models/1.90/burnt_out_cars"
            rendered = Image.open(io.BytesIO(indexed(f"{renders}/burnt_out_car_vertical_{name}.png")))
            installed = Image.open(ROOT / f"art/illustrated/event-vehicles/burnt_out_car_{name}_{way}.png")
            differ = ImageChops.difference(rendered.convert("RGBA"), installed.convert("RGBA"))
            self.assertIsNone(differ.getbbox(alpha_only=False), f"burnt_out_car_{name}_{way} is not its end")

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
        self.assertIn("noise", self.run_tool("--help").stdout)

    def test_what_it_does_not_know_is_refused(self) -> None:
        for args in (("nobody",), ("--nothing",), ("guard", "nobody"), ("--chec", "guard"), ("--check",)):
            done = self.run_tool(*args)
            self.assertEqual(done.returncode, 2, f"{args}: {done.stdout}{done.stderr}")


# A Blender that writes, into the step's --out, the pictures FAKE_MAKES names and exits FAKE_EXIT.
FAKE_BLENDER = """#!{python}
import os, sys
from pathlib import Path
from PIL import Image
out = Path(sys.argv[sys.argv.index("--out") + 1])
out.mkdir(parents=True, exist_ok=True)
for name in os.environ["FAKE_MAKES"].split():
    Image.new("RGBA", (2, 2), (9, 0, 0, 255)).save(out / name)
sys.exit(int(os.environ.get("FAKE_EXIT", "0")))
"""


class RunTests(unittest.TestCase):
    """Whole calls of the tool over a made-up repository, with a fake Blender and a fake bake."""

    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        # A failed render keeps its scratch folder for the person who ran it: here that folder is
        # made inside the test's own, so it goes with the test.
        self.scratch_parent = Path(temporary.name) / "tmp"
        self.scratch_parent.mkdir()
        redirect = unittest.mock.patch.object(tempfile, "tempdir", str(self.scratch_parent))
        redirect.start()
        self.addCleanup(redirect.stop)
        self.root = Path(temporary.name) / "repository"
        self.elsewhere = Path(temporary.name) / "elsewhere"
        self.art = self.root / "art/illustrated/one"
        for folder in (self.art, self.root / "tools", self.elsewhere):
            folder.mkdir(parents=True)
        for name in ("a.png", "b.png"):
            Image.new("RGBA", (2, 2), (1, 0, 0, 255)).save(self.art / name)
        self.installed = self.pictures()
        (self.root / "script.py").write_text("")
        self.executable(self.elsewhere / "blender", FAKE_BLENDER.format(python=sys.executable))
        self.executable(self.root / "tools/bake-atlases.sh", "#!/bin/sh\ntouch baked\n")
        step = models.Blender("script.py", ("--out", "{work}/one"))
        family = models.Family("one", "", (step,), (models.Take("one/*.png", "one"),), ("one/*.png",))
        for name, value in (("ROOT", self.root), ("FAMILIES", (family,)), ("headroom", lambda _w, _c: True)):
            patch = unittest.mock.patch.object(models, name, value)
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(self.elsewhere)

    def executable(self, path: Path, text: str) -> None:
        path.write_text(text)
        path.chmod(0o755)

    def pictures(self) -> dict[str, bytes]:
        return {path.name: path.read_bytes() for path in self.art.iterdir()}

    def call(self, *args: str, makes: str = "a.png b.png", status: int = 0) -> tuple[int, str]:
        environment = {"BLENDER": "./blender", "FAKE_MAKES": makes, "FAKE_EXIT": str(status)}
        said = io.StringIO()
        with (
            unittest.mock.patch.dict(os.environ, environment),
            contextlib.redirect_stdout(said),
            contextlib.redirect_stderr(said),
        ):
            return models.main([*args, "one"]), said.getvalue()

    def test_a_whole_render_is_installed_and_baked_from_relative_paths(self) -> None:
        status, said = self.call("--scratch", "out")
        self.assertEqual(status, 0, said)
        self.assertNotEqual(self.pictures(), self.installed)
        self.assertTrue((self.root / "baked").is_file())
        self.assertTrue((self.elsewhere / "out").is_dir())

    def test_an_earlier_runs_pictures_are_never_installed(self) -> None:
        self.call("--scratch", "out", "--check")
        # What an older version of the tool left straight under the scratch folder, too.
        (self.elsewhere / "out/one").mkdir(exist_ok=True)
        for name in ("a.png", "b.png"):
            Image.new("RGBA", (2, 2), (7, 0, 0, 255)).save(self.elsewhere / "out/one" / name)
        status, said = self.call("--scratch", "out", makes="")
        self.assertNotEqual(status, 0, said)
        self.assertEqual(self.pictures(), self.installed)

    def test_a_partial_or_stopped_render_installs_and_bakes_nothing(self) -> None:
        for makes, code in (("a.png", 0), ("a.png", 1), ("a.png b.png", -9)):
            status, said = self.call(makes=makes, status=code)
            self.assertNotEqual(status, 0, said)
            self.assertEqual(self.pictures(), self.installed, said)
            self.assertFalse((self.root / "baked").exists(), said)
            if makes == "a.png":
                self.assertIn("one/b.png", said)

    def test_a_stopped_call_removes_the_folder_it_made(self) -> None:
        for stop in (KeyboardInterrupt, SystemExit):
            with (
                unittest.mock.patch.object(models.Runner, "run", side_effect=stop),
                self.assertRaises(stop),
            ):
                self.call()
            self.assertEqual(list(self.scratch_parent.iterdir()), [])

    def test_a_call_refused_for_disk_room_removes_the_folder_it_made(self) -> None:
        with unittest.mock.patch.object(models, "headroom", lambda _w, _c: False):
            status, said = self.call()
        self.assertEqual(status, 1, said)
        self.assertEqual(list(self.scratch_parent.iterdir()), [])

    def test_a_failed_check_does_not_say_nothing_differs(self) -> None:
        status, said = self.call("--check", status=1)
        self.assertNotEqual(status, 0)
        self.assertNotIn("none", said)
        self.assertIn("not compared: one", said)


class WrapperTests(unittest.TestCase):
    def test_the_entry_point_stays_where_the_command_was_typed(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            shim = Path(temporary) / "uv"
            shim.write_text('#!/bin/sh\npwd\nprintf "%s\\n" "$@"\n')
            shim.chmod(0o755)
            done = subprocess.run(
                [str(ROOT / "tools/render-models.sh"), "--scratch", "out"],
                cwd=temporary,
                env={"PATH": f"{temporary}:/usr/bin:/bin"},
                capture_output=True,
                text=True,
                check=True,
            )
            said = done.stdout.splitlines()
            self.assertEqual(Path(said[0]).resolve(), Path(temporary).resolve())
            self.assertIn(str(ROOT / "tools/render_models.py"), said)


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

    def test_a_table_goes_to_its_own_path_where_it_differs(self) -> None:
        repository = self.made.parent / "repository"
        art, kept = repository / models.ART, repository / "assets/hands.json"
        for folder in (art, kept.parent, self.made.parent / "work"):
            folder.mkdir(parents=True)
        kept.write_text("[1]")
        family = models.Family("one", "", (), (), (), tables=(models.Table("hands.json", "assets/hands.json"),))
        work = self.made.parent / "work"
        self.assertEqual(models.gather(family, work)[2], ["assets/hands.json, from hands.json"])
        for written, differs in (("[1]", []), ("[2]", ["assets/hands.json"])):
            (work / "hands.json").write_text(written)
            made, entries, missing = models.gather(family, work)
            found = models.compare(family, made, entries, art)
            self.assertEqual((missing, found.tables, found.same()), ([], differs, not differs))
        self.assertEqual(models.install(found, made, entries, art), 1)
        self.assertEqual(kept.read_text(), "[2]")

    def test_a_renderers_noise_is_named_and_left_alone_and_a_step_more_is_a_difference(self) -> None:
        pixels, levels = models.NOISE_PIXELS, models.NOISE_LEVELS
        for name, count, by in (
            ("noise.png", pixels, levels),
            ("wide.png", pixels + 1, levels),
            ("far.png", 1, levels + 1),
        ):
            kept = Image.new("RGBA", (pixels, 2), (100, 100, 100, 255))
            made = kept.copy()
            for k in range(count):
                made.putpixel((k % pixels, k // pixels), (100, 100, 100 + by, 255))
            kept.save(self.art / "one" / name)
            made.save(self.made / "one" / name)
        installed = (self.art / "one/noise.png").read_bytes()
        found = models.compare(self.family, self.made, {}, self.art)
        self.assertEqual([name for name, _how in found.noise], ["one/noise.png"])
        self.assertEqual([name for name, _how in found.changed], ["one/far.png", "one/wide.png"])
        self.assertEqual(models.install(found, self.made, {}, self.art), 2)
        self.assertEqual((self.art / "one/noise.png").read_bytes(), installed)
        for name in ("wide.png", "far.png"):
            (self.made / "one" / name).unlink()
            (self.art / "one" / name).unlink()
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            alone = models.compare(self.family, self.made, {}, self.art)
            models.report(alone)
        self.assertTrue(alone.same())
        self.assertIn(f"one/noise.png: {pixels} pixels, by at most {levels} of 255", said.getvalue())


if __name__ == "__main__":
    unittest.main()
