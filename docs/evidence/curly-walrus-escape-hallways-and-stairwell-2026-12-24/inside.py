"""What the escape's hallways and its stairwell are built with: the house from inside, seen by the game's camera.

It takes over the lobby behind her street door (`lobby.py` in `her-lobby-behind-the-door-2026-12-23`): its plaster, its
wooden base, its stone floor, its round lamps, its elevator, its units (4 cm, one pixel across), its camera and its light.
What it adds:

- walls with their thickness. Where a room is cut open, the cut is a dark band, lighter on top, and never a bare edge;
- windows that are holes in the wall with a sash in them, so that what goes off outside throws their light on the floor;
- light in parts: a room is rendered once, and its lamps, what comes in at its windows and the emergency lamps each give
  a layer of light of their own. A `Mood` says how much of each there is and with which steps and color.
"""

import itertools
import math
import sys
from dataclasses import dataclass, field
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(1, str(HERE.parent / "her-lobby-behind-the-door-2026-12-23"))

import lobby  # noqa: E402  (it adds the folders of the shapes)

import kit  # noqa: E402
from drawing import EDGE, FINE, INK, OPEN, WARM, _material, blend, outlines, rgb, seen, softened  # noqa: E402
from mathutils import Vector  # noqa: E402

CUT, CUT_TOP = "2f272b", "7d6c69"  # a wall that is cut open: its face toward the eye, and its top
THICK = 7.0
# Her picture is 45 pixels high, which is 59 units standing: people are drawn larger than the units say. So a door is the
# size of the street doors beside her, and a room high enough for it.
DOOR_HIGH, HIGH = 70.0, 98.0
WOOD, WOOD_LIGHT, WOOD_DARK = lobby.WOOD, lobby.WOOD_LIGHT, lobby.WOOD_DARK
PANE, PANE_LOW = "34364a", "24242f"  # a window by night: the sky, and under it the houses across the street
FLASHED, FLASHED_LOW = "fff4d2", "5d4d58"
RED_LAMP, RED_DEAD = "ff6a50", "7a4742"
IRON, IRON_LIGHT = "3d3b41", "5d5b62"
# The lobby's runner on the stairs: its cloth, the edge of a step in the light and its back in the riser's shade. Green is
# black in red light, and the way down has to be seen in it, so the emergency lamps get a lighter one.
STAIR_CLOTH = (
    blend(lobby.RUNNER[0], "ffffff", 0.06),
    blend(lobby.RUNNER[0], lobby.RUNNER[1], 0.9),
    blend(lobby.RUNNER[0], "10181a", 0.55),
)
STAIR_CLOTH_RED = ("7d6460", "9c7f78", "3c2c2c")


# ------------------------------------------------------------------------------------- the light ---


@dataclass
class Light:
    """One layer: `points` are lamps (at, power, size), `sun` a far light (from where, strength, how wide in degrees) and
    `sky` what comes evenly from outside."""

    points: list = field(default_factory=list)
    sun: tuple | None = None
    sky: float = 0.0


@dataclass
class Mood:
    """How the layers of light come together. `parts` are how much of each layer counts, `steps` the share of its color a
    thing shows by the light on it, `tints` the color each layer gives, `over` the color the game lays over the whole
    building (`Palette.ESCAPE_*`), which is what she is drawn in too, and `swaps` the colors of what shines or does not."""

    parts: dict
    steps: list
    tints: dict
    over: tuple = (1.0, 1.0, 1.0)
    swaps: dict = field(default_factory=dict)


