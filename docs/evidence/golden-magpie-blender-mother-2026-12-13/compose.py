"""Reduces the modelled mother and stroller to the game's size and shows them moving beside today's.

    uv run python compose.py --renders DIR --out DIR

Run from the repository root. `--renders` holds what `mother.py` wrote. Every scene is put together at two pixels for each pixel of
a picture, which is the size on screen (the camera's zoom).
"""

import argparse
import functools
import json
import math
from collections import Counter
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ART = Path("art/illustrated/svg-transfer")
TILE, ZOOM, SCALE = 32, 2, 16
PAVING = ART / "tiles/sidewalk.png"
CAR, PEDESTRIANS = "rosy-dolphin-blender-car-2026-12-13", Path("art/illustrated/crowd-walkers")
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
WALK_SPEED, RUN_SPEED = 92.0, 168.0  # `Tuning`
RATES = {"walk": 1.7, "run": 2.2}  # the new pair's cycles, of two steps each, a second
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"
HARD, MEAN = Image.Resampling.NEAREST, Image.Resampling.BOX

# The direction walked, the view it draws, whether the view is mirrored, and its way on the map. The new
# mother has a picture of her own in every direction; her stroller and both of today's are mirrored.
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

    mirrors_her = True

    def draw(self, scene, at, direction, gait, gone, shadows=True, facing=None):
        """She with the stroller on a point of the ground, after so much ground; `gone` of None stands still.

        `facing` is where she faces while she turns, where that is not yet the middle of the view drawn.
        """
        _view, mirrored, way = DIRECTIONS[direction]
        way = facing or way
        ahead = self.offset(direction, way)
        there = (at[0] + ahead[0], at[1] + ahead[1])
        if shadows:
            oval(scene, at, HER_SHADOW)
            oval(scene, there, STROLLER_SHADOW)
        her = (self.her(direction, gait, gone), at, mirrored and self.mirrors_her)
        stroller = (self.stroller(direction, gone), there, mirrored)
        # The one further up the screen is drawn first; level, the stroller is drawn over her.
        for (picture, anchor, size), foot, flipped in (stroller, her) if way[1] < 0.0 else (her, stroller):
            stand(scene, picture, foot, anchor, flipped, size)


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

    def offset(self, _direction, facing):
        """`Stroller.pram_draw_offset()`: it goes with where she faces and not with the view drawn."""
        x, y = facing
        return x * 24.0, y * (9.0 if y > 0.0 else 17.0) * 0.7 + (8.0 * x * x * y * y if y < 0.0 else 0.0)


class Modelled(Pair):
    """The Blender pair. A frame follows the ground covered, at `rates` cycles a second in every direction.

    Walking east the standing foot almost keeps its spot at that rate; in the others it slides by what is
    left over. The nearest frame is drawn. The stroller's offset goes with the view that is drawn, so that
    the bar is in her hands while `Stroller` still turns from one view to the next.
    """

    mirrors_her = False

    def __init__(self, folder, name="New", rates=None):
        self.folder, self.name, self.rates = folder, name, rates or RATES
        self.report = json.loads((folder / "report.json").read_text())
        self.frames = len(next(self.report[gait] for gait in ("walk", "run", "stand") if gait in self.report)["frames"])
        self.wheel_frames = len(list(folder.glob(f"stroller_side_*@{SCALE}x.png")))

    @functools.cache
    def picture(self, name, size, times=1):
        whole = Image.open(self.folder / f"{name}@{SCALE}x.png").convert("RGBa")
        return whole.resize((size[0] * times, size[1] * times), MEAN).convert("RGBA")

    def cycle(self, direction, gait):
        """The game's pixels one cycle covers in a direction."""
        return SPEED[gait] / self.rates[gait]

    def slide(self, direction, gait):
        """How far a foot slides while it stands, in the game's pixels."""
        way = DIRECTIONS[direction][2]
        on_screen = self.report[gait]["checks"][self.view_of(direction)]["cycle on screen"]
        left = [w * self.cycle(direction, gait) - v for w, v in zip(way, on_screen, strict=True)]
        return math.hypot(*left) * self.report[gait]["stands"] / 8.0

    def view_of(self, direction):
        view, mirrored, _way = DIRECTIONS[direction]
        return f"{view}_west" if mirrored else view

    def her(self, direction, gait, gone, times=1):
        view = self.view_of(direction)
        size, anchor = (tuple(pair) for pair in self.report["her canvas"][view])
        if gone is None:
            return self.picture(f"mother_stand_{view}_0", size, times), anchor, size
        frame = math.floor(gone / self.cycle(direction, gait) * self.frames + 0.5) % self.frames
        return self.picture(f"mother_{gait}_{view}_{frame}", size, times), anchor, size

    def stroller(self, direction, gone, times=1):
        view = DIRECTIONS[direction][0]
        size, anchor = (tuple(pair) for pair in self.report["stroller canvas"][view])
        turned = (gone or 0.0) / self.report["wheel repeats after"]
        frame = math.floor(turned * self.wheel_frames + 0.5) % self.wheel_frames
        return self.picture(f"stroller_{view}_{frame}", size, times), anchor, size

    def offset(self, direction, _facing):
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


