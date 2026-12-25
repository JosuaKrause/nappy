#!/usr/bin/env python3
"""Tests for tools/evidence_picture.py: the formats it writes, the crop and what it refuses."""

from __future__ import annotations

import contextlib
import io
import sys
import tempfile
import unittest
from collections.abc import Iterator
from pathlib import Path
from unittest import mock

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_evidence_folders
import evidence_picture


def run_main(args: list[str]) -> tuple[int, str, str]:
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        try:
            code = evidence_picture.main(args)
        except SystemExit as stop:
            code = int(stop.code or 0)
    return code, out.getvalue(), err.getvalue()


@contextlib.contextmanager
def source() -> Iterator[tuple[Path, Path]]:
    """A scratch folder holding a 40x20 PNG, red on its left half and blue on its right."""
    with tempfile.TemporaryDirectory() as raw:
        folder = Path(raw)
        picture = Image.new("RGB", (40, 20), (255, 0, 0))
        picture.paste((0, 0, 255), (20, 0, 40, 20))
        picture.save(folder / "frame.png")
        yield folder, folder / "frame.png"


class EvidencePictureTests(unittest.TestCase):
    def test_a_still_is_webp_of_quality_90(self) -> None:
        with source() as (folder, frame):
            with mock.patch.object(Image.Image, "save", autospec=True) as save:
                evidence_picture.save_still(Image.new("RGB", (4, 4)), folder / "a.webp")
            self.assertEqual(save.call_args.args[2], "WEBP")
            self.assertEqual(save.call_args.kwargs["quality"], 90)
            code, out, err = run_main([str(frame), str(folder / "a.webp")])
            self.assertEqual(code, 0, err)
            self.assertIn("40x20", out)
            with Image.open(folder / "a.webp") as written:
                self.assertEqual((written.format, written.size), ("WEBP", (40, 20)))

    def test_png_is_asked_for_and_keeps_the_pixels(self) -> None:
        with source() as (folder, frame):
            code, _, err = run_main(["--png", str(frame), str(folder / "a.png")])
            self.assertEqual(code, 0, err)
            with Image.open(folder / "a.png") as written, Image.open(frame) as original:
                self.assertEqual(written.format, "PNG")
                self.assertEqual(written.tobytes(), original.tobytes())

    def test_a_crop_keeps_the_named_part(self) -> None:
        with source() as (folder, frame):
            code, _, err = run_main(["--png", "--crop", "20,0,10,5", str(frame), str(folder / "a.png")])
            self.assertEqual(code, 0, err)
            with Image.open(folder / "a.png") as written:
                self.assertEqual(written.size, (10, 5))
                self.assertEqual(written.convert("RGB").getpixel((0, 0)), (0, 0, 255))

    def test_refusals_write_nothing(self) -> None:
        with source() as (folder, frame):
            out = str(folder / "a.webp")
            for args in (
                [str(frame), str(folder / "a.png")],
                ["--png", str(frame), out],
                [str(frame), str(folder / "a.jpg")],
                [str(folder / "none.png"), out],
                ["--crop", "1,2,3", str(frame), out],
                ["--crop", "0,0,0,5", str(frame), out],
                ["--bogus", str(frame), out],
                [str(frame)],
            ):
                with self.subTest(args=args):
                    code, _, err = run_main(args)
                    self.assertEqual(code, 2, err)
                    self.assertIn("usage: tools/evidence_picture.py", err)
            code, _, err = run_main(["--crop", "30,0,20,5", str(frame), out])
            self.assertEqual(code, 1)
            self.assertIn("leaves", err)
            self.assertEqual(sorted(path.name for path in folder.iterdir()), ["frame.png"])

    def test_the_source_is_never_written_over(self) -> None:
        with source() as (_, frame):
            before = frame.read_bytes()
            code, _, _ = run_main(["--png", str(frame), str(frame)])
            self.assertEqual(code, 2)
            self.assertEqual(frame.read_bytes(), before)

    def test_a_picture_over_its_cap_is_written_and_warned_of(self) -> None:
        with source() as (folder, frame), mock.patch.object(check_evidence_folders, "STILL_MAX_BYTES", 10):
            code, _, err = run_main([str(frame), str(folder / "a.webp")])
            self.assertEqual(code, 0)
            self.assertIn("over the 10-byte cap of a still", err)
            self.assertTrue((folder / "a.webp").is_file())

    def test_help_is_printed(self) -> None:
        for flag in ("--help", "-h"):
            code, out, _ = run_main([flag])
            self.assertEqual(code, 0)
            self.assertIn("usage: tools/evidence_picture.py", out)


if __name__ == "__main__":
    unittest.main()
