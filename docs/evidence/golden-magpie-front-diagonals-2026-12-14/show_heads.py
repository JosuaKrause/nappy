"""Shows the parents with their new heads beside today's and the models before, and counts what changed.

    uv run python show_heads.py --her DIR --her-before DIR --him DIR --him-before DIR --free DIR --red DIR --out DIR

Run from the repository root. `--her` and `--him` hold what `bob.py` and `jaw.py` of this folder wrote, `--her-before`
what `mother.py` wrote and `--him-before` what `sideburn.py` wrote. `--free` and `--red` are the two heads of hers that
were not picked, standing (`bob.py --gait stand` with `--set CHEEK=0` and with `--set MOUTH=2`). The reduction to the
game's size, the sheets and the clips are `compose.py`'s, of the mother's folder.
"""

import argparse
import math
import runpy
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13"))
import compose

father_show = runpy.run_path(str(EVIDENCE / "golden-magpie-blender-father-2026-12-14" / "show.py"))
FRONT = ("south-east", "south", "south-west")
DIAGONALS = {"south-east": "front_diagonal", "south-west": "front_diagonal_west"}
OWN = "Every row is the game's own pictures"
# Round the pixel of the nearer eye: columns and rows of the hair over the eyes, which no collar ever passes before.
HAIR = (-11, -9, 11, -1)
# The boxes of the eyes and the nose, going east and going west, as the older checks of the two have them.
FACES = {
    "mother": (((-1, -1, 4, 2),), ((-3, -1, 2, 2),)),
    "father": (((-1, -1, 5, 1), (0, 1, 3, 2)), ((-4, -1, 2, 1), (-2, 1, 1, 2))),
}
HEAD = (-13, -9, 13, 8)  # and of the whole head, with the hair over the collar


