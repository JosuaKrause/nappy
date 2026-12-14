"""The father's figure: his own shapes and the marks on them, built after today's pictures of him.

`father.py` puts these in the place of the mother's in her scene. How a surface is made, laid for a stance
and painted is in her `figure.py`, which this imports: the tubes, the limbs, the cloth's marks, the shoes,
the hands, and how a coat's hem goes with the thighs. His are the body under the clothes, the overshirt open
over a pale shirt, the collar, the rolled sleeves with his bare forearms, the straight trousers, the face,
the ears and the hair.

Lengths are the game's pixels as they are seen: x ahead of him, y to his left, h up the picture. With the
line round him he is 45 of them high, as today's picture is.
"""

import math

import figure
import numpy as np
from figure import ROUND, Cloth, Dress, Mark, Surface, curve, limb, moved, ramp, toned, tube

FATHER = Dress(
    coat="3f5e80",
    coat_line="1f2a3a",
    trousers="64748c",
    trousers_line="2b313d",
    shoe="453f42",
    sole="94877f",
    skin="f3b688",
    skin_line="a9663f",
    hair="6d4331",
    hair_line="2d1d1b",
    lips="b0644c",
    hood=False,
)
SHIRT, SHIRT_LINE = "f0e4d2", "75695c"
COAT_LIGHT = "50698a"  # grayer than the cloth, as today's is
COAT_SHADE = 0.66  # the share of its color the overshirt keeps where it turns from the light: less than her coat

# ---------------------------------------------------------------- what replaces her measures ---

HEM = 18.0
HEAD = np.array((0.0, 0.0, 40.6))
# From the hip by the knee to the ankle: half widths ahead and aside, and the calf's set back. Straight-cut.
LEG = curve(
    [
        (0.0, 2.6, 2.4, 0.0),
        (0.5, 2.55, 2.3, 0.1),
        (0.85, 2.2, 2.0, 0.15),
        (1.0, 2.15, 1.95, 0.1),
        (1.35, 2.05, 1.85, -0.25),
        (1.65, 1.9, 1.75, -0.2),
        (1.84, 1.85, 1.75, 0.0),
    ]
)
SHOE = curve(
    [
        (-2.3, 0.9, 1.7),
        (-1.9, 1.35, 2.8),
        (-0.8, 1.5, 3.6),
        (0.6, 1.55, 3.5),
        (1.5, 1.65, 2.7),
        (2.8, 1.7, 2.1),
        (4.0, 1.5, 1.75),
        (4.7, 1.1, 1.3),
        (5.0, 0.5, 0.7),
    ]
)
# His left eye over the head's middle: ahead, to the side, up. `mother.py` holds his head by it on whole pixels.
EYE_AT = np.array((3.2, 1.6, 0.4))
# What `father.py` writes over the names of `figure.py` that her functions read. He has no turned-up cuff.
SHAPES = {"HEM": HEM, "HEAD": HEAD, "LEG": LEG, "SHOE": SHOE, "CUFF": 2.0, "EYE_AT": EYE_AT}

# ---------------------------------------------------------------- the overshirt and the shirt under it ---

# Height, then how far it reaches ahead, how far behind, and to each side: nearly straight from the hem to
# the chest, broad at the shoulders.
BODY = curve(
    [
        (HEM, 4.3, -4.5, 5.3),
        (21.0, 4.1, -4.2, 5.0),
        (24.0, 3.9, -4.0, 4.9),
        (27.0, 4.1, -4.0, 5.1),
        (29.4, 4.0, -3.95, 5.4),
        (31.2, 3.4, -3.5, 4.9),
        (32.5, 2.5, -2.8, 3.7),
        (33.4, 1.4, -2.4, 2.4),
    ]
)
BODY_TOP = 33.4
FINE = 2 * figure.COLUMNS  # columns round the overshirt, so that its two front edges are clean
OPEN = curve([(0.0, 1.95), (21.0, 1.75), (27.0, 1.7), (30.5, 1.95), (32.0, 2.3), (34.0, 2.6)])  # half the gap in front, by height


