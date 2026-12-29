"""What a picture carries besides its pixels, its times and a color profile its colors need.

A picture from a phone or a desktop can say where and when it was taken, on which machine, and hold
text or a thumbnail of what was cropped away. tools/page-branch.py pushes to a public branch and
tools/evidence_picture.py writes evidence, so both ask this module. A PNG, JPEG, GIF or WebP is read
through part by part against a list of the parts that show the picture, so a part nobody listed counts
as carried. A picture or video in any other format cannot be read through and is refused. A text file
(a README, a manifest, a log, gzipped or not) is taken as it is.
"""

from __future__ import annotations

import gzip
import io
import struct
import zlib
from collections.abc import Callable
from pathlib import PurePath

from PIL import ImageCms

# Endings of a picture or video: a file under one of them is never taken as text.
PICTURE_SUFFIXES = (
    ".webp",
    ".png",
    ".apng",
    ".jpg",
    ".jpeg",
    ".gif",
    ".bmp",
    ".tif",
    ".tiff",
    ".avif",
    ".heic",
    ".heif",
    ".mp4",
    ".mov",
    ".webm",
)

PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
# The pixels (IHDR PLTE IDAT IEND tRNS), an animation's times (acTL fcTL fdAT) and how the pixels are shown.
PNG_CHUNKS = frozenset(b"IHDR PLTE IDAT IEND tRNS acTL fcTL fdAT sRGB gAMA cHRM cICP sBIT bKGD pHYs".split())
WEBP_CHUNKS = frozenset((b"VP8 ", b"VP8L", b"VP8X", b"ALPH", b"ANIM", b"ANMF"))
WEBP_FRAME_CHUNKS = frozenset((b"VP8 ", b"VP8L", b"ALPH"))
WEBP_FRAME_HEADER = 16  # the bytes of an ANMF chunk before the chunks of its frame
NAMED = {b"EXIF": "EXIF data", b"XMP ": "XMP data", b"eXIf": "EXIF data"}
JPEG_PIXELS = frozenset((0xC0, 0xC1, 0xC2, 0xC3, 0xC4, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCC, 0xCD, 0xCE, 0xCF))
JPEG_PIXELS_TOO = frozenset((0xDA, 0xDB, 0xDC, 0xDD))
ICC_APP2 = b"ICC_PROFILE\x00"
GIF_LOOPS = (b"NETSCAPE2.0", b"ANIMEXTS1.0")
TRAILING = "bytes after the end of the picture"
UNNEEDED_PROFILE = "a color profile its colors do not need (sRGB)"


def profile_is_needed(icc: bytes) -> bool:
    """Whether the colors need the profile `icc`: sRGB is what a picture with none is read as.

    A profile that cannot be read is an OSError.
    """
    profile = ImageCms.ImageCmsProfile(io.BytesIO(icc))
    return "srgb" not in ImageCms.getProfileDescription(profile).lower()


def _label(tag: bytes) -> str:
    return tag.decode("latin-1").strip()


def _png(data: bytes) -> list[str]:
    found: list[str] = []
    at = len(PNG_MAGIC)
    while True:
        length, tag = struct.unpack_from(">I4s", data, at)
        body = data[at + 8 : at + 8 + length]
        at += 12 + length
        if at > len(data):
            raise ValueError("a chunk runs past the end of the file")
        if tag == b"iCCP":
            compressed = body[body.index(b"\x00") + 2 :]
            if not profile_is_needed(zlib.decompress(compressed)):
                found.append(UNNEEDED_PROFILE)
        elif tag not in PNG_CHUNKS:
            found.append(NAMED.get(tag, f"a {_label(tag)} chunk"))
        if tag == b"IEND":
            return found + ([TRAILING] if at != len(data) else [])


def _riff_chunks(data: bytes) -> list[tuple[bytes, bytes]]:
    chunks = []
    at = 0
    while at < len(data):
        tag, length = struct.unpack_from("<4sI", data, at)
        body = data[at + 8 : at + 8 + length]
        if len(body) != length:
            raise ValueError("a chunk runs past the end of the file")
        chunks.append((tag, body))
        at += 8 + length + length % 2
    return chunks


def _webp(data: bytes) -> list[str]:
    end = 8 + struct.unpack_from("<I", data, 4)[0]
    if end > len(data):
        raise ValueError("the file is cut short")
    found = [TRAILING] if len(data) > end else []
    for tag, body in _riff_chunks(data[12:end]):
        if tag == b"ICCP":
            if not profile_is_needed(body):
                found.append(UNNEEDED_PROFILE)
        elif tag not in WEBP_CHUNKS:
            found.append(NAMED.get(tag, f"a {_label(tag)} chunk"))
        elif tag == b"ANMF":
            found += [
                f"a {_label(inner)} chunk inside a frame"
                for inner, _ in _riff_chunks(body[WEBP_FRAME_HEADER:])
                if inner not in WEBP_FRAME_CHUNKS
            ]
    return found


def _after_scan(data: bytes, at: int) -> int:
    """Where the next marker stands after the compressed pixels that start at `at`."""
    while True:
        at = data.index(b"\xff", at)
        following = data[at + 1]
        if following == 0x00 or 0xD0 <= following <= 0xD7:
            at += 2
        elif following == 0xFF:
            at += 1
        else:
            return at


