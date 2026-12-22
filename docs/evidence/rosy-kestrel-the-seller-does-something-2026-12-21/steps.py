"""Cuts the seller's small pictures out of the whole renders, proves them, and shows them moving on the street.

    uv run python steps.py cut --renders DIR
    uv run python steps.py show --evidence DIR --parts DIR [--out DIR]

Run from the repository root; the README makes the folders. `cut` compares every whole picture of `seller.py` with the
truck's own picture, takes the smallest box that holds all that the seller changes, and writes the box of every step to
`seller/` and its place to `measures.json`. It stops when the still step is not the truck's picture byte for byte, or
when a small picture laid on the truck's gives one pixel in the box that the whole render has not. Away from the seller
the line tool draws a few thin lines a little differently from one render to the next; those stay as the truck has them,
and how many and how much is in `measures.json`. `show` writes the strip and the two clips.
"""

import argparse
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
TRUCK = FOLDER.parent / "rosy-kestrel-ice-cream-truck-real-size-2026-12-21"
NAME = "ice_cream_truck"
STILL = "still"
STEPS = ("still", "blink", "looks", "holds_out", "puts_away", "digs_near", "digs_far", "lifts", "fills")
WINDOWED = ("east", "west", "south-east", "south-west", "north-east", "north-west")
END_ON = ("north", "south")  # no window is seen; only what is held out past the side is
ASIDE = 12  # what `seller.py` adds to either side of an end-on canvas
SELLER = 64  # a spot that changes by more steps of 255 is the seller's; what the line tool does elsewhere is below 50
HOUSE_SIDE = {"north": "right", "south": "left"}  # of the picture: a truck parks beside the lane that goes its way

# How long each step is held, in seconds, between two ends. A truck draws every wait anew from a seed of its own.
BETWEEN_LOOKS = (1.0, 2.2)
HELD = {
    "blink": (0.17, 0.17),
    "looks": (0.9, 1.6),
    "holds_out": (1.4, 2.0),
    "back": (0.3, 0.5),
    "puts_away": (0.35, 0.45),
    "digs_near": (0.26, 0.34),
    "digs_far": (0.26, 0.34),
    "lifts": (0.45, 0.6),
    "fills": (0.4, 0.55),
}
DIGS = (2, 3)
SECONDS = 12.0  # the length of a clip, one whole round


def aside(way):
    return ASIDE if way in END_ON else 0


def truck_picture(way):
    """The truck's own picture, on the wider canvas where the step is rendered on one."""
    own = Image.open(TRUCK / "models" / "1.00" / NAME / f"{NAME}_{way}.png").convert("RGBA")
    made = Image.new("RGBA", (own.width + 2 * aside(way), own.height))
    made.paste(own, (aside(way), 0))
    return made


def rendered(folder, step, way):
    """The whole picture of a step. End on, the columns beside the truck's own canvas come from the render on a wider
    one: rendered wider, the rest of the picture is a few steps of color off, too little to see."""
    whole = Image.open(folder / step / f"{NAME}_{way}.png").convert("RGBA")
    if way not in END_ON:
        return whole
    if step == STILL:
        made = Image.new("RGBA", (whole.width + 2 * ASIDE, whole.height))
    else:
        made = Image.open(folder / f"{step}_wider" / f"{NAME}_{way}.png").convert("RGBA")
    made.paste(whole, (ASIDE, 0))
    return made


def changed(one, other):
    """Where two pictures differ, in color or in alpha: white where they do."""
    bands = ImageChops.difference(one, other).split()
    most = bands[0]
    for band in bands[1:]:
        most = ImageChops.lighter(most, band)
    return most.point(lambda value: 255 if value else 0)


def over(whole, own):
    """What has to be laid on the truck's own picture to give the whole one. A solid pixel is itself. One that is see-
    through in both and stays as it is stays clear, since it must not be laid twice; and where the line round the truck
    is see-through and something comes to stand there, it is what is missing."""
    made = Image.new("RGBA", whole.size, (0, 0, 0, 0))
    for y in range(whole.height):
        for x in range(whole.width):
            new, old = whole.getpixel((x, y)), own.getpixel((x, y))
            if new[3] == 255 or old[3] == 0:
                made.putpixel((x, y), new)
            elif new != old:
                if new[3] <= old[3]:
                    raise SystemExit("something of the truck's own picture would have to go")
                there, before = new[3] / 255, old[3] / 255
                share = (there - before) / (1 - before)
                color = [(n * there - o * before * (1 - share)) / share for n, o in zip(new[:3], old[:3], strict=True)]
                color = [min(255, max(0, round(value))) for value in color]
                made.putpixel((x, y), (*color, round(share * 255)))
    return made


