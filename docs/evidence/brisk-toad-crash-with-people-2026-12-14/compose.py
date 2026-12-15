"""Shows the crash that people stand round, today's and the new one, its drivers arguing, still and moving.

    uv run python compose.py --cars DIR --people DIR --today DIR --out DIR

Run from the repository root. `--cars` and `--people` hold what `cars.py` and `people.py` wrote, `--today` today's
drawings as `tools/svg-preview.sh --scale 1` writes them (the README has the commands). A scene is put together at two
pixels for each pixel of a picture, the size on screen, and enlarged from there in hard pixels. Only `render.png` is
finer than the game draws, and says so.

Today's crash stands as `SpreadLook._draw_wide_scene()` stands it, fitted to the 192 pixels of the street, its smoke
changing every 1.2 seconds. The new one is laid piece by piece, whoever stands further down the screen over whoever
stands further up. The street, the walkers and the light are drawn by the crashed cars' `compose.py` (brisk-toad, #2319)
and the mother is today's, drawn by the modelled mother's (golden-magpie); all run from their own folders. Nothing is
captured from a run. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import hashlib
import importlib.util
import json
import math
import sys
from itertools import accumulate
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


plan = script(HERE / "scene.py", "scene")
base = script(HERE.parent / "brisk-toad-blender-crashed-cars-2026-12-14" / "compose.py", "crashed_compose")
pair = script(HERE.parent / "golden-magpie-blender-mother-2026-12-13" / "compose.py", "mother_compose")
police, kit, plain = base.police, base.kit, base.plain
TILE, ZOOM, STREET = base.TILE, base.ZOOM, base.STREET
NORTH, EAST = plan.STREETS
SMOKE = 1200  # `EventPictures.CAR_ACCIDENT_SMOKE_PERIOD`, in ms
ROUND = sum(row[2] for row in plan.ARGUMENT)
WORDS = {NORTH: "a street that runs up the picture", EAST: "a street that runs across the picture"}


def now(rows, ms):
    """What a row of (what, for how long) says after so many milliseconds."""
    ends = list(accumulate(row[-1] for row in rows))
    return rows[next(n for n, end in enumerate(ends) if ms % ends[-1] < end)]


class Today:
    """Today's crash: one picture of the whole width of the street, and its shadow."""

    name = "Today"

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, name):
        return Image.open(self.folder / f"car_accident{name}@1x.png").convert("RGBA")

    def things(self, street, at, ms):
        down = "_vertical" if street == EAST else ""
        second = "_b" if ms // SMOKE % 2 else ""
        made, shadow = self.picture(down + second), self.picture(f"{down}_shadow")
        size = tuple(v * STREET / 200.0 for v in made.size)
        foot = (at[0], at[1] + (STREET / 2 if street == EAST else 0.0))

        def lay_shadow(scene):
            under = Image.new("RGBA", shadow.size, kit.SHADOW[:3])
            under.putalpha(shadow.getchannel("A").point([round(v * kit.SHADOW[3] / 255) for v in range(256)]))
            kit.stand(scene, under, foot, (size[0] / 2, size[1]), size)

        if street == NORTH:
            return [(-1e6, lay_shadow), (at[1], lambda s: kit.stand(s, made, foot, (size[0] / 2, size[1]), size))]
        # In bands down the street's width, each sorted by its own ground, as `_wide_scene_band()` cuts it.
        things, shown = [(-1e6, lay_shadow)], made.resize(tuple(round(v * ZOOM) for v in size), kit.HARD)
        for n in range(6):
            band, left = (0, n * TILE * ZOOM, shown.width, (n + 1) * TILE * ZOOM), round((at[0] - size[0] / 2) * ZOOM)
            top = round((foot[1] - size[1]) * ZOOM) + band[1]
            things.append(
                (foot[1] - size[1] + (n + 1) * TILE, lambda s, b=band, t=top, x=left: kit.lay(s, shown.crop(b), (x, t)))
            )
        return things