LAMPS_ON = Mood({"lamps": 1.0}, kit.ROOM_STEPS, {"lamps": WARM}, swaps={RED_LAMP: RED_DEAD})
# The game's own color for the dark hallways, `ESCAPE_GLOOM` (0.46, 0.48, 0.62), is darker: she and the way have to read at a glance.
GLOOM = (0.70, 0.72, 0.86)
DARK_STEPS = [(0.0, 0.62), (0.004, 0.70), (0.010, 0.78), (0.022, 0.87), (0.045, 0.98), (0.09, 1.10), (0.18, 1.24), (0.34, 1.4)]
UNLIT = {lobby.GLASS: lobby.DEAD_GLASS, lobby.GLASS_NEAR: blend(lobby.DEAD_GLASS, "ffffff", 0.2)}
# Without lamps the stone and the plaster have the colors the lobby gives them when the power is out.
GONE_DARK = {
    **dict(zip(lobby.SLATE, lobby.SLATE_UNLIT, strict=True)),
    **dict(zip(lobby.RUNNER, lobby.RUNNER_UNLIT, strict=True)),
    lobby.JOINT: lobby.JOINT_UNLIT,
    lobby.PLASTER: lobby.PLASTER_UNLIT,
}
# The night of the blackout: the lamps are dead, a little of the night comes in at the windows, and at the hallway's ends the
# red of the stairwells' emergency lamps.
POWER_OUT = Mood(
    {"windows": 0.10, "red": 0.028},
    DARK_STEPS,
    {"windows": np.array([1.0, 1.0, 1.0]), "red": np.array([1.6, 0.74, 0.56])},
    GLOOM,
    {**UNLIT, **GONE_DARK},
)
FLASH_STEPS = [(0.0, 0.58), (0.03, 0.68), (0.07, 0.78), (0.13, 0.88), (0.22, 0.98), (0.36, 1.08), (0.8, 1.3), (1.6, 1.42)]
FLASH = Mood(
    {"windows": 1.0, "red": 0.02},
    FLASH_STEPS,
    {"windows": np.array([1.02, 1.0, 0.95]), "red": np.array([1.3, 0.9, 0.8])},
    (0.95, 0.94, 0.90),
    {**UNLIT, PANE: FLASHED, PANE_LOW: FLASHED_LOW},
)
RED_STEPS = [(0.0, 0.26), (0.006, 0.33), (0.014, 0.40), (0.03, 0.48), (0.06, 0.57), (0.12, 0.67), (0.25, 0.79), (0.5, 0.94)]
EMERGENCY = Mood({"red": 1.0}, RED_STEPS, {"red": np.array([1.05, 1.0, 0.95])}, (0.86, 0.34, 0.32), {**UNLIT, **dict(zip(STAIR_CLOTH, STAIR_CLOTH_RED, strict=True))})


class House(kit.Rendered):
    """The renders of a room. What is in `unseen` is there for the light and not for the eye."""

    def __init__(self, scene, unseen, *how):
        super().__init__(scene, type(scene)(), *how)
        self.look(unseen)

    def look(self, unseen):
        for made in self.objects:
            made.visible_camera = made.pass_index not in unseen

    def layer(self, light, samples):
        scene = bpy.context.scene
        matte, glow = _material("matte"), _material("white")
        self._dress(lambda kind: {"glow": glow, "pane": None}.get(kind, matte))
        for made in self.objects:
            if made["kind"] == "glow":  # the bulb is seen, and the light in it is what shines
                made.visible_shadow = made.visible_diffuse = False
        scene.cycles.max_bounces = scene.cycles.diffuse_bounces = 4
        scene.cycles.sample_clamp_indirect = 4.0
        self._sky(light.sky)
        sources = []
        for at, power, size in light.points:
            data = bpy.data.lights.new("lamp", "POINT")
            data.energy, data.shadow_soft_size = power * 20000.0, size
            sources.append((data, at, (0, 0, 0)))
        if light.sun:
            whence, strength, wide = light.sun
            data = bpy.data.lights.new("sun", "SUN")
            data.energy, data.angle = strength, math.radians(wide)
            sources.append((data, (0, 0, 0), Vector(whence).to_track_quat("Z", "Y").to_euler()))
        for data, at, turn in sources:
            made = bpy.data.objects.new("light", data)
            made.location, made.rotation_euler = at, turn
            scene.collection.objects.link(made)
        level = self._shot("light", samples, smooth=True)[..., :3].mean(axis=2)
        for data, _at, _turn in sources:
            bpy.data.lights.remove(data)
        return level / OPEN


