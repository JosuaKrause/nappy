"""Makes the burning building's loops for the stone of the public buildings: a window's fire with nothing of its frame,
for whatever stands round it, and the fire behind the doors of the three entrances.

    uv run --with numpy==2.3.5 python fire.py --seen DIR --openings DIR --doorways DIR --out DIR

Run from the root of the repository. `--seen` and `--openings` are what `loops.py` of
`crisp-toad-the-fire-in-the-new-fronts-2026-12-22` is given, and `--doorways` what `doorways.py` here rendered. The
fire, its sizes, its light, its bars and how a loop is put together are `loops.py`'s, run from there and
changed in nothing.

`window_open` and `window_open_barred` are that script's `window` and `window_barred`, less the lintel, the sill and the
soot round the opening: the burnt window under the loop has its own, or the heavy stone laid over it has. Their light is
weaker over the window's head, so that this soot stays dark. DIR gets the
pictures and `places_stone.json`, in the form of `places.json`.
"""

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
SCRIPT = HERE.parent / "crisp-toad-the-fire-in-the-new-fronts-2026-12-22" / "loops.py"
spec = importlib.util.spec_from_file_location("loops", SCRIPT)
loops = importlib.util.module_from_spec(spec)
spec.loader.exec_module(loops)

# Each entrance: its canvas and ground point (of `stone.py`'s part), and the fires in its hall, as `loops.OPENINGS` has
# them: one that fills the doorway where the leaf is gone, and one behind the fan over the leaf that stands.
DOORWAYS = {
    "entrance_vase": (
        (112, 116), (-8, 104),
        [("big", 70, (56.5, -9.0), (1.5, 1.25)), ("small", 60, (70.0, -9.0), (2.0, 2.3))],
    ),
    "entrance_framed": (
        (112, 142), (-8, 130),
        [("big", 86, (56.5, -11.0), (1.5, 1.2)), ("small", 74, (70.0, -11.0), (2.0, 2.2))],
    ),
    "entrance_face": (
        (112, 100), (-8, 88),
        [("big", 102, (56.5, -11.0), (1.5, 0.95)), ("small", 88, (70.0, -11.0), (2.0, 1.8))],
    ),
}  # fmt: skip
loops.OPENINGS |= DOORWAYS


def within(made, box):
    """A picture with nothing outside the `box`, measured from the ground point of the window's canvas."""
    ground = loops.OPENINGS["window"][1]
    kept = Image.new("RGBA", made.size)
    box = (box[0] + ground[0], box[1] + ground[1], box[2] + ground[0], box[3] + ground[1])
    kept.paste(made.crop(box), box[:2])
    return kept


def light(strength):
    """The light on the wall round a window, weaker over its head, where the stone is black with soot and stays so."""
    made = np.array(loops.pool("window", strength), float)
    over = loops.OPENINGS["window"][1][1] + loops.BARRED[1] - np.arange(len(made)) - 0.5
    made[..., 3] *= (1.0 - over / 8.0).clip(0.3, 1.0)[:, None]
    return Image.fromarray(made.round().astype(np.uint8), "RGBA")


def windows(options, seen):
    frames, ground = range(loops.FRAMES), loops.OPENINGS["window"][1]
    corner, page = (-ground[0], -ground[1]), (-loops.AT[0], -loops.AT[1])
    front = within(loops.opened(options.openings, "window"), loops.BARRED)
    hole = loops.opened(options.openings, "window_hole")
    inside = [loops.masked(loops.room("window", n, seen), hole) for n in frames]
    flames = {kind: [loops.flame(how, n, seen) for n in frames] for kind, how in loops.FLAMES.items()}
    for barred in (False, True):
        for kind in (*loops.FLAMES, "alight"):
            fire = flames.get(kind)
            amount = [loops.merged.alight(one) for one in (fire or inside)]
            loop = []
            for n in frames:
                strength = (1.0 if fire else 0.6) * (0.75 + 0.25 * amount[n] / max(amount))
                layers = [(light(strength), corner), (inside[n], corner), (front, corner)]
                if fire:
                    foot = loops.FLAMES[kind][4]
                    burns = loops.together([(fire[n], (32 - foot[0], loops.SILLS["window"] - foot[1]))])
                    layers += loops.between_the_bars(options, burns, n) if barred else [(burns, page)]
                elif barred:
                    layers.append((loops.bars(options, 0.18), corner))
                loop.append(loops.together(layers))
            yield f"window_open_{'barred_' if barred else ''}{kind}", *loops.cut(loop)


def doorways(options, seen):
    """The hall burning behind an entrance's door, as far as the stone leaves it open: each pixel that shows any of it
    is whole, with what it shows of the stone beside it."""
    for name, (_size, ground, _fires) in DOORWAYS.items():
        front, hole, inside = (loops.opened(options.doorways, name + end) for end in ("", "_hole", "_inside"))
        corner, loop = (-ground[0], -ground[1]), []
        for n in range(loops.FRAMES):
            made = loops.masked(loops.room(name, n, seen), hole)
            made.alpha_composite(front)
            loop.append(loops.together([(loops.masked(made, inside), corner)]))
        yield name, *loops.cut(loop)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("seen", "what simulate.py wrote"),
        ("openings", "what openings.py rendered"),
        ("doorways", "what doorways.py rendered"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    seen = {}
    for scene in ("small", "big"):
        box = json.loads((options.seen / f"{scene}.json").read_text())["box"]
        seen[scene] = (dict(np.load(options.seen / f"{scene}.npz")), box)
    table = {}
    for name, loop, foot in (*windows(options, seen), *doorways(options, seen)):
        table[name] = {"canvas": list(loop[0].size), "ground_point": foot}
        for n, made in enumerate(loop):
            made.save(options.out / f"{name}_{n}.png")
    (options.out / "places_stone.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8")
    print(len(table), "loops")


if __name__ == "__main__":
    main()
