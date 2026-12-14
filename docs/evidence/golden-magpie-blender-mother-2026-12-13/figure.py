"""The mother's figure: every surface of her as a function of how she stands, built after today's picture.

`mother.py` imports this and runs inside Blender. A surface is a grid of points: rows along the part and
columns round it. For every frame the grid is laid again over the joints that `mother.py` works out, so a
knee or an elbow is one bent tube and no skin is stretched, and a mark painted on a grid keeps its place
on the cloth from frame to frame.

Lengths here are the game's pixels as they are seen: x ahead of her, y to her left, h up the picture.
`mother.py` lays these points into the scene at the size that makes her picture as high as today's.
"""

import math
from dataclasses import dataclass, field

import numpy as np


@dataclass(frozen=True)
class Dress:
    """What one parent wears: the colors are the ones of today's pictures."""

    coat: str
    coat_line: str
    trousers: str
    trousers_line: str
    shoe: str
    sole: str
    skin: str
    skin_line: str
    hair: str
    hair_line: str
    lips: str
    hood: bool


MOTHER = Dress(
    coat="b34d3e",
    coat_line="5f2d2a",
    trousers="415675",
    trousers_line="222838",
    shoe="3a363d",
    sole="6a6469",
    skin="f0ae7c",
    skin_line="b87048",
    hair="5e392e",
    hair_line="2a1d1f",
    lips="c0694f",
    hood=True,
)
EYE = "2a2125"
FACE_LINE = "d0956a"  # lighter than the line round her hands: a darker one swallows the nose at the game's size
# The share of its color a surface keeps where it turns from the light.
SHADE = {"coat": 0.8, "hair": 0.66, "skin": 0.94, "trousers": 0.8, "shoe": 0.8}
# The far leg and the far sleeve: the left ones, but the right ones where she walks to the west.
FAR_LEG, FAR_SLEEVE = 0.78, 0.86
LIGHT = np.array((-0.25, -0.55, 0.8)) / np.linalg.norm((-0.25, -0.55, 0.8))

# ---------------------------------------------------------------- small tools ---


