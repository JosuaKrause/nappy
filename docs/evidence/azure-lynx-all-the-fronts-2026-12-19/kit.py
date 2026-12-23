"""What every front of this folder stands on: the shapes, the camera and the light of the first shop and the first house
door, and how a front becomes a part of its own, without the wall it stands in.

The shapes and the light are `drawing.py`'s and the first shop, the first door and the first windows are `fronts.py`'s,
both in the folder `azure-lynx-one-shop-one-door-2026-12-15`, run from there and changed in nothing.

A part is rendered in a plain level wall. Where the wall is what is seen, the part's picture keeps only the shade that
falls on it, as black of so much strength, so the part can be laid on a wall of any color. `PartWithRoom` is a window's
part whose room one looks into more flatly than the game's camera looks at the front. `bricks()` renders that wall
in near white, to be multiplied by a house's color as the game does with its own.
"""

import itertools
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
EARLIER = Path(__file__).resolve().parent.parent / "azure-lynx-one-shop-one-door-2026-12-15"
sys.path.insert(0, str(EARLIER))

import drawing  # noqa: E402
from drawing import EDGE, FINE, INK, C, Picture, Renders, S, Scene, outlines, rgb, seen, smaller, up  # noqa: E402
from fronts import BAY, BEYOND, across, ground  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

PLAIN = "8c8c8c"  # the level wall's color, which no part's picture shows
OPEN_WALL = 0.84  # the share of its color a wall in the open shows (`drawing.STEPS`)
COURSE = 3.2  # the rows of a course of bricks: 20 to a floor, so that the wall repeats from floor to floor
WHITE_BRICK = {"wall": "f0f0f0", "light": "fbfbfb", "dark": "e1e1e1", "mortar": "d5d5d5"}


def level_wall(scene, x0, x1, rows, holes):
    """The plain wall of a part, its face where the bricks' faces are, with its holes cut."""
    scene.thing(4, 2)
    high = up(rows)
    xs = sorted({x0, x1, *(min(max(v, x0), x1) for hole in holes for v in hole[:2])})
    zs = sorted({-2.0, high, *(min(v, high) for hole in holes for v in hole[2:])})
    for a, b in itertools.pairwise(xs):
        for c, d in itertools.pairwise(zs):
            x, z = (a + b) / 2, (c + d) / 2
            if not any(p < x < q and r < z < s for p, q, r, s in holes):
                scene.box((a, -0.45, c), (b, 5.0, d), PLAIN, kind="wall")


def recolored(scene, choose, kinds=("solid", "cloth", "shade", "glow"), since=0):
    """Gives every shape the color and the kind that `choose(color, kind)` answers, None to take it away. `since` leaves
    the things begun before that number as they are."""
    for key in [k for k in scene.parts if k[0] >= since and k[3] in kinds]:
        thing, color, smooth, kind = key
        chosen = choose(color, kind)
        if chosen == (color, kind):
            continue
        points, faces = scene.parts.pop(key)
        if chosen is None:
            continue
        into, sides = scene.parts.setdefault((thing, chosen[0], smooth, chosen[1]), ([], []))
        first = len(into)
        into.extend(points)
        sides.extend(tuple(first + i for i in face) for face in faces)


def soot(scene, low, edge, share, out=0.0):
    """Soot on the wall from the height `low` up to the line `edge`, points (x, z) from the west: `share` is how much of
    the wall's light it lets through."""
    scene.thing(0, 0)
    gray, y = round(255 * share), -0.5 - out
    points = [(x, y, z) for a, _b in edge for x, z in ((a, low),)] + [(x, y, z) for x, z in edge]
    n = len(edge)
    faces = [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)]
    scene.add(points, faces, f"{gray:02x}{gray:02x}{gray:02x}", kind="soot")


def graphics_card():
    """Has Blender render on the graphics card, through CUDA and on nothing else."""
    cycles = bpy.context.preferences.addons["cycles"].preferences
    cycles.compute_device_type = "CUDA"
    cycles.get_devices()
    for device in cycles.devices:
        device.use = device.type == "CUDA"
    if not any(device.use for device in cycles.devices):
        raise SystemExit("no graphics card that CUDA can use")
    bpy.context.scene.cycles.device = "GPU"