CLOSE = 14  # how far any pixel of a clip may be from the picture it was made from, in its worst channel, of 255


def apart(one, other):
    return max(abs(a - b) for a, b in zip(one, other, strict=True))


def palette_for(frames):
    """So few colors that every color of the frames has one near it, as a palette picture.

    The colors are the frames' own, the most frequent first, and a color is taken in when none taken before is
    near it. A palette that shares its colors out by how many pixels want them, as Pillow's own does, spends
    them on the large things: the gray of a shoe, six pixels of it, then comes out in the brown of the paving.
    """
    seen = Counter()
    for frame in frames:
        for times, color in frame.getcolors(frame.width * frame.height):
            seen[color] += times
    taken = []
    for color, _times in sorted(seen.items(), key=lambda each: (-each[1], each[0])):
        if all(apart(color, other) > CLOSE - 6 for other in taken):
            taken.append(color)
    if len(taken) > 255:
        raise SystemExit(f"a clip needs {len(taken)} colors and may have 255")
    made = Image.new("P", (1, 1))
    made.putpalette([v for color in taken for v in color] + list(taken[0]) * (256 - len(taken)))
    made.info["colors"] = len(taken)
    return made


def in_few_colors(frames, palette, name):
    """The frames in the palette's colors, every pixel of them held against the frame it came from."""
    flat = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    far, most = 0, 0
    for frame, made in zip(frames, flat, strict=True):
        red, green, blue = ImageChops.difference(frame, made.convert("RGB")).split()
        counts = ImageChops.lighter(ImageChops.lighter(red, green), blue).histogram()
        far += sum(counts[CLOSE + 1 :])
        most = max(most, max(n for n, count in enumerate(counts) if count))
    print(f"{name}: {palette.info['colors']} colors; the pixel furthest from its picture is {most} of 255 away")
    if far:
        raise SystemExit(f"{name}: {far} pixels are more than {CLOSE} of 255 from the pictures")
    return flat


def save_clip(path, frames, ms):
    """Writes a clip in one palette as an animated WebP: with the whole ground moving a GIF is four times as large."""
    flat = [frame.convert("RGB") for frame in in_few_colors(frames, palette_for(frames), path.name)]
    flat[0].save(path, save_all=True, append_images=flat[1:], duration=ms, loop=0, lossless=True, quality=100, method=4)
    print(f"{path.name}: {flat[0].width}x{flat[0].height}, {len(flat)} frames, {sum(ms) / 1000} s, {path.stat().st_size / 1024:.0f} KB")


def save_gif(path, frames, ms):
    """Writes a clip in one palette, each frame holding only the pixels that changed. `ms` is one time or one a frame."""
    palette = palette_for(frames)
    table = palette.getpalette()
    flat = [bare(frame) for frame in in_few_colors(frames, palette, path.name)]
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


SPEED = {"walk": WALK_SPEED, "run": RUN_SPEED}
# How much of the sidewalk a clip shows round the pair, and where on it she stands.
PIECES = {
    "east": ((72, 56), (22, 50)),
    "west": ((72, 56), (50, 50)),
    "south": ((32, 66), (16, 48)),
    "north": ((32, 66), (16, 60)),
    "south-east": ((56, 66), (19, 48)),
    "south-west": ((56, 66), (37, 48)),
    "north-east": ((56, 66), (19, 60)),
    "north-west": ((56, 66), (37, 60)),
}
# A clip that follows the pair repeats after whole tiles of the paving and whole cycles of both pairs: the
# tiles passed along the streets and, in a diagonal, along each axis, then today's cycles and the new ones.
LOOP = {"walk": ((17, 12), 8, 10), "run": ((24, 17), 11, 10)}


