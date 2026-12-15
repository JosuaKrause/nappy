"""Models a yellow taxi on the crowd's car and renders it in the parts the game draws a crowd car from.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python taxi.py -- --out DIR

The body, the cabin, the glass, the lamps, the camera, the light, the lines and the cut into body, trim and wheels are
the scripts of the crowd's car (rosy-dolphin, tiny-badger); the wheels with muted spokes and the arch that comes down to
the tire are `wheels.py` (busy-koala), and the long shadow is pressed by `shadows.py` (coral-hedgehog). Each is run from
its own folder and none is copied. What is here is what makes the car a taxi.

Under DIR, in the five views of a crowd car, whose west is its east mirrored:

- `taxi_<view>_body.png`: the paint, white, for the game's tint to make yellow;
- `taxi_<view>_wheels_<step>.png`: the wheels, in three steps;
- `<kind>/taxi_<view>_trim.png`: everything else, once for each way in `KINDS` to dress it;
- `taxi_<view>_sign.png`: the sign's lit faces alone, for a light that the dusk does not dim;
- `shadow/taxi_<direction>.png`: the long shadow, in the eight directions.

`large/` has the same finer, and `west/` the three western views rendered for real, to hold the mirrored ones against.
`report.json` has the canvases and the shadow's anchor.
"""

import argparse
import json
import sys
import types
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WHEELS = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
CLOSING = "options = arguments()\nmain()\n"


def wheels_script():
    """`wheels.py` as a module, without the two lines that read its own arguments and run it."""
    module = types.ModuleType("wheels")
    module.__file__ = str(WHEELS)
    sys.modules["wheels"] = module
    text = WHEELS.read_text(encoding="utf-8")
    if not text.endswith(CLOSING):
        raise SystemExit("wheels.py no longer ends as this script expects")
    exec(compile(text.removesuffix(CLOSING), str(WHEELS), "exec"), module.__dict__)
    return module


wheels = wheels_script()
MUTED = wheels.DESIGNS["muted"]

# View: (heading in degrees, canvas width, canvas height, empty rows under the drawing), the crowd car's but for two
# rows more over the side, where the sign stands a little over the roof's far edge.
SIDE, ASLANT, END = (52, 32, 0), (52, 42, 2), (30, 46, 2)
VIEWS = {
    "side": (0.0, *SIDE),
    "front_diagonal": (-45.0, *ASLANT),
    "front": (-90.0, *END),
    "back_diagonal": (45.0, *ASLANT),
    "back": (90.0, *END),
}
WEST = {"side": 180.0, "front_diagonal": -135.0, "back_diagonal": 135.0}

# What is on the taxi and not on the crowd's car. The black is the real cab's plastic
# (`docs/reference/street-fire-escape-yellow-cab-01.jpg`), and so are the rails, the sign's dark foot and the plates.
BLACK, RAIL, SEAM, PLATE, MIRROR = "2b2a30", "2f2b2e", "b07d1e", "dcd8cc", "7d8791"
LIT, UNLIT = "fff4cf", "c8c3b4"


# How the taxi is dressed: whether its sign is lit, and the band of checks along its side, as rows of squares of a size.
KINDS = {
    "plain": {"lit": True, "band": None},
    "unlit": {"lit": False, "band": None},
    "checks": {"lit": True, "band": (2, 2.0, 1.55)},
    "dashes": {"lit": True, "band": (1, 2.0, 1.9)},
}


