"""Draws the sheets that show the new chalk mark, the paper boat, and what was not taken.

    uv run python sheets.py --scratch DIR --out DIR

Run from the repository root. The scenes are cut out of the captures `game_*.png` beside this script, in which the game
itself draws the boat. The single tiles are laid on the alley's floor by this script, one pixel of a picture on two of
the screen: `Alley` takes today's mark off the floor of `game_today.png` with the floor beside it, and `check()` lays it
back and fails when the result is not the capture. Today's mark is the ring with the X, the game's when the captures
were made, read from where it is kept (`RING`). The three signs the resistance sprays are read from their own folder
(`SIGNS`). The SVGs are rendered with the game's own SVG parser (`tools/svg-preview.sh`) into `--scratch`.
"""

import argparse
import re
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
SIGNS = HERE.parent / "resistance-logo-2026-12-14"
RING = HERE.parent / "archive" / "rejected-graphics" / "chalk-mark-ring-2026-12-14"
PROPS, UI, EVENTS = Path("art/props"), Path("art/ui"), Path("art/events")
ZOOM, HARD = 2, Image.Resampling.NEAREST
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"
LIGHT = (0.96, 0.95, 0.93)  # `Palette._ACT_TINT`, the second act's, day 6
PAINT = "#dd6f95"  # the pink of the sprayed signs
MARK = (500, 300)  # the middle of the mark in a capture where she stands still
TOUCHED = {
    "game_touched": (478, 303),
    "game_touched_hasty_2": (438, 302),
    "game_touched_squiggle": (549, 306),
    "game_touched_wave": (459, 303),
}
TILE = 32 * ZOOM
BRICK = (468, 194, 532, 258)  # a bare piece of the wall in `game_today.png`
LEAST, MIDDLE, CAPTURED = 0.5, 0.75, 0.96  # the mark's flicker: at its faintest, halfway, and in `game_today.png`
BOAT, TODAY = "i_paper_boat", "chalk_mark"
PICKED = "i_paper_boat_hasty_1"
SQUIGGLES = {
    "i_paper_boat_wave": ("the tidy wave", "game_touched_wave"),
    "i_paper_boat_hasty_1": ("tidy, then hasty from the middle: the pick", "game_touched"),
    "i_paper_boat_hasty_2": ("tidy, then hasty at the end", "game_touched_hasty_2"),
    "i_paper_boat_squiggle_1": ("the first squiggle", "game_touched_squiggle"),
}
SCRIBBLE = "i_paper_boat_squiggle_2"
LEFT = {
    "g_envelope": ("G  the envelope", "not taken"),
    "h_stroller": ("H  the stroller", "not taken"),
    "j_door": ("J  the door ajar", "not taken"),
    "f_hand": ("F  the open hand", "withdrawn: the death squads' mark"),
}
GRAFFITI = {"sprout": "the sprout", "two_birds": "the birds", "closed_eye": "the eye"}
CUES = {
    "repair_site": (EVENTS, "a manhole, open"),
    "steam_grate": (EVENTS, "a steam grate"),
    "hint_sign_noise": (UI, "noise"),
    "baby_zzz": (PROPS, "asleep"),
}


def write(pen, at, words, size=15, fill=INK, anchor="ls"):
    pen.text(at, words, font=ImageFont.load_default(size), fill=fill, anchor=anchor)


def times(picture, by):
    return picture.resize((picture.width * by, picture.height * by), HARD)


def tinted(picture, color, strength=1.0):
    """The picture multiplied by a color, as the game's light does it."""
    made = ImageChops.multiply(picture, Image.new("RGBA", picture.size, (*(round(255 * v) for v in color), 255)))
    made.putalpha(picture.getchannel("A").point([round(v * strength) for v in range(256)]))
    return made


def rendered(folder, sources, scale=1):
    """The SVGs as the game's parser draws them."""
    command = ["tools/svg-preview.sh", "--out", folder, "--scale", str(scale), *sources]
    subprocess.run([str(part) for part in command], check=True, stdout=subprocess.DEVNULL)
    return {Path(s).stem: Image.open(folder / f"{Path(s).stem}@{scale}x.png").convert("RGBA") for s in sources}


