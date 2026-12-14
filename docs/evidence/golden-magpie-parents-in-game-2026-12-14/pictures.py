"""Reduces the rendered parents and stroller to the game's size and writes the pictures the game draws.

    uv run python pictures.py --her DIR --him DIR --strollers DIR --out DIR

Run from the repository root. `--her` and `--him` hold what `her.py` and `his.py` wrote, `--strollers` what
`strollers.py` beside this file wrote. It writes `mother/`, `father/` and `stroller/`, each picture named for what it
shows and the way it faces on the map, and `pictures.json` with the canvases and the stroller's offsets.

A render is reduced as `compose.py` of the mother's first folder reduces it, so a picture is the one the player has
seen. Then empty rows and columns are put round it until the ground is in the middle across and equally far from
the lower edge in every picture of a figure: the game stands a picture by the middle of its lower edge.
"""

import argparse
import json
from pathlib import Path

from PIL import Image

SCALE = 16
WAYS = {
    "east": "side",
    "south-east": "front_diagonal",
    "south": "front",
    "south-west": "front_diagonal_west",
    "west": "side_west",
    "north-west": "back_diagonal_west",
    "north": "back",
    "north-east": "back_diagonal",
}
POSES = {"stand": 1, "walk": 8, "run": 8}
# The pictures of the wheels as they roll. From an end nothing of their inside shows, so one picture is all there is.
WHEELS, SEEN_FROM_AN_END = 3, ("south", "north")


def rolled(way):
    """The file of the stroller going `way` for each picture of its wheels, named as `RollingWheels.picture()` asks."""
    frames = 1 if way in SEEN_FROM_AN_END else WHEELS
    return {way if frame == 0 else f"{way}_{frame}": frame for frame in range(frames)}


def reduced(path, canvas):
    """A render at the game's size, each pixel the mean of those it covers."""
    return Image.open(path).convert("RGBa").resize(tuple(canvas), Image.Resampling.BOX).convert("RGBA")


def even(views):
    """The canvas of each view with the ground in the middle across and as far from its lower edge as in the others."""
    above = max(y for _size, (_x, y) in views.values())
    below = max(size[1] - y for size, (_x, y) in views.values())
    return {
        view: ((2 * max(x, size[0] - x), above + below), (max(x, size[0] - x), above))
        for view, (size, (x, _y)) in views.items()
    }


def place(picture, anchor, canvas):
    size, ground = canvas
    made = Image.new("RGBA", size)
    made.paste(picture, (ground[0] - anchor[0], ground[1] - anchor[1]))
    return made


def whole_canvas(view, table):
    """A view's canvas in the renders; the stroller's going west is the eastern one turned over."""
    if view in table:
        return tuple(table[view][0]), tuple(table[view][1])
    (width, height), (x, y) = table[view.removesuffix("_west")]
    return (width, height), (width - x, y)


def main():
    parser = argparse.ArgumentParser(
        prog="pictures.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--her", type=Path, required=True, help="the renders of her.py")
    parser.add_argument("--him", type=Path, required=True, help="the renders of his.py")
    parser.add_argument("--strollers", type=Path, required=True, help="the renders of strollers.py")
    parser.add_argument("--out", type=Path, required=True, help="the folder the three folders go to")
    options = parser.parse_args()
    told = {}
    report = {
        name: json.loads((folder / "report.json").read_text())
        for name, folder in (("mother", options.her), ("father", options.him), ("stroller", options.strollers))
    }
    if not report["mother"]["offsets"] == report["father"]["offsets"] == report["stroller"]["offsets"]:
        raise SystemExit("the stroller does not stand at the same place before both parents")
    for name, folder in (("mother", options.her), ("father", options.him), ("stroller", options.strollers)):
        table = report[name]["stroller canvas" if name == "stroller" else "her canvas"]
        views = {view: whole_canvas(view, table) for view in WAYS.values()}
        canvases = even(views)
        (options.out / name).mkdir(parents=True, exist_ok=True)
        for way, view in WAYS.items():
            if name == "stroller":
                shown = {file: f"stroller_{view}_{frame}" for file, frame in rolled(way).items()}
            else:
                shown = {
                    f"{pose}_{way}" + (f"_{frame}" if frames > 1 else ""): f"mother_{pose}_{view}_{frame}"
                    for pose, frames in POSES.items()
                    for frame in range(frames)
                }
            for file, render in shown.items():
                size, anchor = views[view]
                picture = reduced(folder / f"{render}@{SCALE}x.png", size)
                place(picture, anchor, canvases[view]).save(options.out / name / f"{file}.png", optimize=True)
        told[name] = {way: {"canvas": canvases[view][0], "ground": canvases[view][1]} for way, view in WAYS.items()}
    told["stroller's place"] = {way: report["mother"]["offsets"][view] for way, view in WAYS.items()}
    (options.out / "pictures.json").write_text(json.dumps(told, indent=1) + "\n")
    print(json.dumps(told))


if __name__ == "__main__":
    main()
