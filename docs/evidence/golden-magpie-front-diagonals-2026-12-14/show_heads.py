"""Shows the parents with the heads made after the large drawings, beside today's and the heads before, and checks them.

    uv run python show_heads.py --renders DIR --out DIR

Run from the repository root. In the renders' folder `her` is what `her.py` wrote and `him` what `his.py` wrote,
`her-tail` is `her.py`'s with `--set TAIL=1`, `her-before` is from `bob.py` and `him-before` from `jaw.py`, and
`her-lower` and `him-lower` are the first two again, standing with `--head-down 17`. The reduction to the game's size,
the sheets and the clips are `compose.py`'s, of the mother's folder.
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
OWN = "Every row is at the game's own size"
# The large drawings the game's pictures were made from: the file, how many rows it has, and the row that is shown.
DRAWN = {
    "mother": (EVIDENCE / "comic-rig-2026-09-12" / "mother-atlas-generated.png", 4, 0),
    "father": (EVIDENCE / "male-player-2026-09-19" / "raw" / "pushing.png", 3, 1),
}
COLUMNS = ("south", "north", "east", "south-east", "north-east")
HAIR = (-11, -9, 11, -1)  # the hair over the eyes, round the pixel of the nearer eye, where no collar ever passes
FACE = {"east": (-1, -2, 4, 1), "west": (-3, -2, 2, 1)}  # the brows and the eyes: lower down the collar moves before the face


def heads(across, high):
    """The piece of ground round a head in each direction, for `compose.stacked()`."""
    return {d: ((across, high), (across // 2 - (1 if "east" in d else -1 if "west" in d else 0) * 3, 48)) for d in compose.STAND}


def rows_of(trio):
    return [(pair.name, pair, compose.in_the_game) for pair in trio]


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


def check_the_rest(words, before, after):
    """Stops unless the stroller is the same to the last byte and a parent the same from the shoulders down."""
    for file in sorted(before.folder.glob("stroller_*.png")):
        if file.read_bytes() != (after.folder / file.name).read_bytes():
            raise SystemExit(f"{file.name} is not what it was")
    for name in ("her canvas", "stroller canvas", "offsets"):
        if before.report[name] != after.report[name]:
            raise SystemExit(f"{name} is not what it was")
    least = math.inf
    for name, view, size, _eye in pictures(after):
        changed = greatest(before.picture(name, size), after.picture(name, size)).point([0] * 5 + [255] * 251).getbbox()
        least = min(least, after.report["her canvas"][view][1][1] - changed[3])
    print(f"{words}: the stroller is the same bytes; nothing changes under {least} pixels over the ground")
    if least < 27:
        raise SystemExit("more than the head, the neck and the collar changes")


def check_head(words, pair):
    """Stops where the hair over the eyes, or the brows and the eyes, change over the 17 pictures of a view."""
    for part, limit in (("hair", 4), ("face", 12)):
        first, most = {}, 0
        for name, view, size, eye in pictures(pair):
            box = HAIR if part == "hair" else FACE["west" if view.endswith("_west") else "east"]
            piece = pair.picture(name, size).convert("RGBa").crop(boxed(box, eye))
            most = max(most, greatest(piece, first.setdefault(view, piece)).getextrema()[1])
        print(f"{words}: {part}, over the 17 pictures of a view: no pixel differs by more than {most} of 255")
        if most > limit:
            raise SystemExit(f"the {part} changes from picture to picture")


def check_skin(words, pair):
    """Stops unless there is light skin on the outside of both eyes going south, in all 17 pictures."""
    darkest = 255
    for name, view, size, eye in pictures(pair):
        if view == "front":
            picture = pair.picture(name, size).convert("L")
            darkest = min(darkest, *(picture.getpixel((eye[0] + aside, eye[1])) for aside in (-1, 4)))
    print(f"{words}: going south the pixel outside each eye is at least {darkest} of 255 bright")
    if darkest < 120:
        raise SystemExit("an eye runs into the hair")


def heights(words, pair):
    """How many pixels high a parent stands in each view, of the pixels that are at least half covered."""
    found = {}
    for view, (size, _at) in pair.report["her canvas"].items():
        box = pair.picture(f"mother_stand_{view}_0", tuple(size)).getchannel("A").point([0] * 128 + [255] * 128).getbbox()
        found[view] = box[3] - box[1]
    print(f"{words}: high, standing: {found}")
    if set(found.values()) != {45}:
        raise SystemExit("not 45 pixels high")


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


def streets(path, pairs, evidence, ways=("east", "south-east", "south", "south-west")):
    """The same street once with each pair."""
    scenes = [street(pair, ways, evidence) for pair in pairs]
    wide, high = scenes[0].size
    page = Image.new("RGB", (48 + len(pairs) * (wide + 12) - 12, 72 + high + 24), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(22)(pen, (24, 8), "One street at the size on screen")
    for n, (pair, scene) in enumerate(zip(pairs, scenes, strict=True)):
        compose.writer(16)(pen, (24 + n * (wide + 12), 46), pair.name)
        page.paste(scene, (24 + n * (wide + 12), 72))
    compose.keep(page, path)


def drawing(who, column):
    """One figure of the large drawing, cut out, and how many of its pixels are one of the game's."""
    path, rows, row = DRAWN[who]
    with Image.open(path) as opened:
        sheet = opened.convert("RGBA")
    if who == "mother":  # hers is on white paper
        paper = sheet.convert("L").point(lambda v: 255 * (v > 225))
        ImageDraw.floodfill(paper, (0, 0), 128)
        sheet.putalpha(paper.point(lambda v: 0 if v == 128 else 255))
    wide, high = sheet.width / len(COLUMNS), sheet.height / rows
    top = int(row * high) + 12 * (row > 0)  # under the shoes of the row before
    figure = sheet.crop((int(column * wide), top, int((column + 1) * wide), int((row + 1) * high)))
    box = figure.getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()
    return figure.crop((0, box[1], figure.width, box[3])), (box[3] - box[1]) / 45.0


