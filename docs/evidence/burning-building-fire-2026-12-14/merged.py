"""Puts the layers of the fire together beforehand, so that the game draws one picture where there were three.

    uv run --with numpy==2.3.5 python merged.py --seen DIR --drawn DIR --simulated DIR --parts DIR --rooms DIR --out DIR

Run from the repository root, after `pixels.py`, `parts.py` and `rooms.py`, whose folders these are. It makes

- each window as one loop: its light, its burnt frame, the fire in the room and the flame, in four kinds (three flames
  and the room alone), for plain windows and for tall ones. The light goes up and down with the amount of fire in the
  same picture;
- the smoke as a strip five tiles wide that goes on into itself, so it can be laid out to any length and cut anywhere;
- the fire on the roof as one loop with its patch and a smoke of its own, and an entrance and a shopfront with theirs.

Every picture of a loop is cut to what the loop needs. `layout.json` has the size of each loop and the point of it that
is placed: for a window the corner of its cell, for the rest what `rooms.py` and `drawn.py` place.
"""

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent


def script(name):
    spec = importlib.util.spec_from_file_location(name, HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


rooms = script("rooms")
pixels, parts, drawn = rooms.pixels, rooms.parts, rooms.pixels.drawn
FRAMES = drawn.FRAMES
KINDS = {"a": "flame_a", "b": "flame_b", "c": "flame_c", "alight": None}
SILLS = {"window": 24, "window_tall": 28}
SOOT = {"window": -7, "window_tall": -4}  # where the soot ends: at the sill of the window above
AT = (48, 110)  # where the placed point is on the canvas everything is put together on
STRIP, COLUMNS = 160, ((40, 0), (120, 3))  # its width, and the columns in it: where each stands and how far ahead it is
# The smoke of the roof's fire and of the ground floor runs at the speed of the big one, a picture for each step.
ROOF_SMOKE = ((96, 104), (38, 92), 0.85)


def opened(folder, name):
    return Image.open(folder / f"{name}@1x.png").convert("RGBA")


def alight(made):
    """How many pixels of a picture are fire."""
    seen = np.asarray(made).astype(int)
    return int(((seen[..., 0] > 180) & (seen[..., 2] < 100) & (seen[..., 3] > 200)).sum())


def dimmed(made, strength):
    made = made.copy()
    made.putalpha(made.getchannel("A").point(lambda v: round(v * strength)))
    return made


def sooted(made, up, end):
    """A window whose soot is gone at row `end` of its cell: one picture lies over the window above, flame and all."""
    seen = np.array(made, float)
    rows = np.arange(made.height) - up + 0.5
    seen[..., 3] *= ((rows - end) / 10).clip(0, 1)[:, None]
    return Image.fromarray(seen.round().astype(np.uint8), "RGBA")


def together(layers):
    """Layers one over the other, each with where its own corner is from the placed point."""
    page = Image.new("RGBA", (160, 180))
    for made, (x, y) in layers:
        page.alpha_composite(made, (AT[0] + x, AT[1] + y))
    return page


def cut(loop):
    """The pictures of a loop cut to what any of them needs, and the placed point on them."""
    boxes = [one.getbbox() for one in loop]
    box = [min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)]
    return [one.crop(box) for one in loop], (AT[0] - box[0], AT[1] - box[1])


def windows(options):
    """Every kind of window, and by itself the light that is in each, for the check."""
    light, (west, top) = opened(options.parts, "light_narrow"), (0, 0)
    for style, sill in SILLS.items():
        for kind, flame in KINDS.items():
            up = parts.ROOMS[style][1]
            room = [sooted(opened(options.rooms, f"{style}_{n}"), up, SOOT[style]) for n in range(FRAMES)]
            fire = [opened(options.simulated, f"{flame}_{n}") if flame else None for n in range(FRAMES)]
            amount = [alight(a) if a else alight(b) for a, b in zip(fire, room, strict=True)]
            loop, glows = [], []
            for n in range(FRAMES):
                strength = (1.0 if flame else 0.6) * (0.75 + 0.25 * amount[n] / max(amount))
                glow = dimmed(light, strength)
                layers = [(glow, (west, top)), (room[n], (0, -up))]
                if flame:
                    foot = drawn.LAYOUT[flame][1]
                    layers.append((fire[n], (16 - foot[0], sill - foot[1])))
                loop.append(together(layers))
                glows.append(glow)
            yield f"{style}_{kind}", *cut(loop)
            if style == "window":
                yield f"glow_{kind}", glows, (0, 0)


def strip(options):
    """Two columns of smoke to a strip, what passes its east end coming in again at its west."""
    loop = []
    foot = drawn.LAYOUT["smoke"][1]
    for n in range(FRAMES):
        page = Image.new("RGBA", (5 * STRIP, 180))
        for k in range(1, 4):
            for x, ahead in COLUMNS:
                made = opened(options.rooms, f"smoke_{(n + ahead) % FRAMES}")
                page.alpha_composite(made, (STRIP * k + x - foot[0], AT[1] + 20 - foot[1]))
        loop.append(page.crop((2 * STRIP, 0, 3 * STRIP, 180)))
    rows = [one.getbbox() for one in loop]
    top, low = min(b[1] for b in rows), max(b[3] for b in rows)
    return [one.crop((0, top, STRIP, low)) for one in loop], (0, AT[1] + 20 - top)


def smoky(options, seen):
    """The roof's fire, the entrance and the shopfront, each with its smoke."""
    pixels.LOOPS["smoke"] = ("smoke", 132, 2, (0.0, 0.3), 1.25)  # every second moment, so a loop takes eight steps
    door = [rooms.smoke(n, seen) for n in range(FRAMES)]
    rooms.SMOKE = ROOF_SMOKE
    roof = [rooms.smoke(n, seen) for n in range(FRAMES)]
    (_size, foot, _scale), fire = ROOF_SMOKE, drawn.LAYOUT["roof_fire"][1]
    yield (
        "roof",
        *cut(
            [
                together(
                    [
                        (roof[n], (-foot[0], -foot[1])),
                        (opened(options.drawn, "roof_patch"), (-25, -12)),
                        (opened(options.simulated, f"roof_fire_{n}"), (-fire[0], -fire[1])),
                    ]
                )
                for n in range(FRAMES)
            ]
        ),
    )
    for name, middle in (("door", 16), ("shop", 46)):
        loop = [
            together([(opened(options.rooms, f"{name}_{n}"), (0, 0)), (door[n], (middle - 21, 9 - 52))])
            for n in range(FRAMES)
        ]
        yield name, *cut(loop)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("seen", "what simulate.py wrote"),
        ("drawn", "the pictures of drawn.py at 1x"),
        ("simulated", "what pixels.py made"),
        ("parts", "the drawings of parts.py at 1x"),
        ("rooms", "what rooms.py made"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    box = json.loads((options.seen / "smoke.json").read_text())["box"]
    seen = {"smoke": (dict(np.load(options.seen / "smoke.npz")), box)}
    layout = {}
    for name, loop, foot in (*windows(options), ("smoke", *strip(options)), *smoky(options, seen)):
        layout[name] = [list(loop[0].size), list(foot)]
        for n, made in enumerate(loop):
            made.save(options.out / f"{name}_{n}@1x.png")
    (options.out / "layout.json").write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8")
    print(layout)


if __name__ == "__main__":
    main()
