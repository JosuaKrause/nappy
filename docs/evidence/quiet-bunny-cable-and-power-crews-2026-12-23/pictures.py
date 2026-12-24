"""Lays the two crews' renders out as the game takes a vehicle's pictures, and makes the sheets and the clip of them.

    uv run --with numpy==2.3.5 python pictures.py collect --renders DIR --out DIR
    uv run --with numpy==2.3.5 python pictures.py swap --game DIR --checkout DIR --crew cable --kind still
    uv run --with numpy==2.3.5 python pictures.py show --game DIR --streets DIR --today DIR

Run from the repository root; the README says how the folders are made. `collect` writes into `--out`, laid out as
`art/illustrated/` is (`tools/render-models.sh repair-van` runs it and installs what it writes): each crew's van with
nobody at its site, its worker in every step as a small picture laid on that, its long shadow, and the places of all of
them, in the names and the form `collect.py` (golden-pelican, the vehicles' pictures at real size) gives the sewer
crew's, into whatever `--out` holds of another vehicle's. `swap` puts a crew's pictures, read from `--game` (a folder
`collect` wrote), in the place of the sewer crew's in a checkout made for it, so that the running
game draws them: `still` with the worker, `shadow` the long shadow alone, `blank` neither van nor cones. `show` puts
the captures of that side by side and lays the steps on them for the clip.
"""

import argparse
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
WORKER = FOLDER.parent / "silver-alpaca-the-worker-goes-up-and-down-2026-12-21" / "steps.py"
spec = importlib.util.spec_from_file_location("steps", WORKER)
assert spec and spec.loader
steps = importlib.util.module_from_spec(spec)
spec.loader.exec_module(steps)

CREWS = ("cable", "power")
WAYS = ("east", "south", "west", "north")
# The folder `collect` wrote, which `swap` and `show` are given.
GAME = Path()
# The sewer crew's long shadow in the game: its canvas and its ground point, which `swap` keeps.
SHADOW, POINT = (210, 160), (111, 123)
OFF = 32  # by how many steps of 255 a worker laid on the empty site may differ from the whole render


def opened(path):
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def model(crew, way):
    return f"repair_van_{crew}" + ("_ahead" if way == "south" else "")


# ------------------------------------------------------------------------------- the game's pictures ---


def whole(renders, crew, way, step, still):
    """The whole picture of a step: the part that was rendered of it, set into the still one."""
    name = model(crew, way)
    made = opened(renders / name / step / f"{name}_{way}.png")
    if still is None:
        return made
    part = PARTS[way]
    inner = tuple(edge + inset for edge, inset in zip(part, (2, 2, -2, -2), strict=True))
    base = still.copy()
    base.paste(made.crop(inner), inner[:2])
    return base


# The parts of the pictures `crews.py` renders of a step.
PARTS = {"east": (0, 28, 64, 104), "west": (136, 28, 200, 104), "north": (0, 100, 72, 192), "south": (0, 100, 72, 192)}


def collect(options):
    vehicles, shadows = options.out / "event-vehicles", options.out / "long-shadows"
    for folder in (vehicles, shadows):
        folder.mkdir(parents=True, exist_ok=True)
        for crew in CREWS:
            for old in folder.glob(f"repair_van_{crew}*"):
                old.unlink()
    shadows_json = options.out / "shadows.json"
    entries = json.loads(shadows_json.read_text(encoding="utf-8")) if shadows_json.is_file() else {}
    for crew in CREWS:
        name, places, laid = f"repair_van_{crew}", {"canvas": {}, "empty rows": {}, "overlays": {}}, {}
        for way in WAYS:
            folder = options.renders / model(crew, way)
            empty = whole(options.renders, crew, way, "gone", None)
            # Set into the empty site as every step is set into this one: a pixel a renderer left a level off elsewhere
            # in a whole render is not him, and would stretch each of his pictures to reach it.
            still = whole(options.renders, crew, way, "still", empty)
            empty.save(vehicles / f"{name}_{way}.png", optimize=True)
            places["canvas"][way] = list(empty.size)
            places["empty rows"][way] = empty.height - still.getchannel("A").getbbox()[3]
            his, worst = {}, 0
            for step in sorted(path.name for path in folder.iterdir() if path.is_dir()):
                if step in ("gone", "shadow"):
                    continue
                full = still if step == "still" else whole(options.renders, crew, way, step, still)
                his[step] = steps.his(full, empty)
                over = empty.copy()
                over.alpha_composite(his[step])
                seen = steps.changed(over, full).getextrema()[1]
                worst = max(worst, seen)
            print(f"{crew} {way}: {len(his)} steps, off by at most {worst} of 255")
            if worst > OFF:
                raise SystemExit("pictures.py: a worker laid on the empty site is not the render")
            boxes = [picture.getchannel("A").getbbox() for picture in his.values()]
            box = (*(min(b[n] for b in boxes) for n in (0, 1)), *(max(b[n] for b in boxes) for n in (2, 3)))
            for step, picture in his.items():
                picture.crop(box).save(vehicles / f"{name}_{way}_worker_{step}.png", optimize=True)
                places["overlays"][f"{way}_worker_{step}"] = list(box[:2])
            report = json.loads((folder / "report.json").read_text(encoding="utf-8"))["shadow"]
            laid[way] = opened(folder / "shadow" / f"{model(crew, way)}_{way}.png"), report["anchor"]
        left, top = (max(anchor[n] for _p, anchor in laid.values()) for n in (0, 1))
        wide = left + max(picture.width - anchor[0] for picture, anchor in laid.values())
        high = top + max(picture.height - anchor[1] for picture, anchor in laid.values())
        for way, (picture, anchor) in laid.items():
            canvas = Image.new("RGBA", (wide, high))
            canvas.paste(picture, (left - anchor[0], top - anchor[1]))
            canvas.save(shadows / f"{name}_{way}.png", optimize=True)
        entries[name] = {"canvas": [wide, high], "anchor": [left, top], "pictures": len(laid)}
        text = json.dumps(places, indent=1) + "\n"
        (vehicles / f"{name}_places.json").write_text(text, encoding="utf-8")
    shadows_json.write_text(json.dumps(entries, indent=1) + "\n", encoding="utf-8")


