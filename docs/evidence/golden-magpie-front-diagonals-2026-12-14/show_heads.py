"""Shows the parents with the heads made after the large drawings, beside today's and the heads before, and checks them.

    uv run python show_heads.py --renders DIR --out DIR

Run from the repository root. In the renders' folder `her` is what `her.py` wrote and `him` what `his.py` wrote;
`her-bob` is `her.py`'s with `--set TAIL=0` and `her-swing` with `--set SWING=1`; `her-17`, `her-22`, `him-17` and
`him-22` are the first two again, standing with `--head-down 17` and `22`; `her-before` is from `bob.py` and
`him-before` from `jaw.py`. The folder `last` beside this script has the few pictures of the state in between that are
shown. The reduction to the game's size, the sheets and the clips are `compose.py`'s, of the mother's folder.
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
# How far aside of the nearer eye, in pixels, the eyes lie that a view shows.
EYES = {"side": (0,), "front_diagonal": (0, 2), "front": (0, 3), "front_diagonal_west": (-2, 0), "side_west": (0,)}
# The large drawings the game's pictures were made from: the file, how many rows it has, and the row that is shown.
DRAWN = {"mother": (EVIDENCE / "comic-rig-2026-09-12" / "mother-atlas-generated.png", 4, 0), "father": (EVIDENCE / "male-player-2026-09-19" / "raw" / "pushing.png", 3, 1)}
COLUMNS = ("south", "north", "east", "south-east", "north-east")
# Where the middle between her shoulders is in the two side views, in pixels from the spot she stands on, and how high.
SHOULDERS = {"east": -0.43, "west": 0.43}
HAIR = (-11, -9, 11, -1)  # the hair over the eyes, round the pixel of the nearer eye, where no collar ever passes
FACE = {"east": (-1, -2, 4, 1), "west": (-3, -2, 2, 1)}  # the brows and the eyes: lower down the collar moves before the face


class Last(compose.Modelled):
    """The state in between: its own pictures of the person where there are any, and everything else from now."""

    def __init__(self, now, whose, name):
        super().__init__(now.folder, name)
        self.kept = {f"mother_stand_{file.stem.partition('_')[2]}_0": file for file in (Path(__file__).parent / "last").glob(f"{whose}_*.png")}

    def picture(self, name, size, times=1):
        if name not in self.kept:
            return super().picture(name, size, times)
        with Image.open(self.kept[name]) as opened:
            return opened.convert("RGBa").resize((size[0] * times, size[1] * times), compose.MEAN).convert("RGBA")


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
                yield (f"mother_{gait}_{view}_{n}", view, tuple(size), [math.floor(a + e) for a, e in zip(anchor, eye, strict=True)])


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
        first, most, count = {}, 0, 0
        for name, view, size, eye in pictures(pair):
            box = HAIR if part == "hair" else FACE["west" if view.endswith("_west") else "east"]
            piece = pair.picture(name, size).convert("RGBa").crop(boxed(box, eye))
            most = max(most, greatest(piece, first.setdefault(view, piece)).getextrema()[1])
            count += 1
        print(f"{words}: {part}, over the {count // len(first)} pictures of a view: no pixel differs by more than {most} of 255")
        if most > limit:
            raise SystemExit(f"the {part} changes from picture to picture")


def check_skin(words, pair):
    """Stops unless every eye that a view shows is dark, with light skin on its outer sides, in all 17 pictures."""
    darkest, palest = {}, 0
    for name, view, size, eye in pictures(pair):
        if view in EYES:
            picture = pair.picture(name, size).convert("L")
            eyes, row = EYES[view], eye[1]
            palest = max(palest, *(picture.getpixel((eye[0] + aside, row)) for aside in eyes))
            beside = min(picture.getpixel((eye[0] + aside, row)) for aside in (min(eyes) - 1, max(eyes) + 1))
            darkest[view] = min(beside, darkest.get(view, 255))
    print(f"{words}: the eyes are at most {palest} of 255 bright, and the pixels beside them at least {darkest}")
    if palest > 75 or min(darkest.values()) < 120:
        raise SystemExit("an eye does not show")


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


def sheets(out, who, whose, today, now, evidence):
    """The stills of one parent beside today's."""
    both = (today, now)
    beside_the_drawing(out / f"{who}-drawing.png", who, f"{whose} head beside the large drawing", now)
    compose.stacked(out / f"{who}-heads.png", f"{whose} head in the eight directions", f"{OWN}, 10 times as large.", rows_of(both), heads(24, 22), 10)
    note = f"{OWN}, 4 times as large, and below them at the size on screen."
    compose.stacked(out / f"{who}-standing.png", f"{whose} whole figure with the stroller", note, rows_of(both), compose.STAND, 4, [(p.name, p) for p in both])
    streets(out / f"{who}-street.png", both, evidence)


