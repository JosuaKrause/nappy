#!/usr/bin/env python3
"""Tests for tools/art-rulers.py: the ruler step, where ticks fall, and that the picture is kept."""

from __future__ import annotations

import importlib.util
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from types import ModuleType

from PIL import Image

TOOLS = Path(__file__).resolve().parent
SCRIPT = TOOLS / "art-rulers.py"


def load() -> ModuleType:
    spec = importlib.util.spec_from_file_location("art_rulers", SCRIPT)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules["art_rulers"] = module
    spec.loader.exec_module(module)
    return module


rulers = load()
INK = (20, 20, 20, 255)


class RulerTests(unittest.TestCase):
    def test_step_grows_as_scale_shrinks(self) -> None:
        self.assertEqual(rulers.tick_step(10), 5)
        self.assertEqual(rulers.tick_step(3), 20)
        self.assertEqual(rulers.tick_step(1), 50)
        self.assertEqual(rulers.tick_step(0.1), 500)

    def test_labelled_ticks_are_at_least_a_gap_apart(self) -> None:
        for scale in (0.25, 0.7, 1, 1.5, 2, 3, 4, 8, 16):
            self.assertGreaterEqual(rulers.tick_step(scale) * scale, rulers.MIN_LABEL_GAP)

    def test_minor_step_is_none_when_dense(self) -> None:
        self.assertIsNone(rulers.minor_step(1, 3))
        self.assertEqual(rulers.minor_step(20, 3), 4)

    def test_picture_sits_untouched_inside_the_margin(self) -> None:
        picture = Image.new("RGBA", (60, 40), (10, 200, 30, 255))
        picture.putpixel((5, 7), (255, 0, 0, 255))
        sheet = rulers.with_rulers(picture, 3.0, (138, 138, 138), grid=False)
        self.assertEqual(sheet.size, (60 + rulers.MARGIN_LEFT, 40 + rulers.MARGIN_TOP))
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + 5, rulers.MARGIN_TOP + 7)), (255, 0, 0, 255))
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + 6, rulers.MARGIN_TOP + 7)), (10, 200, 30, 255))

    def test_transparency_shows_the_background(self) -> None:
        sheet = rulers.with_rulers(Image.new("RGBA", (20, 20)), 1.0, (1, 2, 3), grid=False)
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + 4, rulers.MARGIN_TOP + 4)), (1, 2, 3, 255))

    def test_a_tick_stands_at_each_labelled_step(self) -> None:
        sheet = rulers.with_rulers(Image.new("RGBA", (100, 100)), 3.0, (0, 0, 0), grid=False)
        # Step 20 at scale 3: labelled ticks at pixel 0 and 60 along the top margin, 10 high.
        for unit_pixels in (0, 60):
            self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + unit_pixels, rulers.MARGIN_TOP - 2)), INK)
        self.assertNotEqual(sheet.getpixel((rulers.MARGIN_LEFT + 30, rulers.MARGIN_TOP - 2)), INK)

    def test_grid_lines_cross_the_picture_only_when_asked(self) -> None:
        picture = Image.new("RGBA", (100, 100), (255, 255, 255, 255))
        plain = rulers.with_rulers(picture, 3.0, (0, 0, 0), grid=False)
        gridded = rulers.with_rulers(picture, 3.0, (0, 0, 0), grid=True)
        at = (rulers.MARGIN_LEFT + 60, rulers.MARGIN_TOP + 50)
        self.assertEqual(plain.getpixel(at), (255, 255, 255, 255))
        self.assertNotEqual(gridded.getpixel(at), (255, 255, 255, 255))


class WholePictureTests(unittest.TestCase):
    def test_no_pixel_of_the_picture_is_covered(self) -> None:
        picture = Image.new("RGBA", (70, 50))
        for y in range(50):
            for x in range(70):
                picture.putpixel((x, y), ((x * 7) % 256, (y * 11) % 256, (x + y) % 256, 255))
        sheet = rulers.with_rulers(picture, 3.0, (138, 138, 138), grid=False)
        box = (rulers.MARGIN_LEFT, rulers.MARGIN_TOP, rulers.MARGIN_LEFT + 70, rulers.MARGIN_TOP + 50)
        self.assertEqual(sheet.crop(box).tobytes(), picture.tobytes())


