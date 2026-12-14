"""Reduces the modelled mother and stroller to the game's size and shows them moving beside today's.

    uv run python compose.py --renders DIR --svg DIR --others DIR --out DIR

Run from the repository root. `--renders` holds what `mother.py` wrote, `--svg` today's walkers as
`tools/svg-preview.sh --scale 1` writes them, and `--others` the modelled car and pedestrian at the
game's size. Every scene is put together at two pixels for each pixel of a picture, which is the size
on screen (the camera's zoom).
"""

import argparse
import functools
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ART = Path("art/illustrated/svg-transfer")
TILE, ZOOM, SCALE = 32, 2, 16
PAVING = ART / "tiles/sidewalk.png"
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
WALK_SPEED, RUN_SPEED = 92.0, 168.0  # `Tuning`
DOWN = math.sin(math.radians(40.0))
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"
HARD, MEAN = Image.Resampling.NEAREST, Image.Resampling.BOX

# The direction walked, the view it draws, whether the view is mirrored, and its way on the map.
HALF = math.sqrt(0.5)
DIRECTIONS = {
    "east": ("side", False, (1.0, 0.0)),
    "west": ("side", True, (-1.0, 0.0)),
    "south": ("front", False, (0.0, 1.0)),
    "north": ("back", False, (0.0, -1.0)),
    "south-east": ("front_diagonal", False, (HALF, HALF)),
    "south-west": ("front_diagonal", True, (-HALF, HALF)),
    "north-east": ("back_diagonal", False, (HALF, -HALF)),
    "north-west": ("back_diagonal", True, (-HALF, -HALF)),
}


def lay(scene, picture, corner):
    """The picture over the scene, cut off at the scene's edges."""
    x, y = corner
    box = (max(0, -x), max(0, -y), min(picture.width, scene.width - x), min(picture.height, scene.height - y))
    if box[0] < box[2] and box[1] < box[3]:
        scene.alpha_composite(picture.crop(box), (max(0, x), max(0, y)))


def stand(scene, picture, foot, anchor, mirrored, size=None):
    """A picture whose anchor pixel stands on a point of the ground, as the game's camera shows it."""
    size = size or picture.size
    shown = picture.resize((round(size[0] * ZOOM), round(size[1] * ZOOM)), HARD)
    if mirrored:
        shown = shown.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    across = size[0] - anchor[0] if mirrored else anchor[0]
    lay(scene, shown, (math.floor((foot[0] - across) * ZOOM + 0.5), math.floor((foot[1] - anchor[1]) * ZOOM + 0.5)))


def oval(scene, centre, half):
    """A shadow as the game casts one: a level oval, smooth at its rim."""
    fine = 4
    (x, y), (across, down) = [[v * ZOOM for v in pair] for pair in (centre, half)]
    left, top = math.floor(x - across) - 1, math.floor(y - down) - 1
    size = (math.ceil(2 * across) + 3, math.ceil(2 * down) + 3)
    mask = Image.new("L", (size[0] * fine, size[1] * fine))
    box = [(x - across - left) * fine, (y - down - top) * fine, (x + across - left) * fine, (y + down - top) * fine]
    ImageDraw.Draw(mask).ellipse(box, fill=SHADOW[3])
    shadow = Image.new("RGBA", size, SHADOW[:3])
    shadow.putalpha(mask.resize(size, MEAN))
    lay(scene, shadow, (left, top))


class Pair:
    """Her and her stroller as one of the two sets of pictures draws them."""

    def draw(self, scene, at, direction, gait, gone):
        """She with the stroller on a point of the ground, after so much ground; `gone` of None stands still."""
        _view, mirrored, way = DIRECTIONS[direction]
        ahead = self.offset(direction)
        there = (at[0] + ahead[0], at[1] + ahead[1])
        oval(scene, at, HER_SHADOW)
        oval(scene, there, STROLLER_SHADOW)
        her = (self.her(direction, gait, gone), at)
        stroller = (self.stroller(direction, gone), there)
        # The one further up the screen is drawn first; level, the stroller is drawn over her.
        for (picture, anchor, size), foot in (stroller, her) if way[1] < 0.0 else (her, stroller):
            stand(scene, picture, foot, anchor, mirrored, size)


