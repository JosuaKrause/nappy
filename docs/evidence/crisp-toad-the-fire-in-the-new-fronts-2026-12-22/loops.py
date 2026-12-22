"""Makes the burning building's loops for the new house fronts: way B's fire at the size of their openings.

    uv run --with numpy==2.3.5 python loops.py --seen DIR --openings DIR --patch FILE --out DIR

Run from the root of the repository. `--seen` is what `simulate.py` of `burning-building-fire-2026-12-14` wrote,
`--openings` what `openings.py` here rendered, and `--patch` that folder's drawing of the burnt patch of roof (`drawn.py`),
rendered at 7 times its size. The simulated fire, how a loop of eight pictures is closed, its colors and its dark line of three quarters of
a pixel are that folder's (`pixels.py`, `rooms.py`), used from there. What is new is the size: nothing is made larger
afterwards, the simulation is looked at from nearer, and the line stays as thin as it is everywhere in the game.

Every loop is its light on the wall, its burnt frame, the fire in the room and the flame in one picture, as today's are. Each
is cut to what it needs. `places.json` has the canvas of each and the point of it that lies on the ground point of the part of
the front it burns in: the west end of its first bay on its floor's line. A window of a ground floor has loops of its own, with its bars between the
fire in the room and the flame that licks out before them. `roof` is placed by its hole. The smoke along the wall's head is today's strip.
"""

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
FIRST = HERE.parent / "burning-building-fire-2026-12-14"


