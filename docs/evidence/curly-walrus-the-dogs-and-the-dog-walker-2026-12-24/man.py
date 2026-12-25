"""The man who walks the dog: the crowd's pedestrian's bones and walk, with a build, a face and clothes of his own.

His bones, their lengths and the walk in them are `walker.py`'s (speckled-magpie), so his feet keep to the ground as everybody's
in the city do. He is a stout man of fifty with a short beard going gray, in a padded olive vest over a checked red shirt,
jeans, brown boots and a blue wool cap. His right hand holds the leash out ahead of him, where the dog pulls
it; his left arm swings as he walks.
"""

import json
import math

import numpy as np
from mathutils import Vector

from shapes import EVIDENCE, FAR, Shape, v, walker

VEST, SEAM, COLLAR, JEANS, BOOT, SOLE = "66703f", "4a522f", "c9b68c", "4a5d80", "6d4a30", "2f2723"
SHIRT, CHECK, CUFF = "a5483a", "7d3230", "7d3230"
SKIN, BEARD, EYE, CAP, BRIM, LOOP = "d6a37a", "77695f", "221f28", "3a4663", "56658a", "3b3a40"
WALK = json.loads((EVIDENCE / "speckled-magpie-blender-walker-2026-12-13" / "walk_library.json").read_text())
PICTURES = 32
CYCLE = walker.CYCLE

# How he stands, in the walk's own columns: the feet a step apart and the weight behind, against the pull, or upright.
BRACED = {"does": ["stands"] * 8, "stands_until": 8, "sole": [0], "knee": [14], "thigh": [0], "shoulder": [6], "elbow": [16],
          "hip_turn": [0], "shoulder_turn": [8], "lean": [-7]}  # fmt: skip
EASY = BRACED | {"knee": [6], "shoulder": [0], "elbow": [10], "shoulder_turn": [0], "lean": [1]}
_walking_foot = walker.standing_foot


def bones(pose, at):
    """Every bone's move from rest, and where the right hand is: of `walks`, `braced` or `stands`, at 0 to 1 of its loop."""
    walker.TABLE.clear()
    if pose == "walks":
        walker.TABLE.update(WALK)
        walker.standing_foot = _walking_foot
        moves, _legs, _hips = walker.pose(at * 1024.0, 1024.0)
        # The dog pulls in its own steps, twice to each of his, and less than an arm's weight.
        tug = 0.45 * math.sin(math.tau * 2.0 * at) + 0.25 * math.sin(math.tau * 4.0 * at + 1.0)
        hand = (7.6 + tug, -5.4, 21.0 + 0.35 * math.sin(math.tau * 2.0 * at + 0.7))
    else:
        walker.TABLE.update(BRACED if pose == "braced" else EASY)
        apart = 4.2 if pose == "braced" else 0.7
        walker.standing_foot = lambda phase: (-apart if phase < 4.0 else apart, walker.ANKLE, 0.0, 0.0)
        tug = math.sin(math.tau * at) + 0.35 * math.sin(math.tau * 2.0 * at + 0.6)
        if pose == "braced":
            walker.TABLE["lean"] = [-7.0 + 1.6 * tug]
            hand = (9.6 + 0.6 * tug, -4.6, 23.2 + 0.4 * tug)
        else:
            hand = (4.6 + 0.12 * tug, -6.4, 19.0 + 0.08 * tug)
        moves, _legs, _hips = walker.pose(0.0, 32)
    return moves, hand


def joint(top, end, first, second, pole):
    """The elbow between the shoulder and the hand, on the side `pole` points to; the hand moves in when it is out of reach."""
    way = end - top
    long = float(np.linalg.norm(way))
    if long > first + second - 0.05:
        way, long = way * (first + second - 0.05) / long, first + second - 0.05
        end = top + way
    way = way / long
    along = (first**2 - second**2 + long**2) / (2.0 * long)
    out = math.sqrt(max(first**2 - along**2, 0.0))
    side = pole - way * float(pole @ way)
    return top + way * along + side / np.linalg.norm(side) * out, end


