"""The body every van of the game can be built on, and how a van is rendered.

`build()` makes the cab, the box, the wheels, the lamps and the doors at the back from the measures and the paint of a
`Van`, out of the crowd car's own pieces (`car.py` of rosy-dolphin). What makes it one van and no other, its doors at
the side, a hatch, a sign or mesh on its windows, the van's own script puts on it with `on_side()` and `seam()`.
`render()` writes the pictures. `delivery_van.py` beside this file is the first to use it.

The camera, the light, the lines, the cut into parts and the shadow are the police car's (`police_car.py`, brisk-toad),
which runs them from the crowd car's scripts. Nothing of them is copied here.
"""

import json
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
POLICE = Path(__file__).resolve().parent.parent / "brisk-toad-blender-police-car-2026-12-14" / "police_car.py"


def police_car():
    """The police car's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType("police_car")
    module.__file__ = str(POLICE)
    sys.modules[module.__name__] = module
    exec(compile(POLICE.read_text(encoding="utf-8").removesuffix("main()\n"), str(POLICE), "exec"), module.__dict__)
    return module


police = police_car()
car, cut = police.car, police.cut


@dataclass(frozen=True)
class Van:
    """A van's measures, in the game's pixels, and its paint. Its nose is toward +x and its right side at negative y."""

    length: float
    width: float
    height: float
    axle: float  # how far either axle stands from its middle
    paint: str
    roof: str
    ribs: str  # the three pressed lines along the roof
    skirt: str  # the sill along both sides, and the bumpers
    glass: str  # the windshield and the windows of the cab doors
    rear_window: str
    headlamp: str
    tail_lamp: str
    blinker: str
    wheel: float = 4.9
    hood: float = 12.6  # the height of the hood at its back, where the windshield starts
    cab: float = 12.4  # how far from the nose the cab doors end
    corner: float = 1.7

    @property
    def nose(self):
        return self.length / 2.0

    @property
    def half(self):
        return self.width / 2.0

    @property
    def cab_seam(self):
        """Where the cab doors end, as the two sides of the gap behind them."""
        return self.nose - self.cab - 0.35, self.nose - self.cab + 0.35

    @property
    def windshield(self):
        """Where the windshield starts and ends along the van: it leans back over the cab doors."""
        return self.nose - 3.4, self.nose - 8.6


def on_side(van, root, name, side, along, up, stuff, proud=0.14):
    """A flat thing on one side of the van, 1 its left and -1 its right, from `along` to `along` and `up` to `up`."""
    near, far = sorted((side * (van.half - 0.4), side * (van.half + proud)))
    car.box(name, (along[0], near, up[0]), (along[1], far, up[1]), stuff, root, lined=False)


def unlined(made):
    """Takes the lines off a piece."""
    bpy.data.collections[car.UNLINED].objects.link(made)
    return made


def seam(van, root, side, along, up, line, wide=0.7):
    """The gap round a door on one side."""
    (x0, x1), (z0, z1) = along, up
    for spot in (((x0, x0 + wide), up), ((x1 - wide, x1), up), (along, (z0, z0 + wide)), (along, (z1 - wide, z1))):
        on_side(van, root, "seam", side, *spot, line, proud=0.1)


def corner_lamp(van, root, out, side, up, deep, broad, stuff):
    """A lamp round one corner of the van, so that it shows from the end and from the side: `out` is 1 at the nose."""
    x, y = out * (van.nose + 0.05), side * (van.half + 0.15)
    low, high = zip(*(sorted(pair) for pair in ((x - out * deep, x), (y - side * broad, y), up)), strict=True)
    car.box("lamp", low, high, stuff, root, lined=False)


def build(van):
    """Builds the van and hands back its root, which carries its heading."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("van", None)
    bpy.context.collection.objects.link(root)
    paint, roof = car.material("paint", van.paint), car.material("roof", van.roof)
    glass, dark = car.material("glass", van.glass, flat=True), car.material("grille", car.GLASS_DARK, flat=True)
    tire, hub = car.material("tire", car.TYRE, flat=True), car.material("hub", car.HUB, flat=True)
    skirt, line = car.material("skirt", van.skirt, flat=True), car.material("line", car.LINE_INSIDE, flat=True)
    rear = car.material("rear_window", van.rear_window, flat=True)
    headlamp, tail_lamp = (
        car.material(name, code, flat=True) for name, code in (("head", van.headlamp), ("tail", van.tail_lamp))
    )
    blinker = car.material("blinker", van.blinker, flat=True)
    nose, half, high, sill = van.nose, van.half, van.height, car.SILL
    foot, top = van.windshield

    def ring(front, inset, height):
        return car.plan(front, inset - nose, half - inset, van.corner, height)

    # One skin from the sill to the edge of the roof: upright behind, and in front the hood and the windshield.
    body = car.loft(
        "body",
        [
            ring(nose - 0.6, 0.5, sill),
            ring(nose, 0.0, sill + 1.4),
            ring(nose - 0.5, 0.0, van.hood - 1.8),
            ring(foot, 0.0, van.hood),
            ring(top, 0.5, high - 1.2),
        ],
        paint,
        root,
    )
    # One line goes round the roof, the body's: two so close together turn to a checkerboard in the diagonals.
    unlined(car.loft("roof", [ring(top, 0.5, high - 1.3), ring(top - 1.2, 1.3, high)], roof, root))
    ribs = car.material("ribs", van.ribs, flat=True)
    for y in (-0.5 * half, 0.0, 0.5 * half):
        car.box("rib", (2.6 - nose, y - 0.45, high - 0.1), (top - 2.4, y + 0.45, high + 0.1), ribs, root, lined=False)

    for x in (van.axle, -van.axle):
        # The arches go through from side to side, and what is dark behind the wheels has no lines: the line tool draws
        # the far edge of a recess through the paint over it.
        arch = car.disc("arch", x, -half - 2.0, half + 2.0, van.wheel, van.wheel + 0.6, tire, root)
        opening = body.modifiers.new("arch", "BOOLEAN")
        opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
        opening.material_mode = "TRANSFER"
        arch.hide_render = True
        car.disc("well", x, 3.4 - half, half - 3.4, van.wheel, van.wheel + 0.5, tire, root, lined=False)
        for side in (-1.0, 1.0):
            inside, outside = side * (half - 3.4), side * (half + 0.9)
            car.disc("wheel", x, inside, outside, van.wheel, van.wheel, tire, root, lined=False)
            car.disc("hub", x, outside, outside + side * 0.1, van.wheel, van.wheel * 0.45, hub, root, lined=False)

    def windshield(across, up):
        """A point on the windshield: -1 to 1 across it, 0 to 1 up it."""
        reach = half - van.corner * 1.6 - 0.5 * up
        return foot + (top - foot) * up, across * reach, van.hood + (high - 1.2 - van.hood) * up

    corners = [windshield(*at) for at in ((-1, 0.06), (1, 0.06), (1, 0.94), (-1, 0.94))]
    unlined(car.pane("windshield", corners, glass, root))
    back, floor, sash = nose - van.cab, sill + 3.0, high - 2.6
    for side in (-1.0, 1.0):
        # The skirt between the wheels and behind them, and the cab's door with its window cut to the windshield.
        clear = van.axle - van.wheel - 0.8
        on_side(van, root, "skirt", side, (-clear, clear), (sill, sill + 2.6), skirt)
        on_side(van, root, "skirt", side, (van.corner - nose, -van.axle - van.wheel - 0.8), (sill, sill + 2.6), skirt)
        on_side(van, root, "seam", side, van.cab_seam, (floor, high - 1.6), line, proud=0.1)
        y = side * (half + 0.02)
        lean = (foot - top) / (high - 1.2 - van.hood)
        front = [(foot - 0.6 - lean * (z - van.hood), y, z) for z in (van.hood - 0.9, sash)]
        car.pane("door_window", [(back + 1.0, y, van.hood - 0.9), *front, (back + 1.0, y, sash)], glass, root)
        # The mirror stands off the door in front of its window.
        low, far = sorted((side * (half + 0.2), side * (half + 2.0)))
        car.box("mirror", (foot - 1.9, low, van.hood - 0.4), (foot - 0.4, far, van.hood + 2.4), tire, root, lined=False)
        corner_lamp(van, root, 1.0, side, (6.4, 8.8), 1.3, 4.2, headlamp)
        corner_lamp(van, root, 1.0, side, (8.8, 10.4), 2.4, 2.6, blinker)
        corner_lamp(van, root, -1.0, side, (7.2, 11.0), 1.5, 2.2, tail_lamp)
        corner_lamp(van, root, -1.0, side, (11.0, 13.8), 1.5, 2.2, blinker)
        # One of the two doors at the back, with a window.
        low, far = sorted((side * 0.7, side * (half - 3.4)))
        car.box("rear_window", (-nose - 0.1, low, 11.6), (0.3 - nose, far, high - 3.0), rear, root, lined=False)
    car.box("rear_seam", (-nose - 0.1, -0.35, sill + 2.0), (0.3 - nose, 0.35, high - 2.0), line, root, lined=False)
    car.box("grille", (nose - 1.0, 4.6 - half, 6.6), (nose + 0.05, half - 4.6, 8.6), dark, root, lined=False)
    for x, out in ((nose, 1.0), (-nose, -1.0)):
        low, far = sorted((x - out * 2.6, x + out * 0.6))
        car.box("bumper", (low, -half - 0.15, sill + 0.2), (far, half + 0.15, sill + 2.9), skirt, root, lined=False)
    return root