HER_SHADOW, STROLLER_SHADOW = (9.0, 3.6), (12.0, 4.8)


class Today(Pair):
    """Today's pictures, picked and placed as `Stroller` picks and places them."""

    name = "Today"

    @functools.cache
    def picture(self, name):
        return Image.open(ART / f"rig/{name}.png").convert("RGBA")

    def her(self, direction, _gait, gone):
        pose = "c"
        if gone is not None:
            pose = "acbc"[math.floor(gone * 0.09 / (math.tau / 4.0)) % 4]
        picture = self.picture(f"mother_{DIRECTIONS[direction][0]}_{pose}")
        return picture, (picture.width / 2, picture.height), picture.size

    def stroller(self, direction, _gone):
        picture = self.picture(f"pram_{DIRECTIONS[direction][0]}")
        size = (picture.width * 7 / 6, picture.height * 7 / 6)
        return picture, (size[0] / 2, size[1]), size

    def cycle(self, _direction, _gait):
        return math.tau / 0.09

    def slide(self, _direction, _gait):
        return None

    def offset(self, direction):
        """`Stroller.pram_draw_offset()`."""
        x, y = DIRECTIONS[direction][2]
        return x * 24.0, y * (9.0 if y > 0.0 else 17.0) * 0.7 + (8.0 * x * x * y * y if y < 0.0 else 0.0)


class Modelled(Pair):
    """The Blender pair. A frame follows the ground covered as the camera sees it.

    The game's ground is drawn flat, so a pixel walked north or south is 1.56 of the model's: for the
    standing foot to keep its spot the cycle is shorter there. With a `rate`, in cycles a second, she
    steps as often in every direction instead, and the standing foot slides by what is left over. The
    nearest frame is drawn.
    """

    def __init__(self, folder, name="Modelled", rate=None):
        self.folder, self.name, self.rate = folder, name, rate
        self.report = json.loads((folder / "report.json").read_text())
        self.frames = len(next(self.report[gait] for gait in ("walk", "run") if gait in self.report)["frames"])
        self.wheel_frames = len(list(folder.glob(f"stroller_side_*@{SCALE}x.png")))

    @functools.cache
    def picture(self, name, size, times=1):
        whole = Image.open(self.folder / f"{name}@{SCALE}x.png").convert("RGBa")
        return whole.resize((size[0] * times, size[1] * times), MEAN).convert("RGBA")

    def cycle(self, direction, gait):
        """The game's pixels one cycle covers in a direction."""
        return SPEED[gait] / self.rate if self.rate else self.unslid(direction, gait)

    def unslid(self, direction, gait):
        """The cycle in which the standing foot keeps its spot."""
        return self.report[gait]["checks"][DIRECTIONS[direction][0]]["cycle on screen"]

    def slide(self, direction, gait):
        """How far a foot slides while it stands, in the game's pixels, the way she goes."""
        return (self.cycle(direction, gait) - self.unslid(direction, gait)) * self.report[gait]["stands"] / 8.0

    def her(self, direction, gait, gone):
        view = DIRECTIONS[direction][0]
        size, anchor = (tuple(pair) for pair in self.report["her canvas"][view])
        if gone is None:
            return self.picture(f"mother_stand_{view}_0", size), anchor, size
        frame = math.floor(gone / self.cycle(direction, gait) * self.frames + 0.5) % self.frames
        return self.picture(f"mother_{gait}_{view}_{frame}", size), anchor, size

    def stroller(self, direction, gone):
        view, _mirrored, (across, down) = DIRECTIONS[direction]
        size, anchor = (tuple(pair) for pair in self.report["stroller canvas"][view])
        turned = (gone or 0.0) * math.hypot(across, down / DOWN) / self.report["wheel repeats after"]
        frame = math.floor(turned * self.wheel_frames + 0.5) % self.wheel_frames
        return self.picture(f"stroller_{view}_{frame}", size), anchor, size

    def offset(self, direction):
        view, mirrored, _way = DIRECTIONS[direction]
        x, y = self.report["offsets"][view]
        return (-x if mirrored else x), y


