#!/usr/bin/env python3
"""Tests for tools/lib_picture_metadata.py: what each format may carry and what is refused."""

from __future__ import annotations

import gzip
import io
import struct
import sys
import unittest
import zlib
from pathlib import Path
from typing import Any

from PIL import Image, ImageCms
from PIL.PngImagePlugin import PngInfo

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_picture_metadata

SRGB = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
# The same profile under another name: one the colors are taken to need.
WIDE = SRGB.replace("sRGB".encode("utf-16-be"), "wide".encode("utf-16-be"))


def place() -> Image.Exif:
    """Camera data with a place in it: a latitude and a longitude."""
    exif = Image.Exif()
    exif[0x8825] = {1: "N", 2: (52.0, 30.0, 0.0), 3: "E", 4: (13.0, 24.0, 0.0)}
    return exif


def encoded(kind: str, frames: int = 1, **options: Any) -> bytes:
    pictures = [Image.new("RGB", (8, 8), (80 * index, 40, 200)) for index in range(frames)]
    out = io.BytesIO()
    if frames > 1:
        options |= {"save_all": True, "append_images": pictures[1:], "duration": 100, "loop": 0}
    pictures[0].save(out, kind, **options)
    return out.getvalue()


def png_with(tag: bytes, body: bytes) -> bytes:
    """A clean PNG with one more chunk before its end."""
    data = encoded("PNG")
    chunk = struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))
    return data[:-12] + chunk + data[-12:]


class CarriedTests(unittest.TestCase):
    def test_a_plain_picture_or_clip_of_each_format_is_clean(self) -> None:
        for name, data in (
            ("a.webp", encoded("WEBP")),
            ("a.webp", encoded("WEBP", lossless=True)),
            ("a.clip.webp", encoded("WEBP", frames=3)),
            ("a.png", encoded("PNG")),
            ("a.apng", encoded("PNG", frames=3)),
            ("a.jpg", encoded("JPEG")),
            ("a.jpeg", encoded("JPEG", progressive=True)),
            ("a.gif", encoded("GIF")),
            ("a.gif", encoded("GIF", frames=3)),
        ):
            with self.subTest(name=name, bytes=len(data)):
                self.assertIsNone(lib_picture_metadata.refusal(data, name))
                self.assertEqual(lib_picture_metadata.carried(data), [])

    def test_a_place_in_a_picture_is_found(self) -> None:
        for name, kind in (("a.webp", "WEBP"), ("a.png", "PNG"), ("a.jpg", "JPEG")):
            with self.subTest(name=name):
                data = encoded(kind, exif=place())
                with Image.open(io.BytesIO(data)) as opened:
                    self.assertEqual(opened.getexif().get_ifd(0x8825)[1], "N")
                self.assertIn("EXIF data", lib_picture_metadata.refusal(data, name) or "")

    def test_text_comments_and_xmp_are_found(self) -> None:
        text = PngInfo()
        text.add_text("File", "/somewhere/model.blend")
        for name, data, said in (
            ("a.png", encoded("PNG", pnginfo=text), "a tEXt chunk"),
            ("a.png", png_with(b"tIME", b"\x07\xea\x0c\x19\x0c\x00\x00"), "a tIME chunk"),
            ("a.webp", encoded("WEBP", xmp=b"<x:xmpmeta/>"), "XMP data"),
            ("a.jpg", encoded("JPEG", comment=b"taken at home"), "a comment"),
            ("a.gif", encoded("GIF", comment=b"taken at home"), "a comment"),
            ("a.jpg", encoded("JPEG") + b"a second picture", "bytes after the end"),
            ("a.png", encoded("PNG") + b"more", "bytes after the end"),
            ("a.webp", encoded("WEBP") + b"more", "bytes after the end"),
            ("a.gif", encoded("GIF") + b"more", "bytes after the end"),
        ):
            with self.subTest(said=said, name=name):
                self.assertIn(said, lib_picture_metadata.refusal(data, name) or "")

    def test_a_profile_is_taken_only_where_the_colors_need_it(self) -> None:
        for name, kind in (("a.webp", "WEBP"), ("a.png", "PNG"), ("a.jpg", "JPEG")):
            with self.subTest(name=name):
                self.assertIn("sRGB", lib_picture_metadata.refusal(encoded(kind, icc_profile=SRGB), name) or "")
                self.assertIsNone(lib_picture_metadata.refusal(encoded(kind, icc_profile=WIDE), name))
                self.assertIn(
                    "cannot be read through",
                    lib_picture_metadata.refusal(encoded(kind, icc_profile=b"junk"), name) or "",
                )

    def test_a_format_that_cannot_be_read_through_is_refused(self) -> None:
        for name, data in (
            ("a.mp4", b"\x00\x00\x00\x18ftypmp42"),
            ("a.mov", b"plain words"),
            ("a.bmp", encoded("BMP")),
            ("a.tif", encoded("TIFF")),
            ("a.webp", b"not a picture"),
            ("a.png", b""),
        ):
            with self.subTest(name=name):
                self.assertIn("cannot be read through", lib_picture_metadata.refusal(data, name) or "")

    def test_a_picture_under_another_ending_is_refused(self) -> None:
        for name, kind in (("a.webp", "PNG"), ("notes.txt", "JPEG"), ("README", "GIF")):
            with self.subTest(name=name):
                self.assertIn("under another ending", lib_picture_metadata.refusal(encoded(kind), name) or "")

    def test_a_cut_picture_is_refused(self) -> None:
        for name, kind in (("a.webp", "WEBP"), ("a.png", "PNG"), ("a.jpg", "JPEG"), ("a.gif", "GIF")):
            with self.subTest(name=name):
                data = encoded(kind)
                self.assertIn(
                    "cannot be read through", lib_picture_metadata.refusal(data[: len(data) // 2], name) or ""
                )

    def test_text_is_taken_and_another_binary_is_not(self) -> None:
        for name, data in (
            ("README.md", "Taken because…\n".encode()),
            ("run.log.gz", gzip.compress(b"a line\n")),
            ("door.svg", b"<svg/>"),
        ):
            with self.subTest(name=name):
                self.assertIsNone(lib_picture_metadata.refusal(data, name))
        for name, data in (
            ("model.blend", b"BLENDER\x00\x01"),
            ("a.zip", b"PK\x03\x04\x00\xff"),
            ("a.gz", b"\x1f\x8b"),
        ):
            with self.subTest(name=name):
                self.assertIn("neither a picture nor text", lib_picture_metadata.refusal(data, name) or "")


if __name__ == "__main__":
    unittest.main()