class Marks:
    """Every mark in the game's pixels and large in ink, and the things it is compared with."""

    def __init__(self, scratch):
        sources = [HERE / f"{name}.svg" for name in (BOAT, SCRIBBLE, *SQUIGGLES)]
        sources += [HERE / f"{name}{state}.svg" for name in LEFT for state in ("", "_touched")]
        sources += [RING / f"{TODAY}.svg", RING / f"{TODAY}_touched.svg"]
        self.small = rendered(scratch / "small", sources)
        inked = []
        for folder in ("ink", "sprayed"):
            (scratch / folder).mkdir(parents=True, exist_ok=True)
        for source in sources:
            words = re.sub(r"#(eaeae0|d8efc3)", INK, source.read_text(encoding="utf-8"))
            inked.append(scratch / "ink" / source.name)
            inked[-1].write_text(re.sub(r'stroke-opacity="[\d.]+"', 'stroke-opacity="1"', words), encoding="utf-8")
        self.large = rendered(scratch / "ink", inked, 8)
        self.things = rendered(scratch / "things", [folder / f"{name}.svg" for name, (folder, _) in CUES.items()])
        sprayed = []
        for name in GRAFFITI:
            words = (SIGNS / f"{name}.svg").read_text(encoding="utf-8")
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


class Alley:
    """Tiles of the captured alley's floor and wall, with today's mark taken off."""

    def __init__(self, marks):
        self.marks = marks
        self.capture = captured("game_today")
        x, y = self.corner = MARK[0] - TILE // 2, MARK[1] - TILE // 2
        self.floor = self.capture.crop((x + TILE, y, x + 2 * TILE, y + TILE))
        self.brick = self.capture.crop(BRICK)

    def with_mark(self, name, flicker=MIDDLE):
        made = self.floor.copy()
        made.alpha_composite(tinted(times(self.marks.small[name], ZOOM), LIGHT, flicker))
        return made

    def with_thing(self, name):
        return centered(self.floor, times(self.marks.things[name], ZOOM))

    def wall(self, name):
        """One of the three sprayed signs on the wall, as large as it is sprayed on a building."""
        return centered(self.brick, tinted(times(self.marks.sprayed[name], ZOOM), LIGHT))

    def check(self):
        """Today's mark laid on the bare floor is the capture, or the tiles are not what the game draws."""
        x, y = self.corner
        taken = self.capture.crop((x, y, x + TILE, y + TILE)).convert("RGB")
        made = self.with_mark(TODAY, CAPTURED).convert("RGB")
        worst = max(high for _low, high in ImageChops.difference(taken, made).getextrema())
        print(f"today's mark, laid by this script and drawn by the game: {worst} of 255 apart at most")
        if worst > 4:
            raise SystemExit("the marks here are not drawn as the game draws them")


def centered(ground, thing):
    made = ground.copy()
    at = (ground.width - thing.width) // 2, (ground.height - thing.height) // 2
    cut = max(0, -at[0]), max(0, -at[1])
    made.alpha_composite(
        thing.crop((*cut, thing.width - cut[0], thing.height - cut[1])), (max(0, at[0]), max(0, at[1]))
    )
    return made


def captured(name):
    return Image.open(HERE / f"{name}.png").convert("RGBA")


def cut(name, middle, size):
    """A piece of a capture around a point, at the size on screen."""
    x, y = middle[0] - size[0] // 2, middle[1] - size[1] // 2
    return captured(name).crop((x, y, x + size[0], y + size[1])).convert("RGB")


def new_page(size, title):
    page = Image.new("RGB", size, PAPER)
    pen = ImageDraw.Draw(page)
    write(pen, (12, 34), title, 26)
    return page, pen


def keep(page, path):
    page.save(path, optimize=True)
    if path.stat().st_size > 1_000_000:
        raise SystemExit(f"{path.name} is too large")
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def row(page, pen, at, tiles, by):
    """Tiles with their words above them, next to each other."""
    x, y = at
    for words, tile in tiles:
        write(pen, (x, y - 6), words, 14)
        page.paste(times(tile, by).convert("RGB"), (x, y))
        x += tile.width * by + 12


