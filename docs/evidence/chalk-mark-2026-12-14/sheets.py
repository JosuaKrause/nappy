"""Draws the candidates for a new chalk mark as the game would show them, and the sheets that compare them.

    uv run python sheets.py --graffiti DIR --scratch DIR --out DIR

Run from the repository root. Each candidate is two SVGs beside this script, untouched and touched (`NAMES`), on the
canvas of `art/props/chalk_mark.svg`. `--graffiti` holds the three signs the resistance sprays, `c_sprout.svg`,
`e_two_birds.svg` and `d_closed_eye_2.svg`, from the evidence of the sign of the resistance. The SVGs are rendered with
the game's own SVG parser (`tools/svg-preview.sh`) into `--scratch`.

The alley is `today_in_the_game.png`, a capture of the game. Today's mark is taken off its floor with the floor beside
it, the same tile in the same light, and a candidate is laid where it was, one pixel of the picture on two of the
screen. `check()` lays today's mark back and fails when the result is not the capture.
"""

import argparse
import re
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
RIG = Path("art/illustrated/svg-transfer/rig")
PROPS, UI, EVENTS = Path("art/props"), Path("art/ui"), Path("art/events")
ZOOM, HARD, SOFTLY = 2, Image.Resampling.NEAREST, Image.Resampling.BILINEAR
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"
LIGHT = (0.96, 0.95, 0.93)  # `Palette._ACT_TINT`, the second act's, day 6
OUTLINE = (0x22, 0x1F, 0x28)  # `Palette.OUTLINE`, the ink the thought bubble lays the mark in
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
PAINT = "#dd6f95"  # the pink of the sprayed signs
MARK = (500, 300)  # the middle of the mark in the capture
TILE = 32 * ZOOM
BRICK = (468, 194, 532, 258)  # a bare piece of the capture's wall
LEAST, MIDDLE, CAPTURED = 0.5, 0.75, 0.96  # the mark's flicker: at its faintest, halfway, and in the capture
NAMES = {
    "f_hand": ("the open hand", "Lay your hand here."),
    "g_envelope": ("the envelope", "Somebody left a message."),
    "h_stroller": ("the stroller", "This one is meant for you."),
    "i_paper_boat": ("the paper boat", "A child drew this."),
    "j_door": ("the door ajar", "There is a way in."),
}
TODAY = "chalk_mark"
GRAFFITI = {"c_sprout": "the sprout", "e_two_birds": "the birds", "d_closed_eye_2": "the eye"}
CUES = {
    "repair_site": (EVENTS, "a manhole, open"),
    "steam_grate": (EVENTS, "a steam grate"),
    "hint_sign_noise": (UI, "noise"),
    "baby_zzz": (PROPS, "asleep"),
    "alert": (PROPS, "danger on her"),
    "hint_sign_turn": (UI, "turn back"),
}


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def lay(scene, picture, corner):
    """The picture over the scene, cut off at the scene's edges."""
    x, y = corner
    box = (max(0, -x), max(0, -y), min(picture.width, scene.width - x), min(picture.height, scene.height - y))
    if box[0] < box[2] and box[1] < box[3]:
        scene.alpha_composite(picture.crop(box), (max(0, x), max(0, y)))


def times(picture, by):
    return picture.resize((picture.width * by, picture.height * by), HARD)


def tinted(picture, color, strength=1.0):
    """The picture multiplied by a color, as the game's light and its layers' tints do it."""
    made = ImageChops.multiply(picture, Image.new("RGBA", picture.size, (*(round(255 * v) for v in color), 255)))
    made.putalpha(picture.getchannel("A").point([round(v * strength) for v in range(256)]))
    return made


def rendered(folder, sources, scale=1):
    """The SVGs as the game's parser draws them."""
    command = ["tools/svg-preview.sh", "--out", folder, "--scale", str(scale), *sources]
    subprocess.run([str(part) for part in command], check=True, stdout=subprocess.DEVNULL)
    return {Path(s).stem: Image.open(folder / f"{Path(s).stem}@{scale}x.png").convert("RGBA") for s in sources}


