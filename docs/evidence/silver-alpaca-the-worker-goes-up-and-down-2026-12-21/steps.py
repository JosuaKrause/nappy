"""Cuts the worker's small pictures out of the renders, proves them, and shows him going up and down on the street.

    uv run python steps.py cut --renders DIR
    uv run python steps.py show --evidence DIR --parts DIR [--out DIR]
    uv run python steps.py beside --before FILE

Run from the repository root; the README makes the folders. `cut` writes the van's and the site's picture with nobody
in the hole to `empty/`, and the worker of every step to `worker/`: only the pixels in which he shows, cut by the rim
of the hole and by whatever stands before him. It stops when the still step is not the van's own picture, or when the
worker laid on the empty hole is off the whole render by more than 32 of 255. `show` writes the strips, the two clips
and the picture of the van up close. `beside` lays the row on the street running up beside the same row in an earlier
`street.png`.
"""

import argparse
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
VAN = FOLDER.parent / "quiet-bunny-sewer-repair-van-real-size-2026-12-21"

# The view of the hole: the model it is rendered in, the way that heads, and the part of the picture that `worker.py`
# renders, without the two pixels at its edge.
VIEWS = {
    "east": ("repair_van", "east", (8, 46, 48, 94)),
    "west": ("repair_van", "west", (152, 58, 192, 102)),
    "north": ("repair_van", "north", (8, 140, 48, 190)),
    "south_ahead": ("repair_van_ahead", "south", (8, 140, 48, 190)),
    "south_alone": ("work_site", "south", (26, 18, 64, 62)),
}
GONE, STILL, TOP = "gone", "still", "top"
CLIMB = tuple(f"up_{n:02d}" for n in range(13))
LAYS = ("brings", "over", "lays", "lets_go", "grips", "pushes", "rises")
STEPS = (GONE, *CLIMB, STILL, *LAYS, TOP, "looks_left", "looks_right")
HIS = 64  # a spot that changes by more steps of 255 is his; what the line tool does elsewhere is far below that

# How long each step is held, in seconds, between two ends. Every van draws each wait anew from a seed of its own.
BELOW = (3.5, 6.0)
PULL, REST = (0.12, 0.12), (0.26, 0.36)  # the two pictures of a rung: he pulls himself up, and rests on it
HELD = {
    STILL: (0.5, 0.9),
    "brings": (0.18, 0.18),
    "over": (0.18, 0.18),
    "lays": (0.34, 0.44),
    "lets_go": (0.18, 0.18),
    "grips": (0.28, 0.38),
    "pushes": (0.16, 0.16),
    "rises": (0.16, 0.16),
    TOP: (0.5, 1.1),
    "looks_left": (0.7, 1.3),
    "looks_right": (0.7, 1.3),
}


def own(view):
    """The van's own picture of this view, with the worker standing still."""
    model, way, _window = VIEWS[view]
    return Image.open(VAN / "models" / "1.00" / model / f"{model}_{way}.png").convert("RGBA")


def rendered(folder, view, step):
    """The van's own picture with the rendered part of this step in it."""
    model, way, window = VIEWS[view]
    made = own(view)
    made.paste(Image.open(folder / model / step / f"{model}_{way}.png").convert("RGBA").crop(window), window)
    return made


def changed(one, other):
    """By how many steps of 255 each pixel of two pictures differs, in color or in alpha."""
    first, *rest = ImageChops.difference(one, other).split()
    for band in rest:
        first = ImageChops.lighter(first, band)
    return first


def spots(mask):
    """Where a mask is not black, as spots that lie three pixels or more apart: the box and the highest of each."""
    values = mask.load()
    left = {(x, y) for x in range(mask.width) for y in range(mask.height) if values[x, y]}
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
        found.append(((min(across), min(down), max(across) + 1, max(down) + 1), max(values[at] for at in spot)))
    return found


def his(whole, empty):
    """What has to be laid on the empty hole to give the whole picture: nothing where the two are the same, the pixel
    itself where that is solid, and what is missing where it is see-through. It can only add to the hole."""
    made = Image.new("RGBA", whole.size, (0, 0, 0, 0))
    for y in range(whole.height):
        for x in range(whole.width):
            new, old = whole.getpixel((x, y)), empty.getpixel((x, y))
            if new == old:
                continue
            if new[3] == 255 or old[3] == 0:
                made.putpixel((x, y), new)
                continue
            if new[3] <= old[3]:
                continue  # the see-through line round the site, drawn a little otherwise; `cut` says how much is left
            there, before = new[3] / 255, old[3] / 255
            share = (there - before) / (1 - before)
            color = [(n * there - o * before * (1 - share)) / share for n, o in zip(new[:3], old[:3], strict=True)]
            made.putpixel((x, y), (*(min(255, max(0, round(value))) for value in color), round(share * 255)))
    return made


