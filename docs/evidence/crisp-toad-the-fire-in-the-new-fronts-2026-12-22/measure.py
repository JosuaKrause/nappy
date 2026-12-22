"""Counts what the new fronts' fire costs beside today's, and checks the loops.

    uv run --with numpy==2.3.5 python measure.py --today DIR --loops DIR --out FILE

Run from the root of the repository. `--today` holds the merged loops of `burning-building-fire-2026-12-14`, `--loops` what
`loops.py` wrote. FILE gets, for fronts as wide as today's record counts them: how many pictures are drawn, their areas added up
in screens of 640 by 360, and the memory of the loops. It stops when a window's loop leaves part of a whole window showing, when
a loop's light reaches the end of its bay, or when two pictures in turn are nearly the same.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import house as houses  # noqa: E402

SCREEN = 640 * 360
STRIP = (160, 120)  # what of a strip of today's smoke lies over the wall's head
FRONTS = {
    "three tiles of two": (3, 2),
    "eight tiles of three": (8, 3),
    "ten tiles of three": (10, 3),
    "22 tiles of four": (22, 4),
}


def array(made):
    return np.asarray(made.convert("RGBA")).astype(int)


def kinds(cells):
    ends = {floor: max(b for b, f in cells if f == floor) for _b, floor in cells}
    return [houses.kind_of(b, f, b == ends[f], len(cells) >= houses.QUIET_FROM) for b, f in cells]


def cost(table, style, cells, ground, wide, bars=0):
    sizes = (
        [table[f"{style}_{kind}"][0] for kind in kinds(cells)]
        + [table[name][0] for name in ground]
        + [table["roof"][0]]
    )
    sizes += [table["bars"][0]] * bars if bars else []
    smoke = max(1, round((wide - 74) / 80)) / 2
    area = sum(a * b for a, b in sizes) + smoke * STRIP[0] * STRIP[1]
    return {"pictures": len(sizes) + int(np.ceil(smoke)), "screens": round(area / SCREEN, 2)}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("today", "loops", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    fire = houses.Fire(options.loops)
    new, old = fire.table, json.loads((options.today / "layout.json").read_text(encoding="utf-8"))
    found = {"fronts": {}, "memory in KiB": {}, "least pixels that change": {}, "a window shows beside the fire": {}}
    for name, (cols, wall) in FRONTS.items():
        today = [(c, r) for r in range(1, wall) for c in range(cols)]
        bays = cols // 2
        below = max(0, bays - 3)  # a shop of two bays, a door, and windows behind bars
        cells = [(b, f) for f in range(1, wall) for b in range(bays)] + [(3 + b, 0) for b in range(below)]
        low = [one for one in cells if one[1] < max(1, wall // 2)] or cells  # a wall as many pixels high as today's
        found["fronts"][name] = {
            "new, as high in pixels": cost(
                new, "window", low, ["shop", "door"] if bays > 2 else ["door"], cols * 32, below
            ),
            "today": cost(old, "window", today, ["door"], cols * 32),
            "new": cost(new, "window", cells, ["shop", "door"] if bays > 2 else ["door"], cols * 32, below),
        }
    for name, table in (("today", {k: v for k, v in old.items() if not k.startswith("glow")}), ("new", new)):
        each = {k: round(v[0][0] * v[0][1] * 4 * (1 if k == "bars" else 8) / 1024) for k, v in table.items()}
        found["memory in KiB"][name] = {"all": sum(each.values()), **each}
    for loop, (_size, foot) in new.items():
        if loop == "bars":
            continue
        pictures = [array(fire.picture(loop, n)[0]) for n in range(8)]
        changes = [int((np.abs(pictures[n] - pictures[n - 1]).max(axis=2) > 24).sum()) for n in range(8)]
        found["least pixels that change"][loop] = min(changes)
        assert min(changes) > 40, f"{loop} hardly moves"
        if loop.endswith("alight"):
            for one in pictures:  # the light alone is what is there at the canvas's ends
                assert one[:, 0, 3].max() <= 6 and one[:, -1, 3].max() <= 6, f"{loop} has an edge"
        if loop.startswith("window"):
            tall = "tall" in loop
            for path in sorted(houses.PARTS.glob("window_*.png")):
                if "burnt" in path.name or ("tall" in path.name) != tall or "bars" in path.name:
                    continue
                whole = array(houses.part(path.stem))
                at = houses.PLACES[path.stem]["ground_point"]
                least = np.full(whole.shape[:2], 255)
                for one in pictures:
                    cover = np.zeros((300, 300), int)
                    y, x = 150 - foot[1], 100 - foot[0]
                    cover[y : y + one.shape[0], x : x + one.shape[1]] = one[..., 3]
                    y, x = 150 - at[1], 100 - at[0]
                    least = np.minimum(least, cover[y : y + whole.shape[0], x : x + whole.shape[1]])
                bare = int(((whole[..., 3] > 200) & (least < 200)).sum())
                row = found["a window shows beside the fire"]
                row[path.stem] = max(bare, row.get(path.stem, 0))
    options.out.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(found))


if __name__ == "__main__":
    main()
