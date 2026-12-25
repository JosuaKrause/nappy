#!/usr/bin/env python3
"""Focused integration tests for the gameplay burst converter."""

from __future__ import annotations

import importlib.util
import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from typing import Any
from unittest import mock

from PIL import Image

SPEC = importlib.util.spec_from_file_location("clip", Path(__file__).with_name("clip.py"))
assert SPEC and SPEC.loader
clip = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(clip)


class ClipTests(unittest.TestCase):
    def burst(self, root: Path, *, status: str = "complete", frames: int = 3, name: str = "burst-special") -> Path:
        folder = root / "run with spaces and 'quote'" / "asked" / name
        folder.mkdir(parents=True)
        stamps = [0.0, 0.11, 0.31][:frames]
        for index, colour in enumerate(((255, 0, 0), (0, 255, 0), (0, 0, 255))[:frames], 1):
            Image.new("RGB", (17, 11), colour).save(folder / f"frame-{index:04d}.png")
        (folder / "burst.json").write_text(
            json.dumps(
                {
                    "schema_version": 1,
                    "frames": [{"file": f"frame-{i:04d}.png", "elapsed_seconds": t} for i, t in enumerate(stamps, 1)],
                    "duration_seconds": 0.6,
                    "target_fps": 12,
                    "status": status,
                    "context": "test",
                }
            ),
            encoding="utf-8",
        )
        return folder

    def test_find_pending_scans_nested_bursts_and_skips_active_or_published(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            first = self.burst(root)
            first.rename(first.parent / "first")
            second = self.burst(root, name="second")
            (second.parent / "second.mp4").write_bytes(b"keep")
            active = self.burst(root, status="active", name="active")
            partial = self.burst(root, status="partial", name="partial")
            malformed = root / "malformed" / "burst.json"
            malformed.parent.mkdir()
            malformed.write_text("{", encoding="utf-8")
            no_frames = root / "empty" / "burst.json"
            no_frames.parent.mkdir()
            no_frames.write_text(
                json.dumps({"schema_version": 1, "status": "complete", "frames": []}), encoding="utf-8"
            )

            with mock.patch.object(clip, "convert"):
                pending = clip.find_pending(root)
            self.assertEqual(pending, sorted((first.parent / "first", partial), key=str))
            self.assertNotIn(active, pending)

    def test_no_argument_dispatches_all_pending_and_second_call_is_noop(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            first = self.burst(root, name="first")
            second = self.burst(root, name="second")
            outputs = {
                folder: folder.parent / f"{folder.name}.mp4"
                for folder in (first.parent / "first", second.parent / "second")
            }

            def dispatch(folder: Path, **kwargs: object) -> Path:
                outputs[folder].write_bytes(b"encoded")
                return outputs[folder]

            with (
                mock.patch.object(clip, "telemetry_directory", return_value=root),
                mock.patch.object(clip, "convert", side_effect=dispatch),
            ):
                self.assertEqual(clip.main([]), 0)
            with (
                mock.patch.object(clip, "telemetry_directory", return_value=root),
                mock.patch.object(clip, "convert") as convert,
            ):
                self.assertEqual(clip.main([]), 0)
                convert.assert_not_called()

    # Skipped loudly rather than failed where ffmpeg is absent, so a laptop without it can still run
    # the rest; CI installs ffmpeg so this one always runs there.
    @unittest.skipUnless(shutil.which("ffmpeg"), "ffmpeg is not on PATH")
    def test_real_ffmpeg_timing_output_and_source_preservation(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            source_bytes = {path: path.read_bytes() for path in folder.glob("frame-*.png")}
            metadata_bytes = (folder / "burst.json").read_bytes()
            real_run = subprocess.run

            def old_ffmpeg(command: list[str], **kwargs: Any) -> Any:
                self.assertNotIn("-fps_mode", command)
                return real_run(command, **kwargs)

            with mock.patch.object(clip.subprocess, "run", side_effect=old_ffmpeg):
                output = clip.convert(folder, mp4=True)
            self.assertEqual(output, (folder.parent / "burst-special.mp4").resolve())
            self.assertTrue(output.is_file())
            self.assertEqual(metadata_bytes, (folder / "burst.json").read_bytes())
            self.assertEqual(source_bytes, {path: path.read_bytes() for path in folder.glob("frame-*.png")})
            probe = __import__("subprocess").run(
                [
                    "ffprobe",
                    "-v",
                    "error",
                    "-show_entries",
                    "format=duration:stream=pix_fmt,width,height",
                    "-of",
                    "default=noprint_wrappers=1",
                    str(output),
                ],
                check=True,
                capture_output=True,
                text=True,
            )
            self.assertIn("pix_fmt=yuv420p", probe.stdout)
            self.assertIn("width=18", probe.stdout)
            self.assertIn("height=12", probe.stdout)
            duration = float(
                next(line.split("=", 1)[1] for line in probe.stdout.splitlines() if line.startswith("duration="))
            )
            self.assertGreater(duration, 0.45)
            self.assertLess(duration, 0.8)
            decoded_dir = Path(temp) / "decoded"
            decoded_dir.mkdir()
            subprocess.run(
                [
                    "ffmpeg",
                    "-hide_banner",
                    "-loglevel",
                    "error",
                    "-i",
                    str(output),
                    "-vsync",
                    "0",
                    str(decoded_dir / "frame-%02d.png"),
                ],
                check=True,
                capture_output=True,
            )
            decoded_frames = sorted(decoded_dir.glob("frame-*.png"))
            self.assertGreaterEqual(len(decoded_frames), 3)
            expected_colours = ((255, 0, 0), (0, 255, 0), (0, 0, 255))
            for decoded_frame, expected in zip(decoded_frames[:3], expected_colours, strict=True):
                pixel = Image.open(decoded_frame).convert("RGB").getpixel((5, 5))
                assert isinstance(pixel, tuple)
                self.assertEqual(max(range(3), key=pixel.__getitem__), max(range(3), key=expected.__getitem__))

    def test_a_webp_clip_keeps_the_recorded_times_and_needs_no_ffmpeg(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            with mock.patch.object(clip.shutil, "which", return_value=None):
                output = clip.convert(folder)
            self.assertEqual(output, (folder.parent / "burst-special.clip.webp").resolve())
            lengths = []
            colours = []
            with Image.open(output) as animation:
                self.assertEqual(animation.size, (17, 11))
                for index in range(getattr(animation, "n_frames", 1)):
                    animation.seek(index)
                    animation.load()
                    lengths.append(animation.info["duration"])
                    pixel = animation.convert("RGB").getpixel((5, 5))
                    assert isinstance(pixel, tuple)
                    colours.append(max(range(3), key=pixel.__getitem__))
            self.assertEqual(lengths, [110, 200, 290])
            self.assertEqual(colours, [0, 1, 2])

    def test_a_crop_cuts_every_frame_and_one_that_leaves_the_picture_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            output = clip.convert(folder, crop=(2, 1, 8, 6))
            with Image.open(output) as animation:
                self.assertEqual(animation.size, (8, 6))
            output.unlink()
            with self.assertRaisesRegex(clip.ClipError, "leaves"):
                clip.convert(folder, crop=(12, 0, 8, 6))
            self.assertFalse(output.exists())

    def test_an_output_of_the_other_format_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            for name, mp4 in (("a.mp4", False), ("a.webp", False), ("a.clip.webp", True)):
                with self.subTest(name=name), self.assertRaisesRegex(clip.ClipError, "must end"):
                    clip.convert(folder, Path(temp) / name, mp4=mp4)

    def test_a_converted_burst_is_not_pending_in_either_format(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            folder = self.burst(root)
            (folder.parent / "burst-special.clip.webp").write_bytes(b"x")
            self.assertEqual(clip.find_pending(root), [])
            self.assertEqual(clip.find_pending(root, mp4=True), [folder])

    def test_refuses_overwrite_and_bad_metadata(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            output = folder.parent / "burst-special.clip.webp"
            output.write_bytes(b"keep")
            with self.assertRaises(clip.ClipError):
                clip.convert(folder)
            (folder / "burst.json").write_text(
                json.dumps(
                    {
                        "schema_version": 1,
                        "frames": [
                            {"file": "frame-0001.png", "elapsed_seconds": 0.2},
                            {"file": "frame-0002.png", "elapsed_seconds": 0.1},
                        ],
                        "duration_seconds": 1,
                        "target_fps": 12,
                        "status": "complete",
                    }
                ),
                encoding="utf-8",
            )
            output.unlink()
            with self.assertRaises(clip.ClipError):
                clip.convert(folder)

    def test_cancelled_burst_requires_explicit_and_missing_frame_is_actionable(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp), status="cancelled")
            with self.assertRaises(clip.ClipError):
                clip.read_metadata(folder, allow_partial=False)
            (folder / "frame-0002.png").unlink()
            with self.assertRaisesRegex(clip.ClipError, "missing"):
                clip.convert(folder, explicit=True)

    def test_missing_ffmpeg_is_actionable(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            folder = self.burst(Path(temp))
            with (
                mock.patch.object(clip.shutil, "which", return_value=None),
                self.assertRaisesRegex(clip.ClipError, "ffmpeg"),
            ):
                clip.convert(folder, mp4=True)


if __name__ == "__main__":
    unittest.main()
