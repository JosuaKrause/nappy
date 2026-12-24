"""What the man with the leaf blower blows at: the heap of leaves he has blown together, and the leaves and the dust that fly up from it.

All of it is in his own ways: x ahead of him, y to his left, his feet at the origin. A leaf leaves the heap where the air hits it, flies on the
way the tube points at that moment, tumbles and comes down on the heap again, so a sweep has no beginning and no end and nothing is there out of nowhere.
"""

import math
import random

import body
import bpy
import numpy as np
import sweeper
from body import base, turn, unit

MIDDLE, HALF, HIGH = np.array((48.0, 0.0)), np.array((14.0, 12.5)), 8.5  # the heap: its middle, how far it reaches, its height
COLORS = ("d8992e", "c06a2c", "d8992e", "96502c")
DUST, THICK = "e8dcc6", 0.5  # and how much of the ground the dust hides
LYING, FLYING, PUFFS = 46, 14, 11
LONG, BROAD = 7.4, 4.9  # 30 cm: larger than life, so that one is still a leaf at the game's size
HITS = 8.0  # how far past the tube's mouth the air hits the heap

# Half a leaf's outline, from its stem to its tip: along it, and how far to the side.
HALF_LEAF = ((-0.5, 0.0), (-0.38, 0.34), (-0.12, 0.5), (0.1, 0.36), (0.2, 0.42), (0.36, 0.18), (0.5, 0.0))


def height(x, y):
    """How high the heap is over a place on the ground."""
    far = ((x - MIDDLE[0]) / HALF[0]) ** 2 + ((y - MIDDLE[1]) / HALF[1]) ** 2
    return HIGH * max(0.0, 1.0 - far) ** 0.8


def leaf(at, turned, size=1.0, bent=0.28):
    """The two halves of a leaf, a little folded along the middle, as points and faces."""
    points, faces = [], []
    for side in (1.0, -1.0):
        first = len(points)
        points += [(LONG * along, side * BROAD * aside, bent * BROAD * aside) for along, aside in HALF_LEAF]
        faces.append(tuple(first + n for n in range(len(HALF_LEAF))))
    return np.array(points) * size @ np.asarray(turned).T + np.asarray(at), faces


def facing_up(slope, spun, tilt, about):
    """A leaf lying on a slope, spun on it and lifted a little at one side."""
    up = unit(np.asarray(slope, dtype=float))
    ahead = unit(np.cross((0.0, 1.0, 0.0), up))
    return np.stack([ahead, np.cross(up, ahead), up], axis=1) @ turn("Z", spun) @ turn("X", tilt * math.cos(about)) @ turn("Y", tilt * math.sin(about))


def lying():
    """The leaves the heap is made of, seen from outside, and a few that lie round it: where, how turned, which color."""
    dice, made = random.Random(7), []
    for n in range(LYING):
        # Evenly over the heap, from its foot to its top.
        far, way = math.sqrt((n + 0.5) / LYING), n * math.radians(137.5) + dice.uniform(-0.2, 0.2)
        x, y = MIDDLE + HALF * far * np.array((math.cos(way), math.sin(way)))
        near = 0.7
        slope = (height(x - near, y) - height(x + near, y), height(x, y - near) - height(x, y + near), 2.0 * near)
        turned = facing_up(slope, dice.uniform(0, 360), dice.uniform(4, 26), dice.uniform(0, math.tau))
        made.append(((x, y, height(x, y) + dice.uniform(0.4, 1.3)), turned, COLORS[dice.randrange(len(COLORS))]))
    for x, y in ((30.0, 13.0), (40.0, -18.5), (66.0, -9.0), (60.0, 16.5)):
        made.append(((x, y, 0.7), facing_up((0, 0, 1), dice.uniform(0, 360), 8.0, dice.uniform(0, math.tau)), COLORS[dice.randrange(len(COLORS))]))
    return made


