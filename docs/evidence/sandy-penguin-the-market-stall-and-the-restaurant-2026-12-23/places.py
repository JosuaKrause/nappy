"""Models a market stall and a restaurant's tables that fill a sidewalk from the house wall to the curb, and renders them.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python places.py -- --out DIR [--only NAME ...]

`stall_across` and `tables_upper`, `tables_lower` cover the sidewalk of a street running across (72 pixels deep on the
map, 112 units); `stall_up`, `tables_right` and `tables_left` the 80 pixels of one running up. For each, DIR gets
`<name>.png` (everybody at rest), `<name>_empty.png` (nobody there), `<name>_shadow.png` and, with `--steps`, one picture of
each step its people take, cut to the part that changes, with `<name>.json`: canvases, ground points, the ground covered
and what everybody does when. The scene, the light and the lines are `scene.py`'s.
"""

import argparse
import json
import math
import random
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import scene  # noqa: E402

corner, people, seat = scene.corner, scene.people, scene.seat
Model, placed, Person = corner.Model, scene.placed, scene.Person
S, C = corner.S, corner.C
corner.COLORS.update({
    "tomato": "c4452f", "lettuce": "8fb052", "cabbage": "a9bd74", "eggplant": "5d4066", "carrot": "d97f35",
    "banana": "dfc255", "potato": "ab8a5c", "plum": "7a3b52", "melon": "6f8f4a", "crate": "b98c58",
    "crate dark": "94693f", "crate in": "5e4128", "cloth green": "4f7352", "stripe green": "5b8a5f",
    "stripe cream": "e6dbbf", "pole": "8a6440", "linen": "efe8d8", "linen dark": "d9cfba", "plate": "fbf7ec",
    "wine": "8c2f3a", "water": "b9d0d6", "bottle": "3f5f48", "sauce": "b8503a", "bread": "c9965a", "slate": "35383f",
    "chalk": "d8d4c6", "iron": "3a3a40", "box": "6d4a35", "box rim": "825a40", "bush": "5f8248", "bush light": "74985a",
    "bush dark": "4a6a3c", "bloom": "d06a5c", "bloom pale": "efd9c0", "stand": "7a4f36", "stand top": "94663f",
    "tag": "f4ecd6", "paper": "cfae7c", "steel": "9aa3a8", "steel dark": "71797f", "sack": "b7a27c",
})  # fmt: skip
PRODUCE = {  # the radius of one, and how it is colored
    "apple": (1.75, "apple"), "orange": (1.8, "orange"), "lemon": (1.5, "lemon"), "pear": (1.7, "pear"),
    "tomato": (1.6, "tomato"), "lettuce": (2.9, "lettuce"), "cabbage": (3.0, "cabbage"), "eggplant": (2.0, "eggplant"),
    "carrot": (1.4, "carrot"), "banana": (1.6, "banana"), "potato": (1.6, "potato"), "plum": (1.3, "plum"),
    "melon": (3.3, "melon"),
}  # fmt: skip


# ---------------------------------------------------------------- the market stall ---


def crate(x0, y0, z, wide, deep, kind, chance, high=5.0):
    """An open wooden crate, heaped with one kind of fruit or empty."""
    model, thick = Model(), 0.8
    x1, y1 = x0 + wide, y0 + deep
    for low, up in ((z + 0.2, z + high * 0.48), (z + high * 0.6, z + high)):
        model.box((x0, y0, low), (x1, y0 + thick, up), "crate")
        model.box((x0, y1 - thick, low), (x1, y1, up), "crate")
        model.box((x0, y0, low), (x0 + thick, y1, up), "crate")
        model.box((x1 - thick, y0, low), (x1, y1, up), "crate")
    for x in (x0, x1 - 1.6):
        model.box((x, y0 - 0.15, z), (x + 1.6, y0 + 0.4, z + high + 0.2), "crate dark")
    model.box((x0 + thick, y0 + thick, z), (x1 - thick, y1 - thick, z + high * (0.55 if kind else 0.2)), "crate in")
    if not kind:
        return model
    size, color = PRODUCE[kind]
    step = size * 1.72
    for layer in range(2):
        inset = thick + size * (0.7 + 0.9 * layer)
        across, along = (max(1, round((side - 2 * inset) / step) + 1) for side in (wide, deep))
        for i in range(across):
            for j in range(along):
                x = x0 + inset + (wide - 2 * inset) * (i / (across - 1) if across > 1 else 0.5)
                y = y0 + inset + (deep - 2 * inset) * (j / (along - 1) if along > 1 else 0.5)
                at = (x + chance.uniform(-0.3, 0.3), y + chance.uniform(-0.3, 0.3),
                      z + high * 0.75 + layer * size * 1.05 + chance.uniform(-0.25, 0.25))  # fmt: skip
                model.ball(at, (size, size, size * 0.95), color)
    return model


