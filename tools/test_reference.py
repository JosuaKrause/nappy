#!/usr/bin/env python3
"""Tests for tools/reference.py's cover: the rectangle that hides a face or a license plate.

What a cover owes: it is written in the output's own pixels, it leaves only a handful of flat
blocks where the rectangle was (never a blur, which can be undone far enough to read), the file
is written once and nothing of the original is kept beside it, a rectangle outside the output is
refused before anything is written, and a video's rectangle is on only between its two times and
may move between two places. What would do nothing (a cover whose times hold no frame of the
output, a cut that leaves none) is refused too, and a file covered in place keeps its own name.

Run: uv run python tools/test_reference.py
"""

from __future__ import annotations

import argparse
import io
import random
import shutil
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

import reference
from PIL import Image

FFMPEG = shutil.which("ffmpeg") is not None
QUIET = ["ffmpeg", "-hide_banner", "-loglevel", "error"]


def noisy(size: tuple[int, int], seed: int = 1) -> Image.Image:
    """A picture of random pixels: nothing in it is flat, so a flat patch can only be a cover."""
    rng = random.Random(seed)
    image = Image.new("RGB", size)
    image.putdata([(rng.randrange(256), rng.randrange(256), rng.randrange(256)) for _ in range(size[0] * size[1])])
    return image


def colors(image: Image.Image, box: tuple[int, int, int, int]) -> int:
    region = image.crop(box)
    return len({region.getpixel((x, y)) for x in range(region.width) for y in range(region.height)})


def spread(image: Image.Image, box: tuple[int, int, int, int]) -> int:
    """The widest gap between the lightest and darkest value of one channel in `box`."""
    region = image.crop(box).convert("RGB")
    gaps = []
    for index in range(3):
        values = [region.getpixel((x, y))[index] for x in range(region.width) for y in range(region.height)]  # type: ignore[index]
        gaps.append(int(max(values)) - int(min(values)))
    return max(gaps)


class ParseCoverTest(unittest.TestCase):
    def test_a_still_cover_is_four_numbers(self) -> None:
        self.assertEqual(reference.parse_cover("10,20,30,40"), reference.Cover(10, 20, 30, 40))

    def test_a_video_cover_has_its_seconds(self) -> None:
        cover = reference.parse_cover("10,20,30,40@1.5-4")
        self.assertEqual((cover.start, cover.end, cover.to), (1.5, 4.0, None))
        self.assertTrue(cover.timed)

    def test_a_moving_cover_has_its_other_corner(self) -> None:
        self.assertEqual(reference.parse_cover("10,20,30,40@1-4:70,80").to, (70, 80))

    def test_what_is_not_a_cover_is_refused(self) -> None:
        bad = ("", "1,2,3", "1,2,3,4,5", "a,b,c,d", "1,2,0,4", "1,2,3,4@5-5", "1,2,3,4@6-5", "1,2,3,4:5,6", "1,2,3,4@1")
        for text in bad:
            with self.subTest(text), self.assertRaises(argparse.ArgumentTypeError):
                reference.parse_cover(text)

    def test_inside_holds_both_ends_of_a_moving_cover(self) -> None:
        self.assertTrue(reference.parse_cover("0,0,10,10").inside((10, 10)))
        self.assertFalse(reference.parse_cover("1,0,10,10").inside((10, 10)))
        self.assertFalse(reference.parse_cover("0,0,10,10@0-1:5,0").inside((10, 10)))

    def test_a_cover_occurs_only_when_a_frame_falls_in_its_times(self) -> None:
        # Fifteen frames a second, so 30 frames are at 0, 1/15 ... 29/15 s.
        for text, occurs in (
            ("0,0,9,9", True),
            ("0,0,9,9@0-1", True),
            ("0,0,9,9@1.933-9", True),  # the last frame, its time written with three decimals
            ("0,0,9,9@0.133-0.134", True),
            ("0,0,9,9@0.067-0.1", True),  # frame 1, its time rounded up to three decimals
            ("0,0,9,9@0.267-0.3", True),  # frame 4
            ("0,0,9,9@2-3", False),
            ("0,0,9,9@0.02-0.05", False),  # between two frames
        ):
            with self.subTest(text):
                self.assertEqual(reference.parse_cover(text).occurs(30), occurs)


