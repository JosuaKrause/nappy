"""Builds this folder's review sheets from the bursts its README names.
Usage: python3 -I make_sheets.py whole <burst dir>... <out.png>   every third frame of the bursts, in order
       python3 -I make_sheets.py end <burst dir> <first> <last> <out.png>   consecutive frames, larger"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def frames_of(burst: Path) -> list[Path]:
    return sorted(burst.glob("frame-*.png"))


def sheet(tiles: list[tuple[str, Image.Image]], columns: int, out: Path) -> None:
    w, h = tiles[0][1].size
    rows = (len(tiles) + columns - 1) // columns
    canvas = Image.new("RGB", (columns * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 30))
    draw = ImageDraw.Draw(canvas)
    for n, (label, image) in enumerate(tiles):
        cx, cy = 6 + (n % columns) * (w + 6), 6 + (n // columns) * (h + 22)
        canvas.paste(image, (cx, cy + 16))
        draw.text((cx, cy), label, fill=(230, 230, 230))
    canvas.save(out)


def whole(bursts: list[Path], out: Path) -> None:
    tiles = []
    for b, burst in enumerate(bursts):
        for i, path in enumerate(frames_of(burst)):
            if i % 3 == 0:
                image = Image.open(path).convert("RGB")
                image = image.resize((image.width // 4, image.height // 4), Image.LANCZOS)
                tiles.append((f"burst {b + 1} frame {i}", image))
    sheet(tiles, 6, out)


def end(burst: Path, first: int, last: int, out: Path) -> None:
    paths = frames_of(burst)
    tiles = []
    for i in range(first, last + 1):
        image = Image.open(paths[i]).convert("RGB")
        image = image.resize((int(image.width * 0.45), int(image.height * 0.45)), Image.LANCZOS)
        tiles.append((f"frame {i}", image))
    sheet(tiles, 3, out)


if __name__ == "__main__":
    if sys.argv[1] == "whole":
        whole([Path(p) for p in sys.argv[2:-1]], Path(sys.argv[-1]))
    else:
        end(Path(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), Path(sys.argv[5]))
