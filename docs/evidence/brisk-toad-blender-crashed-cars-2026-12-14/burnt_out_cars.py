"""Models the four burnt-out cars that seal a street, and renders each across the street and along it.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python burnt_out_cars.py -- --out DIR [--blend FILE]

Each is the crowd's modelled car burnt through by `wrecks.py` beside this file: no glass, no tires, no lamps, the body
down on its rims, and the room inside it black but for the frames of its seats. `KINDS` says what befell which. It
writes `burnt_out_car_<kind>.png` (its side, for a street that runs north to south) and
`burnt_out_car_vertical_<kind>.png` (one of its ends, for a street that runs east to west); the same pictures at the
size they are rendered at under `large/`; the long shadows under `shadow/`; and `report.json`.
"""

import math
import sys
from dataclasses import dataclass
from pathlib import Path

from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import wrecks  # noqa: E402
from wrecks import BAY, LEFT, RIGHT, TRUNK, Pieces, Studio, Wreck, car, flat, rough  # noqa: E402

BLACK, METAL, FRAME, CHAR, LINE = "1b191a", "6b5f54", "38312e", "2b2625", "211c1d"
# The roof's sheet where the fire was hottest, pale with ash, and the bare edge where sheet has torn.
ASHEN, TORN = "5f5953", "845a48"
# Steps of color much further apart than a whole car's, so that a hollow in a roof shows at the game's size.
DEEP = [(-1.0, 0.45), (0.30, 0.62), (0.62, 0.80), (0.82, 1.0)]
RIM = wrecks.wheels.Wheel("6b625a", "4f4842", gap="151314", inside=4.1, cap=1.1, ring=0.7, root=1.0, tip=1.4)
RIM_OF = 3.5  # the radius of a rim; the tire round it was 4.8


@dataclass(frozen=True)
class Kind:
    """One wreck: which way it looks in the two pictures, how far the roof hangs in its middle, which corner of the body
    is lowest and by how much, the color of its burnt sheet, the one that takes over from it and how
    (`wrecks.blended()`), what stands open or has fallen in, and how far it is turned."""

    across: float
    along: float
    roof: float
    low: tuple
    sheet: str
    other: str = ""
    way: tuple = ()
    open: str = ""
    skewed: float = 0.0


KINDS = {
    # Today's charcoal, gray with ash on top.
    "shut": Kind(0.0, 90.0, 5.4, (-1.0, 1.0, 0.9), "3e3a38", skewed=2.0),
    # It burned from the engine, where the paint is gone to the metal and that has rusted.
    "hood": Kind(0.0, -90.0, 1.4, (1.0, -1.0, 0.8), "4a4440", "66493b", (0.03, 0.0, 0.0, 0.62), "hood", skewed=-3.0),
    # It burned from the back seat, and a little of the paint is left on its nose.
    "trunk": Kind(180.0, 90.0, 1.8, (-1.0, 1.0, 1.0), "383432", "545a52", (0.03, 0.0, 0.0, 0.86), "trunk", skewed=2.5),
    # It has stood longest: rust, black with soot round the cabin, its roof torn across and its front half on the seats.
    "rusted": Kind(
        180.0, -90.0, 0.8, (1.0, 1.0, 1.4), "66483a", "372f2d", (0.075, 0.045, 0.08, -0.42), "roof", skewed=-2.0
    ),
}
ACROSS, ALONG = "burnt_out_car", "burnt_out_car_vertical"
XS = (-20.4, -18.0, -15.6, -13.0, *(-11.5 + 1.2 * n for n in range(17)), 8.5, 11.0, 13.4, 15.6, 18.0, 20.4)
YS = tuple(-8.9 + 17.8 * n / 14 for n in range(15))
HEART = (-8.0, 0.0, 14.0)  # the rear of the cabin, where the rusted one burned longest
TEAR = (-5.0, 0.6)  # from where to where along the roof it is torn across
# The two torn edges, each a few long rips and no even teeth: how far across the roof, and how far off `TEAR`.
REAR_EDGE = ((-9.4, 1.8), (-6.8, 1.2), (-5.4, -1.0), (-1.6, -0.2), (1.2, -1.4), (5.0, -0.9), (9.4, -2.4))
FRONT_EDGE = ((9.4, -1.8), (6.4, -0.8), (4.9, 1.3), (0.6, 0.4), (-3.2, 1.8), (-9.4, 2.6))
ZS = (4.6, 6.8, 9.0)


