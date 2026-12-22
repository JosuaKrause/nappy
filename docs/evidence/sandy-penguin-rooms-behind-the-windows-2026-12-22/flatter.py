"""Renders the windows of the four rooms of `proper_rooms.py` a second time with a flatter look into the room: the front, its
sashes, its bars and what the glass mirrors stay under the game's camera, and each point of a pane shows what lies behind
it for an eye that looks down by fewer degrees. The rooms are the same models, with nothing in them moved.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python flatter.py -- --out DIR [--down 10 20 ...] [--only NAME ...] [--plain] [--samples N] [--card]

DIR gets window_LIGHT_NAME_ANGLE.png, ANGLE being 40 for the game's camera alone, and the same with _bars. A room with two
windows has its other one as NAME_other. Degrees below zero look up.
"""

import argparse
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import proper_rooms  # noqa: E402  (it adds the folders of the models)

import bpy  # noqa: E402
import drawing  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from drawing import EDGE, FINE, INK, C, S, outlines, rgb, save, seen, smaller  # noqa: E402
from fronts import across  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

UPPER, LOWER = 2.2, 4.1  # how far behind the wall's face the glass of either sash stands
WINDOWS = {
    name + end: (kind, off)
    for name, kind in proper_rooms.ROOMS.items()
    for end, off in (("", 0), ("_other", kind.OTHER))
    if off or not end
}


class Kept(kit.Rendered):
    """The renders of a front, which keep what a pane mirrors and which thing is seen where."""

    last = None

    def __init__(self, *how):
        super().__init__(*how)
        Kept.last, self.shown = self, {}

    def plain(self, name):
        self.shown[name] = super().plain(name)
        return self.shown[name]

    def panes(self):
        self.shown["panes"] = super().panes()
        return self.shown["panes"]


class Flat(kit.Rendered):
    """The room alone, seen by an eye that looks down by `down` degrees; what is not in the room is there for the light."""

    def __init__(self, scene, room, down, west, scratch):
        self.s, self.c = math.sin(math.radians(down)), math.cos(math.radians(down))
        low, high = (z * self.c + y * self.s for z, y in ((room.z0, UPPER), (room.z1, UPPER)))
        foot = math.floor(min(low, high)) - 6
        super().__init__(scene, across(), west, foot, (make.BAY, math.ceil(high) + 6 - foot), scratch)
        for made in self.objects:
            made.visible_camera = made["kind"] != "far" and made.pass_index in room.within_it

    def _camera(self):
        super()._camera()
        camera, (width, height) = bpy.context.scene.camera, self.size
        above, back = Vector((0.0, self.s, self.c)), Vector((0.0, -self.c, self.s))
        middle = Vector((self.west + width / 2.0, 0.0, 0.0)) + above * (self.foot + height / 2.0)
        camera.location = middle + back * 2000.0
        camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), above, back)).transposed().to_euler()

    panes = proper_rooms.Opened.panes


def through(front, fine, room, flat, seen_flat):
    """The front's picture `fine` with the room behind its panes as `seen_flat` has it."""
    panes, mirrored = front.shown["panes"]
    where, color = front.shown["where"], seen_flat[..., :3]
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    # The lines of the sashes and the bars stay, and those of all that is behind a pane for the game's camera go: the
    # room's, and those of the lower sash's rail, which a flatter look through the upper one does not meet.
    room_things = np.isin(things, sorted(room.within_it)) | panes
    lines = outlines(
        np.where(room_things, 0, things), np.where(room_things | ~solid, 9000.0, where[..., 1]), front.scene.lines
    )
    high = front.size[1] * FINE
    row = front.foot + front.size[1] - (np.arange(high) + 0.5) / FINE  # what each fine row shows at the wall's face
    upper, lower = ((row - y * S) / C for y in (UPPER, LOWER))
    is_upper = upper >= (room.z0 + room.z1) / 2 + 0.6
    level, deep = np.where(is_upper, upper, lower), np.where(is_upper, UPPER, LOWER)
    there = flat.foot + EDGE + color.shape[0] / FINE - (level * flat.c + deep * flat.s)
    rows = np.clip(np.floor(there * FINE).astype(int), 0, color.shape[0] - 1)
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    made = color[rows][inner[0]]
    panes, lines, mirrored = panes[inner], lines[inner], seen(mirrored)[inner]
    # From here on as `drawing.Picture` has it.
    made = np.where(lines[..., None], made * 0.30 + rgb(INK) * 0.42, made)
    bright = mirrored.mean(axis=2)
    strength = np.select([bright > 0.58, bright > 0.40, bright > 0.2], [0.27, 0.14, 0.08], 0.03)[..., None]
    sheen = mirrored * 0.6 + rgb("b9cdd6") * 0.4
    made = made * np.array([0.93, 0.98, 0.98]) * (1 - strength) + sheen * strength
    out = fine.copy()
    out[..., :3] = np.where(panes[..., None], np.clip(made, 0, 1), out[..., :3])
    return out


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--down", type=float, nargs="*", default=[20.0], help="how many degrees the look goes down")
    parser.add_argument("--only", nargs="*", choices=sorted(WINDOWS), help="these windows alone")
    parser.add_argument("--plain", action="store_true", help="none behind bars")
    parser.add_argument("--samples", type=int, default=48, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD, out = options.card, options.out
    kit.Rendered = Kept
    out.mkdir(parents=True, exist_ok=True)
    ordinary, (_west, foot, size) = drawing.WARM, make.WINDOW
    for name, (kind, off) in WINDOWS.items():
        if options.only and name not in options.only:
            continue
        drawing.WARM = np.array(kind.LIGHT) if kind.LIGHT else ordinary
        for lit in (True, False):
            looks = {}
            for down in options.down:
                kept = []
                flat = Flat(proper_rooms.built(kind, lit, kept), kept[0], down, off, out)
                looks[down] = (flat, proper_rooms.FromInside(flat, options.samples).fine)
            for barred in (False,) if options.plain else (False, True):
                kept, end = [], "_bars" if barred else ""
                scene = proper_rooms.built(kind, lit, kept, barred)
                part = kit.Part(scene, off, foot, size, out, options.samples)
                front, start = Kept.last, f"window_{'lit' if lit else 'dark'}_{name}"
                save(part.small, out / f"{start}_40{end}.png")
                for down, look in looks.items():
                    save(smaller(through(front, part.fine, kept[0], *look)), out / f"{start}_{down:g}{end}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
