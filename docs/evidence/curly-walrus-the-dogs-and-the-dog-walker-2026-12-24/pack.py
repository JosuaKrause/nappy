"""Cuts what `render.py` wrote to the game's canvases: one sheet a pose, and `things.json`, what the game has to know of them.

    uv run python pack.py --from DIR --out DIR [--game DIR]

A family has one canvas for all its pictures, the smallest that holds every one, and `foot`, the pixel of it over the ground
the figure stands on. A sheet has a row for each way, in the order `ways` has them, and a column for each picture. `cycle` is
the ground one cycle of a gait covers along each way, in pixels of the map: a picture is `ground covered / cycle` of the way
through, and then no paw or shoe slides. `leash` is where the leash is held (the man's hand) or tied (a dog's collar) in every
picture, from the foot point, x to the right and y down. The dogs' western ways are the eastern ones mirrored, x and all.

`--game` writes the pictures the game shows as well, a file each, by the names its figures ask for (`GAME`, `FOLDERS`), and
prints the canvases and foot points its code states. A canvas of these has the foot in its middle across, since the game
mirrors a picture about its middle. The game leaves out what it never shows: whoever walks a dog never stops, nor does the
loose dog, and nobody turns on the spot.
"""

import argparse
import json
import math
from pathlib import Path

from PIL import Image

ANCHOR = (38, 46)  # `render.py`'s
DOWN = math.sin(math.radians(40.0))
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
FAMILIES = ("man", "walked", "loose", "charging")
# The picture that stands for a dog on a badge and in a thought (`badge.png`), and the line round the dark one.
BADGES = {"walked": "walk-bark_east_4", "loose": "sprint-bark_east_6", "charging": "sprint_east_6"}
EDGE = (214, 205, 190, 255)
FOLDERS = {"man": "dog-walker", "walked": "walked-dog", "loose": "loose-dog", "charging": "charging-dog"}
# The poses the game shows, by the word its file carries.
GAME = {
    "man": {"walks": "walk"},
    "walked": {"walk": "walk", "walk_bark": "walk-bark"},
    "loose": {"gallop": "sprint", "gallop_bark": "sprint-bark"},
    "charging": {"sits": "sit", "rises": "rise", "alert": "alert", "alert_bark": "alert-bark", "gallop": "sprint", "trot": "jog"},
}  # fmt: skip


def ground_share(way):
    """The pixels of the map one unit of the model's ground covers along a way (`shapes.py`)."""
    angle = math.radians(WAYS.index(way) * 45.0)
    return 1.0 / math.hypot(math.cos(angle), math.sin(angle) / DOWN)


def spot(point, way):
    """Where a point of a figure headed `way` is on the map, from the ground it stands on (`shapes.py`, `seen_at()`)."""
    angle = -math.radians(WAYS.index(way) * 45.0)
    turned = math.atan2(math.sin(angle) / DOWN, math.cos(angle))
    x, y, z = point
    ahead = x * math.sin(turned) + y * math.cos(turned)
    return x * math.cos(turned) - y * math.sin(turned), -(ahead * DOWN + z * math.cos(math.radians(40.0)))


# The leash the loose dog drags hangs from the right side of its collar down past the chest and the elbow, and meets the ground
# beside its hind legs: the two places after the collar, ahead of its middle, to its left and up.
DRAG = ((2.2, -3.6, 3.4), (-3.4, -3.4, 0.0))
WEST = {"west": "east", "south-west": "south-east", "north-west": "north-east"}


def drag(way):
    """Those two places on the map; a western picture is an eastern one mirrored, and the leash with it."""
    side = -1.0 if way in WEST else 1.0
    return [(round(side * x, 2), round(y, 2)) for x, y in (spot(point, WEST.get(way, way)) for point in DRAG)]


def box_of(pictures):
    boxes = [picture.getbbox() for picture in pictures]
    return (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))


