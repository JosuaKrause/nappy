"""Puts the frames of `moving.py` together for a person to look at: a house's front in which one or two windows move at a time, the
six movers each alone and larger, and what each needs on the page.

    uv run python docs/evidence/busy-goose-something-moves-in-the-rooms-2026-12-22/clip.py --frames DIR --out DIR

DIR of `--frames` has what `moving.py` rendered; all else is taken from `art/illustrated/house-fronts/`. Everything is in the game's
own pixels, enlarged in hard ones. Of a frame only the part that moves is laid over the window as the house has it, as a game
would do it: that part is as large as `needs` prints.
"""

import argparse
import io
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

FAMILY = Path(__file__).resolve().parents[3] / "art/illustrated/house-fronts"
BAY, FLOORS, TICK, TICKS = 64, 3, 125, 96  # a tick is an eighth of a second, and the clips are twelve seconds long
PAPER, INK, WALL = (241, 238, 231, 255), (40, 36, 44, 255), (176, 138, 92)

# What is on by its shots, each with its length in ticks: uneven, as a film is cut, never a beat.
SHOTS = (("still", 7), ("day", 3), ("still", 4), ("night", 6), ("street", 2), ("indoors", 5), ("night", 2), ("day", 1), ("street", 4),
         ("still", 9), ("indoors", 3), ("still", 6), ("night", 9), ("day", 4), ("street", 3), ("still", 28))  # fmt: skip
FILM = [shot for shot, long in SHOTS for _ in range(long)]
WASHING = (0, 1, 2, 1, 3, 4, 5, 4, 3, 1, 2, 2, 1, 3, 5, 4, 5, 3)
LOOKS = ("turning", *("aside",) * 5, "tail_1", "tail_2", "tail_2", "tail_3", "tail_2", "tail_1", *("aside",) * 3, "turning")


def film(window):
    return lambda t: None if FILM[t] == "still" else f"film_{window}_{FILM[t]}"


def pot(t):
    return f"pot_{t % 24:02}"


def shadow(t):
    """Two poses a quarter of a second apart, and a rest now and then."""
    return f"shadow_{WASHING[t // 2 % len(WASHING)]}"


def once(names, start):
    """These frames, one a tick, from `start` on, and the window as it is before and after."""
    return lambda t: names[t - start] if 0 <= t - start < len(names) else None


def during(move, start, end, rest=None):
    return lambda t: move(t) if start <= t < end else rest


CAT = [f"cat_{look}" for look in LOOKS]
DRAFT = [f"draft_{n:02}" for n in range(11)]
# By letter: its name, what there is to see, the window it is, what its frames are laid on where that is no picture of the family,
# and its frame at a tick when it is shown alone.
MOVERS = {
    "A": ("Television", "its light changes with the picture", "lit_living_shelves_mirrored", None, film("shelves")),
    "B": ("Pot on the stove", "steam; the lid lifts now and then", "lit_kitchen_stove", None, pot),
    "C": ("Shower", "a shadow on the curtain", "lit_bathroom_shower", "shadow_0", during(shadow, 6, 88, "shadow_0")),
    "D": ("Cat (proposed)", "turns its head, lifts its tail", "lit_living_books", None, once(CAT, 24)),
    "E": ("Light (proposed)", "somebody comes in, and leaves", "lit_kitchen_table_mirrored", None, None),
    "F": ("Curtains (proposed)", "a breath of air, the window is open", "lit_bedroom_drawers", "draft_00", once(DRAFT * 2, 30)),
}
# The front from the west, a floor from the top down: (picture, what moves in it by its letter, and when). None is the door.
COLUMNS = (
    ("bedroom_drawers F", "living_lamp", "living_shelves"),
    ("bedroom_bed", "living_books D", "living_doorway"),
    ("kitchen_stove B", "bathroom_shower C", "kitchen_refrigerator"),
    None,
    ("bathroom_mirror_mirrored", "kitchen_table_mirrored E", "kitchen_stove_mirrored"),
    ("living_doorway_mirrored a", "bedroom_bed_mirrored", "living_books_mirrored"),
    ("living_shelves_mirrored A", "bedroom_drawers_mirrored", "living_lamp_mirrored"),
)
UNLIT = {"bedroom_bed_mirrored", "bedroom_drawers_mirrored", "kitchen_refrigerator", "bathroom_mirror_mirrored"}
OUT_AT, BACK_AT = 74, 95  # the light of the front's kitchen
IN_THE_FRONT = {
    "A": during(film("shelves"), 0, 33),
    "a": during(film("doorway"), 0, 33),
    "B": pot,
    "C": during(shadow, 50, 72, "shadow_0"),
    "D": once(CAT, 33),
    "F": once(DRAFT, 80),
}