def body_grid():
    heights = np.linspace(HEM, BODY_TOP, 64)
    ahead, behind, wide = BODY(heights).T
    turns = np.arange(FINE) * math.tau / FINE
    cos, sin = [np.sign(v) * np.abs(v) ** 0.84 for v in (np.cos(turns), np.sin(turns))]
    grid = np.empty((len(heights), FINE, 3))
    grid[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    grid[..., 1] = wide[:, None] * sin
    grid[..., 2] = heights[:, None]
    return grid


def hanging(rest):
    """The overshirt on him: its upper half goes with the chest and its hem with the thighs, as her coat's does.

    Her coat is wide enough to clear her thighs at the sides. This hangs close, so a thigh moves only the
    cloth that lies before or behind it, and less the nearer that is to the side seam.
    """
    up = ramp(rest[..., 2], 20.5, 28.0)[..., None]
    loose = ramp(-rest[..., 2], -23.0, -HEM)
    ahead, left = rest[..., 0] / 4.4, ramp(rest[..., 1], -3.0, 3.0)
    faces = {1.0: ramp(ahead, 0.0, 0.6), -1.0: ramp(-ahead, 0.0, 0.6)}

    def laid(stance):
        made = moved(rest, stance["chest"]) * up + moved(rest, stance["pelvis"]) * (1.0 - up)
        thighs = {name: (stance[name]["hip"], stance[name]["knee"]) for name in "LR"}
        pushes = [(knee[0] - hip[0]) / max(hip[2] - knee[2], 3.0) * (hip[2] - HEM) for hip, knee in thighs.values()]
        push = left * pushes[0] + (1.0 - left) * pushes[1]
        made[..., 0] += push * loose * (0.22 + 0.45 * np.where(push > 0.0, faces[1.0], faces[-1.0]))
        for hip, knee in thighs.values():
            down = np.clip((hip[2] - made[..., 2]) / max(hip[2] - knee[2], 3.0), 0.0, 1.0)
            middle = hip + (knee - hip) * down[..., None]
            wide = 1.0 - np.clip((made[..., 1] - middle[..., 1]) / 3.2, -1.0, 1.0) ** 2
            for way, face in faces.items():
                out = way * (middle[..., 0] - made[..., 0]) + 3.2 * np.sqrt(wide)
                made[..., 0] += way * np.maximum(out, 0.0) * face * ramp(wide, 0.0, 0.5) * ramp(down, 0.0, 0.15)
        return made

    return laid


def overshirt_laid():
    """Open in front: between its two edges it lies behind the shirt."""
    rest = body_grid()
    hangs = hanging(rest)
    half = OPEN(rest[..., 2].ravel())[:, 0].reshape(rest.shape[:2])
    gap = ramp(half - np.abs(rest[..., 1]), -0.12, 0.12) * (rest[..., 0] > 0.5)

    def laid(stance):
        made = hangs(stance)
        made[..., 0] -= 1.3 * gap
        return made

    return laid


def shirt_laid():
    """The shirt, and below it the front of the trousers: both show only in the gap of the overshirt."""
    rest = body_grid()
    hangs = hanging(rest)
    within = np.where(rest[..., 0] > 0.0, -0.45, 0.9)

    def laid(stance):
        # It is tucked in and goes with no thigh: one that comes forward shows before it.
        straight = {name: {"hip": stance[name]["hip"], "knee": stance[name]["hip"] - (0.0, 0.0, 10.0)} for name in "LR"}
        made = hangs({**stance, **straight})
        made[..., 0] += within
        made[..., 1] *= 0.86
        return made

    return laid


def share(height):
    return (height - HEM) / (BODY_TOP - HEM)


def overshirt_look(dress):
    dark, deep, pale = [toned(dress.coat, share) for share in (0.74, 0.5, 1.14)]
    look = Cloth(dress.coat, 32.0, BODY_TOP - HEM)
    look.band(dark, -1.0, share(HEM + 0.7))
    # Behind: the yoke's seam across the shoulders and the pleat that falls from its middle.
    look.stroke(pale, 0.5, (140, share(30.6)), (180, share(30.9)), (220, share(30.6)), pointed=False)
    look.stroke(deep, 0.5, (128, share(30.0)), (180, share(30.3)), (232, share(30.0)), pointed=False)
    look.stroke(deep, 0.42, (180, share(HEM)), (180, share(30.2)), pointed=False)
    for at, aslant in ((150, 6), (210, -6)):
        look.stroke(COAT_LIGHT, 1.5, (at, share(28.4)), (at + aslant, share(24.5)))
        look.stroke(dark, 1.2, (at + aslant, share(19.0)), (at, share(24.0)))
    # In front: the edges' stitching and a flap pocket on each side of the chest.
    for side in (-1.0, 1.0):
        front = 0.0 if side > 0.0 else 360.0
        look.stroke(deep, 0.5, (front + side * 33, share(28.2)), (front + side * 42, share(27.3)), (front + side * 51, share(28.0)), pointed=False)
        look.stroke(dark, 0.4, (front + side * 33, share(28.8)), (front + side * 51, share(28.6)), pointed=False)
        # At the side a broad fold and the light beside it, wide enough to be there at the game's size.
        look.stroke(dark, 1.5, (front + side * 70, share(19.0)), (front + side * 62, share(25.0)))
        look.stroke(COAT_LIGHT, 1.6, (front + side * 96, share(18.8)), (front + side * 92, share(23.5)))
        look.stroke(dark, 1.4, (front + side * 122, share(18.6)), (front + side * 116, share(24.0)))
    return look


def shirt_look(dress):
    look = Cloth(SHIRT, 30.0, BODY_TOP - HEM)
    shade = toned(SHIRT, 0.86)
    look.stroke(shade, 0.5, (6, share(21.6)), (3, share(25.5)))
    look.stroke(shade, 0.5, (354, share(24.0)), (358, share(28.5)))
    look.band(shade, share(32.0), share(32.5))
    look.band(toned(dress.trousers, 0.82), -1.0, share(19.9))
    look.band(dress.trousers_line, share(19.6), share(20.1))
    return look


def collar_laid():
    """The collar, turned down: high behind his neck, its two points lying on the chest."""
    turns = np.linspace(-152.0, 152.0, 90)  # 0 is behind him
    shape = curve(
        # Degrees from behind: how far out, height of the middle, half its thickness, half its height.
        [(0, 2.8, 34.6, 0.55, 1.5), (50, 2.9, 34.0, 0.55, 1.5), (95, 2.95, 32.9, 0.55, 1.25), (125, 3.35, 31.7, 0.5, 1.35), (143, 3.75, 30.9, 0.42, 1.35), (152, 3.85, 30.8, 0.3, 0.9)]
    )
    out, height, thick, high = shape(np.abs(turns)).T
    angle = np.radians(turns)
    away = np.stack([-np.cos(angle), np.sin(angle) * 1.02, np.zeros_like(angle)], axis=1)
    middles = away * out[:, None] + np.array((-0.2, 0.0, 0.0))
    middles[:, 2] = height
    down = np.array((0.0, 0.0, 1.0)) - away * 0.42  # it spreads outward as it falls
    rest = middles[:, None, :] + np.cos(ROUND)[None, :, None] * away[:, None, :] * thick[:, None, None]
    rest = rest + np.sin(ROUND)[None, :, None] * down[:, None, :] * high[:, None, None]
    return lambda stance: moved(rest, stance["chest"])


# ---------------------------------------------------------------- the arms ---

# Places along the arm: shoulder root, shoulder, elbow, hand. The sleeve is rolled to just under the elbow.
ROLL, ROLLED = 2.1, 2.36
SLEEVE = curve([(0.0, 1.2, 1.2), (0.6, 1.95, 1.85), (1.0, 2.25, 2.0), (1.5, 2.2, 1.95), (1.9, 2.05, 1.85), (ROLL - 0.03, 1.9, 1.75), (ROLL + 0.02, 2.15, 2.0), (ROLLED - 0.03, 2.05, 1.95), (ROLLED, 1.8, 1.7)])
FOREARM = curve([(2.1, 1.35, 1.3), (2.4, 1.25, 1.15), (2.7, 0.95, 0.9), (2.9, 0.9, 0.9)])


def arm_laid(name, low, high, shape):
    places = np.linspace(low, high, 64)
    ahead, aside = shape(places).T
    side = -1.0 if name == "R" else 1.0

    def laid(stance):
        arm = stance[name]
        return tube(limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.34, places), ahead, aside, (0.0, 1.0, 0.25 * side))

    return laid