class Modelled:
    """The modelled crash: the cars and what lies on the road, the steam, and four people."""

    name = "New"

    def __init__(self, cars, people):
        self.cars, self.people = cars, people
        self.wreck, self.figures = (json.loads((folder / "report.json").read_text()) for folder in (cars, people))

    @functools.cache
    def picture(self, name, people=False, under="."):
        return Image.open((self.people if people else self.cars) / under / f"{name}.png").convert("RGBA")

    def doing(self, who, street, ms):
        """The name of the picture somebody is in after so many milliseconds."""
        if who in plan.LOOKING_ON:
            what = now(plan.LOOKING_ON[who], ms)[0]
        else:
            what = now(plan.ARGUMENT, ms)[0 if who == "red driver" else 1]
        return self.figures["poses"][who][street][what]

    def anchor(self, who, street):
        return self.figures["anchor"][str(plan.SEEN[street][who][1])]

    def things(self, street, at, ms):
        middle = tuple(a + b for a, b in zip(at, plan.WRECK[street], strict=True))
        corner, pressed = self.wreck["middle"][street], self.wreck["shadow"][street]["anchor"]

        def piece(name):
            return lambda scene: kit.stand(scene, self.picture(name), middle, corner)

        # The cars' shadow is pressed from the canvas's lowest row, the ground of the wreck so many rows above it.
        up = self.picture(street).height - corner[1]
        things = [
            (-2e6, piece(f"{street}_road")),
            (
                -1e6,
                lambda s: police.shade(
                    s, self.picture(street, under="shadow"), (middle[0] - pressed[0], middle[1] + up - pressed[1])
                ),
            ),
            (middle[1], piece(f"{street}_blue")),
            (middle[1] + 0.1, piece(f"{street}_red")),
            (middle[1] + 0.2, piece(f"{street}_steam_{ms // SMOKE % 2}")),
        ]
        for who, (x, y) in plan.PLACES[street].items():
            spot, name = (at[0] + x, at[1] + y), self.doing(who, street, ms)
            x0, y0 = self.figures["shadow"]["anchor"]
            things.append(
                (
                    -1e6,
                    lambda s, p=spot, n=name, c=(x0, y0): police.shade(
                        s, self.picture(n, True, "shadow"), (p[0] - c[0], p[1] - c[1])
                    ),
                )
            )
            things.append(
                (
                    spot[1],
                    lambda s, p=spot, n=name, a=self.anchor(who, street): kit.stand(s, self.picture(n, True), p, a),
                )
            )
        return things


# --------------------------------------------------------------- the streets ---

# How much of each street a picture shows, and where in it the event's spot is.
CLOSE = {NORTH: ((STREET, 96), (96, 72)), EAST: ((160, STREET), (62, 96))}
WIDE = {NORTH: ((STREET, 224), (96, 128)), EAST: ((256, STREET), (112, 96))}


@functools.cache
def paving(street, size, at):
    """The street under a scene, its tiles laid from the event's spot: the street's middle is there."""
    off = round(at[0 if street == EAST else 1]) % TILE
    whole = (size[0] + (TILE if street == EAST else 0), size[1] + (TILE if street == NORTH else 0))
    made = police.ground(whole, base.street_map(*(((0,), (90,)) if street == NORTH else ((90,), (0,)))), plain=True)
    x, y = ((TILE - off) % TILE * ZOOM, 0) if street == EAST else (0, (TILE - off) % TILE * ZOOM)
    return made.crop((x, y, x + size[0] * ZOOM, y + size[1] * ZOOM))


def scene(whose, street, frame, ms, passing=()):
    (size, at) = frame[street]
    made = paving(street, size, at).copy()
    for _down, draw in sorted([*whose.things(street, at, ms), *passing], key=lambda one: one[0]):
        draw(made)
    return made


