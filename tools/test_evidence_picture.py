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

from PIL import Image, ImageCms

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_evidence_folders
import evidence_picture
import lib_picture_metadata

SRGB = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
# The same profile under another name: one the colors are taken to need.
WIDE = SRGB.replace("sRGB".encode("utf-16-be"), "wide".encode("utf-16-be"))
TIMES = [40, 70, 110]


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


def moving(path: Path, colors: list[int], times: list[int] = TIMES) -> Path:
    """An animation whose frame `i` is a flat picture of red `colors[i]`, shown `times[i]` milliseconds."""
    frames = [Image.new("RGB", (16, 8), (red, 40, 200)) for red in colors]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=times, loop=0, lossless=True)
    return path


def reds(path: Path) -> list[tuple[int, int]]:
    """The red of the first pixel and the milliseconds of each frame of the picture at `path`."""
    found = []
    with Image.open(path) as opened:
        for index in range(getattr(opened, "n_frames", 1)):
            opened.seek(index)
            opened.load()
            pixel = opened.convert("RGB").getpixel((0, 0))
            assert isinstance(pixel, tuple)
            found.append((int(pixel[0]), int(opened.info.get("duration") or 0)))
    return found


class MovingPictureTests(unittest.TestCase):
    def check_kept(self, name: str) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            walk = moving(folder / name, [10, 120, 240])
            code, out, err = run_main([str(walk), str(folder / "walk.clip.webp")])
            self.assertEqual(code, 0, err)
            self.assertIn("16x8", out)
            written = reds(folder / "walk.clip.webp")
            self.assertEqual([time for _, time in written], TIMES)
            for (red, _), wanted in zip(written, [10, 120, 240], strict=True):
                self.assertAlmostEqual(red, wanted, delta=6)

    def test_a_moving_gif_keeps_every_frame_and_its_time(self) -> None:
        self.check_kept("walk.gif")

    def test_a_moving_webp_keeps_every_frame_and_its_time(self) -> None:
        self.check_kept("source.webp")

    def test_frames_that_differ_a_little_are_not_folded_into_one(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            walk = moving(folder / "walk.gif", [10, 11, 12])
            self.assertEqual(len(reds(walk)), 3)
            code, _, err = run_main([str(walk), str(folder / "walk.clip.webp")])
            self.assertEqual(code, 0, err)
            self.assertEqual([time for _, time in reds(folder / "walk.clip.webp")], TIMES)

    def test_a_held_frame_is_one_frame_shown_longer(self) -> None:
        frames = [Image.new("RGB", (16, 8), (red, 0, 0)) for red in (10, 10, 240)]
        with tempfile.TemporaryDirectory() as raw:
            evidence_picture.save_clip(frames, TIMES, Path(raw) / "a.clip.webp")
            self.assertEqual([time for _, time in reds(Path(raw) / "a.clip.webp")], [110, 110])

    def test_a_crop_keeps_the_part_of_every_frame(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            walk = moving(folder / "walk.gif", [10, 120, 240])
            code, out, err = run_main(["--crop", "0,0,6,4", str(walk), str(folder / "a.clip.webp")])
            self.assertEqual(code, 0, err)
            self.assertIn("6x4", out)
            self.assertEqual(len(reds(folder / "a.clip.webp")), 3)

    def test_a_moving_picture_is_never_written_as_a_still(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            walk = moving(folder / "walk.gif", [10, 120, 240])
            for args in ([str(walk), str(folder / "a.webp")], ["--png", str(walk), str(folder / "a.png")]):
                with self.subTest(args=args):
                    code, _, err = run_main(args)
                    self.assertEqual(code, 1)
                    self.assertIn("moving picture of 3 frames", err)
                    self.assertIn(".clip.webp", err)
            self.assertEqual([path.name for path in folder.iterdir()], ["walk.gif"])

    def test_a_cameras_second_picture_of_one_moment_is_not_a_moving_picture(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            first, second = Image.new("RGB", (16, 8), (200, 0, 0)), Image.new("RGB", (16, 8), (0, 200, 0))
            first.save(folder / "photo.jpg", "MPO", save_all=True, append_images=[second])
            with Image.open(folder / "photo.jpg") as opened:
                self.assertEqual((opened.format, getattr(opened, "n_frames", 1)), ("MPO", 2))
            code, _, err = run_main([str(folder / "photo.jpg"), str(folder / "a.webp")])
            self.assertEqual(code, 0, err)
            self.assertEqual(lib_picture_metadata.carried((folder / "a.webp").read_bytes()), [])

    def test_a_still_is_never_written_under_a_clips_name(self) -> None:
        with source() as (folder, frame):
            code, _, err = run_main([str(frame), str(folder / "a.clip.webp")])
            self.assertEqual(code, 1)
            self.assertIn("one frame is a still", err)
            self.assertFalse((folder / "a.clip.webp").exists())

    def test_frames_without_a_time_are_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            walk = moving(folder / "walk.gif", [10, 240], [0, 0])
            code, _, err = run_main([str(walk), str(folder / "a.clip.webp")])
            self.assertEqual(code, 1)
            self.assertIn("no time of its own", err)
            self.assertFalse((folder / "a.clip.webp").exists())

    def test_frames_that_are_all_one_picture_are_no_clip(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            flat = [Image.new("RGB", (4, 4)), Image.new("RGB", (4, 4))]
            with self.assertRaisesRegex(ValueError, "nothing moves"):
                evidence_picture.save_clip(flat, [50, 50], Path(raw) / "b.clip.webp")
            self.assertFalse((Path(raw) / "b.clip.webp").exists())


class MetadataTests(unittest.TestCase):
    """What is written holds no camera data, place, XMP or comment, and a profile only where it is needed."""

    def photo(self, path: Path) -> Path:
        """A 40x20 picture with a place in it, which its camera data says is turned a quarter."""
        exif = Image.Exif()
        exif[0x8825] = {1: "N", 2: (52.0, 30.0, 0.0), 3: "E", 4: (13.0, 24.0, 0.0)}
        exif[0x0112] = 6
        picture = Image.new("RGB", (40, 20), (200, 30, 30))
        picture.save(path, exif=exif, comment=b"at home", xmp=b"<x:xmpmeta/>")
        return path

    def test_a_place_in_a_picture_is_left_out_and_said(self) -> None:
        for name, out, flags in (("a.jpg", "a.webp", []), ("b.png", "e.png", ["--png"]), ("c.webp", "d.webp", [])):
            with self.subTest(name=name), tempfile.TemporaryDirectory() as raw:
                folder = Path(raw)
                code, _, err = run_main([*flags, str(self.photo(folder / name)), str(folder / out)])
                self.assertEqual(code, 0, err)
                self.assertIn("left out of " + out, err)
                self.assertIn("EXIF data", err)
                self.assertEqual(lib_picture_metadata.carried((folder / out).read_bytes()), [])
                with Image.open(folder / out) as written:
                    self.assertEqual(dict(written.getexif()), {})
                    self.assertEqual(written.size, (20, 40))

    def test_a_clip_from_a_picture_with_a_comment_is_clean(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            frames = [Image.new("RGB", (8, 8), (red, 0, 0)) for red in (10, 240)]
            frames[0].save(folder / "a.gif", save_all=True, append_images=frames[1:], duration=50, comment=b"at home")
            code, _, err = run_main([str(folder / "a.gif"), str(folder / "a.clip.webp")])
            self.assertEqual(code, 0, err)
            self.assertIn("a comment", err)
            self.assertEqual(lib_picture_metadata.carried((folder / "a.clip.webp").read_bytes()), [])

    def test_a_profile_is_written_only_where_the_colors_need_it(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            folder = Path(raw)
            for profile, kept in ((SRGB, None), (WIDE, WIDE)):
                for out, flags in (("a.webp", []), ("a.png", ["--png"])):
                    with self.subTest(out=out, kept=kept is not None):
                        Image.new("RGB", (8, 8)).save(folder / "in.png", icc_profile=profile)
                        code, _, err = run_main([*flags, str(folder / "in.png"), str(folder / out)])
                        self.assertEqual(code, 0, err)
                        with Image.open(folder / out) as written:
                            self.assertEqual(written.info.get("icc_profile"), kept)

    def test_the_help_says_what_is_left_out(self) -> None:
        code, out, _ = run_main(["--help"])
        self.assertEqual(code, 0)
        self.assertIn("XMP and comments are left out", " ".join(out.split()))
        self.assertIn(".clip.webp", out)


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
