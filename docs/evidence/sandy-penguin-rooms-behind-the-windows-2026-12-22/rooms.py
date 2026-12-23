"""Renders the windows of the houses that somebody lives behind: each room of `homes.py` as one happens to see it from the
street, and the windows that are covered, all of them with their lamps on and off and behind a ground floor's bars.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python rooms.py -- --out DIR [--only NAME ...] [--opened] [--samples N] [--card] [--list]

DIR gets NAME.png at the game's size, on the canvas and with the ground point of every other window: window_lit_ROOM and
window_dark_ROOM, the second window of a room two bays wide as ROOM_other, the room the other way round as ROOM_mirrored, and
a ground floor's as `_bars`. The window has the game's camera and into the room one looks more flatly, as `kit.PartWithRoom` has it.
A dark picture is the lit one's model with its lamps out, and nothing else changed.

`--opened` renders the rooms themselves instead, for a person to look at: opened_ROOM.png, its lamps on, the front wall, the
curtains and the ceiling taken away, and opened_ROOM.json, where on that picture its windows are.
"""

import argparse
import json
import math
import sys
from dataclasses import dataclass
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import homes  # noqa: E402  (it adds the folders of the models)

import bpy  # noqa: E402
import drawing  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from drawing import EDGE, FINE, save  # noqa: E402
from fronts import BAY, across  # noqa: E402
from mathutils import Vector  # noqa: E402

LIGHTS, BARS = {"lit": True, "dark": False}, {"": False, "_bars": True}

# The covered windows whose other light the family has not: what stands behind and before each (`make.WINDOWS`), and the lamp at
# the ceiling a dark one gets, none where the lamps are off.
CEILING, BEHIND_THE_CLOTH = 24.0, 38.0  # drawn curtains hide the lamp, which hangs lower there
# The drawn curtains of `houses.py`, and the lighter linen they are here, lit and dark: the renderer keeps a cloth's own
# color, and with a lamp behind them the darker ones looked like brown wood.
DRAWN, LINEN = "8a7a78", "cdb3a2"
COVERED = {
    "dark_blind": ("lit blind", None, 0.0),
    # The slats of the shutters stand level where the room behind is a lit one's, and so they do with its lamp off:
    # nobody closes them at the moment the light goes.
    "dark_shutters": ("lit books", "shutters", 0.0),
    "dark_drawn": ("dark drawn", None, 0.0),
    "lit_cat": ("dark blind", None, CEILING),
    "lit_drawn": ("dark drawn", None, BEHIND_THE_CLOTH),
    "lit_flowers": ("dark blind", "flowers", CEILING),
}


@dataclass(frozen=True)
class View:
    """One window of a room. `off` is how far east of the window it is told from this one stands, and `bay` which of the
    room's windows it is, from the west."""

    kind: type
    lit: bool
    barred: bool
    mirrored: bool
    off: int
    bay: int
    room: str

    def scene(self):
        kept = []

        def build(scene):
            kept.append(self.kind(scene, self.lit, self.barred, self.mirrored))

        return kit.standing(build, BAY, 240, self.kind.holes(self.mirrored)), kept[0]

    def picture(self, out, samples):
        _west, foot, size = make.WINDOW
        with own_light(self.kind.LIGHT):
            return kit.PartWithRoom(self.scene, self.off, foot, size, out, samples).small


@dataclass(frozen=True)
class Covered:
    """A window whose room does not tell: a blind, curtains or shutters stand before it."""

    within: str
    before: str | None
    ceiling: float
    barred: bool

    def part(self):
        return make.bay(self._build, make.WINDOW_HOLE), *make.WINDOW

    def _build(self, scene):
        made = houses.Window(scene, make.MIDDLE, 1, self.within, self.before, barred=self.barred)
        kit.recolored(scene, lambda color, cloth: (LINEN if color == DRAWN else color, cloth), ("cloth",))
        if self.ceiling:
            hangs = 66.0 if self.ceiling == CEILING else 42.0
            scene.lamp((make.MIDDLE, 22.0, made.level + hangs), self.ceiling, 2.0)
        else:
            kit.recolored(scene, lambda _color, _kind: (homes.MILK, "solid"), ("glow",))
            del scene.lamps[:]

    def picture(self, out, samples):
        build, *where = self.part()
        return kit.Part(build(), *where, out, samples).small


class own_light:
    """What a room's lamp does to the colors it lights alone, where that is not the warm bulb of `drawing.WARM`."""

    def __init__(self, light):
        self.light, self.ordinary = light, drawing.WARM

    def __enter__(self):
        if self.light:
            drawing.WARM = np.array(self.light)

    def __exit__(self, *_error):
        drawing.WARM = self.ordinary