def sleeve_look(dress, name, far):
    base = toned(dress.coat, figure.FAR_SLEEVE if far else 1.0)
    dark, deep, pale = [toned(base, share) for share in (0.74, 0.5, 1.14)]
    light = toned(COAT_LIGHT, figure.FAR_SLEEVE if far else 1.0)
    outer, turned = (270, 1) if name == "R" else (90, -1)
    look = Cloth(base, 12.0, 18.0)
    look.band(pale, ROLL / ROLLED, 2.0)
    look.band(deep, (ROLL - 0.035) / ROLLED, (ROLL + 0.01) / ROLLED)
    for place, slant in ((1.74, 34), (1.9, 44)):
        look.stroke(dark, 1.0, (outer + turned * 62, place / ROLLED), (outer + turned * (62 - slant * 1.6), (place - 0.08) / ROLLED))
    look.stroke(dark, 1.1, (outer - turned * 50, 1.34 / ROLLED), (outer + turned * 4, 1.2 / ROLLED))
    look.stroke(light, 1.7, (outer - turned * 6, 1.02 / ROLLED), (outer + turned * 10, 1.5 / ROLLED))
    return look


# ---------------------------------------------------------------- the trousers ---


def leg_look(dress, name, far):
    base = toned(dress.trousers, figure.FAR_LEG if far else 1.0)
    worn, dark, seam = toned(base, 1.13), toned(base, 0.8), toned(base, 0.62)
    outer, turned = (270, 1) if name == "R" else (90, -1)
    look = Cloth(base, 13.0, 19.0)

    def along(place):
        return (place - figure.LEG_TOP) / (1.86 - figure.LEG_TOP)

    look.stroke(worn, 1.9, (turned * -12, along(0.55)), (turned * -14, along(0.85)), (turned * -8, along(1.15)))
    look.stroke(worn, 1.1, (turned * -20, along(1.25)), (turned * -14, along(1.6)))
    look.stroke(worn, 1.5, (180 + turned * 14, along(0.55)), (180 + turned * 8, along(0.9)))
    look.band(dark, -1.0, along(0.6))  # the overshirt's shadow
    look.stroke(seam, 0.4, (outer, along(0.4)), (outer, along(1.86)), pointed=False)
    # Folds at the knee, and where the cloth rests on the shoe.
    for at, place, long in ((180, 0.97, 50), (184, 1.08, 38), (352, 1.03, 40), (20, 1.66, 50), (330, 1.72, 40), (190, 1.7, 44)):
        look.stroke(dark, 0.55, (at - long, along(place + 0.04)), (at, along(place)), (at + long, along(place + 0.05)))
    look.band(seam, along(1.82), 2.0)
    return look