def script(name):
    spec = importlib.util.spec_from_file_location(name, FIRST / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


merged = script("merged")
rooms, pixels, drawn = merged.rooms, merged.pixels, merged.drawn
FRAMES, FINE, TILE = pixels.FRAMES, pixels.FINE, pixels.TILE

# How much larger a window's fire is than today's: its opening is 26 by 33 pixels where it is 12 by 16, its floor 64 for 32.
LARGER = 2.1
# The flames: the scene, its first moment, how high the sill is in it, and the canvas with the middle of the sill on it.
FLAMES = {
    "a": ("big", 60, 0.16, (112, 142), (42, 136)),
    "b": ("big", 100, 0.16, (112, 142), (42, 136)),
    "c": ("small", 80, 0.13, (84, 92), (36, 86)),
}
# Each opening: its canvas and ground point (of `CityKit`'s burnt part), and the fires in its rooms: the scene and the first
# moment, where the middle of its foot is from the ground point, and how much wider and higher than the simulated one.
OPENINGS = {
    "window": (
        (64, 88), (0, 90),
        [("small", 40, (28.6, -19.0), (2.0, 1.05)), ("small", 94, (36.8, -19.0), (1.7, 0.76))],
    ),
    "window_tall": (
        (64, 88), (0, 90),
        [("small", 40, (28.4, -10.0), (2.1, 1.25)), ("small", 94, (37.0, -10.0), (1.75, 0.92))],
    ),
    "door": (
        (64, 100), (0, 90),
        [("big", 70, (27.0, -4.0), (1.8, 1.2)), ("small", 60, (40.0, -4.0), (2.0, 1.9))],
    ),
    "shop": (
        (144, 110), (8, 96),
        [
            ("big", 96, (22.0, -3.0), (2.0, 1.15)),
            ("small", 50, (60.0, -11.0), (2.0, 1.0)),
            ("big", 54, (82.0, -11.0), (2.4, 0.8)),
            ("small", 100, (106.0, -11.0), (2.1, 1.12)),
        ],
    ),
    "porch": (
        (112, 132), (-8, 120),
        [("big", 70, (56.0, -18.0), (1.5, 0.8)), ("small", 60, (68.0, -18.0), (1.4, 1.2))],
    ),
}  # fmt: skip
DARK = "#2a1413"  # the back of a room
PORCH = (40, -55, 88, -20)  # what is open between a portico's two columns: `CityKit._PORCH`
SILLS = {"window": -20.0, "window_tall": -11.0, "window_barred": -20.0}
BARRED = (19, -53, 45, -20)  # the opening the bars stand before: `CityKit._SASHES`
LICKS_OUT = 9  # about how far over the sill a flame comes out between the bars
# The light: a pool that is gone at the ends of the window's own bay and floor.
LIGHT = {"window": ((32.0, -36.5), (32.0, 36.0)), "window_tall": ((32.0, -33.0), (32.0, 38.0))}
# The smoke of a burning ground floor: the canvas, the foot, the scale, and where the foot is from the ground point.
DOORWAY_SMOKE = ((84, 96), (30, 86), 0.8)
SMOKES = {"door": (32.0, -58.0), "shop": (84.0, -58.0)}
# The fire on the roof: the scene, its canvas and foot, and how much larger than today's; its smoke is as
# large as today's, since what is behind a house is no farther away.
ROOF, ROOF_LARGER = ("roof", 70, 0.03, (84, 102), (36, 90)), 1.4
BLACK = np.array(pixels.rgb(drawn.INK)) * 0.55  # the bars before the fire


def fields(seen, scene, start, n, part, across, above):
    """One amount of a simulated scene at points in tiles from the middle of what burns there."""
    kept, box = seen[scene]
    rows, cols = kept[part].shape[1:]
    fine = cols / (box[1][0] - box[0][0])
    found = pixels.moment(kept, start, 2, n, part)
    return pixels.at_points(found, (across - box[0][0]) * fine - 0.5, rows - (above - box[0][2]) * fine - 0.5)


def flame(which, n, seen, larger=LARGER):
    """What comes out of a window or burns on the roof: `pixels.picture`, seen from nearer. Its smoke fades out before the
    end of the simulated air, which is no more than 67 pixels to the east of a window's middle."""
    scene, start, up, (wide, high), foot = which
    x, y = rooms.points((wide, high))
    across, above = (x - foot[0]) / TILE / larger, up + (foot[1] - y) / TILE / larger
    burns, cover, light = (fields(seen, scene, start, n, part, across, above) for part in ("flame", "cover", "light"))
    v = (foot[1] - y) / foot[1]
    color = pixels.tones((0.02 + 0.3 * light.clip(0, 1) + 0.1 * v).clip(0, 1))
    edge = np.minimum(y / 20, np.minimum(x, wide - x) / 10).clip(0, 1)
    amount = cover * np.minimum(edge, np.minimum(y / 34, (min(wide, foot[0] + 64) - x) / 30).clip(0, 1))
    alpha = np.select([amount > 0.62, amount > 0.36, amount > 0.18], [0.92, 0.62, 0.3], 0.0)
    burns = burns * edge
    down = y - foot[1]
    if scene == "roof":  # round at its foot, as what lies on the roof is
        down = down + larger * (5.0 * ((x - foot[0]) / larger / 11.0) ** 2 - 3.0)
    burns[down > 0.5] = 0
    low, middle, spot = pixels.STEPS[scene]
    burning = burns > low
    line = pixels.grown(burning, 3)
    line[down > 1.2] = False
    color[line], alpha[line] = pixels.rgb(drawn.INK), 0.95
    for least, code in ((low, drawn.RIM), (middle, drawn.MIDDLE), (spot, drawn.SPOT)):
        color[burns > least] = pixels.rgb(code)
    alpha[burning] = 1.0
    return pixels.averaged(color, alpha)


def room(name, n, seen):
    """The burning room, all over the canvas: the front is laid over it, and only its hole lets it be seen."""
    size, ground, fires = OPENINGS[name]
    x, y = rooms.points(size)
    x, y = x - ground[0], y - ground[1]
    burns = np.zeros(x.shape)
    for scene, start, (middle, low), (broad, tall) in fires:
        found = fields(seen, scene, start, n, "flame", (x - middle) / TILE / broad, 0.14 + (low - y) / TILE / tall)
        burns = np.maximum(burns, np.where(y < low + 2, found, 0.0))
    color = np.zeros((*x.shape, 3))
    color[:] = pixels.rgb(DARK)
    near = pixels.blurred(burns, 8 * FINE)
    color[near > 0.02] = pixels.rgb(rooms.RED)
    color[near > 0.10] = pixels.rgb(rooms.GLOWING)
    for least, code in zip(rooms.STEPS, (drawn.RIM, drawn.MIDDLE, drawn.SPOT), strict=True):
        color[burns > least] = pixels.rgb(code)
    return pixels.averaged(color, np.ones(x.shape))


def opened(folder, name):
    return Image.open(folder / f"{name}.png").convert("RGBA")


def in_its_bays(made, ground, wide):
    """A front without the shade it throws past its bays, which the whole part under the fire has thrown already."""
    kept = Image.new("RGBA", made.size)
    box = (ground[0], 0, ground[0] + wide, made.height)
    kept.paste(made.crop(box), box[:2])
    return kept


def masked(made, hole):
    """The room where any of its hole is in a pixel, whole: the front over it covers the rest of that pixel."""
    made.putalpha(hole.getchannel("A").point(lambda v: 255 if v > 0 else 0))
    return made


def pool(name, strength):
    """The light on the wall round a window."""
    size, ground, _fires = OPENINGS[name]
    (cx, cy), (rx, ry) = LIGHT[name]
    high = size[1] + 12  # it reaches under the floor's line
    y, x = np.mgrid[0:high, 0 : size[0]] + 0.5
    away = np.hypot((x - ground[0] - cx) / rx, (y - ground[1] - cy) / ry)
    share = 0.5 + 0.5 * np.cos(np.pi * ((away - 0.3) / 0.7).clip(0, 1))
    made = np.zeros((high, size[0], 4))
    made[..., :3] = pixels.rgb("#ff9a3c")
    made[..., 3] = 255 * 0.62 * strength * share
    made[made[..., 3] < 0.5] = 0
    return Image.fromarray(made.round().astype(np.uint8), "RGBA")


AT, PAGE = (120, 260), (420, 340)


def together(layers):
    """Layers one over the other, each with where its own corner is from the ground point."""
    page = Image.new("RGBA", PAGE)
    for made, (x, y) in layers:
        page.alpha_composite(made, (AT[0] + round(x), AT[1] + round(y)))
    return page


def cut(loop):
    boxes = [one.getbbox() for one in loop]
    box = [min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)]
    return [one.crop(box) for one in loop], [AT[0] - box[0], AT[1] - box[1]]


