"""Renders the parts of a front that the fronts' first folder has not: torn sheets, the resistance's signs on shutters,
on boards and on paper, and a house window boarded up and one with its panes broken.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python missing.py -- \
        --out DIR --today DIR [--only NAME ...] [--card]

The walls, the sheets, the signs, the shops and the windows are those of `azure-lynx-all-the-fronts-2026-12-19`, run from
there and changed in nothing; `make.py` of that folder says where each part's ground point is. DIR gets NAME.png at the
game's size and `missing.json`, the ground point of each on its picture.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / f"azure-lynx-{which}") for which in ("all-the-fronts-2026-12-19", "one-shop-one-door-2026-12-15")
]

import graffiti  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import posters  # noqa: E402
from drawing import blend, save  # noqa: E402
from fronts import SASH  # noqa: E402
from shut import RAW, shards  # noqa: E402

PAIRS = range(len(graffiti.PAIRS))
WINDOW_FOOT, SHEET_FOOT = [0, 66], [-16, 54]


class GivenUp(houses.Window):
    """A window of a house nobody lives in: boarded up, or with its panes broken."""

    def with_bare(self):
        """An empty room, one curtain left on its rod."""
        _back, rod = houses.striped_room(self, "6f7a7a", "555f61")
        self.curtain(1, rod)

    def boarded(self):
        """Four planks across it, one of them too short. Before a house's wall they are nailed to the stone; behind the
        bars of a ground floor there is no room for that, and they are cut to the opening."""
        half, z0, high = self.WIDE / 2, self.z0, self.z1 - self.z0
        reach, y, thick = (half - 0.4, -0.2, 0.8) if self.caged else (half + 4.4, -3.4, 1.2)
        for k, (share, turn, short) in enumerate(((0.13, 0.7, 0), (0.38, -0.6, 0), (0.63, 0.5, 5.0), (0.87, -0.8, 0))):
            z, turn = z0 + high * share, turn * (0.4 if self.caged else 1.0)
            a, b = (-reach, z - turn), (reach - short, z + turn)
            kit.plank(self.scene, a, b, 9.0, y, thick, RAW[k % 3])

    def __init__(self, scene, middle, floor, within, before=None, barred=False):
        self.caged, self.smashed = barred, before is None
        super().__init__(scene, middle, floor, within, before, barred)

    def sashes(self):
        """The two sashes; where the panes are broken one of the four is whole and the others are teeth in the putty."""
        if not self.smashed:
            super().sashes()
            return
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle, a, b = (z0 + z1) / 2, -half + 1.0, half - 1.0
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), blend(SASH, "000000", 0.12), 0.15)
        for low, high, y, seed in ((middle - 0.6, z1 - 0.8, 1.6, 4), (z0 + 0.4, middle + 0.8, 3.5, 12)):
            scene.thing(3, 2)
            scene.frame(a, b, low, high, y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.box((-0.45, y + 0.1, low), (0.45, y + 1.4, high), SASH, 0.12)
            for side in (-1, 1):
                p, q = sorted((side * 0.4, side * (half - 2.4)))
                if (seed, side) == (4, -1):
                    scene.thing(0, 0)
                    scene.glass(p, q, low + 1.4, high - 1.2, y + 0.6, lean=-0.012)
                else:
                    shards(scene, p, q, low + 1.4, high - 1.2, y + 0.4, seed + side, 9)


def windows():
    made = {}
    for name, how in {"boarded": ("dark drawn", "boarded"), "broken": ("dark bare",)}.items():
        for barred in (False, True):
            build = make.bay(lambda s, w=how, b=barred: GivenUp(s, make.MIDDLE, 1, *w, barred=b), make.WINDOW_HOLE)
            made[f"window_{name}{'_bars' if barred else ''}"] = (build, *make.WINDOW)
    return made


def torn_sheets(today):
    """Each of the six sheets with each of the game's three tears."""
    made = {}
    for number, kind in enumerate(posters.KINDS):
        for tear in "abc":

            def build(scene, kind=kind, tear=tear, number=number):
                posters.TEARS[kind] = tear
                return posters.Poster(scene, make.MIDDLE, today, kind, True, number)

            made[f"poster_{kind}_torn_{tear}"] = (make.bay(build, None), 16, 18, (32, 36))
    return made


def signs():
    """The signs on a shut shop's shutter, on a boarded up one's boards and on paper, in every pair of colors. The paper is
    one sheet, the first; `make.py` calls it by its name."""
    on = {f"sign_{sign}_{pair}_{what}": (what, sign, pair)
          for what in ("shutter", "boards") for sign in graffiti.SIGNS for pair in PAIRS}  # fmt: skip
    paper = {f"sign_{sign}_{pair}_paper": ("leader", sign, pair)
             for sign in (*graffiti.SIGNS, graffiti.SMALL) for pair in PAIRS}  # fmt: skip
    return on | paper


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings, four points to a pixel")
    parser.add_argument("--only", nargs="*", help="these parts alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    parts, sprayed = windows() | torn_sheets(options.today), signs()
    make.SIGNS.update(sprayed)
    unknown = set(options.only or ()) - {*parts, *sprayed}
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    options.out.mkdir(parents=True, exist_ok=True)
    for name, (build, west, foot, size) in parts.items():
        if options.only is None or name in options.only:
            save(kit.Part(build(), west, foot, size, options.out, options.samples).small, options.out / f"{name}.png")
            print("made", name, flush=True)
    for name in sprayed:
        if options.only is None or name in options.only:
            save(make.sprayed(name, options.today, options.out, options.samples), options.out / f"{name}.png")
            print("made", name, flush=True)
    table = {name: WINDOW_FOOT if name.startswith("window") else SHEET_FOOT for name in parts}
    table |= {name: list(graffiti.place(sign)[1]) for name, (_what, sign, _pair) in sprayed.items()}
    (options.out / "missing.json").write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