def drawn(crew, way, step):
    """A crew's van with its worker in this step, as the game puts the two together."""
    name = f"repair_van_{crew}"
    places = json.loads((GAME / "event-vehicles" / f"{name}_places.json").read_text(encoding="utf-8"))["overlays"]
    made = opened(GAME / "event-vehicles" / f"{name}_{way}.png")
    his = opened(GAME / "event-vehicles" / f"{name}_{way}_worker_{step}.png")
    made.alpha_composite(his, tuple(places[f"{way}_worker_{step}"]))
    return made


def nothing(size):
    """An empty picture: two spots nobody sees keep the bake from cutting its canvas."""
    made = Image.new("RGBA", size)
    for corner in ((0, 0), (size[0] - 1, size[1] - 1)):
        made.putpixel(corner, (0, 0, 0, 1))
    return made


def swap(options):
    vehicles = options.checkout / "art" / "illustrated" / "event-vehicles"
    shadows = options.checkout / "art" / "illustrated" / "long-shadows"
    if options.kind == "blank":
        for path in (*vehicles.glob("repair_van_*.png"), *shadows.glob("repair_van_*.png")):
            nothing(opened(path).size).save(path)
        return
    name = f"repair_van_{options.crew}"
    anchor = json.loads((GAME / "shadows.json").read_text(encoding="utf-8"))[name]["anchor"]
    for path in vehicles.glob("repair_van_*_worker_*.png"):
        Image.new("RGBA", opened(path).size).save(path)
    for way in WAYS:
        picture = drawn(options.crew, way, "still")
        if options.kind == "shadow":
            picture = nothing(picture.size)
        picture.save(vehicles / f"repair_van_{way}.png")
        laid = opened(GAME / "long-shadows" / f"{name}_{way}.png")
        canvas, corner = Image.new("RGBA", SHADOW), (POINT[0] - anchor[0], POINT[1] - anchor[1])
        canvas.paste(laid, corner)
        box = laid.getchannel("A").getbbox()
        if min(box[n] + corner[n] for n in (0, 1)) < 0 or any(box[n + 2] + corner[n] > SHADOW[n] for n in (0, 1)):
            raise SystemExit(f"pictures.py: the shadow of {name} heading {way} does not fit the sewer crew's canvas")
        canvas.save(shadows / f"repair_van_{way}.png")


# ----------------------------------------------------------------------------------------- the sheets ---

# Each place of the probe: the way the van heads there, and the part of the capture that is shown.
PLACES = {
    "across-upper": ("west", (612, 168, 1148, 468)),
    "across-lower": ("east", (612, 226, 1148, 470)),
    "up": ("south", (520, 270, 740, 716)),
    "up-right": ("north", (552, 270, 772, 716)),
}
ON_SCREEN = 2  # how large the screen shows a pixel of a picture
INK, PAPER = (240, 236, 226), (38, 35, 41)
NAMES = {"sewer": "sewer crew (as in #2714)", "cable": "cable crew, new", "power": "power crew, new"}


def font(size):
    return ImageFont.load_default(size)


