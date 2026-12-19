"""Shows the modelled bench and who sits on it: beside today's, and on a park path with the mother on it.

    uv run python sheets.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `bench.py` wrote, `--today` the game's own bench and sitter as
`tools/svg-preview.sh --scale 1` writes them. Everything is put together at two pixels for each pixel of a picture, the
size on screen, and enlarged from there in hard pixels. The mother, the stroller and the pedestrians are the game's own
pictures, stood as `PushingFigure` and `WalkerFigure` stand them; the trees are the plan's (sandy-penguin).

It prints what the pictures were measured at and the room a path is left with, worked out from `report.json`.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ART = Path("art/illustrated")
PLAN = Path("docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/parts")
ZOOM, LARGE, HARD = 2, 3, Image.Resampling.NEAREST
SHADE = 56  # `Palette.SHADOW`, of 255
INK, PAPER, GRASS = "#1c1a1e", "#f2efe9", (114, 128, 79, 255)
COATS = ("6b7a8c", "7d6a5b", "6e5f6b", "4f5b52", "94806a")  # some of `Palette.COATS`
POSES = ("rests", "leans", "crosses")
WAYS = ("south", "east", "west")
SAID = {"south": "From the front", "east": "From the side, facing right", "west": "From the side, facing left"}
# How far the middle of a bench beside the path stands from the path's edge, so that the shoes of who rests there end
# at it.
BACK = 15.5
NEEDS, LANE = 28.0, 40.0  # what the mother needs to pass, and the path of the park drawn by `corner.py`


def opened(path):
    return Image.open(path).convert("RGBA")


def tinted(picture, code):
    """The picture multiplied by a coat color, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


class Scene:
    """What stands on a piece of ground: every shadow first, then each thing, the furthest first."""

    def __init__(self, ground, renders, today):
        self.made = ground.resize((ground.width * ZOOM, ground.height * ZOOM), HARD)
        self.renders, self.today, self.things = renders, today, []
        self.report = json.loads((renders / "report.json").read_text())

    def lay(self, picture, at, anchor):
        large = picture.resize((picture.width * ZOOM, picture.height * ZOOM), HARD)
        corner = [round((at[i] - anchor[i]) * ZOOM) for i in (0, 1)]
        whole = Image.new("RGBA", self.made.size)
        whole.paste(large, corner)
        self.made.alpha_composite(whole)

    def shade(self, picture, at, anchor):
        dark = Image.new("RGBA", picture.size, (0, 0, 0, 255))
        dark.putalpha(picture.getchannel("A").point([round(v * SHADE / 255) for v in range(256)]))
        self.lay(dark, at, anchor)

    def oval(self, at, half):
        fine, (x, y) = 8, half
        size = (round(x) * 2 + 4, round(y) * 2 + 4)
        mask = Image.new("L", (size[0] * fine, size[1] * fine))
        middle = [v * fine / 2 for v in size]
        box = (middle[0] - x * fine, middle[1] - y * fine, middle[0] + x * fine, middle[1] + y * fine)
        ImageDraw.Draw(mask).ellipse(box, 255)
        cast = Image.new("RGBA", size)
        cast.putalpha(mask.resize(size, Image.Resampling.BOX))
        self.shade(cast, at, (size[0] / 2, size[1] / 2))

    def stands(self, at, pictures, foot=None):
        """`pictures` are laid one over the other, each with its anchor; `foot` is the row that says what is nearer."""
        self.things.append((at[1] if foot is None else foot, at, pictures))

    def bench(self, at, way, pose=None, coat=COATS[0]):
        _size, anchor = self.report["canvas"][way]
        _size, shadow = self.report["shadow canvas"][way]
        name = f"sitter_{way}_{pose}" if pose else f"bench_{way}"
        self.shade(opened(self.renders / f"{name}_shadow.png"), at, shadow)
        made = opened(self.renders / f"bench_{way}.png")
        if pose:
            made.alpha_composite(tinted(opened(self.renders / f"{name}_body.png"), coat))
            made.alpha_composite(opened(self.renders / f"{name}_trim.png"))
        self.stands(at, [(made, anchor)])

    def todays(self, at, taken, coat=COATS[0]):
        """The game's bench of today, its ovals and the person on it (`ParkFigure`)."""
        for x in (-12.0, 12.0):
            self.oval((at[0] + x, at[1]), (3.0, 1.2))
        made = opened(self.today / "park_bench@1x.png")
        if taken:
            made.alpha_composite(tinted(opened(self.today / "park_sitter_body@1x.png"), coat))
            made.alpha_composite(opened(self.today / "park_sitter_trim@1x.png"))
        self.stands(at, [(made, (made.width / 2, made.height))])

    def walker(self, at, way, view, name, coat, mirrored=False):
        self.shade(opened(ART / f"long-shadows/walker_{way}_{name}.png"), at, (26, 7))
        made = tinted(opened(ART / f"crowd-walkers/walker_{view}_body_{name}.png"), coat)
        made.alpha_composite(opened(ART / f"crowd-walkers/walker_{view}_trim_{name}.png"))
        if mirrored:
            made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        self.stands(at, [(made, (made.width / 2, made.height - 7))])

    def mother(self, at):
        """Her pushing the stroller up the path."""
        ahead = (at[0], at[1] - 13.0)
        self.oval(at, (9.0, 3.6))
        self.oval(ahead, (12.0, 4.8))
        stroller, her = opened(ART / "stroller/north.png"), opened(ART / "mother/walk_north_1.png")
        self.stands(ahead, [(stroller, (stroller.width / 2, stroller.height - 7))])
        self.stands(at, [(her, (her.width / 2, her.height - 6))])

    def tree(self, at, name="tree"):
        parts = json.loads((PLAN / "parts.json").read_text())
        self.shade(opened(PLAN / f"{name}_shadow.png"), at, parts[f"{name}_shadow"]["anchor"])
        self.stands(at, [(opened(PLAN / f"{name}.png"), parts[name]["anchor"])])

    def drawn(self):
        for _foot, at, pictures in sorted(self.things, key=lambda one: one[0]):
            for picture, anchor in pictures:
                self.lay(picture, at, anchor)
        return self.made