def head_of(figure, pixel, size, times):
    """The head of a figure whose top is its picture's, on a piece of `size` of the game's pixels."""
    crown = figure.crop((0, 0, figure.width, round(9 * pixel))).getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()
    left, wide, high = (crown[0] + crown[2]) / 2 - size[0] / 2 * pixel, size[0] * pixel, size[1] * pixel
    piece = figure.crop((round(left), round(-pixel), round(left) + round(wide), round(-pixel) + round(high)))
    return piece.resize((size[0] * times, size[1] * times), Image.Resampling.LANCZOS)


def beside_the_drawing(path, who, title, pair):
    """The large drawing's heads over the model's renders, both as high as each other and 14 times the game's size."""
    size, times = (19, 17), 14
    wide, high = size[0] * times, size[1] * times
    page = Image.new("RGB", (48 + len(COLUMNS) * (wide + 10) - 10, 84 + 2 * (high + 30)), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(26)(pen, (24, 10), title)
    compose.writer(16)(pen, (24, 46), "The whole figures are equally high. The drawing is seen level; the model as the game sees it, from above.")
    for n, direction in enumerate(COLUMNS):
        with Image.open(pair.folder / f"mother_stand_{pair.view_of(direction)}_0@16x.png") as opened:
            render = opened.convert("RGBA")
        render = render.crop((0, render.getchannel("A").getbbox()[1], render.width, render.height))
        for row, (words, piece) in enumerate((("Drawing", head_of(*drawing(who, n), size, times)), ("Model", head_of(render, 16, size, times)))):
            at = (24 + n * (wide + 10), 84 + row * (high + 30) + 20)
            compose.writer(16)(pen, (at[0], at[1] - 20), f"{words}, {compose.SHORT[direction]}")
            page.paste(compose.GROUND, (*at, at[0] + wide, at[1] + high))
            page.paste(piece, at, piece)
    compose.keep(page, path)


def sheets(out, who, whose, trio, lower, evidence):
    """The stills of one parent."""
    after, close = trio[-1], heads(22, 20)
    beside_the_drawing(out / f"{who}-drawing.png", who, f"{whose} head beside the large drawing", after)
    compose.stacked(out / f"{who}-heads.png", f"{whose} head in the eight directions", f"{OWN}, 10 times as large.", rows_of(trio), close, 10)
    note = f"{OWN}, 4 times as large, and below them at the size on screen."
    compose.stacked(out / f"{who}-standing.png", f"{whose} whole figure with the stroller", note, rows_of(trio), compose.STAND, 4, [(p.name, p) for p in trio])
    streets(out / f"{who}-street.png", trio, evidence)
    two = [(name, pair, compose.in_the_game) for name, pair in (("A", after), ("B", lower))]
    note = "At the game's own size, 10 times as large and at the size on screen. A: 12 degrees down, as in the other pictures. B: 17."
    compose.stacked(out / f"{who}-nod.png", "How far the head is turned down to the baby", note, two, close, 10, [(name, pair) for name, pair, _drawn in two])


def clips(out, who, pair):
    for gait, words in (("walk", "Walking at 92 pixels a second"), ("run", "Running at 168 pixels a second")):
        lanes = [[(pair, "east"), (pair, "south-east")], [(pair, "south"), (pair, "south-west")]]
        compose.following(out / f"{who}-{gait}.webp", lanes, gait, 2, f"{words}, enlarged twice")


def ponytail(out, today, bob, tail, evidence, stills):
    """Her with the ponytail beside the bob, where everything but the hair is the same."""
    trio = (today, bob, tail)
    compose.stacked(out / "ponytail-heads.png", "The bob beside a ponytail", f"{OWN}, 10 times as large.", rows_of(trio), heads(26, 22), 10)
    note = f"{OWN}, 4 times as large, and below them at the size on screen."
    compose.stacked(out / "ponytail-standing.png", "The bob beside a ponytail, with the stroller", note, rows_of(trio), compose.STAND, 4, [(p.name, p) for p in trio])
    streets(out / "ponytail-street.png", trio, evidence, ("east", "north-east", "north", "north-west"))
    father_show["keep_frames"](out / "frames-ponytail.png", tail)
    if not stills:
        for gait, words in (("walk", "Walking at 92 pixels a second"), ("run", "Running at 168 pixels a second")):
            lanes = [[(pair, "east"), (pair, "north")] for pair in (bob, tail)]
            compose.following(out / f"ponytail-{gait}.webp", lanes, gait, 2, f"{words}, enlarged twice")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder with the seven folders of renders")
    parser.add_argument("--evidence", type=Path, default=EVIDENCE, help="where the folder of the modelled car is")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    for who, whose, name, today in (("mother", "Her", "her", compose.Today()), ("father", "His", "him", father_show["Today"]())):
        before = compose.Modelled(options.renders / f"{name}-before", "Before")
        after = compose.Modelled(options.renders / name, "Now")
        check_the_rest(who, before, after)
        check_head(who, after)
        check_skin(who, after)
        heights(who, after)
        sheets(out, who, whose, (today, before, after), compose.Modelled(options.renders / f"{name}-lower"), options.evidence)
        father_show["keep_frames"](out / f"frames-{who}.png", after)
        if not options.stills:
            clips(out, who, after)
        if who == "mother":
            bob = compose.Modelled(options.renders / name, "Bob")
            tail = compose.Modelled(options.renders / "her-tail", "Ponytail")
            check_the_rest("ponytail", bob, tail)
            check_head("ponytail", tail)
            check_skin("ponytail", tail)
            heights("ponytail", tail)
            ponytail(out, today, bob, tail, options.evidence, options.stills)


if __name__ == "__main__":
    main()