def side(path, last, now):
    """Her head from the side, before and now, with a line straight up through the middle of her shoulders."""
    size, at, times = (30, 34), (14, 50), 12
    wide, high = size[0] * times, size[1] * times
    page = Image.new("RGB", (48 + 4 * (wide + 10) - 10, 84 + 2 * (high + 30)), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(26)(pen, (24, 10), "Her head over her shoulders, from the side")
    compose.writer(16)(pen, (24, 46), "The line goes straight up through the middle of her shoulders. 12 times the game's size: what the game would draw, and the model under it.")
    for n, (direction, pair) in enumerate([(d, p) for d in SHOULDERS for p in (last, now)]):
        spot = (at[0] if direction == "east" else size[0] - at[0], at[1])
        for row, drawn in enumerate((compose.in_the_game, compose.enlarged)):
            shown = drawn(pair, direction, size, spot, times if row else times // compose.ZOOM * compose.ZOOM).convert("RGB")
            x = round((spot[0] + SHOULDERS[direction]) * times)
            ImageDraw.Draw(shown).line((x, 0, x, high), fill="#1b6f8f", width=2)
            corner = (24 + n * (wide + 10), 104 + row * (high + 30))
            compose.writer(16)(pen, (corner[0], corner[1] - 20), f"{pair.name}, {compose.SHORT[direction]}")
            page.paste(shown, corner)
    compose.keep(page, path)


def chins(path, who, whose, three):
    """The two front diagonals beside the drawing: first, before and now, large and at the size on screen."""
    size, times = (19, 17), 14
    wide, high = size[0] * times, size[1] * times
    ways, whole = ("south-east", "south-west"), compose.STAND["south-east"][0]
    small = [v * compose.ZOOM for v in whole]
    page = Image.new("RGB", (48 + 4 * (wide + 10) - 10, 84 + 3 * (high + 30) + small[1] + 30), compose.PAPER)
    pen = ImageDraw.Draw(page)
    compose.writer(26)(pen, (24, 10), f"{whose} chin in the front diagonals")
    compose.writer(16)(pen, (24, 46), "The drawing and the model; what the game would draw, as large; and at the size on screen.")

    def put(words, piece, column, y):
        x = 24 + column * (wide + 10)
        compose.writer(16)(pen, (x, y - 20), words)
        page.paste(compose.GROUND, (x, y, x + piece.width, y + piece.height))
        page.paste(piece, (x, y), piece)

    put("Drawing, SE", head_of(*drawing(who, COLUMNS.index("south-east")), size, times), 0, 104)
    for n, pair in enumerate(three, 1):
        for row, (direction, large) in enumerate(((ways[0], True), (ways[0], False), (ways[1], False))):
            view = pair.view_of(direction)
            canvas = tuple(pair.report["her canvas"][view][0])
            figure = pair.picture(f"mother_stand_{view}_0", canvas, 16 if large else 1)
            if not large:
                figure = figure.resize((canvas[0] * 16, canvas[1] * 16), compose.HARD)
            figure = figure.crop((0, figure.getchannel("A").point(lambda v: 255 * (v > 127)).getbbox()[1], figure.width, figure.height))
            put(f"{pair.name}, {compose.SHORT[direction]}", head_of(figure, 16, size, times), n, 104 + row * (high + 30))
        scene = compose.paving(whole).copy()
        pair.draw(scene, compose.STAND[ways[0]][1], ways[0], "walk", None)
        put(f"{pair.name}, on screen", scene.convert("RGBA"), n, 104 + 3 * (high + 30))
    compose.keep(page, path)


def nods(path, three):
    """Three sizes of nod: the head large, and under it the whole figure with the stroller at the size on screen."""
    ways = ("east", "south-east", "south")
    rows = [(name, pair, compose.in_the_game) for name, pair in three]
    pages, keep = [], compose.keep
    compose.keep = lambda page, _path: pages.append(page)
    try:
        large, whole = heads(22, 20), {way: compose.STAND[way] for way in ways}
        compose.stacked(path, "How far the head is turned down", "A: 12 degrees, as in the other pictures. B: 17. C: 22.", rows, {way: large[way] for way in ways}, 10)
        compose.stacked(path, "The same three", "With the stroller, at the size on screen.", rows, whole, compose.ZOOM)
    finally:
        compose.keep = keep
    page = Image.new("RGB", (pages[0].width + pages[1].width, max(one.height for one in pages)), compose.PAPER)
    page.paste(pages[0], (0, 0))
    page.paste(pages[1], (pages[0].width, 0))
    compose.keep(page, path)


def clips(out, who, pair):
    for gait, words in (("walk", "Walking at 92 pixels a second"), ("run", "Running at 168 pixels a second")):
        lanes = [[(pair, "east"), (pair, "south-east")], [(pair, "south"), (pair, "south-west")]]
        compose.following(out / f"{who}-{gait}.webp", lanes, gait, 2, f"{words}, enlarged twice")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder with the ten folders of renders")
    parser.add_argument("--evidence", type=Path, default=EVIDENCE, help="where the folder of the modelled car is")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)

    def rendered(folder, name):
        return compose.Modelled(options.renders / folder, name)

    for who, whose, name, today in (("mother", "Her", "her", compose.Today()), ("father", "His", "him", father_show["Today"]())):
        first, now = rendered(f"{name}-before", "First"), rendered(name, "Now")
        last = Last(now, name, "Before")
        check_the_rest(who, first, now)
        check_head(who, now)
        check_skin(who, now)
        heights(who, now)
        sheets(out, who, whose, today, now, options.evidence)
        chins(out / f"{who}-chin.png", who, whose, (first, last, now))
        nods(out / f"{who}-nod.png", (("A", now), ("B", rendered(f"{name}-17", "B")), ("C", rendered(f"{name}-22", "C"))))
        father_show["keep_frames"](out / f"frames-{who}.png", now)
        if not options.stills:
            clips(out, who, now)
        if who == "mother":
            side(out / "mother-side.png", last, now)
            bob = rendered("her-bob", "Bob")
            check_skin("bob", bob)
            heights("bob", bob)
            now.name = "Ponytail"
            compose.stacked(out / "mother-bob.png", "The ponytail, and the bob turned down for it", f"{OWN}, 10 times as large.", rows_of((now, bob)), heads(26, 22), 10)
            if not options.stills:
                now.name = "Still"
                lanes = [[(pair, "east"), (pair, "north")] for pair in (now, rendered("her-swing", "Swinging"))]
                compose.following(out / "mother-swing.webp", lanes, "walk", 2, "Her ponytail, walking at 92 pixels a second, enlarged twice")


if __name__ == "__main__":
    main()
