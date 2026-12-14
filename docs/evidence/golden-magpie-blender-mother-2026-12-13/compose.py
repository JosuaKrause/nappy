"""Reduces the modelled mother and stroller to the game's size and shows them moving beside today's.

    uv run python compose.py --renders DIR --out DIR

Run from the repository root. `--renders` holds what `mother.py` wrote. Every scene is put together
at two pixels for each pixel of a picture, which is the size on screen (the camera's zoom).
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

    def offset(self, direction):
        """`Stroller.pram_draw_offset()`."""
        x, y = DIRECTIONS[direction][2]
        return x * 24.0, y * (9.0 if y > 0.0 else 17.0) * 0.7 + (8.0 * x * x * y * y if y < 0.0 else 0.0)


class Modelled(Pair):
    """The Blender pair. A frame follows the ground covered as the camera sees it.

    The game's ground is drawn flat, so a pixel walked north or south is 1.56 of the model's: the cycle
    is shorter there, and the standing foot keeps its spot. The nearest frame is drawn.
    """

    name = "Modelled"

    def __init__(self, folder):
        self.folder = folder
        self.report = json.loads((folder / "report.json").read_text())
        self.frames = len(next(self.report[gait] for gait in ("walk", "run") if gait in self.report)["frames"])
        self.wheel_frames = len(list(folder.glob(f"stroller_side_*@{SCALE}x.png")))

    @functools.cache
    def picture(self, name, size, times=1):
        whole = Image.open(self.folder / f"{name}@{SCALE}x.png").convert("RGBa")
        return whole.resize((size[0] * times, size[1] * times), MEAN).convert("RGBA")

    def cycle(self, direction, gait):
        """The game's pixels one cycle covers in a direction."""
        return self.report[gait]["checks"][DIRECTIONS[direction][0]]["cycle on screen"]

    def her(self, direction, gait, gone):
        view = DIRECTIONS[direction][0]
        size, anchor = (tuple(pair) for pair in self.report["her canvas"][view])
        frame = STANDING if gone is None else math.floor(gone / self.cycle(direction, gait) * self.frames + 0.5) % self.frames
        return self.picture(f"mother_{gait}_{view}_{frame}", size), anchor, size

    def stroller(self, direction, gone):
        view, _mirrored, (across, down) = DIRECTIONS[direction]
        size, anchor = (tuple(pair) for pair in self.report["stroller canvas"][view])
        turned = (gone or 0.0) * math.hypot(across, down / DOWN) / self.report["spoke to spoke"]
        frame = math.floor(turned * self.wheel_frames + 0.5) % self.wheel_frames
        return self.picture(f"stroller_{view}_{frame}", size), anchor, size

    def offset(self, direction):
        view, mirrored, _way = DIRECTIONS[direction]
        x, y = self.report["offsets"][view]
        return (-x if mirrored else x), y


# The walk's picture that stands in for standing still: the legs pass.
STANDING = 2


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


# The piece of sidewalk each direction is crossed on, and where she sets out. She sets out and arrives
# out of sight, so a clip repeats without a jump.
PIECES = {
    "east": ((150, 64), (-50, 54), 250),
    "west": ((150, 64), (200, 54), 250),
    "south": ((52, 130), (26, -36), 226),
    "north": ((52, 130), (26, 200), 226),
    "south-east": ((120, 112), (-40, -8), 240),
    "south-west": ((120, 112), (160, -8), 240),
    "north-east": ((120, 112), (-40, 148), 240),
    "north-west": ((120, 112), (160, 148), 240),
}


def clip(path, pairs, directions, gait, columns, times, title, ms=40, slowed=1.0):
    """A clip of each pair crossing a sidewalk in each direction, `columns` lanes to a row."""
    lanes = [(pair, direction) for direction in directions for pair in pairs]
    margin, gap, head = 12, 8, 22
    wide = max(PIECES[d][0][0] for d in directions) * ZOOM * times
    high = max(PIECES[d][0][1] for d in directions) * ZOOM * times
    rows = math.ceil(len(lanes) / columns)
    ground = Image.new("RGB", (2 * margin + columns * (wide + gap) - gap, 34 + rows * (head + high + gap) + 4), PAPER)
    pen = ImageDraw.Draw(ground)
    pen.text((margin, 8), title, font=ImageFont.load_default(17), fill=INK)
    spots = []
    for i, (pair, direction) in enumerate(lanes):
        x, y = margin + i % columns * (wide + gap), 34 + i // columns * (head + high + gap)
        pen.text((x, y), f"{pair.name}, {direction}", font=ImageFont.load_default(15), fill=INK)
        spots.append((x, y + head))
    step = {"walk": WALK_SPEED, "run": RUN_SPEED}[gait] * ms / 1000.0 / slowed
    frames = []
    for n in range(math.ceil(max(PIECES[d][2] for d in directions) / step)):
        page = ground.copy()
        for spot, (pair, direction) in zip(spots, lanes, strict=True):
            size, start, _far = PIECES[direction]
            way = DIRECTIONS[direction][2]
            scene = paving(size).copy()
            # The whole figure is put on one pixel of the screen, so that no part of it trembles against another.
            at = [round((s + w * step * n) * ZOOM) / ZOOM for s, w in zip(start, way, strict=True)]
            pair.draw(scene, at, direction, gait, step * n)
            page.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(page)
    save_gif(path, frames, ms, [frames[len(frames) * k // 8] for k in (2, 3, 4, 5)])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder mother.py wrote to")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--first-look", action="store_true", help="only the side view, walking")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    pairs = (Today(), Modelled(options.renders))
    if options.first_look:
        clip(options.out / "first-look-side.gif", pairs, ("east",), "walk", 1, 2, "Walking east, enlarged twice", ms=40)


if __name__ == "__main__":
    main()