def sheet(cells, columns, title="", gap=10, label=17):
    """Pictures with a line over each, in rows of so many."""
    rows = [cells[n : n + columns] for n in range(0, len(cells), columns)]
    wide = max(sum(picture.width + gap for _text, picture in row) for row in rows) + gap
    tops, high = [], gap + (30 if title else 0)
    for row in rows:
        tops.append(high)
        high += label + 6 + max(picture.height for _text, picture in row) + gap
    made = Image.new("RGB", (wide, high), PAPER)
    draw = ImageDraw.Draw(made)
    if title:
        draw.text((gap, 6), title, fill=INK, font=font(20))
    for row, top in zip(rows, tops, strict=True):
        left = gap
        for text, picture in row:
            draw.text((left, top), text, fill=INK, font=font(label - 2))
            made.paste(picture.convert("RGB"), (left, top + label + 6))
            left += picture.width + gap
    return made


def larger(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def captured(streets, kind, place):
    return opened(streets / kind / f"repair_van-{place}.png")


def found(capture, picture, part):
    """Where the corner of a picture lies in this part of a capture: the place at which its solid pixels are nearest."""
    seen, own = np.asarray(capture.convert("RGB")).astype(int), np.asarray(picture).astype(int)
    rows, columns = np.nonzero(own[..., 3] == 255)
    rows, columns = rows[::97], columns[::97]
    colors = own[rows, columns, :3]
    left, top, right, low = part
    spots = [
        (int(np.abs(seen[y + rows, x + columns] - colors).sum()), (x, y))
        for y in range(top - 8, min(low, capture.height) - rows.max())
        for x in range(left - 8, right - columns.max())
    ]
    return min(spots)[1]


def daylight(capture, picture, corner):
    """What the game's daylight leaves of red, green and blue, read off the solid pixels of a picture in a capture."""
    own = np.asarray(picture).astype(float)
    x, y = corner
    seen = np.asarray(capture.crop((x, y, x + picture.width, y + picture.height)).convert("RGB")).astype(float)
    solid = (own[..., 3] == 255) & (own[..., :3].min(axis=2) > 60)
    return [float(np.median(seen[solid][:, n] / own[solid][:, n])) for n in range(3)]


def lit(picture, light):
    red, green, blue, alpha = picture.split()
    bands = [
        band.point([min(255, round(value * share)) for value in range(256)])
        for band, share in zip((red, green, blue), light, strict=True)
    ]
    return Image.merge("RGBA", (*bands, alpha))


class Street:
    """One crew's van at one place of the running game, with its worker in any step."""

    def __init__(self, streets, crew, place):
        self.crew, self.way = crew, PLACES[place][0]
        self.capture, self.empty = captured(streets, f"{crew}-still", place), captured(streets, f"{crew}-shadow", place)
        still = larger(drawn(crew, self.way, "still"), ON_SCREEN)
        self.corner = found(self.capture, still, PLACES[place][1])
        self.light = daylight(self.capture, still, self.corner)
        # What stands before the van, the cones on the road, is where the capture is not van on street.
        off = steps.changed(self.laid(still), self.capture)
        self.before = off.point(lambda value: 255 if value > 3 else 0)
        box = (*self.corner, self.corner[0] + still.width, self.corner[1] + still.height)
        others = sum(self.before.crop(box).histogram()[1:])
        light = [round(share, 3) for share in self.light]
        print(f"{crew} {place}: at {self.corner}, light {light}, {others} pixels are not the van's")

    def laid(self, picture):
        made = self.empty.copy()
        made.alpha_composite(lit(picture, self.light), self.corner)
        return made

    def at(self, step):
        made = self.laid(larger(drawn(self.crew, self.way, step), ON_SCREEN))
        made.paste(self.capture, (0, 0), self.before)
        return made


FRAME = 50  # ms a picture of the clip


def held(*steps_and_frames):
    return [step for step, count in steps_and_frames for _n in range(count)]


def pull(first):
    """One pull of the cable: seven pictures on the way, and a rest with the other hand up."""
    after = "feeds_08" if first == 1 else "still"
    return [*((f"feeds_{n:02d}", 2) for n in range(first, first + 7)), (after, 6)]


def turn():
    down = [(f"turns_{n:02d}", 2) for n in range(1, 7)]
    return [*down, ("turns_07", 6), *reversed(down), ("still", 6)]


ROUNDS = {
    "cable": held(
        *(pull(1) + pull(9)),
        *(pull(1) + pull(9)),
        *(("still", 6), ("turns_1", 2), ("turns_2", 2), ("looks_at_drum", 24), ("turns_2", 2), ("turns_1", 2)),
        *(("still", 8), ("bends", 3), ("looks_down", 22), ("bends", 3), ("still", 10)),
    ),
    "power": held(
        *(turn() + turn()),
        *(("leans_1", 3), ("leans_2", 22), ("leans_1", 3), ("still", 8)),
        *turn(),
        *(("looks_right_1", 2), ("looks_right_2", 18), ("looks_right_1", 2), ("still", 3)),
    ),
}


def clip(streets, out):
    """Both workers at work, on the upper sidewalk of a street running across and on a street running up."""
    long = max(len(steps_of) for steps_of in ROUNDS.values())
    rounds = {crew: [*steps_of, *["still"] * (long - len(steps_of))] for crew, steps_of in ROUNDS.items()}
    shown = []
    for place, part in CLIPPED.items():
        for crew in CREWS:
            street = Street(streets, crew, place)
            text = f"{crew} crew, {'street running across' if place.startswith('across') else 'street running up'}"
            shown.append((text, crew, {step: larger(street.at(step).crop(part), 2) for step in set(rounds[crew])}))
    frames = [
        sheet([(text, pictures[rounds[crew][n]]) for text, crew, pictures in shown], 2, "Twice the game's size")
        for n in range(long)
    ]
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=FRAME, loop=0, lossless=True, method=4)
    print(f"{out.name}: {long} pictures, {long * FRAME / 1000} s, {out.stat().st_size} bytes")