class Rendered(Renders):
    """The renders of a scene, with no time spent on the light of lamps where there is no lamp. Each begins with the
    settings Blender comes with, so the `CARD` is asked for anew."""

    CARD = False

    def __init__(self, *how):
        super().__init__(*how)
        if self.CARD:
            graphics_card()

    def light(self, name, samples):
        if name == "lamps" and not self.scene.lamps:
            return np.zeros((self.size[1] * FINE, self.size[0] * FINE))
        for made in self.objects:  # what only hides a part throws its shade in its own picture, and not in this one too
            if made["kind"] == "ground" and made.pass_index in getattr(self.scene, "hiding", ()):
                made.visible_shadow = made.visible_diffuse = False
        # The sun of a scene of its own, for the bars: `drawing.py` has one that stands straight before every front.
        ahead, drawing.LIGHT = drawing.LIGHT, getattr(self.scene, "sun", drawing.LIGHT)
        try:
            return super().light(name, samples)
        finally:
            drawing.LIGHT = ahead


class Part:
    """A front's picture at the game's size and eight times as fine, the wall and the sidewalk taken away."""

    def __init__(self, scene, west, foot, size, scratch, samples):
        renders = self.renders = Rendered(scene, across(), west, foot, size, scratch)
        picture = Picture(renders, samples)
        where = renders.plain("where")
        solid = where[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        far = np.where(solid, where[..., 1], 9000.0)
        drawn = outlines(things, far, scene.lines)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        wall = (np.isin(things, scene.things("wall")) & solid)[inner]
        sooty = (np.isin(things, scene.things("soot")) & solid)[inner]
        lines, fine = drawn[inner], picture.fine.copy()
        # On the wall, the line round a part stays, and of the rest the shade alone.
        bare = rgb(PLAIN) * OPEN_WALL
        share = np.clip((fine[..., :3] / bare).mean(axis=2), 0.0, 1.0)
        dark = seen(renders.plain("color")[..., :3].mean(axis=2))[inner]
        for here, left in ((wall, share), (sooty, dark)):
            shade = here & ~lines
            fine[shade] = 0.0
            fine[..., 3] = np.where(shade, 1.0 - left, fine[..., 3])
        fine[wall & lines] = (*(rgb(INK) * 0.42 + rgb(PLAIN) * 0.18), 1.0)
        fine[..., 3] = np.where(picture.ground, 0.0, fine[..., 3])
        self.fine, self.whole = fine, picture.fine
        self.small = smaller(fine)


INTO_ROOMS = 20.0  # how many degrees one looks down into a room behind a window; the front itself has the camera's 40
UPPER, LOWER = 2.2, 4.1  # how far behind the wall's face the glass of a window's either sash stands
# `drawing.STEPS` for a room, with steps below its lowest: a wall far from the lamp, a corner and a hallway where no lamp
# is on are darker than what stands near, by lamplight and by what little day comes in.
ROOM_STEPS = [
    (0.0, 0.24),
    (0.004, 0.29),
    (0.010, 0.35),
    (0.016, 0.41),
    (0.026, 0.47),
    (0.05, 0.53),
    (0.10, 0.58),
    (0.17, 0.64),
    (0.26, 0.70),
    (0.38, 0.76),
    (0.54, 0.83),
    (0.75, 0.90),
    (1.05, 0.97),
    (1.7, 1.06),
]
# The same for a room with no lamp on. An eye that looks into it is used to its little light, so its darkest corner shows
# more than a lit room's does; the brightest thing in it stays well under what a lamp lights.
UNLIT_ROOM_STEPS = [
    (0.0, 0.30),
    (0.003, 0.37),
    (0.006, 0.44),
    (0.010, 0.51),
    (0.016, 0.57),
    (0.026, 0.62),
    (0.05, 0.67),
    (0.10, 0.71),
    (0.26, 0.76),
]


class RoomPicture(Picture):
    """A picture that is a room and nothing else: its lamps count in full, and it has a room's steps of light, by whether a
    lamp is on."""

    LAMPS_OUTSIDE = 1.0

    def __init__(self, renders, samples):
        ordinary, drawing.STEPS = drawing.STEPS, ROOM_STEPS if renders.scene.lamps else UNLIT_ROOM_STEPS
        try:
            super().__init__(renders, samples)
        finally:
            drawing.STEPS = ordinary


class IntoRoom(Rendered):
    """The room behind a window alone, seen by an eye that looks down by `down` degrees. What is not in the room, the
    front and the street, is there for the light and not for the eye. `room` is the window: its opening's foot and head
    `z0` and `z1`, and `within_it`, the numbers of the things that are in the room."""

    def __init__(self, scene, room, down, west, wide, scratch):
        self.s, self.c = math.sin(math.radians(down)), math.cos(math.radians(down))
        low, high = (z * self.c + y * self.s for z, y in ((room.z0, UPPER), (room.z1, LOWER)))
        foot = math.floor(low) - 6
        super().__init__(scene, across(), west, foot, (wide, math.ceil(high) + 6 - foot), scratch)
        for made in self.objects:
            made.visible_camera = made["kind"] != "far" and made.pass_index in room.within_it

    def _camera(self):
        super()._camera()
        camera, (width, height) = bpy.context.scene.camera, self.size
        above, back = Vector((0.0, self.s, self.c)), Vector((0.0, -self.c, self.s))
        middle = Vector((self.west + width / 2.0, 0.0, 0.0)) + above * (self.foot + height / 2.0)
        camera.location = middle + back * 2000.0
        camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), above, back)).transposed().to_euler()

    def panes(self):
        """No pane stands before the room: the front's own lie over it afterwards."""
        wide, high = (side * FINE for side in self.size)
        return np.zeros((high, wide), bool), np.zeros((high, wide, 3))