class Pictures:
    """The family's pictures and the frames, each opened once; a frame is its window with the part that moves laid over it."""

    def __init__(self, frames):
        self.frames, self.kept, self.boxes = frames, {}, {}

    def of(self, path):
        if path not in self.kept:
            self.kept[path] = Image.open(path).convert("RGBA")
        return self.kept[path]

    def family(self, name):
        return self.of(FAMILY / f"{name}.png")

    def named(self, group):
        return sorted(path.stem for path in self.frames.glob(f"{group}_*.png"))

    def base(self, group):
        """The picture a mover's frames are laid on."""
        still = {"shadow": "shadow_0", "draft": "draft_00"}.get(group)
        window = {"film_shelves": "lit_living_shelves_mirrored", "film_doorway": "lit_living_doorway_mirrored",
                  "pot": "lit_kitchen_stove", "cat": "lit_living_books"}.get(group)  # fmt: skip
        return self.of(self.frames / f"{still}.png") if still else self.family(f"window_{window}")

    def box(self, group):
        """The part of a window in which anything moves."""
        if group not in self.boxes:
            apart = Image.new("L", self.base(group).size)
            for name in self.named(group):
                if not name.endswith(("_still", "_nobody")):
                    for channel in ImageChops.difference(self.of(self.frames / f"{name}.png"), self.base(group)).split():
                        apart = ImageChops.lighter(apart, channel.point(lambda value: 255 * (value > 5)))
            self.boxes[group] = apart.getbbox()
        return self.boxes[group]

    def frame(self, name):
        group = name.rsplit("_", 1)[0] if not name.startswith(("cat", "film")) else "_".join(name.split("_")[: 1 + name.startswith("film")])
        made, box = self.base(group).copy(), self.box(group)
        made.paste(self.of(self.frames / f"{name}.png").crop(box), box)
        return made


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def bricks(pictures, wide, high):
    made, tile = Image.new("RGBA", (wide, high)), pictures.family("bricks")
    for x in range(0, wide, tile.width):
        for y in range(high - tile.height, -tile.height, -tile.height):
            made.paste(tile, (x, y))
    return ImageChops.multiply(made, Image.new("RGBA", made.size, (*WALL, 255)))


def front(pictures):
    """The front with nothing in its moving windows but the wall, and where those stand: by letter, the corner of their canvas."""
    over, moving = 14, {}
    made = Image.new("RGBA", (len(COLUMNS) * BAY, FLOORS * BAY + over + 14), (150, 141, 128, 255))
    foot = over + FLOORS * BAY
    made.paste(bricks(pictures, made.width, FLOORS * BAY), (0, over))

    def lay(picture, bay, floor, ground):
        x, y = bay * BAY - ground[0], foot - floor * BAY - ground[1]
        left, top = max(0, -x), max(0, -y)
        made.alpha_composite(picture.crop((left, top, picture.width, picture.height)), (x + left, y + top))
        return x, y

    for bay, rooms in enumerate(COLUMNS):
        lay(pictures.family("plinth"), bay, 0, (0, 12))
        for floor in range(FLOORS):
            if floor:
                lay(pictures.family("course"), bay, floor - 1, (0, 68))
            if rooms is None:
                lay(pictures.family("window_dark_drawn" if floor else "door_black"), bay, floor, (0, 66 if floor else 84))
                continue
            room, letter = (*rooms[FLOORS - 1 - floor].split(" "), None)[:2]
            if letter:
                moving[letter] = (bay * BAY, foot - floor * BAY - 66)
                continue
            light = "dark" if room in UNLIT else "lit"
            lay(pictures.family(f"window_{light}_{room}{'' if floor else '_bars'}"), bay, floor, (0, 66))
        lay(pictures.family("cornice"), bay, FLOORS, (0, 12))
    return made, moving


def window(pictures, letter, name, light=True):
    """The picture of a mover's window for a frame's `name`, or as it stands with none."""
    if letter == "E":
        room = MOVERS["E"][2]
        return pictures.family(f"window_{room if light else room.replace('lit', 'dark', 1)}")
    if name:
        return pictures.frame(name)
    if letter == "a":
        return pictures.family("window_lit_living_doorway_mirrored")
    _title, _what, room, still, _at = MOVERS[letter]
    return pictures.of(pictures.frames / f"{still}.png") if still else pictures.family(f"window_{room}")


