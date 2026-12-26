"""Renders a modelled vehicle with the ground under it as long up the screen as the streets' tiles are.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python deeper.py -- --vehicle car --size 1.9 --out DIR

It is `sized.py` of `how-big-the-vehicles-are-2026-12-14`, with its options, and one thing more: the finished model,
turned to its heading, is stretched along the ground away from the viewer by what the camera's tilt takes off it,
1 / 0.643. The camera stays as it is, 40 degrees down with no vanishing point, so a height shows as before, and a pixel
of ground is a pixel of the picture both along the screen and up it.
"""

import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
SIZED = Path(__file__).resolve().parent.parent / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
SEEN = math.sin(math.radians(40.0))  # of its length, what the camera sees of the ground that runs away from it
LONG, WIDE = 48.0, 29.0  # of the ground under the largest vehicle here, at today's size

sized = types.ModuleType("sized")
sized.__file__ = str(SIZED)
sys.modules["sized"] = sized
exec(compile(SIZED.read_text(encoding="utf-8").removesuffix("main()\n"), str(SIZED), "exec"), sized.__dict__)
grown, canvas = sized.grown, sized.canvas


def stretched(build, size):
    """What builds the vehicle, held by a thing that stretches the world's ground and not the vehicle's own length."""
    made = grown(build, size)

    def held():
        root = made()
        holder = bpy.data.objects.new("stretched", None)
        bpy.context.scene.collection.objects.link(holder)
        holder.scale = (1.0, 1.0 / SEEN, 1.0)
        root.parent = holder
        return root

    return held


def higher(view, size):
    """A canvas with room for the longer ground."""
    heading, wide, high, empty = canvas(view, size)
    turned = math.radians(heading)
    deep = (abs(math.sin(turned)) * LONG + abs(math.cos(turned)) * WIDE) * size
    return heading, wide, high + math.ceil(deep * (1.0 - SEEN)) + 4, empty


sized.grown, sized.canvas = stretched, higher
sized.main()