class Flight:
    """One leaf's flight, once a sweep."""

    def __init__(self, n, dice):
        self.starts, self.lasts = (n + dice.uniform(-0.3, 0.3)) / FLYING, dice.uniform(0.46, 0.7)
        mouth, way = sweeper.blown(self.starts * sweeper.SWEEP)
        way += dice.uniform(-9.0, 9.0)
        ahead = np.array((math.cos(math.radians(way)), math.sin(math.radians(way))))
        self.start = mouth[:2] + ahead * (HITS + dice.uniform(-1.0, 5.0))
        end = mouth[:2] + ahead * dice.uniform(22.0, 34.0) + np.array((0.0, dice.uniform(-3.0, 3.0)))
        off = (end - MIDDLE) / HALF
        self.end = MIDDLE + HALF * off / max(1.0, np.linalg.norm(off) / 0.8)
        self.high, self.color = dice.uniform(13.0, 27.0), COLORS[n % len(COLORS)]
        self.drifts = dice.uniform(-7.0, 7.0)
        self.axis, self.turns, self.first = unit([dice.uniform(-1, 1) for _ in range(3)]), dice.choice((0.75, 1, 1.25)) * dice.choice((-1, 1)), dice.uniform(0, 360)

    def at(self, moment):
        """Where it is and how it is turned at a moment of the sweep, 0 to 1, or None while it lies in the heap."""
        gone = ((moment - self.starts) % 1.0) / self.lasts
        if gone >= 1.0:
            return None
        # The air throws it out fast, and it sails down slowly.
        out = 1.0 - (1.0 - gone) ** 1.7
        spot = self.start + (self.end - self.start) * out
        spot = spot + np.array((0.0, self.drifts * math.sin(math.pi * gone)))
        rises = math.sin(math.pi * gone**0.62)
        low = (1.0 - gone) * height(*self.start) + gone * height(*self.end) - 1.2
        angle = self.first + 360.0 * self.turns * out
        x, y, z = self.axis
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        cross = np.array(((0, -z, y), (z, 0, -x), (-y, x, 0)))
        turned = np.eye(3) * c + s * cross + (1 - c) * np.outer(self.axis, self.axis)
        return np.array((*spot, low + self.high * rises)), turned


def flights():
    dice = random.Random(11)
    return [Flight(n, dice) for n in range(FLYING)]


def puffs(moment):
    """The dust at a moment of the sweep, as balls that swell where the air hits the ground, roll on and shrink away: middle and radius."""
    made = []
    for n in range(PUFFS):
        gone = ((moment - n / PUFFS) % 1.0) / 0.55
        if gone >= 1.0:
            continue
        mouth, way = sweeper.blown(sweeper.SWEEP * n / PUFFS)
        way += (-14.0, 9.0, -4.0, 15.0)[n % 4]
        ahead = np.array((math.cos(math.radians(way)), math.sin(math.radians(way))))
        spot = mouth[:2] + ahead * (2.0 + 21.0 * (1.0 - (1.0 - gone) ** 1.6))
        size = 0.4 + (6.4 if n % 2 else 4.8) * math.sin(math.pi * gone**0.62)
        made.append(((*spot, height(*spot) + 0.4 * size + 5.0 * gone), size))
    return made


# ---------------------------------------------------------------- drawn ---