def the_boat(path, marks, alley):
    """The chosen mark and its two states, beside today's, in the game and beside what else is drawn."""
    page, pen = new_page((1076, 1188), "The new chalk mark: the paper boat, and her line under it")
    for n, (name, words) in enumerate(
        ((BOAT, "before she touches it"), (PICKED, "after"), (TODAY, "today's, before"), (f"{TODAY}_touched", "after"))
    ):
        side = 260 if n < 2 else 200
        x = (12, 284, 620, 842)[n]
        write(pen, (x, 74), words)
        page.paste(marks.clean(name, side), (x, 80))
    for n, (name, middle, words) in enumerate(
        (
            ("game_day", (580, 300), "in the game, size on screen, before"),
            ("game_touched", (558, 290), "after"),
            ("game_last_days", (580, 290), "when she first sees it, day 13"),
        )
    ):
        x = 12 + n * 356
        write(pen, (x, 374), words)
        page.paste(cut(name, middle, (344, 180)), (x, 380))
    for n, (name, middle) in enumerate((("game_day", (548, 300)), ("game_touched", (526, 300)))):
        x = 12 + n * 534
        write(pen, (x, 594), "the same, twice as large")
        page.paste(times(cut(name, middle, (261, 130)), 2), (x, 600))
    tiles = [("the boat", alley.with_mark(BOAT)), ("at its faintest", alley.with_mark(BOAT, LEAST))]
    tiles += [("touched", alley.with_mark(PICKED)), ("today's", alley.with_mark(TODAY))]
    row(page, pen, (12, 890), tiles, 2)
    row(page, pen, (12 + 4 * 140 + 20, 890), [(words, alley.wall(n)) for n, words in GRAFFITI.items()], 2)
    row(page, pen, (12, 1048), [(words, alley.with_thing(n)) for n, (_folder, words) in CUES.items()], 2)
    write(pen, (592, 1100), "Above: the sprout, the birds and the eye, which", 14, SOFT)
    write(pen, (592, 1120), "the resistance sprays on walls.", 14, SOFT)
    write(pen, (592, 1150), "Left: what else lies on the ground or is shown as a sign.", 14, SOFT)
    keep(page, path)


def the_squiggles(path, marks):
    """Her line under the boat: the tidy wave, the tidy wave that turns hasty, and the first squiggle."""
    page, pen = new_page((1148, 776), "Her line under the boat: the tidy wave, hasty on the right")
    for n, (name, (words, capture)) in enumerate(SQUIGGLES.items()):
        x = 12 + n * 284
        write(pen, (x, 74), words, 14)
        page.paste(marks.clean(name, 260), (x + 6, 80))
        write(pen, (x, 364), "in the game, size on screen", 14)
        x_mark, y_mark = TOUCHED[capture]
        page.paste(cut(capture, (x_mark + 66, y_mark), (272, 116)), (x, 370))
        write(pen, (x, 510), "enlarged", 14)
        page.paste(times(cut(capture, TOUCHED[capture], (68, 62)), 4), (x, 516))
    keep(page, path)


def the_light(path):
    """The boat in an alley that runs up the screen, in the light of later days and at dusk."""
    page, pen = new_page((1076, 706), "The boat in other light, and in an alley that runs up the screen")
    scenes = (
        ("game_alley_up", MARK, "day 6, morning"),
        ("game_cold", MARK, "day 10, morning: the colder light"),
        ("game_last_days", (560, 300), "day 13, morning: the last days' light"),
        ("game_dusk", MARK, "day 10, the last light, near its strongest"),
        ("game_dusk_faint", MARK, "the same light, near its faintest"),
        ("game_dusk_touched", (498, 420), "day 10, the last light, touched"),
    )
    for n, (name, middle, words) in enumerate(scenes):
        x, y = 12 + n % 3 * 356, 80 + n // 3 * 316
        write(pen, (x, y - 6), words)
        page.paste(cut(name, middle, (344, 280)), (x, y))
    write(
        pen,
        (12, 694),
        "All at the size on screen, drawn by the game. Those in the morning show the mark near its strongest.",
        14,
        SOFT,
    )
    keep(page, path)


def what_was_left(path, marks):
    """The four that are not the mark, and a line for the boat that was not taken, small."""
    page, pen = new_page((946, 232), "Tried and left")
    for n, (name, (title, words)) in enumerate(LEFT.items()):
        x = 12 + n * 186
        write(pen, (x, 66), title, 16)
        for m, state in enumerate(("", "_touched")):
            page.paste(marks.clean(name + state, 80), (x + m * 86, 80))
        for line, part in enumerate(words.split(": ")):
            write(pen, (x, 184 + 20 * line), part, 14, SOFT)
    x = 12 + len(LEFT) * 186
    write(pen, (x, 66), "a line for the boat", 16)
    page.paste(marks.clean(SCRIBBLE, 80), (x, 80))
    write(pen, (x, 184), "a tight scribble", 14, SOFT)
    keep(page, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--scratch", type=Path, required=True, help="a fresh folder for the renders")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    for folder in (options.scratch, options.out):
        folder.mkdir(parents=True, exist_ok=True)
    marks = Marks(options.scratch.resolve())
    alley = Alley(marks)
    alley.check()
    the_boat(options.out / "boat.png", marks, alley)
    the_squiggles(options.out / "squiggles.png", marks)
    the_light(options.out / "other_light.png")
    what_was_left(options.out / "left.png", marks)


if __name__ == "__main__":
    main()
