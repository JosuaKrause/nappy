"""Puts the sheets and the clip of the vehicles' lights together, and checks what the new lights leave alone.

    uv run python compose.py --renders DIR

DIR is where `render.sh` wrote. It writes `police-car.png`, `fire-truck.png`, `taking-turns.webp` and `checked.json`
beside itself, and copies the police car at the size to come into `models/`.
"""

import argparse
import json
import shutil
import subprocess
import zipfile
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
PHOTOS = ROOT / "docs" / "reference"
EVIDENCE = ROOT / "docs" / "evidence"
TRUCK = EVIDENCE / "brisk-toad-a-larger-fire-truck-2026-12-21"
DOORS = EVIDENCE / "brisk-toad-the-doors-open-2026-12-22"
# The commit whose pictures are "before".
BEFORE = "30afb539f22b93fb1606b2e1c460d07ba10e47b8"
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
SHOWN = ("east", "south-east", "south", "north-west")
ROAD, PAPER, INK, FAINT = (92, 92, 98), (244, 241, 234), (42, 38, 44), (112, 106, 112)
# The bars in the photographs: the file, and the box around the bar in shares of the picture.
POLICE_PHOTOS = (
    ("police-car-side-01", (0.38, 0.40, 0.54, 0.50)),
    ("police-car-side-front-01", (0.42, 0.18, 0.68, 0.29)),
    ("toy-police-car-front-corner-01", (0.45, 0.13, 0.68, 0.35)),
    ("toy-police-car-side-01", (0.50, 0.14, 0.66, 0.33)),
)
TRUCK_PHOTOS = (
    ("toy-fire-truck-front-corner-01", (0.50, 0.58, 0.95, 0.80)),
    ("toy-fire-truck-front-01", (0.15, 0.45, 0.85, 0.72)),
    ("fire-trucks-from-above-02", (0.17, 0.27, 0.36, 0.42)),
)
# The clip: how long one side stays on, how long the light takes to go over to the other, and pictures a second.
STAYS, GOES_OVER, RATE = 0.6, 0.4, 20


def font(size):
    return ImageFont.load_default(size)


def committed(path):
    """A picture as it is at `BEFORE`."""
    where = path.relative_to(ROOT).as_posix()
    found = subprocess.run(["git", "show", f"{BEFORE}:{where}"], cwd=ROOT, check=True, capture_output=True)
    return Image.open(BytesIO(found.stdout)).convert("RGBA")


def opened(path):
    return Image.open(path).convert("RGBA")


def car(folder, way, get=opened, body="_body", wheels="_wheels_0"):
    """The police car whole: the wheels over the body, as the game lays them."""
    whole = get(folder / f"police_car_{way}{body}.png")
    whole.alpha_composite(get(folder / f"police_car_{way}{wheels}.png"))
    return whole


# How far apart, in 255, two renders of one thing are here and there at its edges.
NOISE = 10


def on_road(picture, times, room=(4, 4)):
    laid = Image.new("RGBA", (picture.width + 2 * room[0], picture.height + 2 * room[1]), (*ROAD, 255))
    laid.alpha_composite(picture, room)
    return laid.resize((laid.width * times, laid.height * times), Image.Resampling.NEAREST).convert("RGB")


def row(pictures, times):
    """Pictures in a row on one road, their feet on one line."""
    high = max(picture.height for picture in pictures)
    made = [Image.new("RGBA", (picture.width, high)) for picture in pictures]
    for whole, picture in zip(made, pictures, strict=True):
        whole.alpha_composite(picture, (0, high - picture.height))
    tiles = [on_road(picture, times) for picture in made]
    strip = Image.new("RGB", (sum(tile.width for tile in tiles), tiles[0].height), ROAD)
    left = 0
    for tile in tiles:
        strip.paste(tile, (left, 0))
        left += tile.width
    return strip


