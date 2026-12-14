"""Shows the fire truck improved after photos of real ones, beside today's drawing and beside the truck as approved.

    uv run python compose.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds a folder for each run of `fire_truck.py` that the README lists, and
`--today` today's drawings and the burning house's as `tools/svg-preview.sh --scale 1` writes them.

The trucks are stood, shaded, parked and driven by the `compose.py` of the first pictures and that of the ladder's
railings, run from their own folders, and nothing of them is copied. Every picture but `slid-out.png` is in the game's
own pixels, at the size on screen (two for one) or enlarged in hard ones. The clip is read back and compared with what
was drawn; `numbers.json` has what was measured.
"""

import argparse
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

EVIDENCE = Path(__file__).resolve().parent.parent
PHOTOS = EVIDENCE.parent / "reference"


def railings():
    path = EVIDENCE / "brisk-toad-fire-truck-ladder-2026-12-14" / "compose.py"
    spec = importlib.util.spec_from_file_location("ladder_compose", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


ladder = railings()
first, police, kit, Truck = ladder.first, ladder.police, ladder.kit, ladder.Truck
ZOOM, HARD = first.ZOOM, first.HARD
SIDE, TURNED = ((70, 48), (35, 45)), ((74, 78), (37, 70))  # a cell, and where the truck stands in it

# The folder of a run without it, the direction that shows it, and what it is.
ADDS = [
    ("axles", "east", "Two axles at the rear"),
    ("stripes", "east", "A white stripe between two amber ones"),
    ("turned", "east", "The ladder turned round, its sloping tip at the tail"),
    ("nested", "east", "Three ladders, one in the other"),
    ("white", "east", "The ladder's rails white"),
    ("roof", "east", "The cab's raised roof, its mats, box and fans"),
    ("gear", "east", "Two floodlights and a yellow roll on the box"),
    ("hubs", "east", "Bright hubs"),
    ("windows", "east", "Three windows a side, where there were two"),
    ("doors", "east", "Seams, handles and grab rails of the doors"),
    ("jacks", "east", "The legs that fold out"),
    ("hoses", "west", "Folded hoses beside the ladder"),
    ("mirrors", "south-west", "Mirrors"),
    ("bumpers", "south-west", "A hose and two lamps on the bumper"),
    ("tail", "north-west", "The amber band across the end"),
    ("masts", "north-west", "White lamps on the cab's rear corners"),
]
LEFT_OUT = [
    ("closed", "east", "The ladder's tip upright and closed"),
    ("basket", "east", "A cage at the ladder's tip"),
    ("ten", "east", "Ten slanted bars a side, C"),
    ("shutters", "west", "Silver shutters on the left side"),
    ("lamps", "east", "Red lamps on the corners of the cab's roof"),
    ("fenders", "east", "A silver edge round the wheels' arches"),
    ("bars", "east", "The inner ladders' bars too"),
    ("open", "east", "The ladders open between their rungs"),
]


def enlarged(truck, direction, times):
    """The truck on the bare road in hard pixels, and the same at the size on screen."""
    cell, at = SIDE if direction in ("east", "west") else TURNED
    scene = ladder.alone(truck, direction, cell, at)
    large = scene.resize(cell, HARD).resize((cell[0] * times, cell[1] * times), HARD)
    return large.convert("RGB"), scene.convert("RGB")


def sheet(path, trucks, directions):
    """Each direction in a row: every truck ten times enlarged, and all of them at the size on screen."""
    side, gap, head, wide, count = 130, 10, 48, TURNED[0][0] * 10, len(trucks)
    rows = [[enlarged(truck, direction, 10) for truck in trucks] for direction in directions]
    high = [max(row[0][0].height, count * (row[0][1].height + gap) - gap) for row in rows]
    small = max(one[1].width for row in rows for one in row)
    page, pen = ladder.titled((side + count * (wide + gap) + small + gap, head + sum(h + gap for h in high)), "")
    for column, truck in enumerate(trucks):
        kit.writer(26)(pen, (side + column * (wide + gap), 8), truck.name)
    kit.writer(26)(pen, (side + count * (wide + gap), 8), "On screen")
    top = head
    for direction, row, tall in zip(directions, rows, high, strict=True):
        kit.writer(22)(pen, (10, top + tall // 2), direction, "lm")
        for column, (large, scene) in enumerate(row):
            page.paste(large, (side + column * (wide + gap), top))
            page.paste(scene, (side + count * (wide + gap), top + column * (scene.height + gap)))
        top += tall + gap
    kit.keep(page, path)


def beside_the_photos(path, trucks):
    """West and east, the two ways in play, under the two photos of real trucks, the second turned on its side."""
    gap, wide, tall, label = 10, SIDE[0][0] * 10, 350, 34
    columns = (("01", (430, 348, 998, 689), "west"), ("02", (60, 190, 350, 692), "east"))
    size = (2 * wide + 3 * gap, 48 + tall + len(trucks) * (SIDE[0][1] * 10 + label) + gap)
    page, pen = ladder.titled(size, "Two real trucks from above, the second photo turned on its side, and the model")
    for column, (number, crop, direction) in enumerate(columns):
        left = gap + column * (wide + gap)
        photo = Image.open(PHOTOS / f"fire-trucks-from-above-{number}.jpg").convert("RGB").crop(crop)
        photo = photo.transpose(Image.Transpose.ROTATE_270) if direction == "east" else photo
        share = min(wide / photo.width, tall / photo.height)
        photo = photo.resize((round(photo.width * share), round(photo.height * share)), Image.Resampling.LANCZOS)
        page.paste(photo, (left + (wide - photo.width) // 2, 48))
        for row, truck in enumerate(trucks):
            top = 48 + tall + row * (SIDE[0][1] * 10 + label)
            kit.writer(20)(pen, (left, top + 8), f"{truck.name}, {direction}")
            page.paste(enlarged(truck, direction, 10)[0], (left, top + label))
    kit.keep(page, path)


def adds(path, now, without):
    """The improved truck beside itself without one thing at a time."""
    times, gap, head, label = 6, 10, 48, 40
    wide = TURNED[0][0] * times
    blocks = [ADDS[n : n + 2] for n in range(0, len(ADDS), 2)]
    tall = [max((SIDE if d in ("east", "west") else TURNED)[0][1] for _n, d, _w in block) * times for block in blocks]
    size = (4 * (wide + gap) + 3 * gap, head + sum(h + label for h in tall) + gap)
    page, pen = ladder.titled(size, "What each thing adds: with it at the left, and the truck without it at the right")
    top = head
    for block, high in zip(blocks, tall, strict=True):
        for column, (name, direction, words) in enumerate(block):
            left = gap + column * (2 * (wide + gap) + gap)
            kit.writer(22)(pen, (left, top + 10), f"{ADDS.index((name, direction, words)) + 1}. {words}")
            for n, truck in enumerate((now, without[name])):
                made = enlarged(truck, direction, times)[0]
                page.paste(made, (left + n * (made.width + gap), top + label))
        top += high + label
    kit.keep(page, path)


def one_above_the_other(path, rows):
    """Trucks one above the other, each with what it is, heading east and west."""
    gap, side, large = 10, 150, (SIDE[0][0] * 10, SIDE[0][1] * 10)
    size = (side + 2 * (large[0] + gap) + SIDE[0][0] * ZOOM + gap, gap + len(rows) * (large[1] + gap))
    page, pen = ladder.titled(size, "")
    for row, (words, truck) in enumerate(rows):
        top = gap + row * (large[1] + gap)
        kit.writer(22)(pen, (14, top + large[1] // 2), words, "lm")
        for column, direction in enumerate(("east", "west")):
            picture, scene = enlarged(truck, direction, 10)
            page.paste(picture, (side + column * (large[0] + gap), top))
            page.paste(scene, (side + 2 * (large[0] + gap), top + 100 + column * (scene.height + gap)))
    kit.keep(page, path)


def left_out(path, now, also):
    """What was tried and is not on the truck: the truck as it is, above, and with it, below."""
    gap, label, large = 10, 40, (SIDE[0][0] * 8, SIDE[0][1] * 8)
    head, high = 48, label + 2 * (large[1] + gap)
    size = (3 * (large[0] + gap) + gap, head + high * math.ceil(len(LEFT_OUT) / 3))
    page, pen = ladder.titled(size, "Tried and left out: the truck as it is, above, and with it, below")
    for n, (name, direction, words) in enumerate(LEFT_OUT):
        left, top = gap + n % 3 * (large[0] + gap), head + n // 3 * high
        kit.writer(22)(pen, (left, top + 10), words)
        for row, truck in enumerate((now, also[name])):
            made = enlarged(truck, direction, 8)[0]
            page.paste(made, (left, top + label + row * (large[1] + gap)))
    kit.keep(page, path)


def slid_out(path, folder):
    """The model's own render with each ladder slid out of the one round it, finer than anything the game draws."""
    made = [Image.open(folder / "large" / f"fire_truck_{way}.png").convert("RGBA") for way in ("east", "north-west")]
    made = [one.crop(one.getbbox()) for one in made]
    made = [one.resize((one.width * 3 // 4, one.height * 3 // 4), Image.Resampling.LANCZOS) for one in made]
    size = (max(one.width for one in made) + 40, 60 + sum(one.height + 20 for one in made))
    page = Image.new("RGBA", size, first.ROAD)
    page.paste(kit.PAPER, (0, 0, size[0], 44))
    top = 64
    for one in made:
        page.alpha_composite(one, (20, top))
        top += one.height + 20
    page = page.convert("RGB")
    words = "The model with its three ladders slid out, which the game never shows"
    kit.writer(24)(ImageDraw.Draw(page), (14, 8), words)
    kit.keep(page, path)


# --------------------------------------------------------------- the numbers ---


def share_of_red(picture):
    """How much of what is seen of the truck is red, of any of its reds."""
    seen = [(r, g, b) for r, g, b, a in picture.get_flattened_data() if a > 127]
    return round(sum(r > 1.6 * g and r > 1.6 * b and r > 120 for r, g, b in seen) / len(seen), 3)


def colored(picture):
    """How many pixels are more than a tinted gray: the tires and the hubs are grays, and the paint is not."""
    return sum(a > 0 and max(r, g, b) - min(r, g, b) > 60 for r, g, b, a in picture.get_flattened_data())


def compared(approved, now, only_wheels):
    """Each direction before and now. `only_wheels` is the truck with nothing new but its wheels and what stands before
    them: the stripes, the lowest of which covers the top of the arches, the legs, the doors, the windows and the
    mirrors. So a pixel of the ladder, the gear or the roof that is cut into the wheels' picture, which stays still
    while the body rides its bob, shows as a difference, and one of the stripes as a colored pixel."""
    found = {}
    for direction in police.WAYS:
        old, new = ladder.whole(approved, direction), ladder.whole(now, direction)
        (x0, y0, x1, y1), was = new.getbbox(), old.getbbox()
        found[direction] = {
            "size approved": [was[2] - was[0], was[3] - was[1]],
            "size now": [x1 - x0, y1 - y0],
            "lowest row the same": was[3] == y1,
            "pixels of the wheels' picture that are not the wheels'": ladder.wheels_differ(only_wheels, now, direction),
            "colored pixels of the wheels' picture": colored(now.picture(direction, True)),
            "share that is red, approved and now": [share_of_red(old), share_of_red(new)],
            "bright red pixels of the bar, approved and now": [ladder.red_of_the_bar(old), ladder.red_of_the_bar(new)],
        }
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder of the runs of fire_truck.py")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings and the house's at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out, runs = options.out, options.renders
    out.mkdir(parents=True, exist_ok=True)
    today, approved, now = (
        first.Today(options.today),
        Truck(runs / "approved", "Approved"),
        Truck(runs / "now", "Improved"),
    )
    sheet(out / "sheet-straight.png", [today, approved, now], police.STRAIGHT)
    sheet(out / "sheet-aslant.png", [today, approved, now], police.ASLANT)
    both = [Truck(runs / "now", "Improved"), Truck(runs / "previous", "With the previous ladder")]
    sheet(out / "ladder-or-the-previous.png", both, ["west", "east", *police.ASLANT])
    beside_the_photos(out / "beside-the-photos.png", [approved, now])
    adds(out / "what-each-adds.png", now, {name: Truck(runs / f"without-{name}", name) for name, *_rest in ADDS})
    left_out(out / "left-out.png", now, {name: Truck(runs / f"also-{name}", name) for name, *_rest in LEFT_OUT})
    flat, modelled = Truck(runs / "flat", "Plain boxes"), Truck(runs / "modelled", "Modelled")
    one_above_the_other(out / "flat-and-full.png", [(truck.name, truck) for truck in (flat, modelled)])
    slid_out(out / "slid-out.png", runs / "slid")
    ladder.parked(out / "parked.png", [now, approved], options.today)
    clip = [today, Truck(runs / "approved", "Before"), Truck(runs / "now", "Now")]
    numbers = {
        "each direction": compared(approved, now, Truck(runs / "wheels", "wheels")),
        "the clip": ladder.driving(out / "driving.webp", clip, times=1),
        "the clip of the plain boxes": ladder.driving(out / "flat-and-full.webp", [flat, modelled], times=1),
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