def grown(picture, times=LARGE):
    return picture.resize((picture.width * times, picture.height * times), HARD)


def small(picture):
    return picture.convert("RGB").quantize(256, dither=Image.Dither.NONE)


def rows(strip, labels, cells):
    """The strip at the size on screen over the same three times as large, a word over each cell of the large one."""
    large, gap, head = grown(strip), 14, 30
    page = Image.new("RGB", (large.width, strip.height + gap + head + large.height), PAPER)
    page.paste(strip.convert("RGB"), ((page.width - strip.width) // 2, 0))
    page.paste(large.convert("RGB"), (0, page.height - large.height))
    pen, font = ImageDraw.Draw(page), ImageFont.load_default(20)
    for label, middle in zip(labels, cells, strict=True):
        pen.text((middle * ZOOM * LARGE, strip.height + gap + head / 2), label, fill=INK, font=font, anchor="mm")
    return small(page)


def grass(size, renders):
    """The scene's grass, from its left side, laid as often as it takes."""
    made, piece = Image.new("RGBA", size, GRASS), opened(renders / "path.png").crop((2, 2, 106, 106))
    for x in range(0, size[0], piece.width):
        for y in range(0, size[1], piece.height):
            made.paste(piece, (x, y))
    return made


def the_bench(renders, today):
    """Today's bench, then the new one from the front and from both sides."""
    middles = (32, 100, 172, 238)
    scene = Scene(grass((270, 72), renders), renders, today)
    scene.todays((middles[0], 50), False)
    for middle, way in zip(middles[1:], WAYS, strict=True):
        scene.bench((middle, 46 if way == "south" else 42), way)
    return rows(scene.drawn(), ["Today", *(SAID[way] for way in WAYS)], middles)


def who_sits(renders, today):
    """A pedestrian standing, then the same one in three poses from the front and from both sides."""
    page = []
    for number, way in enumerate(WAYS):
        middles = (26, 84, 148, 212)
        scene = Scene(grass((244, 72), renders), renders, today)
        walker = (("south", "front", False), ("east", "side", False), ("west", "side", True))[number]
        scene.walker((middles[0], 48), *walker[:2], "stand", COATS[number], walker[2])
        for middle, pose in zip(middles[1:], POSES, strict=True):
            scene.bench((middle, 46 if way == "south" else 42), way, pose, COATS[number])
        page.append(scene.drawn())
    strip = Image.new("RGBA", (page[0].width, sum(p.height for p in page)))
    for number, one in enumerate(page):
        strip.paste(one, (0, number * one.height))
    labels = ("Standing", "Rests", "Leans forward", "Legs crossed")
    return rows(strip, labels, middles)


def on_the_path(renders, today):
    """A path running up and down with three pairs of benches facing it, and her on it."""
    scene = Scene(opened(renders / "path.png"), renders, today)
    middle = scene.made.width / ZOOM / 2
    left, right = middle - LANE / 2 - BACK, middle + LANE / 2 + BACK
    for y, one, other in (
        (62, None, ("leans", COATS[3])),
        (144, ("rests", COATS[0]), ("crosses", COATS[1])),
        (226, ("crosses", COATS[2]), None),
    ):
        scene.bench((left, y), "east", *(one or ()))
        scene.bench((right, y), "west", *(other or ()))
    scene.mother((middle, 158))
    scene.walker((middle - 8, 60), "south", "front", "by_hand_1", COATS[4])
    scene.tree((34, 106))
    scene.tree((232, 112), "tree_b")
    scene.tree((226, 206))
    return scene.drawn()


def measured(renders):
    """What the two side pictures differ by when one is mirrored, and the room a path is left with."""
    for name in ("bench_{}", *(f"sitter_{{}}_{pose}_{layer}" for pose in POSES for layer in ("body", "trim"))):
        east, west = (opened(renders / f"{name.format(way)}.png") for way in ("east", "west"))
        pairs = zip(east.transpose(Image.Transpose.FLIP_LEFT_RIGHT).get_flattened_data(), west.get_flattened_data(),
                    strict=True)  # fmt: skip
        apart = sum(max(abs(a - b) for a, b in zip(one, other, strict=True)) > 8 for one, other in pairs)
        print(f"{name.format('east mirrored')}: {apart} pixels differ from the west")
    covers = json.loads((renders / "report.json").read_text())["covers"]["east"]
    for stand, off in (("set back", BACK), ("seat at the path's edge", covers["bench"]["east"])):
        for who, its in covers.items():
            over = max(0.0, its["east"] - off)
            free = LANE - 2 * over
            print(f"{stand}, {who} on both sides: {free:.1f} free of {LANE:.0f}", "" if free >= NEEDS else "SHUT")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder bench.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="the game's bench and sitter at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    the_bench(options.renders, options.today).save(options.out / "1-the-bench.png", optimize=True)
    who_sits(options.renders, options.today).save(options.out / "2-who-sits-there.png", optimize=True)
    scene = on_the_path(options.renders, options.today)
    small(scene).save(options.out / "3-park-path.png", optimize=True)
    small(grown(scene)).save(options.out / "4-park-path-three-times-as-large.png", optimize=True)
    measured(options.renders)


if __name__ == "__main__":
    main()