def photos(names, high):
    found = []
    for name, (x0, y0, x1, y1) in names:
        whole = Image.open(PHOTOS / f"{name}.jpg").convert("RGB")
        cut = whole.crop((int(x0 * whole.width), int(y0 * whole.height), int(x1 * whole.width), int(y1 * whole.height)))
        found.append(cut.resize((round(cut.width * high / cut.height), high), Image.Resampling.LANCZOS))
    strip = Image.new("RGB", (sum(cut.width for cut in found) + 10 * (len(found) - 1), high), PAPER)
    left = 0
    for cut in found:
        strip.paste(cut, (left, 0))
        left += cut.width + 10
    return strip


def page(path, title, bands):
    """A page of bands, each a caption and a picture under it."""
    wide = max(picture.width for _, picture in bands) + 32
    high = 60 + sum(picture.height + 40 for _, picture in bands)
    made = Image.new("RGB", (wide, high), PAPER)
    draw = ImageDraw.Draw(made)
    draw.text((16, 12), title, font=font(24), fill=INK)
    top = 52
    for caption, picture in bands:
        draw.text((16, top), caption, font=font(17), fill=FAINT)
        made.paste(picture, (16, top + 26))
        top += picture.height + 40
    made.quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)


def police_page(renders):
    game = ROOT / "art" / "illustrated" / "event-vehicles"
    old = [car(game, way, committed, "", "_wheels") for way in SHOWN]
    new = [car(renders / "game" / "muted", way) for way in SHOWN]
    old_big = [car(renders / "before-1.90", way) for way in SHOWN]
    new_big = [car(renders / "police-1.90", way) for way in SHOWN]
    bands = [
        ("The bars in the photographs", photos(POLICE_PHOTOS, 170)),
        (
            "Before, at the size on the screen: in the game today, and at the size to come",
            side_by_side(old, old_big, 2),
        ),
        ("Now, at the size on the screen: in the game today, and at the size to come", side_by_side(new, new_big, 2)),
        ("Before, in the game today, larger", row(old, 6)),
        ("Now, in the game today, larger", row(new, 6)),
        ("Before, at the size to come, larger", row(old_big, 3)),
        ("Now, at the size to come, larger", row(new_big, 3)),
    ]
    page(HERE / "police-car.png", "The police car's lights", bands)


def side_by_side(small, big, times):
    left, right = row(small, times), row(big, times)
    strip = Image.new("RGB", (left.width + right.width + 12, max(left.height, right.height)), PAPER)
    strip.paste(left, (0, strip.height - left.height))
    strip.paste(right, (left.width + 12, 0))
    return strip


def truck_page():
    folder = TRUCK / "models" / "1.00" / "fire_truck"
    old = [committed(folder / f"fire_truck_{way}.png") for way in SHOWN]
    new = [opened(folder / f"fire_truck_{way}.png") for way in SHOWN]
    # Around the cab's roof in each of the shown directions.
    boxes = ((106, 0, 188, 60), (90, 60, 174, 130), (0, 60, 66, 180), (0, 0, 84, 70))
    bands = [
        ("The bars in the photographs", photos(TRUCK_PHOTOS, 220)),
        ("Before, at the size on the screen", row(old, 2)),
        ("Now, at the size on the screen", row(new, 2)),
        ("Before, the cab, larger", row([one.crop(box) for one, box in zip(old, boxes, strict=True)], 4)),
        ("Now, the cab, larger", row([one.crop(box) for one, box in zip(new, boxes, strict=True)], 4)),
    ]
    page(HERE / "fire-truck.png", "The fire truck's lights", bands)


def clip(renders):
    """Both vehicles standing, the light going over from one side of the bar to the other and back."""
    ways = ("east", "south-east")

    def scene(first):
        colour, side = ("blue", "right") if first else ("red", "left")
        cars = [car(renders / f"game-{colour}" / "muted", way) for way in ways]
        cars += [car(renders / f"police-1.90-{colour}", way) for way in ways]
        trucks = [opened(renders / f"truck-{side}" / f"fire_truck_{way}.png") for way in ways]
        above, below = row(cars, 2), row(trucks, 2)
        whole = Image.new("RGB", (max(above.width, below.width), above.height + below.height), ROAD)
        whole.paste(above, (0, 0))
        whole.paste(below, (0, above.height))
        return whole

    one, other = scene(True), scene(False)
    steps = round(GOES_OVER * RATE)
    frames, times = [], []
    for here, there in ((one, other), (other, one)):
        frames.append(here)
        times.append(round(STAYS * 1000))
        for step in range(1, steps + 1):
            frames.append(Image.blend(here, there, step / (steps + 1)))
            times.append(round(1000 / RATE))
    path = HERE / "taking-turns.webp"
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=times, loop=0, lossless=True, method=6)
    whole = sum(times) / 1000
    return {"seconds round": whole, "changes a second": round(2 / whole, 2), "bytes": path.stat().st_size}


