"""Makes a street that `height_census.gd` wrote down a crowded one: 80 people and a car each way.

python3 crowd_a_street.py STREET.json REGIONS.json OUT.json [FLOCK.json]

The people are copies of the street's own, put at random (the same each time) where there is no building,
each with its shadow; the cars stand down the avenue, one for each of the eight directions. With
FLOCK.json, another street, its flock of pigeons is over the avenue as well.
"""

import copy
import json
import random
import sys

PEOPLE = 80
VIEWS = [
    ("side", False, 14),
    ("front", False, 27),
    ("back_diagonal", False, 22),
    ("back", False, 27),
    ("side", True, 14),
    ("front_diagonal", True, 22),
    ("back_diagonal", True, 22),
    ("front_diagonal", False, 22),
]


def moved(card: dict, dx: float, dy: float) -> dict:
    card = copy.deepcopy(card)
    card["rect"][0] += dx
    card["rect"][1] += dy
    if "foot" in card:
        card["foot"] += dy
    return card


def main() -> None:
    street_file, regions_file, out = sys.argv[1:4]
    flock_file = sys.argv[4] if len(sys.argv) > 4 else ""
    with open(street_file) as file:
        street = json.load(file)
    with open(regions_file) as file:
        regions = json.load(file)["regions"]
    chance = random.Random(7)
    left, top, wide, tall = street["view"]
    walls = []
    for thing in street["things"]:
        if thing["kind"] == "building":
            rects = [card["rect"] for card in thing["cards"]]
            walls.append(
                (
                    min(r[0] for r in rects) - 8,
                    min(r[1] for r in rects) + 8,
                    max(r[0] + r[2] for r in rects) + 8,
                    max(r[1] + r[3] for r in rects) + 2,
                )
            )
    people = [t for t in street["things"] if t["kind"] == "walker"]
    copies: list[dict] = []
    while len(people) + len(copies) < PEOPLE:
        one = people[len(copies) % len(people)]
        x, y = left + chance.random() * wide, top + chance.random() * tall
        if any(a < x < c and b < y < d for a, b, c, d in walls):
            continue
        middle = one["cards"][0]["rect"][0] + one["cards"][0]["rect"][2] / 2
        dx, dy = x - middle, y - one["row"]
        cards = [moved(card, dx, dy) for card in one["cards"]]
        copies.append({"kind": "walker", "row": y, "cards": cards})
        for shadow in street["shadows"]:
            right = abs(shadow["rect"][0] + 26 - middle) < 0.1
            if right and abs(shadow["rect"][1] + 7 - one["row"]) < 0.1:
                street["shadows"].append(moved(shadow, dx, dy))
                break
    tint = next(t for t in street["things"] if t["kind"] == "car")["cards"][0]["tint"]
    for i, (view, mirrored, south) in enumerate(VIEWS):
        x, y = left + 356 + 32 * (i % 2), top + 30 + 44 * i
        cards = []
        for layer in ("wheels", "body", "trim"):
            source = regions[f"crowd/car_{view}_{layer}"]["rect"]
            rect = [x - source[2] / 2, y + south - source[3], source[2], source[3]]
            card = {"page": "crowd", "source": source, "rect": rect, "foot": y + south, "rises": "map"}
            cards.append(card | {"mirrored": mirrored} | ({"tint": tint} if layer == "body" else {}))
        copies.append({"kind": "car", "row": y, "cards": cards})
    if flock_file:
        with open(flock_file) as file:
            flocks = [t for t in json.load(file)["things"] if "pigeon" in t["kind"]]
        rects = [card["rect"] for card in flocks[0]["cards"]]
        dx = left + wide / 2 - sum(r[0] for r in rects) / len(rects)
        dy = top + tall / 2 - sum(r[1] for r in rects) / len(rects)
        birds = [moved(card, dx, dy) for card in flocks[0]["cards"]]
        copies.append({"kind": flocks[0]["kind"], "row": flocks[0]["row"] + dy, "cards": birds})
    street["things"] += copies
    street["things"].sort(key=lambda thing: thing["row"])
    with open(out, "w") as file:
        json.dump(street, file)


main()