def written(draw, at, words, size):
    draw.text(at, words, fill=INK, font=ImageFont.load_default(size))


def front_at(pictures, bare, moving, t):
    whole = bare.copy()
    for letter, corner in moving.items():
        name = None if letter == "E" else IN_THE_FRONT[letter](t)
        whole.alpha_composite(window(pictures, letter, name, not OUT_AT <= t < BACK_AT), corner)
    return whole


def front_clip(pictures):
    bare, moving = front(pictures)
    wide, high = bare.size
    page = Image.new("RGBA", (2 * wide + 24, 3 * high + 84), PAPER)
    draw = ImageDraw.Draw(page)
    written(draw, (12, 6), "One or two windows move at a time, as they would in the game. Which, in turn: the television (top right) and", 15)
    written(draw, (12, 24), "the pot; the cat and the pot; the shower and the pot; a light and the pot; the curtains (top left) and the pot.", 15)
    written(draw, (12, high + 54), "Twice as large", 15)
    for t in range(TICKS):
        whole, made = front_at(pictures, bare, moving, t), page.copy()
        made.paste(whole, (12, 48))
        made.paste(enlarged(whole, 2), (12, high + 76))
        yield made


def alone_clip(pictures):
    """Each mover alone, five times as large and beside it at the game's size."""
    times, crop = 5, (9, 5, 55, 61)
    wide, high = 46 * times + 80, 56 * times + 66
    page = Image.new("RGBA", (3 * wide + 12, 2 * high + 4), PAPER)
    draw, wall = ImageDraw.Draw(page), bricks(pictures, 64, 64).crop(crop)
    for n, (letter, (title, what, *_rest)) in enumerate(MOVERS.items()):
        x, y = 12 + n % 3 * wide, 6 + n // 3 * high
        written(draw, (x, y), f"{letter}  {title}", 20)
        written(draw, (x, y + 26), what, 14)
    for t in range(TICKS):
        made = page.copy()
        for n, (letter, (*_words, at)) in enumerate(MOVERS.items()):
            here = wall.copy()
            here.alpha_composite(window(pictures, letter, at and at(t), 20 <= t < 70).crop(crop))
            x, y = 12 + n % 3 * wide, 6 + n // 3 * high + 48
            made.paste(enlarged(here, times), (x, y))
            made.paste(here, (x + 46 * times + 10, y))
        yield made


def save(frames, path):
    """The clip as a lossless webp, a frame standing as long as nothing changes."""
    kept, long = [], []
    for frame in frames:
        frame = frame.convert("RGB")
        if kept and ImageChops.difference(kept[-1], frame).getbbox() is None:
            long[-1] += TICK
        else:
            kept.append(frame)
            long.append(TICK)
    kept[0].save(path, save_all=True, append_images=kept[1:], duration=long, loop=0, lossless=True, quality=60, method=3)
    print(f"{path.name}: {kept[0].size}, {len(kept)} frames, {sum(long) / 1000:.1f} s, {path.stat().st_size / 1000:.0f} kB")


def needs(pictures):
    """What each mover's pictures take: the part that moves, how many of them, on the graphics card and as a file."""
    for group in ("film_shelves", "film_doorway", "pot", "shadow", "cat", "draft"):
        box = pictures.box(group)
        names = [name for name in pictures.named(group) if not name.endswith(("_still", "_nobody"))]
        names = [name for name in names if name not in ("shadow_0", "draft_00")]
        parts = [pictures.of(pictures.frames / f"{name}.png").crop(box) for name in names]
        strip = Image.new("RGBA", (parts[0].width * len(parts), parts[0].height))
        for n, part in enumerate(parts):
            strip.paste(part, (n * part.width, 0))
        packed = io.BytesIO()
        strip.save(packed, "WEBP", lossless=True)
        whole = " and a window of its own, 64 by 64" if group in ("shadow", "draft") else ""
        print(f"{group}: {len(parts)} of {parts[0].width} by {parts[0].height}{whole}, "
              f"{strip.width * strip.height * 4 / 1000:.1f} kB on the card, {len(packed.getvalue()) / 1000:.1f} kB as a file")  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, default=Path(__file__).resolve().parent / "frames", help="the folder with the rendered frames")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clips go to")
    options = parser.parse_args()
    pictures = Pictures(options.frames)
    needs(pictures)
    save(front_clip(pictures), options.out / "first-front.webp")
    save(alone_clip(pictures), options.out / "first-each-alone.webp")


if __name__ == "__main__":
    main()