class UserUnitTests(unittest.TestCase):
    """The labels are the SVG's own coordinates: its viewBox origin and size, not pixels over scale."""

    def svg(self, root: Path, attributes: str) -> Path:
        path = root / "a.svg"
        path.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" {attributes}/>')
        return path

    def test_a_viewbox_smaller_than_the_size_makes_a_unit_several_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            path = self.svg(Path(scratch), 'width="100" height="100" viewBox="0 0 50 50"')
            self.assertEqual(rulers.frame_of(path, 3.0), ((0.0, 0.0), 6.0, 6.0))
            path = self.svg(Path(scratch), 'width="640" height="640" viewBox="0 0 128 128"')
            self.assertEqual(rulers.frame_of(path, 1.0), ((0.0, 0.0), 5.0, 5.0))

    def test_no_viewbox_is_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            path = self.svg(Path(scratch), 'width="100" height="100"')
            self.assertEqual(rulers.frame_of(path, 3.0), ((0.0, 0.0), 3.0, 3.0))

    def test_a_ticks_stand_at_user_coordinates_of_a_scaled_viewbox(self) -> None:
        # 100x100 over a 50x50 viewBox rendered at 3: 6 px a unit, labelled every 10 units.
        sheet = rulers.with_rulers(Image.new("RGBA", (300, 300)), 6.0, (0, 0, 0), grid=False)
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + 120, rulers.MARGIN_TOP - 2)), INK)  # unit 20
        self.assertNotEqual(sheet.getpixel((rulers.MARGIN_LEFT + 90, rulers.MARGIN_TOP - 2)), INK)  # unit 15

    def test_the_viewbox_origin_shifts_the_ticks(self) -> None:
        # viewBox "72 100 40 40" at 1 px a unit: x labels start at 72, the first labelled step is 100.
        sheet = rulers.with_rulers(Image.new("RGBA", (40, 40)), 1.0, (0, 0, 0), grid=False, origin=(72.0, 100.0))
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT + 28, rulers.MARGIN_TOP - 2)), INK)  # unit 100
        self.assertNotEqual(sheet.getpixel((rulers.MARGIN_LEFT, rulers.MARGIN_TOP - 2)), INK)  # unit 72
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT - 2, rulers.MARGIN_TOP)), INK)  # y unit 100 at row 0


class SmallPictureTests(unittest.TestCase):
    def test_a_picture_with_no_labelled_step_inside_it_labels_its_edges(self) -> None:
        # The vent rotor: viewBox "21 21 6 6" at 3 px a unit, 18 px wide; the step is 20 units.
        sheet = rulers.with_rulers(Image.new("RGBA", (18, 18)), 3.0, (0, 0, 0), grid=False, origin=(21.0, 21.0))
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT, rulers.MARGIN_TOP - 2)), INK)
        self.assertNotEqual(sheet.getpixel((rulers.MARGIN_LEFT + 17, rulers.MARGIN_TOP - 2)), INK)  # one label only
        self.assertEqual(sheet.getpixel((rulers.MARGIN_LEFT - 2, rulers.MARGIN_TOP)), INK)

    def test_two_edge_labels_closer_than_a_gap_are_one_label(self) -> None:
        # Both edges of an 18 px picture are within the label gap: only the near one is written,
        # so the label pixels are exactly one "21" and no "27" overprints it.
        from PIL import ImageDraw, ImageFont

        for scale in (1.0, 3.0):
            size = round(6 * scale)
            sheet = rulers.with_rulers(
                Image.new("RGBA", (size, size)), scale, (0, 0, 0), grid=False, origin=(21.0, 21.0)
            )
            font = ImageFont.load_default(11)
            top = Image.new("RGBA", sheet.size, rulers.PAPER)
            ImageDraw.Draw(top).text((rulers.MARGIN_LEFT + 2, 1), "21", fill=INK, font=font)
            band = (rulers.MARGIN_LEFT + 1, 0, sheet.width, rulers.MARGIN_TOP - 10)
            self.assertEqual(sheet.crop(band).tobytes(), top.crop(band).tobytes(), f"x labels at scale {scale}")
            left = Image.new("RGBA", sheet.size, rulers.PAPER)
            ImageDraw.Draw(left).text((2, rulers.MARGIN_TOP + 1), "21", fill=INK, font=font)
            band = (0, rulers.MARGIN_TOP, rulers.MARGIN_LEFT - 10, sheet.height)
            self.assertEqual(sheet.crop(band).tobytes(), left.crop(band).tobytes(), f"y labels at scale {scale}")

    def test_an_edge_beside_a_labelled_tick_adds_no_second_label(self) -> None:
        plain = rulers.with_rulers(Image.new("RGBA", (100, 100)), 3.0, (0, 0, 0), grid=False)
        # Edge 0 has the labelled tick of unit 0; the far edge at 100 px has none within a gap of 60.
        self.assertEqual(plain.getpixel((rulers.MARGIN_LEFT + 99, rulers.MARGIN_TOP - 2)), INK)