class CoverImageTest(unittest.TestCase):
    def test_the_rectangle_becomes_a_few_flat_blocks(self) -> None:
        image = noisy((100, 80))
        reference.cover_image(image, reference.Cover(20, 10, 40, 30))
        self.assertLessEqual(colors(image, (20, 10, 60, 40)), reference.COVER_BLOCKS**2)
        self.assertGreater(colors(image, (20, 10, 60, 40)), 1)

    def test_the_blocks_are_the_averages_of_what_they_replace(self) -> None:
        image = Image.new("RGB", (30, 30), (0, 0, 0))
        image.paste((200, 100, 50), (0, 0, 5, 30))
        reference.cover_image(image, reference.Cover(0, 0, 30, 30))
        # The left column of blocks is ten pixels wide, five of them painted.
        self.assertEqual(image.getpixel((2, 2)), (100, 50, 25))
        self.assertEqual(image.getpixel((25, 25)), (0, 0, 0))

    def test_nothing_outside_the_rectangle_changes(self) -> None:
        before = noisy((100, 80))
        image = before.copy()
        reference.cover_image(image, reference.Cover(20, 10, 40, 30))
        for x in range(100):
            for y in range(80):
                if not (20 <= x < 60 and 10 <= y < 40):
                    self.assertEqual(image.getpixel((x, y)), before.getpixel((x, y)))

    def test_a_rectangle_thinner_than_the_grid_is_a_flat_fill(self) -> None:
        image = noisy((20, 20))
        reference.cover_image(image, reference.Cover(5, 5, 1, 1))
        reference.cover_image(image, reference.Cover(10, 10, 2, 8))
        self.assertLessEqual(colors(image, (10, 10, 12, 18)), 6)


class StillTest(unittest.TestCase):
    def setUp(self) -> None:
        self.scratch = tempfile.TemporaryDirectory()
        self.addCleanup(self.scratch.cleanup)
        self.root = Path(self.scratch.name)
        self.folder = self.root / "reference"
        self.folder.mkdir()
        patch = mock.patch.object(reference, "REFERENCE_FOLDER", self.folder)
        patch.start()
        self.addCleanup(patch.stop)
        # reference.py names the folder relative to the repository when it prints.
        relative = mock.patch.object(reference, "REPO", self.root)
        relative.start()
        self.addCleanup(relative.stop)

    def run_main(self, *arguments: str) -> int:
        with (
            mock.patch.object(sys, "argv", ["reference.py", *arguments]),
            redirect_stdout(io.StringIO()),
            mock.patch("sys.stderr", io.StringIO()),
        ):
            return reference.main()

    def test_an_import_with_a_cover_writes_one_covered_file(self) -> None:
        source = self.root / "photo.png"
        noisy((200, 100)).save(source)
        self.assertEqual(self.run_main("--cover", "50,20,30,20", str(source)), 0)
        self.assertEqual([p.name for p in self.folder.iterdir()], ["photo.jpg"])
        with Image.open(self.folder / "photo.jpg") as out:
            # The middle of a block is flat, JPEG leaking a little at its edges; the rest is noise.
            self.assertLess(spread(out, (53, 22, 57, 25)), 40)
            self.assertGreater(spread(out, (100, 20, 130, 40)), 200)

    def test_the_rectangle_is_in_the_pixels_of_the_shrunk_output(self) -> None:
        source = self.root / "big.png"
        noisy((2560, 1440)).save(source)
        self.assertEqual(self.run_main("--cover", "1200,700,80,20", str(source)), 0)
        self.assertEqual(self.run_main("--cover", "1200,700,100,20", str(source), "--force"), 1)
        with Image.open(self.folder / "big.jpg") as out:
            self.assertEqual(out.size, (1280, 720))

    def test_a_rectangle_outside_the_output_writes_nothing(self) -> None:
        source = self.root / "photo.png"
        noisy((200, 100)).save(source)
        self.assertEqual(self.run_main("--cover", "190,20,30,20", str(source)), 1)
        self.assertEqual(list(self.folder.iterdir()), [])

    def test_a_photo_takes_no_times(self) -> None:
        source = self.root / "photo.png"
        noisy((200, 100)).save(source)
        self.assertEqual(self.run_main("--cover", "10,10,30,20@1-2", str(source)), 1)
        self.assertEqual(list(self.folder.iterdir()), [])

    def test_a_file_already_in_the_folder_is_covered_where_it_lies(self) -> None:
        placed = self.folder / "street-01.jpg"
        noisy((200, 100)).save(placed, quality=95)
        self.assertEqual(self.run_main("--cover", "50,20,30,20", str(placed)), 0)
        self.assertEqual([p.name for p in self.folder.iterdir()], ["street-01.jpg"])
        with Image.open(placed) as out:
            self.assertEqual(out.size, (200, 100))
            self.assertLess(spread(out, (53, 22, 57, 25)), 40)

    def test_a_file_covered_in_place_keeps_its_own_extension(self) -> None:
        for name in ("street-01.jpeg", "street-02.png"):
            with self.subTest(name):
                placed = self.folder / name
                noisy((200, 100)).save(placed)
                self.assertEqual(self.run_main("--cover", "50,20,30,20", str(placed)), 0)
                self.assertEqual([p.name for p in self.folder.iterdir()], [name])
                with Image.open(placed) as out:
                    self.assertEqual(out.format, "PNG" if name.endswith("png") else "JPEG")
                    self.assertLess(spread(out, (53, 22, 57, 25)), 40)
                placed.unlink()

    def test_a_file_in_the_folder_the_pass_never_writes_is_not_covered_in_place(self) -> None:
        placed = self.folder / "street-01.webp"
        noisy((200, 100)).save(placed)
        before = placed.read_bytes()
        self.assertEqual(self.run_main("--cover", "50,20,30,20", str(placed)), 1)
        self.assertEqual([p.name for p in self.folder.iterdir()], ["street-01.webp"])
        self.assertEqual(placed.read_bytes(), before)

    def test_an_import_does_not_stand_beside_a_jpeg_of_its_name(self) -> None:
        noisy((200, 100)).save(self.folder / "photo.jpeg")
        source = self.root / "photo.png"
        noisy((200, 100)).save(source)
        self.assertEqual(self.run_main(str(source)), 1)
        self.assertEqual([p.name for p in self.folder.iterdir()], ["photo.jpeg"])

    def test_without_a_cover_a_file_already_there_is_still_refused(self) -> None:
        placed = self.folder / "street-01.jpg"
        noisy((200, 100)).save(placed)
        self.assertEqual(self.run_main(str(placed)), 1)

    def test_a_cover_takes_exactly_one_file(self) -> None:
        one, two = self.root / "a.png", self.root / "b.png"
        noisy((50, 50)).save(one)
        noisy((50, 50)).save(two)
        with self.assertRaises(SystemExit), mock.patch("sys.stderr", io.StringIO()):
            self.run_main("--cover", "1,1,5,5", str(one), str(two))
        with self.assertRaises(SystemExit), mock.patch("sys.stderr", io.StringIO()):
            self.run_main("--cover", "1,1,5,5", str(self.root))
        self.assertEqual(list(self.folder.iterdir()), [])