def tag(x, y, z):
    """A small card for the price with nothing on it."""
    model = Model()
    model.stick((x, y, z), (x, y, z + 3.0), 0.25, "crate dark")
    model.box((x - 1.8, y - 0.3, z + 2.6), (x + 1.8, y, z + 5.2), "tag")
    return model


def stall(half, deep):
    """Tiered crates to the front, crates stacked at both sides from the wall to the curb, the seller under the awning
    and more crates behind. `half` is half its width."""
    chance, things = random.Random(7), []
    wing = 14.0
    inner = half - wing
    count = round(2 * inner / 14.5)
    wide = 2 * inner / count
    front = (["apple", "lemon", "lettuce", "tomato", "orange", "eggplant", "pear"],
             ["orange", "carrot", "plum", "cabbage", "banana", "tomato", "lemon"],
             ["pear", "tomato", "melon", "apple", "potato", "lettuce", "orange"])  # fmt: skip
    for row in range(3):
        y0, top = 1.5 + 11.5 * row, 5.0 + 5.0 * row
        step = Model()
        step.box((-inner, y0, 0.0), (inner, y0 + 11.5, top), "cloth green")
        things.append((f"step {row}", step))
        for n in range(count):
            kind = front[row][(n + row) % 7]
            things.append((f"crate {row} {n}", crate(-inner + n * wide + 0.3, y0 + 0.4, top, wide - 0.6, 10.8, kind, chance)))
            if (n + row) % 2 == 0:
                things.append((f"tag {row} {n}", tag(-inner + (n + 0.5) * wide, y0 + 9.0, top + 6.0)))
    kinds = {-1: ["orange", "lettuce", "apple", "banana", "cabbage", "potato", "tomato", "melon", "carrot", None],
             1: ["tomato", "pear", "carrot", "melon", "orange", "eggplant", "lettuce", "lemon", "potato", None]}  # fmt: skip
    rows = round((deep - 2.0) / 10.8)
    each = (deep - 2.0) / rows
    for side in (-1, 1):
        x0 = -half if side < 0 else inner
        for n in range(rows):
            y0, high = 1.0 + n * each, 1 + min(3, (n + 1) // 2)
            for k in range(high):
                top = k == high - 1
                kind = kinds[side][n % 10] if top else None
                shift = 0.0 if top else chance.uniform(-0.4, 0.4)
                things.append((f"wing {side} {n} {k}", crate(x0 + 0.5 + shift, y0 + 0.2, 5.2 * k, wing - 1.0, each - 0.4, kind, chance)))
    back = 76.0
    for n in range(count):
        for k in range(2 + (n * 2 + 1) % 3):
            for m, y0 in enumerate((back, back + (deep - back) / 2)):
                kind = ["potato", "cabbage", "carrot"][n % 3] if k == 1 + (n * 2 + 1) % 3 else None
                things.append((f"back {n} {k} {m}", crate(-inner + n * wide + 0.4, y0 + 0.3, 5.2 * k, wide - 0.8,
                                                          (deep - back) / 2 - 0.8, kind, chance)))  # fmt: skip
    # The awning: striped cloth on four poles, higher at the back, its front edge hanging down in tongues.
    low, high, y0, y1 = 73.0, 82.0, 24.0, 75.0
    span = inner + 2.5
    poles, cloth = Model(), Model()
    for x in (-inner - 0.6, inner + 0.6):
        poles.stick((x, y0 + 1.0, 0.0), (x, y0 + 1.0, low), 0.95, "pole")
        poles.stick((x, y1 - 1.0, 0.0), (x, y1 - 1.0, high), 0.95, "pole")
    stripes = 2 * round(span / 6.0) + 1
    each = 2 * span / stripes
    for n in range(stripes):
        a, b, color = -span + n * each, -span + (n + 1) * each, "stripe cream" if n % 2 else "stripe green"
        cloth.prism([(a, y0, low - 0.8), (b, y0, low - 0.8), (b, y1, high - 0.8), (a, y1, high - 0.8)],
                    [(a, y0, low), (b, y0, low), (b, y1, high), (a, y1, high)], color)  # fmt: skip
        tongue = [(a, low), (b, low), (b, low - 5.0), (a + each * 0.75, low - 7.0), (a + each * 0.25, low - 7.0), (a, low - 5.0)]
        cloth.prism([(x, y0 - 0.5, z) for x, z in tongue], [(x, y0 + 0.2, z) for x, z in tongue], color)
    # A scale hangs from the awning's frame, over the crates.
    at, scale = (-inner * 0.45, 31.0), Model()
    scale.stick((*at, 47.0), (*at, 72.0), 0.3, "steel dark")
    scale.drum((at[0], at[1]), 2.7, 2.7, 47.0, 51.5, "steel", sides=20)
    scale.drum(at, 1.0, 4.4, 38.5, 40.5, "steel", sides=24)
    for x in (-3.8, 3.8):
        scale.stick((at[0] + x, at[1], 40.5), (at[0], at[1], 47.0), 0.25, "steel dark")
    return [*things, ("poles", poles), ("cloth", cloth), ("scale", scale)]


def bag(how, color, size):
    """A paper bag held against the chest, and in the other hand what goes into it: of the crate under that hand."""
    x, y, z = how["arms"]["L"][0]
    made = [people.limb("bag", [(x + 1.6, y - 1.2, z - 2.4), (x + 1.6, y - 1.2, z + 3.4)], [2.5, 2.7], "d3b480", "bag", sides=8)]
    if how.get("fruit"):
        x, y, z = how["arms"]["R"][0]
        made.append(people.egg("fruit", (x + 1.6, y, z + 0.4), (size, size, size * 0.95), corner.COLORS[color], "fruit", around=24))
    return made


def stands(right, left, lean=1.0, **more):
    """Somebody on both feet, their hands where they are said to be."""
    base = people.stances()["stands_loose"]
    out = {"R": (-0.5, -0.8, -0.5), "L": (-0.5, 0.8, -0.5)}
    return base | {"lean": lean, "arms": {"R": (right, out["R"]), "L": (left, out["L"])}, **more}


BAG = (6.4, 3.0, 23.6)
SELLER = {
    "rest": stands((6.0, -5.0, 21.0), BAG),
    "looks": stands((6.0, -5.0, 21.0), BAG, look=34.0),
    "looks_back": stands((6.0, -5.0, 21.0), BAG, look=-36.0),
    "reaches": stands((10.2, -7.0, 21.4), BAG, lean=13.0, look=-18.0),
    "has_it": stands((10.2, -7.0, 21.8), BAG, lean=13.0, look=-18.0, fruit=1),
    "lifts": stands((8.0, -3.4, 25.5), BAG, lean=4.0, fruit=1),
    "over_bag": stands((7.6, 1.0, 28.6), BAG, lean=3.0, fruit=1),
    "in_bag": stands((7.6, 1.2, 27.4), BAG, lean=3.0),
}
SELLS = [("rest", 0.0), ("rest", 0.9), ("reaches", 1.4), ("reaches", 1.55), ("has_it", 1.6), ("has_it", 1.7), ("lifts", 2.1),
         ("over_bag", 2.4), ("over_bag", 2.5), ("in_bag", 2.6), ("in_bag", 2.7), ("rest", 3.2), ("reaches", 3.7),
         ("reaches", 3.85), ("has_it", 3.9), ("has_it", 4.0), ("lifts", 4.4), ("over_bag", 4.7), ("over_bag", 4.8), ("in_bag", 4.9),
         ("in_bag", 5.0), ("rest", 5.4), ("looks", 5.8), ("looks", 6.8), ("rest", 7.1), ("rest", 8.0)]  # fmt: skip


def seller(x, color, size):
    return Person("seller", "gray", "7d8f9c", (x, 46.0, 0.0), -90.0, apron="e6dbbf", seated=False, 
                  holds=lambda how: bag(how, color, size))


# ---------------------------------------------------------------- the restaurant's tables ---


def chair(at, faces):
    """A wooden chair with the bench's profile, so that who sits on it is held as on the bench."""
    model = Model()
    model.box((-4.8, -4.9, 9.2), (5.6, 4.9, 10.1), "wood light")
    for y in (-4.2, 4.2):
        model.stick((4.6, y, 0.0), (4.6, y, 9.2), 0.65, "wood dark")
        model.stick((-5.6, y, 0.0), (seat.back_rest(10.0) - 1.0, y, 10.0), 0.65, "wood dark")
        model.stick((seat.back_rest(10.0) - 1.0, y, 10.0), (seat.back_rest(22.0) - 1.0, y, 22.0), 0.65, "wood dark")
    for low, up in ((13.0, 15.0), (18.0, 21.6)):
        x0, x1 = seat.back_rest(low) - 1.3, seat.back_rest(up) - 1.3
        model.prism([(x0, -4.6, low), (x0 + 0.9, -4.6, low), (x0 + 0.9, 4.6, low), (x0, 4.6, low)],
                    [(x1, -4.6, up), (x1 + 0.9, -4.6, up), (x1 + 0.9, 4.6, up), (x1, 4.6, up)], "wood")  # fmt: skip
    return placed(model, faces, (*at, 0.0))


HALF_TABLE, TOP = 9.0, 16.0


def table(at, laid, along, glasses=(True, True)):
    """A table with a cloth to it. `laid` says what stands at its two ends, `along` the way from one to the other."""
    model, h = Model(), HALF_TABLE
    model.stick((0.0, 0.0, 0.5), (0.0, 0.0, 15.0), 1.1, "iron")
    model.box((-4.5, -4.5, 0.0), (4.5, 4.5, 0.9), "iron")
    model.box((-h, -h, TOP - 0.8), (h, h, TOP), "linen")
    flare = h + 0.7
    model.prism([(-flare, -flare, 9.4), (flare, -flare, 9.4), (flare, flare, 9.4), (-flare, flare, 9.4)],
                [(-h, -h, TOP - 0.1), (h, -h, TOP - 0.1), (h, h, TOP - 0.1), (-h, h, TOP - 0.1)], "linen dark")  # fmt: skip
    for end, what in zip((-1, 1), laid, strict=True):
        if what is None:
            continue
        x, food = end * 5.2, what
        model.drum((x, 0.0), 3.0, 3.3, TOP, TOP + 0.5, "plate", sides=24)
        if food:
            model.ball((x, 0.2, TOP + 0.7), (1.9, 1.7, 1.0), food)
            model.ball((x + end * 0.9, -1.2, TOP + 0.8), (0.9, 0.9, 0.8), "lettuce")
        if not glasses[end > 0]:
            continue
        model.drum((x - end * 2.6, 4.6), 0.4, 0.4, TOP, TOP + 1.8, "water", sides=12)
        model.drum((x - end * 2.6, 4.6), 0.9, 1.2, TOP + 1.8, TOP + 4.4, "wine", sides=12)
    model.drum((0.0, -1.0), 1.15, 1.15, TOP, TOP + 5.0, "bottle", sides=14)
    model.drum((0.0, -1.0), 0.55, 0.5, TOP + 5.0, TOP + 7.6, "bottle", sides=12)
    return placed(model, along, (*at, 0.0))


def planter(x0, x1, y0, y1, chance, high=27.0, blooms=0):
    """A long box of wood with a clipped bush in it."""
    model = Model()
    model.box((x0 + 0.6, y0 + 0.6, 0.0), (x1 - 0.6, y1 - 0.6, 10.5), "box")
    model.box((x0, y0, 9.5), (x1, y1, 11.5), "box rim")
    model.box((x0 + 1.4, y0 + 1.4, 11.5), (x1 - 1.4, y1 - 1.4, high - 2.5), "bush dark")
    across, along = max(2, round((x1 - x0) / 3.6)), max(2, round((y1 - y0) / 3.6))
    for i in range(across):
        for j in range(along):
            edge = i in (0, across - 1) or j in (0, along - 1)
            x, y = x0 + 2.0 + (x1 - x0 - 4.0) * i / (across - 1), y0 + 2.0 + (y1 - y0 - 4.0) * j / (along - 1)
            for z in (high - 3.0, *((13.5, 17.0, 20.5) if edge else ())):
                if z > high - 3.0:
                    continue
                at = (x + chance.uniform(-0.5, 0.5), y + chance.uniform(-0.5, 0.5), z + chance.uniform(-0.6, 0.6))
                model.ball(at, (2.5, 2.5, 2.4), chance.choice(("bush", "bush", "bush light", "bush dark")))
    for _ in range(blooms):
        x, y = chance.uniform(x0 + 1.5, x1 - 1.5), chance.uniform(y0 + 1.0, y1 - 1.5)
        model.ball((x, y, high - 0.6), (1.2, 1.2, 1.1), chance.choice(("bloom", "bloom", "bloom pale")))
    return model


def fence(a, b, high=17.0):
    """A low iron fence from one point to another."""
    model, (x0, y0), (x1, y1) = Model(), a, b
    far = math.hypot(x1 - x0, y1 - y0)
    for z, thick in ((high, 0.8), (3.0, 0.55)):
        model.stick((x0, y0, z), (x1, y1, z), thick, "iron")
    posts = round(far / 22.0)
    for n in range(posts + 1):
        x, y = x0 + (x1 - x0) * n / posts, y0 + (y1 - y0) * n / posts
        model.stick((x, y, 0.0), (x, y, high + 1.4), 1.0, "iron")
        model.ball((x, y, high + 2.2), (1.4, 1.4, 1.4), "iron")
    bars = round(far / 4.4)
    for n in range(bars + 1):
        x, y = x0 + (x1 - x0) * n / bars, y0 + (y1 - y0) * n / bars
        model.stick((x, y, 3.0), (x, y, high), 0.38, "iron")
    return model


def desk(at, faces):
    """Where a waiter keeps the menus: a tall stand with a sloping top."""
    model = Model()
    model.box((-5.0, -6.5, 0.0), (5.0, 6.5, 1.6), "stand")
    model.box((-4.0, -5.5, 1.6), (4.0, 5.5, 23.0), "stand")
    model.prism([(-5.4, -7.0, 22.4), (5.4, -7.0, 25.4), (5.4, 7.0, 25.4), (-5.4, 7.0, 22.4)],
                [(-5.4, -7.0, 23.8), (5.4, -7.0, 26.8), (5.4, 7.0, 26.8), (-5.4, 7.0, 23.8)], "stand top")  # fmt: skip
    model.prism([(-3.4, -3.6, 24.4), (3.0, -3.6, 26.2), (3.0, 1.4, 26.2), (-3.4, 1.4, 24.4)],
                [(-3.4, -3.6, 25.2), (3.0, -3.6, 27.0), (3.0, 1.4, 27.0), (-3.4, 1.4, 25.2)], "wine")  # fmt: skip
    return placed(model, faces, (*at, 0.0))


def board(at, faces):
    """A slate on two legs, its lines of chalk no letters."""
    model = Model()
    for x, tilt in ((3.2, -3.2), (-3.2, 3.2)):
        for y in (-6.0, 6.0):
            model.stick((x, y, 0.0), (x + tilt, y, 26.0), 0.8, "wood")
        model.prism([(x + tilt * 0.12 - 0.5, -5.6, 3.0), (x + tilt * 0.12 + 0.5, -5.6, 3.0), (x + tilt * 0.12 + 0.5, 5.6, 3.0), (x + tilt * 0.12 - 0.5, 5.6, 3.0)],
                    [(x + tilt - 0.5, -5.6, 25.0), (x + tilt + 0.5, -5.6, 25.0), (x + tilt + 0.5, 5.6, 25.0), (x + tilt - 0.5, 5.6, 25.0)], "slate")  # fmt: skip
    for n, long in enumerate((3.4, 4.4, 3.8, 4.4, 2.6)):
        z = 21.0 - n * 3.4
        x = 3.2 - 3.2 * z / 26.0 + 0.7
        model.box((x - 0.2, -long, z), (x + 0.35, long, z + 1.0), "chalk", True)
    return placed(model, faces, (*at, 0.0))


def sits(right=(9.6, -3.6, 17.6), left=(9.6, 3.6, 17.6), lean=3.0, **more):
    """Somebody on a chair at a table, their hands on its edge or where they are said to be."""
    legs = {"R": ((8.4, -2.8, 1.9), (0.4, -0.1, 1.0), 0.0), "L": ((7.6, 2.8, 1.9), (0.4, 0.1, 1.0), 0.0)}
    arms = {"R": (right, (-0.4, -0.9, -0.7)), "L": (left, (-0.4, 0.9, -0.7))}
    return {"hips": (-0.8, 0.0, seat.SEAT_TOP + 2.9), "lean": lean, "sits": lean * 0.5, "legs": legs, "arms": arms, **more}


GUEST = {
    "rest": sits(),
    "nods": sits(lean=7.0),
    "looks": sits(look=30.0),
    "looks_back": sits(look=-30.0),
    "back": sits(right=(7.6, -4.2, 16.6), left=(7.6, 4.2, 16.6), lean=-8.0),
    "tells": sits(right=(8.6, -6.0, 21.5), lean=5.0),
    "tells_more": sits(right=(8.2, -8.0, 23.0), left=(9.0, 6.4, 20.4), lean=6.0),
    "takes": sits(right=(9.8, -5.1, 17.4), lean=6.0, glass=1),
    "lifts": sits(right=(7.8, -3.6, 21.6), lean=2.0, glass=1),
    "drinks": sits(right=(6.4, -1.8, 24.2), lean=-2.0, glass=1),
    "cuts": sits(right=(9.8, -2.2, 18.2), left=(9.8, 2.2, 18.2), lean=9.0, fork=1),
    "cuts_more": sits(right=(8.9, -2.8, 18.4), left=(9.8, 2.2, 18.2), lean=9.0, fork=1),
    "eats": sits(right=(6.6, -1.6, 23.4), left=(9.6, 3.0, 18.0), lean=5.0, fork=1),
}
GUEST |= {f"{name}_fork": GUEST[name] | {"fork": 1} for name in ("rest", "looks")}
TALKS = [("rest", 0.0), ("rest", 0.4), ("tells", 0.8), ("tells_more", 1.2), ("tells", 1.6), ("tells_more", 2.0), ("tells_more", 2.3),
         ("rest", 2.8), ("rest", 4.6), ("nods", 4.9), ("rest", 5.2), ("rest", 6.0), ("tells", 6.4), ("tells", 7.0), ("rest", 7.4), ("rest", 8.0)]  # fmt: skip
LISTENS = [("rest", 0.0), ("rest", 1.4), ("nods", 1.7), ("rest", 2.0), ("nods", 2.3), ("rest", 2.6), ("rest", 3.0), ("tells", 3.4),
           ("tells_more", 3.8), ("tells", 4.3), ("rest", 4.8), ("rest", 5.6), ("back", 6.1), ("back", 7.2), ("rest", 7.7), ("rest", 8.0)]  # fmt: skip
SIPS = [("rest", 0.0), ("rest", 1.0), ("looks", 1.4), ("looks", 2.6), ("rest", 3.0), ("takes", 3.5), ("takes", 3.7), ("lifts", 4.1),
        ("drinks", 4.4), ("drinks", 5.3), ("lifts", 5.6), ("takes", 6.0), ("takes", 6.2), ("rest", 6.7), ("rest", 8.0)]  # fmt: skip
EATS = [("cuts", 0.0), ("cuts_more", 0.3), ("cuts", 0.6), ("cuts_more", 0.9), ("cuts", 1.2), ("cuts", 1.5), ("eats", 2.1), ("eats", 2.5),
        ("cuts", 3.0), ("cuts", 3.4), ("rest_fork", 3.8), ("looks_fork", 4.2), ("looks_fork", 5.4), ("rest_fork", 5.8), ("cuts", 6.2), ("cuts_more", 6.6),
        ("cuts", 7.0), ("cuts_more", 7.4), ("cuts", 7.8), ("cuts", 8.0)]  # fmt: skip


def held(how):
    """The glass or the fork in a guest's right hand."""
    x, y, z = how["arms"]["R"][0]
    if how.get("glass"):
        return [people.drum("stem", (x + 1.3, y + 0.5), [(0.4, z - 1.4), (0.4, z + 0.4)], "b9d0d6", "glass", sides=12),
                people.drum("wine", (x + 1.3, y + 0.5), [(0.9, z + 0.4), (1.25, z + 3.0)], "8c2f3a", "glass", sides=12)]  # fmt: skip
    if how.get("fork"):
        return [people.limb("fork", [(x + 0.6, y + 0.3, z + 0.4), (x + 2.6, y + 0.8, z - 0.6)], [0.4, 0.4], "9aa3a8", "fork", sides=8)]
    return []


def sipper(how):
    """The glass of who drinks: in the hand, else on the table where the hand took it from."""
    if how.get("glass"):
        return held(how)
    return held({"glass": 1, "arms": GUEST["takes"]["arms"]})


def tray(how):
    x, y, z = how["arms"]["L"][0]
    return [people.drum("tray", (x + 1.8, y), [(4.6, z + 0.9), (4.8, z + 1.7)], "9aa3a8", "tray"),
            people.drum("cup", (x + 3.4, y + 1.0), [(1.1, z + 1.7), (1.5, z + 4.4)], "fbf7ec", "tray", sides=14),
            people.drum("glass", (x + 0.6, y - 1.6), [(0.9, z + 1.7), (1.2, z + 5.2)], "8c2f3a", "tray", sides=14)]  # fmt: skip


SERVES = {
    "rest": stands((0.8, -7.4, 18.2), (7.4, 5.2, 24.0)),
    "looks": stands((0.8, -7.4, 18.2), (7.4, 5.2, 24.0), look=32.0),
    "looks_back": stands((0.8, -7.4, 18.2), (7.4, 5.2, 24.0), look=-32.0),
    "bows": stands((1.6, -7.2, 18.4), (7.8, 5.0, 23.6), lean=10.0),
}
WAITS = [("rest", 0.0), ("rest", 0.8), ("looks", 1.2), ("looks", 2.8), ("rest", 3.2), ("bows", 3.7), ("bows", 4.4), ("rest", 4.9), ("rest", 5.4),
         ("looks_back", 5.8), ("looks_back", 7.0), ("rest", 7.4), ("rest", 8.0)]  # fmt: skip
SEAT_FAR = 17.0  # from the middle of a chair to the middle of its table

LOOKS = {  # who, the coat, the trousers and the shoes
    "a": ("long", "b85c4a", "6b4a52", "2f2a2c"), "b": ("brown", "5f7f9a", "3c4560", "2f2a2c"),
    "c": ("curls", "d8a24a", "55605a", "8a7d6b"), "d": ("gray", "77865e", "5c5248", "3b3029"),
    "e": ("brown", "8c6a86", "4a4a58", "3b3029"), "f": ("long", "5a8a86", "3c4560", "7c4238"),
    "g": ("gray", "a8785a", "4a4a58", "2f2a2c"),
}  # fmt: skip


def setting(at, along, guests, laid, things, cast, late=0.0):
    """A table with a chair at each end of the way `along`, and who sits there: (a look, what they do) or None. `late` is
    how many seconds into their round they are when it begins, so that no two tables move in step."""
    name = f"{at[0]:.0f} {at[1]:.0f}"
    things.append((f"table {name}", table(at, laid, along, [not (one and one[1] is SIPS) for one in guests])))
    for end, guest in zip((-1.0, 1.0), guests, strict=True):
        a = math.radians(along)
        spot = (at[0] + end * SEAT_FAR * math.cos(a), at[1] + end * SEAT_FAR * math.sin(a))
        faces = along if end < 0 else along + 180.0
        faces = (faces + 180.0) % 360.0 - 180.0
        things.append((f"chair {name} {end}", chair(spot, faces)))
        if guest:
            look, does = guest
            who, coat, legs, shoes = LOOKS[look]
            cast.append((Person(f"guest {look}", who, coat, (*spot, 0.0), faces, legs=legs, shoes=shoes, holds=sipper if does is SIPS else held), GUEST, does, late))


def waiter(at, faces):
    return Person("waiter", "brown", "f2ede2", (*at, 0.0), faces, legs="2b2930", apron="33303a", seated=False, holds=tray)


def tables_across(curb, half=79.0, deep=109.0):
    """The sidewalk of a street running across: a hedge from the wall to the curb at both ends, a fence along the curb,
    which is in front (`curb` -1) or behind (1), and two rows of tables between."""
    chance, things, cast = random.Random(11), [], []
    for side in (-1, 1):
        x0 = -half if side < 0 else half - 13.0
        for n in range(3):
            y0, y1 = deep * n / 3, deep * (n + 1) / 3
            things.append((f"hedge {side} {n}", planter(x0, x0 + 13.0, y0 + 0.2, y1 - 0.2, chance, blooms=3)))
    y = 1.6 if curb < 0 else deep - 1.6
    things.append(("fence", fence((-half + 13.0, y), (half - 13.0, y))))
    setting((-42.0, 29.0), 0.0, (("a", TALKS), ("b", LISTENS)), ("sauce", "bread"), things, cast)
    setting((1.5, 29.0), 0.0, (None, ("c", SIPS)), (None, "lettuce"), things, cast, 0.4)
    setting((45.0, 29.0), 0.0, (("d", EATS), ("f", LISTENS)), ("tomato", "sauce"), things, cast, 2.2)
    setting((-42.0, 81.0), 0.0, (("g", SIPS), None), ("bread", None), things, cast, 4.7)
    setting((1.5, 81.0), 0.0, (("f2", LISTENS), ("e", TALKS)), ("carrot", "sauce"), things, cast, 3.3)
    things.append(("desk", desk((57.0, 92.0), -90.0)))
    cast.append((waiter((41.0, 86.0), -90.0), SERVES, WAITS, 0.2))
    things.append(("board", board((58.0, 66.0), -90.0)))
    return things, cast


LOOKS["f2"] = ("curls", "9c4a5e", "3c4560", "2f2a2c")


def tables_up(curb, half=39.0, deep=138.0):
    """The sidewalk of a street running up: a hedge across it at both ends, a fence along the curb, which is to the left
    (`curb` -1) or to the right (1), and two columns of tables between, the waiter's stand in the place of one."""
    chance, things, cast = random.Random(12), [], []
    for row, y0 in (("front", 0.0), ("back", deep - 13.0)):
        for n in range(2):
            x0, x1 = -half + half * n, half * n
            things.append((f"hedge {row} {n}", planter(x0 + 0.2, x1 - 0.2, y0, y0 + 13.0, chance, blooms=4)))
    x = curb * (half - 1.6)
    things.append(("fence", fence((x, 13.0), (x, deep - 13.0))))
    c, w = curb * 17.5, -curb * 19.0
    setting((c, 40.0), 90.0, (("a", TALKS), ("b", LISTENS)), ("sauce", "bread"), things, cast)
    setting((w, 40.0), 90.0, (None, ("c", SIPS)), (None, "lettuce"), things, cast, 0.4)
    setting((c, 97.0), 90.0, (("d", EATS), ("e", TALKS)), ("tomato", "carrot"), things, cast, 2.2)
    things.append(("desk", desk((w - curb * 6.0, 112.0), -90.0)))
    cast.append((waiter((w + curb * 6.0, 94.0), -90.0), SERVES, WAITS, 0.2))
    return things, cast


# ---------------------------------------------------------------- the pictures ---


def with_seller(half, deep, *takes):
    return stall(half, deep), [(seller(*takes), SELLER, SELLS, 0.0)]


PLACES = {  # how each is built, its canvas, the ground point on it, and the ground it covers in units
    "stall_across": (lambda: with_seller(62.0, 109.0, 6.0, "lettuce", 2.4), (136, 128), (68, 122), (124.0, 109.0)),
    "stall_up": (lambda: with_seller(39.0, 109.0, 6.0, "tomato", 1.8), (90, 128), (45, 122), (78.0, 109.0)),
    "tables_upper": (lambda: tables_across(-1), (170, 118), (85, 112), (158.0, 109.0)),
    "tables_lower": (lambda: tables_across(1), (170, 118), (85, 112), (158.0, 109.0)),
    "tables_right": (lambda: tables_up(-1), (90, 132), (45, 126), (78.0, 138.0)),
    "tables_left": (lambda: tables_up(1), (90, 132), (45, 126), (78.0, 138.0)),
}
SHADOW_MORE = (48, 34)  # how much wider and deeper the shadow's canvas is, to the left and below
STEP = 0.1  # seconds between two pictures of somebody who moves
LOOP = 8.0


BLINKS = (0.6, 5.0)  # when somebody whose pose holds shuts their eyes for one step


def held_at(poses, does, late, when):
    """The pose of somebody at a time, on the way from one to the next eased at both ends."""
    when = round((when + late) % LOOP, 3)
    for (name, start), (then, end) in zip(does, does[1:], strict=False):
        if start <= when < end:
            if name == then:
                blinks = any(blink - 0.01 <= when < blink + STEP - 0.01 for blink in BLINKS)
                return poses[name] | ({"shut": 1} if blinks else {})
            share = (when - start) / (end - start)
            share = share * share * (3.0 - 2.0 * share)
            one, other = poses[name], poses[then]
            keys = {"look": 0.0}
            whole = {**keys, **{k: v for k, v in one.items() if k in ("hips", "lean", "sits", "roll", "tilt", "legs", "arms", "look")}}
            end_of = {**keys, **{k: v for k, v in other.items() if k in whole}}
            made = people.blended(whole, end_of, share)
            return made | {k: 1 for k in ("glass", "fork", "fruit") if one.get(k)}
    return poses[does[-1][0]]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=list(PLACES), help="these places alone")
    parser.add_argument("--steps", action="store_true", help="also every step of everybody who moves")
    parser.add_argument("--quick", action="store_true", help="the place with everybody at rest alone")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    for name in options.only or PLACES:
        build, canvas, anchor, ground = PLACES[name]
        things, cast = build()
        stage = scene.Stage(things, canvas, anchor, options.out / f"_{name}.png")
        rest = [(one, held_at(poses, does, late, 0.0)) for one, poses, does, late in cast]
        stage.struck(rest)
        whole = stage.picture()
        edges = [whole[0, :, 3], whole[-1, :, 3], whole[:, 0, 3], whole[:, -1, 3]]
        if any(edge.any() for edge in edges):
            print(f"{name} runs over its canvas", [round(float(edge.sum()), 1) for edge in edges])
        scene.save(options.out / f"{name}.png", whole)
        print("made", name, flush=True)
        if options.quick:
            continue
        notes = {"canvas": canvas, "anchor": anchor, "ground": [ground[0], round(ground[1] * S, 1)], "loop": LOOP, "people": {}}
        wide, low = SHADOW_MORE
        scene.walker.CANVAS, scene.walker.ANCHOR = (canvas[0] + wide, canvas[1] + low), (anchor[0] + wide, anchor[1])
        for camera in [thing for thing in bpy.data.objects if thing.type == "CAMERA"]:
            bpy.data.objects.remove(camera)
        stage.scene = scene.walker.set_up(scene.SCALE, 1)
        scene.save(options.out / f"{name}_shadow.png", scene.shadow(stage))
        notes["shadow"] = {"canvas": scene.walker.CANVAS, "anchor": scene.walker.ANCHOR}
        for camera in [thing for thing in bpy.data.objects if thing.type == "CAMERA"]:
            bpy.data.objects.remove(camera)
        scene.walker.CANVAS, scene.walker.ANCHOR = canvas, anchor
        stage.scene = scene.walker.set_up(scene.SCALE, 1)
        stage.struck([])
        scene.save(options.out / f"{name}_empty.png", stage.picture())
        if options.steps:
            steps(stage, name, cast, rest, canvas, anchor, notes, options.out)
        (options.out / f"{name}.json").write_text(json.dumps(notes, indent=1) + "\n", encoding="utf-8")


def steps(stage, name, cast, rest, canvas, anchor, notes, out):
    """One picture of each step of everybody, the others at rest: the part of the canvas round that person.
    A picture that is there already is kept, so a run that was stopped goes on where it was."""
    for number, (one, poses, does, late) in enumerate(cast):
        x, y = anchor[0] + one.at[0], anchor[1] - one.at[1] * S
        box = (max(0, round(x) - 20), max(0, round(y) - 44), min(canvas[0], round(x) + 20), min(canvas[1], round(y) + 12))
        seen, order = {}, []
        for n in range(round(LOOP / STEP)):
            how = held_at(poses, does, late, n * STEP)
            key = json.dumps(how, sort_keys=True)
            if key not in seen:
                seen[key] = len(seen)
                path = out / f"{name}_{number}_{seen[key]:02d}.png"
                if not path.exists():
                    stage.struck([(who, how if who is one else still) for who, still in rest])
                    scene.save(path, stage.picture(box))
            order.append(seen[key])
        notes["people"][number] = {"who": one.name, "box": box, "order": order}
        print(name, one.name, len(seen), "pictures", flush=True)


main()