def _jpeg(data: bytes) -> list[str]:
    found: list[str] = []
    profile: dict[int, bytes] = {}
    at = 2
    while True:
        if data[at] != 0xFF:
            raise ValueError("no marker where one is due")
        while data[at] == 0xFF:
            at += 1
        marker = data[at]
        at += 1
        if marker == 0xD9:
            break
        if marker == 0x01 or 0xD0 <= marker <= 0xD7:
            continue
        length = struct.unpack_from(">H", data, at)[0]
        body = data[at + 2 : at + length]
        if length < 2 or len(body) != length - 2:
            raise ValueError("a segment runs past the end of the file")
        at += length
        if marker == 0xE0 and body.startswith(b"JFIF\x00"):
            if len(body) != 14 or body[12:14] != b"\x00\x00":
                found.append("a thumbnail")
        elif marker == 0xE2 and body.startswith(ICC_APP2):
            profile[body[12]] = body[14:]
        elif marker == 0xEE and body.startswith(b"Adobe") and len(body) == 12:
            continue
        elif marker == 0xE1:
            found.append("XMP data" if body.startswith(b"http://ns.adobe.com/") else "EXIF data")
        elif marker == 0xFE:
            found.append("a comment")
        elif 0xE0 <= marker <= 0xEF:
            found.append(f"an APP{marker - 0xE0} segment")
        elif marker not in JPEG_PIXELS and marker not in JPEG_PIXELS_TOO:
            found.append(f"a segment of marker 0x{marker:02X}")
        if marker == 0xDA:
            at = _after_scan(data, at)
    if profile and not profile_is_needed(b"".join(profile[number] for number in sorted(profile))):
        found.append(UNNEEDED_PROFILE)
    if at != len(data):
        found.append(TRAILING)
    return found


def _gif_blocks(data: bytes, at: int) -> int:
    """Where the byte after a run of sub-blocks starting at `at` stands."""
    while data[at]:
        at += data[at] + 1
    return at + 1


def _gif(data: bytes) -> list[str]:
    found: list[str] = []
    flags = data[10]
    at = 13 + (3 << ((flags & 7) + 1) if flags & 0x80 else 0)
    while True:
        kind = data[at]
        if kind == 0x3B:
            return found + ([TRAILING] if at + 1 != len(data) else [])
        if kind == 0x2C:
            flags = data[at + 9]
            at += 10 + (3 << ((flags & 7) + 1) if flags & 0x80 else 0)
            at = _gif_blocks(data, at + 1)
        elif kind == 0x21:
            label = data[at + 1]
            application = data[at + 3 : at + 14]
            if label == 0xFE:
                found.append("a comment")
            elif label == 0xFF and application not in GIF_LOOPS:
                found.append(f"a {_label(application)} application block")
            elif label not in (0xF9, 0xFF):
                found.append(f"an extension block 0x{label:02X}")
            at = _gif_blocks(data, at + 2)
        else:
            raise ValueError(f"an unknown block 0x{kind:02X}")


def _format(data: bytes) -> tuple[str, tuple[str, ...], Callable[[bytes], list[str]]] | None:
    """The format the bytes are: its name, the endings it goes under and its reader, or None."""
    if data.startswith(PNG_MAGIC):
        return ("PNG", (".png", ".apng"), _png)
    if data.startswith(b"\xff\xd8\xff"):
        return ("JPEG", (".jpg", ".jpeg"), _jpeg)
    if data.startswith((b"GIF87a", b"GIF89a")):
        return ("GIF", (".gif",), _gif)
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return ("WebP", (".webp",), _webp)
    return None


def carried(data: bytes) -> list[str] | None:
    """What the picture `data` carries beyond what shows it, [] when it is clean.

    None for bytes of no format read here, and a ValueError for a picture that cannot be read through.
    """
    known = _format(data)
    if known is None:
        return None
    try:
        return list(dict.fromkeys(known[2](data)))
    except (IndexError, struct.error, zlib.error, OSError, ValueError, ImageCms.PyCMSError) as error:
        raise ValueError(f"the {known[0]} cannot be read through: {error}") from error


def refusal(data: bytes, name: str) -> str | None:
    """Why the file `name` holding `data` must not be published as it is, or None."""
    suffix = PurePath(name).suffix.lower()
    known = _format(data)
    if known is not None:
        kind, endings, _ = known
        if suffix not in endings:
            return f"is a {kind} under another ending: name it {endings[0]}"
        try:
            found = carried(data)
        except ValueError as error:
            return str(error)
        if found:
            return (
                f"carries {', '.join(found)}: tools/evidence_picture.py writes a copy that holds the pixels, the"
                " times and a color profile the colors need"
            )
        return None
    if suffix in PICTURE_SUFFIXES:
        return "cannot be read through for what it carries: a picture or clip goes as WebP, PNG, JPEG or GIF"
    try:
        text = gzip.decompress(data) if data.startswith(b"\x1f\x8b") else data
        if b"\x00" not in text:
            text.decode("utf-8")
            return None
    except OSError, EOFError, zlib.error, UnicodeDecodeError:
        pass
    return "is neither a picture nor text, so what it carries cannot be checked"