def spots(one, other):
    """Where two pictures differ, as spots that lie three pixels or more apart: the box of each and its largest
    difference."""
    mask, first, second = changed(one, other).load(), one.load(), other.load()
    left = {(x, y) for x in range(one.width) for y in range(one.height) if mask[x, y]}
    near = [(dx, dy) for dx in range(-2, 3) for dy in range(-2, 3)]
    found = []
    while left:
        waiting, spot = [left.pop()], []
        while waiting:
            x, y = waiting.pop()
            spot.append((x, y))
            beside = {(x + dx, y + dy) for dx, dy in near} & left
            left -= beside
            waiting += beside
        across, down = zip(*spot, strict=True)
        most = max(abs(a - b) for at in spot for a, b in zip(first[at], second[at], strict=True))
        found.append(((min(across), min(down), max(across) + 1, max(down) + 1), most))
    return found


def count(mask):
    return mask.histogram()[255]


def laid(way, small, place):
    """The truck's own picture with a small one laid on it, as the game would draw the two."""
    made = truck_picture(way)
    made.alpha_composite(small, place)
    return made


def cut(options):
    out, places, seen, stray = FOLDER / "seller", {}, {}, {}
    out.mkdir(exist_ok=True)
    for way in WINDOWED + END_ON:
        steps = STEPS if way in WINDOWED else (STILL, "holds_out")
        whole = {step: rendered(options.renders, step, way) for step in steps}
        own = truck_picture(way)
        if whole[STILL].tobytes() != own.tobytes():
            raise SystemExit(f"{way}: the still step is not the truck's own picture")
        masks = {step: changed(picture, own) for step, picture in whole.items()}
        union = Image.new("L", own.size)
        for picture in whole.values():
            for box, most in spots(picture, own):
                if most > SELLER:
                    union.paste(255, box)
        halves = {"": (0, 0, *own.size)}
        if way in END_ON:
            middle = own.width // 2
            halves = {"left": (0, 0, middle, own.height), "right": (middle, 0, own.width, own.height)}
        seen[way], stray[way] = {}, {"pixels": 0, "by": 0}
        cuts, laid_on = {}, {step: own.copy() for step in steps}
        for half, area in halves.items():
            inside = union.crop(area).getbbox()
            if inside is None:
                raise SystemExit(f"{way} {half}: nothing moves")
            box = (area[0] + inside[0], area[1] + inside[1], area[0] + inside[2], area[1] + inside[3])
            name = "_".join(part for part in (way, half) if part)
            cuts[name] = box
            places[name] = {"at": [box[0] - aside(way), box[1]], "size": [box[2] - box[0], box[3] - box[1]]}
            for step in steps:
                small = over(whole[step].crop(box), own.crop(box))
                small.save(out / f"seller_{name}_{step}.png", optimize=True)
                laid_on[step].alpha_composite(small, box[:2])
        for step in steps:
            boxes = [box for name, box in cuts.items() if name.split("_")[0] == way]
            seen[way][step] = sum(count(masks[step].crop(box)) for box in boxes)
            inside = [ImageChops.difference(laid_on[step].crop(box), whole[step].crop(box)) for box in boxes]
            most = max(high for part in inside for _low, high in part.getextrema())
            away = whole[step].copy()
            for box in boxes:
                away.paste(own.crop(box), box)
            wrong, by = (
                count(changed(away, own)),
                max(high for _, high in ImageChops.difference(away, own).getextrema()),
            )
            stray[way] = {"pixels": max(stray[way]["pixels"], wrong), "by": max(stray[way]["by"], by)}
            print(f"{way} {step}: {seen[way][step]} pixels change, off by {most}; elsewhere {wrong} by {by}")
            if most or by > SELLER:
                raise SystemExit("the small picture does not give the whole one")
    shadows = {}
    for way in WINDOWED + END_ON:
        still, held = (
            Image.open(options.renders / step / "shadow" / f"{NAME}_{way}.png").convert("RGBA")
            for step in (STILL, "holds_out")
        )
        shadows[way] = count(changed(still, held))
    report = {
        "where a small picture's top left corner lies on the truck's picture, and its size": places,
        "pixels that change, of the truck's picture": seen,
        "what the line tool draws otherwise away from the seller, in the worst step: pixels, and steps of 255": stray,
        "pixels of the long shadow that would change with the cone held out": shadows,
        "seconds each step is held, from and to": HELD | {"still": BETWEEN_LOOKS},
        "pixels of all small pictures without the still ones": sum(
            place["size"][0] * place["size"][1] * (1 if name.split("_")[0] in END_ON else len(STEPS) - 1)
            for name, place in places.items()
        ),
    }
    (FOLDER / "measures.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


# ------------------------------------------------------------------------------ the motion ---


def round_of(chance):
    """One round, as steps and how long each is held: a rest with a blink and a look in it, then the work."""

    def wait(ends):
        return chance.uniform(*ends)

    def held(step, shown=None):
        return shown or step, wait(HELD[step])

    made = [(STILL, wait(BETWEEN_LOOKS)), held("blink"), (STILL, wait(BETWEEN_LOOKS)), held("looks")]
    made += [(STILL, wait((0.3, 0.6))), held("blink"), (STILL, wait(BETWEEN_LOOKS))]
    made += [held("holds_out"), held("back", STILL), held("puts_away")]
    for _ in range(chance.randint(*DIGS)):
        made += [held("digs_near"), held("digs_far")]
    return [*made, held("lifts"), held("fills")]


def clip_round(seed, begins):
    """A round that fills the clip and starts `begins` seconds into it: the first rest takes up what is left."""
    made = round_of(random.Random(seed))
    rest = SECONDS - sum(seconds for _, seconds in made[1:])
    if rest < 0.5:
        raise SystemExit(f"seed {seed}: the round is longer than the clip")
    made[0] = (STILL, rest)
    spans, now = [], begins
    for step, seconds in made:
        spans.append((now, now + seconds, step))
        now += seconds
    return spans


def step_at(spans, now):
    return next(step for low, high, step in spans for turn in (0.0, SECONDS) if low <= now + turn < high)


def show(options):
    sys.path.insert(0, str(TRUCK))
    import sheets

    places = json.loads((FOLDER / "measures.json").read_text())
    places = places["where a small picture's top left corner lies on the truck's picture, and its size"]

    def small(name, step):
        return Image.open(FOLDER / "seller" / f"seller_{name}_{step}.png").convert("RGBA")

    def worn(way, step):
        """The truck with the step's small picture laid on it, and as it is where a step has none."""
        name = way if way in WINDOWED else f"{way}_{HOUSE_SIDE[way]}"
        if step == STILL or (way in END_ON and step != "holds_out"):
            return truck_picture(way)
        x, y = places[name]["at"]
        return laid(way, small(name, step), (x + aside(way), y))

    strip(options.out, places, worn)
    now_at = {}

    class Streets(sheets.Streets):
        def vehicle(self, name, parked=True):
            one = super().vehicle(name, parked)
            if name == sheets.NEW:
                one.picture = lambda way, paint=None: worn(way, now_at[way])
            return one

        def stand(self, street, name, way, at, parked, paint=None):
            """Parks the truck heading north beside the lane that drives north, where `sheets.py` has it beside the
            other: in the middle of the sidewalk on the right of the picture."""
            if (name, way) != (sheets.NEW, "north"):
                return super().stand(street, name, way, at, parked, paint)
            low, high = self.up.far_walk, self.up.ends
            print(f"parked heading north: {(high - low - sheets.BOX) / 2:.1f} free on each side of its box")
            street.vehicle(self.vehicle(name), ((low + high) / 2, at), way)

    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    up, across = streets.up, streets.across
    people = [
        ((50, across.begins + 12), "west", 5, True),
        ((up.begins + 38, across.begins - 6), "north", 2, False),
        ((up.begins + 52, 92), "south", 1, True),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (sheets.NEW, "west", 214, True),
        (sheets.NEW, "north", 104, True),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    clocks = {"west": clip_round(3, 0.0), "north": clip_round(8, 5.0)}
    turns = sorted({round(edge % SECONDS, 2) for spans in clocks.values() for span in spans for edge in span[:2]})
    turns = sorted({0.0, *turns} - {round(SECONDS, 2)})
    scenes, frames, lasts = {}, [], []
    for now, then in zip(turns, [*turns[1:], SECONDS], strict=True):
        steps = {way: step_at(spans, now + 0.006) for way, spans in clocks.items()}
        key = tuple(steps.values())
        if key not in scenes:
            now_at.update(steps)
            scenes[key] = streets.crossing(vehicles, people)
        if frames and frames[-1] is scenes[key]:
            lasts[-1] += then - now
        else:
            frames.append(scenes[key])
            lasts.append(then - now)
        print(f"{now:5.2f} to {then:5.2f}: {steps}")
    lasts = [max(20, round(seconds * 100) * 10) for seconds in lasts]
    clip(options.out / "at-the-games-size-3.gif", [frame.crop((276, 20, 1246, 580)) for frame in frames], lasts)
    close = [frame.crop((400, 376, 590, 546)) for frame in frames]
    close = [frame.resize((frame.width * 3, frame.height * 3), Image.Resampling.NEAREST) for frame in close]
    clip(options.out / "three-times-as-large-3.gif", close, lasts)


def clip(path, frames, lasts):
    """A GIF with one table of colors for all its frames, so nothing that stands still flickers. What moves has a third
    of the table to itself, since it is too small to get its colors out of the whole."""
    moving = Image.new("RGB", (frames[0].width, frames[0].height * (len(frames) - 1)))
    for n, frame in enumerate(frames[1:]):
        moving.paste(frame, (0, n * frame.height), changed(frame, frames[n]))
    colors = []
    for picture, share in ((frames[0], 170), (moving, 85)):
        table = picture.quantize(share, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        colors += table.getpalette()[: 3 * share]
    table = Image.new("P", (1, 1))
    table.putpalette(colors)
    drawn = [frame.quantize(palette=table, dither=Image.Dither.NONE) for frame in frames]
    drawn[0].save(path, save_all=True, append_images=drawn[1:], duration=lasts, loop=0, optimize=False, disposal=1)
    print(f"{path.name}: {len(frames)} frames, {sum(lasts) / 1000:.2f} s, {path.stat().st_size // 1024} KB")


def strip(out, places, worn):
    """Every step of the two headings a parked truck shows its window in, and the cone held out end on."""
    times, gap, head = 6, 10, 34
    rows = []
    for way in ("east", "west", "south-east", "north-west"):
        (x, y), (wide, high) = places[way]["at"], places[way]["size"]
        area = (x - 3, y - 4, x + wide + 3, y + high + 4)
        rows.append((way, [(step, worn(way, step).crop(area)) for step in STEPS]))
    cells = max(cell.width for _, row in rows for _, cell in row) * times + gap
    page = Image.new(
        "RGB", (cells * len(STEPS) + gap, sum(r[0][1].height * times + head for _, r in rows) + gap), "#f2efe8"
    )
    pen, top = ImageDraw.Draw(page), 0
    for way, row in rows:
        for n, (step, cell) in enumerate(row):
            large = Image.new("RGBA", cell.size, "#4a4950")
            large.alpha_composite(cell)
            large = large.resize((cell.width * times, cell.height * times), Image.Resampling.NEAREST)
            pen.text((gap + n * cells, top + 8), f"{way}: {step}" if n == 0 else step, "#1c1b1a", font_size=18)
            page.paste(large.convert("RGB"), (gap + n * cells, top + head))
        top += row[0][1].height * times + head
    page.save(out / "strip.png", optimize=True)
    ends = Image.new("RGBA", (4 * 100, 160), "#4a4950")
    for n, (way, step) in enumerate((w, s) for w in END_ON for s in (STILL, "holds_out")):
        ends.alpha_composite(worn(way, step), (n * 100 + 5, 2))
    ends = ends.resize((ends.width * 3, ends.height * 3), Image.Resampling.NEAREST)
    ends.convert("RGB").save(out / "end-on-2.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    kinds = parser.add_subparsers(required=True)
    one = kinds.add_parser("cut", help="cut the small pictures out and prove them")
    one.add_argument("--renders", type=Path, required=True, help="the folder `seller.py` wrote")
    one.set_defaults(run=cut)
    one = kinds.add_parser("show", help="write the strip and the clips")
    one.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    one.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    one.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    one.set_defaults(run=show)
    options = parser.parse_args()
    options.run(options)


if __name__ == "__main__":
    main()