def bars(options, rust):
    """The bars of a ground floor's window, black before the fire, with so much of their rust as its light falls on them."""
    made = np.array(opened(options.openings, "bars"), float)
    made[..., :3] = BLACK + made[..., :3] * rust
    return Image.fromarray(made.round().astype(np.uint8), "RGBA")


def between_the_bars(options, burns, n):
    """A flame in two layers with the bars between them: its foot, which burns in the room, and all of it from where it
    licks out, over a ragged line that moves with it."""
    behind, out = np.array(burns), np.array(burns)
    y, x = np.mgrid[0 : burns.height, 0 : burns.width]
    x, y, turn = x - AT[0], y - AT[1], 2 * np.pi * n / FRAMES
    west, top, east, sill = BARRED
    behind[(x < west) | (x >= east) | (y < top) | (y >= sill)] = 0
    out[y > sill - LICKS_OUT - 4 * np.sin(x / 2.6 + turn) - 2.5 * np.sin(x / 5.1 - turn + 1)] = 0
    page = (-AT[0], -AT[1])
    return [(Image.fromarray(behind), page), (bars(options, 0.42), (0, -90)), (Image.fromarray(out), page)]


def windows(options, seen):
    flames = {kind: [flame(FLAMES[kind], n, seen) for n in range(FRAMES)] for kind in FLAMES}
    for style, sill in SILLS.items():
        _size, ground, _fires = OPENINGS["window" if style == "window_barred" else style]
        barred = style == "window_barred"
        style_of = "window" if barred else style
        front, hole = opened(options.openings, style_of), opened(options.openings, f"{style_of}_hole")
        inside = [masked(room(style_of, n, seen), hole) for n in range(FRAMES)]
        for kind in (*FLAMES, "alight"):
            fire = flames.get(kind)
            amount = [merged.alight(one) for one in (fire or inside)]
            loop = []
            for n in range(FRAMES):
                strength = (1.0 if fire else 0.6) * (0.75 + 0.25 * amount[n] / max(amount))
                corner = (-ground[0], -ground[1])
                layers = [(pool(style_of, strength), corner), (inside[n], corner), (front, corner)]
                if fire:
                    foot = FLAMES[kind][4]
                    burns = together([(fire[n], (32 - foot[0], sill - foot[1]))])
                    layers += between_the_bars(options, burns, n) if barred else [(burns, (-AT[0], -AT[1]))]
                elif barred:
                    layers.append((bars(options, 0.18), corner))
                loop.append(together(layers))
            yield f"{style}_{kind}", *cut(loop)