class Man:
    """His skins in a pose, headed one of the eight ways, and where the hand that holds the leash is."""

    def __init__(self, pose, at, way):
        self.view, self.way = way, way
        self.moves, self.hand_at = bones(pose, at)
        self.shapes = []
        self._build(way)

    def skins(self):
        return [(s.name, s.group, s.flat, *s.skin()) for s in self.shapes if s.limbs]

    def shape(self, name, group, **more):
        made = Shape(name, group, **more)
        self.shapes.append(made)
        return made

    def on(self, bone, *at):
        return np.array(self.moves[bone] @ Vector(at))

    def _build(self, way):
        from dog import far_side

        far, w = far_side(way), walker
        from_behind = way in ("north", "north-west", "north-east")
        hip, knee_high = w.HIP_REST, w.HIP_REST - w.THIGH
        COATED, HEAD, CAPPED = 1, 2, 3

        # A padded vest, with a seam round it at every pad and the zip down its front.
        coat = self.shape("vest", COATED, blend=1.2)
        coat.add(self.on("chest", -0.3, 0, 28.6), 3.4, self.on("chest", 0.0, 0, 25.4), 4.6, VEST, 1.34, seams=(SEAM, 1.0, 0.2))
        coat.add(self.on("chest", 0.0, 0, 25.4), 4.6, self.on("pelvis", 0.6, 0, hip - 0.6), 4.75, VEST, 1.24, seams=(SEAM, 2.0, 0.24))
        coat.add(self.on("pelvis", 0.6, 0, hip - 0.6), 4.75, self.on("pelvis", 0.3, 0, hip - 2.6), 4.6, VEST, 1.24, seams=(SEAM, 1.0, 0.3))
        front = [("chest", 3.6, 29.2), ("chest", 4.95, 25.4), ("pelvis", 5.7, hip - 0.4), ("pelvis", 5.2, hip - 4.2)]
        for one, other in zip(front, front[1:], strict=False):
            coat.add(self.on(one[0], one[1], 0, one[2]), 0.1, self.on(other[0], other[1], 0, other[2]), 0.1, COLLAR, first=0.55)
        for side, name in ((-1.0, "R"), (1.0, "L")):
            y = side * w.HIP_WIDE
            dark = side == far
            tone = (lambda code: w.toned(code, FAR)) if dark else (lambda code: code)
            # The skirt of the coat goes with the thigh, so that a lifted knee raises it.
            coat.add(self.on("pelvis", 0.2, y, hip - 1.0), 3.7, self.on(f"thigh.{name}", 0.1, y * 1.05, 16.2), 3.3, VEST, 1.05, None, (SEAM, 0.93))
            leg = self.shape(f"leg {name}", 4 if side < 0 else 5, blend=0.5)
            leg.add(self.on(f"thigh.{name}", 0, y, hip - 1.0), 2.5, self.on(f"thigh.{name}", 0, y, knee_high), 2.35, tone(JEANS))
            leg.add(self.on(f"shin.{name}", 0, y, knee_high), 2.35, self.on(f"shin.{name}", -0.1, y, 5.0), 2.1, tone(JEANS), 1.0, None, (tone(w.toned(JEANS, 1.18)), 0.86))
            boot = self.shape(f"boot {name}", 4 if side < 0 else 5, blend=0.6)
            boot.add(self.on(f"shin.{name}", 0, y, 5.0), 1.75, self.on(f"foot.{name}", -0.3, y, 2.0), 1.75, tone(BOOT))
            boot.add(self.on(f"foot.{name}", -0.7, y, 1.75), 1.7, self.on(f"foot.{name}", w.BALL, y, 1.6), 1.62, tone(BOOT), 1.08)
            boot.add(self.on(f"toes.{name}", w.BALL, y, 1.6), 1.62, self.on(f"toes.{name}", w.TOE - 1.5, y, 1.45), 1.4, tone(BOOT), 1.12)
            sole = self.shape(f"sole {name}", 4 if side < 0 else 5, blend=0.3, flat=True)
            sole.add(self.on(f"foot.{name}", -1.2, y, 0.42), 0.42, self.on(f"foot.{name}", w.BALL, y, 0.42), 0.42, tone(SOLE), 4.2)
            sole.add(self.on(f"toes.{name}", w.BALL, y, 0.42), 0.42, self.on(f"toes.{name}", w.TOE - 0.9, y, 0.42), 0.42, tone(SOLE), 3.7)
            # A pocket on each side, its edge the color of the lining.
            pocket = [self.on("pelvis", 4.9, side * 2.9, hip + 1.6), self.on("pelvis", 3.9, side * 4.9, hip - 1.2)]
            coat.add(pocket[0], 0.1, pocket[1], 0.1, COLLAR, first=0.42)
        ring = self.shape("collar", HEAD, blend=0.35)
        spots = [self.on("chest", 0.1 + 3.35 * math.cos(a), 3.9 * math.sin(a), 30.3 + (0.7 if math.cos(a) < 0 else 0.0)) for a in np.linspace(0, math.tau, 17)]
        for one, other in zip(spots, spots[1:], strict=False):
            ring.add(one, 0.85, other, 0.85, COLLAR)

        self._arms(far)
        self._head(way, from_behind, HEAD, CAPPED)

    def _arms(self, far):
        w = walker
        for side, name in ((-1.0, "R"), (1.0, "L")):
            tone = (lambda code: w.toned(code, w.FAR_SLEEVE)) if side == far else (lambda code: code)
            shoulder = self.on("chest", w.SHOULDER.x, side * (w.SHOULDER.y + 0.3), w.SHOULDER.z - 0.4)
            if name == "R":
                elbow, wrist = joint(shoulder, v(*self.hand_at), w.UPPER_ARM, w.FORE_ARM, v(-0.4, -0.55, -1.0))
                self.hand = wrist + (wrist - elbow) / np.linalg.norm(wrist - elbow) * 0.9
            else:
                rest = (w.SHOULDER.x, side * w.SHOULDER.y, w.SHOULDER.z)
                elbow = self.on("arm.L", rest[0], rest[1], rest[2] - w.UPPER_ARM)
                wrist = self.on("forearm.L", rest[0], rest[1], rest[2] - w.UPPER_ARM - w.FORE_ARM)
            along = (wrist - elbow) / np.linalg.norm(wrist - elbow)
            group = 6 if side < 0 else 7
            sleeve = self.shape(f"sleeve {name}", group, blend=0.8)
            sleeve.add(shoulder - v(0, side * 0.7, -0.4), 2.1, elbow, 2.0, tone(SHIRT), seams=(tone(CHECK), 2.6, 0.34))
            sleeve.add(elbow, 2.0, wrist - along * 1.1, 1.8, tone(SHIRT), 1.0, None, (tone(CUFF), 0.78), seams=(tone(CHECK), 2.0, 0.34))
            hand = self.shape(f"hand {name}", group, blend=0.4)
            hand.add(wrist - along * 0.3, 1.25, wrist + along * 0.8, 1.45, SKIN)
            if name == "R":  # the loop of the leash, round the fist
                hand.add(wrist + along * 0.9 + v(0, -1.0, 0.5), 0.5, wrist + along * 0.9 + v(0, 1.0, 0.3), 0.5, LOOP, first=0.15)
                hand.add(wrist + along * 0.6 + v(0, 0, -1.0), 0.42, wrist - along * 0.6 + v(-0.2, 0, -1.9), 0.42, LOOP)

    def _head(self, way, from_behind, HEAD, CAPPED):
        w = walker

        def at(x, y, z):
            return self.on("head", x, y, w.HEAD + z)

        head = self.shape("head", HEAD, blend=0.5)
        head.add(self.on("chest", -0.2, 0, 29.5), 3.2, at(-0.2, 0, -3.4), 3.0, w.toned(SKIN, 0.88))
        head.add(at(0.2, 0, 0.2), 4.95, at(0.25, 0, -0.5), 4.8, SKIN)
        for side in (-1.0, 1.0):
            head.add(at(-0.5, side * 4.8, 0.9), 0.95, at(-0.5, side * 4.8, -0.1), 0.85, w.toned(SKIN, 0.88))
        head.add(at(5.1, 0, 0.5), 0.75, at(5.3, 0, -0.5), 0.95, w.toned(SKIN, 0.93), 1.0, first=0.35)
        # Gray hair at the nape and the temples, and a full short beard.
        head.add(at(-1.6, 0, 0.0), 4.15, at(-1.3, 0, -2.4), 3.7, BEARD, 1.1, first=0.1)
        beard = self.shape("beard", HEAD, blend=0.7)
        for side in (-1.0, 1.0):
            line = [(1.0, 4.45, 0.4), (1.7, 4.2, -2.0), (3.1, 2.7, -3.5), (4.05, 0.0, -3.7)]
            for one, other, r in zip(line, line[1:], (0.55, 1.0, 1.25), strict=False):
                beard.add(at(one[0], side * one[1], one[2]), r, at(other[0], side * other[1], other[2]), r + 0.25, BEARD)
            beard.add(at(5.0, 0.0, -1.55), 0.72, at(4.6, side * 1.7, -2.0), 0.6, BEARD)
        cap = self.shape("cap", CAPPED, blend=0.5)
        cap.add(at(-0.35, 0, 2.6), 5.1, at(-0.8, 0, 3.5), 4.45, CAP, 1.02)
        brim = self.shape("brim", CAPPED, blend=0.3)
        spots = [at(-0.15 + 4.95 * math.cos(a), 5.05 * math.sin(a), 2.9 + 0.5 * math.cos(a)) for a in np.linspace(0, math.tau, 25)]
        for one, other in zip(spots, spots[1:], strict=False):
            brim.add(one, 0.82, other, 0.82, BRIM)
        if not from_behind:
            from_side = way in ("east", "west")
            for side in (-1.0, 1.0):
                turn, high = (40.0 if from_side else 25.0), 0.9
                r = 4.85
                eye = self.shape("eye", HEAD, blend=0.05, flat=True)
                spot = at(0.25 + r * math.cos(math.radians(turn)), side * r * math.sin(math.radians(turn)), high)
                eye.add(spot, 0.72, spot + v(0, 0, -0.5), 0.72, EYE)