def page_of(pictures):
    """Every picture cut to what is on it, in rows on one page, a pixel apart: about what an atlas page makes of them."""
    cut = sorted((p.crop(p.getbbox()) for p in pictures), key=lambda p: -p.height)
    wide, x, y, row, places = 1024, 0, 0, 0, []
    for picture in cut:
        if x + picture.width > wide:
            x, y, row = 0, y + row, 0
        places.append((x, y))
        x, row = x + picture.width + 1, max(row, picture.height + 1)
    page = Image.new("RGBA", (wide, y + row))
    for picture, place in zip(cut, places, strict=True):
        page.paste(picture, place)
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--from", dest="source", type=Path, required=True, help="`render.py`'s folder")
    parser.add_argument("--out", type=Path, help="where the sheets and the table go")
    parser.add_argument("--game", type=Path, help="where the game's own files go, a folder a family")
    options = parser.parse_args()
    raw, out = options.source / "raw", options.out
    if options.game:
        for_the_game(raw, options.game)
    if out is None:
        return
    out.mkdir(parents=True, exist_ok=True)
    table, everything = {}, {"pictures": [], "shadows": []}
    for family in FAMILIES:
        poses, laid = {}, {}
        for told in sorted(raw.glob(f"{family}_*.json")):
            pose = told.stem[len(family) + 1 :]
            its = json.loads(told.read_text())
            ways = list(its["leash"])
            laid[pose] = [[Image.open(raw / family / f"{pose}_{way}_{n:02d}.png").convert("RGBA") for n in range(its["pictures"])] for way in ways]
            poses[pose] = {"pictures": its["pictures"], "ways": ways}
            if "cycle" in its:
                poses[pose]["cycle"] = {way: round(its["cycle"] * ground_share(way), 2) for way in WAYS}
            if family != "charging":
                poses[pose]["leash"] = its["leash"]
            if its["shadows"]:
                poses[pose]["shadows"] = its["shadows"]
        flat = [picture for rows in laid.values() for row in rows for picture in row]
        box = box_of(flat)
        canvas, foot = (box[2] - box[0], box[3] - box[1]), (ANCHOR[0] - box[0], ANCHOR[1] - box[1])
        for pose, rows in laid.items():
            sheet(rows, box, canvas).save(out / f"{family}_{pose}.png", optimize=True)
        everything["pictures"] += flat
        table[family] = {"canvas": canvas, "foot": foot, "poses": poses}
        if family == "loose":
            table[family]["drag"] = {way: drag(way) for way in WAYS}
        dark = {pose: [[Image.open(raw / "shadows" / f"{family}_{pose}_{way}_{k:02d}.png").convert("RGBA") for k in range(its["shadows"])] for way in WAYS] for pose, its in poses.items() if "shadows" in its and (raw / "shadows" / f"{family}_{pose}_east_00.png").exists()}
        if dark:
            flat = [picture for rows in dark.values() for row in rows for picture in row]
            box = box_of(flat)
            canvas = (box[2] - box[0], box[3] - box[1])
            for pose, rows in dark.items():
                sheet(rows, box, canvas).save(out / f"{family}_{pose}_shadow.png", optimize=True)
            table[family]["shadow"] = {"canvas": canvas, "foot": (ANCHOR[0] - box[0], ANCHOR[1] - box[1])}
            everything["shadows"] += flat
        print(family, table[family]["canvas"], table[family]["foot"], {pose: its["pictures"] * len(its["ways"]) for pose, its in poses.items()})
    (out / "things.json").write_text(json.dumps(table, separators=(",", ":")) + "\n")
    for kind, pictures in everything.items():
        if pictures:
            page = page_of(pictures)
            path = options.source / f"page_{kind}.png"
            page.save(path, optimize=True)
            area = sum((b[2] - b[0]) * (b[3] - b[1]) for b in (p.getbbox() for p in pictures))
            print(kind, len(pictures), "pictures,", area * 4, "bytes in memory,", path.stat().st_size, "bytes as a page")


def for_a_badge(picture, edged):
    """The picture cut to what is drawn on it, so that a badge or a thought shows it as large as it can, and with a pale line of
    one pixel round it for a dog too dark for the badge's own dark ground."""
    cut = picture.crop(picture.getbbox())
    if not edged:
        return cut
    made, solid = Image.new("RGBA", (cut.width + 2, cut.height + 2)), cut.getchannel("A").point(lambda a: 255 if a > 96 else 0)
    for at in ((0, 1), (1, 0), (2, 1), (1, 2)):
        made.paste(Image.new("RGBA", cut.size, EDGE), at, solid)
    made.alpha_composite(cut, (1, 1))
    return made


def for_the_game(raw, out):
    """Every picture and shadow the game shows, a file each, and what its code has to say of them."""
    for family, words in GAME.items():
        shown, dark = {}, {}
        for pose, word in words.items():
            for kind, start, found in (("", f"{pose}_", shown), ("shadows", f"{family}_{pose}_", dark)):
                for path in sorted((raw / (kind or family)).glob(f"{start}*.png")):
                    way, _, n = path.stem[len(start) :].partition("_")
                    if way in WAYS and n.isdigit():
                        found[f"{word}_{way}_{int(n)}"] = Image.open(path).convert("RGBA")
        folder, long = out / FOLDERS[family], out / "long-shadows"
        for each in (folder, long):
            each.mkdir(parents=True, exist_ok=True)
        box = box_of(shown.values())
        half = max(ANCHOR[0] - box[0], box[2] - ANCHOR[0])
        box = (ANCHOR[0] - half, box[1], ANCHOR[0] + half, box[3])
        for name, picture in shown.items():
            picture.crop(box).save(folder / f"{name}.png", optimize=True)
        if family in BADGES:
            for_a_badge(shown[BADGES[family]], family == "charging").save(folder / "badge.png", optimize=True)
        cast = box_of(dark.values())
        for name, picture in dark.items():
            picture.crop(cast).save(long / f"{FOLDERS[family]}_{name}.png", optimize=True)
        print(FOLDERS[family], len(shown), "pictures", (box[2] - box[0], box[3] - box[1]), "foot", (half, ANCHOR[1] - box[1]), "|", len(dark), "shadows", (cast[2] - cast[0], cast[3] - cast[1]), "foot", (ANCHOR[0] - cast[0], ANCHOR[1] - cast[1]))


def sheet(rows, box, canvas):
    made = Image.new("RGBA", (canvas[0] * len(rows[0]), canvas[1] * len(rows)))
    for y, row in enumerate(rows):
        for x, picture in enumerate(row):
            made.paste(picture.crop(box), (x * canvas[0], y * canvas[1]))
    return made


if __name__ == "__main__":
    main()