class PartWithRoom(Part):
    """A window's picture, its room seen under a flatter look than the front: wall, stone, sashes, sill, bars and what
    the glass mirrors are under the game's camera, and each point of a pane shows what lies behind it for an eye that
    looks down by `down` degrees. `build()` answers the scene and its room and is called twice, once for either look."""

    def __init__(self, build, west, foot, size, scratch, samples, down=INTO_ROOMS):
        scene, room = build()
        super().__init__(scene, west, foot, size, scratch, samples)
        where, (panes, mirrored) = self.renders.plain("where"), self.renders.panes()
        solid = where[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        # The lines of the sashes and the bars stay. Those of all that is behind a pane for the game's camera go: the
        # room's, and those of the lower sash's rail, which a flatter look through the upper one does not meet.
        behind = np.isin(things, sorted(room.within_it)) | panes
        lines = outlines(np.where(behind, 0, things), np.where(behind | ~solid, 9000.0, where[..., 1]), scene.lines)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        glass = panes[inner], lines[inner], seen(mirrored)[inner]
        self._look_in(build, glass, (west, foot), down, (scratch, samples))

    def _look_in(self, build, glass, corner, down, how):
        (panes, lines, mirrored), (west, foot), (scratch, samples) = glass, corner, how
        scene, room = build()
        high, wide = panes.shape
        into = IntoRoom(scene, room, down, west, wide // FINE, scratch)
        inside = RoomPicture(into, samples).fine[..., :3]
        row = foot + (high - (np.arange(high) + 0.5)) / FINE  # what each fine row shows at the wall's face
        upper, lower = ((row - y * S) / C for y in (UPPER, LOWER))
        is_upper = upper >= (room.z0 + room.z1) / 2 + 0.6
        level, deep = np.where(is_upper, upper, lower), np.where(is_upper, UPPER, LOWER)
        there = into.foot + EDGE + inside.shape[0] / FINE - (level * into.c + deep * into.s)
        made = inside[np.clip(np.floor(there * FINE).astype(int), 0, inside.shape[0] - 1)]
        # From here on as `drawing.Picture` has it.
        made = np.where(lines[..., None], made * 0.30 + rgb(INK) * 0.42, made)
        bright = mirrored.mean(axis=2)
        strength = np.select([bright > 0.58, bright > 0.40, bright > 0.2], [0.27, 0.14, 0.08], 0.03)[..., None]
        sheen = mirrored * 0.6 + rgb("b9cdd6") * 0.4
        made = made * np.array([0.93, 0.98, 0.98]) * (1 - strength) + sheen * strength
        self.fine[..., :3] = np.where(panes[..., None], np.clip(made, 0, 1), self.fine[..., :3])
        self.small = smaller(self.fine)


def standing(build, wide, rows, holes, front=True):
    """A scene with the sidewalk, what `build(scene)` adds, and the level wall round it, all of it run on past the
    part's edges since what lies beyond them gives light too."""
    scene = Scene()
    if front:
        ground(scene, -BEYOND, wide + BEYOND)
    build(scene)
    level_wall(scene, -BEYOND, wide + BEYOND, rows, holes)
    return scene


def bricks(wide=4 * BAY, rows=3 * 64, seed=5, brick=None):
    """Bricks in near white, each a stone of its own, whose courses and joints run on when the picture is repeated: nine
    bricks to a bay and twenty courses to a floor."""
    brick, scene, long = brick or WHITE_BRICK, Scene(), BAY / 9
    scene.thing(4, 2)
    high = up(rows)
    scene.box((-BEYOND, 0.0, -BEYOND), (wide + BEYOND, 5.0, high + BEYOND), brick["mortar"])
    in_a_row, courses, course = round(wide / long), round(rows / COURSE), up(COURSE)
    for n in range(-12, courses + 12):
        chance = random.Random(seed * 1000 + n % courses)
        stones = [(chance.random(), chance.uniform(-0.18, 0.18)) for _ in range(in_a_row)]
        for k in range(-4, in_a_row + 5):
            roll, off = stones[k % in_a_row]
            tone = brick["light"] if roll < 0.12 else brick["dark"] if roll < 0.28 else brick["wall"]
            x = (k - (0.5 if n % 2 else 0.0)) * long
            z = n * course
            scene.box((x, -0.45 - off, z), (x + long - 0.7, 0.6, z + course - up(0.55)), tone, 0.16)
    return scene


def swung(scene, since, hinge, turn):
    """Turns the things begun since the number `since` about an upright line through `hinge`, (x, y), as a leaf does."""
    c, s = math.cos(turn), math.sin(turn)
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            for k, (x, y, z) in enumerate(points):
                a, b = x - hinge[0], y - hinge[1]
                points[k] = (hinge[0] + a * c - b * s, hinge[1] + a * s + b * c, z)


def turned_points(points, turn):
    """Points (a, b) turned about (0, 0)."""
    c, s = math.cos(turn), math.sin(turn)
    return [(a * c - b * s, a * s + b * c) for a, b in points]


def slab(scene, at, outline, thick, color, turn=0.0, lean=0.0, cut=0.0, kind="solid"):
    """A flat thing cut out of a board: `outline` are its corners (across, up) round the point `at`, `thick` its depth
    toward the street, `turn` its tilt in its own plane and `lean` how far its top falls back for each unit up. With a
    `cut` its front edge is beveled."""
    x, y, z = at
    ring = turned_points(outline, turn)
    middle = tuple(sum(v) / len(ring) for v in zip(*ring, strict=True))
    layers = [(0.0, 1.0), (thick - cut, 1.0)] + (
        [(thick, 1.0 - cut / max(math.dist(p, middle) for p in ring))] if cut else []
    )
    points, n = [], len(ring)
    for out, share in layers:
        for a, b in ring:
            p, q = middle[0] + (a - middle[0]) * share, middle[1] + (b - middle[1]) * share
            points.append((x + p, y - out + q * lean, z + q))
    faces = [
        (k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
        for k in range(len(layers) - 1)
        for i in range(n)
    ]
    last = (len(layers) - 1) * n
    faces += [tuple(range(n))[::-1], tuple(range(last, last + n))]
    scene.add(points, faces, color, kind=kind)


def disc(r, sides=28):
    return [(r * math.cos(math.tau * k / sides), r * math.sin(math.tau * k / sides)) for k in range(sides)]


def plank(scene, a, b, wide, y, thick, color, nails=True, dark="6b4f36"):
    """A rough board nailed over an opening, from its left end `a` to its right end `b`, each (x, z): its ends sawn a
    little aslant, two grooves of grain, and a nail or two at either end."""
    long, turn = math.dist(a, b), math.atan2(b[1] - a[1], b[0] - a[0])
    scene.thing(4, 2)
    at = ((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2)
    h, w = long / 2, wide / 2
    slab(scene, at, [(-h, -w), (h - 0.6, -w), (h, w), (-h + 0.7, w)], thick, color, turn, cut=0.25)
    scene.thing(0, 0)
    for level, p, q in ((-0.22, -0.85, 0.3), (0.2, -0.2, 0.9)):
        ends = [(h * p, wide * level), (h * q, wide * level)]
        path = [(at[0] + u, y - thick - 0.02, at[2] + v) for u, v in turned_points(ends, turn)]
        scene.tube(path, 0.16, dark, 5)
    if nails:
        for u in (-h + 2.0, h - 2.0):
            for v in (-w * 0.45, w * 0.45):
                ((p, q),) = turned_points([(u, v)], turn)
                scene.ball((at[0] + p, y - thick, at[2] + q), (0.45, 0.25, 0.45), "4b4348", around=8, down=6)
