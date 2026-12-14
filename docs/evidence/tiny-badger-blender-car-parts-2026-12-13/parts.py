"""Renders the modelled car's five views, each in the three parts the game draws of a crowd car.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python parts.py -- --out DIR

The model, the camera, the light and the lines are the trial's `car.py`, which this script runs from
its own folder and does not copy. `--style street`, the default, draws it as today's car is drawn;
`--style trial` as the trial drew it, to check the parts against the trial's pictures. For each view it writes `car_<view>_body.png`, `_trim.png` and
`_wheels.png` at the game's size, and the same at `--scale` times it into `large/`.

The game draws the body times one of its paints, the trim over it, and the wheels over both, with
the body and trim lifted up to a pixel as the car drives. So every point of the whole car's picture
is given to one part alone, and where a pixel at the game's size holds more than one part, a lower
part's alpha is what makes the three, laid over each other, the whole picture's own mean.
"""

import argparse
import ast
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bpy
import numpy as np

TRIAL = Path(__file__).resolve().parent.parent / "rosy-dolphin-blender-car-2026-12-13" / "car.py"

# Who a point of the picture belongs to.
NOBODY, BODY, TRIM, WHEELS = 0, 1, 2, 3
IDENTITY = {BODY: (1, 0, 0, 1), TRIM: (0, 1, 0, 1), WHEELS: (0, 0, 1, 1)}

# The model's objects by part. The recess a wheel stands in is cut into the body with the arch's
# tire-black, which the paint must not tint, so the recess is trim and rides with the body.
PART_OF = {"body": BODY, "cabin": BODY, "wheel": WHEELS, "hub": WHEELS}

# The line of today's car (`stroke="#3b2d32"` in `art/crowd/car_*.svg`), which the game's paint
# darkens on the body.
LINE = "3b2d32"


@dataclass(frozen=True)
class Style:
    """How the model is drawn. The shares are the paint's, by how squarely a surface faces the light
    (`car.TONES`); the widths are in the game's pixels, and the outline's are how far it reaches
    outside the car's edge and inside it."""

    tones: list
    fold: float
    outside: float
    inside: float
    wheel_line: str
    # Whether the line of a fold on the body comes out in its own color under the trial's paint.
    folds_unpainted: bool


STYLES = {
    # The stroke, 0.8 wide and centered on the edge, and the three fills of `car_side_body.svg`
    # (ffffff, f4f4f4, dcdcdc). The folds keep the trial's width: at 0.8 the posts between this car's
    # windows, and the side of its end views, close up into one dark bar.
    "street": Style([(-1.0, 0.863), (0.40, 0.957), (0.72, 1.0)], 0.55, 0.4, 0.4, LINE, False),
    "trial": Style([(-1.0, 0.62), (0.10, 0.74), (0.40, 0.84), (0.72, 1.0)], 0.55, 0.8, 0.0, "20140f", True),
}

# How far down behind a wheel the recess goes on where the body stops, in the game's pixels: more
# than `WheelBob.HEIGHT`, so that the lifted body uncovers tire-black and never the road.
LIFT_COVER = 2.0


def trial_model(path):
    """The trial's script as a module, without its closing call of its own `main()`."""
    tree = ast.parse(path.read_text(encoding="utf-8"), str(path))
    tree.body = [
        line
        for line in tree.body
        if not (isinstance(line, ast.Expr) and isinstance(line.value, ast.Call) and ast.unparse(line) == "main()")
    ]
    module = types.ModuleType("car")
    module.__file__ = str(path)
    exec(compile(tree, str(path), "exec"), module.__dict__)  # noqa: S102
    return module


def rgb(code):
    return np.array([int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)])


def part_of(thing):
    """A thing's part at the car's present heading.

    A wheel on the side turned away from the camera shows, if at all, as a sliver past the far edge
    of the body. The game draws the wheels over the body, so that sliver would lie on the lifted
    body: it is trim and rides with what hides the rest of it.
    """
    part = PART_OF.get(thing.name.split(".")[0], TRIM)
    if part == WHEELS:
        across = math.copysign(1.0, sum(vertex.co.y for vertex in thing.data.vertices))
        if math.cos(thing.parent.rotation_euler.z) * across > 1e-6:
            return TRIM
    return part


def load(path):
    """A picture's pixels, top row first."""
    picture = bpy.data.images.load(str(path), check_existing=False)
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "Non-Color"
    width, height = picture.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    bpy.data.images.remove(picture)
    return pixels.reshape(height, width, 4)[::-1].astype(np.float64)