# ---------------------------------------------------------------- the head ---

FACE = curve(
    # Height over the middle: how far ahead, behind, aside. A broad chin and a square jaw.
    [(-4.4, 1.9, 0.4, 1.1), (-4.1, 3.0, 0.0, 2.0), (-3.0, 3.5, -0.9, 2.8), (-1.3, 3.6, -2.3, 3.15), (0.7, 3.65, -3.2, 3.35), (2.3, 3.2, -3.2, 3.15), (3.2, 2.5, -2.4, 2.5), (3.75, 1.5, -1.4, 1.6), (4.0, 0.4, -0.4, 0.4)]
)
FACE_LOW, FACE_HIGH = -4.4, 4.0


def neck_laid():
    places = np.linspace(0.0, 1.0, 10)
    line = np.stack([-0.3 + 0.6 * places, np.zeros(10), 31.0 + 5.4 * places], axis=1)
    rest = tube(line, np.full(10, 2.0), np.full(10, 1.95))
    return lambda stance: moved(rest, stance["chest"])


def face_laid():
    heights = np.linspace(FACE_LOW, FACE_HIGH, 64)
    ahead, behind, wide = FACE(heights).T
    cos, sin = [np.sign(v) * np.abs(v) ** 0.92 for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.empty((len(heights), len(ROUND), 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    rest[..., 1] = wide[:, None] * sin
    rest[..., 2] = heights[:, None]
    # A straight nose longer than hers, the brow over it, the lips and the chin.
    middle = np.exp(-((rest[..., 1] / 0.75) ** 2)) * (np.cos(ROUND) > 0.0)
    nose = 2.35 * np.exp(-(((heights + 0.6) / 0.75) ** 2)) + 0.95 * np.exp(-(((heights - 0.45) / 0.75) ** 2))
    rest[..., 0] += middle * (nose + 0.22 * np.exp(-(((heights + 2.2) / 0.4) ** 2)))[:, None]
    broad = np.exp(-((rest[..., 1] / 2.0) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += broad * (0.1 * np.exp(-(((heights - 1.5) / 0.5) ** 2)) + 0.3 * np.exp(-(((heights + 3.7) / 0.5) ** 2)))[:, None]
    return lambda stance: moved(rest + HEAD, stance["head"])


def face_look(dress):
    look = Cloth(dress.skin, 21.0, FACE_HIGH - FACE_LOW, fine=20)

    def up(height):
        return (height - FACE_LOW) / (FACE_HIGH - FACE_LOW)

    for side in (-1.0, 1.0):
        # The sideburn, down before the ear.
        look.stroke(toned(dress.hair, 0.8), 1.2, (side * 78.0, 1.0), (side * 79.0, up(0.2)), (side * 77.0, up(-0.75)))
        # Light on the cheekbone and the forehead, and the jaw's shade from under the ear to the chin.
        look.oval("fbcb9c", (side * 38.0, up(-0.7)), (1.1, 0.7))
        look.stroke("d99a6a", 1.4, (side * 84.0, up(-1.3)), (side * 62.0, up(-2.8)), (side * 34.0, up(-3.8)), pointed=False)
    look.oval("fbcb9c", (0.0, up(2.0)), (2.2, 0.7))
    return look


def marks(dress):
    """The features of his face, each on whole pixels of the game's picture: see `figure.Mark`."""
    made = []
    for name, side in (("R", -1.0), ("L", 1.0)):
        eye = {"at": tuple(EYE_AT * (1.0, side, 1.0)), "way": (0.8, 0.6 * side, 0.4), "least": 0.0}
        made.append(Mark(f"eye.{name}", figure.EYE, below=0.0, **eye))
        made.append(Mark(f"brow.{name}", "8a5a42", below=-0.95, fills=(1.6, 0.75), hangs=0.15, **eye))
    nose = Mark("nose", "d89565", (3.6, -0.4, -0.6), below=1.0)
    mouth = Mark("mouth", "96553f", (3.4, 0.0, -2.2), below=1.9, wide=2, way=(0.8, 0.0, 0.6), least=0.8, fills=(0.9, 0.55))
    return [*made, nose, mouth]


def ear_laid(side):
    """An ear that lies flat against the head, so that from behind only hair shows."""
    rows = np.linspace(0.0, math.pi, 22)
    line = np.stack([-0.1 - 0.3 * np.cos(rows), np.full(22, side * 3.0), 0.0 - 1.3 * np.cos(rows)], axis=1)
    size = np.sin(rows) ** 0.7
    rest = tube(line, 0.85 * size + 0.01, 0.42 * size + 0.01)
    return lambda stance: moved(rest + HEAD, stance["head"])


def ear_look(dress):
    look = Cloth(dress.skin, 5.0, 2.7)
    for at in (90, 270):
        look.stroke("cc8656", 0.4, (at - 12, 0.35), (at + 10, 0.62))
    return look


HAIR = curve(
    # Share of the way down from the crown: height over the head's middle, how far ahead, behind, aside.
    [
        (0.0, 4.0, 0.05, -0.05, 0.05),
        (0.08, 3.95, 1.8, -1.7, 1.6),
        (0.18, 3.5, 3.0, -2.9, 2.7),
        (0.31, 2.7, 3.55, -4.0, 3.45),
        (0.48, 1.1, 3.65, -4.25, 3.8),
        (0.66, -0.6, 3.75, -3.8, 3.85),
        (0.82, -1.9, 3.4, -3.3, 3.6),
        (1.0, -4.2, 2.4, -2.2, 2.8),
    ]
)
# Where his skin is free of hair, in degrees to the right and to the left of straight ahead, by the height
# over the head's middle: the forehead, the temples, the sideburns before the ears, and the nape.
FREE = curve(
    [
        (-6.0, 200.0, 200.0),
        (-3.85, 196.0, 196.0),
        (-3.45, 130.0, 130.0),
        (-2.4, 116.0, 116.0),
        (-1.5, 106.0, 106.0),
        (0.7, 102.0, 102.0),
        (1.1, 76.0, 75.0),
        (2.2, 72.0, 67.0),
        (2.8, 66.0, 58.0),
        (3.3, 62.0, 46.0),
        (3.65, 58.0, 30.0),
        (3.9, 50.0, 8.0),
        (4.1, 30.0, -20.0),
        (6.0, -20.0, -20.0),
    ]
)


def hair_laid():
    rows = np.linspace(0.0, 1.0, 120)
    turns = (np.arange(FINE) * math.tau / FINE + math.pi) % math.tau - math.pi
    height, ahead, behind, wide = HAIR(rows).T
    cos, sin = np.cos(turns), np.sin(turns)
    # Short locks combed from his right over to his left.
    swell = np.sin(7.0 * turns[None, :] + 4.0 * rows[:, None]) + 0.6 * np.sin(12.0 * turns[None, :] - 3.0 * rows[:, None] + 1.0)
    waves = 1.0 + 0.028 * swell * ramp(rows, 0.04, 0.2)[:, None] * ramp(-rows, -0.75, -0.4)[:, None]
    rest = np.empty((len(rows), len(turns), 3))
    rest[..., 0] = (((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos) * waves
    rest[..., 1] = wide[:, None] * sin * waves
    rest[..., 2] = height[:, None]
    right, left = [v.reshape(rest.shape[:2]) for v in FREE(rest[..., 2].ravel()).T]
    degrees = np.degrees(turns)[None, :]
    within = np.minimum(degrees + right, left - degrees) * 3.7 * math.pi / 180.0
    sunk = 1.0 - 0.45 * ramp(within, -0.2, 0.2)
    rest[..., :2] *= sunk[..., None]
    # In front it stands up from the forehead and leans forward and to his left.
    top = ramp(rest[..., 2], 2.3, 3.7)
    front = np.exp(-(((rest[..., 0] - 2.7) / 1.9) ** 2)) * np.exp(-(((rest[..., 1] - 0.5) / 2.4) ** 2)) * top
    rest[..., 2] += 0.2 * front
    rest[..., 2] -= 0.05 * np.clip(-rest[..., 0], 0.0, 3.0) * ramp(rest[..., 2], 1.5, 3.0)  # and lies flat behind the crown
    rest[..., 0] += 0.1 * front
    return lambda stance: moved(rest + HEAD, stance["head"])


# Locks that stand off the rest: where each leaves the hair, where its tip is, and half its thickness.
LOCKS = (
    ((-1.1, -1.8, 3.4), (1.9, -1.5, 3.85), 0.75),
    ((-1.0, -0.6, 3.5), (2.3, -0.1, 3.95), 0.8),
    ((-1.0, 0.6, 3.5), (2.6, 1.4, 3.75), 0.8),
    ((-0.8, 1.2, 3.4), (2.3, 2.6, 3.3), 0.75),
)


def lock_laid(root, tip, thick):
    t = np.linspace(0.0, 1.0, 14)[:, None]
    root, tip = np.array(root), np.array(tip)
    line = root + (tip - root) * t + np.array((0.0, 0.0, 0.5)) * np.sin(math.pi * t) * (1.0 - 0.3 * t) * 0.4
    half = thick * np.sqrt(1.0 - t[:, 0] ** 2 * 0.985)
    rest = tube(line, half * 0.75, half)
    return lambda stance: moved(rest + HEAD, stance["head"])


def hair_look(dress):
    dark, light = toned(dress.hair, 0.6), toned(dress.hair, 1.3)
    look = Cloth(dress.hair, 25.0, 11.0)

    # Shorter and so darker at the sides and the nape.
    def low(degrees):
        return 0.38 + 0.02 * np.sin(np.radians(degrees) * 7.0)

    look.band(dark, low, 2.0)
    for start, middle, end in ((70, 88, 98), (105, 120, 128), (140, 152, 158), (176, 184, 186), (212, 214, 212), (246, 244, 240), (284, 276, 270)):
        look.stroke(dark, 0.5, (start, 0.14), (middle, 0.36), (end, 0.6))
    for start, middle in ((8, 12), (35, 48), (330, 320), (88, 102), (124, 134), (160, 168), (230, 232), (264, 260)):
        look.stroke(light, 1.0, (start, 0.1), (middle, 0.34))
    return look


def lock_look(dress):
    look = Cloth(dress.hair, 4.0, 4.0)
    look.stroke(toned(dress.hair, 1.3), 0.9, (70, 0.2), (60, 0.85))
    for at in (180, 0):
        look.stroke(toned(dress.hair, 0.64), 0.55, (at, 0.1), (at, 0.95))
    return look


# ---------------------------------------------------------------- all of him ---


def surfaces(dress, far="L"):
    """Every part of him. `far` is the side whose arm and leg are away from the camera."""
    shade, skin = figure.SHADE, dress.skin_line
    made = [
        Surface("coat", "coat", dress.coat_line, COAT_SHADE, overshirt_look(dress), overshirt_laid(), turns_at=-0.05),
        Surface("shirt", "shirt", SHIRT_LINE, 0.88, shirt_look(dress), shirt_laid(), turns_at=-0.1),
        Surface("collar", "collar", dress.coat_line, COAT_SHADE, Cloth(toned(dress.coat, 1.08), 5.0, 14.0), collar_laid(), turns_at=-0.1),
        Surface("neck", "neck", skin, 1.0, Cloth(toned(dress.skin, 0.76), 6.0, 6.0), neck_laid()),
        Surface("face", "face", figure.FACE_LINE, shade["skin"], face_look(dress), face_laid(), turns_at=-0.25),
        Surface("hair", "hair", dress.hair_line, shade["hair"], hair_look(dress), hair_laid(), turns_at=0.05),
    ]
    made += figure.marked(marks(dress), figure.FACE_LINE)
    for n, lock in enumerate(LOCKS):
        made.append(Surface(f"lock.{n}", "hair", dress.hair_line, shade["hair"], lock_look(dress), lock_laid(*lock), turns_at=0.0))
    for name, side in (("R", -1.0), ("L", 1.0)):
        away = name == far
        bare = Cloth(toned(dress.skin, 0.95 if away else 1.0), 6.0, 6.0)
        made += [
            Surface(f"ear.{name}", f"ear.{name}", skin, shade["skin"], ear_look(dress), ear_laid(side), turns_at=-0.3),
            Surface(f"sleeve.{name}", f"arm.{name}", dress.coat_line, COAT_SHADE, sleeve_look(dress, name, away), arm_laid(name, 0.0, ROLLED, SLEEVE)),
            Surface(f"forearm.{name}", f"hand.{name}", skin, 0.9, bare, arm_laid(name, 2.1, 2.9, FOREARM), turns_at=-0.1),
            Surface(f"hand.{name}", f"hand.{name}", skin, 0.9, bare, figure.hand_laid(name), turns_at=-0.2),
            Surface(f"leg.{name}", f"leg.{name}", dress.trousers_line, shade["trousers"], leg_look(dress, name, away), figure.leg_laid(name), turns_at=0.0),
            Surface(f"shoe.{name}", f"shoe.{name}", dress.trousers_line, shade["shoe"], figure.shoe_look(dress, away), figure.shoe_laid(name), turns_at=-0.1),
        ]
    return made
