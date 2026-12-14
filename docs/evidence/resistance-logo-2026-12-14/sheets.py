"""Draws the candidates for a sign of the resistance as the game would show them, and the sheets that compare them.

    uv run python sheets.py --truck FILE --scratch DIR --out DIR

Run from the repository root. Each candidate is one SVG beside this script (`DRAWINGS`): a group `sign` with its
strokes and, for a sign that is sprayed, a group `drips`. The chalk mark of a task is there twice, as it is today and
drawn safer. `--truck` is `sides.png` of the boxy delivery truck's evidence, whose first picture is the clean truck in
hard pixels. The chalk and the paint are made from the same strokes at the size they are seen, and rendered with the
game's own SVG parser (`tools/svg-preview.sh`) into `--scratch`.

A scene is put together at the size on screen, two pixels for each pixel of a picture, and enlarged from there in hard
pixels. Only the dark signs on paper, large or at 60 and 12 pixels of the screen, are finer than that.
"""

import argparse
import re
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
TILES, PEOPLE, SHADOWS = (
    Path("art/illustrated") / name for name in ("svg-transfer/tiles", "crowd-walkers", "long-shadows")
)
DRAWN = {
    "wall": "art/buildings/wall.svg",
    "wall_base": "art/buildings/wall_base.svg",
    "window_dark": "art/buildings/window_dark.svg",
    "window_lit": "art/buildings/window_lit.svg",
    "poster_uniform": "art/events/posters/poster_uniform.svg",
    "poster_leader": "art/events/posters/poster_leader.svg",
}
TILE, ZOOM, HARD = 32, 2, Image.Resampling.NEAREST
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"
CHALK, CHALK_STRENGTH = "#eaeae0", 0.78  # `chalk_mark.svg`
ROOF, SHADE = (0xC2, 0xA1, 0x79), 0.42  # `Palette._ROOFS[0]`, and how much darker its wall is
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
TRUCK = (10, 72, 562, 468)  # the clean truck's picture in `sides.png`, enlarged three times
DRAWINGS = {
    "b": "b_broken_ring",
    "c": "c_sprout",
    "d": "d_closed_eye_2",
    "e": "e_two_birds",
    "d first": "d_closed_eye",
    "today": "chalk_mark_today",
    "safer": "chalk_mark_safer",
}
MARKS = ("today", "safer")  # the chalk mark of a task, which is never sprayed
NAMES = {
    "b": ("the broken ring", "The emblem, its ring forced open."),
    "c": ("the sprout", "Two leaves through its broken foot."),
    "d": ("the closed eye", "The emblem's ring, half gone and shut."),
    "e": ("the two birds", "A large one and a small one, off the ground."),
}
PAINT = "#dd6f95"  # brighter than the pink of the sprayed truck; red, amber and blue each mean something in the game


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def lay(scene, picture, corner):
    """The picture over the scene, cut off at the scene's edges."""
    x, y = corner
    box = (max(0, -x), max(0, -y), min(picture.width, scene.width - x), min(picture.height, scene.height - y))
    if box[0] < box[2] and box[1] < box[3]:
        scene.alpha_composite(picture.crop(box), (max(0, x), max(0, y)))


def rendered(folder, sources, scale=1):
    """The SVGs as the game's parser draws them."""
    command = ["tools/svg-preview.sh", "--out", folder, "--scale", str(scale), *sources]
    subprocess.run([str(part) for part in command], check=True, stdout=subprocess.DEVNULL)
    return {Path(s).stem: Image.open(folder / f"{Path(s).stem}@{scale}x.png").convert("RGBA") for s in sources}


