"""Renders the crowd's modelled pedestrians as the game draws them: two walks of eight pictures and one standing.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python walkers.py -- --out DIR

The model, the skeleton, the two walks, the camera, the light and the lines are the trial's `walker.py`
(speckled-magpie), which this script runs from its own folder and does not copy. It adds the picture of
a pedestrian standing still, both feet down, hair of its own for the views from behind, and the
reduction to the game's size.

For each of the five views it writes the coat (`body`), in greys for the game to tint, and everything
else (`trim`), drawn over it: `walker_<view>_<layer>_<walk>_<0 to 7>.png` and
`walker_<view>_<layer>_stand.png`. Every picture is one canvas with the body over one pixel of it.
"""

import argparse
import importlib.util
import json
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler

TRIAL = Path(__file__).resolve().parent.parent / "speckled-magpie-blender-walker-2026-12-13"
WALKS = ("by_hand", "library")
FRAMES = 8
# Times the game's size the figure is rendered at.
SCALE = 16

# How a pedestrian stands, in the walk's own columns, in degrees: upright, the knees and the arms loose.
STANDING = {
    "does": ["stands"] * 8,
    "stands_until": 8,
    "sole": [0],
    "knee": [6],
    "thigh": [0],
    "shoulder": [0],
    "elbow": [10],
    "hip_turn": [0],
    "shoulder_turn": [0],
    "lean": [1],
}
# The views from behind, whose hair covers the ears and reaches the collar.
BEHIND = ("back", "back_diagonal")

# How far the near foot stands ahead of the body, and the other one behind it, in the game's pixels.
FEET_APART = 0.6


def trial_model():
    spec = importlib.util.spec_from_file_location("walker", TRIAL / "walker.py")
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


def nape(way):
    """How much of the head's egg there is in a direction from its middle, seen from behind: a little less
    toward the bottom, so that the hair ends at the collar and not below it."""
    return 1.0 - 0.2 * ramp(-way.z, 0.3, 0.85)


def hair_behind(way):
    """How much of the hair's egg there is, seen from behind: all of it, over the ears and down to the
    collar, and forward of the ears nothing below the brow, where the cheek shows."""
    brow = 0.72 - 0.2 * abs(way.y)
    line = -1.4 + (brow + 1.4) * ramp(way.x, -0.25, -0.1)
    return nape(way) - 0.2 * ramp((line - way.z) / 0.2, -0.2, 0.6)


def ramp(value, low, high):
    return min(1.0, max(0.0, (value - low) / (high - low)))


def reduced(pixels, scale):
    """The large picture at the game's size: each pixel the mean of its block, weighted by alpha."""
    high, wide = pixels.shape[0] // scale, pixels.shape[1] // scale
    blocks = pixels.astype(np.float64).reshape(high, scale, wide, scale, 4)
    alpha = blocks[..., 3].mean(axis=(1, 3))
    colour = (blocks[..., :3] * blocks[..., 3:]).mean(axis=(1, 3))
    colour = np.divide(colour, alpha[..., None], out=np.zeros_like(colour), where=alpha[..., None] > 1e-9)
    levels = np.rint(np.dstack([colour, alpha]) * 255.0)
    levels[levels[..., 3] == 0] = 0
    return levels / 255.0