@functools.cache
def paving(size, corner=(0, 0)):
    """A piece of the sidewalk, its size in the game's pixels, at the size on screen."""
    ground = Image.new("RGBA", size)
    tile = Image.open(PAVING).convert("RGBA")
    for x in range(-(corner[0] % TILE), size[0], TILE):
        for y in range(-(corner[1] % TILE), size[1], TILE):
            lay(ground, tile, (x, y))
    return ground.resize((size[0] * ZOOM, size[1] * ZOOM), HARD)


def bare(picture):
    return Image.frombytes("L", picture.size, picture.tobytes())


def save_gif(path, frames, ms, samples):
    """Writes a clip in one palette, each frame holding only the pixels that changed."""
    sheet = Image.new("RGB", (max(s.width for s in samples), sum(s.height for s in samples)))
    for i, sample in enumerate(samples):
        sheet.paste(sample, (0, sum(s.height for s in samples[:i])))
    colors = sheet.quantize(200, dither=Image.Dither.NONE).getpalette()[:600]
    for code in (INK, PAPER):
        colors += [int(code[i : i + 2], 16) for i in (1, 3, 5)]
    table = colors + [0] * (768 - len(colors))
    palette = Image.new("P", (1, 1))
    palette.putpalette(colors + colors[:3] * (256 - len(colors) // 3))
    flat = [bare(frame.quantize(palette=palette, dither=Image.Dither.NONE)) for frame in frames]
    clear = Image.new("L", flat[0].size, 255)
    made = []
    for i, frame in enumerate(flat):
        if i:
            changed = ImageChops.difference(frame, flat[i - 1]).point([0] + [255] * 255)
            frame = Image.composite(frame, clear, changed)
        whole = Image.frombytes("P", frame.size, frame.tobytes())
        whole.putpalette(table)
        made.append(whole)
    made[0].save(path, save_all=True, append_images=made[1:], duration=ms, loop=0, transparency=255, disposal=1, optimize=False)
    print(f"{path.name}: {made[0].width}x{made[0].height}, {len(made)} frames, {path.stat().st_size / 1024:.0f} KB")


# The piece of sidewalk each direction is crossed on, where she sets out, and how far she goes. She sets
# out and arrives out of sight, so a clip repeats without a jump.
PIECES = {
    "east": ((116, 60), (-48, 51), 214),
    "west": ((116, 60), (164, 51), 214),
    "south": ((44, 104), (22, -34), 196),
    "north": ((44, 104), (22, 164), 196),
    "south-east": ((88, 88), (-36, -14), 206),
    "south-west": ((88, 88), (124, -14), 206),
    "north-east": ((88, 88), (-36, 132), 206),
    "north-west": ((88, 88), (124, 132), 206),
}
SPEED = {"walk": WALK_SPEED, "run": RUN_SPEED}


def clip(path, rows, gait, times, title, ms, words=None):
    """A clip of sidewalks crossed at the game's speed. `rows` are rows of lanes, each a pair and a direction."""
    margin, gap, head = 12, 8, 22
    size = {d: tuple(v * ZOOM * times for v in PIECES[d][0]) for d in PIECES}
    # A lane is at least as wide as its words.
    lane = {d: max(size[d][0], 232 if words else 112) for d in PIECES}
    wide = max(sum(lane[d] + gap for _pair, d in row) for row in rows) - gap
    heights = [max(size[d][1] for _pair, d in row) for row in rows]
    ground = Image.new("RGB", (wide + 2 * margin, 34 + sum(head + h + gap for h in heights) + 4), PAPER)
    pen = ImageDraw.Draw(ground)
    pen.text((margin, 8), title, font=ImageFont.load_default(17), fill=INK)
    spots, y = [], 34
    for row, high in zip(rows, heights, strict=True):
        x = margin
        for pair, direction in row:
            pen.text((x, y), (words or {}).get((pair, direction), f"{pair.name}, {direction}"), font=ImageFont.load_default(14), fill=INK)
            spots.append((pair, direction, (x, y + head)))
            x += lane[direction] + gap
        y += head + high + gap
    step = SPEED[gait] * ms / 1000.0
    frames = []
    for n in range(math.ceil(max(PIECES[d][2] for _pair, d, _spot in spots) / step)):
        page = ground.copy()
        for pair, direction, spot in spots:
            piece, start, _far = PIECES[direction]
            scene = paving(piece).copy()
            # The whole figure is put on one pixel of the screen, so that no part of it trembles against another.
            way = DIRECTIONS[direction][2]
            at = [round((s + w * step * n) * ZOOM) / ZOOM for s, w in zip(start, way, strict=True)]
            pair.draw(scene, at, direction, gait, step * n)
            page.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(page)
    save_gif(path, frames, ms, [frames[len(frames) * k // 8] for k in (2, 3, 4, 5)])


def clips(out, today, modelled):
    """Both pairs walking and running: all eight directions at the size on screen, and each enlarged."""
    words = {"walk": "Walking", "run": "Running"}
    for gait, word in words.items():
        for name, lines in (
            ("straight", (("east", "west"), ("south", "north"))),
            ("diagonal", (("south-east", "south-west"), ("north-east", "north-west"))),
        ):
            rows = [[(pair, d) for d in line for pair in (today, modelled)] for line in lines]
            clip(out / f"{word.lower()}-on-screen-{name}.gif", rows, gait, 1, f"{word}, at the size on screen", 40)
        for direction in DIRECTIONS:
            rows = [[(today, direction)], [(modelled, direction)]]
            if direction not in ("east", "west"):
                rows = [[(today, direction), (modelled, direction)]]
            # North and south the pictures follow each other faster than 25 a second.
            ms = 30 if direction in ("south", "north") else 40
            clip(out / f"{word.lower()}-{direction}.gif", rows, gait, 2, f"{word}, enlarged twice", ms)


# ---------------------------------------------------------------- the stills ---

VIEW_WORDS = {
    "side": "Side (east; mirrored for west)",
    "front_diagonal": "Front diagonal (south-east; mirrored for south-west)",
    "front": "Front (south)",
    "back_diagonal": "Back diagonal (north-east; mirrored for north-west)",
    "back": "Back (north)",
}
EASTWARD = {"side": "east", "front_diagonal": "south-east", "front": "south", "back_diagonal": "north-east", "back": "north"}
# How much of the sidewalk a picture of the pair takes in a sheet, and where she stands on it.
CELLS = {
    "side": ((72, 54), (22, 47)),
    "front_diagonal": ((56, 76), (19, 48)),
    "front": ((30, 76), (15, 48)),
    "back_diagonal": ((56, 76), (19, 64)),
    "back": ((30, 76), (15, 64)),
}
LEGS = {
    "walk": ["heel down", "weight down", "legs pass", "push off"],
    "run": ["foot down", "weight down", "push off", "in the air"],
}


def standing_sheet(path, today, modelled):
    """Her standing, in the five views: the modelled pair large, then both pairs at the size on screen."""
    times, margin, gap = 8, 24, 12
    at = {"side": (14, 50), "front_diagonal": (14, 50), "front": (15, 50), "back_diagonal": (14, 66), "back": (15, 66)}
    wide = {"side": 62, "front_diagonal": 50, "front": 30, "back_diagonal": 50, "back": 30}
    high = 80
    page = Image.new("RGB", (2 * margin + sum(wide.values()) * times + 4 * gap, 100 + high * times + 60 + 2 * high * ZOOM + 90), PAPER)
    pen = ImageDraw.Draw(page)
    writer(28)(pen, (margin, 14), "Standing, in the five views the game draws")
    writer(17, SOFT)(pen, (margin, 52), f"Large ({times} times the game's picture), then at the size on screen: the modelled pair above, today's below.")
    x = margin
    for view, across in wide.items():
        large = Image.new("RGBA", (across * times, high * times), "#9f8d78")
        size, anchor = modelled.report["her canvas"][view]
        low, middle = modelled.report["stroller canvas"][view]
        ahead = modelled.report["offsets"][view]
        her = modelled.picture(f"mother_stand_{view}_0", tuple(size), times), [at[view][i] - anchor[i] for i in (0, 1)]
        its = modelled.picture(f"stroller_{view}_0", tuple(low), times), [at[view][i] + ahead[i] - middle[i] for i in (0, 1)]
        for picture, corner in (its, her) if view.startswith("back") else (her, its):
            lay(large, picture, (corner[0] * times, corner[1] * times))
        writer(17)(pen, (x, 78), VIEW_WORDS[view].split(" (")[0])
        page.paste(large.convert("RGB"), (x, 100))
        for row, pair in enumerate((modelled, today)):
            scene = paving((across, high)).copy()
            pair.draw(scene, at[view], EASTWARD[view], "walk", None)
            y = 100 + high * times + 34 + row * (high * ZOOM + 28)
            writer(14, SOFT)(pen, (x, y - 18), pair.name)
            page.paste(scene.convert("RGB"), (x, y))
        x += across * times + gap
    keep(page, path)


def rates_clip(path, pairs):
    """Her walking east and north beside today's, each pair with another number of steps a second."""
    words = [{}, {}]
    for row, direction in zip(words, ("east", "north"), strict=True):
        for pair in pairs:
            rate = WALK_SPEED / pair.cycle(direction, "walk")
            slide = pair.slide(direction, "walk")
            told = "" if slide is None else f"; foot slides {slide:.0f} px"
            row[pair, direction] = f"{pair.name}: {rate:.1f} cycles/s{told}"
    rows = [list(row) for row in words]
    clip(path, rows, "walk", 1, "Walking east and north, at the size on screen. A cycle is two steps; the foot slides in each step.", 40, words[0] | words[1])


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def cell(pair, view, gait, gone):
    size, at = CELLS[view]
    scene = paving(size).copy()
    pair.draw(scene, at, EASTWARD[view], gait, gone)
    return scene


def keep(page, path):
    page.quantize(256, kmeans=3, dither=Image.Dither.NONE).save(path, optimize=True)
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def frames_sheet(path, gait, today, modelled):
    """Every picture of one gait in every view: today's three and the eight modelled ones, twice enlarged and not."""
    title, plain, small = writer(28), writer(18), writer(14, SOFT)
    margin, times, gap = 24, 2, 6
    modelled_at = margin + 3 * (72 * ZOOM * times // 2 + gap) + 24
    width = modelled_at + 8 * (72 * ZOOM * times + gap) + margin
    page = Image.new("RGB", (width, 4000), PAPER)
    pen = ImageDraw.Draw(page)
    word = {"walk": "walking", "run": "running"}[gait]
    title(pen, (margin, 14), f"Every picture of her {word}: today's three at the left, the eight modelled ones at the right")
    note = "Today's at the size on screen, the modelled ones enlarged twice and at the size on screen. Today she runs on the walk's pictures."
    plain(pen, (margin, 52), note)
    y = 92
    for view, words in VIEW_WORDS.items():
        high = CELLS[view][0][1]
        old, new = today.her(EASTWARD[view], gait, None)[2], modelled.her(EASTWARD[view], gait, None)[2]
        canvas = f"each picture {new[0]} by {new[1]} pixels, the smallest that holds all of hers; today's {old[0]} by {old[1]}"
        plain(pen, (margin, y), f"{words}: {canvas}")
        y += 26
        for i, (name, gone) in enumerate((("leg A ahead", 1.0), ("together", None), ("leg B ahead", 36.0))):
            x = margin + i * (72 * ZOOM * times // 2 + gap)
            small(pen, (x, y), name)
            page.paste(cell(today, view, gait, gone).convert("RGB"), (x, y + 18))
        stride = modelled.cycle(EASTWARD[view], gait) / 8.0
        for i in range(8):
            x = modelled_at + i * (72 * ZOOM * times + gap)
            small(pen, (x, y), f"{i + 1}: {'lighter' if i < 4 else 'darker'} leg, {LEGS[gait][i % 4]}")
            made = cell(modelled, view, gait, i * stride).convert("RGB")
            page.paste(made.resize((made.width * times, made.height * times), HARD), (x, y + 18))
        y += 18 + high * ZOOM * times + 14
        small(pen, (modelled_at, y - 8), "The same eight at the size on screen")
        for i in range(8):
            made = cell(modelled, view, gait, i * stride).convert("RGB")
            page.paste(made, (modelled_at + i * (made.width + gap), y + 12))
        y += 12 + high * ZOOM + 22
    keep(page.crop((0, 0, width, y)), path)


def stroller_sheet(path, today, modelled):
    """The stroller apart from her, in every view: today's, and the modelled one through half a turn of its wheels."""
    title, plain, small = writer(26), writer(17), writer(14, SOFT)
    margin, times, gap = 24, 2, 8
    wide, high = 52 * ZOOM * times, 52 * ZOOM * times
    page = Image.new("RGB", (2 * margin + 5 * (wide + gap), 88 + 5 * (high + 34)), PAPER)
    pen = ImageDraw.Draw(page)
    title(pen, (margin, 14), "The stroller, a picture of its own")
    plain(pen, (margin, 50), "Today's one picture a view at the left; the modelled one as its wheels turn half round.")
    y = 84
    for view, words in VIEW_WORDS.items():
        direction = EASTWARD[view]
        old, new = today.stroller(direction, 0.0)[0].size, modelled.stroller(direction, 0.0)[2]
        canvas = f"{new[0]} by {new[1]} pixels; today's {old[0]} by {old[1]}, drawn 7/6 as large"
        small(pen, (margin, y), f"{words}: {canvas}")
        stretch = math.hypot(DIRECTIONS[direction][2][0], DIRECTIONS[direction][2][1] / DOWN)
        turn = modelled.report["wheel repeats after"] / stretch
        for i in range(5):
            scene = paving((52, 52)).copy()
            pair, gone = (today, 0.0) if i == 0 else (modelled, (i - 1) * turn / modelled.wheel_frames)
            picture, anchor, size = pair.stroller(direction, gone)
            low = 46 if i == 0 else 46 - (9 if view != "side" else 6)
            oval(scene, (26, low if i else 44), STROLLER_SHADOW)
            stand(scene, picture, (26, low), anchor, False, size)
            made = scene.convert("RGB").resize((wide, high), HARD)
            page.paste(made, (margin + i * (wide + gap), y + 20))
        y += high + 34
    keep(page, path)


def tinted(picture, code):
    """The picture multiplied by a coat color, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def street_still(path, today, modelled, svg, others):
    """Both pairs standing on one sidewalk among today's walkers, the modelled pedestrian and the modelled car."""
    size = (300, 7 * TILE)
    scene = paving(size).copy()
    rows = {4: "sidewalk_kerb_s", 5: "road", 6: "road"}
    for row, name in rows.items():
        tile = Image.open(ART / f"tiles/{name}.png").convert("RGBA").resize((TILE * ZOOM, TILE * ZOOM), HARD)
        for x in range(0, size[0], TILE):
            lay(scene, tile, (x * ZOOM, row * TILE * ZOOM))
    frames = Image.open(others / "frames_by_hand.png").convert("RGBA")

    def pedestrian(row, frame, coat):
        """One picture of the modelled pedestrian's page: the coat's eight pictures, then the trim's."""
        spots = [((part * 8 + frame) * 26, row * 42) for part in (0, 1)]
        coat_layer, trim = (frames.crop((x, y, x + 26, y + 42)) for x, y in spots)
        made = tinted(coat_layer, coat)
        made.alpha_composite(trim)
        return made, (13, 35)

    def walker(view, frame, coat):
        made = tinted(Image.open(svg / f"walker_{view}_body{frame}@1x.png").convert("RGBA"), coat)
        made.alpha_composite(Image.open(svg / f"walker_{view}_trim{frame}@1x.png").convert("RGBA"))
        return made, (9, 38)

    things = [
        (walker("side", "_b", "7d6a5b"), (118, 58), False),
        (walker("front", "", "59636e"), (146, 62), False),
        (walker("back_diagonal", "", "94806a"), (24, 118), True),
        (pedestrian(0, 0, "6b7a8c"), (180, 58), True),
        (pedestrian(2, 2, "8a7d6b"), (262, 112), False),
        (pedestrian(1, 4, "4f5b52"), (128, 122), False),
    ]
    for (_picture, _anchor), foot, _mirrored in things:
        oval(scene, foot, (7.0, 2.8))
    pairs = [(today, "east", (34, 60)), (modelled, "east", (212, 58)), (today, "south-east", (58, 100)), (modelled, "south-east", (176, 98))]
    drawn = [(foot[1], lambda a=a: stand(scene, a[0][0], a[1], a[0][1], a[2])) for a in things for foot in (a[1],)]
    drawn += [(at[1], lambda p=p, d=d, at=at: p.draw(scene, at, d, "walk", None)) for p, d, at in pairs]
    for _y, draw in sorted(drawn, key=lambda each: each[0]):
        draw()
    for view, x in (("side", 70), ("front_diagonal", 214)):
        car = Image.open(others / f"car_{view}.png").convert("RGBA")
        for end in (-1.0, 1.0):
            oval(scene, (x + 11.0 * end, 208 if view == "side" else 206 + 5 * end), (8.0, 6.0))
        stand(scene, car, (x, 210), (car.width / 2, car.height - (0 if view == "side" else 2)), False)
    large = scene.resize((scene.width * 2, scene.height * 2), HARD)
    margin, head = 24, 64
    page = Image.new("RGB", (large.width + 2 * margin, head + large.height + 16 + scene.height + margin), PAPER)
    pen = ImageDraw.Draw(page)
    writer(24)(pen, (margin, 8), "Standing among today's walkers, the modelled pedestrian and the modelled car")
    writer(16, SOFT)(pen, (margin, 38), "Enlarged twice, and below at the size on screen. The modelled pair has no standing picture: it is the one where the legs pass.")
    page.paste(large.convert("RGB"), (margin, head))
    page.paste(scene.convert("RGB"), (margin, head + large.height + 16))
    for words, x, y in (("today's", 34, 64), ("today's", 58, 106), ("modelled", 216, 64), ("modelled", 180, 112)):
        at = (margin + x * ZOOM * 2, head + y * ZOOM * 2)
        pen.text(at, words, font=ImageFont.load_default(16), fill="#ffffff", stroke_width=2, stroke_fill=INK, anchor="mt")
    keep(page, path)


def keep_frames(out, modelled):
    """Every modelled picture on three pages, a row a view: her walk, her run and the stroller's wheels.

    Each stands in a cell as wide and as high as the widest and highest view, at its top left.
    `frames_` holds them at the game's size and `large_` at six times it.
    """
    for name, canvases, count in (("walk", "her canvas", 8), ("run", "her canvas", 8), ("stroller", "stroller canvas", 4)):
        sizes = {view: tuple(modelled.report[canvases][view][0]) for view in VIEW_WORDS}
        wide, high = (max(size[i] for size in sizes.values()) for i in (0, 1))
        for word, times in (("frames", 1), ("large", 6)):
            page = Image.new("RGBA", (count * wide * times, len(sizes) * high * times))
            for row, (view, size) in enumerate(sizes.items()):
                for i in range(count):
                    stem = f"stroller_{view}_{i}" if name == "stroller" else f"mother_{name}_{view}_{i}"
                    page.paste(modelled.picture(stem, size, times), (i * wide * times, row * high * times))
            file = out / f"{word}_{name}.png"
            page.save(file, optimize=True)
            print(f"{file.name}: {page.width}x{page.height}, {file.stat().st_size / 1024:.0f} KB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder mother.py wrote to")
    parser.add_argument("--svg", type=Path, help="today's walkers rendered at 1x")
    parser.add_argument("--others", type=Path, help="the modelled car and pedestrian at the game's size")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    parser.add_argument("--look", action="store_true", help="only her standing, one side view clip and the walk at three rates")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    today, modelled = Today(), Modelled(options.renders)
    if options.look:
        standing_sheet(options.out / "standing.png", today, modelled)
        rates = [Modelled(options.renders, "A", 1.3), Modelled(options.renders, "B", 1.7), Modelled(options.renders, "C")]
        rates_clip(options.out / "steps-a-second.gif", [today, *rates])
        clip(options.out / "side-view.gif", [[(today, "east")], [(rates[1], "east")]], "walk", 2, "Walking east, enlarged twice", 40, {(rates[1], "east"): "Modelled, 1.7 cycles a second"})
        return
    keep_frames(options.out, modelled)
    for gait in ("walk", "run"):
        frames_sheet(options.out / f"sheet-{gait}.png", gait, today, modelled)
    stroller_sheet(options.out / "sheet-stroller.png", today, modelled)
    street_still(options.out / "street.png", today, modelled, options.svg, options.others)
    if not options.stills:
        clips(options.out, today, modelled)


if __name__ == "__main__":
    main()
