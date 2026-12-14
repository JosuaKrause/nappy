"""Shows the father with the sideburn that grows out of his hair beside the one before, and counts what changed.

    uv run python show.py --before DIR --after DIR --none DIR --ahead DIR --out DIR

Run from the repository root. `--before` is what `father.py` of the father's folder wrote, the others what
`sideburn.py` wrote: all of him, him standing with `--no-sideburn`, and him standing with `--head-down 0`. The
reduction, the sheets and the clips are the scripts' of the two older folders, which this imports.
"""

import argparse
import math
import runpy
import sys
from pathlib import Path

from PIL import ImageChops

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
FATHER = EVIDENCE / "golden-magpie-blender-father-2026-12-14"
sys.path.insert(0, str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13"))
import compose

father_show = runpy.run_path(str(FATHER / "show.py"))  # by its path, since it has this file's name
compose.writer = father_show["writer"]
Today, check_faces, keep_frames = (father_show[name] for name in ("Today", "check_faces", "keep_frames"))
GAITS = (("stand", 1), ("walk", 8), ("run", 8))
# Where his head is in a picture, counted from the pixel of the eye that is nearer the camera: from the crown to
# the neck under the nape, and from the back of the hair to the tip of the nose.
HEAD = ((-9, 9), (-9, 6))  # columns, rows


def pictures(modelled):
    """Every picture of him: its name, its canvas and the pixel of his nearer eye."""
    for gait, count in GAITS:
        for view, (size, anchor) in modelled.report["her canvas"].items():
            for n in range(count):
                eye = modelled.report["eye"][gait][view][n]
                yield (
                    f"mother_{gait}_{view}_{n}",
                    tuple(size),
                    [math.floor(a + e) for a, e in zip(anchor, eye, strict=True)],
                )


def changed(one, other):
    """Where two pictures differ in any channel, as a mask."""
    bands = ImageChops.difference(one, other).split()
    most = bands[0]
    for band in bands[1:]:
        most = ImageChops.lighter(most, band)
    return most.point([0] + [255] * 255)


def check_changes(before, after):
    """Counts the pixels that changed, at the game's size and in the render, and stops at one outside his head.

    His collar comes up into the box of his head, so a changed pixel that is or was blue counts as outside.
    """
    for name in ("her canvas", "stroller canvas", "offsets", "eye"):
        if before.report[name] != after.report[name]:
            raise SystemExit(f"{name} is not what it was")
    for path in sorted(before.folder.glob("stroller_*.png")):
        if path.read_bytes() != (after.folder / path.name).read_bytes():
            raise SystemExit(f"{path.name} is not what it was")
    found, most, outside = [], [0, 0, 0, 0], 0
    for times in (1, compose.SCALE):
        count = whole = edge = 0
        for name, size, (x, y) in pictures(after):
            old, new = (each.picture(name, size, times) for each in (before, after))
            mask = changed(old, new)
            count += mask.histogram()[255]
            edge += changed(old.getchannel("A"), new.getchannel("A")).histogram()[255]
            whole += size[0] * size[1] * times * times
            (left, right), (top, low) = HEAD
            box = mask.getbbox()
            if box:
                at = [box[0] / times - x, box[1] / times - y, box[2] / times - x, box[3] / times - y]
                most = [min(most[0], at[0]), min(most[1], at[1]), max(most[2], at[2]), max(most[3], at[3])]
            mask.paste(0, tuple(v * times for v in (x + left, y + top, x + right, y + low)))
            outside += mask.histogram()[255]
            outside += sum(
                1
                for was, now, at in zip(*(i.get_flattened_data() for i in (old, new, changed(old, new))), strict=True)
                if at and any(p[3] and p[2] > p[0] for p in (was, now))
            )
        found.append(f"{count} of {whole} pixels at {times} times the game's size ({edge} of them in his outline)")
    print("changed: " + "; ".join(found))
    print(
        f"the changes, from the eye's pixel: columns {most[0]:g} to {most[2]:g}, rows {most[1]:g} to {most[3]:g}; {outside} outside his head"
    )
    if outside:
        raise SystemExit("something changed outside his head")


def pieces(mask, width):
    """The sizes of the connected pieces of a mask, the largest first."""
    left, found = {i for i, v in enumerate(mask) if v}, []
    while left:
        heap, size = [left.pop()], 1
        while heap:
            at = heap.pop()
            for near in (at - 1, at + 1, at - width, at + width):
                if near in left:
                    left.remove(near)
                    heap.append(near)
                    size += 1
        found.append(size)
    return sorted(found, reverse=True)


def is_hair(pixel):
    """Whether a pixel of the render is a brown of his hair or its line: his skin is lighter, and his eyes are no brown."""
    red, green, blue, alpha = pixel
    return alpha and red < 120 and red - blue > 14 and green < 0.75 * red


def check_hair(pair, words):
    """Counts the pictures in which hair lies apart from the rest of it, in the render, where a smudge is a shape."""
    apart, worst = 0, 0
    for name, size, (x, y) in pictures(pair):
        times = 8
        whole = pair.picture(name, size, times)
        (left, right), (top, _low) = HEAD
        head = whole.crop(tuple(v * times for v in (x + left, y + top, x + right, y + 2)))
        loose = [size for size in pieces([is_hair(p) for p in head.get_flattened_data()], head.width)[1:] if size > 8]
        apart += bool(loose)
        worst = max(worst, sum(loose))
    print(
        f"{words}: hair apart from the rest of it in {apart} of 136 pictures, at most {worst / 64:.1f} of the game's pixels of it"
    )
    return apart


def sheets(out, today, before, after, none, ahead):
    game, render, stand = compose.in_the_game, compose.enlarged, compose.STAND
    heads = {d: ((19, 18), (9 if d in ("south", "north") else 7 if "east" in d else 12, 48)) for d in stand}
    note = "Every row is the game's own pictures, 10 times as large."
    rows = (("Today", today, game), ("Before", before, game), ("After", after, game))
    compose.stacked(out / "heads.png", "His head in the eight directions", note, rows, heads, 10)
    close = {
        d: ((18, 17), (heads[d][1][0] - (d == "south"), 47))
        for d in ("east", "south-east", "south", "south-west", "west", "north-east")
    }
    note = "The model's renders, 16 times the game's size and finer than anything the game draws."
    compose.stacked(
        out / "heads-render.png",
        "His head, closer than the game shows it",
        note,
        (("Before", before, render), ("After", after, render)),
        close,
        16,
    )
    sides = {d: close[d] for d in ("east", "south-east", "north-east", "west")}
    rows = (("A, no sideburn", none, game), ("B, a sideburn", after, game))
    note = "The game's own pictures, 16 times as large, and below them at the size on screen. B is in the pictures."
    compose.stacked(
        out / "choice.png", "With a sideburn or without", note, rows, sides, 16, (("A", none), ("B", after))
    )
    compose.standing_sheet(out / "standing.png", today, after)
    bowed = {d: ((size[0], 66), at) for d, (size, at) in stand.items()}
    rows = (("Bowed", after, game), ("Ahead", ahead, game))
    note = "Not asked for. The game's own pictures, 5 times as large, and below them at the size on screen."
    compose.stacked(
        out / "looking-ahead.png",
        "His head bowed to the baby, and the same man looking straight ahead",
        note,
        rows,
        bowed,
        5,
        (("Bowed", after), ("Ahead", ahead)),
    )


def clips(out, today, after):
    """The clips of `compose.clips()` that are enlarged; the ones at the size on screen are left out to keep the folder small."""
    for gait, words in (("walk", "Walking at 92 pixels a second"), ("run", "Running at 168 pixels a second")):
        for half, directions in (
            ("straight", ("east", "west", "south", "north")),
            ("diagonal", ("south-east", "south-west", "north-east", "north-west")),
        ):
            rows = [[(pair, d) for d in directions] for pair in (today, after)]
            compose.following(out / f"{gait}-{half}.webp", rows, gait, 2, f"{words}, enlarged twice")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("before", "what father.py wrote"),
        ("after", "what sideburn.py wrote"),
        ("none", "with --no-sideburn"),
        ("ahead", "with --head-down 0"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    today = Today()
    before, after, none, ahead = (
        compose.Modelled(getattr(options, name)) for name in ("before", "after", "none", "ahead")
    )
    sheets(options.out, today, before, after, none, ahead)
    keep_frames(options.out / "frames-father.png", after)
    check_changes(before, after)
    check_faces(after)
    check_hair(before, "before")
    if check_hair(after, "after"):
        raise SystemExit("some of his hair lies apart from the rest")
    if not options.stills:
        clips(options.out, today, after)


if __name__ == "__main__":
    main()
