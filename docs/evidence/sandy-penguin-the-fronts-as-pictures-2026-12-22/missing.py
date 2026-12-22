"""Renders the parts of a front that the fronts' first folder has not: torn sheets, the resistance's signs on shutters,
on boards and on paper, a house window boarded up and one with its panes broken, the burnt windows of a floor right
under the roof's ledge behind bars and tall, a public building's portico after a fire, with a floor above it and with
the ledge, and the line down a house's side.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python missing.py -- --out DIR --today DIR [--only NAME ...] [--card]

The walls, the sheets, the signs, the shops and the windows are those of `azure-lynx-all-the-fronts-2026-12-19`, run
from there and changed in nothing. DIR gets NAME.png at the game's size; `places.py` says where each part's ground point
is on its picture.
"""

import argparse
import math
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
import numpy as np  # noqa: E402
from drawing import blend, save, up  # noqa: E402
from fronts import BAY, BRASS_DARK, SASH, STONE, boards, room  # noqa: E402
from shut import CHAR, CHAR_DARK, CHAR_LIGHT, RAW, flames_left, shards  # noqa: E402

PAIRS = range(len(graffiti.PAIRS))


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


# The soot of `window_burnt_top`, so low that it ends on the ledge.
SHORT_SOOT, BURNT_WINDOW = 12.5, (0, 64 + 2, (64, 88))


def burnt_under_the_ledge():
    """The burnt windows of a floor right under the roof's ledge that `make.py` has not: that of a house of one floor,
    behind its bars, and a tall one."""
    made = {}
    for name, kind, hole, barred in (
        ("window_burnt_top_bars", houses.Window, make.WINDOW_HOLE, True),
        ("window_tall_burnt_top", houses.TallWindow, make.TALL_HOLE, False),
    ):
        build = make.bay(
            lambda s, k=kind, b=barred: houses.burnt_window(k, SHORT_SOOT, b)(s, make.MIDDLE, 1), hole
        )
        made[name] = (build, *BURNT_WINDOW)
    return made


class BurntPortico(houses.Portico):
    """The portico after a fire: its stone black, one leaf of its doors gone and one charred, the hall burnt out behind
    them, and where a `wall` goes on over its pediment soot on it, where the smoke came out of the porch."""

    def __init__(self, scene, middle, wall=True):
        super().__init__(scene, middle)
        houses.burnt_colors(scene, {*RAW, "8fa0a3", CHAR, CHAR_LIGHT, CHAR_DARK}, 0.5)
        scene.dx = middle
        if wall:
            flames_left(scene, -40, 40, up(66), 46.0, ((-22, 17, 0.72), (3, 22, 1.0), (25, 15, 0.8)))
        scene.dx = 0.0

    def doors(self):
        scene, y, z0 = self.scene, self.DEEP, 7.4
        top = z0 + up(48) - 1
        room(scene, -18, 18, y + 5, y + 40, z0, top + 12, CHAR, CHAR_DARK, 0, boards(-18, 18, y + 5, y + 40, z0))
        for a, b in (((-13, y + 9, z0 + 2), (6, y + 26, z0 + 50)), ((2, y + 8, z0 + 2), (-9, y + 30, z0 + 40))):
            scene.thing(3, 2)
            scene.tube([a, b], 1.7, CHAR_LIGHT, 4)
        scene.thing(4, 2)
        scene.frame(-19.5, 19.5, z0, top + 12.0, y - 2.0, y + 5, (3.5, 3.5, 0, 3.0), STONE, 0.4)
        scene.thing(3, 1)
        scene.box((-16, y + 0.4, top), (16, y + 2.4, top + 1.6), CHAR, 0.2)
        shards(scene, -15, 15, top + 2.0, top + 8.8, y + 1.4, 6, 5)
        # The leaf that stands, charred through at its head.
        scene.thing(4, 2)
        scene.box((0.4, y + 0.6, z0), (15.9, y + 2.4, top - 7.0), CHAR_LIGHT, 0.2)
        for low, high in ((2.0, 17.0), (19.0, 39.0)):
            scene.panel(2.2, 14.1, z0 + low, z0 + high, y - 0.4, 1.0, CHAR, CHAR_DARK)
        scene.thing(2, 1)
        ring = [(4.5 + 1.5 * math.cos(math.tau * k / 14), y - 1.0, z0 + 29.0 + 1.6 * math.sin(math.tau * k / 14))
                for k in range(15)]  # fmt: skip
        scene.tube(ring, 0.36, BRASS_DARK, 7)


def portico():
    """The burnt portico, and the one of a house of one floor, which has the ledge and the roof behind its pediment
    and so no soot over it."""
    made = {}
    for name, wall, high in (("portico_burnt", True, 132), ("portico_burnt_top", False, 104)):
        burnt = make.bay(lambda s, w=wall: BurntPortico(s, BAY, w), BurntPortico.hole(BAY), 2 * BAY)
        made[name] = (burnt, 8, -12, (112, high))
    return made


EDGE = (51, 45, 51)  # the line `sheets.py` of the first folder draws down each side of a house


def edge():
    """That line, a floor of it: one pixel wide, the same at both ends of a house and on a burnt one."""
    return np.concatenate([np.tile(np.array(EDGE) / 255.0, (64, 1, 1)), np.ones((64, 1, 1))], axis=2)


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
    """The signs on a shut shop's shutter, on a boarded up one's boards and on paper, in every pair of colors.
    The paper is one sheet, the first; `make.py` calls it by its name."""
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
    parts, sprayed = windows() | burnt_under_the_ledge() | portico() | torn_sheets(options.today), signs()
    make.SIGNS.update(sprayed)
    unknown = set(options.only or ()) - {"edge", *parts, *sprayed}
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    options.out.mkdir(parents=True, exist_ok=True)
    if options.only is None or "edge" in options.only:
        save(edge(), options.out / "edge.png")
    for name, (build, west, foot, size) in parts.items():
        if options.only is None or name in options.only:
            save(kit.Part(build(), west, foot, size, options.out, options.samples).small, options.out / f"{name}.png")
            print("made", name, flush=True)
    for name in sprayed:
        if options.only is None or name in options.only:
            save(make.sprayed(name, options.today, options.out, options.samples), options.out / f"{name}.png")
            print("made", name, flush=True)


if __name__ == "__main__":
    main()