def ground_floor(options, seen):
    pixels.LOOPS["smoke"] = ("smoke", 132, 2, (0.0, 0.3), 1.25)
    rooms.SMOKE = DOORWAY_SMOKE
    over = [rooms.smoke(n, seen) for n in range(FRAMES)]
    for name, (x, y) in SMOKES.items():
        _size, ground, _fires = OPENINGS[name]
        front, hole = opened(options.openings, name), opened(options.openings, f"{name}_hole")
        front = in_its_bays(front, ground, 128 if name == "shop" else 64)
        corner = (-ground[0], -ground[1])
        foot = DOORWAY_SMOKE[1]
        yield (
            name,
            *cut(
                [
                    together(
                        [
                            (masked(room(name, n, seen), hole), corner),
                            (front, corner),
                            (over[n], (x - foot[0], y - foot[1])),
                        ]
                    )
                    for n in range(FRAMES)
                ]
            ),
        )
    _size, ground, _fires = OPENINGS["porch"]
    front, hole = opened(options.openings, "porch"), opened(options.openings, "porch_hole")
    loop = []
    for n in range(FRAMES):
        page = together([(masked(room("porch", n, seen), hole), (8, -120)), (front, (8, -120))])
        kept = Image.new("RGBA", PAGE)
        box = (AT[0] + PORCH[0], AT[1] + PORCH[1], AT[0] + PORCH[2], AT[1] + PORCH[3])
        kept.paste(page.crop(box), box[:2])
        loop.append(kept)
    yield "porch", *cut(loop)


def roof(options, seen):
    """The hole in the roof with its fire and its smoke. The patch is a drawing, which is brought to its size from a much
    finer one."""
    rooms.SMOKE = merged.ROOF_SMOKE
    patch = Image.open(options.patch).convert("RGBA")
    patch = patch.resize(
        (round(patch.width * ROOF_LARGER / 7), round(patch.height * ROOF_LARGER / 7)), Image.Resampling.BOX
    )
    foot, smoke = ROOF[4], merged.ROOF_SMOKE[1]
    loop = [
        together(
            [
                (rooms.smoke(n, seen), (-smoke[0], -smoke[1])),
                (patch, (-25 * ROOF_LARGER, -12 * ROOF_LARGER)),
                (flame(ROOF, n, seen, ROOF_LARGER), (-foot[0], -foot[1])),
            ]
        )
        for n in range(FRAMES)
    ]
    yield "roof", *cut(loop)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("seen", "what simulate.py wrote"),
        ("openings", "what openings.py rendered"),
        ("patch", "the burnt patch of roof at seven times its size"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    seen = {}
    for scene in ("small", "big", "smoke", "roof"):
        box = json.loads((options.seen / f"{scene}.json").read_text())["box"]
        seen[scene] = (dict(np.load(options.seen / f"{scene}.npz")), box)
    layout = {}
    for name, loop, foot in (*windows(options, seen), *ground_floor(options, seen), *roof(options, seen)):
        layout[name] = [list(loop[0].size), foot]
        for n, made in enumerate(loop):
            made.save(options.out / f"{name}_{n}.png")
    table = {name: {"canvas": size, "ground_point": foot} for name, (size, foot) in layout.items()}
    (options.out / "places.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8")
    print(len(layout), "loops")


if __name__ == "__main__":
    main()
