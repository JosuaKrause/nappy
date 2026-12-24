"""Makes the clip of her coming out of her door and the check of where she walks, from one recorded start of a day.

    uv run python clip.py --frames FOLDER --rows FILE.csv --out FOLDER

FOLDER has the numbered pictures of `tests/probes/day_start_frames.gd` and FILE.csv is what it writes beside them: a row for
every picture, the last for the last. OUT gets:

- `she-comes-out.webp`: one picture in three of a run at 60 a second, so 50 ms each and the game's own pace, as large as on the
  screen and beside it three times as large.
- `where-she-walks.png`: her door three times as large, and every picture of the walk as two marks, her feet yellow and the
  stroller's wheels white. The lobby's floor is tinted blue, from the sill to where its far wall stands, which is over the
  lintel. The script fails when a mark lies above that.
"""

import argparse
import csv
from pathlib import Path

from PIL import Image, ImageDraw

HERE = (565, 75, 715, 390)  # what is cut out of the screen, 1280 by 720, the view at rest where play begins
SILL, LINTEL, FAR_WALL = 5.8, 47.0, 69.8  # rows over the foot of the wall: where the lobby's floor begins, the door's
# head, and where the floor ends (`lobby.py`: 64 rows of floor from the inside of the street's wall)
HALF = 16.0  # half the opening
WHEELS = 10.0  # how far below her the stroller stands, going down the screen (`PushingFigure.STROLLER_PLACES`)
WAITS = 32.0 + 47.0  # how far over the foot of the wall she waits (`DoorStepOut.WAITS_BEHIND` over `HomeDoor.doorway()`)


def enlarged(one):
    return one.resize((one.width * 3, one.height * 3), Image.Resampling.NEAREST)


def beside(one):
    made = Image.new("RGB", (one.width * 4 + 8, one.height * 3), "#1a191d")
    made.paste(one, (0, one.height))
    made.paste(enlarged(one), (one.width + 8, 0))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("frames", "rows", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    rows = list(csv.DictReader(options.rows.open()))
    last = max(int(path.stem.split("-")[1]) for path in options.frames.glob("frame-*.jpg"))
    number = {k: last - len(rows) + 1 + k for k in range(len(rows))}
    ys = [float(row["her_y"]) for row in rows]
    foot = ys[0] + WAITS

    def picture(k):
        return Image.open(options.frames / f"frame-{number[k]:05d}.jpg").convert("RGB").crop(HERE)

    off = next(k for k, y in enumerate(ys) if y > ys[0])
    there = next(k for k, y in enumerate(ys) if y >= ys[-1] - 5.0)
    shown = [beside(picture(k)) for k in range(off - 23, there + 18, 3)]
    clip = options.out / "she-comes-out.webp"
    shown[0].save(clip, save_all=True, append_images=shown[1:], duration=50, loop=0, quality=80, method=4)

    made = enlarged(picture(off - 6)).convert("RGBA")
    middle = (float(rows[off]["her_x"]) - float(rows[off]["camera_x"])) * 2 + 640 - HERE[0]
    ground = (foot - float(rows[off]["camera_y"])) * 2 + 360 - HERE[1]

    def at(across, over):
        return ((middle + across * 2) * 3, (ground - over * 2) * 3)

    tint = Image.new("RGBA", made.size, (0, 0, 0, 0))
    ImageDraw.Draw(tint).rectangle((*at(-HALF, FAR_WALL), *at(HALF, SILL)), fill=(60, 130, 255, 70))
    made = Image.alpha_composite(made, tint)
    draw, marks = ImageDraw.Draw(made), []
    for k in range(off, there + 1, 3):
        for across, below, color in ((-4.0, 0.0, "#ffe14a"), (4.0, WHEELS, "#ffffff")):
            over = foot - ys[k] - below
            if over > LINTEL:
                continue  # behind the wall over the door, not drawn
            marks.append(over)
            x, y = at(across, over)
            draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=color, outline="black")
    if max(marks) > FAR_WALL:
        raise SystemExit("she is seen where the lobby has no floor")
    inside = [over for over in marks if over > SILL]
    print(f"{len(shown)} pictures; {len(inside)} marks in the lobby, the highest {max(inside):.1f} of {FAR_WALL} rows of floor")
    made.convert("RGB").save(options.out / "where-she-walks.png", optimize=True)


if __name__ == "__main__":
    main()