CLIPPED = {"across-upper": (950, 236, 1148, 410), "up-right": (584, 500, 782, 706)}
CLOSE = {"across-upper": (724, 178, 1148, 412), "up-right": (582, 382, 772, 706)}


def beside_today(streets, today, crew):
    """Today's drawing laid on the same street as the new picture, both where the van stands."""
    cells = []
    for place, end in (("across-upper", ""), ("up", "_end")):
        street, part = Street(streets, crew, place), PLACES[place][1]
        old = larger(opened(today / f"repair_van_{crew}{end}_1.png"), ON_SCREEN)
        still = larger(drawn(crew, street.way, "still"), ON_SCREEN)
        box = still.getchannel("A").getbbox()
        middle = street.corner[0] + (box[0] + box[2]) // 2, street.corner[1] + box[3]
        bare = captured(streets, "blank", place)
        bare.alpha_composite(lit(old, street.light), (middle[0] - old.width // 2, middle[1] - old.height - 12))
        cells += [("today's drawing", bare.crop(part)), ("new", street.capture.crop(part))]
    return cells


def show(options):
    streets = options.streets
    kinds = {"sewer": "sewer", "cable": "cable-still", "power": "power-still"}
    for name, places, title in (
        ("three-crews-street-across", ("across-upper", "across-lower"), "The three crews, the game's own size"),
        ("three-crews-street-up", ("up", "up-right"), "The three crews, the game's own size"),
    ):
        cells = []
        for place in places:
            for crew, kind in kinds.items():
                cells.append((NAMES[crew], captured(streets, kind, place).crop(PLACES[place][1])))
        columns = 3 if name.endswith("across") else 6
        sheet(cells, columns, title).save(FOLDER / f"{name}.png", optimize=True)
    for crew in CREWS:
        cells = [("", larger(captured(streets, kinds[crew], place).crop(part), 3)) for place, part in CLOSE.items()]
        sheet(cells, 2, f"The {crew} crew, three times the game's size").save(
            FOLDER / f"{crew}-crew-close.png", optimize=True
        )
        title = f"The {crew} crew, today's drawing and the new one, the game's own size"
        made = sheet(beside_today(streets, options.today, crew), 4, title)
        made.save(FOLDER / f"{crew}-crew-today-and-new.png", optimize=True)
    clip(streets, FOLDER / "both-crews-at-work.webp")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    given = parser.add_subparsers(dest="what", required=True)
    one = given.add_parser("collect", help="the renders as the game's pictures")
    one.add_argument("--renders", type=Path, required=True, help="the folder `crews.py` wrote to")
    one.add_argument("--out", type=Path, required=True, help="the folder the game's pictures go to")
    one = given.add_parser("swap", help="a crew's pictures in the place of the sewer crew's")
    one.add_argument("--game", type=Path, required=True, help="a folder `collect` wrote")
    one.add_argument("--checkout", type=Path, required=True, help="a checkout made for it")
    one.add_argument("--crew", choices=CREWS, default="cable")
    one.add_argument("--kind", choices=("still", "shadow", "blank"), required=True)
    one = given.add_parser("show", help="the sheets and the clip")
    one.add_argument("--game", type=Path, required=True, help="a folder `collect` wrote")
    one.add_argument("--streets", type=Path, required=True, help="the folder of the captures")
    one.add_argument("--today", type=Path, required=True, help="the folder of today's drawings as pictures")
    options = parser.parse_args()
    if options.what != "collect":
        global GAME
        GAME = options.game
    {"collect": collect, "swap": swap, "show": show}[options.what](options)


if __name__ == "__main__":
    main()