def render(name, made, canvases, options):
    """Writes a van's pictures: `<name>_<direction>_body.png` and `_wheels.png`, the same put together, finer ones into
    `large/` and its long shadow into `shadow/`. `made()` builds it, and `canvases` gives each direction's heading and canvas."""
    out, scale, scratch = options.out.resolve(), options.scale, options.out.resolve() / "passes"
    for folder in (out / "large", out / "shadow", scratch):
        folder.mkdir(parents=True, exist_ok=True)
    style = cut.STYLES["street"]
    car.TONES, car.FOLD, car.OUTLINE, car.VIEWS = style.tones, style.fold, style.outside, canvases
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = made()
    scene = car.set_up(scale)
    if options.blend:
        police.save_scene(options.blend, scene, root, scale)
    marks = {}
    for part, color in cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = color
    for direction in canvases:
        cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
        car.aim(scene, root, direction, scale)
        small, large = cut.parts(car, car.PAINT, style, scene, root, marks, scratch, scale)
        for parts, path in ((small, out / f"{name}_{direction}"), (large, out / "large" / f"{name}_{direction}")):
            body = police.one_body(parts)
            cut.save(f"{path}_body.png", *body)
            cut.save(f"{path}_wheels.png", *parts["wheels"])
            cut.save(f"{path}.png", *police.one_body({"body": body, "trim": parts["wheels"]}))
        print(f"{direction}: done")
    # The police car's own press, given this van to build; it names its pictures after the police car.
    police.build = made
    report = {"shadow": police.long_shadows(out / "shadow"), "empty rows": {d: v[3] for d, v in canvases.items()}}
    for direction in canvases:
        (out / "shadow" / f"police_car_{direction}.png").replace(out / "shadow" / f"{name}_{direction}.png")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


def headings(side, aslant, end):
    """The eight directions with their headings in degrees, given the canvas and the empty rows of each kind of view."""
    views = {}
    for name, heading in (("east", 0), ("south-east", -45), ("south", -90), ("south-west", -135)):
        views[name] = (float(heading), *(side if heading == 0 else end if heading == -90 else aslant))
    for name, heading in (("west", 180), ("north-west", 135), ("north", 90), ("north-east", 45)):
        views[name] = (float(heading), *(side if heading == 180 else end if heading == 90 else aslant))
    return views