def heads(across, high):
    """The piece of ground round a head in each direction, for `compose.stacked()`."""
    return {d: ((across, high), (across // 2 - (1 if "east" in d else -1 if "west" in d else 0) * 3, 48)) for d in compose.STAND}


def rows_of(today, before, after, drawn=compose.in_the_game):
    return (("Today", today, drawn), ("Before", before, drawn), ("After", after, drawn))


def pictures(pair):
    """Every picture of a parent: its name, its view, its canvas and the pixel of the eye nearer the camera."""
    for gait, views in pair.report["eye"].items():
        for view, eyes in views.items():
            size, anchor = pair.report["her canvas"][view]
            for n, eye in enumerate(eyes):
                yield f"mother_{gait}_{view}_{n}", view, tuple(size), [math.floor(a + e) for a, e in zip(anchor, eye, strict=True)]


def greatest(one, other):
    """The greatest difference of any channel, as a picture."""
    most, *rest = ImageChops.difference(one, other).split()
    for band in rest:
        most = ImageChops.lighter(most, band)
    return most


def boxed(box, eye):
    return tuple(v + eye[i % 2] for i, v in enumerate(box))


def check_stroller(before, after):
    """Stops unless the stroller is the same to the last byte."""
    for file in sorted(before.folder.glob("stroller_*.png")):
        if file.read_bytes() != (after.folder / file.name).read_bytes():
            raise SystemExit(f"{file.name} is not what it was")
    for name in ("her canvas", "stroller canvas", "offsets", "eye"):
        if before.report[name] != after.report[name]:
            raise SystemExit(f"{name} is not what it was")


def check_changes(words, before, after):
    """Counts the pixels that changed, and stops where one outside the head differs by more than 4 of 255.

    A few far from it do by 1 or 2: the renderer's rays fall a little otherwise at an edge when a shape is added.
    """
    count = whole = outside = most = 0
    for name, _view, size, eye in pictures(after):
        found = greatest(before.picture(name, size), after.picture(name, size))
        count += sum(found.histogram()[5:])
        whole += size[0] * size[1]
        found.paste(0, boxed(HEAD, eye))
        outside += size[0] * size[1] - found.histogram()[0]
        most = max(most, found.getextrema()[1])
    print(f"{words}: {count} of {whole} pixels changed; outside the head {outside} differ, by at most {most} of 255")
    if most > 4:
        raise SystemExit("something changed outside the head")


def check_head(words, pair, face):
    """Stops where the hair over the eyes, out to its edge, or the eyes and the nose change over the 17 pictures of a view.

    `face` has the boxes of eyes and nose from the nearer eye, going east and going west: beside them the collar
    passes before the face. Where one of them touches the moving coat a pixel may differ by up to 8 of 255.
    """
    for part, limit in (("hair", 4), ("eyes and nose", 8)):
        first, most = {}, 0
        for name, view, size, eye in pictures(pair):
            picture = pair.picture(name, size).convert("RGBa")
            for n, box in enumerate([HAIR] if part == "hair" else face[view.endswith("_west")]):
                piece = picture.crop(boxed(box, eye))
                most = max(most, greatest(piece, first.setdefault((view, n), piece)).getextrema()[1])
        print(f"{words}: {part}, over the 17 pictures of a view: no pixel differs by more than {most} of 255")
        if most > limit:
            raise SystemExit(f"the {part} change from picture to picture")


def heights(words, pair):
    """How many pixels high a parent stands in each view, of the pixels that are at least half covered."""
    found = {}
    for view, (size, _at) in pair.report["her canvas"].items():
        box = pair.picture(f"mother_stand_{view}_0", tuple(size)).getchannel("A").point([0] * 128 + [255] * 128).getbbox()
        found[view] = box[3] - box[1]
    print(f"{words}: high, standing: {found}")
    if set(found.values()) != {45}:
        raise SystemExit("not 45 pixels high")


def is_face(pixel):
    """Whether a pixel is skin of the face or a mark on it: lighter than the neck in the jaw's shade, and no coat."""
    red, green, blue, alpha = pixel
    return alpha > 128 and red > 185 and green > 115 and red - blue < 160


def widths(words, pair):
    """How many pixels of face each row has in the two front diagonals, from the eyes down, the least and the most of 17."""
    for direction, drawn in DIAGONALS.items():
        found = [[], [], [], []]
        for name, view, size, (x, y) in pictures(pair):
            if view == drawn:
                picture = pair.picture(name, size)
                for down, row in enumerate(found):
                    cells = [picture.getpixel((column, y + down)) for column in range(x - 7, x + 8)]
                    dark = 2 if down == 0 else 0  # the two eyes are face too
                    row.append(sum(map(is_face, cells)) + dark)
        print(f"{words}, {direction}: pixels of face a row, from the eyes down: " + ", ".join(f"{min(r)} to {max(r)}" for r in found))


def street(pair, ways, evidence):
    """The street of `compose.street_still()` at the size on screen, with one pair only, where the two of today's stand."""

    class Passing:
        def __init__(self, shown):
            self.shown = dict(zip(("east", "south-east"), shown, strict=True))

        def draw(self, scene, at, direction, gait, gone):
            pair.draw(scene, at, self.shown[direction], gait, gone)

    pages, keep = [], compose.keep
    compose.keep = lambda page, _path: pages.append(page)
    try:
        compose.street_still(None, Passing(ways[:2]), Passing(ways[2:]), evidence)
    finally:
        compose.keep = keep
    wide, high = 300 * compose.ZOOM, 7 * compose.TILE * compose.ZOOM
    below = pages[0].height - 24 - high
    return pages[0].crop((24, below, 24 + wide, below + high))


def streets(path, pairs, evidence):
    """The same street once with each pair."""
    scenes = [street(pair, ("east", "south-east", "south", "south-west"), evidence) for pair in pairs]
    wide, high = scenes[0].size
    page = Image.new("RGB", (48 + len(pairs) * (wide + 12) - 12, 72 + high + 24), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(22)(pen, (24, 8), "One street at the size on screen")
    for n, (pair, scene) in enumerate(zip(pairs, scenes, strict=True)):
        compose.writer(16)(pen, (24 + n * (wide + 12), 46), pair.name)
        page.paste(scene, (24 + n * (wide + 12), 72))
    compose.keep(page, path)


def sheets(out, who, whose, trio, evidence):
    """The stills of one parent."""
    _today, before, after = trio
    on_screen = [(pair.name, pair) for pair in trio]
    close = heads(22, 20)
    compose.stacked(out / f"{who}-front.png", f"{whose} head in the front diagonals and going south", f"{OWN}, 10 times as large.", rows_of(*trio), {d: close[d] for d in FRONT}, 10)
    compose.stacked(out / f"{who}-heads.png", f"{whose} head in the eight directions", f"{OWN}, 10 times as large.", rows_of(*trio), close, 10)
    note = "The models' renders, 12 times the game's size and finer than anything the game draws."
    render = (("Before, render", before, compose.enlarged), ("After, render", after, compose.enlarged))
    compose.stacked(out / f"{who}-render.png", f"{whose} head, closer than the game shows it", note, render, close, 12)
    note = f"{OWN}, 4 times as large, and below them at the size on screen."
    compose.stacked(out / f"{who}-standing.png", f"{whose} whole figure with the stroller", note, rows_of(*trio), compose.STAND, 4, on_screen)
    streets(out / f"{who}-street.png", trio, evidence)


def choices(path, free, picked, red):
    """The two heads of hers that were not picked beside the one that was."""
    rows = [(name, pair, compose.in_the_game) for name, pair in (("A", free), ("B", picked), ("C", red))]
    note = "The game's own pictures, 10 times as large and at the size on screen. A: hair off the cheeks. B: hair before them. C: B with a red mouth."
    close = heads(22, 20)
    compose.stacked(
        path,
        "Three ways to make her face narrow to the chin; B is the one in the other pictures",
        note,
        rows,
        {d: close[d] for d in (*FRONT, "east", "west")},
        10,
        [(name, pair) for name, pair, _drawn in rows],
    )


def clips(out, who, trio):
    for gait, words in (("walk", "Walking at 92 pixels a second"), ("run", "Running at 168 pixels a second")):
        lanes = [[(pair, direction) for pair in trio] for direction in DIAGONALS]
        compose.following(out / f"{who}-{gait}-diagonals.webp", lanes, gait, 2, f"{words}, enlarged twice")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("her", "her-before", "him", "him-before", "free", "red"):
        parser.add_argument(f"--{name}", type=Path, required=True, help="a folder of renders, as said above")
    parser.add_argument("--evidence", type=Path, default=EVIDENCE, help="where the folder of the modelled car is")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    parents = {
        "mother": ("Her", compose.Today(), options.her_before, options.her),
        "father": ("His", father_show["Today"](), options.him_before, options.him),
    }
    for who, (whose, today, *folders) in parents.items():
        before, after = (compose.Modelled(folder, name) for folder, name in zip(folders, ("Before", "After"), strict=True))
        trio = (today, before, after)
        check_stroller(before, after)
        check_changes(who, before, after)
        check_head(who, after, FACES[who])
        heights(who, after)
        widths(f"{who}, before", before)
        widths(f"{who}, after", after)
        sheets(out, who, whose, trio, options.evidence)
        father_show["keep_frames"](out / f"frames-{who}.png", after)
        if who == "mother":
            choices(out / "mother-choices.png", compose.Modelled(options.free), after, compose.Modelled(options.red))
        if not options.stills:
            clips(out, who, trio)


if __name__ == "__main__":
    main()