def save(path, colour, alpha):
    """Writes a picture from a new image, which carries no note of the render's date."""
    height, width = alpha.shape
    pixels = np.dstack([np.where(alpha[..., None] > 0.0, colour, 0.0), alpha])
    levels = np.clip(np.rint(pixels * 255.0), 0, 255)
    levels[levels[..., 3] == 0] = 0
    finished = bpy.data.images.new("finished", width, height, alpha=True)
    finished.pixels.foreach_set((levels[::-1] / 255.0).astype(np.float32).ravel())
    finished.filepath_raw = str(path)
    finished.file_format = "PNG"
    finished.save()
    bpy.data.images.remove(finished)


def shown(root, parts):
    """Renders only the objects of these parts. An arch only cuts the body and is never shown."""
    for thing in root.children:
        thing.hide_render = thing.name.startswith("arch") or part_of(thing) not in parts


def render(scene, path, lines, line_colour=None):
    scene.render.use_freestyle = lines
    if line_colour is not None:
        channels = np.where(line_colour <= 0.04045, line_colour / 12.92, ((line_colour + 0.055) / 1.055) ** 2.4)
        bpy.data.linestyles["folds"].color = channels
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    return load(path)


def owners(scene, root, path, marks):
    """Which part each point of the picture shows, read off a render in three pure colors."""
    worn = {thing: thing.data.materials[0] for thing in root.children}
    for thing in worn:
        thing.data.materials[0] = marks[part_of(thing)]
    seen = render(scene, path, lines=False)
    for thing, stuff in worn.items():
        thing.data.materials[0] = stuff
    return np.where(seen[..., 3] > 0.5, np.argmax(seen[..., :3], axis=2) + 1, NOBODY)


def grown(mask, reach):
    """The mask with every point within `reach` of it."""
    height, width = mask.shape
    before = np.zeros((height + 2 * reach, width + 2 * reach + 1), dtype=np.int32)
    before[:, 1:] = np.cumsum(np.pad(mask, reach), axis=1)
    result = np.zeros_like(mask)
    for dy in range(-reach, reach + 1):
        half = math.isqrt(reach * reach - dy * dy)
        row = before[reach + dy : reach + dy + height]
        result |= row[:, reach + half + 1 : reach + half + 1 + width] > row[:, reach - half : reach - half + width]
    return result


def spread(owner, wanted, reach):
    """Gives each `wanted` point with no owner the nearest one's, up to `reach` points away."""
    height, width = owner.shape
    padded = np.pad(owner, reach)
    result = owner.copy()
    near = range(-reach, reach + 1)
    for dy, dx in sorted(((y, x) for y in near for x in near), key=lambda at: (at[0] ** 2 + at[1] ** 2, at)):
        empty = wanted & (result == NOBODY)
        if not empty.any():
            break
        moved = padded[reach + dy : reach + dy + height, reach + dx : reach + dx + width]
        result[empty] = moved[empty]
    return result


def mean(values, scale):
    """Each block of `scale` by `scale` points as one pixel."""
    height, width = values.shape[0] // scale, values.shape[1] // scale
    return values.reshape(height, scale, width, scale, *values.shape[2:]).mean(axis=(1, 3))


def share(part, whole):
    return np.divide(part, whole, out=np.zeros_like(part), where=whole > 1e-9)


def averaged(colour, mask, scale):
    """A part's coverage of each pixel, and the mean color of what it covers."""
    covered = mean(mask.astype(np.float64), scale)
    return covered, share(mean(colour * mask[..., None], scale), np.repeat(covered[..., None], 3, axis=2))


def split(scale, behind, visible):
    """The three parts of one view at the game's size, as (color, alpha) each."""
    owner, body_colour, trim_colour, wheel_colour = visible
    wheels, wheels_rgb = averaged(wheel_colour, owner == WHEELS, scale)
    trim, trim_rgb = averaged(trim_colour, owner == TRIM, scale)
    body, body_rgb = averaged(body_colour, owner == BODY, scale)

    # Where a wheel covers the whole pixel, the parts under it are what stands behind the wheel.
    hidden = wheels > 1.0 - 1e-9
    behind_owner, behind_body, behind_trim, under_owner, under_colour = behind
    for part, covered, colour, source in (
        (TRIM, trim, trim_rgb, behind_trim),
        (BODY, body, body_rgb, behind_body),
    ):
        there, there_rgb = averaged(source, behind_owner == part, scale)
        covered[hidden], colour[hidden] = there[hidden], there_rgb[hidden]
    above = np.where(hidden, 0.0, wheels)
    trim_alpha = share(trim, 1.0 - above)

    # And where the trim covers it all, the body under it is the body with nothing on it.
    covered = trim_alpha > 1.0 - 1e-9
    body_alpha = share(body, 1.0 - above - trim)
    under, under_rgb = averaged(under_colour, under_owner == BODY, scale)
    body_alpha[covered], body_rgb[covered] = under[covered], under_rgb[covered]
    return {"body": (body_rgb, body_alpha), "trim": (trim_rgb, trim_alpha), "wheels": (wheels_rgb, wheels)}


