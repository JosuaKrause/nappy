"""Puts the probe's captures and the rendered pictures together into the sheets of this record.

    uv run python sheets.py --shots DIR --pictures DIR --out DIR

The captures are those of `tests/probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd`, `--pictures` what `render.py` and `crew_render.py`
wrote. `<row>-across-lower-before.png` among the captures is the probe's `<row>-across-lower-new.png` at 3771ab7c2, from before a thing on
the lower sidewalk was as deep as on the upper one.
"""

import argparse
import json
from pathlib import Path

from cut import LASTS, take_holds_apart
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
THINGS = {"skip": "dumpster", "scaffolding": "scaffolding", "construction": "dug-up-sidewalk"}
PLACES = {
    "across-upper": "upper sidewalk, street across",
    "across-lower": "lower sidewalk, street across",
    "up": "street up, she comes from below",
    "up-from-above": "street up, she comes from above",
}
CUT = (640, 420)
CLOSE = {
    "dumpster": ("dumpster_across_chute", "dumpster_across", "dumpster_up"),
    "scaffolding": ("scaffold_across_upper", "scaffold_up"),
    "dug-up-sidewalk": ("dug_up_across", "dug_up_up"),
}


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def cut(path, place):
    """The part of a capture round the thing: she stands near the middle of the screen, the thing ahead of her."""
    picture = Image.open(path).convert("RGB")
    wide, high = picture.size
    x = {"across-upper": 500, "across-lower": 500}.get(place, wide // 2 - CUT[0] // 2)
    y = {"up": 0, "up-from-above": high - CUT[1] - 40}.get(place, high // 2 - CUT[1] // 2 - 60)
    return picture.crop((x, y, x + CUT[0], y + CUT[1]))


def before_and_now(shots, row, out, states=("today", "new"), words_of=None, named="today-and-new"):
    gap, head = 10, 26
    words_of = words_of or {state: state for state in states}
    places = {place: words for place, words in PLACES.items() if (shots / f"{row}-{place}-new.png").exists()}
    across = 2
    down = -(-len(places) // across)
    sheet = Image.new("RGB", (across * (CUT[0] + gap) - gap, down * (2 * (CUT[1] + head) + gap) - gap), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, (place, words) in enumerate(places.items()):
        for k, state in enumerate(states):
            x = (n % across) * (CUT[0] + gap)
            y = (n // across) * (2 * (CUT[1] + head) + gap) + k * (CUT[1] + head)
            draw.text((x + 6, y + 4), f"{words_of[state]}: {words}", INK, font(15))
            sheet.paste(cut(shots / f"{row}-{place}-{state}.png", place), (x, y + head))
    sheet.save(out / f"{THINGS[row]}-{named}.webp", quality=92, method=6)


def lower(shots, out):
    """The lower sidewalk of a street running across, before and now: the thing goes on under the roof."""
    sheet = Image.new("RGB", (2 * CUT[0] + 10, 2 * (CUT[1] + 26)), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, (row, thing) in enumerate((("construction", "dug-up sidewalk"), ("skip", "dumpster"))):
        for k, (state, words) in enumerate((("before", "before"), ("new", "now"))):
            x, y = n * (CUT[0] + 10), k * (CUT[1] + 26)
            draw.text((x + 6, y + 4), f"{words}: {thing}, lower sidewalk", INK, font(15))
            sheet.paste(cut(shots / f"{row}-across-lower-{state}.png", "across-lower"), (x, y + 26))
    sheet.save(out / "lower-sidewalk-before-and-now.webp", quality=92, method=6)


# Where the two at work are on a capture, and where the digger, his shovel, the trench and the heap are.
AT_WORK = {"across-upper": (700, 210, 1040, 480), "up-from-above": (470, 370, 810, 640)}
DIGGING = {"across-upper": (740, 262, 920, 422), "up-from-above": (556, 446, 736, 606)}


def clip(shots, out, named, boxes, times, quality):
    """A clip of 50 ms a picture in some places beside each other, `times` as large as on the screen."""
    frames = []
    for n in range(len(list(shots.glob(f"construction-{next(iter(boxes))}-0*.png")))):
        parts = []
        for place, box in boxes.items():
            part = Image.open(shots / f"construction-{place}-{n:04d}.png").convert("RGB").crop(box)
            parts.append(part.resize((part.width * times, part.height * times), Image.Resampling.NEAREST))
        sheet = Image.new("RGB", (len(parts) * (parts[0].width + 10) - 10, parts[0].height), PAGE)
        for k, part in enumerate(parts):
            sheet.paste(part, (k * (part.width + 10), 0))
        frames.append(sheet)
    if frames:
        path = out / named
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=LASTS, loop=0, quality=quality, method=6)
        if len(take_holds_apart(path)) != len(frames):
            raise SystemExit(f"{named} has not as many pictures as were taken")


def rounds(pictures, out):
    """Every picture of a worker's round on one sheet, and his shadows on another: cells of one size, twelve to a row, in their order."""
    out.mkdir(exist_ok=True)
    table = json.loads((pictures / "crew" / "crew.json").read_text())
    for named, numbers in table.items():
        for end in ("", "_shadow"):
            cells = [Image.open(pictures / "crew" / f"{named}_{n:02d}{end}.png").convert("RGBA") for n in range(numbers["pictures"])]
            wide, high = cells[0].size
            sheet = Image.new("RGBA", (12 * wide, -(-len(cells) // 12) * high), (0, 0, 0, 0))
            for n, cell in enumerate(cells):
                sheet.paste(cell, (n % 12 * wide, n // 12 * high))
            sheet.save(out / f"{named}{end}.png", optimize=True)
            numbers["cell" + end] = [wide, high]
    (out / "crew.json").write_text(json.dumps(table) + "\n")


def close(pictures, thing, out, times=6):
    """Three times the game's size: the screen shows a pixel of a picture as two by two, so six by six here."""
    table = json.loads((pictures / "things.json").read_text())
    made = []
    for name in CLOSE[thing]:
        picture = Image.open(pictures / f"{name}.png").convert("RGBA")
        shade = Image.open(pictures / f"{name}_shadow.png").convert("RGBA")
        dark = Image.new("RGBA", shade.size, (0, 0, 0, 0))
        dark.putalpha(shade.getchannel("A").point(lambda v: v * 77 // 255))
        (a, b), (c, d) = table[name]["foot"], table[name]["shadow"]
        left, top = max(a, min(c, a + 14)), b
        size = (left + picture.width - a + 6, top + max(picture.height - b, 34) + 4)
        whole = Image.new("RGBA", size, (151, 134, 109, 255))
        whole.alpha_composite(dark.crop((max(c - left, 0), max(d - top, 0), shade.width, shade.height)), (max(left - c, 0), max(top - d, 0)))
        whole.alpha_composite(picture, (left - a, top - b))
        made.append(whole.resize((whole.width * times, whole.height * times), Image.Resampling.NEAREST))
    sheet = Image.new("RGB", (sum(p.width for p in made) + 12 * (len(made) - 1), max(p.height for p in made)), PAGE)
    x = 0
    for picture in made:
        sheet.paste(picture.convert("RGB"), (x, sheet.height - picture.height))
        x += picture.width + 12
    sheet.save(out / f"{thing}-close.webp", lossless=True, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for row, thing in THINGS.items():
        before_and_now(options.shots, row, options.out)
        close(options.pictures, thing, options.out)
    words = {"new": "nobody there", "crew": "two at work"}
    before_and_now(options.shots, "construction", options.out, ("new", "crew"), words, "without-and-with-crew")
    lower(options.shots, options.out)
    clip(options.shots, options.out, "dug-up-sidewalk-crew-digging.webp", AT_WORK, 1, 50)
    for place, words in (("across-upper", "street-across"), ("up-from-above", "street-up")):
        clip(options.shots, options.out, f"digging-close-{words}.webp", {place: DIGGING[place]}, 3, 55)
    rounds(options.pictures, options.out / "crew")


if __name__ == "__main__":
    main()
