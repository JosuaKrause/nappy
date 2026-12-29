#!/usr/bin/env python3
"""Tests for tools/glance_sheet.py: what a glance leaves of a picture, how a sheet is laid out and what is refused."""

from __future__ import annotations

import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

import glance_sheet

INK = (0, 0, 0, 255)


def run_main(args: list[str]) -> tuple[int, str, str]:
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        try:
            code = glance_sheet.main(args)
        except SystemExit as stop:
            code = int(stop.code or 0)
    return code, out.getvalue(), err.getvalue()


def bars(width: int) -> Image.Image:
    """Black bars `width` px wide with white gaps as wide, on a 120x120 picture."""
    picture = Image.new("RGB", (120, 120), "white")
    for x in range(0, 120, 2 * width):
        picture.paste("black", (x, 0, x + width, 120))
    return picture


def contrast(picture: Image.Image) -> int:
    """The span from the darkest to the lightest gray along the picture's middle, its edges left out."""
    low, high = picture.convert("L").crop((40, 60, 80, 61)).getextrema()
    assert isinstance(low, int) and isinstance(high, int)
    return high - low


class GlanceSheetTests(unittest.TestCase):
    def test_a_glance_loses_thin_bars_and_keeps_heavy_ones(self) -> None:
        # At 3 px to a CSS px: bars of 2 CSS px and of 7.
        self.assertLess(contrast(glance_sheet.blurred(bars(6), 3)), 30)
        self.assertGreater(contrast(glance_sheet.blurred(bars(21), 3)), 150)

    def test_small_has_one_pixel_for_each_css_px_of_the_smallest_phone(self) -> None:
        found = glance_sheet.small(bars(1).resize((390, 390)), 3)
        self.assertEqual(found.size, (390, 390))
        # 390 px are 130 CSS px of the phone the picture is for and 120 of the smallest: a pixel is 3.25 px wide.
        edges = sum(found.getpixel((x, 5)) != found.getpixel((x + 1, 5)) for x in range(389))
        self.assertLessEqual(edges, 119)

    def test_a_sheet_has_a_row_per_ground_and_the_picture_alone_on_it(self) -> None:
        picture = Image.new("RGBA", (30, 12), INK)
        sheet = glance_sheet.sheet_of(picture, 1, ("ffffff", "102030"), gray=False)
        cell = (30 + 2 * glance_sheet.MARGIN, 12 + 2 * glance_sheet.MARGIN)
        self.assertEqual(sheet.size, (cell[0] * 3, cell[1] * 2))
        self.assertEqual(sheet.getpixel((0, 0)), (255, 255, 255))
        self.assertEqual(sheet.getpixel((0, cell[1])), (0x10, 0x20, 0x30))
        self.assertEqual(sheet.getpixel((cell[0] // 2, cell[1] // 2)), (0, 0, 0))

    def test_gray_adds_the_small_and_the_blurred_one_without_color(self) -> None:
        sheet = glance_sheet.sheet_of(Image.new("RGBA", (20, 20), (255, 0, 0, 255)), 1, ("ffffff",), gray=True)
        cell = 20 + 2 * glance_sheet.MARGIN
        self.assertEqual(sheet.width, cell * 5)
        pixel = sheet.getpixel((cell * 4 + cell // 2, cell // 2))
        assert isinstance(pixel, tuple)
        self.assertEqual(len(set(pixel)), 1)

    def test_the_command_writes_a_webp_named_as_the_picture(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            Image.new("RGBA", (30, 30), INK).save(folder / "tap@3.25x.png")
            code, out, _ = run_main(["--out", str(folder / "sheets"), str(folder / "tap@3.25x.png")])
            self.assertEqual(code, 0)
            self.assertIn("tap.webp", out)
            with Image.open(folder / "sheets" / "tap.webp") as written:
                self.assertEqual(written.format, "WEBP")

    def test_what_it_does_not_understand_is_refused_before_anything_is_written(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            picture = folder / "a.png"
            Image.new("RGBA", (8, 8), INK).save(picture)
            (folder / "b").mkdir()
            Image.new("RGBA", (8, 8), INK).save(folder / "b" / "a.png")
            out = ["--out", str(folder / "sheets")]
            for args in (
                [*out, "--sharp", str(picture)],
                [*out, "--ground", "red", str(picture)],
                [*out, "--scale", "0", str(picture)],
                [*out, str(folder / "none.png")],
                [*out, str(picture), str(folder / "b" / "a.png")],
                [str(picture)],
            ):
                with self.subTest(args=args):
                    code, _, err = run_main(args)
                    self.assertEqual(code, 2)
                    self.assertIn("usage: tools/glance_sheet.py", err)
            self.assertFalse((folder / "sheets").exists())
            code, text, _ = run_main(["--help"])
            self.assertEqual(code, 0)
            self.assertIn("--gray", text)


if __name__ == "__main__":
    unittest.main()