def views():
    """Every picture of a room, by its name."""
    made = {}
    rooms = [(name, kind, turned) for name, kind in homes.ROOMS.items() for turned in (False, True)]
    for name, kind, turned in [*rooms, *((name, kind, False) for name, kind in homes.TALL_ROOMS.items())]:
        way = "_mirrored" if turned else ""
        for other in (False, True) if kind.OTHER else (False,):
            off = kind.off(turned) if other else 0
            bay = sorted({0, kind.off(turned)}).index(off)
            for light, lit in LIGHTS.items():
                # A tall window's name says so first, as the family's has it, and no ground floor has one.
                here = f"tall_{light}{'_other' * other}" if kind.TALL else f"{light}_{name}{'_other' * other}{way}"
                for end, barred in BARS.items():
                    if not (barred and kind.TALL):
                        made[f"window_{here}{end}"] = View(kind, lit, barred, turned, off, bay, name + way)
    return made


def covered():
    """Every covered window made here, by its name."""
    return {f"window_{name}{end}": Covered(*how, barred) for name, how in COVERED.items() for end, barred in BARS.items()}


class Opened(kit.Rendered):
    """A room seen from before its house through an ordinary lens, its front wall with its windows and curtains, and its
    ceiling, there for the light and not for the eye."""

    def __init__(self, scene, room, size, scratch):
        self.room = room
        super().__init__(scene, across(), 0, 0, size, scratch)
        for made in self.objects:
            hidden = made["kind"] in ("wall", "ground", "far", "glass") or made.pass_index in room.unseen
            made.visible_camera = not hidden

    def _camera(self):
        super()._camera()
        room, camera = self.room, bpy.context.scene.camera
        wide = room.EAST - room.WEST
        middle = make.MIDDLE + (room.WEST + room.EAST) / 2
        reach = 1.2 * max(wide, 96.0)
        camera.location = (middle, homes.INSIDE - reach, room.level + 84.0)
        look = Vector((middle, homes.INSIDE + 0.36 * (room.BACK - homes.INSIDE), room.level + 27.0)) - camera.location
        camera.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
        camera.data.type, camera.data.angle, camera.data.clip_start = "PERSP", math.radians(58.0), 1.0

    def opening(self, off):
        """Where a window's opening is on the picture, in shares from its west and its upper edge."""
        bpy.context.view_layer.update()
        room, (wide, high), found = self.room, self.size, []
        half, middle = room.WIDE / 2, make.MIDDLE + off
        for x, z in ((-half, room.z0), (half, room.z0), (half, room.z1), (-half, room.z1)):
            spot = Vector((middle + x, homes.INSIDE, z))
            at = world_to_camera_view(bpy.context.scene, bpy.context.scene.camera, spot)
            found.append([(at.x * wide - EDGE) / (wide - 2 * EDGE), ((1 - at.y) * high - EDGE) / (high - 2 * EDGE)])
        return found

    def panes(self):
        wide, high = (side * FINE for side in self.size)
        return np.zeros((high, wide), bool), np.zeros((high, wide, 3))


def opened(kind, out, samples):
    """The whole room, and where its windows are on that picture."""
    scene, room = View(kind, True, False, False, 0, 0, "").scene()
    scene.lines[room.floor] = (0, 4)  # at so flat a look its boards would be dotted with lines
    renders = Opened(scene, room, (150, 112), out)
    with own_light(kind.LIGHT):
        return kit.RoomPicture(renders, samples).fine, [renders.opening(off) for off in sorted({0, kind.OTHER})]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these pictures alone, or with --opened these rooms")
    parser.add_argument("--opened", action="store_true", help="render the rooms themselves, for a person to look at")
    parser.add_argument("--samples", type=int, default=48, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--list", action="store_true", help="name the pictures and render nothing")
    options = parser.parse_args(argv)
    made = homes.ROOMS if options.opened else views() | covered()
    if options.list:
        print("\n".join(made))
        return
    if options.out is None:
        parser.error("--out is needed")
    unknown = set(options.only or ()) - set(made)
    if unknown:
        parser.error(f"no such picture: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD, out = options.card, options.out
    out.mkdir(parents=True, exist_ok=True)
    for name in [name for name in made if options.only is None or name in options.only]:
        if options.opened:
            fine, where = opened(made[name], out, options.samples)
            save(fine, out / f"opened_{name}.png")
            (out / f"opened_{name}.json").write_text(json.dumps(where))
        else:
            save(made[name].picture(out, options.samples), out / f"{name}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