def spots(one, other, least=0):
    """Where two pictures differ by more than `least` in 255 in any channel."""
    apart = ImageChops.difference(one, other).split()
    worst = apart[0]
    for channel in apart[1:]:
        worst = ImageChops.lighter(worst, channel)
    return worst.point(lambda level: 255 if level > least else 0)


def number(mask):
    return mask.histogram()[255]


def checked(renders):
    """That the wheels are the ones before, that nothing reaches the edge of its canvas, and that no patch of a door or
    of the men in the truck lies where a picture changed by more than `NOISE`."""
    said = {"wheels that differ": [], "changed under a patch": {}, "changed pixels": {}, "rows free over it": {}}
    folder = TRUCK / "models" / "1.00" / "fire_truck"
    driven = TRUCK / "models-driven" / "1.00" / "fire_truck"
    changed = {}
    for way in WAYS:
        for kept in (folder / f"fire_truck_{way}_wheels.png", driven / f"fire_truck_{way}_wheels.png"):
            if number(spots(committed(kept), opened(kept))):
                said["wheels that differ"].append(kept.relative_to(TRUCK).as_posix())
        kept = folder / f"fire_truck_{way}.png"
        changed["fire_truck", way] = spots(committed(kept), opened(kept), NOISE)
        old, new = (car(renders / name, way) for name in ("before-1.90", "police-1.90"))
        changed["police_car", way] = spots(old, new, NOISE)
        said["rows free over it"][f"police_car_{way}"] = new.getbbox()[1]
        said["rows free over it"][f"fire_truck_{way}"] = opened(kept).getbbox()[1]
    said["changed pixels"] = {f"{name}_{way}": number(mask) for (name, way), mask in changed.items()}
    laid = json.loads((DOORS / "doors.json").read_text(encoding="utf-8"))
    with zipfile.ZipFile(DOORS / "patches.zip") as patches:
        for name in patches.namelist():
            kind, picture = name.split("/")
            vehicle = kind.removesuffix("_manned")
            if vehicle not in ("fire_truck", "police_car") or not picture.endswith(".png"):
                continue
            way, door = next(
                (way, door) for way, doors in laid[kind].items() for door in doors
                if picture.startswith(f"{vehicle}_{way}_{door}")
            )  # fmt: skip
            patch = Image.open(BytesIO(patches.read(name))).convert("RGBA")
            under = changed[vehicle, way]
            solid = Image.new("L", under.size)
            solid.paste(patch.getchannel("A").point(lambda a: 255 if a else 0), tuple(laid[kind][way][door][:2]))
            hit = number(ImageChops.multiply(solid, under))
            if hit:
                said["changed under a patch"][name] = hit
    return said


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="where render.sh wrote")
    renders = parser.parse_args().renders.resolve()
    keep = HERE / "models" / "1.90" / "police_car"
    (keep / "shadow").mkdir(parents=True, exist_ok=True)
    for picture in sorted((renders / "police-1.90").glob("police_car_*.png")):
        shutil.copy(picture, keep / picture.name)
    for picture in sorted((renders / "police-1.90" / "shadow").glob("police_car_*.png")):
        shutil.copy(picture, keep / "shadow" / picture.name)
    shutil.copy(renders / "police-1.90" / "report.json", keep / "report.json")
    police_page(renders)
    truck_page()
    said = checked(renders) | {"clip": clip(renders)}
    (HERE / "checked.json").write_text(json.dumps(said, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(said, indent=1))


main()