class Signs:
    """Every candidate in every size and material it is shown in, all rendered in one go."""

    def __init__(self, scratch):
        self.scratch = scratch
        self.sources = {letter: HERE / f"{name}.svg" for letter, name in DRAWINGS.items()}
        self.groups = {
            letter: {
                name: found.group(0)
                for name in ("sign", "drips")
                if (found := re.search(rf'<g id="{name}".*?</g>', path.read_text(encoding="utf-8"), re.DOTALL))
            }
            for letter, path in self.sources.items()
        }
        self.large, self.box, self.asked = {}, {}, {}
        for letter in self.sources:
            self.bare(letter)

    def ask(self, name, letter, room, stroke, color, strength=1.0, drips=False, mist=0.0):
        """A picture of the sign as large as `room` takes, wide by high in pixels, its strokes `stroke` wide."""
        left, top, right, bottom = self.box[letter]
        times = min((room[0] - stroke) / (right - left), (room[1] - stroke) / (bottom - top))
        shift = [2 + stroke / 2 - edge * times for edge in (left, top)]
        wide = round((right - left) * times + stroke) + 4
        high = round((bottom - top) * times + stroke) + 4 + (8 if drips else 0)
        sign = self.groups[letter]["sign"]
        parts = []
        if drips:
            thin = max(1.0, stroke * 0.45) / times
            parts.append(re.sub(r'stroke-width="\d+"', f'stroke-width="{thin:.3f}"', self.groups[letter]["drips"]))
        if mist:
            parts.append(f'<g stroke-width="{(stroke + 2) / times:.3f}" stroke-opacity="{mist}">{sign}</g>')
        parts.append(sign)
        made = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{wide}" height="{high}" viewBox="0 0 {wide} {high}">'
            f'<g transform="translate({shift[0]:.3f} {shift[1]:.3f}) scale({times:.5f})" '
            f'fill="none" stroke="{color}" stroke-opacity="{strength}" stroke-width="{stroke / times:.3f}" '
            f'stroke-linecap="round" stroke-linejoin="round">{"".join(parts)}</g></svg>'
        )
        folder = self.scratch / "made"
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / f"{letter}_{name}.svg"
        path.write_text(made, encoding="utf-8")
        self.asked[letter, name] = path

    def bare(self, letter):
        """Keeps the sign large and without its drips, and the box round the middle lines of its strokes."""
        path = self.scratch / "bare" / f"{letter}.svg"
        path.parent.mkdir(parents=True, exist_ok=True)
        whole = self.sources[letter].read_text(encoding="utf-8").replace(self.groups[letter].get("drips", "\0"), "")
        path.write_text(whole, encoding="utf-8")
        made = rendered(path.parent, [path], 6)[letter]
        self.large[letter] = made
        left, top, right, bottom = (v / 6 for v in made.getchannel("A").getbbox())
        self.box[letter] = left + 2.5, top + 2.5, right - 2.5, bottom - 2.5

    def edges(self, letter, side):
        """The sign's own box in its large picture at a size."""
        return self.large[letter].resize((side, side), Image.Resampling.LANCZOS).getchannel("A").getbbox()

    def fitted(self, letter, size):
        left, top, right, bottom = self.edges(letter, 384)
        longer = max(right - left, bottom - top)
        return round((right - left) * size / longer), round((bottom - top) * size / longer)

    def make(self):
        done = rendered(self.scratch / "made", list(self.asked.values()))
        self.done = {key: done[path.stem] for key, path in self.asked.items()}

    def put(self, scene, letter, name, middle):
        """The sign with the middle of its strokes at a point of the scene, in the game's pixels."""
        made = self.done[letter, name]
        drips = 8 if name in DRIPPING else 0
        shown = made.resize((made.width * ZOOM, made.height * ZOOM), HARD)
        lay(
            scene,
            shown,
            (round((middle[0] - made.width / 2) * ZOOM), round((middle[1] - (made.height - drips) / 2) * ZOOM)),
        )


DRIPPING = ("wall", "poster", "truck")