def burnt(kind, seed):
    """One wreck, standing on its rims."""
    made = Wreck(kind.sheet)
    if kind.other:
        heart = HEART if kind.open == "roof" else None
        sheet = wrecks.blended("burnt", kind.sheet, kind.other, kind.way, seed, heart=heart)
    else:
        sheet = car.material("burnt", kind.sheet)
    made.drop("strip", "grille", "bumper")
    made.wear(sheet, "body", "cabin")
    if not kind.open:
        car.TONES = DEEP
        made.wear(car.material("ashen", ASHEN), "cabin")
        car.TONES = wrecks.STEPS
    for stuff in made.the("body").data.materials[1:]:
        next(n for n in stuff.node_tree.nodes if n.type == "EMISSION").inputs["Color"].default_value = car.linear(BLACK)
    made.hollow(BLACK)
    for window in wrecks.WINDOWS:
        for side in (LEFT, RIGHT) if wrecks.WINDOWS[window][0] else (LEFT,):
            made.unglaze(window, side, edge="2c2826")
    made.wear(flat("292524"), "lamp")
    frames(made)
    if kind.open == "roof" or kind.roof > 3.0:
        # The roof is down on the seats and folded them.
        made.bend(lambda at: Vector((at.x, at.y, min(at.z, 8.0 + 0.2 * (at.z - 8.0)))), ("frame", "steering"))
    if kind.open == "roof":
        tear(made)
    if kind.open == "hood":
        made.open_up(BAY, BLACK)
        made.engine("4f4740", "443d38", "6b625a", "2a2625", "4a423d")
    if kind.open == "trunk":
        made.open_up(TRUNK, BLACK)
        made.disc_up("spare", (-18.5, 1.0), 4.8, 6.6, 3.0, car.material("spare", "5d554e"), 24)
        made.disc_up("spare", (-18.5, 1.0), 6.6, 6.8, 1.6, flat("2a2625"), 24)
        # The front door on the side toward the camera burnt off its hinges.
        made.cut("body", made.box("cutter", (0.4, 7.0, 4.2), (9.6, 14.0, 12.0), flat("2c2826")))
        made.cut("cabin", made.box("cutter", (0.4, 7.0, 9.0), (6.4, 14.0, 16.6), flat("2c2826")))
    made.refine(("body", "cabin"), XS, YS, ZS)

    end, side, deep = kind.low

    def sunk(at):
        """The whole body down at one corner."""
        share = (1.0 + end * at.x / 22.5) / 2.0 * (1.0 + side * at.y / 11.0) / 2.0
        return Vector((at.x, at.y, at.z - deep * share * 1.4))

    def warped(at):
        """The heat took the spring out of the sheet: the roof hangs, the hood and the trunk lid wave."""
        loose = rough(at, 5.0, seed)
        hang = 0.0
        if at.z > car.BELT:
            over = min(1.0, (at.z - car.BELT) / (car.ROOF - 1.2 - car.BELT))
            # Steep at the rim and flat in the middle, as sheet hangs between rails; the rails give way a little too.
            out = max(abs(at.x + 2.5) / 8.0, abs(at.y) / 8.9)
            rail = 0.35 * max(0.0, 1.0 - ((at.x + 2.5) / 8.0) ** 2)
            hang = kind.roof * over * max(rail, 1.0 - wrecks.eased(0.5, 1.0, out))
            if kind.open == "roof":
                # The front half came down with its pillars, further on one side.
                hang += (at.z - car.BELT) * (0.72 - 0.012 * at.y) * wrecks.eased(TEAR[0] - 0.5, TEAR[1] + 1.0, at.x)
        level = 0.55 if at.z > 8.0 else 0.15
        return Vector((at.x + loose.x * 0.25, at.y + loose.y * 0.4, at.z - hang + loose.z * level * 1.3))

    made.bend(warped, ("body", "cabin"))
    lids(made, kind, sheet, seed)
    if not kind.open:
        buckled(made)
    made.bend(sunk, but=("wheel", "hub"))
    rims(made, kind)
    return made


def tear(made):
    """Tears the roof across from one rail to the other, its edge bare where it tore."""
    edges = [[(at + off, y) for y, off in edge] for at, edge in zip(TEAR, (REAR_EDGE, FRONT_EDGE), strict=True)]
    rim = edges[0] + edges[1]
    points, whole = [(x, y, z) for z in (15.4, 21.0) for x, y in rim], len(rim)
    sides = [(n, (n + 1) % whole, whole + (n + 1) % whole, whole + n) for n in range(whole)]
    ends = [tuple(range(whole)), tuple(range(whole, 2 * whole))]
    made.cut("cabin", made.add("cutter", points, [*sides, *ends], flat(TORN)))
    for side in edges:
        path = [(x, max(-8.7, min(8.7, y)), car.ROOF) for x, y in side]
        made.tube("cabin.lip", path, 0.42, flat(TORN))


def frames(made):
    """What is left of the seats: their frames, with what is charred of the stuffing still in the backs; the bar the
    dashboard hung on, and the steering wheel."""
    steel, char = car.material("frame", FRAME), car.material("char", CHAR)
    for y in (-4.3, 4.3):
        for aside in (-2.5, 2.5):
            made.tube("frame", [(4.8, y + aside, 6.4), (-0.4, y + aside, 6.4), (-2.8, y + aside, 13.6)], 0.4, steel)
        for x, z in ((4.8, 6.4), (2.2, 6.4), (-0.4, 6.4), (-2.8, 13.6)):
            made.tube("frame", [(x, y - 2.5, z), (x, y + 2.5, z)], 0.3, steel)
        # What is charred of the stuffing lies over the frame: bare, its bars looked like letters at the game's size.
        made.lean("frame", y, 2.9, (0.7, 5.6), (-1.9, 13.9), 1.2, char)
        made.box("frame", (-0.6, y - 2.9, 5.4), (5.0, y + 2.9, 6.9), char)
    for x, z in ((-6.0, 6.2), (-10.4, 6.2), (-12.2, 12.2)):
        made.tube("frame", [(x, -7.8, z), (x, 7.8, z)], 0.35, steel)
    for y in (-7.8, -2.6, 2.6, 7.8):
        made.tube("frame", [(-6.0, y, 6.2), (-10.4, y, 6.2), (-12.2, y, 12.2)], 0.3, steel)
    made.lean("frame", 0.0, 7.9, (-9.6, 5.6), (-11.4, 12.6), 1.0, char)
    made.tube("frame", [(9.4, -8.4, 10.2), (9.4, 8.4, 10.2)], 0.6, char)
    made.steering(steel)