def passing_by(street, at, ms):
    """Two of the crowd and her with the stroller, each walking through one of the two gaps once a round."""
    made, seconds = [], ms / 1000.0
    going = {
        NORTH: [("south", -52.0, 0.2, 60.0, base.OCHER), ("north", 46.0, 4.6, 66.0, base.SLATE)],
        EAST: [("west", -38.0, 0.3, 60.0, base.PLUM), ("west", 50.0, 4.4, 66.0, base.OCHER)],
    }
    long = WIDE[street][0][0 if street == EAST else 1]
    for direction, aside, start, speed, coat in going[street]:
        gone = (seconds - start) * speed
        if gone < 0.0 or gone > long + 70.0:
            continue
        way = police.WAYS[direction][0] or police.WAYS[direction][1]
        along = gone - 30.0 if way > 0 else long + 50.0 - gone
        spot = (along, at[1] + aside - 7.0) if street == EAST else (at[0] + aside, along - 7.0)
        frame = math.floor(gone / 54.0 * 8 + 0.5) % 8
        made.append((spot[1] + 7.0, lambda s, p=spot, d=direction, f=frame, c=coat: plain.passer_by(s, p, d, f, c)))
    direction, aside = ("north", 58.0) if street == NORTH else ("east", 66.0)
    gone = (seconds - 1.2) * pair.WALK_SPEED
    if 0.0 <= gone <= long + 120.0:
        spot = (at[0] + aside, long + 50.0 - gone) if street == NORTH else (gone - 50.0, at[1] + aside)
        made.append((spot[1], lambda s: pair.Today().draw(s, spot, direction, "walk", gone)))
    return made


# ---------------------------------------------------------------- the stills ---


def moment(red, blue):
    """When in the round the two do this."""
    at = next(n for n, row in enumerate(plan.ARGUMENT) if row[:2] == (red, blue))
    return sum(row[2] for row in plan.ARGUMENT[:at])


BOTH = moment("throws his arms up", "points at the other man")