def parts(car, paint, style, scene, root, marks, scratch, scale):
    """One view's parts, at the game's size and large."""
    tire = rgb(car.TYRE)
    # The trial draws its folds in one color over its one paint. Divided by that paint, the fold is
    # a step of the body's own scale, and the game's paint gives the trial's line back.
    folds = rgb(LINE)
    body_folds = folds / rgb(paint) if style.folds_unpainted else folds

    shown(root, {BODY, TRIM, WHEELS})
    owner = owners(scene, root, scratch / "owner.png", marks)
    body_colour = render(scene, scratch / "body.png", True, body_folds)[..., :3]
    whole = render(scene, scratch / "whole.png", True, folds)
    trim_colour = whole[..., :3]
    # A fold at the car's edge is drawn half outside it. The trial's outline goes round that line
    # too; the street's is centered on the car's own edge and covers it.
    solid = owner != NOBODY if style.inside else whole[..., 3] > 0.5
    outlined = grown(solid, round(style.outside * scale)) & ~solid
    covered = solid | outlined
    if style.inside:
        outlined |= solid & grown(~solid, round(style.inside * scale))
    owner = spread(np.where(solid, owner, NOBODY), covered, math.ceil((style.outside + style.fold) * scale))
    if (covered & (owner == NOBODY)).any():
        raise SystemExit("a point of the car has no part near it")
    # The line round the car rides with the part it goes round; a bumper's or a lamp's is the body's.
    owner[outlined & (owner == TRIM)] = BODY
    body_colour[outlined] = rgb(LINE)
    trim_colour[outlined] = rgb(style.wheel_line)

    shown(root, {BODY, TRIM})
    behind_owner = owners(scene, root, scratch / "behind_owner.png", marks)
    behind_body = render(scene, scratch / "behind_body.png", True, body_folds)[..., :3]
    behind_trim = render(scene, scratch / "behind_trim.png", True, folds)[..., :3]
    for rows in range(1, round(LIFT_COVER * scale) + 1):
        lower = np.zeros_like(owner, dtype=bool)
        lower[rows:] = ((owner == BODY) | (owner == TRIM))[:-rows]
        bare = lower & (owner == WHEELS) & (behind_owner == NOBODY)
        behind_owner[bare] = TRIM
        behind_trim[bare] = tire

    shown(root, {BODY})
    under_owner = owners(scene, root, scratch / "under_owner.png", marks)
    under_colour = render(scene, scratch / "under.png", True, body_folds)[..., :3]

    behind = (behind_owner, behind_body, behind_trim, under_owner, under_colour)
    small = split(scale, behind, (owner, body_colour, trim_colour, trim_colour))
    large = split(1, behind, (owner, body_colour, trim_colour, trim_colour))
    return small, large


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="parts.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--model", type=Path, default=TRIAL, help="the trial's car.py (beside this folder)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--style", choices=list(STYLES), default="street", help="how it is drawn (street)")
    options = parser.parse_args(given)
    style = STYLES[options.style]
    out = options.out.resolve()
    scratch = out / "passes"
    for folder in (out, out / "large", scratch):
        folder.mkdir(parents=True, exist_ok=True)

    car = trial_model(options.model.resolve())
    paint = car.PAINT
    car.PAINT = "ffffff"
    # `OUTLINE` is also how far above the ground row the trial's camera stands the car.
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = car.build()
    scene = car.set_up(options.scale)
    marks = {}
    for part, colour in IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = colour
    for view in car.VIEWS:
        shown(root, {BODY, TRIM, WHEELS})
        car.aim(scene, root, view, options.scale)
        small, large = parts(car, paint, style, scene, root, marks, scratch, options.scale)
        for name in small:
            save(out / f"car_{view}_{name}.png", *small[name])
            save(out / "large" / f"car_{view}_{name}@{options.scale}x.png", *large[name])
        print(f"{view}: done")


main()
