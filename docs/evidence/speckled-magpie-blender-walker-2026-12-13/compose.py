"""Reduces the modelled walker's pictures and shows it walking beside today's.

    uv run python compose.py --svg DIR --renders DIR --cars DIR --out DIR

Run from the repository root. `--svg` holds today's walker and the buildings' walls and roofs as
`tools/svg-preview.sh --scale 1` writes them. `--renders` holds the large pictures: `by_hand` and
`library`, the two walks, each with a `_6` and a `_4` beside it for the side view in fewer frames,
and `shadows`. `--cars` holds the modelled car's pictures at the game's size. It writes the frames at
the game's size, the clips and the two sheets.
"""

import argparse
import functools
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

TILE = 32
PAVING = Path("art/illustrated/svg-transfer/tiles/sidewalk.png")
# One of `Palette.COATS`, `Palette.SHADOW` and `WalkerLook.GAIT_RATE`.
COAT = "6b7a8c"
SHADOW = (0, 0, 0, 56)
# `BuildingShadows.BUILDING_SHADOW_ALPHA`, and the first of `Palette`'s roofs with its wall, 0.42 darker.
BUILDING_SHADE = 56
ROOF, WALL = "c2a179", "715d46"
GAIT_RATE = 0.09
# The canvas and the anchor of `walker.py`, and those of today's walker.
CANVAS, ANCHOR, SCALE = (26, 42), (13, 35), 16
TODAY_ANCHOR = (9, 38)
DOWN = math.sin(math.radians(40.0))
INK, SOFT, PAPER = "#1c1a1e", "#4a464f", "#f2efe9"

# The direction walked, the view it draws, whether the view is mirrored, and its way on the map
# (`WalkerLook.VIEW_BY_SECTOR`).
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


def tinted(picture, code):
    """The picture multiplied by a coat color, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def reduced(path, size):
    """The large render at the game's size: each pixel the mean of the block it covers, weighted by alpha."""
    return Image.open(path).convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")


class Today:
    """Today's walker: two pictures a view, swapped by the ground covered as `gait_frame_at()` does."""

    anchor = TODAY_ANCHOR

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, view, frame):
        end = "_b" if frame else ""
        body = Image.open(self.folder / f"walker_{view}_body{end}@1x.png").convert("RGBA")
        made = tinted(body, COAT)
        made.alpha_composite(Image.open(self.folder / f"walker_{view}_trim{end}@1x.png").convert("RGBA"))
        return made

    def at(self, direction, gone):
        view, _mirrored, _way = DIRECTIONS[direction]
        return self.picture(view, 1 if math.sin(2.0 * GAIT_RATE * gone) > 0.0 else 0)


class Modelled:
    """The Blender walker. Its frame follows the ground covered as the camera sees it.

    The game's ground is drawn flat, so a pixel walked north or south is 1.56 of the model's: the cycle
    is shorter there, and the standing foot keeps its spot. The nearest frame is drawn, so a foot is
    never further from its spot than half a frame's ground.
    """

    anchor = ANCHOR

    def __init__(self, folder, frames=8):
        self.folder, self.frames = folder, frames

    @functools.cache
    def layer(self, view, name, frame):
        return reduced(self.folder / f"walker_{view}_{name}_{frame}@{SCALE}x.png", CANVAS)

    @functools.cache
    def picture(self, view, frame):
        made = tinted(self.layer(view, "body", frame), COAT)
        made.alpha_composite(self.layer(view, "trim", frame))
        return made

    def frame(self, direction, gone):
        _view, _mirrored, (across, down) = DIRECTIONS[direction]
        cycle = math.pi / GAIT_RATE / math.hypot(across, down / DOWN)
        return math.floor(gone / cycle * self.frames + 0.5) % self.frames

    def at(self, direction, gone):
        return self.picture(DIRECTIONS[direction][0], self.frame(direction, gone))


def oval(scene, centre, half):
    """A shadow as the game casts one: a level oval, smooth at its rim."""
    fine = 8
    (x, y), (across, down) = centre, half
    left, top = math.floor(x - across) - 1, math.floor(y - down) - 1
    size = (math.ceil(2 * across) + 3, math.ceil(2 * down) + 3)
    mask = Image.new("L", (size[0] * fine, size[1] * fine))
    box = [(x - across - left) * fine, (y - down - top) * fine, (x + across - left) * fine, (y + down - top) * fine]
    ImageDraw.Draw(mask).ellipse(box, fill=SHADOW[3])
    shadow = Image.new("RGBA", size, SHADOW[:3])
    shadow.putalpha(mask.resize(size, Image.Resampling.BOX))
    lay(scene, shadow, (left, top))