class Street:
    """The places a sign is put, each a scene at the size on screen."""

    def __init__(self, scratch, truck):
        self.art = rendered(scratch / "art", list(DRAWN.values()))
        self.parked = Image.open(truck).convert("RGBA").crop(TRUCK)
        self.parked = self.parked.resize((self.parked.width // 3, self.parked.height // 3), HARD)
        wall = tuple(round(v * (1 - SHADE)) for v in ROOF)
        self.art["wall"] = ImageChops.multiply(self.art["wall"], Image.new("RGBA", (TILE, TILE), (*wall, 255)))

    def tile(self, name):
        return Image.open(TILES / f"{name}.png").convert("RGBA")

    def scene(self, rows, columns):
        """A front of brick over the ground: each row a list of what lies on every cell of it, one over the other."""
        made = Image.new("RGBA", (columns * TILE, len(rows) * TILE))
        for y, names in enumerate(rows):
            for x in range(columns):
                for name in names if isinstance(names, tuple) else (names,):
                    lay(made, self.art[name] if name in self.art else self.tile(name), (x * TILE, y * TILE))
        return made.resize((made.width * ZOOM, made.height * ZOOM), HARD)

    def passer_by(self, scene, foot, coat="6b7a8c"):
        shadow = Image.open(SHADOWS / "walker_east_stand.png").convert("RGBA")
        dark = Image.new("RGBA", shadow.size, SHADOW[:3])
        dark.putalpha(shadow.getchannel("A").point([round(v * SHADOW[3] / 255) for v in range(256)]))
        body = Image.open(PEOPLE / "walker_side_body_stand.png").convert("RGBA")
        paint = Image.new("RGBA", body.size, f"#{coat}ff")
        made = ImageChops.multiply(body, paint)
        made.alpha_composite(Image.open(PEOPLE / "walker_side_trim_stand.png").convert("RGBA"))
        for picture, corner in (
            (dark, (foot[0] - 26, foot[1] - 14)),
            (made, (foot[0] - made.width / 2, foot[1] - made.height)),
        ):
            shown = picture.resize((picture.width * ZOOM, picture.height * ZOOM), HARD)
            lay(scene, shown, (round(corner[0] * ZOOM), round(corner[1] * ZOOM)))

    def alley(self, signs, letter):
        """Chalk on the brick beside the alley, and on the alley's floor, where the game draws its mark."""
        scene = self.scene([("wall", "wall_base"), "alley", "alley"], 3)
        signs.put(scene, letter, "chalk", (18, 13))
        signs.put(scene, letter, "chalk", (49, 46))
        return scene

    def wall(self, signs, letter):
        scene = self.scene([("wall", "window_dark"), ("wall", "wall_base"), "sidewalk"], 3)
        signs.put(scene, letter, "wall", (26, 45))
        self.passer_by(scene, (58, 80))
        return scene

    def posters(self, signs, letter):
        scene = self.scene([("wall", "window_dark"), ("wall", "wall_base"), "sidewalk"], 3)
        for x, name in ((0, "poster_uniform"), (TILE, "poster_leader")):
            shown = self.art[name].resize((TILE * ZOOM, TILE * ZOOM), HARD)
            lay(scene, shown, ((x + 8) * ZOOM, TILE * ZOOM))
            signs.put(scene, letter, "poster", (x + 24, 46 - RAISED.get(letter, 0)))
        return scene

    def truck(self, signs, letter):
        scene = self.parked.copy()
        signs.put(scene, letter, "truck", TRUCK_SIDE)
        return scene


TRUCK_SIDE = (21, 35)
# The eye is sprayed a little higher than the middle of a poster: across the leader's own eyes.
RAISED = {"d": 3, "d first": 3}
# Each place: its words, and the part of its scene that the one sheet shows, in the game's pixels.
PLACES = {
    "alley": ("chalk on the alley's wall and floor", (0, 0)),
    "wall": ("sprayed on a building", (2, 28)),
    "posters": ("sprayed over the regime's posters", (4, 28)),
    "truck": ("sprayed on the delivery truck", (0, 6)),
}
PART = (66, 60)


def enlarged(scene, times):
    return scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB")


def keep(page, path):
    page.save(path, optimize=True)
    if path.stat().st_size > 1_000_000:
        raise SystemExit(f"{path.name} is too large")
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def large(signs, letter, side):
    """The sign large and clean, smooth: the one picture finer than the game."""
    made = Image.new("RGBA", (side, side), PAPER)
    made.alpha_composite(signs.large[letter].resize((side, side), Image.Resampling.LANCZOS))
    return made.convert("RGB")


def emblem(street, times):
    """The regime's dark poster, in the game's pixels."""
    sheet = street.art["poster_uniform"].crop((6, 3, 26, 25))
    return sheet.resize((sheet.width * times, sheet.height * times), HARD).convert("RGB")


def one_sheet(path, signs, street):
    """All of them, one a row, sprayed in every place."""
    times, gap, head, side = 2, 10, 140, 300
    wide, high = (v * ZOOM * times for v in PART)
    sprayed = {place: how for place, how in PLACES.items() if place != "alley"}
    page = Image.new("RGB", (side + len(sprayed) * (wide + gap), head + len(NAMES) * (high + gap)), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 10), "A sign for the resistance to spray: four candidates")
    writer(17, SOFT)(
        pen, (gap, 48), "In the game's own pixels, twice the size on screen. Only the dark signs at the left are finer."
    )
    writer(17, SOFT)(pen, (page.width - 112, 16), "the regime's emblem,\nfor comparison", "ra")
    page.paste(emblem(street, 4), (page.width - 96, 10))
    for column, (words, _corner) in enumerate(sprayed.values()):
        writer(17)(pen, (side + column * (wide + gap), head - 8), words, "ls")
    for row, letter in enumerate(NAMES):
        y = head + row * (high + gap)
        name, meaning = NAMES[letter]
        writer(22)(pen, (gap, y), f"{letter.upper()}  {name}")
        page.paste(large(signs, letter, 140), (gap + 60, y + 34))
        writer(15, SOFT)(pen, (gap, y + 186), meaning)
        for column, (place, (_words, (left, top))) in enumerate(sprayed.items()):
            scene = getattr(street, place)(signs, letter)
            part = scene.crop([v * ZOOM for v in (left, top, left + PART[0], top + PART[1])])
            page.paste(enlarged(part, times), (side + column * (wide + gap), y))
    keep(page, path)


def by_itself(path, signs, street, letter):
    """One candidate: large and clean, at two sizes, and in every place at the size on screen and enlarged."""
    gap, times, top = 12, 2, 46
    name, meaning = NAMES[letter]
    scenes = [getattr(street, place)(signs, letter) for place in PLACES]
    small = max(scene.height for scene in scenes)
    second = top + 260 + gap
    third = second + 26 + small + gap
    page = Image.new("RGB", (gap + sum(s.width * times + gap for s in scenes), third + 26 + small * times + gap), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 8), f"{letter.upper()}  {name}")
    writer(17, SOFT)(pen, (gap + 330, 17), meaning)
    page.paste(large(signs, letter, 250), (gap, top + 4))
    x = gap + 290
    writer(17)(pen, (x, top), "the regime's emblem")
    page.paste(emblem(street, 10), (x, top + 28))
    x += 240
    writer(17)(pen, (x, top), "60, 30 and 12 pixels of the game, on brick, enlarged")
    board = street.scene(["wall", "wall"], 4)
    for size, middle in ((60, (33, 32)), (30, (84, 32)), (12, (114, 32))):
        signs.put(board, letter, f"size{size}", middle)
    page.paste(enlarged(board, 1).resize((board.width * 7 // 4, board.height * 7 // 4), HARD), (x, top + 28))
    x += board.width * 7 // 4 + 24
    writer(17)(pen, (x, top), "60 and 12 pixels of the screen, smooth")
    for size in (60, 12):
        page.paste(
            large(signs, letter, 384)
            .crop(signs.edges(letter, 384))
            .resize(signs.fitted(letter, size), Image.Resampling.LANCZOS),
            (x, top + 34),
        )
        x += 90
    for y, scale, words in ((second, 1, "at the size on screen"), (third, times, "enlarged")):
        x = gap
        for (said, _corner), scene in zip(PLACES.values(), scenes, strict=True):
            writer(17 if scale > 1 else 13)(pen, (x, y + 20), said if scale > 1 else words, "ls")
            page.paste(enlarged(scene, scale), (x, y + 26))
            x += scene.width * times + gap
    keep(page, path)


def choose(path, signs):
    """The signs by themselves, for the choice."""
    side, gap = 250, 24
    page = Image.new("RGB", (gap + len(NAMES) * (side + gap), side + 96), PAPER)
    pen = ImageDraw.Draw(page)
    for n, letter in enumerate(NAMES):
        x = gap + n * (side + gap)
        page.paste(large(signs, letter, side), (x, 12))
        writer(24)(pen, (x + side // 2, side + 30), f"{letter.upper()}  {NAMES[letter][0]}", "ma")
    keep(page, path)


def two_drawings(path, signs, street):
    """The closed eye's first drawing and its second, one under the other, where the first did not read."""
    gap, side = 12, 180
    page = Image.new("RGB", (1480, 84 + 2 * 270), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 8), "D  the closed eye, its first drawing and its second")
    writer(17, SOFT)(pen, (gap, 48), "In the game's own pixels, enlarged; only the dark signs at the left are finer.")
    for row, (letter, words) in enumerate((("d first", "the first"), ("d", "the second"))):
        y = 84 + row * 270
        writer(20)(pen, (gap, y), words)
        page.paste(large(signs, letter, side), (gap, y + 34))
        board = street.scene(["wall", "wall"], 4)
        for size, middle in ((60, (33, 32)), (30, (84, 32)), (12, (114, 32))):
            signs.put(board, letter, f"size{size}", middle)
        parts = [board.crop((0, 0, 256, 128))]
        parts.append(street.posters(signs, letter).crop((8, 44, 152, 172)))
        parts.append(street.wall(signs, letter).crop((2, 44, 100, 172)))
        parts.append(street.truck(signs, letter).crop((8, 4, 136, 132)))
        x = gap + side + 20
        for part in parts:
            page.paste(enlarged(part, 2), (x, y))
            x += part.width * 2 + 8
    keep(page, path)


def chalk_marks(path, signs, street):
    """The chalk mark of a task as it is today and drawn safer, in chalk in the alley and nowhere else."""
    gap, side, head, high = 14, 240, 96, 384
    page = Image.new("RGB", (1364, head + 2 * (high + gap)), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (gap, 8), "The chalk mark of a task: today's, and drawn safer")
    places = (
        (gap, ""),
        (gap + 260, "60, 30 and 12 pixels of the game, enlarged"),
        (gap + 734, "at the size on screen"),
        (gap + 952, "on the alley's wall and floor, enlarged"),
    )
    for x, words in places:
        writer(17, SOFT)(pen, (x, head - 10), words, "ls")
    for row, (letter, words) in enumerate(zip(MARKS, ("today's", "drawn safer"), strict=True)):
        y = head + row * (high + gap)
        writer(22)(pen, (gap, y), words)
        page.paste(large(signs, letter, side), (gap, y + 34))
        board = street.scene(["wall", "wall"], 4)
        for size, middle in ((60, (33, 32)), (30, (84, 32)), (12, (114, 32))):
            signs.put(board, letter, f"size{size}", middle)
        board = board.resize((board.width * 7 // 4, board.height * 7 // 4), HARD).convert("RGB")
        scene = street.alley(signs, letter)
        for (x, _words), picture in zip(places[1:], (board, enlarged(scene, 1), enlarged(scene, 2)), strict=True):
            page.paste(picture, (x, y))
    keep(page, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--truck", type=Path, required=True, help="sides.png of the boxy delivery truck's evidence")
    parser.add_argument("--scratch", type=Path, required=True, help="a fresh folder for the renders")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    for folder in (options.scratch, options.out):
        folder.mkdir(parents=True, exist_ok=True)
    signs, street = Signs(options.scratch.resolve()), Street(options.scratch.resolve(), options.truck)
    for letter in signs.sources:
        signs.ask("chalk", letter, (24, 24), 2, CHALK, CHALK_STRENGTH)
        for size, stroke in ((12, 1.6), (30, 3), (60, 5)):
            signs.ask(f"size{size}", letter, (size, size), stroke, CHALK)
        if letter in MARKS:
            continue
        for place, room, stroke in (("wall", (32, 25), 2.9), ("poster", (27, 23), 2.6), ("truck", (24, 18), 2.2)):
            signs.ask(place, letter, room, stroke, PAINT, 0.96, drips=True, mist=0.18)
    signs.make()
    one_sheet(options.out / "sheet_3.png", signs, street)
    choose(options.out / "choose_3.png", signs)
    chalk_marks(options.out / "chalk_mark_today_and_safer.png", signs, street)
    two_drawings(options.out / "d_first_and_second.png", signs, street)
    for letter in NAMES:
        by_itself(options.out / f"{DRAWINGS[letter]}.png", signs, street, letter)


if __name__ == "__main__":
    main()
