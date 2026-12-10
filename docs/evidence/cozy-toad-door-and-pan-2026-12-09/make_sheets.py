"""Builds this folder's review pictures from the renders and bursts its README names.
Usage: python make_sheets.py <door previews dir> <before burst dir> <after burst dir> <out dir>
       python make_sheets.py --skip <skipped-shot burst dir> <out dir>"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

BACKGROUND = (138, 138, 138)


def door_sheet(previews: Path, out: Path) -> None:
    names = [("A closed", "door@4x.png"), ("B open (new)", "home_door_open@4x.png"),
             ("C sealed", "home_door_sealed@4x.png")]
    tiles = [Image.open(previews / name).convert("RGBA") for _, name in names]
    width = sum(t.width for t in tiles) + 40 * (len(tiles) + 1)
    height = max(t.height for t in tiles) + 60
    sheet = Image.new("RGB", (width, height), BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    x = 40
    for (label, _), tile in zip(names, tiles):
        sheet.paste(tile, (x, 40), tile)
        draw.text((x, 12), label, fill=(20, 20, 20))
        x += tile.width + 40
    sheet.save(out)


def strip(burst: Path, first: int, last: int, out: Path, scale: float = 0.25) -> None:
    frames = [Image.open(burst / f"frame-{i:04d}.png").convert("RGB") for i in range(first, last + 1)]
    w, h = int(frames[0].width * scale), int(frames[0].height * scale)
    columns = 4
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 30))
    draw = ImageDraw.Draw(sheet)
    for n, frame in enumerate(frames):
        cx, cy = 6 + (n % columns) * (w + 6), 6 + (n // columns) * (h + 22)
        sheet.paste(frame.resize((w, h), Image.LANCZOS), (cx, cy + 16))
        draw.text((cx, cy), f"frame {first + n}", fill=(230, 230, 230))
    sheet.save(out)


def door_strip(burst: Path, first: int, last: int, out: Path) -> None:
    box = (640, 110, 820, 380)
    frames = [Image.open(burst / f"frame-{i:04d}.png").convert("RGB").crop(box)
              for i in range(first, last + 1)]
    w, h = frames[0].size
    columns = 8
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 30))
    draw = ImageDraw.Draw(sheet)
    for n, frame in enumerate(frames):
        cx, cy = 6 + (n % columns) * (w + 6), 6 + (n // columns) * (h + 22)
        sheet.paste(frame, (cx, cy + 16))
        draw.text((cx, cy), f"frame {first + n}", fill=(230, 230, 230))
    sheet.save(out)


def main() -> None:
    if sys.argv[1] == "--skip":
        skip, out = Path(sys.argv[2]), Path(sys.argv[3])
        out.mkdir(parents=True, exist_ok=True)
        strip(skip, 4, 19, out / "skip-burst-frames-4-19.png")
        door_strip(skip, 4, 19, out / "skip-burst-door-frames-4-19.png")
        return
    previews, before, after, out = (Path(a) for a in sys.argv[1:5])
    out.mkdir(parents=True, exist_ok=True)
    door_sheet(previews, out / "doors-closed-open-sealed-4x.png")
    strip(before, 12, 23, out / "before-burst-frames-12-23.png")
    strip(after, 13, 28, out / "after-burst-frames-13-28.png")
    door_strip(after, 13, 28, out / "after-burst-door-frames-13-28.png")


if __name__ == "__main__":
    main()
