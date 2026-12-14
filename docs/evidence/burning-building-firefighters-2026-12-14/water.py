"""Draws the water from the firefighters' hose up to a window, a loop of pictures.

    uv run python water.py --renders DIR

Run after `firefighter.py`, whose folder it reads where the water leaves the hose from and writes `water_<n>.png` to,
with `water.json` beside them: the canvas and where on it the end of the hose is. Where the first man stands and
which window he aims at is in `layout.json`.

The water has the colors and the dark blue line of the game's burst water main. It leaves the hose narrow, opens on its
way and breaks at the window. Everything that moves in it moves on by one of its own places in a loop, so the loop ends
where it began. Each picture is drawn twelve times as large and every pixel is the mean of its block, as a model's is.
"""

import argparse
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
FRAMES, FINE = 6, 12
LINE, SHADE, WATER, LIGHT = "#1f4460", "#6fb0d4", "#9fd3ea", "#e6f6fb"
ARC = 9.0  # how far the stream rises over the straight way
EDGE = 0.55


def reduced(picture):
    """Each pixel the mean of its block, weighted by alpha."""
    size = (picture.width // FINE, picture.height // FINE)
    return picture.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")


class Stream:
    def __init__(self, way):
        self.way = way
        self.chance = random.Random(7)
        self.drops = [
            (self.chance.uniform(0.25, 0.95), self.chance.random(), self.chance.uniform(0.7, 1.2)) for _ in range(10)
        ]
        self.burst = [
            (
                math.tau * (n + self.chance.uniform(-0.2, 0.2)) / 9.0,
                self.chance.uniform(5.5, 10.0),
                self.chance.random(),
            )
            for n in range(9)
        ]

    def at(self, t):
        return self.way[0] * t, self.way[1] * t - ARC * 4.0 * t * (1.0 - t)

    def across(self, t):
        (x0, y0), (x1, y1) = self.at(max(0.0, t - 0.01)), self.at(min(1.0, t + 0.01))
        long = math.hypot(x1 - x0, y1 - y0)
        return -(y1 - y0) / long, (x1 - x0) / long

    def half(self, t, phase, side):
        """How wide it is to one side: lumps of water ride along its edge."""
        ragged = 0.5 * math.sin(math.tau * (5.0 * t - phase) + 2.1 * side) + 0.3 * math.sin(
            math.tau * (9.0 * t - 2.0 * phase) + side
        )
        return 1.0 + 2.6 * t**1.4 + ragged * 1.5 * t

    def band(self, phase, first, last, low, high, grown=0.0):
        """The part of the stream between two shares of its width, -1 its upper edge and 1 its lower."""
        steps = [first + (last - first) * n / 60 for n in range(61)]
        edges = ([], [])
        for t in steps:
            (x, y), (ax, ay) = self.at(t), self.across(t)
            for edge, share in zip(edges, (low, high), strict=True):
                off = share * self.half(t, phase, math.copysign(1.0, share)) + math.copysign(grown, share)
                edge.append((x + ax * off, y + ay * off))
        return edges[0] + edges[1][::-1]

    def picture(self, frame, size, anchor):
        phase = frame / FRAMES
        made = Image.new("RGBA", (size[0] * FINE, size[1] * FINE))
        pen = ImageDraw.Draw(made)

        def shown(points):
            return [((x + anchor[0]) * FINE, (y + anchor[1]) * FINE) for x, y in points]

        def blob(x, y, radius, fill):
            (left, top), (right, low) = shown([(x - radius, y - radius), (x + radius, y + radius)])
            pen.ellipse([left, top, right, low], fill=fill)

        # What falls from the stream on its way, and what flies off where it breaks.
        loose = []
        for t, start, radius in self.drops:
            fallen = (start + phase) % 1.0
            x, y = self.at(t)
            loose.append((x + self.way[0] * 0.07 * fallen, y + 3.0 + 15.0 * fallen**2, radius * (1.0 - 0.5 * fallen)))
        end = self.at(1.0)
        for angle, far, start in self.burst:
            gone = (start + phase) % 1.0
            x, y = (
                end[0] + math.cos(angle) * far * (0.5 + gone),
                end[1] + 0.8 * math.sin(angle) * far * (0.5 + gone) + 6.0 * gone**2,
            )
            loose.append((x, y, 1.5 * (1.0 - 0.55 * gone)))
        for x, y, radius in loose:
            blob(x, y, radius + EDGE, LINE)
        for x, y, radius in loose:
            blob(x, y, radius, WATER)
        lumps = [(*end, 3.4)]
        for angle, far, start in self.burst:
            swell = math.sin(math.tau * (phase + start))
            lumps.append(
                (
                    end[0] + math.cos(angle) * (0.55 * far + swell),
                    end[1] + math.sin(angle) * (0.42 * far + swell),
                    2.2 + 0.8 * swell,
                )
            )
        pen.polygon(shown(self.band(phase, 0.0, 1.0, -1.0, 1.0, EDGE)), fill=LINE)
        for x, y, radius in lumps:
            blob(x, y, radius + EDGE, LINE)
        pen.polygon(shown(self.band(phase, 0.0, 1.0, -1.0, 1.0)), fill=WATER)
        pen.polygon(shown(self.band(phase, 0.1, 1.0, 0.35, 1.0)), fill=SHADE)
        for x, y, radius in lumps:
            blob(x, y, radius, WATER)
        for x, y, radius in lumps:
            blob(x - 0.3, y - 0.6, radius * 0.5, LIGHT)
        # Light streaks that run up it.
        for n in range(5):
            first = (n + phase) / 5.0 - 0.06
            if 0.0 < first < 0.9:
                pen.polygon(shown(self.band(phase, first, first + 0.11, -0.6, 0.1)), fill=LIGHT)
        return reduced(made)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder firefighter.py wrote to")
    out = parser.parse_args().renders
    layout = json.loads((HERE / "layout.json").read_text())
    told = json.loads((out / "report.json").read_text())["spots"]["lead"]["back_diagonal"]["water"][0]
    x, y = layout["men"]["lead"]["at"]
    start = (x - told[0], y + told[1])  # he faces north-west, the mirrored picture
    window = layout["water"]["window"]
    way = (window[0] - start[0], window[1] - start[1])
    left, top, right, low = math.floor(way[0]) - 16, math.floor(way[1]) - 14, 4, 14
    size, anchor = (right - left, low - top), (-left, -top)
    pictures = [Stream(way).picture(frame, size, anchor) for frame in range(FRAMES)]
    boxes = [picture.getbbox() for picture in pictures]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    for frame, picture in enumerate(pictures):
        picture.crop(box).save(out / f"water_{frame}.png")
    report = {
        "canvas": [box[2] - box[0], box[3] - box[1]],
        "anchor": [anchor[0] - box[0], anchor[1] - box[1]],
        "from": start,
        "to": window,
    }
    (out / "water.json").write_text(json.dumps(report, indent=1) + "\n")
    print(report)


if __name__ == "__main__":
    main()