class Look:
    """What one camera sees of a room, and its layers of light: `picture(mood)` is the fine picture in a mood."""

    def __init__(self, house, lights, samples):
        self.scene = house.scene
        color, where = house.plain("color"), house.plain("where")
        self.solid = color[..., 3] > 0.5
        self.things = np.where(self.solid, np.rint(where[..., 0]), 0).astype(int)
        far = np.where(self.solid, where[..., 1], 9000.0)
        facing = house.plain("facing")[..., :3] * 2.0 - 1.0
        self.own = seen(color[..., :3])
        self.lines = outlines(self.things, far, self.scene.lines)
        self.high = facing[..., 2]
        self.layers = {name: softened(house.layer(light, samples), self.things, facing) for name, light in lights.items()}
        self.cut, self.glow, self.pane = (self.kind(k) for k in ("cut", "glow", "pane"))

    def kind(self, name):
        return np.isin(self.things, self.scene.things(name)) & self.solid

    def picture(self, mood, over=True):
        """The fine picture. Without `over` it is as the game would hold it, its color still to be laid over it."""
        own = self.own.copy()
        for old, new in mood.swaps.items():
            own[np.abs(self.own - rgb(old)).max(axis=2) < 0.012] = rgb(new)
        level = sum(share * self.layers[name] for name, share in mood.parts.items())
        share = np.zeros_like(level)
        for reach, shown in mood.steps:
            share = np.where(level >= reach, shown, share)
        tint = np.ones((*level.shape, 3))
        for name, color in mood.tints.items():
            part = np.clip(mood.parts[name] * self.layers[name] / np.maximum(level, 1e-6) * 1.15, 0, 1)
            tint += (color - 1.0) * (np.round(part * 8) / 8)[..., None]
        made = own * share[..., None] * tint
        laid = np.array(mood.over)
        made = np.where(self.cut[..., None], own / np.maximum(laid, 0.75) * 0.9, made)
        shining = self.glow | self.pane
        made = np.where(shining[..., None], own / np.maximum(laid, 0.6) if len(mood.swaps) < 3 else own, made)
        dead = self.glow & np.isin(own.round(3).view(), rgb(lobby.DEAD_GLASS).round(3)).all(axis=2)
        made = np.where(dead[..., None], own * (0.75 + 0.35 * np.round(self.high * 2) / 2)[..., None], made)
        made = np.where(self.lines[..., None] & ~self.cut[..., None], made * 0.30 + rgb(INK) * 0.42, made)
        if over:
            made = made * laid
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        return np.dstack([np.clip(made, 0, 1), self.solid.astype(float)])[inner]

    def of(self, numbers, wide=2):
        """Where the things `numbers` are what is seen, with the lines round them."""
        there = np.isin(self.things, sorted(numbers))
        near = there.copy()
        for dy, dx in itertools.product(range(-wide, wide + 1), repeat=2):
            near |= np.roll(there, (dy, dx), (0, 1))
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        return (there | (near & self.lines))[inner]


# ------------------------------------------------------------------------------------- the shapes ---


def pierced(scene, x0, x1, z0, z1, y0, y1, holes, color, kind="solid"):
    """A wall from `x0` to `x1` and `z0` to `z1` with `holes` (x0, x1, z0, z1) in it."""
    xs = sorted({x0, x1, *(min(max(v, x0), x1) for hole in holes for v in hole[:2])})
    zs = sorted({z0, z1, *(min(max(v, z0), z1) for hole in holes for v in hole[2:])})
    for a, b in itertools.pairwise(xs):
        for c, d in itertools.pairwise(zs):
            x, z = (a + b) / 2, (c + d) / 2
            if not any(p < x < q and r < z < s for p, q, r, s in holes):
                scene.box((a, y0, c), (b, y1, d), color, kind=kind)


def cut_block(scene, low, high):
    """A piece of a wall that is cut open, its top lighter than its face."""
    scene.thing(0, 0)
    scene.box(low, (high[0], high[1], high[2] - 0.3), CUT, kind="cut")
    scene.thing(0, 0)
    scene.box((low[0], low[1], high[2] - 0.3), high, CUT_TOP, kind="cut")


