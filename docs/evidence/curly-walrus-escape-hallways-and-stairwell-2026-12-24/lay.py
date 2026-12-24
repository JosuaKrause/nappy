"""Lays her into the rendered rooms and makes the pictures and the clip that are shown.

    uv run python lay.py --rooms DIR --her DIR --out DIR

`--rooms` holds what `render.py` wrote and `--her` what `carrying.py --frames 16 --gait stand --gait walk` wrote. She stands
on the tiles she can stand on in the game, in the color the game lays over the building, under what is drawn over her. The
pictures are twice the game's pixels, which is their size on the screen.
"""

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw

SCALE, FRAMES = 16, 16
ANCHORS = {"front": (7, 44), "back": (7, 44), "side": (17, 44), "side_west": (17, 44)}
ANCHORS |= {f"{way}_diagonal{end}": (14, 44) for way in ("front", "back") for end in ("", "_west")}
CYCLE = 47.0  # the ground of two of her steps, `PushingFigure.MOTHERS_WALK_CYCLE`
TILE = 32
# What the game lays over her (`Palette.ESCAPE_*`), and where the floor's first pixel is in each room's picture.
OVER = {"lamps-on": (1, 0.96, 0.86), "power-out": (0.70, 0.72, 0.86), "flash": (0.95, 0.94, 0.90), "red": (0.86, 0.34, 0.32)}
HALL_CORNER = (9, 82)
STAIR_CORNER = (-23, 48)
BLACK = (24, 23, 28, 255)


class Her:
    def __init__(self, folder):
        self.folder, self.made = folder, {}

    def picture(self, view, gait, frame):
        key = view, gait, frame
        if key not in self.made:
            large = Image.open(self.folder / f"mother_{gait}_{view}_{frame}@{SCALE}x.png").convert("RGBa")
            size = large.width // SCALE, large.height // SCALE
            self.made[key] = large.resize(size, Image.Resampling.BOX).convert("RGBA")
        return self.made[key]

    def stand(self, room, at, view, mood, gait="stand", frame=0, wide=9):
        """Draws her with her feet at `at` in the room's picture, her shadow under her."""
        x, y = at
        shade = Image.new("RGBA", (room.width * 4, 60))
        ImageDraw.Draw(shade).ellipse(((x - wide) * 4, 14 if wide > 7 else 18, (x + wide) * 4, 46 if wide > 7 else 42), fill=(10, 8, 14, 95))
        room.alpha_composite(shade.resize((room.width, 15), Image.Resampling.BOX), (0, round(y) - 7))
        made = self.picture(view, gait, frame)
        bands = [band.point(lambda v, s=share: round(v * s)) for band, share in zip(made.split()[:3], OVER[mood], strict=True)]
        made = Image.merge("RGBA", (*bands, made.getchannel("A")))
        a, b = ANCHORS[view]
        room.alpha_composite(made, (round(x) - a, round(y) - b))


def room(folder, name, mood, corner_of=None):
    made = Image.open(folder / f"{name}-{mood}.png").convert("RGBA")
    ground = Image.new("RGBA", made.size, BLACK)
    ground.alpha_composite(made)
    return ground


def hall(folder, her, name, mood, at, view, gait="stand", frame=0):
    """A hallway with her at `at`, in pixels of its floor."""
    made = room(folder, name, mood)
    her.stand(made, (at[0] + HALL_CORNER[0], at[1] + HALL_CORNER[1]), view, mood, gait, frame)
    made.alpha_composite(Image.open(folder / f"chandelier-{mood}.png").convert("RGBA"))
    return made


def stairs(folder, her, mood, places):
    """The stairwell with her at `places`, each (where in pixels of the plan, view, gait, frame)."""
    made = room(folder, "stairwell", mood)
    for (x, y), view, gait, frame in places:
        her.stand(made, (x + STAIR_CORNER[0], y + STAIR_CORNER[1]), view, "red" if mood == "power-out" else mood, gait, frame, 6)
    made.alpha_composite(Image.open(folder / f"stairwell-rails-{mood}.png").convert("RGBA"))
    return made