class CutAndCropTest(unittest.TestCase):
    def test_what_is_not_a_stretch_or_a_crop_is_refused(self) -> None:
        for text in ("", "3", "5-5", "6-5", "a-b"):
            with self.subTest(text), self.assertRaises(argparse.ArgumentTypeError):
                reference.parse_cut(text)
        for text in ("", "1,2,3", "1,2,1,5", "x,1,2,3"):
            with self.subTest(text), self.assertRaises(argparse.ArgumentTypeError):
                reference.parse_crop(text)
        self.assertEqual(reference.parse_cut("1.5-4"), (1.5, 4.0))
        self.assertEqual(reference.parse_crop("1,2,30,40"), (1, 2, 30, 40))

    def test_a_still_is_cropped_before_it_is_shrunk(self) -> None:
        with tempfile.TemporaryDirectory() as scratch:
            source = Path(scratch) / "big.png"
            noisy((2000, 1000)).save(source)
            out = reference.convert_still(source, Path(scratch) / "out", [], (100, 100, 1600, 400))
            with Image.open(out) as made:
                self.assertEqual(made.size, (1280, 320))
            with self.assertRaises(ValueError):
                reference.convert_still(source, Path(scratch) / "bad", [], (1900, 0, 200, 100))


class CoverFilterTest(unittest.TestCase):
    def test_a_timed_rectangle_is_on_only_between_its_times(self) -> None:
        graph = reference.cover_filters([reference.parse_cover("10,20,30,40@1-3")])
        self.assertIn("enable='between(t,0.9990,3.0010)'", graph)
        self.assertIn("crop=30:40:x='10':y='20'", graph)
        self.assertIn("[v1]", graph)

    def test_a_cover_with_no_times_is_on_throughout(self) -> None:
        self.assertNotIn("enable", reference.cover_filters([reference.parse_cover("10,20,30,40")]))

    def test_a_moving_rectangle_has_its_position_by_time(self) -> None:
        graph = reference.cover_filters([reference.parse_cover("10,20,30,40@1-3:50,60")])
        self.assertIn("clip((t-1.0)/(3.0-1.0),0,1)", graph)

    def test_covers_chain_one_after_another(self) -> None:
        graph = reference.cover_filters([reference.parse_cover("1,1,5,5"), reference.parse_cover("9,9,5,5")])
        self.assertIn("[v1]split", graph)
        self.assertTrue(graph.endswith("[v2]"))