def window(scene, x, y, half, z0, z1, plaster, thick=THICK):
    """A window in a hole of a wall whose face is at `y`: casing, sill with its apron, two sashes of two panes, the upper one
    farther out, and the night behind them. The panes let light through."""
    for a, b in ((x - half, x - half + 0.5), (x + half - 0.5, x + half)):  # the lining of the hole
        scene.thing(2, 1)
        scene.box((a, y, z0), (b, y + thick, z1), WOOD_DARK)
    scene.thing(3, 2)
    scene.frame(x - half - 2.0, x + half + 2.0, z0, z1 + 2.2, y - 1.2, y + 0.4, (2.2, 2.2, 0, 2.2), WOOD, 0.25)
    scene.thing(2, 1)
    scene.box((x - half - 2.8, y - 1.8, z1 + 2.2), (x + half + 2.8, y + 0.4, z1 + 3.4), WOOD_LIGHT, 0.3)
    middle = (z0 + z1) / 2
    for low, high, out in ((z0, middle + 0.6, 2.0), (middle - 0.6, z1, 3.2)):
        scene.thing(2, 1)
        scene.frame(x - half + 0.5, x + half - 0.5, low, high, y + out, y + out + 1.1, 1.3, WOOD_LIGHT, 0.15)
        scene.box((x - 0.45, y + out + 0.1, low + 1.0), (x + 0.45, y + out + 0.9, high - 1.0), WOOD_LIGHT)
    scene.thing(0, 0)
    roofs = z0 + (z1 - z0) * 0.36
    steps = [(-1.0, 0.0), (-0.45, 3.4), (0.1, 1.0), (0.55, -2.2), (1.0, 0.0)]  # the roofs across the street
    for (a, up), (b, _next) in itertools.pairwise(steps):
        top = roofs + up
        scene.box((x + half * a, y + thick - 0.6, z0), (x + half * b, y + thick - 0.3, top), PANE_LOW, kind="pane")
        scene.box((x + half * a, y + thick - 0.6, top), (x + half * b, y + thick - 0.3, z1), PANE, kind="pane")
    scene.thing(3, 2)
    scene.box((x - half - 3.0, y - 3.4, z0 - 1.6), (x + half + 3.0, y + 2.0, z0), blend(plaster, "ffffff", 0.3), 0.35)
    scene.thing(2, 1)
    scene.box((x - half - 2.0, y - 1.2, z0 - 4.4), (x + half + 2.0, y + 0.2, z0 - 1.6), WOOD, 0.25)


def radiator(scene, x, y, sections=8, high=22.0):
    """A steam radiator of cast iron under a window: its sections, its feet, the pipe with the valve."""
    pitch, wide = 3.0, sections * 3.0
    for n in range(sections):
        a = x - wide / 2 + (n + 0.5) * pitch
        scene.thing(1, 1)
        for b in (y - 2.0, y - 4.4):
            scene.tube([(a, b, 2.2), (a, b, high - 1.0)], 1.1, "8f8c82", 8)
        scene.ball((a, y - 3.2, high - 1.0), (1.1, 2.4, 1.3), "a5a297", around=10, down=6)
        scene.ball((a, y - 3.2, 2.6), (1.1, 2.4, 1.2), "8d8a81", around=10, down=6)
    for a in (x - wide / 2 + 1.0, x + wide / 2 - 1.0):
        scene.box((a - 0.8, y - 4.4, 0.0), (a + 0.8, y - 2.0, 2.0), "77746c")
    side = x + wide / 2
    scene.thing(1, 1)
    scene.tube([(side, y - 3.2, 3.0), (side + 2.6, y - 3.2, 3.0), (side + 2.6, y - 3.2, 0.0)], 0.7, "77746c", 8)
    scene.ball((side + 2.6, y - 3.2, 4.2), (1.1, 1.1, 0.6), WOOD_DARK, around=10, down=6)
