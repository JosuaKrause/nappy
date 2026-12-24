"""One dog, from which every dog of the game comes: its bones, how it stands, walks, trots and gallops, and three breeds.

A dog faces +x with its left at +y and stands on z = 0, 24 units to the meter as the city's people are. A pose says where the
shoulders and the hips are, where each paw is and how the neck, the head, the ears and the tail are held; the legs are solved
from the shoulder or the hip down to the paw. A paw on the ground moves back under the body by exactly the ground covered.
"""

import math

import numpy as np

from shapes import FAR, Shape, v

LEGS = {"fr": (1, -1.0), "fl": (1, 1.0), "hr": (0, -1.0), "hl": (0, 1.0)}  # front or not, the side

NOSE, EYE, TONGUE, TEETH, GULLET = "241d22", "1d1a20", "d0707a", "f3efe2", "5a2630"

# The measures of a breed, in pixels of the game: 24 to the meter.
BREEDS = {
    # The walked one: a tan mongrel of 54 cm with something of a retriever, hanging ears, tail up, a red collar.
    "walked": {
        "withers": 13.2, "long": 10.2, "chest": 2.85, "deep": 0.35, "waist": 2.1, "loin": 2.2, "wide": 0.84, "bone": 0.74,
        "hips": 1.55, "stand": 1.75, "neck": 4.1, "nape": 1.75, "skull": 2.4, "muzzle": 3.2, "snout": 1.25, "ears": "drop",
        "tail": (7.6, 0.75, 1.0, 0.5), "coat": "cf9a55", "back": "b77f3f", "under": "f0deb8", "socks": "f0deb8", "sock_at": 0.45,
        "face": "cf9a55", "blaze": None, "mask": "f0deb8", "ear": "8e5a2c", "tail_tip": "f0deb8", "collar": "b8392f",
        "neck_up": 50.0, "head_down": 6.0, "tail_up": 74.0, "tail_curl": 14.0,
    },
    # The loose one: a white spaniel of 50 cm with brown patches, lean, with long hair at the neck, the ears and the tail.
    "loose": {
        "withers": 12.2, "long": 10.4, "chest": 2.7, "deep": 0.3, "waist": 1.95, "loin": 2.05, "wide": 0.82, "bone": 0.7,
        "hips": 1.55, "stand": 1.65, "neck": 3.8, "nape": 1.8, "skull": 2.2, "muzzle": 3.2, "snout": 1.15, "ears": "long",
        "tail": (6.6, 0.7, 1.35, 0.7), "coat": "efe9dc", "back": "efe9dc", "under": "efe9dc", "socks": "efe9dc", "sock_at": 0.0,
        "face": "7b4a30", "blaze": "efe9dc", "mask": "efe9dc", "ear": "6a3d28", "tail_tip": None, "collar": "2f6fa8",
        "patches": "7b4a30", "neck_up": 44.0, "head_down": 4.0, "tail_up": 66.0, "tail_curl": 10.0,
    },
    # The one that charges: black with rust points, 72 cm and twice as heavy, a deep chest, a block of a head, ears that stand.
    "charging": {
        "withers": 17.6, "long": 14.0, "chest": 4.4, "deep": 0.5, "waist": 3.0, "loin": 3.1, "wide": 0.94, "bone": 1.12,
        "hips": 2.2, "stand": 2.8, "neck": 4.9, "nape": 3.1, "skull": 3.35, "muzzle": 4.1, "snout": 2.0, "ears": "prick",
        "tail": (7.4, 0.95, 0.8, 0.45), "coat": "39343c", "back": "2a262e", "under": "4a3a36", "socks": "bd7840", "sock_at": 0.45,
        "face": "49434e", "blaze": None, "mask": "cb8a48", "ear": "221f26", "tail_tip": None, "collar": None,
        "neck_up": 40.0, "head_down": 6.0, "tail_up": -8.0, "tail_curl": -4.0,
    },
}  # fmt: skip


def mix(a, b, share):
    return a + (b - a) * share