class Dress:
    """What the crowd's car wears as a taxi, hung under its root. Its two sides are the same."""

    def __init__(self, car, root, lit, band):
        self.car, self.root = car, root
        for old in wheels.pieces(root, "strip"):
            bpy.data.objects.remove(old)
        self.black = car.material("black", BLACK)
        self.sides()
        self.ends()
        self.roof()
        self.sign(lit)
        if band:
            self.checks(*band)

    def box(self, name, low, high, stuff, lined=False):
        return self.car.box(name, low, high, stuff, self.root, lined)

    def flat(self, name, code):
        return self.car.material(name, code, flat=True)

    def plate(self, name, side, along, up, stuff, proud=0.14, deep=0.4):
        """A plate on one flank: `along` and `up` are its two ends, `proud` how far it stands out."""
        near, far = sorted((side * (self.car.HALF_WIDTH - deep), side * (self.car.HALF_WIDTH + proud)))
        return self.box(name, (along[0], near, up[0]), (along[1], far, up[1]), stuff)

    def sides(self):
        car, seam = self.car, self.flat("seam", SEAM)
        reach = car.AXLES[0] - car.WHEEL - 0.7  # from arch to arch
        for side in (-1.0, 1.0):
            self.plate("cladding", side, (-reach, reach), (car.SILL - 0.1, 4.5), self.black, proud=0.3, deep=1.6)
            for x in (-0.45, reach - 0.4):  # the edges of the front door
                self.plate("door_seam", side, (x, x + 0.4), (4.5, 8.3), seam, proud=0.1)
            for x in (0.5, -6.3):
                self.plate("handle", side, (x, x + 1.7), (7.4, 8.0), seam, proud=0.35)
            self.mirror(side)

    def mirror(self, side):
        """A housing on a stalk at the foot of the windshield's post, its glass toward the driver."""
        car = self.car
        near, far = sorted((side * (car.CABIN_FOOT[2] - 0.3), side * (car.HALF_WIDTH + 0.2)))
        self.box("mirror_stalk", (8.8, near, 11.0), (9.5, far, 11.6), self.black)
        near, far = sorted((side * (car.HALF_WIDTH - 0.4), side * (car.HALF_WIDTH + 1.5)))
        self.box("mirror", (8.6, near, 11.0), (9.8, far, 12.9), self.black)
        near, far = sorted((side * (car.HALF_WIDTH - 0.15), side * (car.HALF_WIDTH + 1.25)))
        self.box("mirror_glass", (8.45, near, 11.25), (8.65, far, 12.65), self.flat("mirror_glass", MIRROR))

    def ends(self):
        """The blank plates, and the black lip under each bumper. The bumpers are the crowd car's, in black."""
        car, plate = self.car, self.flat("plate", PLATE)
        self.box("rear_plate", (car.TAIL - 0.35, -2.4, 5.6), (car.TAIL + 0.2, 2.4, 7.7), plate)
        self.box("front_plate", (car.NOSE + 0.3, -1.9, 3.5), (car.NOSE + 1.1, 1.9, 4.75), plate)

    def roof(self):
        """The rails along the roof's two edges, each on three feet."""
        top, rail = self.car.ROOF, self.car.material("rail", RAIL)
        for side in (-1.0, 1.0):
            near, far = sorted((side * 6.0, side * 7.0))  # one column of pixels from the front
            self.box("rail", (-8.6, near, top + 0.25), (3.6, far, top + 0.8), rail)
            for x in (-8.5, -2.9, 2.6):
                self.box("rail_foot", (x, near, top - 0.1), (x + 0.9, far, top + 0.3), rail)

    def sign(self, lit):
        """The sign across the roof over the front seats: a dark foot, a blank box that narrows upward, two dark caps.

        Its faces are parts of their own (`sign_face`), so that they can be lit and rendered alone.
        """
        car, top = self.car, self.car.ROOF
        face = self.flat("lit", LIT) if lit else car.material("unlit", UNLIT)
        middle, half, cap = 0.6, 4.6, 0.7
        self.box("sign_foot", (middle - 1.9, -half - 0.3, top - 0.1), (middle + 1.9, half + 0.3, top + 0.8), self.black)

        def prism(name, y0, y1, grown, stuff):
            low, high = top + 0.8, top + 3.9 + grown
            ring = [(-1.6 - grown, low), (1.6 + grown, low), (0.95 + grown, high), (-0.95 - grown, high)]
            points = [(middle + x, y, z) for y in (y0, y1) for x, z in ring]
            faces = [(0, 1, 2, 3), (4, 5, 6, 7)] + [(n, (n + 1) % 4, 4 + (n + 1) % 4, 4 + n) for n in range(4)]
            return car.add(name, points, faces, stuff, self.root, lined=False)

        prism("sign_face", -half + cap, half - cap, 0.0, face)
        for side in (-1.0, 1.0):
            prism("sign_cap", *sorted((side * (half - cap), side * half)), 0.15, self.black)

    def checks(self, rows, long, high):
        """Squares in turn black and the paint's own, in `rows` one over the other, from lamp to lamp."""
        low = 8.0 - rows * high / 2.0 - 0.6
        for side in (-1.0, 1.0):
            for row in range(rows):
                x = -18.0 + (row % 2) * long
                while x + long <= 18.0 + 1e-6:
                    up = (low + row * high, low + (row + 1) * high)
                    self.plate("check", side, (x, x + long), up, self.black, proud=0.18)
                    x += 2.0 * long