def buckled(made):
    """The crease across the doors where they buckled in the heat, bare along its edge, as today's drawing has it."""
    bare = car.material("bare", METAL)
    for side in (LEFT, RIGHT):
        crease = ((-6.0, 7.4), (-2.6, 6.2), (0.8, 7.6), (4.4, 6.0), (7.0, 6.8))
        points = [(x, side * (car.HALF_WIDTH + 0.1), z) for x, z in crease]
        made.tube("bare", points, 0.42, bare)


def lids(made, kind, sheet, seed):
    """The hood or the trunk lid that stands open."""
    if kind.open not in ("hood", "trunk"):
        return
    hood = kind.open == "hood"
    hinge, way, long, steep = (12.8, 1.0, 8.6, 72.0) if hood else (-16.1, -1.0, 5.6, 64.0)

    def lid(u, v):
        across = -7.7 + 15.4 * u
        wave = rough((across, v * long, 0.0), 5.0, seed)
        tilt = math.radians(steep - 16.0 * u * v)
        along = math.cos(tilt) * v * long + wave.x * 0.8 * v
        return hinge + way * along, across, car.BELT + 0.1 + math.sin(tilt) * v * long + wave.z * 0.5 * v

    made.sheet("body.lid", 6, 6, lid, sheet, 0.5)


def rims(made, kind):
    """Bare rims where the tires were, the one under the lowest corner leaning."""
    barrel = flat("242020")
    for tire in made.named("wheel"):
        at = wrecks.middle(tire)
        tire.data.materials[0] = barrel
        for vertex in tire.data.vertices:
            vertex.co.x = at.x + (vertex.co.x - at.x) * RIM_OF / 4.8
            vertex.co.z = at.z + (vertex.co.z - at.z) * RIM_OF / 4.8
    wrecks.wheels.fit(car, None, made.root, RIM, 0.4, 16)
    # `place()` stands a car on tires; this one is down by what they were higher than the rims.
    made.sunk -= 4.8 - RIM_OF
    for side in (LEFT, RIGHT):
        for front in (True, False):
            if (front, side) == (kind.low[0] > 0.0, kind.low[1]):
                made.turn_wheel(front, side, out=14.0, lean=12.0 * side)


def ground(root, kind, seed, name):
    """Soot under and round the wreck, and pale ash in it."""
    soot, ash = Pieces(root, f"{name} soot"), Pieces(root, f"{name} ash")
    soot.blot((0.0, 0.0), (21.4, 12.4), flat("262224"), seed, ragged=0.3)
    turn = math.radians(kind.across)
    for n, (x, y, long, wide) in enumerate(((13.0, -11.8, 4.6, 1.9), (-6.0, -12.2, 6.4, 1.6), (-16.0, 8.0, 3.6, 3.6))):
        at = (x * math.cos(turn) + n * 2.0, y)
        ash.blot(at, (long, wide), flat("8d867e"), seed + n, high=0.1, ragged=0.6)


def main():
    given = wrecks.options("burnt_out_cars.py", __doc__)
    views = {f"{ACROSS}_{name}": (kind.across, 48, 32, 10.0) for name, kind in KINDS.items()}
    views |= {f"{ALONG}_{name}": (kind.along, 30, 46, 19.0) for name, kind in KINDS.items()}
    studio = Studio(views, given.out, given.scale)
    reach = {}
    for n, (name, kind) in enumerate(KINDS.items()):
        burnt(kind, n + 1).place(studio.root, name, (0.0, 0.0), kind.skewed)
        ground(studio.root, kind, n + 3, name)
        reach[name] = wrecks.extent(studio.root, name)
    print(reach)
    studio.ready(given.blend)
    for name in KINDS:
        for view in (f"{ACROSS}_{name}", f"{ALONG}_{name}"):
            soot = studio.layer(view, (f"{name} soot",), outside=0.0, inside=0.0, solid=0.5)
            ash = studio.layer(view, (f"{name} ash",), outside=0.0, inside=0.0, solid=0.45)
            studio.save(view, [soot, ash, studio.layer(view, (name,), LINE, fold=LINE)])
    shadows = [{f"{word}_{name}": (f"{word}_{name}", (name,)) for name in KINDS} for word in (ACROSS, ALONG)]
    studio.press(shadows, {"reach": reach})


main()