def lay(scene, picture, corner):
    """The picture over the scene, cut off at the scene's edges."""
    x, y = corner
    box = (max(0, -x), max(0, -y), min(picture.width, scene.width - x), min(picture.height, scene.height - y))
    if box[0] < box[2] and box[1] < box[3]:
        scene.alpha_composite(picture.crop(box), (max(0, x), max(0, y)))


def stand(scene, picture, foot, anchor, mirrored=False):
    if mirrored:
        picture = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    lay(scene, picture, (math.floor(foot[0] + 0.5) - anchor[0], math.floor(foot[1] + 0.5) - anchor[1]))


@functools.cache
def paving(size):
    ground = Image.new("RGBA", size)
    tile = Image.open(PAVING).convert("RGBA")
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            ground.paste(tile, (x, y))
    return ground


def grown(scene, times):
    """The scene with hard pixels, as the game's camera enlarges it (twice on screen)."""
    return scene.resize((scene.width * times, scene.height * times), Image.Resampling.NEAREST).convert("RGB")


def bare(picture):
    return Image.frombytes("L", picture.size, picture.tobytes())


def palette_of(page, figures, shares=(80, 47)):
    """The clip's one palette: so many colors for the walkers and so many for the page round them."""
    sheet = Image.new("RGB", (sum(f.width for f in figures), max(f.height for f in figures)), "#9e8c78")
    x = 0
    for figure in figures:
        sheet.paste(figure, (x, 0), figure)
        x += figure.width
    colors = []
    for picture, share in zip((sheet, page), shares, strict=True):
        colors += picture.quantize(share, dither=Image.Dither.NONE).getpalette()[: share * 3]
    made = Image.new("P", (1, 1))
    made.putpalette(colors + colors[:3] * (256 - len(colors) // 3))
    return made, colors


def save_gif(path, frames, ms, figures):
    """Writes a clip in one palette, each frame holding only the pixels that changed."""
    palette, table = palette_of(frames[0], figures)
    table += [0] * (768 - len(table))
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
    made[0].save(
        path, save_all=True, append_images=made[1:], duration=ms, loop=0, transparency=255, disposal=1, optimize=False
    )
    print(f"{path.name}: {made[0].width}x{made[0].height}, {len(made)} frames, {path.stat().st_size / 1024:.0f} KB")


class Shadows:
    """The rendered shadows of one length, of the walker or of the car."""

    def __init__(self, folder, thing, length):
        report = json.loads((folder / "shadows.json").read_text())[f"{thing}_{length}"]
        self.folder, self.name = folder, f"{thing}_shadow_{length}"
        self.canvas, self.anchor = tuple(report["canvas"]), tuple(report["anchor"])

    @functools.cache
    def picture(self, which):
        shape = reduced(self.folder / f"{self.name}_{which}@{SCALE}x.png", self.canvas)
        made = Image.new("RGBA", self.canvas, SHADOW[:3])
        made.putalpha(shape.getchannel("A").point([round(a * SHADOW[3] / 255) for a in range(256)]))
        return made


def walker_on(scene, figure, direction, gone, at, shadows=None):
    """One walker and its shadow on the scene."""
    if shadows is None:
        oval(scene, at, (7.0, 2.8))
    else:
        stand(scene, shadows.picture(f"{direction}_{figure.frame(direction, gone)}"), at, shadows.anchor)
    _view, mirrored, _way = DIRECTIONS[direction]
    stand(scene, figure.at(direction, gone), at, figure.anchor, mirrored)


# How a walker crosses its piece of sidewalk: the piece's size, where the walker sets out, how far it
# goes in one frame of the clip on each axis, and the frames it is on its way. It sets out and arrives
# out of sight, so the clip repeats without a jump.
PATHS = {
    "east": ((88, 64), (-14, 41), 2, 59),
    "west": ((88, 64), (102, 41), 2, 59),
    "south": ((40, 84), (20, -8), 2, 66),
    "north": ((40, 84), (20, 122), 2, 66),
    "south-east": ((80, 80), (-16, 2), 2, 57),
    "south-west": ((80, 80), (96, 2), 2, 57),
    "north-east": ((80, 80), (-16, 114), 2, 57),
    "north-west": ((80, 80), (96, 114), 2, 57),
}
FRAME_MS = 40


def crossing(figure, direction, frame, shadows=None, slowed=1):
    """A piece of sidewalk with the walker as far along it as the frame says."""
    size, start, step, _frames = PATHS[direction]
    _view, _mirrored, way = DIRECTIONS[direction]
    across, down = (round(w / max(abs(w) for w in way)) * step * frame / slowed for w in way)
    scene = paving(size).copy()
    at = (start[0] + across, start[1] + down)
    walker_on(scene, figure, direction, math.hypot(across, down), at, shadows)
    return scene


def clip(path, lanes, columns, times, figures, title, slowed=1):
    """A clip of several lanes, each (its words, figure, direction, shadows), `columns` of them to a row.

    `slowed` is how many frames of the clip the walkers take for one frame's ground.
    """
    label, margin, gap, head = ImageFont.load_default(15), 12, 8, 22
    sizes = [PATHS[direction][0] for _words, _figure, direction, _shadows in lanes]
    wide, high = max(w for w, _h in sizes) * times, max(h for _w, h in sizes) * times
    rows = math.ceil(len(lanes) / columns)
    ground = Image.new(
        "RGB", (2 * margin + columns * (wide + gap) - gap, 34 + rows * (head + high + gap) + margin // 2), PAPER
    )
    pen = ImageDraw.Draw(ground)
    pen.text((margin, 8), title, font=ImageFont.load_default(17), fill=INK)
    spots = []
    for i, (words, _figure, _direction, _shadows) in enumerate(lanes):
        x, y = margin + i % columns * (wide + gap), 34 + i // columns * (head + high + gap)
        pen.text((x, y), words, font=label, fill=INK)
        spots.append((x, y + head))
    frames = []
    for frame in range(slowed * max(PATHS[direction][3] for _words, _figure, direction, _shadows in lanes)):
        page = ground.copy()
        for spot, (_words, figure, direction, shadows) in zip(spots, lanes, strict=True):
            page.paste(grown(crossing(figure, direction, frame, shadows, slowed), times), spot)
        frames.append(page)
    save_gif(path, frames, FRAME_MS if slowed == 1 else 60, figures)


def clips(out, figures, fewer, shadows):
    """Every moving picture. `figures` are today's walker and the two walks, by their words."""
    today, hand, library = figures.values()

    def sample(views):
        return [f.picture(v, n) for v in views for f in (today, hand) for n in (range(2) if f is today else (0, 2, 5))]

    groups = {
        "east-west": ("east", "west"),
        "south-north": ("south", "north"),
        "south-east-south-west": ("south-east", "south-west"),
        "north-east-north-west": ("north-east", "north-west"),
    }
    for name, group in groups.items():
        # Six narrow lanes stand in one row, so their words are short ones.
        narrow = name == "south-north"
        lanes = [
            (f"{words.removesuffix(' walk')}, {way}", figure, way, None)
            for way in group
            for words, figure in figures.items()
        ]
        views = sorted({DIRECTIONS[way][0] for way in group})
        clip(out / f"walk-{name}.gif", lanes, 6 if narrow else 3, 3, sample(views), "Enlarged three times")
    for name, group in (
        ("straight", ("east", "west", "south", "north")),
        ("diagonal", ("south-east", "south-west", "north-east", "north-west")),
    ):
        lanes = [(f"{words}, {way}", figure, way, None) for words, figure in figures.items() for way in group]
        views = sorted({DIRECTIONS[way][0] for way in group})
        clip(out / f"walk-on-screen-{name}.gif", lanes, 4, 2, sample(views), "At the size on screen")
    # One pixel every sixty milliseconds is a third of the other clips' speed.
    lanes = [(words, figure, "east", None) for words, figure in figures.items() if figure is not today]
    clip(out / "walk-slow.gif", lanes, 2, 5, sample(["side"]), "Slowed to a third, enlarged five times", slowed=2)
    lanes = [
        (f"{words}, {count} pictures", figure, "east", None)
        for words, runs in fewer.items()
        for count, figure in runs.items()
    ]
    clip(out / "walk-fewer-pictures.gif", lanes, 3, 3, sample(["side"]), "The same walks in fewer pictures")
    ways = ("east", "north-west")
    lanes = [
        (f"{words}, {way}", library, way, kind)
        for way in ways
        for words, kind in (("Today's oval", None), ("Short", shadows["short"]), ("Long", shadows["long"]))
    ]
    clip(out / "walk-shadows.gif", lanes, 3, 3, sample(["side", "back_diagonal"]), "The shadows, walking")


VIEW_WORDS = {
    "side": "Side (east; mirrored for west)",
    "front_diagonal": "Front diagonal (south-east; mirrored for south-west)",
    "front": "Front (south)",
    "back_diagonal": "Back diagonal (north-east; mirrored for north-west)",
    "back": "Back (north)",
}
# What the leg that stands does in each of the eight pictures; the lighter leg, the near one wherever
# one is nearer, stands in the first four.
DOES = ["heel down", "weight down", "legs pass", "push off"]


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def frames_sheet(path, figures):
    """Every picture of every view: today's two, then the eight of each walk, enlarged and on-screen size."""
    today, hand, library = figures.values()
    title, plain, small = writer(26), writer(17), writer(14, SOFT)
    margin, times, cell = 24, 4, (26, 42)
    wide, high = cell[0] * times, cell[1] * times
    left = margin + 2 * wide + 24
    width = left + 8 * wide + 24 + 8 * cell[0] * 2 + margin
    block = 28 + 2 * (high + 6) + 10
    page = Image.new("RGB", (width, 128 + len(VIEW_WORDS) * block + margin), PAPER)
    pen = ImageDraw.Draw(page)
    title(pen, (margin, 14), "Every picture of the walk: today's two, and the eight of each modelled walk")
    plain(
        pen,
        (margin, 50),
        "Coat and trim are separate pictures, put together in one coat color. The small ones are the size on screen.",
    )
    for i in range(8):
        x = left + i * wide + wide // 2
        small(pen, (x, 84), f"{i + 1}: {'lighter' if i < 4 else 'darker'} leg", "ma")
        small(pen, (x, 102), DOES[i % 4], "ma")
    small(pen, (margin + wide, 84), "Today", "ma")
    small(pen, (margin + wide, 102), "feet apart, feet passing", "ma")
    y = 128
    for view, words in VIEW_WORDS.items():
        plain(pen, (margin, y + 2), words)
        plain(pen, (left + 8 * wide, y + 2), "upper row: posed by hand; lower row: Quaternius", "ra")
        y += 28
        for row, walk in enumerate((hand, library)):
            top = y + row * (high + 6)
            strip = paving((8 * cell[0], cell[1])).copy()
            for i in range(8):
                at = (i * cell[0] + ANCHOR[0], ANCHOR[1])
                oval(strip, at, (7.0, 2.8))
                stand(strip, walk.picture(view, i), at, ANCHOR)
            page.paste(grown(strip, times), (left, top))
            page.paste(grown(strip, 2), (left + 8 * wide + 24, top + high - 2 * cell[1]))
        strip = paving((2 * cell[0], cell[1])).copy()
        for i in range(2):
            at = (i * cell[0] + ANCHOR[0], ANCHOR[1] + 3)
            oval(strip, at, (7.0, 2.8))
            stand(strip, today.picture(view, i), at, TODAY_ANCHOR)
        page.paste(grown(strip, times), (margin, y))
        page.paste(grown(strip, 2), (margin, y + high + 6))
        y += block - 28
    page.quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


AROUND = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
# The car's empty rows under its drawing (`CarLook.CANVAS_BOTTOM_MARGIN`).
CAR_EMPTY = {"side": 0, "front": 2, "back": 2, "front_diagonal": 2, "back_diagonal": 2}


def car_ovals(scene, foot, way):
    """`GroundShape.paired_shadow_ovals()` for the crowd car: one oval for each pair of wheels."""
    from_centre, to_side = 11.0, 15.0
    half = (abs(way[1]) * to_side + abs(way[0]) * from_centre * 0.6, to_side * 0.4)
    for end in (-1.0, 1.0):
        behind = (way[1] * from_centre * end - abs(way[1]) * from_centre) * 0.6
        oval(scene, (foot[0] + way[0] * from_centre * end, foot[1] + behind), half)


SHADOW_KINDS = [
    ("Today", "Today: ovals", None),
    ("Short", "Rendered, short: falls a fifth of the height to the west and as far to the south", "short"),
    ("Long", "Rendered, long: falls half the height to the west and as far to the south", "long"),
]
CELLS = {"walker": (48, 64), "car": (80, 72)}


def set_down(scene, thing, direction, at, length, walk, cars, renders):
    """One walker or car with the ground under its middle at `at`, over today's oval or its rendered shadow."""
    view, mirrored, way = DIRECTIONS[direction]
    shadows = Shadows(renders / "shadows", thing, length) if length else None
    if thing == "walker":
        if shadows:
            stand(scene, shadows.picture(f"{direction}_0"), at, shadows.anchor)
        else:
            oval(scene, at, (7.0, 2.8))
        stand(scene, walk.picture(view, 0), at, ANCHOR, mirrored)
        return
    car = Image.open(cars / f"car_{view}.png").convert("RGBA")
    if shadows:
        # A car's picture stands on its lowest row; the ground under its middle lies higher.
        under = json.loads((renders / "shadows" / "shadows.json").read_text())["car_ground"][view]
        stand(scene, shadows.picture(direction), (at[0], at[1] - under), shadows.anchor)
    else:
        car_ovals(scene, at, way)
    stand(scene, car, at, (car.width // 2, car.height - CAR_EMPTY[view]), mirrored)


def shadow_strip(thing, directions, length, walk, cars, renders):
    """One thing in a row of directions, over today's ovals or over its rendered shadow."""
    wide, high = CELLS[thing]
    strip = paving((len(directions) * wide, high)).copy()
    left, down = (30, 41) if thing == "walker" else (46, 52)
    for i, direction in enumerate(directions):
        set_down(strip, thing, direction, (i * wide + left, down), length, walk, cars, renders)
    return strip


def building_shadow(scene, at, across, high):
    """The shadow the game gives a building, by the rules of `BuildingShadows`: the tile to its west and to its
    south is dark, and the southern row ends on the diagonal at its eastern end."""
    (x, y), wide = at, across * TILE
    foot = y + high * TILE
    shade = Image.new("L", scene.size, 0)
    pen = ImageDraw.Draw(shade)
    pen.rectangle((x - TILE, y + TILE, x - 1, foot + TILE - 1), fill=BUILDING_SHADE)
    pen.rectangle((x, foot, x + wide - TILE - 1, foot + TILE - 1), fill=BUILDING_SHADE)
    for row in range(TILE):
        pen.line((x + wide - TILE, foot + row, x + wide - 1 - row, foot + row), fill=BUILDING_SHADE)
    black = Image.new("RGBA", scene.size, SHADOW[:3])
    black.putalpha(shade)
    lay(scene, black, (0, 0))


def building(scene, at, across, high, svg):
    """A building of one row of roof over plain walls, from the game's own tiles."""

    def lays(name, color, i, row):
        cell = Image.open(svg / f"{name}@1x.png").convert("RGBA")
        lay(scene, tinted(cell, color) if color else cell, (at[0] + i * TILE, at[1] + row * TILE))

    for i in range(across):
        lays("roof", ROOF, i, 0)
        lays("roof_edge_n", "", i, 0)
        lays("roof_edge_s", "", i, 0)
        for row in range(1, high):
            lays("wall", WALL, i, row)
        lays("wall_base", "", i, high - 1)
    lays("roof_edge_w", "", 0, 0)
    lays("roof_edge_e", "", across - 1, 0)


def under_one_light(length, walk, cars, renders, svg):
    """A building, and round it the walker and the car in all eight directions, over one length of shadow.

    Two more walkers pass so close to the building that their shadows reach it, and the building,
    drawn last, lies over them.
    """
    scene = paving((512, 208)).copy()
    at, across, high = (40, 56), 4, 3
    building_shadow(scene, at, across, high)
    for direction, foot in (("west", (112, 50)), ("south", (181, 104))):
        set_down(scene, "walker", direction, foot, length, walk, cars, renders)
    for i, direction in enumerate(AROUND):
        set_down(scene, "walker", direction, (212 + i * 40, 42), length, walk, cars, renders)
        spot = (238 + i % 4 * 76, 116 + i // 4 * 70)
        set_down(scene, "car", direction, spot, length, walk, cars, renders)
    building(scene, at, across, high, svg)
    return scene


def shadow_sheet(path, walk, cars, renders, svg):
    """The walker and the car in all eight directions, over today's ovals and over both rendered shadows."""
    title, plain, small = writer(26), writer(18), writer(15, SOFT)
    margin, times = 24, 4
    width = 2 * margin + 8 * CELLS["walker"][0] * times
    page = Image.new("RGB", (width, 8000), PAPER)
    pen = ImageDraw.Draw(page)
    title(pen, (margin, 14), "Shadows: today's ovals, and shadows rendered from the models")
    small(
        pen,
        (margin, 52),
        "The light stands to the north-east, as for the game's buildings, so every shadow falls as far west as south, "
        "whichever way the figure faces. Color and strength are today's.",
    )
    y = 88
    for word, _words, length in SHADOW_KINDS[1:]:
        plain(
            pen, (margin, y), f"One light: a building with the shadow the game gives it, and the {word.lower()} shadows"
        )
        y += 28
        scene = grown(under_one_light(length, walk, cars, renders, svg), 3)
        page.paste(scene, (margin, y))
        y += scene.height + 18
    for thing, name in (("walker", "The pedestrian, as a heel comes down"), ("car", "The parked car")):
        plain(pen, (margin, y), f"{name}: at the size on screen")
        y += 28
        for word, _words, length in SHADOW_KINDS:
            strip = shadow_strip(thing, AROUND, length, walk, cars, renders)
            page.paste(grown(strip, 2), (margin, y))
            plain(pen, (margin + strip.width * 2 + 12, y + strip.height), word, "lm")
            y += strip.height * 2 + 6
        y += 14
        for _word, words, length in SHADOW_KINDS:
            plain(pen, (margin, y), f"{words}, enlarged")
            y += 28
            for row in [AROUND] if thing == "walker" else [AROUND[:4], AROUND[4:]]:
                strip = shadow_strip(thing, row, length, walk, cars, renders)
                page.paste(grown(strip, times), (margin, y))
                for i, direction in enumerate(row):
                    at = (margin + i * CELLS[thing][0] * times + 8, y + 6)
                    font = ImageFont.load_default(16)
                    pen.text(at, direction, font=font, fill="#ffffff", stroke_width=2, stroke_fill=INK)
                y += strip.height * times + 6
            y += 12
    page = page.crop((0, 0, width, y + 8))
    page.quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def keep_frames(out, figures):
    """Every picture of both walks on a page of each walk, a row a view.

    `frames_` holds the coat's eight pictures and then the trim's, at the game's size; `large_` the two
    put together in one coat color, at eight times it.
    """
    for name, figure in (("by_hand", figures["Hand-posed walk"]), ("library", figures["Quaternius walk"])):
        page = Image.new("RGBA", (16 * CANVAS[0], len(VIEW_WORDS) * CANVAS[1]))
        for row, view in enumerate(VIEW_WORDS):
            for part, layer in enumerate(("body", "trim")):
                for i in range(8):
                    page.paste(figure.layer(view, layer, i), ((part * 8 + i) * CANVAS[0], row * CANVAS[1]))
        page.save(out / f"frames_{name}.png", optimize=True)
        cell = (CANVAS[0] * 8, CANVAS[1] * 8)
        page = Image.new("RGBA", (8 * cell[0], len(VIEW_WORDS) * cell[1]))
        for row, view in enumerate(VIEW_WORDS):
            for i in range(8):
                whole = tinted(reduced(figure.folder / f"walker_{view}_body_{i}@{SCALE}x.png", cell), COAT)
                whole.alpha_composite(reduced(figure.folder / f"walker_{view}_trim_{i}@{SCALE}x.png", cell))
                page.paste(whole, (i * cell[0], row * cell[1]))
        page.save(out / f"large_{name}.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument(
        "--svg", type=Path, required=True, help="today's walker and the buildings' walls and roofs at 1x"
    )
    parser.add_argument("--renders", type=Path, required=True, help="the folder of the large pictures")
    parser.add_argument("--cars", type=Path, required=True, help="the modelled car at the game's size")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    renders = options.renders
    figures = {
        "Today": Today(options.svg),
        "Hand-posed walk": Modelled(renders / "by_hand"),
        "Quaternius walk": Modelled(renders / "library"),
    }
    fewer = {
        words: {8: figures[words], **{n: Modelled(renders / f"{name}_{n}", n) for n in (6, 4)}}
        for words, name in (("Hand-posed walk", "by_hand"), ("Quaternius walk", "library"))
    }
    shadows = {length: Shadows(renders / "shadows", "walker", length) for length in ("short", "long")}
    keep_frames(options.out, figures)
    frames_sheet(options.out / "frames-sheet.png", figures)
    shadow_sheet(options.out / "shadows-sheet.png", figures["Quaternius walk"], options.cars, renders, options.svg)
    clips(options.out, figures, fewer, shadows)


if __name__ == "__main__":
    main()