@functools.cache
def three_tones(size):
    """The game's paving in three of its colors: its grain is most of what a clip weighs."""
    tile = Image.open(PAVING).convert("RGB").quantize(3, kmeans=3, dither=Image.Dither.NONE).convert("RGBA")
    ground = Image.new("RGBA", size)
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            lay(ground, tile, (x, y))
    return ground.resize((size[0] * ZOOM, size[1] * ZOOM), HARD)


def passing(size, gone):
    """The paving under somebody the view follows, after so much ground along each axis."""
    x, y = (round(v * ZOOM) % (TILE * ZOOM) for v in gone)
    return three_tones(tuple(v + TILE for v in size)).crop((x, y, x + size[0] * ZOOM, y + size[1] * ZOOM))


def following(path, rows, gait, times, title):
    """Both pairs held in the middle while the paving passes under them at the game's speed.

    `rows` are rows of lanes, each a pair and a direction. There is a frame for each of the new pair's
    pictures, and the last leads into the first. To meet after whole tiles today's pair is paced within 3 in
    100 of the game's and the new one within 1 in 100 of its own rate.
    """
    margin, gap, head = 10, 8, 20
    (straight, aslant), todays, news = LOOP[gait]
    size = {d: tuple(v * ZOOM * times for v in PIECES[d][0]) for d in PIECES}
    wide = max(sum(size[d][0] + gap for _pair, d in row) for row in rows) - gap
    ground = Image.new("RGB", (wide + 2 * margin, 30 + sum(head + max(size[d][1] for _pair, d in row) + 6 for row in rows)), PAPER)
    pen = ImageDraw.Draw(ground)
    pen.text((margin, 6), title, font=ImageFont.load_default(16), fill=INK)
    spots, y = [], 30
    for row in rows:
        x = margin
        for pair, direction in row:
            pen.text((x, y), f"{pair.name}, {direction}" if times > 1 else f"{pair.name}, {SHORT[direction]}", font=ImageFont.load_default(14), fill=INK)
            spots.append((pair, direction, (x, y + head)))
            x += size[direction][0] + gap
        y += head + max(size[d][1] for _pair, d in row) + 6
    count = news * modelled_frames(spots)
    seconds = straight * TILE / SPEED[gait]
    frames, shown = [], []
    for n in range(count):
        page = ground.copy()
        for pair, direction, spot in spots:
            piece, at = PIECES[direction]
            way = DIRECTIONS[direction][2]
            tiles = aslant if all(way) else straight
            gone = [math.copysign(tiles * TILE * n / count, v) if v else 0.0 for v in way]
            cycles = (todays if isinstance(pair, Today) else news) * n / count
            scene = passing(piece, gone)
            pair.draw(scene, at, direction, gait, cycles * pair.cycle(direction, gait))
            page.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(page)
        shown.append(10 * (round(100.0 * seconds * (n + 1) / count) - round(100.0 * seconds * n / count)))
    save_clip(path, frames, shown)


SHORT = {"east": "E", "west": "W", "south": "S", "north": "N", "south-east": "SE", "south-west": "SW", "north-east": "NE", "north-west": "NW"}


def modelled_frames(spots):
    return next(pair.frames for pair, _direction, _spot in spots if isinstance(pair, Modelled))


# The eight views in the order she turns through them, clockwise on the screen, as `EightDirection` counts them.
ROUND = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
TURN_SPEED = 12.0  # `Stroller.FACING_TURN_SPEED`, radians a second
SWITCH = 27.5  # `EightDirection`: how far past a view's middle, in degrees, the next is drawn


def turning(path, pairs, times=2):
    """Both pairs turning once round on the spot, at the game's own speed from view to view."""
    piece, at = (94, 80), (47, 56)
    margin, gap, head = 12, 8, 60
    wide, high = (v * ZOOM * times for v in piece)
    ground = Image.new("RGB", (2 * wide + gap + 2 * margin, head + high + margin), PAPER)
    for n, pair in enumerate(pairs):
        ImageDraw.Draw(ground).text((margin + n * (wide + gap), 34), pair.name, font=ImageFont.load_default(18), fill=INK)
    frames, shown = [], []

    def show(words, direction, gone, facing, ms):
        page = ground.copy()
        ImageDraw.Draw(page).text((margin, 8), words, font=ImageFont.load_default(18), fill=INK)
        for n, pair in enumerate(pairs):
            scene = three_tones(piece).copy()
            pair.draw(scene, at, direction, "walk", gone, facing=facing)
            page.paste(scene.resize((wide, high), HARD).convert("RGB"), (margin + n * (wide + gap), head))
        frames.append(page)
        shown.append(ms)

    ms = 20
    step = math.degrees(TURN_SPEED * ms / 1000.0)
    for n in range(len(ROUND)):
        show(f"Turning on the spot: {ROUND[n]}", ROUND[n], None, None, 800)
        for k in range(1, math.ceil(45.0 / step)):
            facing = math.radians(45.0 * n + k * step)
            drawn = ROUND[(n + (k * step > SWITCH)) % len(ROUND)]
            show(f"Turning on the spot: {drawn}", drawn, None, (math.cos(facing), math.sin(facing)), ms)
    save_gif(path, frames, shown)