def beside(path, street, both, times=2):
    """Today's and the new one, enlarged and, under or beside each, at the size on screen."""
    scenes = [scene(whose, street, CLOSE, BOTH) for whose in both]
    wide, high = scenes[0].width * times, scenes[0].height * times
    page, pen = base.titled(
        (2 * wide + 30, 112 + high + scenes[0].height + 20),
        f"The crash in {WORDS[street]}, today | new",
        f"{times * ZOOM} times the game's size, in its own pixels, and under each the size on screen.",
    )
    for n, (whose, made) in enumerate(zip(both, scenes, strict=True)):
        x = 10 + n * (wide + 10)
        kit.writer(22)(pen, (x, 76), whose.name)
        page.paste(police.enlarged(made, times), (x, 106))
        page.paste(made.convert("RGB"), (x + (wide - made.width) // 2, 106 + high + 10))
    kit.keep(page, path)


WHO = {
    "red driver": "The red car's driver",
    "blue driver": "The blue car's driver",
    "phone": "Looking on, with a phone",
    "mouth": "Looking on, a hand to the mouth",
}


def poses(path, new, times=5):
    """Every picture of each of the four, a row for each and street."""
    wide, high = (v * times for v in new.figures["canvas"])
    rows = []
    for who, streets in new.figures["poses"].items():
        seen = {}
        for street in plan.STREETS:
            for what, name in streets[street].items():
                key = new.picture(name, True).tobytes()
                seen.setdefault(key, (what, street, name))
        shown = list(seen.values())
        drivers = who.endswith("driver")
        for street in [None] if drivers else plan.STREETS:
            rows.append((who, street, [one for one in shown if street in (None, one[1])], len(streets[EAST])))
    columns = max(len(shown) for _who, _street, shown, _same in rows)
    step, side = high + 78, 20
    page, pen = base.titled(
        (columns * (wide + 8) + 2 * side, 92 + len(rows) * step),
        "What each of the four does",
        f"{times} times the game's size, in its own pixels."
        " A driver's pictures serve both streets, but for where he points at a car.",
    )
    for row, (who, street, shown, same) in enumerate(rows):
        y = 84 + row * step
        kit.writer(20)(pen, (side, y), WHO[who] + (f", in {WORDS[street]}" if street else ""))
        for n, (what, _where, name) in enumerate(shown):
            x = side + n * (wide + 8)
            cell = Image.new("RGBA", (wide, high), plain.ROAD if who.endswith("driver") else kit.GROUND)
            kit.lay(cell, new.picture(name, True).resize((wide, high), kit.HARD), (0, 0))
            page.paste(cell.convert("RGB"), (x, y + 60))
            kit.writer(13, kit.SOFT)(pen, (x, y + 26), what)
            if street is None and n >= same:
                kit.writer(13, kit.SOFT)(pen, (x, y + 42), "(street across the picture)")
    kit.keep(page, path)


def grounds(path, new, times=2):
    """The ground each thing takes: today's two solid bodies, the drivers' feet, and her where she can come nearest."""
    page, _pen = base.titled(
        (2 * STREET * ZOOM * times + 30, 130 + STREET * ZOOM * times),
        "The ground it shuts, seen from above, and where the four stand",
        "Yellow: today's two solid bodies, which stay."
        " White: the feet of the four, and a body of 6 pixels' radius under each driver.",
        "Blue: her own body, of 14 pixels' radius, squeezed past the cars as near as they let her.",
    )
    for n, street in enumerate(plan.STREETS):
        size, at = ((STREET, STREET), (96, 96)) if street == NORTH else ((STREET, STREET), (80, 96))
        made = scene(new, street, {street: (size, at)}, BOTH)
        big = police.enlarged(made, times).convert("RGBA")
        over = Image.new("RGBA", big.size)
        ink, k = ImageDraw.Draw(over), ZOOM * times

        def ring(spot, reach, line, fill, ink=ink, at=at, k=k):
            x, y = ((a + b) * k for a, b in zip(at, spot, strict=True))
            ink.ellipse((x - reach * k, y - reach * k, x + reach * k, y + reach * k), outline=line, width=3, fill=fill)

        for body in plan.BODIES[street]:
            ring(body, plan.BODY, "#ffd84a", (255, 216, 74, 70))
        for who, spot in plan.PLACES[street].items():
            ring(spot, 1.2, "#ffffff", "#ffffff")
            if who.endswith("driver"):
                ring(spot, 6.0, "#ffffff", None)
        side = (
            (plan.BODIES[street][1][0] + 2 * plan.BODY, 0.0)
            if street == NORTH
            else (0.0, plan.BODIES[street][1][1] + 2 * plan.BODY)
        )
        ring(side, plan.BODY, "#7fc4ff", (90, 160, 255, 70))
        page.paste(Image.alpha_composite(big, over).convert("RGB"), (10 + n * (big.width + 10), 120))
    kit.keep(page, path)


def render(path, new, fine=8):
    """The model's own render, finer than anything the game draws."""
    page, _pen = base.titled(
        (2 * 112 * fine // 2 * 2 + 30, 60 + 84 * fine),
        f"The model's render: {fine} times finer than the game, which never draws this",
    )
    for n, street in enumerate(plan.STREETS):
        size, at = (112, 84), ((62, 60) if street == NORTH else (42, 52))
        made = Image.new("RGBA", tuple(v * fine for v in size), plain.ROAD)

        def lay(picture, spot, corner, made=made, at=at):
            small = (
                picture.convert("RGBa")
                .resize((picture.width * fine // 16, picture.height * fine // 16), kit.MEAN)
                .convert("RGBA")
            )
            kit.lay(made, small, tuple(round((a + s - c) * fine) for a, s, c in zip(at, spot, corner, strict=True)))

        people = [(y, who, (x, y)) for who, (x, y) in plan.PLACES[street].items() if who.endswith("driver")]
        wreck = [(plan.WRECK[street][1], None, plan.WRECK[street])]
        for _y, who, spot in sorted(people + wreck, key=lambda one: one[0]):
            if who:
                lay(new.picture(new.doing(who, street, BOTH), True, "large"), spot, new.anchor(who, street))
            else:
                for name in (street, f"{street}_steam_0"):
                    lay(new.picture(name, under="large"), spot, new.wreck["middle"][street])
        page.paste(made.convert("RGB"), (10 + n * (made.width + 10), 50))
    kit.keep(page, path)


# ----------------------------------------------------------------- the clips ---


def arguing(path, street, both, times=2):
    """One round of the argument beside today's crash, enlarged: a frame for each moment at which something changes."""
    rows = [plan.ARGUMENT, *plan.LOOKING_ON.values()]
    cuts = sorted(
        {0, *(end for row in rows for end in accumulate(one[-1] for one in row)), *range(0, ROUND, SMOKE)} - {ROUND}
    )
    size = tuple(v * ZOOM * times for v in CLOSE[street][0])
    stacked = street == NORTH
    step = (0, size[1] + 34) if stacked else (size[0] + 10, 0)
    blank = Image.new("RGB", (size[0] + step[0] + 20, size[1] + step[1] + 44), kit.PAPER)
    pen = ImageDraw.Draw(blank)
    for n, whose in enumerate(both):
        kit.writer(20)(pen, (10 + n * step[0], 7 + n * step[1]), whose.name)
    frames = []
    for ms in cuts:
        page = blank.copy()
        for n, whose in enumerate(both):
            page.paste(police.enlarged(scene(whose, street, CLOSE, ms), times), (10 + n * step[0], 34 + n * step[1]))
        frames.append(page)
    kit.save_clip(path, frames, [b - a for a, b in zip(cuts, [*cuts[1:], ROUND], strict=True)])


def walked_past(path, street, both, light, ms=70):
    """The crash on its street at the size on screen and at the game's speed, with people who walk through the gaps."""
    size = tuple(v * ZOOM for v in WIDE[street][0])
    stacked = street == EAST
    step = (0, size[1] + 34) if stacked else (size[0] + 10, 0)
    blank = Image.new("RGB", (size[0] + step[0] + 20, size[1] + step[1] + 44), kit.PAPER)
    pen = ImageDraw.Draw(blank)
    for n, whose in enumerate(both):
        kit.writer(20)(pen, (10 + n * step[0], 7 + n * step[1]), whose.name)
    frames = []
    for at in range(0, ROUND, ms):
        page = blank.copy()
        for n, whose in enumerate(both):
            made = light(scene(whose, street, WIDE, at, passing_by(street, WIDE[street][1], at)))
            page.paste(made, (10 + n * step[0], 34 + n * step[1]))
        frames.append(page)
    kit.save_clip(path, frames, [ms] * len(frames))


def gap_still(path, new, at=2800):
    """Her beside the crash, on both streets, by day and at dusk, at the size on screen."""
    page, pen = base.titled(
        (2 * 256 * ZOOM + 30, 60 + 2 * (224 * ZOOM + 34)),
        "She walks through the gap, by day and at dusk, at the size on screen",
    )
    for row, (words, light) in enumerate((("By day", lambda s: s.convert("RGB")), ("At dusk", base.dark))):
        y = 50 + row * (224 * ZOOM + 34)
        kit.writer(20)(pen, (10, y), words)
        for n, street in enumerate(plan.STREETS):
            page.paste(
                light(scene(new, street, WIDE, at, passing_by(street, WIDE[street][1], at))),
                (10 + n * (STREET * ZOOM + 10), y + 28),
            )
    kit.keep(page.crop((0, 0, STREET * ZOOM + 256 * ZOOM + 30, page.height)), path)


# --------------------------------------------------------------- the numbers ---


def measured(today, new):
    def kib(pictures):
        boxes = [made.getchannel("A").getbbox() for made in pictures]
        trimmed = sum((b[2] - b[0]) * (b[3] - b[1]) for b in boxes)
        return {
            "pictures": len(pictures),
            "KiB": round(sum(m.width * m.height for m in pictures) / 256),
            "KiB, trimmed": round(trimmed / 256),
        }

    def different(names, under="."):
        pictures = [new.picture(name, True, under) for name in names]
        return list({hashlib.sha256(made.tobytes()).hexdigest(): made for made in pictures}.values())

    names = {
        who: [name for street in streets.values() for name in street.values()]
        for who, streets in new.figures["poses"].items()
    }
    reach = {}
    for street in plan.STREETS:
        her = {}
        for who in ("red driver", "blue driver"):
            spot = plan.PLACES[street][who]
            her[who] = round(min(math.dist(spot, body) for body in plan.BODIES[street]) - 2 * plan.BODY, 1)
        reach[street] = her
    for name in plan.STREETS:
        for layer in ("", "_steam_0", "_steam_1"):
            made = new.picture(name + layer)
            box = made.getchannel("A").getbbox()
            if box[0] == 0 or box[1] == 0 or box[2] == made.width or box[3] == made.height:
                raise SystemExit(f"{name}{layer} runs over its canvas")
    touching = {}
    for street in plan.STREETS:
        worst = 0
        for red, blue, _ms in plan.ARGUMENT:
            seen = []
            for who, what in (("red driver", red), ("blue driver", blue)):
                page = Image.new("RGBA", (160, 120))
                (x, y), (x0, y0) = plan.PLACES[street][who], new.anchor(who, street)
                page.alpha_composite(
                    new.picture(new.figures["poses"][who][street][what], True), (round(40 + x - x0), round(80 + y - y0))
                )
                seen.append(page.getchannel("A").point([255 * (v > 127) for v in range(256)]))
            worst = max(worst, ImageChops.multiply(*seen).histogram()[255])
        touching[street] = worst
    old = [today.picture(name) for name in ("", "_b", "_vertical", "_vertical_b", "_shadow", "_vertical_shadow")]
    return {
        "a round of the argument, ms": ROUND,
        "how far from where her middle can come nearest each driver's feet are; below 0 she cannot reach them": reach,
        "pixels in which the two drivers' pictures meet, at most": touching,
        "today, whole pictures and shadows": kib(old),
        "the cars and the road": kib([new.picture(name) for name in plan.STREETS]),
        "the steam": kib([new.picture(f"{name}_steam_{n}") for name in plan.STREETS for n in (0, 1)]),
        "the people": {who: kib(different(each)) for who, each in names.items()},
        "the people, all": kib([made for each in names.values() for made in different(each)]),
        "the cars' long shadows": kib([new.picture(name, under="shadow") for name in plan.STREETS]),
        "the people's long shadows": kib([made for each in names.values() for made in different(each, "shadow")]),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--cars", type=Path, required=True, help="what cars.py wrote")
    parser.add_argument("--people", type=Path, required=True, help="what people.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="leave out the clips")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.cars, options.people)
    for street in plan.STREETS:
        beside(out / f"crash-{street}.png", street, (today, new))
    poses(out / "poses.png", new)
    grounds(out / "ground.png", new)
    render(out / "render.png", new)
    gap_still(out / "gap.png", new)
    (out / "numbers.json").write_text(json.dumps(measured(today, new), indent=1) + "\n", encoding="utf-8")
    if options.stills:
        return
    for street in plan.STREETS:
        arguing(out / f"arguing-{street}.webp", street, (today, new))
        walked_past(out / f"street-{street}.webp", street, (today, new), lambda s: s.convert("RGB"))
    walked_past(out / "street-dusk.webp", NORTH, (today, new), base.dark)


if __name__ == "__main__":
    main()