class Marks:
    """Every mark untouched and touched, in the game's pixels and large in ink."""

    def __init__(self, scratch, graffiti):
        sources = [HERE / f"{name}{state}.svg" for name in NAMES for state in ("", "_touched")]
        sources += [PROPS / f"{TODAY}.svg", PROPS / f"{TODAY}_touched.svg"]
        self.small = rendered(scratch / "small", sources)
        inked = []
        (scratch / "ink").mkdir(parents=True, exist_ok=True)
        for source in sources:
            words = re.sub(r"#(eaeae0|d8efc3)", INK, source.read_text(encoding="utf-8"))
            words = re.sub(r'stroke-opacity="[\d.]+"', 'stroke-opacity="1"', words)
            inked.append(scratch / "ink" / source.name)
            inked[-1].write_text(words.replace('fill-opacity="0.7"', 'fill-opacity="0.55"'), encoding="utf-8")
        self.large = rendered(scratch / "ink", inked, 8)
        self.things = rendered(
            scratch / "things",
            [folder / f"{name}.svg" for name, (folder, _words) in CUES.items()]
            + [UI / "thought_bubble.svg", UI / "hint_sign_question.svg"],
        )
        (scratch / "sprayed").mkdir(parents=True, exist_ok=True)
        sprayed = []
        for name in GRAFFITI:
            words = (graffiti / f"{name}.svg").read_text(encoding="utf-8")
            words = re.sub(r'<g id="drips".*?</g>', "", words, flags=re.DOTALL)
            words = words.replace('width="64" height="64"', 'width="29" height="29"').replace("#2a282d", PAINT)
            sprayed.append(scratch / "sprayed" / f"{name}.svg")
            sprayed[-1].write_text(words.replace('stroke-width="5"', 'stroke-width="6"'), encoding="utf-8")
        self.sprayed = rendered(scratch / "sprayed", sprayed)

    def clean(self, name, side):
        """The mark large and smooth, in ink on paper."""
        made = Image.new("RGBA", (side, side), PAPER)
        made.alpha_composite(self.large[name].resize((side, side), Image.Resampling.LANCZOS))
        return made.convert("RGB")

    def on_floor(self, floor, name, flicker=MIDDLE):
        """A tile of floor with the mark on it, at the size on screen."""
        made = floor.copy()
        made.alpha_composite(tinted(times(self.small[name], ZOOM), LIGHT, flicker))
        return made

    def bubble(self, name):
        """The thought bubble with the mark and the question mark as `ThoughtBubble` lays them, in screen pixels."""
        cloud = self.things["thought_bubble"]
        made = cloud.resize((cloud.width * ZOOM, cloud.height * ZOOM), SOFTLY)
        # `HintPictures._chalk_mark()`: 3 pixels of margin are cut, and the mark is laid twice in ink; the 26 left
        # are fitted in the 20 the paper is high, with a gap of 2 and a seat of 14 for the sign beside it.
        drawing = self.small[name].crop((3, 3, 29, 29)).resize((20 * ZOOM, 20 * ZOOM), SOFTLY)
        ink = tinted(drawing, [v / 255 for v in OUTLINE])
        middle = made.width // 2, 18 * ZOOM
        left = middle[0] - 18 * ZOOM
        for _pass in range(2):
            lay(made, ink, (left, middle[1] - 10 * ZOOM))
        sign = self.things["hint_sign_question"]
        shown = sign.resize((sign.width * ZOOM, sign.height * ZOOM), SOFTLY)
        lay(made, shown, (left + 29 * ZOOM - shown.width // 2, middle[1] - shown.height // 2))
        return made


class Alley:
    """The alley of the capture with today's mark taken off its floor."""

    def __init__(self):
        self.capture = Image.open(HERE / "today_in_the_game.png").convert("RGBA")
        self.corner = MARK[0] - TILE // 2, MARK[1] - TILE // 2
        x, y = self.corner
        self.floor = self.capture.crop((x + TILE, y, x + 2 * TILE, y + TILE))
        self.lit = self.capture.crop((x + TILE, y + TILE, x + 2 * TILE, y + 2 * TILE))
        self.brick = self.capture.crop(BRICK)
        self.bare = self.capture.copy()
        self.bare.paste(self.floor, self.corner)

    def check(self, marks):
        """Today's mark laid on the bare floor is the capture, or the pictures are not what the game draws."""
        x, y = self.corner
        taken = self.capture.crop((x, y, x + TILE, y + TILE)).convert("RGB")
        made = marks.on_floor(self.floor, TODAY, CAPTURED).convert("RGB")
        worst = max(high for _low, high in ImageChops.difference(taken, made).getextrema())
        print(f"today's mark, laid by this script and drawn by the game: {worst} of 255 apart at most")
        if worst > 4:
            raise SystemExit("the marks here are not drawn as the game draws them")

    def she(self, scene, feet, west):
        """Her with the stroller at a point of the screen, walking east or west."""
        way = -1 if west else 1
        body = Image.open(RIG / "mother_side_a.png").convert("RGBA")
        pram = Image.open(RIG / "pram_side.png").convert("RGBA")
        ahead = feet[0] + way * 24 * ZOOM
        dark = Image.new("RGBA", scene.size)
        pen = ImageDraw.Draw(dark)
        for x, wide in ((feet[0], 11), (ahead, 15)):
            pen.ellipse((x - wide * ZOOM, feet[1] - 5 * ZOOM, x + wide * ZOOM, feet[1] + 5 * ZOOM), fill=SHADOW)
        scene.alpha_composite(dark)
        for picture, x, size in ((body, feet[0], body.size), (pram, ahead, (42, 35))):
            shown = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if west else picture
            shown = tinted(shown.resize((size[0] * ZOOM, size[1] * ZOOM), HARD), LIGHT)
            lay(scene, shown, (x - shown.width // 2, feet[1] - shown.height))

    def scene(self, marks, name, leaving):
        """At the size on screen: she stands at the mouth of the alley, or has touched the mark and turns back."""
        made = self.bare.copy()
        made.paste(marks.on_floor(self.floor, f"{name}_touched" if leaving else name), self.corner)
        self.she(made, (424, 350) if leaving else (352, 350), leaving)
        return made.crop((298, 232, 598, 396)).convert("RGB")


def keep(page, path):
    page.save(path, optimize=True)
    if path.stat().st_size > 1_000_000:
        raise SystemExit(f"{path.name} is too large")
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def floor_and_bubble(alley, bubble):
    """The bubble over a piece of the alley's lit floor."""
    made = Image.new("RGBA", (bubble.width + 24, 2 * TILE))
    for x in range(0, made.width, TILE):
        for y in range(0, made.height, TILE):
            lay(made, alley.lit, (x, y))
    lay(made, bubble, (12, 18))
    return made.convert("RGB")


def one_sheet(path, marks, alley):
    """Today's mark and the five, one a row, in everything that matters; the graffiti at the foot."""
    gap, head, high = 12, 112, 164
    rows = {TODAY: ("today's", "To be replaced."), **NAMES}
    places = (
        (gap, "large and clean"),
        (200, "at the mouth of the alley, size on screen"),
        (512, "enlarged"),
        (688, "touched, enlarged"),
        (864, "when she first sees it"),
    )
    page = Image.new("RGB", (1032, head + len(rows) * (high + gap) + 172), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 8), "A new chalk mark for the alleys: five candidates")
    writer(16, SOFT)(
        pen, (gap, 46), "She walks up to it and touches it, and gets a task. The alley is the game's own picture."
    )
    for x, words in places:
        writer(14)(pen, (x, head - 8), words, "ls")
    for row, (name, (title, meaning)) in enumerate(rows.items()):
        y = head + row * (high + gap)
        letter = "" if name == TODAY else f"{name[0].upper()}  "
        writer(20)(pen, (gap, y), letter + title)
        page.paste(marks.clean(name, 104), (gap + 24, y + 28))
        writer(13, SOFT)(pen, (gap, y + 140), meaning)
        page.paste(alley.scene(marks, name, False), (places[1][0], y))
        for x, state in ((places[2][0], ""), (places[3][0], "_touched")):
            tile = times(marks.on_floor(alley.floor, name + state), 3).convert("RGB")
            page.paste(tile.crop((14, 14, 178, 178)), (x, y))
        page.paste(floor_and_bubble(alley, marks.bubble(name)), (places[4][0], y + 18))
    y = head + len(rows) * (high + gap) + 8
    writer(14)(pen, (gap, y), "beside the three signs the resistance sprays, all at the size on screen and enlarged")
    x = gap
    for tile in row_of_all(marks, alley):
        page.paste(tile.convert("RGB"), (x, y + 26))
        x += TILE + 8
    x = gap + 8 * (TILE + 8) + 16
    for name in GRAFFITI:
        page.paste(times(sprayed(marks, alley, name), 2).convert("RGB"), (x, y + 10))
        x += 2 * TILE + 8
    keep(page, path)


def sprayed(marks, alley, name):
    """A piece of wall with one of the three sprayed signs on it, as large as it is sprayed on a building."""
    made = alley.brick.copy()
    sign = times(marks.sprayed[name], ZOOM)
    lay(made, tinted(sign, LIGHT), ((TILE - sign.width) // 2, (TILE - sign.height) // 2))
    return made


def row_of_all(marks, alley):
    return [marks.on_floor(alley.floor, name) for name in NAMES] + [sprayed(marks, alley, n) for n in GRAFFITI]


def by_itself(path, marks, alley, name):
    """One candidate: clean, turned and mirrored, in the alley at the size on screen and enlarged, beside the others."""
    gap, wide = 12, 1236
    title, meaning = NAMES[name]
    page = Image.new("RGB", (wide, 1080), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 8), f"{name[0].upper()}  {title}")
    writer(17, SOFT)(pen, (gap + 330, 17), meaning)
    top = 78
    for x, state, words in ((gap, "", "untouched"), (gap + 212, "_touched", "touched")):
        writer(15)(pen, (x, top - 6), words, "ls")
        page.paste(marks.clean(name + state, 200), (x, top))
    x = 448
    writer(15)(pen, (x, top - 6), "turned a quarter, upside down, three quarters; mirrored", "ls")
    large = marks.clean(name, 100)
    turned = [large.rotate(-90 * n) for n in (1, 2, 3)] + [large.transpose(Image.Transpose.FLIP_LEFT_RIGHT)]
    for n, picture in enumerate(turned):
        page.paste(picture, (x + n * 108, top + 40))
    x = 896
    writer(15)(pen, (x, top - 6), "in the thought bubble, enlarged", "ls")
    page.paste(times(floor_and_bubble(alley, marks.bubble(name)), 2), (x, top))
    second = 366
    writer(15)(pen, (gap, second - 6), "at the size on screen", "ls")
    scenes = (
        alley.scene(marks, name, False),
        alley.scene(marks, name, True),
        alley.scene(marks, TODAY, False),
    )
    for n, (scene, words) in enumerate(zip(scenes, ("", "", "today's mark"), strict=True)):
        x = gap + n * (scene.width + gap)
        page.paste(scene, (x, second))
        writer(15)(pen, (x, second - 6), words, "ls")
    page.paste(floor_and_bubble(alley, marks.bubble(name)), (gap + 3 * 312, second + 18))
    third = second + 164 + 30
    for n, words in enumerate(("from the mouth of the alley, enlarged", "beside it, touched, turning back, enlarged")):
        x = gap + n * 612
        writer(15)(pen, (x, third - 6), words, "ls")
        page.paste(times(scenes[n], 2), (x, third))
    fourth = third + 328 + 30
    tiles = [
        ("untouched", marks.on_floor(alley.floor, name)),
        ("at its faintest", marks.on_floor(alley.floor, name, LEAST)),
        ("touched", marks.on_floor(alley.floor, f"{name}_touched")),
        ("today's", marks.on_floor(alley.floor, TODAY)),
        ("today's, touched", marks.on_floor(alley.floor, f"{TODAY}_touched")),
        *((words, sprayed(marks, alley, n)) for n, words in GRAFFITI.items()),
    ]
    for n, (words, tile) in enumerate(tiles):
        x = gap + n * 152
        writer(15)(pen, (x, fourth - 6), words, "ls")
        page.paste(times(tile, 2).convert("RGB"), (x, fourth))
    keep(page.crop((0, 0, wide, fourth + 2 * TILE + gap)), path)


def choose(path, marks):
    """The five by themselves, untouched and touched, for the choice."""
    side, gap = 200, 16
    page = Image.new("RGB", (90 + len(NAMES) * (side + gap), 2 * side + 76), PAPER)
    pen = ImageDraw.Draw(page)
    for row, words in enumerate(("untouched", "touched")):
        writer(15, SOFT)(pen, (gap, 50 + row * (side + 8) + side // 2), words, "lm")
    for n, (name, (title, _meaning)) in enumerate(NAMES.items()):
        x = 90 + n * (side + gap)
        writer(22)(pen, (x + side // 2, 12), f"{name[0].upper()}  {title}", "ma")
        for row, state in enumerate(("", "_touched")):
            page.paste(marks.clean(name + state, side), (x, 50 + row * (side + 8)))
    keep(page, path)


def told_apart(path, marks, alley):
    """The five beside what else is drawn on the ground or over it, all on the alley's floor at one size."""
    by, gap = 2, 14
    cell = TILE * by + gap
    page = Image.new("RGB", (gap + 6 * cell, 90 + 2 * cell + 26), PAPER)
    pen = ImageDraw.Draw(page)
    writer(22)(pen, (gap, 8), "Beside what else the game draws")
    writer(14, SOFT)(pen, (gap, 40), "On the alley's floor, all at one size, twice the size on screen.")
    first = [(f"{n[0].upper()}  {NAMES[n][0]}", marks.on_floor(alley.floor, n)) for n in NAMES]
    first.append(("today's mark", marks.on_floor(alley.floor, TODAY)))
    second = []
    for name, (_folder, words) in CUES.items():
        tile, thing = alley.floor.copy(), times(marks.things[name], ZOOM)
        lay(tile, thing, ((TILE - thing.width) // 2, (TILE - thing.height) // 2))
        second.append((words, tile))
    for row, tiles in enumerate((first, second)):
        y = 90 + row * (cell + 26)
        for n, (words, tile) in enumerate(tiles):
            writer(14)(pen, (gap + n * cell, y - 6), words, "ls")
            page.paste(times(tile, by).convert("RGB"), (gap + n * cell, y))
    keep(page, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--graffiti", type=Path, required=True, help="the folder with the three sprayed signs' SVGs")
    parser.add_argument("--scratch", type=Path, required=True, help="a fresh folder for the renders")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    for folder in (options.scratch, options.out):
        folder.mkdir(parents=True, exist_ok=True)
    marks, alley = Marks(options.scratch.resolve(), options.graffiti), Alley()
    alley.check(marks)
    one_sheet(options.out / "sheet.png", marks, alley)
    choose(options.out / "choose.png", marks)
    told_apart(options.out / "told_apart.png", marks, alley)
    for name in NAMES:
        by_itself(options.out / f"{name}.png", marks, alley, name)


if __name__ == "__main__":
    main()