class Taxi:
    """The taxi in a scene of its own, its arches closed and its wheels with spokes, ready to be rendered."""

    def __init__(self, out, scale, dress):
        self.kept, self.dress, self.scale = {}, dress, scale
        wheels.options = types.SimpleNamespace(out=out, scale=scale, view=None)
        wheels.model = self.model
        self.police, self.root, self.rendered, self.moved = wheels.stage("taxi", True, scale)
        self.cut, self.car = self.police.cut, self.police.car

    def model(self, _name):
        """What `wheels.py` asks of a car: its scripts, what builds it, and half its width."""
        police = wheels.script(wheels.POLICE, "police_car")
        car, parts = police.car, police.cut.parts
        car.PAINT, car.CHROME, car.VIEWS = "ffffff", BLACK, dict(VIEWS)
        car.VIEWS |= {f"{view}_west": (heading, *VIEWS[view][1:]) for view, heading in WEST.items()}

        def keeping(*given):
            small, self.kept["large"] = parts(*given)
            return small, None

        police.cut.parts = keeping

        def build():
            root = car.build()
            Dress(car, root, **self.dress)
            return root

        return police, build, car.HALF_WIDTH

    def sign_alone(self, view, scratch):
        """The share of each pixel that the sign's faces fill, as an alpha, in the lit face's color."""
        self.cut.shown(self.root, {self.cut.BODY, self.cut.TRIM, self.cut.WHEELS})
        self.car.aim(bpy.context.scene, self.root, view, self.scale)
        shown, rest = (self.car.material(name, "000000", flat=True) for name in ("shown", "rest"))
        next(n for n in shown.node_tree.nodes if n.type == "EMISSION").inputs["Color"].default_value = (1, 1, 1, 1)
        worn = {thing: thing.data.materials[0] for thing in self.root.children}
        for thing in worn:
            thing.data.materials[0] = shown if thing.name.startswith("sign_face") else rest
        seen = self.cut.render(bpy.context.scene, scratch / "sign.png", lines=False)
        for thing, stuff in worn.items():
            thing.data.materials[0] = stuff
        share = self.cut.mean((seen[..., 0] > 0.5) * 1.0, self.scale)
        return np.ones((*share.shape, 3)) * self.cut.rgb(LIT), share

    def save(self, path):
        """Saves the scene before any picture is rendered, since a render leaves the name of its folder in the file."""
        wheels.fit(self.car, bpy.context.scene, self.root, MUTED, 0.0, self.scale)
        # `save_scene` turns the car to a direction of the police car's.
        self.car.VIEWS["south-east"] = self.car.VIEWS["front_diagonal"]
        bpy.context.scene.render.filepath = "//"
        self.police.save_scene(path, bpy.context.scene, self.root, self.scale)


def long_shadows(taxi, out):
    """The taxi's long shadow, pressed from this model by the script that pressed the crowd car's."""
    long = wheels.script(wheels.EVIDENCE / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py", "shadows")
    press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
    car = taxi.car

    def build():
        root = car.build()
        Dress(car, root, **taxi.dress)
        wheels.close(car, root, car.HALF_WIDTH)
        return root

    model = types.SimpleNamespace(build=build, VIEWS=VIEWS, PITCH=car.PITCH, lowest_row=car.lowest_row)
    shapes = long.car_shadows(press, model, long.LENGTH)
    shapes = {name.replace("car_", "taxi_"): shape for name, shape in shapes.items()}
    long.falls_south_west(press, shapes)
    out.mkdir(exist_ok=True)
    return long.render_all(press, shapes, out)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="taxi.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--kind", action="append", choices=list(KINDS), help="one way to dress it (repeatable; all)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    out, scale = options.out.resolve(), options.scale
    for folder in ("passes", "large", "west", "shadow"):
        (out / folder).mkdir(parents=True, exist_ok=True)

    for kind in options.kind or KINDS:
        (out / kind).mkdir(exist_ok=True)
        taxi = Taxi(out, scale, KINDS[kind])
        cut, first = taxi.cut, kind == (options.kind or list(KINDS))[0]
        if first and options.blend:
            taxi.save(options.blend)
        for view in VIEWS:
            small = taxi.rendered(view, MUTED)
            large = taxi.kept["large"]
            cut.save(out / kind / f"taxi_{view}_trim.png", *small["trim"])
            cut.save(out / "large" / f"{kind}_{view}_trim.png", *large["trim"])
            if not first:
                continue
            cut.save(out / f"taxi_{view}_body.png", *small["body"])
            cut.save(out / "large" / f"taxi_{view}_body.png", *large["body"])
            cut.save(out / "large" / f"taxi_{view}_wheels.png", *large["wheels"])
            cut.save(out / f"taxi_{view}_wheels_0.png", *small["wheels"])
            cut.save(out / f"taxi_{view}_sign.png", *taxi.sign_alone(view, out / "passes"))
            for step in range(1, 1 if wheels.from_an_end(taxi.root) else MUTED.steps):
                turned = taxi.rendered(view, MUTED, MUTED.repeat() * step / MUTED.steps)
                cut.save(out / f"taxi_{view}_wheels_{step}.png", *turned["wheels"])
        if first:
            for view in WEST:
                for part, picture in taxi.rendered(f"{view}_west", MUTED).items():
                    cut.save(out / "west" / f"taxi_{view}_{part}.png", *picture)
        print(f"{kind}: done")
    report = {"views": VIEWS, "moved": taxi.moved, "steps": MUTED.steps, "shadow": long_shadows(taxi, out / "shadow")}
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


main()
