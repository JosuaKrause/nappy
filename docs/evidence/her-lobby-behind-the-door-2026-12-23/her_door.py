"""Renders her street door with her building's lobby behind it, in its four states, lit and with the power out.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python her_door.py -- --out DIR \
        [--only STATE ...] [--light lit dark] [--samples N] [--rooms FOLDER]

DIR gets `her_door_STATE.png` and `her_door_STATE_dark.png`, on the canvas of the door before it and with its ground point,
which is written into DIR's `front.json`. `--rooms` keeps the lobby alone, eight times finer.

The door, its stone and its light are the ones of `sandy-penguin-the-ground-2026-12-19/front.py`, run from there: her front is built
with `lobby.HomeDoor` in place of the first one, rendered and cut by the same code. The lobby is seen by the game's own camera,
as the step before it is, so its floor runs on from the sill at the same scale and she walks on it: the room is deeper than
the door is high on the screen, and its far wall lies over the lintel, unseen. It is rendered a second time alone, with the
steps of light the rooms behind the windows have, since its lamps are what lights it. The script fails when anything but floor is
seen through the door.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "sandy-penguin-the-ground-2026-12-19")]

import front  # noqa: E402
import kit  # noqa: E402
import lobby  # noqa: E402
import make_front  # noqa: E402
from drawing import EDGE, FINE, INK, outlines, rgb, save, seen  # noqa: E402
from fronts import BAY, across  # noqa: E402

CANVAS = (-20, 0, (40, 60))  # what is rendered of the lobby: from the middle of the door and the foot of the wall, in pixels
MIDDLE = BAY / 2
# Of her front the part round the door alone is rendered: the whole of it takes more memory than a small machine has.
front.CANVAS = (front.WEST - 24, front.ROWS - 28, (112, 122))


class IntoLobby(kit.Rendered):
    """The lobby alone as the game's camera sees it. The front and the street are there for the light."""

    def __init__(self, scene, within, scratch):
        west, foot, size = CANVAS
        super().__init__(scene, across(), MIDDLE + west, foot, size, scratch)
        for made in self.objects:
            made.visible_camera = made["kind"] != "far" and made.pass_index in within

    def panes(self):
        wide, high = (side * FINE for side in self.size)
        return np.zeros((high, wide), bool), np.zeros((high, wide, 3))


def looked_into(opened, scratch, samples):
    """The lobby through the opening of the door, in fine pixels, its lamps in full."""
    made = []
    scene = kit.standing(
        lambda s: made.append(lobby.HomeDoor(s, MIDDLE, opened)), BAY, 130, [lobby.HomeDoor.hole(MIDDLE)]
    )
    into = IntoLobby(scene, set(made[0].lobby.within), scratch)
    return kit.RoomPicture(into, samples).fine[..., :3]


class Kept(front.Lit):
    """The front's renders, the last of them kept to be asked again."""

    last = None

    def __init__(self, *how):
        super().__init__(*how)
        Kept.last = self


def her_front(opened, sealed):
    """Her front with the lobby behind its door, and the numbers of the lobby's things in it and of its floor's."""
    made, first = [], front.houses.HomeDoor

    def door(*how):
        made.append(lobby.HomeDoor(*how))

    front.houses.HomeDoor = door
    try:
        scene = front.built(*make_front.TAKEN.split("-"), opened, sealed)
    finally:
        front.houses.HomeDoor = first
    moved = min(n for n, piece in scene.of.items() if piece == "door") + 1  # by `Front.take()`
    room = made[0].lobby
    return scene, {moved + n for n in room.within}, {moved + n for n in room.ground}


