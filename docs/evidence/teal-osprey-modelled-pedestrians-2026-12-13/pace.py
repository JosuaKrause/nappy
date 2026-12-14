"""Shows the modelled pedestrian walking beside today's at three speeds, one cycle every 54 pixels of ground.

    uv run python pace.py --svg DIR --pictures DIR --out DIR

Run from the repository root. `--svg` holds today's walker as `tools/svg-preview.sh --scale 1` writes
it, `--pictures` the modelled ones as `walkers.py` writes them. The ground, the tint, the ovals and the
GIF writer are `compose.py`'s of the trial (speckled-magpie), which this script runs from its own folder
and does not copy.
"""

import argparse
import functools
import importlib.util
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TRIAL = Path(__file__).resolve().parent.parent / "speckled-magpie-blender-walker-2026-12-13" / "compose.py"
# The ground one cycle (two steps) covers, the same in every direction: 92 px a second at the 1.7
# cycles a second the player picked for the mother.
CYCLE = 54.0
# `Tuning.PEDESTRIAN_SPEED`, its two ends and its middle.
SPEEDS = [("usual", 60.0), ("slowest", 46.0), ("fastest", 74.0)]
WAYS = ("east", "north", "south-east")
# A clip's frame, in milliseconds, and how long a walker takes over its piece of sidewalk, in seconds.
FRAME_MS, CROSSING = 40, 2.0
TIMES = 3


def trial():
    spec = importlib.util.spec_from_file_location("trial_compose", TRIAL)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


compose = trial()


class Modelled(compose.Modelled):
    """The modelled walker, its picture picked by the ground covered, however it is headed."""

    def __init__(self, folder, walk):
        super().__init__(folder)
        self.walk = walk

    def layer(self, view, name, frame):
        return Image.open(self.folder / f"walker_{view}_{name}_{self.walk}_{frame}.png").convert("RGBA")

    def frame(self, _direction, gone):
        return math.floor(gone / CYCLE * self.frames + 0.5) % self.frames


def lane_of(direction, ground):
    """A piece of sidewalk a walker crosses in `ground` pixels, from out of sight to out of sight: its size
    and where the walker sets out."""
    if direction == "east":
        return (round(ground) - 28, 64), (-14.0, 44.0)
    if direction == "north":
        return (40, round(ground) - 44), (20.0, round(ground) - 44 + 36.0)
    across = round(ground * compose.HALF)
    return (across - 28, across - 44), (-14.0, -8.0)


@functools.cache
def enlarged(figure, direction, frame):
    view = compose.DIRECTIONS[direction][0]
    picture = figure.picture(view, frame)
    return picture.resize((picture.width * TIMES, picture.height * TIMES), Image.Resampling.NEAREST)


def crossing(figure, direction, gone, ground):
    """The sidewalk with the walker on it, enlarged, its place rounded to a pixel of the screen."""
    size, start = lane_of(direction, ground)
    way = compose.DIRECTIONS[direction][2]
    at = (start[0] + way[0] * gone, start[1] + way[1] * gone)
    scene = compose.paving(size).resize((size[0] * TIMES, size[1] * TIMES), Image.Resampling.NEAREST)
    foot = (round(at[0] * TIMES), round(at[1] * TIMES))
    compose.oval(scene, foot, (7.0 * TIMES, 2.8 * TIMES))
    if isinstance(figure, Modelled):
        frame = figure.frame(direction, gone)
    else:
        frame = 1 if math.sin(2.0 * compose.GAIT_RATE * gone) > 0.0 else 0
    corner = (foot[0] - figure.anchor[0] * TIMES, foot[1] - figure.anchor[1] * TIMES)
    compose.lay(scene, enlarged(figure, direction, frame), corner)
    return scene.convert("RGB")


def clip(path, figures, speed, words):
    """Three figures side by side, a row a direction, walking at one speed."""
    count = round(CROSSING * 1000 / FRAME_MS)
    ground = speed * CROSSING
    label, margin, gap, head = ImageFont.load_default(15), 12, 8, 22
    sizes = {way: lane_of(way, ground)[0] for way in WAYS}
    wide = max(w for w, _h in sizes.values()) * TIMES
    width = 2 * margin + len(figures) * (wide + gap) - gap
    height = 34 + sum(head + h * TIMES + gap for _w, h in sizes.values())
    page = Image.new("RGB", (width, height), compose.PAPER)
    pen = ImageDraw.Draw(page)
    pen.text((margin, 8), words, font=ImageFont.load_default(17), fill=compose.INK)
    lanes, y = [], 34
    for way in WAYS:
        for column, (name, figure) in enumerate(figures.items()):
            x = margin + column * (wide + gap)
            pen.text((x, y), f"{name}, {way}", font=label, fill=compose.INK)
            lanes.append(((x, y + head), figure, way))
        y += head + sizes[way][1] * TIMES + gap
    frames = []
    for i in range(count):
        made = page.copy()
        for spot, figure, way in lanes:
            made.paste(crossing(figure, way, ground * i / count, ground), spot)
        frames.append(made)
    views = [compose.DIRECTIONS[way][0] for way in WAYS]
    sample = [f.picture(v, n) for f in figures.values() for v in views for n in (0, 1)]
    compose.save_gif(path, frames, FRAME_MS, sample)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--svg", type=Path, required=True, help="today's walker at 1x")
    parser.add_argument("--pictures", type=Path, required=True, help="the modelled walker at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clips go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    figures = {
        "Today": compose.Today(options.svg),
        "Posed walk": Modelled(options.pictures, "by_hand"),
        "Library walk": Modelled(options.pictures, "library"),
    }
    for name, speed in SPEEDS:
        words = f"The {name} speed, {speed:.0f} pixels a second: {speed / CYCLE:.1f} walking cycles a second"
        clip(options.out / f"pace-2-{name}.gif", figures, speed, words)


if __name__ == "__main__":
    main()