def twice(picture, times=2):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST).convert("RGB")


def column(pictures, gap=6):
    page = Image.new("RGB", (max(p.width for p in pictures), sum(p.height + gap for p in pictures) - gap), BLACK[:3])
    y = 0
    for p in pictures:
        page.paste(p, (0, y))
        y += p.height + gap
    return page


def beside(pictures, gap=12):
    page = Image.new("RGB", (sum(p.width + gap for p in pictures) - gap, max(p.height for p in pictures)), BLACK[:3])
    x = 0
    for p in pictures:
        page.paste(p, (x, 0))
        x += p.width + gap
    return page


# Her way down in pixels of the plan: out of the upper door, down along the middle of both flights, to the lobby's door.
WAY = [(48, 54), (48, 66), (62, 80), (254, 272), (272, 290), (272, 318), (254, 338), (62, 530), (48, 540)]


def along(done):
    """Where she is `done` pixels down her way, and which way she goes."""
    for (a, b), (c, d) in zip(WAY, WAY[1:], strict=False):
        long = math.dist((a, b), (c, d))
        if done <= long:
            t = done / long
            return (a + (c - a) * t, b + (d - b) * t), (c - a, d - b)
        done -= long
    return None


def view_of(way):
    x, y = way
    if abs(x) < 0.4 * abs(y):
        return "front"
    return "front_diagonal" if x > 0 else "front_diagonal_west"


def clip(folder, her, out, mood="power-out", speed=92.0):
    """The game's own view of her going down, 50 ms a picture, at the size on the screen."""
    pictures, done, wide, high = [], 0.0, 288, 180
    while (step := along(done)) is not None:
        (x, y), way = step
        frame = int(done / CYCLE * FRAMES) % FRAMES
        whole = stairs(folder, her, mood, [((x, y), view_of(way), "walk", frame)])
        top = min(max(round(y + STAIR_CORNER[1]) - 20 - high // 2, 0), whole.height - high)
        shown = Image.new("RGBA", (wide, high), BLACK)
        shown.paste(whole.crop((0, top, whole.width, top + high)), ((wide - whole.width) // 2, 0))
        pictures.append(twice(shown))
        done += speed * 0.05
    pictures[0].save(out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=72, method=6)
    return len(pictures)


def main():
    parser = argparse.ArgumentParser(prog="lay.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, required=True, help="what render.py wrote")
    parser.add_argument("--her", type=Path, required=True, help="what carrying.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--no-clip", action="store_true", help="the pictures alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    rooms, her = options.rooms, Her(options.her)

    def keep(picture, name):
        picture.save(options.out / name, optimize=True)

    door = (7.5 * TILE, 48.0)
    keep(twice(hall(rooms, her, "hallway-top", "power-out", door, "back")), "her-floor-power-out.png")
    keep(twice(hall(rooms, her, "hallway-top", "lamps-on", door, "front")), "her-floor-lamps-on.png")
    crossing = (4.6 * TILE, 30.0)
    dark, bright = (hall(rooms, her, "hallway", mood, crossing, "side", "walk", 3) for mood in ("power-out", "flash"))
    keep(column([twice(dark), twice(bright)]), "lower-hallway-dark-and-flash.png")
    keep(twice(hall(rooms, her, "hallway", "lamps-on", crossing, "side", "walk", 3)), "lower-hallway-lamps-on.png")
    down_east, down_west = ((128.0, 144.0), "front_diagonal", "walk", 2), ((176.0, 416.0), "front_diagonal_west", "walk", 2)
    keep(twice(stairs(rooms, her, "power-out", [down_east])), "stairwell-power-out.png")
    keep(twice(stairs(rooms, her, "lamps-on", [down_west])), "stairwell-lamps-on.png")
    if not options.no_clip:
        print(clip(rooms, her, options.out / "she-goes-down.webp"), "pictures in the clip")


if __name__ == "__main__":
    main()