class Studio:
    """The trial's model with a camera on it, and the two materials each part is rendered in."""

    def __init__(self, walker):
        self.walker = walker
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.rig = walker.build()
        # The head the trial has, in front, and one for the views from behind: no ears, and hair to the collar.
        self.front = [part for part in self.rig.children if part.name.split(".")[0] in ("ear", "face", "hair")]
        skin, hair = (
            next(part for part in self.front if part.name.startswith(name)).data.materials[0]
            for name in ("face", "hair")
        )
        more = {"rig": self.rig, "bone": "head", "group": "head", "around": 128}
        self.behind = [
            walker.ball("head behind", (0.2, 0.0, walker.HEAD), (5.0, 5.0, 5.3), skin, reach=nape, **more),
            walker.ball("hair behind", (0.0, 0.0, walker.HEAD + 0.1), (5.4, 5.4, 5.7), hair, reach=hair_behind, **more),
        ]
        self.scene = walker.set_up(SCALE, FRAMES)
        groups = sorted({part["group"] for part in self.rig.children})
        self.own, self.marks = {}, {}
        for part in self.rig.children:
            self.own[part] = part.data.materials[0]
            code = f"{20 * (groups.index(part['group']) + 1):02x}{'ff' if part['coat'] else '00'}00"
            self.marks[part] = bpy.data.materials.get(f"mark_{code}") or walker.material(
                f"mark_{code}", code, flat=True
            )

    def dress(self, stuff, samples, filtered):
        for part, made in stuff.items():
            part.data.materials[0] = made
        self.scene.cycles.samples = samples
        self.scene.cycles.filter_width = filtered

    def show_head(self, view):
        """Shows the hair, the ears and the glasses this view is drawn with and hides the others."""
        self.walker.show_head(self.rig, view)
        for part in self.front:
            if view in BEHIND:
                part.hide_render = True
            elif "seen" not in part:
                part.hide_render = False
        for part in self.behind:
            part.hide_render = view not in BEHIND

    def picture(self, view, frame, out, name):
        """One picture of the pose keyed at `frame`: the coat and the trim, at the game's size."""
        self.rig.rotation_euler = Euler((0.0, 0.0, self.walker.heading(view)))
        self.show_head(view)
        self.scene.frame_set(frame)
        scratch = out / "pass.png"
        self.dress(self.own, 4, 1.5)
        seen = self.walker.rendered(self.scene, scratch)
        # One ray a pixel, so that no pixel holds a mixture of two marks.
        self.dress(self.marks, 1, 0.01)
        coat, trim = self.walker.layers(seen, self.walker.rendered(self.scene, scratch), SCALE)
        for layer, pixels in (("body", coat), ("trim", trim)):
            small = reduced(pixels, SCALE)
            solid = np.argwhere(small[..., 3] > 0.0)
            if not len(solid):
                raise SystemExit(f"{view} {name}: the {layer} is empty")
            self.walker.save(out / f"walker_{view}_{layer}_{name}.png", small)

    def fits(self, frames):
        """Stops when a point of the figure falls outside the canvas in any view of the poses keyed."""
        low, high = self.walker.reach_of(self.scene, self.rig, list(self.walker.VIEWS), frames)
        (wide, tall), (x, y) = self.walker.CANVAS, self.walker.ANCHOR
        print(f"the figure reaches from {low.x:.1f}, {low.y:.1f} to {high.x:.1f}, {high.y:.1f} round its anchor")
        if low.x < -x or low.y < -y or high.x > wide - x or high.y > tall - y:
            raise SystemExit("the figure runs over its canvas")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="walkers.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", help="one view alone (repeatable; every view)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    walker = trial_model()
    views = options.view or list(walker.VIEWS)
    print(f"canvas {walker.CANVAS}, the body over {walker.ANCHOR}")

    for walk in WALKS:
        walker.TABLE.clear()
        walker.TABLE.update(json.loads((TRIAL / f"walk_{walk}.json").read_text()))
        studio = Studio(walker)
        walker.key_walk(studio.rig, FRAMES)
        walker.check_feet(studio.scene, studio.rig, list(walker.VIEWS), FRAMES)
        studio.fits(FRAMES)
        for view in views:
            for frame in range(FRAMES):
                studio.picture(view, frame, out, f"{walk}_{frame}")

    walker.TABLE.clear()
    walker.TABLE.update(STANDING)
    # The near leg is at the start of the cycle and the other half a cycle on.
    walker.standing_foot = lambda phase: (FEET_APART if phase < 4.0 else -FEET_APART, walker.ANKLE, 0.0, 0.0)
    studio = Studio(walker)
    walker.key_walk(studio.rig, 1)
    studio.fits(1)
    for view in views:
        studio.picture(view, 0, out, "stand")


if __name__ == "__main__":
    main()