@unittest.skipUnless(FFMPEG, "ffmpeg is not on PATH")
class VideoTest(unittest.TestCase):
    SIZE = (320, 240)

    def setUp(self) -> None:
        self.scratch = tempfile.TemporaryDirectory()
        self.addCleanup(self.scratch.cleanup)
        self.root = Path(self.scratch.name)
        self.source = self.root / "clip.mp4"
        # Noise that changes every frame, so no flat block survives by accident.
        subprocess.run(
            [
                "ffmpeg",
                "-hide_banner",
                "-loglevel",
                "error",
                "-f",
                "lavfi",
                "-i",
                f"nullsrc=size={self.SIZE[0]}x{self.SIZE[1]}:rate=15:duration=4,geq=random(1)*255:128:128",
                "-vf",
                "format=yuv420p",
                "-c:v",
                "libx264",
                "-crf",
                "10",
                str(self.source),
            ],
            check=True,
        )

    def frame(self, video: Path, second: float) -> Image.Image:
        raw = subprocess.run(
            [
                "ffmpeg",
                "-hide_banner",
                "-loglevel",
                "error",
                "-ss",
                str(second),
                "-i",
                str(video),
                "-frames:v",
                "1",
                "-f",
                "image2pipe",
                "-c:v",
                "bmp",
                "-",
            ],
            check=True,
            capture_output=True,
        ).stdout
        return Image.open(io.BytesIO(raw)).convert("L")

    def covered(self, *covers: str) -> Path:
        out = self.root / "out.mp4"
        parsed = [reference.parse_cover(c) for c in covers]
        made = reference.convert_video(self.source, out.with_suffix(""), parsed)
        self.assertEqual(made, out)
        return out

    def test_a_cover_is_flat_inside_its_times_and_gone_outside_them(self) -> None:
        out = self.covered("100,80,60,40@1-3")
        box = (122, 94, 138, 106)  # the middle block of the 3 x 3
        self.assertLess(spread(self.frame(out, 2.0), box), 40)
        self.assertGreater(spread(self.frame(out, 0.4), box), 150)
        self.assertGreater(spread(self.frame(out, 3.6), box), 150)

    def test_a_moving_cover_follows_its_path(self) -> None:
        out = self.covered("20,80,50,40@0.2-3.8:250,80")
        early, late = self.frame(out, 0.4), self.frame(out, 3.6)
        self.assertLess(spread(early, (38, 95, 52, 105)), 40)  # the middle block, at the start
        self.assertGreater(spread(early, (260, 95, 280, 105)), 150)
        self.assertLess(spread(late, (262, 95, 276, 105)), 40)  # and at the end
        self.assertGreater(spread(late, (38, 95, 52, 105)), 150)

    def frame_n(self, video: Path, index: int) -> Image.Image:
        raw = subprocess.run(
            [
                *QUIET,
                "-i",
                str(video),
                "-vf",
                f"select=eq(n\\,{index})",
                "-frames:v",
                "1",
                "-f",
                "image2pipe",
                "-c:v",
                "bmp",
                "-",
            ],
            check=True,
            capture_output=True,
        ).stdout
        return Image.open(io.BytesIO(raw)).convert("L")

    def test_a_cover_on_a_frame_by_its_rounded_time_is_drawn_on_that_frame(self) -> None:
        box = (122, 94, 138, 106)
        for text, frame in (("@0.067-0.1", 1), ("@0.267-0.3", 4), ("@0.133-0.134", 2)):
            with self.subTest(text):
                out = self.covered("100,80,60,40" + text)
                self.assertLess(spread(self.frame_n(out, frame), box), 40)
                self.assertGreater(spread(self.frame_n(out, frame + 2), box), 150)

    def test_a_source_whose_picture_starts_late_still_has_its_covers_on_the_frames_they_name(self) -> None:
        # The picture is put 0.2 s after the sound by remuxing the clip with an input offset.
        sound, late = self.root / "sound.m4a", self.root / "late.mkv"
        subprocess.run(
            [*QUIET, "-f", "lavfi", "-i", "sine=frequency=440:duration=4", "-c:a", "aac", str(sound)],
            check=True,
        )
        subprocess.run(
            [
                *QUIET,
                "-i",
                str(sound),
                "-itsoffset",
                "0.2",
                "-i",
                str(self.source),
                "-map",
                "1:v",
                "-map",
                "0:a",
                "-c",
                "copy",
                str(late),
            ],
            check=True,
        )
        out = self.root / "out.mp4"
        reference.convert_video(late, out.with_suffix(""), [reference.parse_cover("100,80,60,40@0-0.08")])
        box = (122, 94, 138, 106)
        self.assertLess(spread(self.frame_n(out, 0), box), 40)
        self.assertLess(spread(self.frame_n(out, 1), box), 40)
        self.assertGreater(spread(self.frame_n(out, 3), box), 150)

    def test_a_crop_outside_the_source_is_refused(self) -> None:
        with self.assertRaisesRegex(ValueError, "outside the source"):
            reference.convert_video(self.source, self.root / "out", [], (300, 0, 100, 100))
        self.assertFalse((self.root / "out.mp4").exists())

    def test_a_rectangle_outside_the_frame_is_refused(self) -> None:
        with self.assertRaises(ValueError):
            reference.convert_video(self.source, self.root / "out", [reference.parse_cover("300,10,40,40@0-1")])
        self.assertFalse((self.root / "out.mp4").exists())

    def test_a_cover_whose_times_hold_no_frame_is_refused(self) -> None:
        out = self.root / "out.mp4"
        out.write_bytes(b"the good file")
        covers = [reference.parse_cover("100,80,60,40@0-1"), reference.parse_cover("100,80,60,40@10-20")]
        with self.assertRaisesRegex(ValueError, "never on"):
            reference.convert_video(self.source, out.with_suffix(""), covers)
        # Four seconds of source, but the stretch is one second long and the cover's times are its own.
        with self.assertRaisesRegex(ValueError, "never on"):
            reference.convert_video(
                self.source, out.with_suffix(""), [covers[0], reference.parse_cover("1,1,9,9@2-3")], None, (2.0, 3.0)
            )
        self.assertEqual(out.read_bytes(), b"the good file")

    def test_a_cut_that_leaves_no_frame_is_refused_and_replaces_nothing(self) -> None:
        out = self.root / "out.mp4"
        out.write_bytes(b"the good file")
        with self.assertRaisesRegex(ValueError, "no frame"):
            reference.convert_video(self.source, out.with_suffix(""), [], None, (5.0, 7.0))
        self.assertEqual(out.read_bytes(), b"the good file")

    def test_a_cut_past_the_end_keeps_what_there_is_and_says_so(self) -> None:
        def said(cut: tuple[float, float]) -> str:
            heard = io.StringIO()
            with redirect_stdout(heard):
                reference.convert_video(self.source, self.root / "out", [], None, cut)
            return heard.getvalue()

        self.assertIn("keeps 2.00 of 6.00 s", said((2.0, 8.0)))
        self.assertEqual(said((1.0, 3.0)), "")

    def test_a_cut_keeps_only_its_stretch_and_a_crop_only_its_rectangle(self) -> None:
        out = self.root / "out.mp4"
        reference.convert_video(self.source, out.with_suffix(""), [], (40, 20, 200, 100), (1.0, 2.5))
        probe = subprocess.run(
            [
                "ffprobe",
                "-v",
                "error",
                "-select_streams",
                "v",
                "-show_entries",
                "stream=width,height:format=duration",
                "-of",
                "default=nw=1",
                str(out),
            ],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
        values = dict(line.split("=") for line in probe.split())
        self.assertEqual((values["width"], values["height"]), ("200", "100"))
        self.assertAlmostEqual(float(values["duration"]), 1.5, delta=0.2)

    def test_covers_count_from_the_start_of_the_cut(self) -> None:
        out = self.root / "out.mp4"
        reference.convert_video(
            self.source, out.with_suffix(""), [reference.parse_cover("100,80,60,40@0-1")], None, (2.0, 3.5)
        )
        box = (122, 94, 138, 106)
        self.assertLess(spread(self.frame(out, 0.5), box), 40)
        self.assertGreater(spread(self.frame(out, 1.3), box), 150)

    def test_the_result_leaves_no_other_file(self) -> None:
        self.covered("100,80,60,40")
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ["clip.mp4", "out.mp4"])


if __name__ == "__main__":
    unittest.main()