def cut_out():
    """What hides what is behind it and is not in the picture itself."""
    made = bpy.data.materials.new("cut out")
    if made.node_tree is None:
        made.use_nodes = True
    nodes = made.node_tree.nodes
    nodes.clear()
    made.node_tree.links.new(nodes.new("ShaderNodeHoldout").outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return made


class Things:
    """Meshes in the words `policeman.picture()` asks a man in: shown in their own colors, or each group in its mark."""

    def __init__(self):
        self.groups, self.parts, self.points = [], [], []

    def add(self, name, points, faces, own, group):
        """`group` None is what only hides."""
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(np.asarray(points).tolist(), [], faces)
        if group is None:
            mark = own
        else:
            if group not in self.groups:
                self.groups.append(group)
            code = f"{self.groups.index(group) + 1:02x}0000"
            mark = bpy.data.materials.get(f"things {code}") or base.material(f"things {code}", code)
            self.points.append(np.asarray(points))
        mesh.materials.append(own)
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(thing)
        self.parts.append((thing, own, mark))
        return thing

    def show(self, shown, marks=False):
        for thing, own, mark in self.parts:
            thing.hide_render = not shown
            thing.data.materials[0] = mark if marks else own

    def box(self):
        points = np.concatenate(self.points)
        xs, ys = points[:, 0], -(points[:, 1] * body.DOWN + points[:, 2] * body.UPRIGHT)
        return [float(v) for v in (xs.min() - base.OUTLINE, ys.min() - base.OUTLINE, xs.max() + base.OUTLINE, ys.max() + base.OUTLINE)]

    def gone(self):
        for thing, _own, _mark in self.parts:
            mesh = thing.data
            bpy.data.objects.remove(thing)
            bpy.data.meshes.remove(mesh)
        self.parts, self.points = [], []


def color(code):
    return bpy.data.materials.get(f"leaf {code}") or base.material(f"leaf {code}", code)


def mound(steps=20, around=60):
    """The heap under its outermost leaves."""
    points = [(*MIDDLE, HIGH)]
    for s in range(1, steps + 1):
        for a in range(around):
            x, y = MIDDLE + HALF * (0.97 * s / steps) * np.array((math.cos(math.tau * a / around), math.sin(math.tau * a / around)))
            points.append((x, y, height(x, y)))
    faces = [(0, 1 + a, 1 + (a + 1) % around) for a in range(around)]
    for s in range(steps - 1):
        faces += [(1 + s * around + a, 1 + (s + 1) * around + a, 1 + (s + 1) * around + (a + 1) % around, 1 + s * around + (a + 1) % around) for a in range(around)]
    return np.array(points), faces


def heap(view, hides=False):
    """The heap as the view shows it, or as what hides the leaves behind it."""
    facing, made = turn("Z", body.VIEWS[view]).T, Things()
    dark = bpy.data.materials.get("cut out") or cut_out()
    points, faces = mound()
    made.add("mound", points @ facing, faces, dark if hides else color("7a4a28"), None if hides else "heap")
    for n, (at, turned, code) in enumerate(lying()):
        points, faces = leaf(at, turned)
        # Every third leaf of the heap has its line, and the rest run together: a line round each is a net.
        group = "heap" if n < LYING and n % 3 else f"alone {n}"
        if hides and n >= LYING:
            continue
        # The lower ones are in the shade of the rest.
        shade = 0.74 + 0.26 * min(1.0, at[2] / (0.62 * HIGH)) if n < LYING else 0.95
        made.add(f"lies {n}", points @ facing, faces, dark if hides else color(base.toned(code, round(shade * 12) / 12)), None if hides else group)
    return made


def air(view, picture, flying):
    """The leaves in the air in one picture of a sweep."""
    facing, made = turn("Z", body.VIEWS[view]).T, Things()
    for n, flight in enumerate(flying):
        where = flight.at(picture / sweeper.SWEEP)
        if where:
            points, faces = leaf(*where)
            made.add(f"flies {n}", points @ facing, faces, color(flight.color), f"flies {n}")
    return made


def dust(view, picture):
    facing, made = turn("Z", body.VIEWS[view]).T, Things()
    for n, (at, size) in enumerate(puffs(picture / sweeper.SWEEP)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=1.0)
        ball = bpy.context.object
        points = np.array([tuple(v.co) for v in ball.data.vertices]) * size + np.array(at) @ facing
        faces = [tuple(face.vertices) for face in ball.data.polygons]
        bpy.data.objects.remove(ball)
        made.add(f"puff {n}", points, faces, color(DUST), "dust")
    return made
