"""Puts the probe's captures and the rendered pictures together into the sheets of this record.

    uv run python sheets.py --shots DIR --pictures DIR --out DIR [--only THING ...]

The captures are those of `tests/probes/curly_walrus_what_shuts_a_whole_street_shots.gd`, `--pictures` what `render.py` wrote.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
THINGS = {"fallen_tree": "fallen-tree", "burst_main": "burst-water-main"}
# What is shown new alone; `alone()` makes the sheets. A fall is shown with the house it came off.
ALONE = {"roadworks": "road-dug-up-after-the-photos", "fallen_front": "the-front-fell-outward-no-bricks-on-the-roof", "fallen_wall": "the-wall-fell-outward-no-bricks-on-the-roof"}
PLACES = {
    "across-upper": "street across, she is on the upper sidewalk",
    "across-lower": "street across, she is on the lower sidewalk",
    "across-right": "street across, its right end",
    "up": "street up, she comes from below",
    "up-from-above": "street up, she comes from above",
}
CLOSE = {  # the capture and the part of it that is shown close
    ("roadworks", "across"): ("across-lower", (840, 10, 1230, 420)), ("roadworks", "up"): ("up", (140, 0, 740, 290)),
    ("fallen_front", "across"): ("across-lower", (700, 200, 1060, 530)), ("fallen_front", "up"): ("up", (540, 20, 860, 320)),
    ("fallen_wall", "across"): ("across-lower", (820, 200, 1180, 530)), ("fallen_wall", "up"): ("up", (540, 440, 860, 720)),
}  # fmt: skip
CUTS = {"across": (800, 720), "up": (800, 560)}


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def cut(path, place):
    """The part of a capture round the thing, as large as on the screen."""
    picture = Image.open(path).convert("RGB")
    wide, high = picture.size
    size = CUTS[place.split("-")[0]]
    x = {"across-upper": wide - size[0], "across-lower": wide - size[0], "up": 60, "up-from-above": wide - size[0]}[place]
    y = {"up": 0, "up-from-above": high - size[1]}.get(place, 0)
    return picture.crop((x, y, x + size[0], y + size[1]))


def before_and_now(shots, thing, out):
    """Two sheets of a thing, one for each way a street runs: today above and new below."""
    gap, head = 10, 26
    for way in ("across", "up"):
        places = [place for place in PLACES if place.startswith(way) and (shots / f"{thing}-{place}-new.png").exists()]
        if not places:
            continue
        size = CUTS[way]
        sheet = Image.new("RGB", (len(places) * (size[0] + gap) - gap, 2 * (size[1] + head)), PAGE)
        draw = ImageDraw.Draw(sheet)
        for n, place in enumerate(places):
            for k, state in enumerate(("today", "new")):
                x, y = n * (size[0] + gap), k * (size[1] + head)
                draw.text((x + 6, y + 4), f"{state}: {PLACES[place]}", INK, font(15))
                sheet.paste(cut(shots / f"{thing}-{place}-{state}.png", place), (x, y + head))
        sheet.save(out / f"{THINGS[thing]}-today-and-new-street-{way}.webp", quality=92, method=6)


def close(pictures, thing, out, times=6):
    """Three times the game's size: the screen shows a pixel of a picture as two by two, so six by six here."""
    table = json.loads((pictures / "things.json").read_text())
    for way in ("across", "up"):
        name = f"{thing}_{way}"
        if name not in table:
            continue
        picture = Image.open(pictures / f"{name}.png").convert("RGBA")
        shade = Image.open(pictures / f"{name}_shadow.png").convert("RGBA")
        dark = Image.new("RGBA", shade.size, (0, 0, 0, 0))
        dark.putalpha(shade.getchannel("A").point(lambda v: v * 77 // 255))
        (a, b), (c, d) = table[name]["foot"], table[name]["shadow"]
        half = 144 if way == "up" else 0
        left, top = max(a, c, half) + 4, max(b, d) + 4
        size = (left + max(picture.width - a, shade.width - c, half) + 4, top + max(picture.height - b, shade.height - d) + 4)
        whole = Image.new("RGBA", size, (157, 137, 112, 255))
        draw = ImageDraw.Draw(whole)
        if way == "up":
            draw.rectangle((left - 64, 0, left + 63, size[1]), fill=(76, 72, 74, 255))
            draw.rectangle((0, 0, left - 145, size[1]), fill=(66, 58, 60, 255))
            draw.rectangle((left + 144, 0, size[0], size[1]), fill=(66, 58, 60, 255))
        else:
            draw.rectangle((0, top - 48, size[0], top + 47), fill=(76, 72, 74, 255))
            draw.rectangle((0, 0, size[0], top - 121), fill=(116, 84, 70, 255))
        for part, (x, y) in ((dark, (c, d)), (picture, (a, b))):
            layer = Image.new("RGBA", size, (0, 0, 0, 0))
            layer.paste(part, (left - x, top - y))
            whole.alpha_composite(layer)
        whole = whole.resize((whole.width * times, whole.height * times), Image.Resampling.NEAREST).convert("RGB")
        whole.save(out / f"{THINGS[thing]}-close-street-{way}.webp", quality=90, method=6)


def alone(shots, thing, out, times=3):
    """The new state alone, as large as on the screen, once for each sidewalk or each way she comes, and out of the same captures the broken
    house with the heap before it three times as large."""
    gap, head = 10, 26
    for way in ("across", "up"):
        places = [place for place in PLACES if place.startswith(way) and (shots / f"{thing}-{place}-new.png").exists()]
        pictures = [Image.open(shots / f"{thing}-{place}-new.png").convert("RGB") for place in places]
        size = {"across": (900, 720), "up": (900, 560)}[way]
        sheet = Image.new("RGB", (len(places) * (size[0] + gap) - gap, size[1] + head), PAGE)
        draw = ImageDraw.Draw(sheet)
        for n, (place, picture) in enumerate(zip(places, pictures, strict=True)):
            x, y = n * (size[0] + gap), {"up-from-above": picture.height - size[1]}.get(place, 0)
            left = {"across-upper": 380, "across-lower": 380, "across-right": 0, "up": 100, "up-from-above": picture.width - size[0]}[place]
            named = PLACES[place]
            if (thing, place) == ("fallen_wall", "up"):  # from below the front of the house lies between her and it
                named, y = "street up, she comes from above on the right sidewalk", picture.height - size[1]
            draw.text((x + 6, 4), named, INK, font(15))
            sheet.paste(picture.crop((left, y, left + size[0], y + size[1])), (x, head))
        sheet.save(out / f"{ALONE[thing]}-street-{way}.webp", quality=92, method=6)
        place, box = CLOSE[thing, way]
        picture = pictures[places.index(place)]
        near = picture.crop(box)
        near.resize((near.width * times, near.height * times), Image.Resampling.NEAREST).save(out / f"{ALONE[thing]}-close-street-{way}.webp", quality=88, method=6)


def clip(shots, thing, out):
    """The water as it moves, every picture 50 ms, as large as on the screen: one clip for each way a street runs."""
    for place, way in (("across-upper", "across"), ("up", "up")):
        names = sorted(shots.glob(f"{thing}-{place}-0*.png"))
        frames = [cut(path, place) for path in names]
        if frames:
            frames[0].save(out / f"{THINGS[thing]}-moving-street-{way}.webp", save_all=True, append_images=frames[1:], duration=50, loop=0, quality=60, method=6)


def barriers(pictures, out, times=6):
    """The barriers three times as large as on the screen: the lower and the upper one of a street running up, the left and the right one of a street
    running across."""
    table = json.loads((pictures / "things.json").read_text())
    whole = Image.new("RGBA", (550, 280), (157, 137, 112, 255))
    for name, (x, y) in (("barrier_up_near", (148, 90)), ("barrier_up_far", (148, 200)), ("barrier_across_far", (350, 150)), ("barrier_across_near", (480, 150))):
        shade = Image.open(pictures / f"{name}_shadow.png").convert("RGBA")
        dark = Image.new("RGBA", shade.size, (0, 0, 0, 0))
        dark.putalpha(shade.getchannel("A").point(lambda v: v * 77 // 255))
        for part, foot in ((dark, "shadow"), (Image.open(pictures / f"{name}.png").convert("RGBA"), "foot")):
            layer = Image.new("RGBA", whole.size, (0, 0, 0, 0))
            layer.paste(part, (x - table[name][foot][0], y - table[name][foot][1]))
            whole.alpha_composite(layer)
    whole.resize((whole.width * times, whole.height * times), Image.Resampling.NEAREST).convert("RGB").save(out / "straight-barricades-and-the-sign-behind-close.webp", quality=90, method=6)


def trench_before(out):
    """The trench as it was at 1e10f265474fe493e01ab2ead270ed4d311fd7b4 above and as it is below, cut out of the two sheets of each street."""
    for way, box in (("across", (910, 26, 1810, 446)), ("up", (0, 26, 900, 346))):
        halves = [Image.open(out / f"{name}-street-{way}.webp").convert("RGB").crop(box) for name in ("straight-barricades-and-the-sign-behind", ALONE["roadworks"])]
        sheet = Image.new("RGB", (halves[0].width, 2 * (halves[0].height + 26)), PAGE)
        for n, (named, half) in enumerate(zip(("before", "after the photos"), halves, strict=True)):
            ImageDraw.Draw(sheet).text((6, n * (half.height + 26) + 4), named, INK, font(15))
            sheet.paste(half, (0, n * (half.height + 26) + 26))
        sheet.save(out / f"trench-before-and-after-the-photos-street-{way}.webp", quality=90, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*", choices=[*THINGS, *ALONE], help="these things alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for thing in options.only or [*THINGS, *ALONE]:
        if thing in ALONE:
            alone(options.shots, thing, options.out)
            continue
        before_and_now(options.shots, thing, options.out)
        close(options.pictures, thing, options.out)
        clip(options.shots, thing, options.out)
    if not options.only or "roadworks" in options.only:
        barriers(options.pictures, options.out)
        trench_before(options.out)


if __name__ == "__main__":
    main()