class CommandTests(unittest.TestCase):
    def run_tool(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(SCRIPT), *args], capture_output=True, text=True, check=False)

    def test_writes_a_new_file(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            source = Path(scratch) / "a@3x.png"
            Image.new("RGBA", (30, 30), (9, 9, 9, 255)).save(source)
            destination = Path(scratch) / "out" / "a@3x-rulers.png"
            result = self.run_tool("--scale", "3", str(source), str(destination))
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(destination.is_file())

    def test_labels_come_from_the_svg_when_given(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            svg = root / "a.svg"
            svg.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 50 50"/>')
            source = root / "a@1x.png"
            Image.new("RGBA", (100, 100), (9, 9, 9, 255)).save(source)
            result = self.run_tool("--scale", "1", "--svg", str(svg), str(source), str(root / "r.png"))
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("a tick every 20 units", result.stdout)  # 2 px a unit

    def test_an_unreadable_source_is_usage_not_a_traceback(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            source = Path(scratch) / "junk.png"
            source.write_text("not a picture")
            destination = Path(scratch) / "out" / "r.png"
            result = self.run_tool("--scale", "1", str(source), str(destination))
            self.assertEqual(result.returncode, 2)
            self.assertIn("not a readable image", result.stderr)
            self.assertNotIn("Traceback", result.stderr)
            self.assertFalse(destination.exists())

    def test_a_bad_viewbox_and_an_abbreviated_flag_are_usage(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            svg = root / "a.svg"
            svg.write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 0 5"/>')
            source = root / "a.png"
            Image.new("RGBA", (10, 10)).save(source)
            self.assertEqual(
                self.run_tool("--scale", "1", "--svg", str(svg), str(source), str(root / "r.png")).returncode, 2
            )
            self.assertEqual(self.run_tool("--sc", "1", str(source), str(root / "r.png")).returncode, 2)

    def test_the_ruled_picture_is_written_as_its_name_says(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            source = root / "a.png"
            Image.new("RGBA", (30, 30), (9, 9, 9, 255)).save(source)
            self.assertEqual(self.run_tool("--scale", "3", str(source), str(root / "a-rulers.webp")).returncode, 0)
            with Image.open(root / "a-rulers.webp") as ruled:
                self.assertEqual(ruled.format, "WEBP")
            result = self.run_tool("--scale", "3", str(source), str(root / "a-rulers.jpg"))
            self.assertEqual(result.returncode, 2)
            self.assertFalse((root / "a-rulers.jpg").exists())

    def test_refuses_to_overwrite_its_source(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            source = Path(scratch) / "a.png"
            Image.new("RGBA", (30, 30), (9, 9, 9, 255)).save(source)
            before = source.read_bytes()
            result = self.run_tool("--scale", "3", str(source), str(source))
            self.assertEqual(result.returncode, 2)
            self.assertEqual(source.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