def ease(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def bump(at, middle, half):
    """1 at `middle` of a cycle of 1, falling to 0 `half` of it away, round the seam too."""
    off = abs((at - middle + 0.5) % 1.0 - 0.5)
    return ease(1.0 - off / half) if off < half else 0.0


# How long a foot's last piece is, from the paw to the wrist and to the hock, in shares of the height at the withers.
WRIST, HOCK = 0.17, 0.265

# The gaits: how much ground one cycle covers in heights at the withers, the share of it a paw stands, and when each comes down.
GAITS = {
    "walk": {"cycle": 1.46, "stands": 0.62, "down": {"hl": 0.0, "fl": 0.25, "hr": 0.5, "fr": 0.75}, "lift": 0.13},
    "trot": {"cycle": 2.35, "stands": 0.38, "down": {"hl": 0.0, "fr": 0.02, "hr": 0.5, "fl": 0.52}, "lift": 0.24},
    "gallop": {"cycle": 3.7, "stands": 0.215, "down": {"hr": 0.0, "hl": 0.1, "fl": 0.47, "fr": 0.58}, "lift": 0.36},
}


def cycle_of(breed, gait):
    return GAITS[gait]["cycle"] * BREEDS[breed]["withers"]


def rest(breed):
    """The dog standing square: where shoulders, hips and paws are."""
    b = BREEDS[breed]
    high, long = b["withers"], b["long"]
    pose = {
        "girdle": (0.5 * long, high - b["chest"]), "pelvis": (-0.5 * long, high - b["loin"] - 0.35), "arch": 0.0, "bend": 0.0,
        "neck": b["neck_up"], "yaw": 0.0, "head": -b["head_down"], "jaw": 0.0, "ears": 0.0, "bared": 0.0, "tongue": 0.0,
        "tail": b["tail_up"], "curl": b["tail_curl"], "low": 0.0, "wag": 0.0, "hackles": 0.0, "narrow": 1.0, "paws": {},
    }  # fmt: skip
    for leg, (front, _side) in LEGS.items():
        pose["paws"][leg] = (stood(b, front), 0.0, 4.0 if front else 8.0)
    return pose


def stood(b, front):
    """How far ahead of the middle a paw stands: under the shoulder blade, and behind the hip."""
    return 0.5 * b["long"] - 0.13 * b["withers"] if front else -0.5 * b["long"] - 0.13 * b["withers"]


def step(b, gait, leg, at):
    """A paw at `at` of its own cycle from the moment it comes down: ahead of the middle, its height and the slant of the foot."""
    told = GAITS[gait]
    front, _side = LEGS[leg]
    ground, stands, high = told["cycle"] * b["withers"], told["stands"], b["withers"]
    half = 0.5 * stands * ground
    lean = half / (0.62 * high)
    set_down, let_go = (-14.0 - 10.0 * lean, 22.0 + 26.0 * lean) if front else (-20.0 - 8.0 * lean, 24.0 + 24.0 * lean)
    middle = stood(b, front)
    if at <= stands:
        t = at / stands
        return middle + half - ground * at, 0.0, mix(set_down, let_go, ease(t) * 0.6 + t * 0.4)
    t = (at - stands) / (1.0 - stands)
    # The swing leaves and meets the ground at the pace of the ground itself, so that no paw jerks.
    slope = -ground * (1.0 - stands)
    x = (2 * t**3 - 3 * t**2 + 1) * -half + (t**3 - 2 * t**2 + t) * slope + (3 * t**2 - 2 * t**3) * half + (t**3 - t**2) * slope
    x = max(-half * 1.45, min(half * 1.25, x))
    lift = told["lift"] * high * math.sin(math.pi * t) ** 1.2
    folded = (96.0 if front else 62.0) if gait != "walk" else (74.0 if front else 48.0)
    slant = mix(let_go, folded, ease(t / 0.4)) if t < 0.4 else mix(folded, set_down, ease((t - 0.4) / 0.55))
    return middle + x, lift, slant


def moving(breed, gait, at, bark=0.0):
    """The dog at `at` of a gait's cycle, from 0 to 1."""
    b, pose = BREEDS[breed], rest(breed)
    told, high = GAITS[gait], b["withers"]
    for leg in LEGS:
        pose["paws"][leg] = step(b, gait, leg, (at - told["down"][leg]) % 1.0)
    (gx, gz), (px, pz) = pose["girdle"], pose["pelvis"]
    around = math.tau * at
    if gait == "walk":
        # Shoulders and hips each dip twice a cycle, a quarter apart, and the head nods with the front legs.
        gz += 0.022 * high * math.cos(2.0 * around - math.tau * 0.12) - 0.03 * high
        pz += 0.018 * high * math.cos(2.0 * around + math.tau * 0.38) - 0.03 * high
        pose["neck"] -= 8.0 - 3.5 * math.cos(2.0 * around - math.tau * 0.2)
        pose["bend"], pose["narrow"] = 4.0 * math.sin(around), 0.8
        pose["wag"] = 26.0 * math.sin(2.0 * around)
        pose["ears"], pose["tongue"] = 4.0 * math.cos(2.0 * around), 1.0
    elif gait == "trot":
        bounce = 0.035 * high * math.cos(2.0 * around - math.tau * 0.64)
        gz, pz = gz - 0.045 * high + bounce, pz - 0.045 * high + bounce
        pose["neck"] -= 14.0
        pose["narrow"], pose["tail"], pose["ears"] = 0.6, pose["tail"] - 4.0, 6.0 * math.cos(2.0 * around)
        pose["wag"], pose["tongue"] = 6.0 * math.sin(around), 1.0
    else:
        # The back opens between the hind legs' push and the forelegs' landing, and folds as the hind legs come through.
        folds = bump(at, 0.96, 0.42)
        opens = bump(at, 0.44, 0.34)
        pose["arch"] = high * (0.115 * folds - 0.05 * opens)
        px += high * (0.13 * folds - 0.06 * opens)
        gx += high * (0.05 * opens - 0.03 * folds)
        gz += high * (0.055 * bump(at, 0.32, 0.4) - 0.07 * bump(at, 0.68, 0.36) - 0.02)
        pz += high * (0.05 * bump(at, 0.8, 0.36) - 0.075 * bump(at, 0.16, 0.36) - 0.02)
        pose["neck"] -= 14.0 + 12.0 * bump(at, 0.66, 0.36) - 7.0 * bump(at, 0.2, 0.36)
        pose["narrow"] = 0.45
        pose["tail"] = -4.0 + 10.0 * bump(at, 0.7, 0.4)
        pose["curl"], pose["wag"] = -2.0, 7.0 * math.sin(around)
        pose["ears"], pose["tongue"] = 20.0 + 16.0 * math.cos(around - 1.2), 1.0
    pose["girdle"], pose["pelvis"] = (gx, gz), (px, pz)
    if breed == "charging" and gait == "gallop":
        # It comes with its head as low as its back, the ears laid flat, the teeth bared and the hair up.
        pose["neck"] -= 14.0
        pose.update(head=2.0, jaw=26.0 + 6.0 * math.cos(around), bared=1.0, tongue=0.0, hackles=1.0, ears=78.0, tail=2.0 + 8.0 * math.sin(around))
    if bark:
        barking(pose, bark)
    return pose


def barking(pose, much):
    """The head thrown up and forward and the mouth open."""
    pose["neck"] += 9.0 * much
    pose["head"] += 14.0 * much
    pose["jaw"] = max(pose["jaw"], 52.0 * much)
    pose["tongue"], pose["ears"] = 0.0, pose["ears"] + 8.0 * much
    (gx, gz) = pose["girdle"]
    pose["girdle"] = (gx, gz + 0.25 * much)


def still(breed, name, at=0.0):
    """The poses in which it stays on one spot. `at` runs from 0 to 1 over those that move."""
    b, pose = BREEDS[breed], rest(breed)
    high = b["withers"]
    breath = math.sin(math.tau * at)
    if name == "stands":
        pose["wag"], pose["tongue"] = 26.0 * breath, 1.0
        pose["paws"]["hl"] = (pose["paws"]["hl"][0] - 1.0, 0.0, 14.0)
    elif name == "looks":
        pose["yaw"], pose["neck"], pose["wag"] = 52.0, pose["neck"] + 6.0, 12.0 * breath
        pose["paws"]["hl"] = (pose["paws"]["hl"][0] - 1.0, 0.0, 14.0)
    elif name == "sniffs":
        pose["neck"], pose["head"] = -50.0 + 2.5 * breath, -44.0 + 5.0 * breath
        (gx, gz) = pose["girdle"]
        pose["girdle"], pose["ears"] = (gx + 0.2, gz - 0.06 * high), -14.0
        pose["paws"]["fr"] = (pose["paws"]["fr"][0] + 1.6, 0.0, -4.0)
        pose["paws"]["fl"] = (pose["paws"]["fl"][0] - 1.0, 0.0, 12.0)
        pose["wag"] = 18.0 * breath
    elif name == "barks":
        pose["paws"]["fr"] = (pose["paws"]["fr"][0] + 0.9, 0.0, -2.0)
        pose["paws"]["fl"] = (pose["paws"]["fl"][0] + 0.9, 0.0, -2.0)
        barking(pose, at)
    elif name == "sits":
        # The haunches and the tail on the ground, the hind paws ahead of them, the forelegs straight down from the shoulders
        # to where they stand when it warns, the back on a slant.
        (gx, gz), (px, _pz) = pose["girdle"], pose["pelvis"]
        pose["pelvis"] = (px + 0.02 * high, 0.185 * high)
        pose["girdle"] = (gx - 0.11 * high, gz + 0.17 * high + 0.006 * high * breath)
        pose["arch"] = 0.015 * high
        for leg in ("hl", "hr"):
            pose["paws"][leg] = (px + 0.27 * high, 0.0, -66.0)
        for leg, ahead in (("fl", 0.0), ("fr", 0.09)):
            pose["paws"][leg] = (stood(b, True) + ahead * high, 0.0, 2.0)
        pose["neck"], pose["tail"], pose["curl"], pose["low"], pose["spread"] = pose["neck"] + 14.0, -55.0, 18.0, 0.42, 1.7
    elif name == "rises":
        # From sitting to the alert, `at` of the way: the forepaws stay, the hind ones step back.
        low, up = still(breed, "sits"), still(breed, "alert")
        low.setdefault("spread", 1.0)
        up["spread"] = 1.0
        pose = between(low, up, ease(at))
        for leg, late in (("hl", 0.0), ("hr", 0.25)):
            x, _z, slant = pose["paws"][leg]
            stepping = min(1.0, max(0.0, (at - late) / 0.75))
            x = mix(low["paws"][leg][0], up["paws"][leg][0], ease(stepping))
            pose["paws"][leg] = (x, 0.1 * high * math.sin(math.pi * stepping), slant)
    elif name == "alert":
        # It warns: stiff legs, the shoulders and the head low and pointed at her, the hair on its back up, the teeth bared.
        (gx, gz), (px, pz) = pose["girdle"], pose["pelvis"]
        pose["girdle"], pose["pelvis"] = (gx + 0.01 * high, gz - 0.07 * high), (px - 0.02 * high, pz + 0.005 * high)
        pose["paws"]["fr"] = (pose["paws"]["fr"][0] + 0.09 * high, 0.0, -4.0)
        pose["paws"]["hl"] = (pose["paws"]["hl"][0] - 0.09 * high, 0.0, 16.0)
        pose.update(neck=-9.0 + 2.0 * breath, head=2.0, jaw=17.0 + 6.0 * breath, bared=1.3, hackles=1.0, ears=24.0, tail=76.0, curl=2.0, wag=5.0 * breath)
    elif name == "turns":
        # It comes round on the spot toward its left, the head first, `at` of one shift of its feet.
        pose["yaw"], pose["bend"] = 34.0, 22.0
        lifted = "fl" if at < 0.5 else "hr"
        for leg, ahead, out in (("fl", 0.6, 0.9), ("fr", 1.6, 0.9), ("hl", 0.4, -0.6), ("hr", -1.2, -0.6)):
            x, _z, slant = pose["paws"][leg]
            pose["paws"][leg] = (x + ahead, 1.6 if leg == lifted else 0.0, slant + (40.0 if leg == lifted else 0.0), out * high / 12.0)
    else:
        raise SystemExit(f"no pose {name}")
    return pose


# How much of what `coming_at_her()` does each way takes.
TOWARD_HER = {"south": 1.0, "south-east": 0.5, "south-west": 0.5}


def coming_at_her(breed, name, pose, way, at):
    """The same pose as it is shown coming down the screen. Seen from above and in front a low head hides the chest and the legs,
    and what is left is a dark oval: so the head is held up, the ears stand apart, and the forelegs are set wide and ahead.
    Standing up, it comes to that by `at` of the way."""
    much = TOWARD_HER.get(way, 0.0) * (ease(at) if name == "rises" else 1.0)
    if breed != "charging" or not much or name == "sits":
        return pose
    high, warns = BREEDS[breed]["withers"], name.startswith(("alert", "rises"))
    up = {"alert": 42.0, "rises": 42.0, "gallop": 26.0}.get(name.partition("_")[0], 12.0)
    pose["neck"], pose["head"] = pose["neck"] + up * much, pose["head"] + 6.0 * much
    pose["ears"], pose["flare"] = mix(pose["ears"], -4.0, much), 0.6 * much
    pose["apart"] = mix(1.0, 1.6 if warns else 1.5 / pose["narrow"], much)
    if warns:
        for leg in ("fl", "fr"):
            x, z, slant = pose["paws"][leg]
            pose["paws"][leg] = (x + 0.12 * high * much, z, slant)
    return pose


def between(one, other, share):
    if isinstance(one, dict):
        return {key: between(one[key], other[key], share) for key in one}
    if isinstance(one, tuple):
        return tuple(between(a, b, share) for a, b in zip(one, other, strict=False))
    return one + (other - one) * share


# ---------------------------------------------------------------- the skin ---


def way_of(up, aside=0.0):
    """The way that points `up` degrees over level and `aside` degrees to the left."""
    u, a = math.radians(up), math.radians(aside)
    return v(math.cos(u) * math.cos(a), math.cos(u) * math.sin(a), math.sin(u))


def joint(top, end, first, second, ahead):
    """The knee or the elbow between `top` and `end`, in the leg's own plane, ahead of the line between them or behind."""
    way = end - top
    long = float(np.linalg.norm(way))
    if long > first + second - 0.02:
        first, second = first * (long + 0.02) / (first + second), second * (long + 0.02) / (first + second)
    long = max(long, abs(first - second) + 0.02)
    along = (first**2 - second**2 + long**2) / (2.0 * long)
    out = math.sqrt(max(first**2 - along**2, 0.0))
    way = way / np.linalg.norm(way)
    across = v(-way[2], 0.0, way[0])  # ahead of a leg that hangs down
    across /= max(np.linalg.norm(across), 1e-6)
    return top + way * along + across * out * ahead


class Dog:
    """The skins of a breed in a pose, for one of the eight ways it may head, and where its collar is."""

    def __init__(self, breed, pose, way):
        self.b, self.pose, self.way = BREEDS[breed], pose, way
        self.breed = breed
        self.view = view_of(way)
        self.shapes, self.reached = [], {}
        self._build()

    def shape(self, name, group, **more):
        made = Shape(name, group, **more)
        self.shapes.append(made)
        return made

    def skins(self):
        return [(s.name, s.group, s.flat, *s.skin()) for s in self.shapes if s.limbs]

    def _bent(self, point):
        """A point of the straight dog where a back that bends to one side takes it: the front turns to the left."""
        bend = self.pose["bend"]
        if not bend:
            return point
        turned = math.radians(bend) * math.tanh(point[0] / (0.5 * self.b["long"]))
        c, s = math.cos(turned), math.sin(turned)
        return v(point[0] * c - point[1] * s, abs(point[0]) * abs(s) * (1 if bend > 0 else -1) * 0.5 + point[1] * c + 0.0 * s, point[2])

    def _build(self):
        b, pose = self.b, self.pose
        high, wide = b["withers"], b["wide"]
        (gx, gz), (px, pz) = pose["girdle"], pose["pelvis"]
        front, back = self.view == "front", self.view == "back"
        BODY, HEAD, EAR, TAIL = 1, 2, 3, 4
        numbers = {"fr": 5, "fl": 6, "hr": 7, "hl": 8}

        body = self.shape("body", BODY, blend=1.3 * high / 12.5)
        spine = [v(gx, 0.0, gz), v(0.5 * (gx + px) + 0.1 * high, 0.0, 0.5 * (gz + pz) + pose["arch"]), v(px, 0.0, pz)]
        # The front of a dog that bends goes to its left and its hips stay.
        spine = [self._bent(p) for p in spine]
        lies = (spine[0] - spine[2]) / np.linalg.norm(spine[0] - spine[2])  # the way the back runs
        chest, belly = b["chest"], (b["under"], 0.35)
        saddle = (b["back"], 0.45)
        body.add(spine[0] + lies * 0.06 * high, 0.88 * chest, spine[0] - lies * 0.2 * high - v(0, 0, 0.03 * high), chest, b["coat"], wide, belly, None, saddle)
        body.add(spine[0] - lies * 0.2 * high - v(0, 0, 0.03 * high), chest, spine[1], b["waist"] * 1.08, b["coat"], wide, belly, None, saddle)
        body.add(spine[1], b["waist"] * 1.05, spine[2], b["loin"], b["coat"], wide, belly, None, saddle)
        # The breastbone, and the blades over the shoulders.
        body.add(spine[0] + v(0.13 * high, 0, 0.02 * high), 0.5 * chest, spine[0] + v(0.03 * high, 0, -0.5 * chest), 0.6 * chest, b.get("ruff", b["under"] if self.breed == "walked" else b["coat"]), wide)
        if b.get("patches"):  # over the shoulders and over the hips
            for one, reach, size in ((spine[0] - lies * 0.16 * high + v(0.0, 0.0, 0.42 * chest), 0.12, 0.74), (spine[2] + lies * 0.12 * high + v(0.0, 0.0, 0.32 * b["loin"]), 0.1, 0.62)):
                body.add(one, size * chest, one - lies * reach * high, size * chest, b["patches"], 1.0, first=0.8)
        if pose["hackles"]:
            rough = self.shape("hackles", BODY, blend=0.45)  # stiff on the neck and the shoulders, and gone by the loins
            for tuft, t in enumerate(np.linspace(-0.2, 0.62, 7)):
                at = spine[0] * (1 - t) + spine[2] * t + v(0, 0, (1 - t) * chest + t * b["loin"] + pose["arch"] * 0.8 * math.sin(math.pi * t) + 0.35)
                rough.add(at, 0.95, at + v(-1.9, 0, 4.2) * (1.0 - 1.1 * max(t, 0.0)) * (1.0 - 0.3 * (tuft % 2)) * pose["hackles"], 0.2, b["back"])

        # The neck and the head.
        yaw = pose["yaw"]
        root = spine[0] + v(0.1 * high, 0.0, 0.42 * chest)
        neck_way = way_of(pose["neck"], 0.45 * yaw + 0.4 * pose["bend"])
        head_at = root + neck_way * b["neck"]
        nape = b["nape"]
        body.add(root - neck_way * 0.6, 1.12 * nape, head_at, 0.88 * nape, b.get("ruff", b["coat"]) if b.get("ruff") else b["coat"], 0.92, (b["under"], 0.3) if self.breed == "walked" else None, None, (b["coat"], 0.0) if b.get("ruff") else None)
        self._collar(root, head_at, neck_way)
        self._head(head_at, yaw, HEAD, EAR, front, back)

        # The legs. The upper parts belong to the body; what is below the elbow and the knee is a shape of its own.
        far = far_side(self.way)
        for leg, (is_front, side) in LEGS.items():
            told = pose["paws"][leg]
            x, z, slant = told[:3]
            aside = told[3] if len(told) > 3 else 0.0
            foot_wide = b["stand"] * pose["narrow"] * pose.get("apart" if is_front else "spread", 1.0)
            end = v(x, side * foot_wide + aside, z)
            if abs(pose["bend"]) > 10.0:  # it comes round; in a gait a paw keeps to its spot whatever the back does
                end = self._bent(end)
            long = (WRIST if is_front else HOCK) * high
            lean = math.radians(slant)
            ankle = end + v(math.sin(lean), 0.0, math.cos(lean)) * long + v(0, side * 0.06 * high * (1 - pose["narrow"]), 0.02 * high)
            tone = self._tone(leg, far)
            coat, sock = tone(b["coat"]), tone(b["socks"])
            number = BODY if self._with_the_body(leg, far, front, back) else numbers[leg]
            lower = self.shape(f"leg {leg}", number, blend=0.5 * high / 12.5)
            bone = b["bone"]
            if is_front:
                top = self._bent(v(gx + 0.04 * high, side * (0.72 * chest * wide), gz - 0.02 * high))
                elbow = joint(top, ankle, 0.30 * high, 0.335 * high, -1.0)
                upper = body if not self._apart(leg, far) else lower
                if upper is body:
                    upper.add(top + v(-0.05 * high, -side * 0.2, 0.07 * high), 0.42 * chest, top, 0.42 * chest, coat)
                upper.add(top, 0.42 * chest, elbow, 1.45 * bone, coat)
                lower.add(elbow, 1.42 * bone, ankle, 0.95 * bone, coat, 1.0, None, (sock, b["sock_at"]))
                lower.add(ankle, 0.95 * bone, end + v(0, 0, 0.75 * bone), 0.92 * bone, sock)
            else:
                top = self._bent(v(px + 0.01 * high, side * (0.6 * b["loin"] * wide), pz - 0.02 * high))
                knee = joint(top, ankle, 0.33 * high, 0.35 * high, 1.0)
                upper = body if not self._apart(leg, far) else lower
                haunch = b["hips"]
                upper.add(top, haunch, knee, 0.8 * haunch, coat, 0.95)
                lower.add(knee, 0.78 * haunch, ankle, 0.95 * bone, coat, 1.0, None, (sock, max(b["sock_at"], 0.62)))
                lower.add(ankle, 0.98 * bone, end + v(0, 0, 0.75 * bone), 0.9 * bone, sock)
            # The paw: flat while it stands, hanging from the wrist or the hock as it swings.
            hang = math.radians(max(-10.0, min(80.0, slant - 30.0)) if z > 0.02 * high else 0.0)
            toe = v(math.cos(hang), 0.0, -math.sin(hang))
            heel = end + v(0, 0, 0.78 * bone)
            lower.add(heel - toe * 0.15 * bone, 0.92 * bone, heel + toe * 1.2 * bone, 0.78 * bone, sock, 1.1)
            self.reached[leg] = float(end[2])

        self._tail(spine[2], TAIL if front or self.view.endswith("diagonal") else BODY, back)

    def _tone(self, leg, far):
        from shapes import walker

        dark = LEGS[leg][1] == far
        return (lambda code: walker.toned(code, FAR)) if dark else (lambda code: code)

    def _apart(self, leg, far):
        """Whether a leg on the far side hangs as a shape of its own, so that a line parts it from the near one."""
        return LEGS[leg][1] == far

    def _with_the_body(self, leg, far, front, back):
        """Whether no line is drawn between a leg and the body: the near ones, and those toward the viewer."""
        is_front = LEGS[leg][0]
        if front or back:
            return is_front == (1 if front else 0)
        return LEGS[leg][1] != far

    def _collar(self, root, head_at, neck_way):
        b = self.b
        at = root + (head_at - root) * 0.62
        self.collar = at + v(0, 0, 0.8 * b["nape"])
        if not b["collar"]:
            return
        band = self.shape("collar", 1, blend=0.05)
        side = np.cross(neck_way, v(0, 0, 1.0))
        side /= np.linalg.norm(side)
        up = np.cross(side, neck_way)
        ring = 1.03 * b["nape"]
        spots = [at + ring * (math.cos(a) * side * 0.93 + math.sin(a) * up) for a in np.linspace(0, math.tau, 15)]
        for one, other in zip(spots, spots[1:], strict=False):
            band.add(one, 0.52, other, 0.52, b["collar"])
        # The walked one's leash goes up to a hand; the loose one's hangs from its right side.
        self.collar = at + ring * (1.15 * up if self.breed == "walked" else 0.75 * side - 0.72 * up)

    def _head(self, at, yaw, HEAD, EAR, front, back):
        b, pose = self.b, self.pose
        skull, long, snout = b["skull"], b["muzzle"], b["snout"]
        aside = yaw + 0.8 * pose["bend"]
        fore = way_of(pose["head"], aside)
        left = way_of(0.0, aside + 90.0)
        up = np.cross(fore, left)
        head_group = HEAD if self.view != "side" and not back or abs(yaw) > 20 else 1
        middle = at + fore * 0.55 * skull + up * 0.2 * skull
        self.head_at = middle
        head = self.shape("head", head_group, blend=0.8 * skull / 2.3)
        face, blaze = b["face"], b["blaze"]
        head.add(middle - fore * 0.25 * skull, 0.98 * skull, middle + fore * 0.3 * skull, 0.88 * skull, face, 0.95)
        stop = middle + fore * 0.75 * skull - up * 0.3 * skull
        tip = middle + fore * (0.35 * skull + long) - up * 0.42 * skull
        head.add(stop, 0.62 * skull, tip, 0.92 * snout, b["mask"], 0.95, None, None, (face, 0.35 if self.breed == "charging" else 0.8) if not blaze else None)
        if blaze:
            for t in np.linspace(0.0, 1.0, 5):
                turned = math.radians(mix(28.0, 100.0, t))
                spot = middle + (fore * math.cos(turned) + up * math.sin(turned)) * 0.93 * skull
                head.add(spot, 0.42, spot + fore * 0.05, 0.4, blaze)
        if self.breed == "charging":
            for side in (-1.0, 1.0):  # the cheeks of a dog that bites, and the rust spots over its eyes
                cheek = middle - up * 0.3 * skull + left * side * 0.55 * skull
                head.add(cheek, 0.55 * skull, cheek + fore * 0.4 * skull, 0.5 * skull, face)
        # The lower jaw turns down about its root, and the mouth behind it is dark.
        opened = math.radians(pose["jaw"])
        jaw_way = fore * math.cos(opened) - up * math.sin(opened)
        root = stop - up * 0.34 * skull - fore * 0.12 * skull
        jaw_long = long * 0.86 - 0.1 * skull
        jaw = self.shape("jaw", head_group, blend=0.3)
        jaw.add(root, 0.42 * snout + 0.25, root + jaw_way * jaw_long, 0.52 * snout, b["mask"], 1.15)
        if pose["jaw"] > 8.0:
            mouth = self.shape("mouth", head_group, blend=0.2, flat=True)
            between_them = (fore + jaw_way) / np.linalg.norm(fore + jaw_way)
            mouth.add(root + up * 0.1 * snout, 0.42 * snout, root + between_them * jaw_long * 0.8, 0.62 * snout * min(1.35, pose["jaw"] / 24.0), GULLET, 1.05 if self.breed == "charging" else 1.32)
            if pose["bared"] or pose["jaw"] > 26.0:
                teeth = self.shape("teeth", head_group, blend=0.02, flat=True)
                for side in (-1.0, 1.0):
                    line = tip - up * 0.78 * snout + left * side * 0.74 * snout
                    for t in (0.02, 0.24, 0.46):
                        fang = (1.05 if t == 0.02 else 0.6) * max(1.0, pose["bared"])
                        spot = line - fore * long * t
                        teeth.add(spot, 0.4 * snout / 1.4, spot - up * fang * snout * 0.75, 0.16 * snout / 1.4, TEETH)
                    low = root + jaw_way * jaw_long * 0.95 + left * side * 0.5 * snout + up * 0.35 * snout
                    teeth.add(low, 0.32 * snout / 1.4, low + up * 0.6 * snout, 0.14, TEETH)
        if pose["tongue"]:
            lolls = self.shape("tongue", head_group, blend=0.1, flat=True)
            spot = root + jaw_way * jaw_long * 0.72 + up * 0.3 * snout
            end = root + jaw_way * jaw_long * 1.04 - up * 0.75 * snout
            lolls.add(spot, 0.5 * snout, end, 0.46 * snout, TONGUE)
        nose = self.shape("nose", head_group, blend=0.05, flat=True)
        nose.add(tip + fore * 0.62 * snout + up * 0.5 * snout, 0.52 * snout, tip + fore * 0.72 * snout + up * 0.42 * snout, 0.5 * snout, NOSE, 1.25)
        if not back:
            for side in (-1.0, 1.0):
                eye = self.shape("eye", head_group, blend=0.05, flat=True)
                spot = middle + fore * 0.74 * skull + up * 0.3 * skull + left * side * 0.5 * skull
                size = 0.27 * skull
                eye.add(spot, size, spot + up * 0.1, size, EYE)
                if self.breed == "charging":
                    brow = spot + up * 0.42 * skull - fore * 0.05 * skull
                    eye.add(brow, 0.2 * skull, brow + left * side * 0.12 * skull, 0.18 * skull, b["mask"])
        self._ears(middle, fore, left, up, skull, EAR)

    def _ears(self, middle, fore, left, up, skull, EAR):
        b, laid = self.b, math.radians(self.pose["ears"])
        for side in (-1.0, 1.0):
            root = middle + up * 0.62 * skull + left * side * 0.62 * skull - fore * 0.22 * skull
            ear = self.shape("ear", EAR, blend=0.25)
            if b["ears"] in ("drop", "long"):
                swing = -fore * math.sin(laid) * 0.8 + left * side * (0.35 + 0.5 * abs(math.sin(laid)))
                down = -up * max(0.2, math.cos(laid)) + swing
                down /= np.linalg.norm(down)
                knee = root + left * side * 0.36 * skull + up * 0.02 * skull
                ear.add(root, 0.34 * skull, knee, 0.36 * skull, b["ear"])
                long = 1.12 if b["ears"] == "drop" else 1.45
                ear.add(knee, 0.36 * skull, knee + down * 0.7 * long * skull, 0.4 * skull, b["ear"])
                ear.add(knee + down * 0.7 * long * skull, 0.4 * skull, knee + down * long * skull, 0.24 * skull, b["ear"])
            else:
                stands = up * math.cos(laid) - fore * math.sin(laid) + left * side * (0.3 + self.pose.get("flare", 0.0) + 0.2 * math.sin(max(laid, 0.0)))
                stands /= np.linalg.norm(stands)
                long = (1.05 if b["ears"] == "prick" else 0.7) * skull
                ear.add(root - stands * 0.1 * skull, 0.4 * skull, root + stands * long, 0.13 * skull if b["ears"] == "prick" else 0.26 * skull, b["ear"])
                if self.pose.get("flare"):  # turned to her, their insides show
                    inside = fore * 0.3 * skull
                    ear.add(root + inside + stands * 0.2 * skull, 0.24 * skull, root + inside + stands * 0.8 * long, 0.1 * skull, "a8776a")
                if b["ears"] == "semi":  # the tip folds over
                    tip = root + stands * long
                    fold = tip + (fore * 0.55 * math.cos(laid) - up * 0.35 + left * side * 0.25) * 0.8 * skull
                    ear.add(tip, 0.26 * skull, fold, 0.14 * skull, b["ear"])

    def _tail(self, hips, group, back):
        b, pose = self.b, self.pose
        long, thick, brush, thin = b["tail"]
        tail = self.shape("tail", group, blend=0.5)
        at = hips + v(-0.86 * b["loin"], 0.0, (0.42 - pose["low"]) * b["loin"])
        up, pieces = pose["tail"], 5
        radii = [thick, mix(thick, brush, 0.8), brush, brush * 0.95, mix(brush, thin, 0.55), thin]
        for n in range(pieces):
            aside = 180.0 + pose["wag"] * (0.35 + 0.22 * n)
            end = at + way_of(up, aside) * long / pieces
            tipped = b["tail_tip"] and n >= pieces - 1
            tail.add(at, radii[n], end, radii[n + 1], b["tail_tip"] if tipped else b["back"])
            at, up = end, up + pose["curl"]


def view_of(way):
    """Which of the five views a way is, whether it is one of the eight or an angle in degrees against the clock."""
    from shapes import WAYS

    if not isinstance(way, int | float):
        return WAYS[way]
    return WAYS[list(WAYS)[round(-way / 45.0) % 8]]


def far_side(way):
    """Which side of a figure is away from the viewer: 1.0 its left, -1.0 its right, 0.0 neither."""
    from shapes import heading

    # Its left points a quarter turn on from its heading; up the picture is away.
    away = math.cos(heading(way))
    return 0.0 if abs(away) < 0.2 else math.copysign(1.0, away)