def clips(out, today, modelled):
    """Both pairs walking and running in all eight directions, at the size on screen and enlarged."""
    words = {"walk": "Walking at 92 pixels a second", "run": "Running at 168 pixels a second"}
    halves = {"straight": ("east", "west", "south", "north"), "diagonal": ("south-east", "south-west", "north-east", "north-west")}
    for gait, word in words.items():
        for name, half in halves.items():
            rows = [[(pair, d) for d in half] for pair in (today, modelled)]
            following(out / f"{gait}-{name}.webp", rows, gait, 2, f"{word}, enlarged twice")
            following(out / f"{gait}-on-screen-{name}.webp", rows, gait, 1, f"{word}, on screen")


# ---------------------------------------------------------------- the stills ---

# The five views today's pictures have, by the direction that draws each unmirrored.
EASTWARD = {"side": "east", "front_diagonal": "south-east", "front": "south", "back_diagonal": "north-east", "back": "north"}
# How much of the sidewalk a picture of the pair takes in a sheet, and where she stands on it.
CELLS = {
    "east": ((72, 54), (22, 49)),
    "south-east": ((58, 72), (19, 50)),
    "south": ((30, 72), (15, 50)),
    "south-west": ((58, 72), (39, 50)),
    "west": ((72, 54), (50, 49)),
    "north-west": ((58, 72), (39, 64)),
    "north": ((30, 72), (15, 64)),
    "north-east": ((58, 72), (19, 64)),
}
LEGS = {
    "walk": ["heel down", "weight down", "legs pass", "push off"],
    "run": ["foot down", "weight down", "push off", "in the air"],
}


def alone(pair, view, times):
    """Her picture standing, without the stroller, cut to what is drawn, so many times the game's size."""
    if isinstance(pair, Today):
        picture = pair.her(EASTWARD[view], "walk", None)[0]
        picture = picture.resize((picture.width * times, picture.height * times), HARD)
    else:
        picture = pair.picture(f"mother_stand_{view}_0", tuple(pair.report["her canvas"][view][0]), times)
    solid = picture.getchannel("A").point([0] * 128 + [255] * 128)
    picture.putalpha(solid)
    return picture.crop(solid.getbbox())


def measured(pair, view, times=8):
    """Her proportions standing in a view, each as a share of her height. `None` where the view hides it."""
    picture = alone(pair, view, times)
    wide, high = picture.size
    pixels = [list(picture.crop((0, y, wide, y + 1)).get_flattened_data()) for y in range(high)]

    def coat(p):
        return p[3] and p[0] > 1.8 * p[1] and p[0] > 1.8 * p[2] and p[0] > 100

    def skin(p):
        return p[3] and p[0] > 180 and p[1] > 110

    def across(y, kind=lambda p: p[3]):
        at = [x for x, p in enumerate(pixels[min(high - 1, round(y))]) if kind(p)]
        return (max(at) - min(at) + 1) if at else 0

    solid = [sum(1 for p in row if p[3]) for row in pixels]
    red = [sum(1 for p in row if coat(p)) for row in pixels]
    top = next(y for y in range(high) if red[y] > 0.35 * solid[y] and y > 0.12 * high)
    hem = max(y for y in range(high) if red[y] > 0.35 * solid[y])
    hands = [y for y in range(round(top + 0.15 * high), hem) for p in pixels[y] if skin(p)]
    below = min(hem - 0.1 * high, max(hands) + 0.03 * high if hands else top + 0.6 * (hem - top))
    found = {
        "head": top,
        "shoulders": across(top + 0.075 * high),
        "waist": min(across(y, coat) for y in range(round(below), hem - round(0.03 * high))),
        "hem": max(across(y) for y in range(hem - round(0.05 * high), hem)),
        "coat length": hem - top,
        "both legs at the knee": across(0.79 * high),
        "both legs at the ankle": across(0.89 * high),
        "hands above the ground": high - sum(hands) / len(hands) if hands else None,
    }
    return {name: None if value is None else round(value / high, 2) for name, value in found.items()}


