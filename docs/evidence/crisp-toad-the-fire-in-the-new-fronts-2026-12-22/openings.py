"""Renders the openings of the new house fronts as they stand while they burn, with nothing where one looks into the
house, for the fire to be seen there.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python openings.py -- --out DIR [--only NAME ...] [--card]

The models are the burnt ones of `azure-lynx-all-the-fronts-2026-12-19` and `sandy-penguin-the-fronts-as-pictures-2026-12-22`,
run from there and changed in nothing: `window_burnt_top`, whose soot is low, since a fire's own smoke stands over it, and the
tall one, the door, the shop and the portico. The planks across the door and the shop's door are left out: nobody has nailed
them up yet. The bars of a ground floor are a picture of their own.

DIR gets NAME.png at the game's size, on the canvas and with the ground point of the burnt part, and NAME_hole.png, white
where the room is seen, whatever of the front stands before it there.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / "sandy-penguin-the-fronts-as-pictures-2026-12-22"),
    str(RECORDS / "azure-lynx-all-the-fronts-2026-12-19"),
    str(RECORDS / "azure-lynx-one-shop-one-door-2026-12-15"),
]

import fronts  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import missing  # noqa: E402
import numpy as np  # noqa: E402
import shut  # noqa: E402
from drawing import EDGE, FINE, INK, outlines, rgb, save, smaller  # noqa: E402

SHORT_SOOT = missing.SHORT_SOOT
seen_last = {}


def remembered(things, far, widths):
    """What `kit.Part` asks of `outlines`, kept, so that the room can be taken out of the finished part."""
    seen_last.update(things=things, far=far, widths=widths)
    return outlines(things, far, widths)


kit.outlines = remembered
houses.plank = shut.plank = lambda *_how, **_more: None


def noting(kind, method):
    """The class `kind`, whose `method` builds what is looked into: the numbers of its things are kept on the scene."""

    def build(self):
        first = len(self.scene.lines)
        getattr(kind, method)(self)
        self.scene.hollow = set(range(first, len(self.scene.lines)))

    return type(kind.__name__, (kind,), {method: build})


def window(kind, barred=False):
    """A burnt window. `houses.burnt_window` makes a class of its own out of `kind`, so what that class builds as its room
    is noted as the class is made."""

    class Noting(kind):
        def __init_subclass__(cls):
            build = cls.room

            def noted(self):
                first = len(self.scene.lines)
                build(self)
                self.scene.hollow = set(range(first, len(self.scene.lines)))

            cls.room = noted

    return houses.burnt_window(Noting, SHORT_SOOT, barred)


def bars(scene, middle, floor):
    """The same window behind its bars, of which the bars alone are kept."""
    real = houses.Window.grille

    def grille(self, *how):
        first = len(scene.lines)
        real(self, *how)
        scene.alone = set(range(first, len(scene.lines)))

    houses.Window.grille = grille
    try:
        return window(houses.Window, barred=True)(scene, middle, floor)
    finally:
        houses.Window.grille = real


class OpenShop(shut.BurntShop):
    """The burnt shop: its room, which its shell builds, and what fell down in it are noted."""

    def shell(self):
        scene, real = self.scene, fronts.room
        scene.hollow = set()

        def room(*how):
            first = len(scene.lines)
            real(*how)
            scene.hollow |= set(range(first, len(scene.lines)))

        fronts.room = room
        try:
            super().shell()
        finally:
            fronts.room = real

    def inside(self):
        first = len(self.scene.lines)
        super().inside()
        self.scene.hollow |= set(range(first, len(self.scene.lines)))


class OpenPortico(missing.BurntPortico):
    """The burnt portico, the hall behind its doors noted."""

    def doors(self):
        scene, real = self.scene, missing.room

        def room(*how):
            first = len(scene.lines)
            real(*how)
            scene.hollow = set(range(first, len(scene.lines) + 2))  # and the two beams in it

        missing.room = room
        try:
            super().doors()
        finally:
            missing.room = real


OPENINGS = {
    "window": (make.bay(lambda s: window(houses.Window)(s, make.MIDDLE, 1), make.WINDOW_HOLE), *missing.BURNT_WINDOW),
    "window_tall": (
        make.bay(lambda s: window(houses.TallWindow)(s, make.MIDDLE, 1), make.TALL_HOLE),
        *missing.BURNT_WINDOW,
    ),
    "bars": (make.bay(lambda s: bars(s, make.MIDDLE, 1), make.WINDOW_HOLE), *missing.BURNT_WINDOW),
    "door": (
        make.bay(lambda s: noting(houses.BurntDoor, "hall")(s, make.MIDDLE), houses.HouseDoor.hole(make.MIDDLE)),
        0,
        -10,
        (64, 100),
    ),
    "shop": (make.shop(OpenShop), -8, -14, (144, 110)),
    "porch": (make.bay(lambda s: OpenPortico(s, make.BAY), OpenPortico.hole(make.BAY), 2 * make.BAY), 8, -12, (112, 132)),
}  # fmt: skip


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the openings go to")
    parser.add_argument("--only", nargs="*", choices=OPENINGS, help="these openings alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    for name, (build, west, foot, size) in OPENINGS.items():
        if options.only is not None and name not in options.only:
            continue
        scene = build()
        part = kit.Part(scene, west, foot, size, options.out, options.samples)
        things, fine = seen_last["things"], part.fine
        if hasattr(scene, "alone"):
            fine[~np.isin(things, sorted(scene.alone))[inner]] = 0.0
            save(smaller(fine), options.out / f"{name}.png")
            print("made", name, flush=True)
            continue
        hollow = np.isin(things, sorted(scene.hollow))
        # The lines of the front before one empty room, with none of what stands in it.
        empty = np.where(hollow, min(scene.hollow), things), np.where(hollow, 9000.0, seen_last["far"])
        lines = outlines(*empty, seen_last["widths"])[inner]
        room = hollow[inner]
        fine[room & lines] = (*rgb(INK), 1.0)
        fine[room & ~lines] = 0.0
        save(smaller(fine), options.out / f"{name}.png")
        hole = np.zeros_like(fine)
        hole[room] = 1.0
        save(smaller(hole), options.out / f"{name}_hole.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
