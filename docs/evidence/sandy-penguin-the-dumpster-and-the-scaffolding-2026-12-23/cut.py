"""Cuts a clip out of the pictures Godot's movie writer made of a run at 60 a second: every third picture, 50 ms each, looping.

The encoder joins equal pictures into one that stays longer, which stutters where it is shown; each of those is taken apart
again here, so that every picture of the file lasts 50 ms (a held one is followed by one clear pixel for each 50 ms more).

    uv run python cut.py --frames DIR --out FILE --from N --to N --box LEFT TOP RIGHT BOTTOM [--times N] [--quality N]
"""

import argparse
import io
import struct
from pathlib import Path

from PIL import Image


LASTS = 50


def chunks(data):
    """The chunks of a RIFF body, as (name, payload)."""
    at = 0
    while at + 8 <= len(data):
        size = struct.unpack("<I", data[at + 4 : at + 8])[0]
        yield data[at : at + 4], data[at + 8 : at + 8 + size]
        at += 8 + size + size % 2


def chunk(name, payload):
    return name + struct.pack("<I", len(payload)) + payload + b"\0" * (len(payload) % 2)


def take_holds_apart(path):
    """Writes `path` again with every picture `LASTS` ms long; returns how long each lasts then."""
    clear = io.BytesIO()
    Image.new("RGBA", (1, 1), (0, 0, 0, 0)).save(clear, "WEBP", lossless=True)
    pixel = b"".join(chunk(n, p) for n, p in chunks(clear.getvalue()[12:]) if n == b"VP8L")
    lasts = LASTS.to_bytes(3, "little")
    out = b""
    lengths = []
    for name, payload in chunks(path.read_bytes()[12:]):
        if name == b"VP8X":
            payload = bytes([payload[0] | 0x10]) + payload[1:]
        if name != b"ANMF":
            out += chunk(name, payload)
            continue
        pictures = round(int.from_bytes(payload[12:15], "little") / LASTS)
        out += chunk(name, payload[:12] + lasts + payload[15:])
        out += chunk(name, bytes(12) + lasts + b"\0" + pixel) * (pictures - 1)
        lengths += [LASTS] * pictures
    path.write_bytes(b"RIFF" + struct.pack("<I", len(out) + 4) + b"WEBP" + out)
    return lengths


def main():
    parser = argparse.ArgumentParser(prog="cut.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--frames", type=Path, required=True, help="the folder with f00000000.png and on")
    parser.add_argument("--out", type=Path, required=True, help="the .webp to write")
    parser.add_argument("--from", type=int, default=0, dest="first", help="the first picture (0)")
    parser.add_argument("--to", type=int, required=True, help="the picture to stop before")
    parser.add_argument("--box", type=int, nargs=4, required=True, help="the part of the screen that is kept")
    parser.add_argument("--times", type=int, default=1, help="how many times as large, its pixels kept square (1)")
    parser.add_argument("--quality", type=int, default=80, help="the lossy quality (80)")
    options = parser.parse_args()
    pictures = []
    for n in range(options.first, options.to, 3):
        picture = Image.open(options.frames / f"f{n:08d}.png").convert("RGB").crop(options.box)
        size = (picture.width * options.times, picture.height * options.times)
        pictures.append(picture.resize(size, Image.Resampling.NEAREST) if options.times > 1 else picture)
    pictures[0].save(options.out, save_all=True, append_images=pictures[1:], duration=LASTS, loop=0,
                     quality=options.quality, method=4)
    if len(take_holds_apart(options.out)) != len(pictures):
        raise SystemExit("the file has not as many pictures as were cut")
    print(f"{options.out.name}: {len(pictures)} pictures, {options.out.stat().st_size / 1024:.0f} KiB")


if __name__ == "__main__":
    main()