def laid_over(one, other):
    """Two pictures at one height on one ground line, the second moved sideways to where they share most.

    Returns both as masks, and the share of all they cover that both cover.
    """
    masks = [picture.getchannel("A") for picture in (one, other)]
    masks[1] = masks[1].resize((round(masks[1].width * masks[0].height / masks[1].height), masks[0].height), HARD)
    wide, high = max(m.width for m in masks) + 40, masks[0].height
    best = None
    for step in range(wide - masks[1].width):
        first, second = Image.new("L", (wide, high)), Image.new("L", (wide, high))
        first.paste(masks[0], (20, 0))
        second.paste(masks[1], (step, 0))
        both = ImageChops.multiply(first, second).histogram()[255]
        either = ImageChops.lighter(first, second).histogram()[255]
        if best is None or both / either > best[2]:
            best = first, second, both / either
    return best


def proportions(out, pairs):
    """Writes the proportions of every set of pictures, and how much of today's outline each covers."""
    today = pairs[0]
    table = {}
    for view in EASTWARD:
        table[view] = {pair.name: measured(pair, view) for pair in pairs}
        for pair in pairs[1:]:
            table[view][pair.name]["shared with today's"] = round(laid_over(alone(today, view, 8), alone(pair, view, 8))[2], 2)
    (out / "proportions.json").write_text(json.dumps(table, indent=1) + "\n")
    return table


GROUND = "#9f8d78"


def in_the_game(pair, direction, size, at, times):
    """The pair standing on a plain ground as the game draws it, so many times its size in hard pixels."""
    scene = Image.new("RGBA", tuple(v * ZOOM for v in size), GROUND)
    pair.draw(scene, at, direction, "walk", None, shadows=False)
    return scene.resize(tuple(v * times for v in size), HARD)


def enlarged(pair, direction, size, at, times, gait="walk", gone=None):
    """The model's render of the pair, so many times the game's size: finer than any picture the game draws."""
    _view, mirrored, way = DIRECTIONS[direction]
    large = Image.new("RGBA", tuple(v * times for v in size), GROUND)
    ahead = pair.offset(direction, way)
    her = (pair.her(direction, gait, gone, times), at, False)
    its = (pair.stroller(direction, gone, times), [a + o for a, o in zip(at, ahead, strict=True)], mirrored)
    for (picture, anchor, canvas), foot, flipped in (its, her) if way[1] < 0.0 else (her, its):
        shown = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flipped else picture
        across = canvas[0] - anchor[0] if flipped else anchor[0]
        lay(large, shown, (round((foot[0] - across) * times), round((foot[1] - anchor[1]) * times)))
    return large


# The piece of ground each direction has in a still, and where she stands on it.
STAND = {
    "east": ((60, 66), (12, 50)),
    "south-east": ((52, 66), (13, 48)),
    "south": ((27, 66), (13, 48)),
    "south-west": ((52, 66), (39, 48)),
    "west": ((60, 66), (48, 50)),
    "north-west": ((52, 66), (39, 60)),
    "north": ((27, 66), (13, 60)),
    "north-east": ((52, 66), (13, 60)),
}


# What a large row shows. The render is not a picture of the game, and its row says so.
RENDER, FINER = "Model's render", "The last row of large ones is the model's render, finer than anything the game draws."


def stacked(path, title, note, rows, pieces, times, on_screen=()):
    """Rows of large pictures, a column a direction, and under them pairs on the paving at the size on screen.

    A row is what its pictures are called, the pair, and how it is drawn. `pieces` has the ground each direction
    shows and where she stands on it.
    """
    margin, gap, high = 24, 10, next(iter(pieces.values()))[0][1]
    below = 84 + len(rows) * (high * times + 28)
    width = 2 * margin + sum(size[0] for size, _at in pieces.values()) * times + (len(pieces) - 1) * gap
    page = Image.new("RGB", (width, below + len(on_screen) * (high * ZOOM + 26) + (12 if on_screen else 0)), PAPER)
    pen = ImageDraw.Draw(page)
    writer(26)(pen, (margin, 8), title)
    writer(16, SOFT)(pen, (margin, 40), note)
    x = margin
    for direction, (size, at) in pieces.items():
        for n, (words, pair, drawn) in enumerate(rows):
            y = 84 + n * (high * times + 28)
            writer(16)(pen, (x, y - 20), f"{words}, {SHORT[direction]}")
            page.paste(drawn(pair, direction, size, at, times).convert("RGB"), (x, y))
        for n, (words, pair) in enumerate(on_screen):
            y = below + 12 + n * (high * ZOOM + 26)
            scene = paving(size).copy()
            pair.draw(scene, at, direction, "walk", None)
            writer(14, SOFT)(pen, (x, y - 18), f"{words}, {SHORT[direction]}")
            page.paste(scene.convert("RGB"), (x, y))
        x += size[0] * times + gap
    keep(page, path)