def shadow_changes(folder, view):
    """How many pixels of the long shadow are others than in the still step, with nobody in the hole and at the top."""
    model, way, _window = VIEWS[view]
    alphas = {
        step: Image.open(folder / model / step / "shadow" / f"{model}_{way}.png").convert("RGBA").getchannel("A")
        for step in (STILL, GONE, TOP)
    }
    counts = {}
    for step in (GONE, TOP):
        off = ImageChops.difference(alphas[STILL], alphas[step]).get_flattened_data()
        counts[step] = sum(value > 8 for value in off)
    return counts


def cut(options):
    for name in ("empty", "worker"):
        (FOLDER / name).mkdir(exist_ok=True)
    places, seen, off, stray = {}, {}, {}, {}
    for view in options.view or VIEWS:
        whole = {step: rendered(options.renders, view, step) for step in STEPS}
        van = own(view)
        most = changed(whole[STILL], van).getextrema()[1]
        if most > 1:
            raise SystemExit(f"{view}: the still step is not the van's own picture, by {most}")
        union = Image.new("L", van.size)
        for picture in whole.values():
            for box, high in spots(changed(picture, whole[GONE])):
                if high > HIS:
                    union.paste(255, box)
        box = union.getbbox()
        places[view] = {"at": box[:2], "size": [box[2] - box[0], box[3] - box[1]]}
        empty = van.copy()
        empty.paste(whole[GONE].crop(box), box)
        empty.save(FOLDER / "empty" / f"{view}.png", optimize=True)
        seen[view], off[view], stray[view] = {}, {"pixels": 0, "by": 0}, 0
        for step in STEPS:
            wanted = whole[step].crop(box)
            small = his(wanted, empty.crop(box))
            if step != GONE:
                small.save(FOLDER / "worker" / f"{view}_{step}.png", optimize=True)
            laid = empty.crop(box)
            laid.alpha_composite(small)
            left = [value for value in changed(laid, wanted).get_flattened_data() if value > 1]
            off[view] = {"pixels": max(off[view]["pixels"], len(left)), "by": max(off[view]["by"], *left, 0)}
            seen[view][step] = sum(small.getchannel("A").point(lambda value: 1 if value else 0).get_flattened_data())
            away = whole[step].copy()
            away.paste(van.crop(box), box)
            stray[view] = max(stray[view], changed(away, van).getextrema()[1])
        print(f"{view}: {places[view]}, {len(STEPS) - 1} small pictures")
        if off[view]["by"] > HIS / 2:
            raise SystemExit(f"{view}: the worker laid on the empty hole is off by {off[view]}")
    pixels = sum(place["size"][0] * place["size"][1] for place in places.values()) * (len(STEPS) - 1)
    files = [path.stat().st_size for path in (FOLDER / "worker").glob("*.png")]
    report = {
        "where a small picture's top left corner lies on the picture of the van, and its size": places,
        "pixels in which he shows": seen,
        "off the whole render in the box, in the worst step: pixels, and steps of 255": off,
        "the most the line tool draws otherwise outside the box, in steps of 255": stray,
        "pixels of the long shadow that change from the still step": {
            view: shadow_changes(options.renders, view) for view in places
        },
        "small pictures": len(files),
        "their pixels": pixels,
        "their bytes in memory, four for a pixel": pixels * 4,
        "their bytes as PNG files": sum(files),
        "seconds each step is held, from and to": HELD | {GONE: BELOW, "a pull": PULL, "a rest on a rung": REST},
    }
    (FOLDER / "measures.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


# ------------------------------------------------------------------------------ the motion ---


def round_of(chance):
    """One round, as steps and how long each is held: up rung by rung, a wrench laid on the rim, up to the waist, a look
    to either side, and all of it the other way round until he is gone."""

    def held(step):
        if step in CLIMB:
            return step, chance.uniform(*(PULL if CLIMB.index(step) % 2 else REST))
        return step, chance.uniform(*HELD[step])

    made = [held(step) for step in (*CLIMB, STILL, *LAYS, TOP)]
    looks = ["looks_left", "looks_right"]
    chance.shuffle(looks)
    made += [held(looks[0]), (TOP, 0.24), held(looks[1]), held(TOP)]
    made += [held(step) for step in (*reversed(LAYS), STILL, *reversed(CLIMB))]
    return [*made, (GONE, chance.uniform(*BELOW))]


def clip_round(seed, begins, seconds):
    """A round that fills the clip and starts `begins` seconds into it: his time below takes up what is left."""
    made = round_of(random.Random(seed))
    rest = seconds - sum(held for _, held in made[:-1])
    if rest < 1.0:
        raise SystemExit(f"seed {seed}: the round is longer than the clip, by {1.0 - rest:.1f} seconds")
    spans, now = [], begins
    for step, held in [*made[:-1], (GONE, rest)]:
        spans.append((now, now + held, step))
        now += held
    return spans


def step_at(spans, now, seconds):
    return next(step for low, high, step in spans for turn in (0.0, seconds) if low <= now + turn < high)


def worn(view, step):
    """The van's picture with nobody in the hole, and the worker of this step laid on it."""
    made = Image.open(FOLDER / "empty" / f"{view}.png").convert("RGBA")
    if step != GONE:
        places = json.loads((FOLDER / "measures.json").read_text())
        places = places["where a small picture's top left corner lies on the picture of the van, and its size"]
        small = Image.open(FOLDER / "worker" / f"{view}_{step}.png").convert("RGBA")
        made.alpha_composite(small, tuple(places[view]["at"]))
    return made


LOWER = 12  # how much lower than the middle of the upper sidewalk a van stands on a street running across
CONES = "repair_van_cones"  # the row on the road beside the van, a picture of its own
SECONDS = 17.0  # the length of a clip, one whole round


def show(options):
    strip(options.out)
    sys.path.insert(0, str(VAN))
    import sheets

    now_at = {}

    class Streets(sheets.Streets):
        def vehicle(self, name, parked=True):
            if name == CONES:
                return self.base.Vehicle(FOLDER / "models", "1.00", name)
            one = super().vehicle(name, parked)
            if name in (sheets.NEW, sheets.AHEAD):
                one.picture = lambda way, paint=None: worn("south_ahead" if way == "south" else way, now_at[way])
            return one

        def stand(self, street, name, way, at, parked, paint=None):
            """Stands the van where `sheets.py` does, in the middle of its sidewalk, and from there `LOWER` on a street
            running across, and its row of cones on the edge of the road beside it."""
            if name not in (sheets.NEW, sheets.AHEAD):
                return super().stand(street, name, way, at, parked, paint)
            put, stood = street.vehicle, []
            street.vehicle = lambda one, spot, way: stood.append((one, spot))
            super().stand(street, name, way, at, parked, paint)
            del street.vehicle
            ((one, spot),) = stood
            if way == "west":
                spot, edge = (spot[0], spot[1] + LOWER), (at, self.across.road)
            else:
                edge = (self.up.road if way == "south" else self.up.far_walk, at)
            put(one, spot, way)
            row = self.vehicle(CONES)
            # In front of the van, whose shadow falls on the road and would lie over them.
            front = max(edge[1] + row.near(way), spot[1] + one.near(way) + 0.01)
            street.things.append((front, lambda scene: row.draw(scene, edge, way)))

    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    up, across = streets.up, streets.across
    people = [
        ((40, across.begins + 10), "west", 5, True),
        ((up.begins + 38, across.begins - 6), "north", 2, False),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (sheets.NEW, "west", 214, True),
        (sheets.NEW, "north", 126, True),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    clocks = {"west": clip_round(4, 0.0, SECONDS), "north": clip_round(9, 8.5, SECONDS)}
    turns = {round(edge % SECONDS, 2) for spans in clocks.values() for span in spans for edge in span[:2]}
    turns = sorted(({0.0} | turns) - {round(SECONDS, 2)})
    now_at.update({"west": TOP, "north": TOP, "south": TOP})
    directions(streets, options.out)
    down = [(sheets.AHEAD, "south", 126, True)]
    streets.kit.keep(streets.crossing(vehicles + down, people[:1]), options.out / "street.png")
    piece = streets.crossing(vehicles, people).crop(CLOSE)
    piece = piece.resize((piece.width * 3, piece.height * 3), Image.Resampling.NEAREST)
    piece.save(options.out / "close-with-cones.png", optimize=True)
    scenes, frames, lasts = {}, [], []
    for now, then in zip(turns, [*turns[1:], SECONDS], strict=True):
        steps = {way: step_at(spans, now + 0.006, SECONDS) for way, spans in clocks.items()}
        key = tuple(steps.values())
        if key not in scenes:
            now_at.update(steps)
            scenes[key] = streets.crossing(vehicles, people)
        if frames and frames[-1] is scenes[key]:
            lasts[-1] += then - now
        else:
            frames.append(scenes[key])
            lasts.append(then - now)
    lasts = [max(10, round(seconds * 1000)) for seconds in lasts]
    clip(options.out / "at-the-games-size-4.webp", [frame.crop(WHOLE) for frame in frames], lasts)
    clip(options.out / "three-times-as-large-4.webp", [close(frame) for frame in frames], lasts)


# What of the crossing is shown: the two vans, the one on the street running across, and the two holes.
WHOLE = (110, 60, 1240, 640)
CLOSE = (110, 350, 660, 620)
HOLES = ((490, 430, 650, 610), (1050, 270, 1210, 450))
ROW = (1010, 170, 1220, 390)  # the rear of the van on the street running up, with its site and five of its cones


def directions(streets, out):
    """The row of cones in the eight directions with its shadow, three times as large as the game's. The van would stand
    on the left of the row heading up, and on the right heading down."""
    scene = Image.new("RGBA", (1100, 570), "#4a4950")  # two pixels for one of the game
    row = streets.vehicle(CONES)
    middles = {"east": (110, 20), "west": (330, 20), "south-east": (90, 85), "south-west": (250, 85)}
    middles |= {"north-west": (90, 220), "north-east": (250, 220), "north": (420, 200), "south": (520, 200)}
    for way, at in middles.items():
        row.draw(scene, at, way)
    large = scene.resize((scene.width * 3 // 2, scene.height * 3 // 2), Image.Resampling.NEAREST)
    large.convert("RGB").save(out / "cones.png", optimize=True)


def beside(options):
    """The row on the street running up as it was and as it is, each three times as large as on the screen."""
    pieces = [Image.open(path).convert("RGB").crop(ROW) for path in (options.before, FOLDER / "street.png")]
    pieces = [piece.resize((piece.width * 3, piece.height * 3), Image.Resampling.NEAREST) for piece in pieces]
    head, gap = 40, 12
    made = Image.new("RGB", (sum(piece.width for piece in pieces) + gap, pieces[0].height + head), "#f2efe8")
    pen, x = ImageDraw.Draw(made), 0
    for piece, name in zip(pieces, ("before", "now"), strict=True):
        pen.text((x + 8, 6), name, "#1c1b1a", font_size=24)
        made.paste(piece, (x, head))
        x += piece.width + gap
    made.save(FOLDER / "the-tipped-cone-beside-the-one-before.png", optimize=True)


def close(frame):
    """The two holes side by side, each three times as large as on the screen."""
    pieces = [frame.crop(box) for box in HOLES]
    pieces = [piece.resize((piece.width * 3, piece.height * 3), Image.Resampling.NEAREST) for piece in pieces]
    made = Image.new("RGB", (sum(piece.width for piece in pieces) + 12, pieces[0].height), "#f2efe8")
    made.paste(pieces[0], (0, 0))
    made.paste(pieces[1], (pieces[0].width + 12, 0))
    return made


def clip(path, frames, lasts):
    """A WebP with every pixel as it is drawn."""
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=lasts, loop=0, lossless=True, method=6)
    print(f"{path.name}: {len(frames)} frames, {sum(lasts) / 1000:.2f} s, {path.stat().st_size // 1024} KB")


def strip(out):
    """Every step in every view, five pixels for one of the game."""
    times, gap, head, line = 5, 8, 26, 9
    places = json.loads((FOLDER / "measures.json").read_text())
    places = places["where a small picture's top left corner lies on the picture of the van, and its size"]
    cells = {}
    for view, place in places.items():
        (x, y), (wide, high) = place["at"], place["size"]
        for step in STEPS:
            piece = worn(view, step).crop((x - 6, y - 6, x + wide + 6, y + high + 6))
            made = Image.new("RGBA", piece.size, "#968877")
            made.alpha_composite(piece)
            cells[view, step] = made.resize((made.width * times, made.height * times), Image.Resampling.NEAREST)
    wide, high = (max(cell.size[n] for cell in cells.values()) for n in (0, 1))
    rows = -(-len(STEPS) // line)
    for view in places:
        page = Image.new("RGB", (line * (wide + gap) + gap, rows * (high + head) + gap), "#f2efe8")
        pen = ImageDraw.Draw(page)
        for n, step in enumerate(STEPS):
            x, y = gap + n % line * (wide + gap), n // line * (high + head)
            pen.text((x, y + 5), step, "#1c1b1a", font_size=16)
            page.paste(cells[view, step].convert("RGB"), (x, y + head))
        page.save(out / f"strip-{view.replace('_', '-')}.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    kinds = parser.add_subparsers(required=True)
    one = kinds.add_parser("cut", help="cut the small pictures out and prove them")
    one.add_argument("--renders", type=Path, required=True, help="the folder `worker.py` wrote")
    one.add_argument("--view", action="append", choices=tuple(VIEWS), help="one view (repeatable; all)")
    one.set_defaults(run=cut)
    one = kinds.add_parser("show", help="write the strips, the picture and the clips")
    one.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    one.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    one.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    one.set_defaults(run=show)
    one = kinds.add_parser("beside", help="lay the row on the street running up beside an earlier one")
    one.add_argument("--before", type=Path, required=True, help="the earlier `street.png`")
    one.set_defaults(run=beside)
    options = parser.parse_args()
    options.run(options)


if __name__ == "__main__":
    main()