def ramp(value, low, high):
    """0 below `low`, 1 above `high`, and a soft way between them."""
    t = np.clip((np.asarray(value, dtype=float) - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def curve(keys):
    """A smooth line through (place, value, value, ...) rows that never overshoots a row."""
    rows = np.array(sorted(keys), dtype=float)
    xs, ys = rows[:, 0], rows[:, 1:]
    gaps = np.diff(xs)[:, None]
    slopes = np.diff(ys, axis=0) / gaps
    tangents = np.zeros_like(ys)
    tangents[0], tangents[-1] = slopes[0], slopes[-1]
    before, after = slopes[:-1], slopes[1:]
    same = before * after > 0.0
    tangents[1:-1][same] = (2.0 * before * after)[same] / (before + after)[same]

    def at(x):
        x = np.clip(np.atleast_1d(np.asarray(x, dtype=float)), xs[0], xs[-1])
        n = np.clip(np.searchsorted(xs, x, side="right") - 1, 0, len(xs) - 2)
        gap = gaps[n]
        t = ((x - xs[n])[:, None]) / gap
        a, b = ys[n], ys[n + 1]
        ta, tb = tangents[n] * gap, tangents[n + 1] * gap
        return (2 * t**3 - 3 * t**2 + 1) * a + (t**3 - 2 * t**2 + t) * ta + (3 * t**2 - 2 * t**3) * b + (t**3 - t**2) * tb

    return at


def channels(code):
    return np.array([int(code[i : i + 2], 16) for i in (0, 2, 4)], dtype=float)


def toned(code, share):
    return "".join(f"{min(255, round(int(code[i : i + 2], 16) * share)):02x}" for i in (0, 2, 4))


def unit(vectors):
    return vectors / np.maximum(np.linalg.norm(vectors, axis=-1, keepdims=True), 1e-9)


class Cloth:
    """The flat marks of one surface: an image over its grid, one row of it along, one column round.

    Places are (degrees round, share along). Widths are the game's pixels, for a surface `round_` pixels
    round and `along` long.
    """

    def __init__(self, base, round_, along, fine=14):
        self.size = (max(8, round(along * fine)), max(8, round(round_ * fine)))
        self.round, self.along, self.fine = round_, along, fine
        self.pixels = np.tile(channels(base), (*self.size, 1))
        down, across = np.indices(self.size)
        self.x, self.y = (across + 0.5) / fine, (down + 0.5) / fine

    def at(self, place):
        return np.array((place[0] / 360.0 * self.round, place[1] * self.along))

    def lay(self, code, cover):
        self.pixels += (channels(code) - self.pixels) * np.clip(cover, 0.0, 1.0)[..., None]
        return self

    def stroke(self, code, width, *places, pointed=True):
        """A line through the places, thin at its ends if `pointed`."""
        points = [self.at(p) for p in places]
        lengths = [np.linalg.norm(b - a) for a, b in zip(points, points[1:], strict=False)]
        whole, gone = sum(lengths), 0.0
        cover = np.zeros(self.size)
        for (a, b), length in zip(zip(points, points[1:], strict=False), lengths, strict=True):
            way = (b - a) / max(length, 1e-9)
            for wrap in (-self.round, 0.0, self.round):
                dx, dy = self.x + wrap - a[0], self.y - a[1]
                t = np.clip(dx * way[0] + dy * way[1], 0.0, length)
                far = np.hypot(dx - t * way[0], dy - t * way[1])
                half = width / 2.0
                if pointed:
                    share = (gone + t) / whole
                    half = half * np.sqrt(np.clip(4.0 * share * (1.0 - share), 0.06, 1.0))
                cover = np.maximum(cover, (half - far) * self.fine + 0.5)
            gone += length
        return self.lay(code, cover)

    def oval(self, code, place, half):
        at = self.at(place)
        cover = np.zeros(self.size)
        for wrap in (-self.round, 0.0, self.round):
            far = np.hypot((self.x + wrap - at[0]) / half[0], (self.y - at[1]) / half[1])
            cover = np.maximum(cover, (1.0 - far) * min(half) * self.fine + 0.5)
        return self.lay(code, cover)

    def band(self, code, low, high):
        """All round, between two shares of the length; each may be a function of the degrees round."""
        degrees = self.x / self.round * 360.0
        low, high = [(v(degrees) if callable(v) else v) * self.along for v in (low, high)]
        return self.lay(code, np.minimum(self.y - low, high - self.y) * self.fine + 0.5)


@dataclass
class Surface:
    """One part: its name, the group its line runs round, its look, and where its grid is for a stance."""

    name: str
    group: str
    line: str
    shade: float
    look: Cloth
    laid: object  # stance -> points, (rows, columns, 3)
    turns_at: float = 0.1
    closed: bool = field(default=True)  # the first and the last row are filled in


COLUMNS = 72
ROUND = np.arange(COLUMNS) * math.tau / COLUMNS


def tube(middles, ahead, aside, left=(0.0, 1.0, 0.0)):
    """Rings round a bent line: `ahead` and `aside` are each ring's two half widths.

    A ring's first column is the one ahead of her and its second quarter is at her left.
    """
    middles = np.asarray(middles, dtype=float)
    along = unit(np.gradient(middles, axis=0))
    left = np.broadcast_to(np.asarray(left, dtype=float), along.shape)
    across = unit(left - along * np.sum(left * along, axis=1, keepdims=True))
    front = np.cross(along, across)
    ring = np.cos(ROUND)[None, :, None] * front[:, None, :] * np.asarray(ahead)[:, None, None]
    ring = ring + np.sin(ROUND)[None, :, None] * across[:, None, :] * np.asarray(aside)[:, None, None]
    return middles[:, None, :] + ring


def limb(points, rounded, places):
    """A line through joints, its corners rounded over `rounded` of each side. Place 1.5 is halfway from the second joint on."""
    points = [np.asarray(p, dtype=float) for p in points]
    made = []
    for place in places:
        joint = round(place)
        off = place - joint
        if 0 < joint < len(points) - 1 and abs(off) < rounded:
            before = points[joint] + (points[joint - 1] - points[joint]) * rounded
            after = points[joint] + (points[joint + 1] - points[joint]) * rounded
            t = (off + rounded) / (2.0 * rounded)
            made.append((1 - t) ** 2 * before + 2 * t * (1 - t) * points[joint] + t * t * after)
        else:
            n = min(int(place), len(points) - 2)
            made.append(points[n] + (points[n + 1] - points[n]) * (place - n))
    return np.array(made)


def moved(points, matrix):
    """Points through a 4 by 4 move."""
    matrix = np.array(matrix)
    return points @ matrix[:3, :3].T + matrix[:3, 3]


# ---------------------------------------------------------------- the coat ---

# Height, then how far the coat reaches ahead, how far behind, and to each side: open and wide at the
# hem, narrow at the waist, the shoulders sloping to the neck.
HEM = 15.6
COAT = curve(
    [
        (HEM, 4.9, -5.1, 6.2),
        (18.5, 4.6, -4.7, 5.7),
        (21.5, 4.0, -4.0, 4.9),
        (24.2, 3.5, -3.4, 4.2),
        (27.0, 3.7, -3.5, 4.4),
        (30.0, 3.7, -3.9, 4.8),
        (32.2, 3.1, -3.8, 4.5),
        (33.6, 2.2, -3.0, 3.2),
        (34.6, 0.9, -2.2, 1.9),
    ]
)
COAT_TOP = 34.6


def coat_grid():
    heights = np.linspace(HEM, COAT_TOP, 64)
    ahead, behind, wide = COAT(heights).T
    cos, sin = np.cos(ROUND), np.sin(ROUND)
    # A little squarer than an ellipse.
    cos, sin = [np.sign(v) * np.abs(v) ** 0.9 for v in (cos, sin)]
    middle, deep = (ahead + behind) / 2.0, (ahead - behind) / 2.0
    # The skirt falls in soft folds that are gone at the waist.
    fold = 1.0 + 0.045 * np.cos(7.0 * ROUND + 0.6)[None, :] * (1.0 - ramp(heights, HEM, 23.0))[:, None]
    grid = np.empty((len(heights), COLUMNS, 3))
    grid[..., 0] = middle[:, None] + deep[:, None] * cos * fold
    grid[..., 1] = wide[:, None] * sin * fold
    grid[..., 2] = heights[:, None]
    return grid


def coat_laid(rest):
    heights = rest[..., 2]
    up = ramp(heights, 20.5, 28.0)[..., None]
    loose = ramp(-heights, -22.0, -HEM)
    ahead = rest[..., 0] / 5.0
    left = ramp(rest[..., 1], -3.0, 3.0)

    def laid(stance):
        made = moved(rest, stance["chest"]) * up + moved(rest, stance["pelvis"]) * (1.0 - up)
        pushes = []
        for name in "LR":
            hip, knee = stance[name]["hip"], stance[name]["knee"]
            pushes.append((knee[0] - hip[0]) / max(hip[2] - knee[2], 3.0) * (hip[2] - HEM))
        push = left * pushes[0] + (1.0 - left) * pushes[1]
        # A thigh pushes the cloth it goes against and draws the rest along a little.
        against = np.where(push * ahead > 0.0, np.clip(np.abs(ahead), 0.0, 1.0), 0.0)
        made[..., 0] += push * loose * (0.22 + 0.5 * against)
        made[..., 2] += 0.12 * np.abs(push) * loose * against

        # No thigh comes through: the cloth lies outside each of them, before and behind.
        for name in "LR":
            hip, knee = stance[name]["hip"], stance[name]["knee"]
            down = np.clip((hip[2] - made[..., 2]) / max(hip[2] - knee[2], 3.0), 0.0, 1.0)
            middle = hip + (knee - hip) * down[..., None]
            wide = 1.0 - np.clip((made[..., 1] - middle[..., 1]) / 3.6, -1.0, 1.0) ** 2
            reach = 3.3 * np.sqrt(wide) * ramp(down, 0.0, 0.15)
            made[..., 0] = np.where(ahead > 0.1, np.maximum(made[..., 0], middle[..., 0] + reach), made[..., 0])
            made[..., 0] = np.where(ahead < -0.1, np.minimum(made[..., 0], middle[..., 0] - reach), made[..., 0])
        return made

    return laid


def coat_look(dress):
    dark, deep = toned(dress.coat, 0.76), toned(dress.coat, 0.56)
    look = Cloth(dress.coat, 32.0, COAT_TOP - HEM)

    def share(height):
        return (height - HEM) / (COAT_TOP - HEM)

    look.band(dark, -1.0, share(HEM + 0.9))
    # Folds where the coat is drawn in at the waist, short ones round it, and the center seam behind.
    for at, low, high, aslant in ((28, 18.6, 23.4, -5), (62, 17.6, 22.4, 8), (118, 18.0, 23.2, -8), (152, 18.8, 23.8, 5), (208, 18.8, 23.8, -5), (242, 18.0, 23.2, 8), (298, 17.6, 22.4, -8), (332, 18.6, 23.4, 5)):
        look.stroke(dark, 0.7, (at + aslant, share(low)), (at, share(high)))
    for at, low, high in ((150, 24.6, 26.6), (210, 24.6, 26.6), (40, 24.8, 27.0), (320, 24.8, 27.0)):
        look.stroke(dark, 0.6, (at, share(low)), (at + (8 if at > 180 else -8), share(high)))
    look.stroke(dark, 0.45, (180, share(HEM)), (180, share(31.0)), pointed=False)
    # The pockets: a slanted opening on each side in front.
    for at, turned in ((52, 1), (308, -1)):
        look.stroke(deep, 0.6, (at - 9 * turned, share(22.0)), (at + 12 * turned, share(20.6)), pointed=False)
    # The front's closing.
    look.stroke(deep, 0.7, (0, share(HEM)), (0, share(COAT_TOP)), pointed=False)
    return look


# How the sleeve runs: shoulder root, shoulder, elbow, hand.
SLEEVE = curve([(0.0, 1.2, 1.1), (0.6, 1.9, 1.7), (1.0, 2.05, 1.8), (1.5, 1.95, 1.7), (2.0, 1.75, 1.6), (2.5, 1.45, 1.45), (2.72, 1.3, 1.35), (2.76, 1.45, 1.5), (2.86, 1.4, 1.45)])


def sleeve_laid(name):
    places = np.linspace(0.0, 2.86, 64)
    ahead, aside = SLEEVE(places).T
    side = -1.0 if name == "R" else 1.0

    def laid(stance):
        arm = stance[name]
        return tube(limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.34, places), ahead, aside, (0.0, 1.0, 0.25 * side))

    return laid


def sleeve_look(dress, name, far):
    base = toned(dress.coat, FAR_SLEEVE if far else 1.0)
    dark, outer = toned(base, 0.76), 270 if name == "R" else 90
    look = Cloth(base, 11.0, 22.0)
    look.band(dark, 2.74 / 2.86, 2.0)
    turned = 1 if name == "R" else -1
    # The creases the bent elbow makes, on the outer side and within the bend.
    for place, slant in ((1.8, 34), (1.95, 46), (2.14, 30)):
        look.stroke(dark, 0.6, (outer + turned * 62, place / 2.86), (outer + turned * (62 - slant * 1.6), (place - 0.07) / 2.86))
    look.stroke(dark, 0.5, (outer - turned * 40, 1.35 / 2.86), (outer + turned * 8, 1.22 / 2.86))
    return look


def hand_laid(name):
    rows = np.linspace(0.0, math.pi, 24)

    def laid(stance):
        arm = stance[name]
        way = arm["grip"]  # the fist lies on the bar the same way however the elbow moves
        middles = arm["hand"] + np.outer(-np.cos(rows) * 1.95, way)
        return tube(middles, 1.15 * np.sin(rows) ** 0.8 + 0.01, 1.2 * np.sin(rows) ** 0.8 + 0.01)

    return laid


# ---------------------------------------------------------------- the hood and the collar ---


def hood_laid():
    """A soft hood lying on her shoulders: deep behind, narrowing over the shoulders to a collar open in front."""
    turns = np.linspace(-158.0, 158.0, 96)  # 0 is behind her
    shape = curve(
        # Degrees from behind: how far out, height of the middle, half its thickness, half its height.
        [
            (0, 3.5, 32.4, 1.9, 3.6),
            (35, 3.5, 32.9, 1.8, 3.1),
            (70, 3.0, 34.0, 1.3, 1.9),
            (105, 2.7, 33.6, 1.0, 1.4),
            (135, 2.9, 32.6, 0.85, 1.3),
            (158, 3.3, 31.0, 0.5, 0.9),
        ]
    )
    out, height, thick, high = shape(np.abs(turns)).T
    angle = np.radians(turns)
    away = np.stack([-np.cos(angle), np.sin(angle) * 1.02, np.zeros_like(angle)], axis=1)
    middles = away * out[:, None] + np.array((0.2, 0.0, 0.0))
    middles[:, 2] = height
    up = np.array((0.0, 0.0, 1.0))
    # It leans outward at its top and hangs against the back below.
    tilt = away * 0.18
    rest = middles[:, None, :] + np.cos(ROUND)[None, :, None] * away[:, None, :] * thick[:, None, None]
    rest = rest + np.sin(ROUND)[None, :, None] * (up + tilt)[:, None, :] * high[:, None, None]
    return lambda stance: moved(rest, stance["chest"])


def hood_look(dress):
    dark = toned(dress.coat, 0.76)
    look = Cloth(dress.coat, 12.0, 20.0)
    look.stroke(dark, 0.6, (20, 0.32), (48, 0.5), (20, 0.68))
    return look


# ---------------------------------------------------------------- the jeans ---

# From the hip (0) by the knee (1) to the ankle (2): half widths ahead and aside, and the calf's set back.
LEG = curve(
    [
        (0.0, 2.6, 2.3, 0.0),
        (0.5, 2.5, 2.15, 0.1),
        (0.85, 2.05, 1.85, 0.15),
        (1.0, 1.95, 1.75, 0.1),
        (1.35, 1.9, 1.7, -0.3),
        (1.65, 1.6, 1.5, -0.2),
        (1.84, 1.4, 1.35, 0.0),
    ]
)
CUFF = 1.7
LEG_TOP = 0.3


def leg_laid(name):
    # From well under the hem: the hip itself is wider than the coat's waist is.
    places = np.linspace(LEG_TOP, 1.86, 80)
    ahead, aside, back = LEG(places).T
    turned = np.where(places > CUFF, 0.28, 0.0)

    def laid(stance):
        leg = stance[name]
        line = limb([leg["hip"], leg["knee"], leg["ankle"]], 0.26, places)
        line[:, 0] += back
        return tube(line, ahead + turned, aside + turned)

    return laid


def leg_look(dress, name, far):
    base = toned(dress.trousers, FAR_LEG if far else 1.0)
    worn, pale = toned(base, 1.2), toned(base, 1.42)
    dark, seam = toned(base, 0.76), toned(base, 0.58)
    outer, turned = (270, 1) if name == "R" else (90, -1)
    look = Cloth(base, 12.0, 19.0)

    def along(place):
        return (place - LEG_TOP) / (1.86 - LEG_TOP)

    # Worn pale down the front of the thigh and over the knee, and a little on the shin and behind.
    look.stroke(worn, 1.9, (turned * -12, along(0.5)), (turned * -14, along(0.8)), (turned * -8, along(1.1)))
    look.stroke(worn, 1.0, (turned * -20, along(1.2)), (turned * -14, along(1.55)))
    look.stroke(worn, 1.5, (180 + turned * 14, along(0.55)), (180 + turned * 8, along(0.9)))
    # The coat's shadow under the hem.
    look.band(dark, -1.0, along(0.78))
    # The side seam, and the creases behind the knee and over the ankle.
    look.stroke(seam, 0.42, (outer, along(0.4)), (outer, along(CUFF)), pointed=False)
    for at, place, long in ((180, 0.97, 50), (184, 1.07, 38), (20, 1.56, 44), (340, 1.5, 32)):
        look.stroke(dark, 0.55, (at - long, along(place + 0.04)), (at, along(place)), (at + long, along(place + 0.05)))
    # The cuff, turned up: the cloth's pale inner side, with the edge it is turned over.
    look.band(pale, along(CUFF), 2.0)
    look.band(seam, along(CUFF - 0.03), along(CUFF + 0.015))
    return look


# ---------------------------------------------------------------- the shoes ---

# Along the sole from the ankle: half its width, and how high the shoe is there, heel to toe.
SHOE = curve(
    [
        (-2.3, 0.75, 1.6),
        (-1.9, 1.15, 2.7),
        (-0.8, 1.3, 3.5),
        (0.6, 1.35, 3.4),
        (1.5, 1.45, 2.6),
        (2.8, 1.5, 1.95),
        (4.0, 1.3, 1.6),
        (4.7, 0.95, 1.2),
        (5.0, 0.4, 0.6),
    ]
)


def shoe_laid(name):
    """A shoe, in the scene's own heights, since the foot rolls over the ground there."""
    along = np.linspace(-2.3, 5.0, 60)
    wide, high = SHOE(along).T
    cos, sin = np.cos(ROUND), np.sin(ROUND)
    rest = np.empty((len(along), COLUMNS, 3))
    rest[..., 0] = along[:, None]
    # Flat below, and above the sole drawn in toward the laces.
    above = np.clip(sin, 0.0, 1.0)
    rest[..., 1] = wide[:, None] * np.sign(cos) * np.abs(cos) ** 0.6 * (1.0 - 0.22 * above)
    rest[..., 2] = np.where(sin > 0.0, 0.5 + (high[:, None] - 0.5) * above**0.85, 0.5 * (1.0 - np.abs(sin) ** 0.35))
    bend = ramp(along, 2.1, 3.5)[:, None, None]

    def laid(stance):
        leg = stance[name]
        made = moved(rest, leg["foot"]) * (1.0 - bend) + moved(rest, leg["toes"]) * bend
        made[..., 2] *= stance["upright"]
        return made

    return laid


def shoe_look(dress, far):
    share = FAR_LEG if far else 1.0
    look = Cloth(toned(dress.shoe, share), 8.0, 9.0)
    sole = toned(dress.sole, share)
    for low, high in ((180.0, 360.0), (0.0, 13.0), (167.0, 180.0)):
        degrees = look.x / look.round * 360.0
        look.lay(sole, np.where((degrees >= low) & (degrees <= high), 1.0, 0.0))
    for place in (0.5, 0.6):
        look.stroke(toned(sole, 1.25), 0.4, (62, place), (118, place), pointed=False)
    return look


# ---------------------------------------------------------------- the head ---

HEAD = np.array((0.1, 0.0, 40.8))  # its middle, over a body that stands straight
NECK = 34.4


def neck_laid():
    places = np.linspace(0.0, 1.0, 10)
    line = np.stack([-0.3 + 0.6 * places, np.zeros(10), 32.0 + 5.4 * places], axis=1)
    rest = tube(line, np.full(10, 1.6), np.full(10, 1.55))
    return lambda stance: moved(rest, stance["chest"])


FACE = curve(
    # Height over the middle: how far ahead, behind, aside.
    [(-4.45, 1.2, 0.6, 0.5), (-4.1, 2.5, -0.6, 1.4), (-3.0, 3.5, -2.0, 2.7), (-1.4, 3.9, -3.0, 3.5), (0.6, 3.9, -3.4, 3.7), (2.4, 3.4, -3.3, 3.3), (3.8, 2.2, -2.2, 2.2), (4.4, 0.4, -0.4, 0.4)]
)
FACE_LOW, FACE_HIGH = -4.45, 4.4


# Her left eye, over the head's middle: ahead, to the side, up. `mother.py` holds her head so that the eye
# nearer the camera is on the middle of a pixel, and the marks below go by its row.
EYE_AT = np.array((3.2, 1.63, 0.9))


@dataclass(frozen=True)
class Mark:
    """A feature of the face, flat to the camera and on whole pixels of the game's picture.

    Painted on the face it would fall across two or four of them and be a smudge in each. `at` is its middle
    over the head's middle, and it goes from there to the nearest pixel by under half of one. It is drawn
    where `way`, the way it looks, turns to the camera by at least `least`: 1 is at it, 0 is across. How far
    her head is bowed is left out of that, or the farther eye would go as soon as she looks down.
    """

    name: str
    color: str
    at: tuple
    below: float  # how many rows under the row of the eyes
    wide: int = 1  # in pixels, seen from the front; turned away it is narrower, and never under one
    way: tuple = (1.0, 0.0, 0.0)
    least: float = 0.2
    fills: tuple = (1.0, 1.0)  # how much of its pixels' width and height it has
    hangs: float = 0.0  # how many pixels lower its two ends are than its middle


def marks(dress):
    """Her eyes under their lashes, the shade beside her nose and her mouth."""
    made = []
    for name, side in (("R", -1.0), ("L", 1.0)):
        eye = {"at": tuple(EYE_AT * (1.0, side, 1.0)), "way": (0.8, 0.6 * side, 0.0), "least": 0.0}
        made.append(Mark(f"eye.{name}", EYE, below=0.0, **eye))
        # The lid over an eye that looks down: less than half a pixel high, so a soft tone over the eye. Thicker, it frowns.
        made.append(Mark(f"lash.{name}", toned(dress.hair, 0.7), below=-0.75, fills=(1.6, 0.4), hangs=0.35, **eye))
    nose = Mark("nose", "c98050", (3.6, -0.4, -0.4), below=1.0)
    mouth = Mark("mouth", dress.lips, (3.5, 0.0, -2.1), below=2.0, wide=2, least=0.3, fills=(0.9, 0.45))
    return [*made, nose, mouth]


def mark_laid(mark):
    rings = np.linspace(0.02, 1.0, 8)[:, None]
    # An oval that is nearly a square, so that it fills its pixel.
    aside, over = [rings * np.sign(v) * np.abs(v) ** 0.6 for v in (np.cos(ROUND), np.sin(ROUND))]

    def laid(stance):
        sight, head = stance["sight"], np.array(stance["head"])
        facing = sight.facing(unit(head[:3, :3] @ mark.way * (1.0, 1.0, 0.0)))
        if facing < mark.least:
            return np.tile(moved(HEAD, head), (len(rings), COLUMNS, 1))  # turned away: nothing, within the head
        middle = moved(np.asarray(mark.at) + HEAD, head)
        wide = max(1, round(mark.wide * min(1.0, facing * 1.15)))
        x, y = sight.seen(middle)
        half = wide % 2 / 2.0  # an odd one lies on the middle of a pixel, an even one on the edge between two
        right, down = math.floor(x + 0.5 - half) + half - x, stance["eye"][1] + mark.below - y
        # Three pixels toward the camera, where no part of the face is before it.
        middle = middle + sight.across * right - sight.up * down + sight.nearer * 3.0
        rise = over * mark.fills[1] / 2.0 - mark.hangs * aside**2
        return middle + (aside * wide * mark.fills[0] / 2.0)[..., None] * sight.across + rise[..., None] * sight.up

    return laid


def marked(found, line):
    """The surfaces of a face's marks, for the line of that face."""
    return [Surface(mark.name, "face", line, 1.0, Cloth(mark.color, 4.0, 4.0), mark_laid(mark)) for mark in found]


def face_laid():
    heights = np.linspace(FACE_LOW, FACE_HIGH, 60)
    ahead, behind, wide = FACE(heights).T
    rest = np.empty((60, COLUMNS, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * np.sin(ROUND)
    rest[..., 2] = heights[:, None]
    # The nose stands out of the face's outline by a pixel of the game's picture, and the lips by less. The
    # chin comes forward under them: bowed, a face without one is a wedge with the nose at its point.
    middle = np.exp(-((rest[..., 1] / 0.8) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += middle * (1.7 * np.exp(-(((heights + 0.4) / 0.85) ** 2)) + 0.2 * np.exp(-(((heights + 2.5) / 0.4) ** 2)))[:, None]
    broad = np.exp(-((rest[..., 1] / 1.6) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += broad * np.exp(-(((heights + 3.0) / 0.7) ** 2))[:, None]
    return lambda stance: moved(rest + HEAD, stance["head"])


HAIR = curve(
    # Share of the way down from the crown: height over the head's middle, how far ahead, behind, aside.
    [
        (0.0, 4.85, 0.05, -0.05, 0.05),
        (0.06, 4.75, 1.5, -1.7, 1.6),
        (0.16, 4.15, 3.0, -3.3, 3.0),
        (0.3, 2.8, 3.8, -4.5, 4.1),
        (0.46, 1.0, 4.0, -5.0, 4.6),
        (0.62, -0.7, 3.9, -5.0, 4.7),
        (0.78, -2.1, 3.7, -4.4, 4.4),
        (0.9, -3.0, 3.1, -3.6, 3.8),
        (1.0, -3.6, 2.5, -2.7, 3.0),
    ]
)
# Where the face looks out of the hair, in degrees from straight ahead, by the height over the head's
# middle: parted over her left eye, swept over the right side of the forehead, the cheeks free.
PART = curve([(-6.0, -74.0, 90.0), (-2.5, -72.0, 90.0), (-0.8, -70.0, 89.0), (0.5, -68.0, 86.0), (1.5, -61.0, 80.0), (2.1, -50.0, 72.0), (2.7, -28.0, 62.0), (3.3, -2.0, 50.0), (3.8, 16.0, 38.0), (4.2, 26.0, 28.0), (6.0, 27.0, 27.4)])


def hair_laid():
    rows = np.linspace(0.0, 1.0, 110)
    turns = (np.arange(COLUMNS * 2) * math.tau / (COLUMNS * 2) + math.pi) % math.tau - math.pi
    height, ahead, behind, wide = HAIR(rows).T
    cos, sin = np.cos(turns), np.sin(turns)
    # Locks: they swell down the length of the hair and end in uneven tips, longest behind.
    swell = 0.5 * np.sin(5.0 * turns[None, :] + 3.5 * rows[:, None] + 0.4) + 0.5 * np.sin(9.0 * turns[None, :] - 2.5 * rows[:, None])
    curls = np.sin(15.0 * rows[:, None] + 2.0 * np.sin(3.0 * turns[None, :])) * np.cos(2.0 * turns[None, :] + 0.5)
    waves = 1.0 + (0.075 * swell + 0.06 * curls) * ramp(rows, 0.02, 0.5)[:, None]
    # Longest of all at the nape, which would show over the collar as she looks down.
    tips = 0.95 * np.abs(np.sin(4.5 * turns + 0.5)) + 0.35 * np.sin(3.0 * turns + 1.0) - 0.1 + 1.4 * np.clip(-cos, 0.0, 1.0) - 0.6 * cos - 0.9 * sin * ramp(cos, -0.5, 0.5)
    rest = np.empty((len(rows), len(turns), 3))
    rest[..., 0] = (((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos) * waves
    # Fuller over her right cheek than at her left, where it is tucked back.
    full = 1.0 + (0.1 * np.clip(-sin, 0.0, 1.0) - 0.06 * np.clip(sin, 0.0, 1.0))[None, :] * ramp(rows, 0.2, 0.6)[:, None]
    rest[..., 1] = wide[:, None] * sin * waves * full
    rest[..., 2] = height[:, None] - tips[None, :] * ramp(rows, 0.55, 1.0)[:, None]
    # A little fuller behind on the left, so that she is as high going south-east as in the other seven.
    rest[..., 2] += 0.9 * (np.clip(-cos, 0.0, 1.0) * np.clip(sin, 0.0, 1.0))[None, :] * (ramp(rows, 0.14, 0.24) - ramp(rows, 0.3, 0.5))[:, None]
    right, left = PART(rest[..., 2].ravel()).T
    degrees = np.degrees(turns)[None, :]
    # How far within the opening a point is, in pixels or so, and there it sinks under the skin.
    within = np.minimum(degrees - right.reshape(rest.shape[:2]), left.reshape(rest.shape[:2]) - degrees) * 4.0 * math.pi / 180.0
    sunk = 1.0 - 0.45 * ramp(within, -0.22, 0.22)
    rest[..., :2] *= sunk[..., None]
    return lambda stance: moved(rest + HEAD, stance["head"])


# Loose locks that stand off the bob: degrees round, share of the way down the hair, then how far the tip is
# out from the root, how far down, and how far on round.
LOCKS = ((196, 0.34, 0.6, 1.0, 0.9), (222, 0.36, 0.5, 1.2, -0.6), (140, 0.5, 0.6, 1.3, 0.6), (262, 0.6, 0.6, 1.3, -0.6), (284, 0.32, 0.4, 1.0, -0.5))


def lock_laid(turn, down, out, low, round_):
    """One lock: thick where it leaves the hair, pointed at its tip, curling down."""
    height, ahead, behind, wide = HAIR(down)[0]
    angle = math.radians(turn)
    root = np.array(((ahead + behind) / 2.0 + (ahead - behind) / 2.0 * math.cos(angle), wide * math.sin(angle), height))
    away, on = np.array((math.cos(angle), math.sin(angle), 0.0)), np.array((-math.sin(angle), math.cos(angle), 0.0))
    t = np.linspace(0.0, 1.0, 12)[:, None]
    line = root - away * 0.9 + np.array((0.0, 0.0, 1.0)) * (0.9 - t * (0.9 + low)) + away * (0.9 + out) * np.sin(t * 1.7) + on * round_ * t
    thick = 0.8 * np.sqrt(1.0 - t[:, 0] * 0.985)
    rest = tube(line, thick, thick * 1.2, left=on)
    return lambda stance: moved(rest + HEAD, stance["head"])


def hair_look(dress):
    dark, light = toned(dress.hair, 0.52), toned(dress.hair, 1.35)
    look = Cloth(dress.hair, 28.0, 14.0)

    def low(degrees):
        return 0.6 + 0.035 * np.sin(np.radians(degrees) * 5.0) + 0.03 * np.sin(np.radians(degrees) * 9.0 + 1.0)

    look.band(dark, low, 2.0)
    # Strands fall from the parting, and a few catch the light.
    for start, middle, end in ((40, 62, 78), (80, 100, 112), (120, 138, 146), (165, 178, 184), (205, 216, 222), (250, 252, 250), (300, 290, 284), (340, 318, 304)):
        look.stroke(dark, 0.6, (start, 0.16), (middle, 0.42), (end, 0.72))
    for start, middle in ((60, 80), (100, 118), (230, 234), (275, 270), (322, 304)):
        look.stroke(light, 0.75, (start, 0.16), (middle, 0.42))
    return look


# ---------------------------------------------------------------- all of her ---


def surfaces(dress, far="L"):
    """Every part of one parent. `far` is the side whose arm and leg are away from the camera."""
    plain = Cloth(dress.skin, 6.0, 6.0)
    made = [
        Surface("coat", "coat", dress.coat_line, SHADE["coat"], coat_look(dress), coat_laid(coat_grid())),
        Surface("neck", "neck", dress.skin_line, 1.0, Cloth(toned(dress.skin, 0.88), 6.0, 6.0), neck_laid()),
        Surface("face", "face", FACE_LINE, SHADE["skin"], Cloth(dress.skin, 22.0, FACE_HIGH - FACE_LOW), face_laid(), turns_at=-0.25),
        Surface("hair", "hair", dress.hair_line, SHADE["hair"], hair_look(dress), hair_laid(), turns_at=0.05),
    ]
    made += marked(marks(dress), FACE_LINE)
    for n, lock in enumerate(LOCKS):
        made.append(Surface(f"lock.{n}", "hair", dress.hair_line, SHADE["hair"], Cloth(dress.hair, 4.0, 4.0), lock_laid(*lock), turns_at=0.05))
    if dress.hood:
        made.append(Surface("hood", "hood", dress.coat_line, SHADE["coat"], hood_look(dress), hood_laid(), turns_at=0.0))
    for name in "RL":
        made += [
            Surface(f"sleeve.{name}", f"arm.{name}", dress.coat_line, SHADE["coat"], sleeve_look(dress, name, name == far), sleeve_laid(name)),
            Surface(f"hand.{name}", f"hand.{name}", dress.skin_line, SHADE["skin"], plain, hand_laid(name), turns_at=-0.2),
            Surface(f"leg.{name}", f"leg.{name}", dress.trousers_line, SHADE["trousers"], leg_look(dress, name, name == far), leg_laid(name), turns_at=0.0),
            Surface(f"shoe.{name}", f"shoe.{name}", dress.trousers_line, SHADE["shoe"], shoe_look(dress, name == far), shoe_laid(name), turns_at=-0.1),
        ]
    return made