def standing_sheet(path, today, modelled):
    """Both pairs standing in the eight directions: the game's pictures, the model's render, and the size on screen."""
    rows = (("Today", today, in_the_game), ("New", modelled, in_the_game), (RENDER, modelled, enlarged))
    title = "Her and the stroller, standing, in the eight directions"
    note = f"Today and New are the game's pictures, 5 times as large. {FINER} Below, the size on screen."
    stacked(path, title, note, rows, STAND, 5, (("Today, on screen", today), ("New, on screen", modelled)))


def closer_sheet(path, today, modelled):
    """Her head and arms: today's, the new model's below it in the same pixels, and the model's render under that."""
    wide = {"east": (30, 10), "south-east": (34, 12), "south": (28, 14), "south-west": (34, 22), "west": (30, 20)}
    pieces = {direction: ((width, 34), (across, 48)) for direction, (width, across) in wide.items()}
    rows = (("Today", today, in_the_game), ("New", modelled, in_the_game), (RENDER, modelled, enlarged))
    note = f"Today and New are the game's pictures, 10 times as large. {FINER.replace(' of large ones', '')}"
    stacked(path, "Her head and her arms", note, rows, pieces, 10)


def angles_sheet(path, today, tried):
    """Her head at the game's size in all eight directions, a row for each angle it was tried at, today's first."""
    pieces = {d: ((20, 18), (10 if d in ("south", "north") else 8 if "east" in d else 12, 48)) for d in STAND}
    rows = [("Today", today, in_the_game), *((f"{each.report['head down']:g} degrees", each, in_the_game) for each in tried)]
    note = "Every row is the game's picture, 8 times as large. The baby's face is about 34 degrees under her eyes."
    stacked(path, "Her head turned down to the baby at different angles", note, rows, pieces, 8)


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def cell(pair, direction, gait, gone):
    size, at = CELLS[direction]
    scene = paving(size).copy()
    pair.draw(scene, at, direction, gait, gone)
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
    page = Image.new("RGB", (width, 6000), PAPER)
    pen = ImageDraw.Draw(page)
    word = {"walk": "walking", "run": "running"}[gait]
    title(pen, (margin, 14), f"Every picture of her {word}: today's three at the left, the eight modelled ones at the right")
    note = "Today's at the size on screen, the modelled ones enlarged twice and at the size on screen. Today she runs on the walk's pictures."
    plain(pen, (margin, 52), note)
    y = 92
    for direction, (size, _at) in CELLS.items():
        high = size[1]
        old, new = today.her(direction, gait, None)[2], modelled.her(direction, gait, None)[2]
        canvas = f"each picture {new[0]} by {new[1]} pixels, the smallest that holds all of hers; today's {old[0]} by {old[1]}"
        plain(pen, (margin, y), f"{direction.capitalize()}: {canvas}")
        y += 26
        for i, (name, gone) in enumerate((("leg A ahead", 1.0), ("together", None), ("leg B ahead", 36.0))):
            x = margin + i * (72 * ZOOM * times // 2 + gap)
            small(pen, (x, y), name)
            page.paste(cell(today, direction, gait, gone).convert("RGB"), (x, y + 18))
        stride = modelled.cycle(direction, gait) / 8.0
        for i in range(8):
            x = modelled_at + i * (72 * ZOOM * times + gap)
            small(pen, (x, y), f"{i + 1}: {'right' if i < 4 else 'left'} leg, {LEGS[gait][i % 4]}")
            made = cell(modelled, direction, gait, i * stride).convert("RGB")
            page.paste(made.resize((made.width * times, made.height * times), HARD), (x, y + 18))
        y += 18 + high * ZOOM * times + 14
        small(pen, (modelled_at, y - 8), "The same eight at the size on screen")
        for i in range(8):
            made = cell(modelled, direction, gait, i * stride).convert("RGB")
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
    for view, direction in EASTWARD.items():
        old, new = today.stroller(direction, 0.0)[0].size, modelled.stroller(direction, 0.0)[2]
        canvas = f"{new[0]} by {new[1]} pixels; today's {old[0]} by {old[1]}, drawn 7/6 as large"
        small(pen, (margin, y), f"{direction.capitalize()}: {canvas}")
        turn = modelled.report["wheel repeats after"]
        for i in range(5):
            scene = paving((52, 52)).copy()
            pair, gone = (today, 0.0) if i == 0 else (modelled, (i - 1) * turn / modelled.wheel_frames)
            picture, anchor, size = pair.stroller(direction, gone)
            low = 46 if i == 0 else 46 - (6 if view != "side" else 4)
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


def street_still(path, today, modelled, evidence):
    """Both pairs standing on one sidewalk among the crowd's pedestrians, with the modelled car on the road."""
    size = (300, 7 * TILE)
    scene = paving(size).copy()
    rows = {4: "sidewalk_kerb_s", 5: "road", 6: "road"}
    for row, name in rows.items():
        tile = Image.open(ART / f"tiles/{name}.png").convert("RGBA").resize((TILE * ZOOM, TILE * ZOOM), HARD)
        for x in range(0, size[0], TILE):
            lay(scene, tile, (x * ZOOM, row * TILE * ZOOM))

    def pedestrian(view, picture, coat):
        """One of the crowd's pictures, the coat tinted under the rest, and the ground point in it."""
        layers = [Image.open(PEDESTRIANS / f"walker_{view}_{part}_{picture}.png").convert("RGBA") for part in ("body", "trim")]
        made = tinted(layers[0], coat)
        made.alpha_composite(layers[1])
        return made, (13, 35)

    things = [
        (pedestrian("side", "library_0", "7d6a5b"), (118, 58), False),
        (pedestrian("front", "stand", "59636e"), (146, 62), False),
        (pedestrian("back_diagonal", "library_4", "94806a"), (24, 118), True),
        (pedestrian("side", "by_hand_0", "6b7a8c"), (180, 58), True),
        (pedestrian("front", "by_hand_2", "8a7d6b"), (262, 112), False),
        (pedestrian("front_diagonal", "by_hand_4", "4f5b52"), (128, 122), False),
    ]
    for (_picture, _anchor), foot, _mirrored in things:
        oval(scene, foot, (7.0, 2.8))
    pairs = [(today, "east", (34, 60)), (modelled, "east", (212, 58)), (today, "south-east", (58, 112)), (modelled, "south-east", (184, 110))]
    drawn = [(foot[1], lambda a=a: stand(scene, a[0][0], a[1], a[0][1], a[2])) for a in things for foot in (a[1],)]
    drawn += [(at[1], lambda p=p, d=d, at=at: p.draw(scene, at, d, "walk", None)) for p, d, at in pairs]
    for _y, draw in sorted(drawn, key=lambda each: each[0]):
        draw()
    for view, x in (("side", 70), ("front_diagonal", 214)):
        car = Image.open(evidence / CAR / f"car_{view}.png").convert("RGBA")
        for end in (-1.0, 1.0):
            oval(scene, (x + 11.0 * end, 208 if view == "side" else 206 + 5 * end), (8.0, 6.0))
        stand(scene, car, (x, 210), (car.width / 2, car.height - (0 if view == "side" else 2)), False)
    large = scene.resize((scene.width * 2, scene.height * 2), HARD)
    margin, head = 24, 64
    page = Image.new("RGB", (large.width + 2 * margin, head + large.height + 16 + scene.height + margin), PAPER)
    pen = ImageDraw.Draw(page)
    writer(24)(pen, (margin, 8), "Standing among the crowd's pedestrians, with the modelled car")
    writer(16, SOFT)(pen, (margin, 38), "Enlarged twice, and below at the size on screen.")
    page.paste(large.convert("RGB"), (margin, head))
    page.paste(scene.convert("RGB"), (margin, head + large.height + 16))
    for words, x, y in (("today's", 34, 64), ("today's", 58, 117), ("modelled", 216, 64), ("modelled", 184, 117)):
        at = (margin + x * ZOOM * 2, head + y * ZOOM * 2)
        pen.text(at, words, font=ImageFont.load_default(16), fill="#ffffff", stroke_width=2, stroke_fill=INK, anchor="mt")
    keep(page, path)


def check_faces(modelled):
    """Her head is the same pixels in every picture of a view, and this stops where one is not.

    Each picture is laid on the standing one by the eye nearer the camera. Her hair is compared down
    to the lids, and from them to the nose the face between and beside the eyes. Under and beside that her face is
    bowed into the collar, which moves with the rest of her and passes before the jaw.
    """
    most = 0
    for view, ((width, height), anchor) in modelled.report["her canvas"].items():
        heads = []
        for gait, views in modelled.report["eye"].items():
            for n, eye in enumerate(views[view]):
                x, y = (math.floor(a + e) for a, e in zip(anchor, eye, strict=True))
                picture = modelled.picture(f"mother_{gait}_{view}_{n}", (width, height)).convert("RGBa")
                left = x if view == "front" else x - 2  # from the front the other eye is three pixels to the right
                heads.append([picture.crop(box) for box in ((x - 6, y - 8, x + 7, y - 1), (left, y - 1, left + 5, y + 2))])
        for parts in heads:
            for part, first in zip(parts, heads[0], strict=True):
                most = max(most, *(high for _low, high in ImageChops.difference(part, first).getextrema()))
    print(f"her hair, eyes and nose, over all pictures of a view: no pixel differs by more than {most} of 255")
    if most > 4:
        raise SystemExit("her face changes from picture to picture")


def keep_frames(out, modelled):
    """Every modelled picture at the game's size on two pages, a row a view.

    Hers has her standing, then the eight of the walk and the eight of the run; the stroller's has its
    wheels through half a turn. Each stands at the top left of a cell as large as the largest picture.
    """
    gaits = [("stand", 0)] + [(gait, i) for gait in ("walk", "run") for i in range(8)]
    hers = {view: [f"mother_{gait}_{view}_{i}" for gait, i in gaits] for view in modelled.report["her canvas"]}
    its = {view: [f"stroller_{view}_{i}" for i in range(modelled.wheel_frames)] for view in modelled.report["stroller canvas"]}
    for name, canvases, rows in (("frames-mother", "her canvas", hers), ("frames-stroller", "stroller canvas", its)):
        sizes = {view: tuple(modelled.report[canvases][view][0]) for view in rows}
        wide, high = (max(size[i] for size in sizes.values()) for i in (0, 1))
        page = Image.new("RGBA", (len(next(iter(rows.values()))) * wide, len(sizes) * high))
        for row, (view, stems) in enumerate(rows.items()):
            for i, stem in enumerate(stems):
                page.paste(modelled.picture(stem, sizes[view]), (i * wide, row * high))
        file = out / f"{name}.png"
        page.save(file, optimize=True)
        print(f"{file.name}: {page.width}x{page.height}, {file.stat().st_size / 1024:.0f} KB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder mother.py wrote to")
    parser.add_argument("--evidence", type=Path, default=Path("docs/evidence"), help="where the folder of the modelled car is (docs/evidence)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    parser.add_argument("--angles", type=Path, nargs="+", default=[], help="renders of her standing with her head at other angles (mother.py --head-down), for a sheet of them")
    parser.add_argument("--before", type=Path, help="an earlier model's renders, for its proportions")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    today, modelled = Today(), Modelled(options.renders)
    closer_sheet(options.out / "head-and-arms.png", today, modelled)
    standing_sheet(options.out / "standing.png", today, modelled)
    if options.angles:
        tried = sorted([modelled, *(Modelled(folder) for folder in options.angles)], key=lambda each: each.report["head down"])
        angles_sheet(options.out / "head-angles.png", today, tried)
    proportions(options.out, [today, modelled, *([Modelled(options.before, "Before")] if options.before else [])])
    keep_frames(options.out, modelled)
    check_faces(modelled)
    for gait in ("walk", "run"):
        frames_sheet(options.out / f"sheet-{gait}.png", gait, today, modelled)
    stroller_sheet(options.out / "sheet-stroller.png", today, modelled)
    street_still(options.out / "street.png", today, modelled, options.evidence)
    for gait in ("walk", "run"):
        slides = {direction: round(modelled.slide(direction, gait), 1) for direction in DIRECTIONS}
        print(f"{gait}: a standing foot slides, in the game's pixels a step: {slides}")
    if not options.stills:
        turning(options.out / "turning.gif", (today, modelled))
        clips(options.out, today, modelled)


if __name__ == "__main__":
    main()