class Cut(front.Cut):
    """Her door cut out of her front, and in it the lobby in the light of its lamps."""

    def __init__(self, state, room, scratch, samples):
        self.room = room
        scene, self.within, self.floor = her_front(*make_front.DOORS[state])
        kept, front.Lit = front.Lit, Kept
        try:
            super().__init__(scene, scratch, samples, True)
        finally:
            front.Lit = kept

    def seen(self, scratch, samples, unseen=()):
        made = super().seen(scratch, samples, unseen)
        renders = Kept.last
        where, (panes, mirrored) = renders.plain("where"), renders.panes()
        solid = where[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        inside = np.isin(things, sorted(self.within))
        # The lines of the door stay, and those of all that is behind it for the game's camera go.
        far = np.where(inside | ~solid, 9000.0, where[..., 1])
        lines = outlines(np.where(inside, 0, things), far, self.scene.lines)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        inside, panes, lines, mirrored = inside[inner], panes[inner], lines[inner], seen(mirrored)[inner]
        west, foot, (wide, high) = front.CANVAS
        rows = foot + high - (np.arange(high * FINE) + 0.5) / FINE - front.ROWS
        east = west + (np.arange(wide * FINE) + 0.5) / FINE - (front.WEST + front.EAST) / 2
        down = np.clip(np.floor((CANVAS[1] + CANVAS[2][1] - rows) * FINE).astype(int), 0, self.room.shape[0] - 1)
        over = np.clip(np.floor((east - CANVAS[0]) * FINE).astype(int), 0, self.room.shape[1] - 1)
        # What the open door shows between its frame and over its sill has to be floor, for that is where she walks.
        walked = np.isin(things[inner], sorted(self.within - self.floor)) & (np.abs(east) < 15.0) & (rows[:, None] > 7.0)
        if walked.any():
            raise SystemExit(f"{int(walked.sum())} fine pixels of what is seen through the door are not floor")
        look = self.room[down][:, over]
        # From here on as `drawing.Picture` has it.
        look = np.where(lines[..., None], look * 0.30 + rgb(INK) * 0.42, look)
        bright = mirrored.mean(axis=2)
        strength = np.select([bright > 0.58, bright > 0.40, bright > 0.2], [0.27, 0.14, 0.08], 0.03)[..., None]
        sheen = mirrored * 0.6 + rgb("b9cdd6") * 0.4
        glazed = look * np.array([0.93, 0.98, 0.98]) * (1 - strength) + sheen * strength
        look = np.where(panes[..., None], glazed, look)
        made["fine"][..., :3] = np.where(inside[..., None], np.clip(look, 0, 1), made["fine"][..., :3])
        return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=make_front.DOORS, default=list(make_front.DOORS))
    parser.add_argument("--light", nargs="*", choices=("lit", "dark"), default=["lit", "dark"])
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--rooms", type=Path, help="a folder for the lobby alone, eight times finer")
    parser.add_argument("--rooms-only", action="store_true", help="stop after that")
    options = parser.parse_args(argv)
    for folder in (options.out, options.rooms):
        if folder:
            folder.mkdir(parents=True, exist_ok=True)
    listed = options.out / "front.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for light in options.light:
        lobby.HomeDoor.LIT = light == "lit"
        end, rooms = "" if light == "lit" else "_dark", {}
        for state in options.only:
            opened, _sealed = make_front.DOORS[state]
            if opened not in rooms:
                rooms[opened] = looked_into(opened, options.out, options.samples)
                if options.rooms:
                    view = np.dstack([rooms[opened], np.ones(rooms[opened].shape[:2])])
                    save(view, options.rooms / f"lobby_{'open' if opened else 'shut'}{end}.png")
            if options.rooms_only:
                continue
            cut = Cut(state, rooms[opened], options.out, options.samples)
            save(cut.piece("door")[0], options.out / f"her_door_{state}{end}.png")
            table[f"her_door_{state}"] = {"foot": front.foot("door")}
            print("made", state, light, flush=True)
    if not options.rooms_only:
        listed.write_text(json.dumps(dict(sorted(table.items())), separators=(",", ":")).replace('},"', '},\n"') + "\n")


if __name__ == "__main__":
    main()
