#!/usr/bin/env python3
"""Compares what is drawn in two recorded walks as somebody who looks at the picture sees it.

    game/recordings/steps/seen.py OLD NEW [--step N]

Both have to hold `drawn` and `camera` whole in the steps to compare: `record.sh FILE NAME --whole 1-1201 ...` for the
old game, `tools/game.sh steps play OLD NEW --whole 1-1201` for the new one. Of each step the things are held against
each other whatever their order, and the order apart. What is left out has a name, and no other difference is passed
over:

  outside       what lies outside the picture: the old game's list reaches a tile further than the new one's
  own time      who sits, stands and plays in a park: the old game's figures live only while their ground is loaded, the
                new one's all day
  shade         the shade on a roof, which the new painter lays in pieces: the outlines among what stands that are of
                the shade's own black. An outline of any other color is compared, a rifle's flash among them
  text's corner how far across the screen the words of a meter's number, of `home` and of a distance begin, which
                alone is left out: the old list says where the box of a right-aligned or centered word begins, the new
                one where the word does, half a px beside it for a line of an odd width. What they say, their height
                and their color are compared
  turn          a whole turn more: a sign turned by three quarters one way is the one turned by a quarter the other way
  redraw        a place less than 0.3 px off: the old game draws a figure anew only where its picture changes

  --step N      also prints what differs in that step. Without it the first of each kind is named.

Ends with 0 where nothing else differs in any step, 1 where something does, 2 where it is not asked rightly.
"""

import argparse
import math
import re
import struct
import sys
from collections import Counter
from pathlib import Path

WIDTHS = {"f32": "f", "f64": "d", "i32": "i", "u32": "I", "u8": "B", "word": "I"}
OF_THE_PARK = (
    "illustrated/park-people/",
    "illustrated/park-swings/",
    "illustrated/park-benches/sitter_",
    "illustrated/long-shadows/swings_",
    "illustrated/long-shadows/park_",
    "illustrated/long-shadows/bench_",
)
SHADOWS, STANDING, SCREEN = 6, 7, 12
# The tint of the houses' shade as `drawn` says it: black at 0.22 of full strength.
SHADE = 0x38000000
REDRAWN = 0.3
HALF_A_PX = 0.5
A_HUNDREDTH = 0.0101
ACROSS, TURNED, TINT = 6, 10, 13
VIEW = (640.0, 360.0)

type Thing = tuple[str | float | int, ...]
type Step = dict[str, list[Thing]]


def read(path: Path) -> dict[int, Step]:
    """The groups that are whole, by step."""
    data = path.read_bytes()
    if data[:4] != b"NWLK":
        raise ValueError(f"{path} is no recorded walk")
    size = struct.unpack_from("<I", data, 8)[0]
    at = 12 + size
    rows = [line.split("\t") for line in data[12:at].decode().split("\n")]
    groups = [(row[1], [quantity.rsplit(":", 1)[1] for quantity in row[2:]]) for row in rows if row[0] == "group"]
    words: dict[int, str] = {}
    steps: dict[int, Step] = {}
    while data[at : at + 1] != b"E":
        kind = data[at : at + 1]
        at += 1
        if kind == b"W":
            number, long = struct.unpack_from("<IH", data, at)
            words[number] = data[at + 6 : at + 6 + long].decode()
            at += 6 + long
            continue
        number = struct.unpack_from("<I", data, at)[0]
        at += 4
        step: Step = {}
        for name, widths in groups:
            kept = data[at]
            at += 1
            if kept == 2:
                continue
            many = struct.unpack_from("<I", data, at)[0]
            at += 4
            if kept != 1:
                at += 8 if kept == 0 else 10 * many
                continue
            form = struct.Struct("<" + "".join(WIDTHS[width] for width in widths))
            things = [form.unpack_from(data, at + form.size * thing) for thing in range(many)]
            at += form.size * many
            step[name] = [
                tuple(words[value] if width == "word" else value for value, width in zip(thing, widths, strict=True))
                for thing in things
            ]
        steps[number] = step
    return steps


def is_left_out(thing: Thing) -> bool:
    name, layer = str(thing[0]), thing[5]
    if name.startswith(OF_THE_PARK):
        return True
    return name == "outline" and layer == STANDING and thing[TINT] == SHADE


def without_its_corner(thing: Thing) -> Thing:
    """A number's words with no say on where across the screen they begin: all else of them is compared."""
    if thing[5] != SCREEN or re.fullmatch(r" *\d+( m)?|home", str(thing[0])) is None:
        return thing
    return (*thing[:ACROSS], 0.0, *thing[ACROSS + 1 :])


def seen(step: Step) -> list[Thing]:
    """What of `drawn` is in the picture and is compared, places rounded to a hundredth."""
    camera = step["camera"][0]
    left, top = float(camera[0]) - VIEW[0] / 2, float(camera[1]) - VIEW[1] / 2
    shown: list[Thing] = []
    for thing in step["drawn"]:
        x, y, width, height = (float(value) for value in thing[6:10])
        is_outside = x >= left + VIEW[0] or y >= top + VIEW[1] or x + width <= left or y + height <= top
        if (thing[5] != SCREEN and is_outside) or is_left_out(thing):
            continue
        same_turn = float(thing[TURNED]) % math.tau
        turned = 0.0 if math.isclose(same_turn, math.tau) else same_turn
        said = without_its_corner((*thing[:TURNED], turned, *thing[TURNED + 1 :]))
        # A zero is a zero, whatever its sign.
        shown.append(tuple(round(value, 2) + 0.0 if isinstance(value, float) else value for value in said))
    return shown


def is_redrawn(one: Thing, two: Thing) -> bool:
    if one[:6] != two[:6] or one[TURNED:] != two[TURNED:]:
        return False
    # A size is rounded like a place: one that lies between two hundredths can go up in the one and down in the other.
    if any(abs(float(one[at]) - float(two[at])) > A_HUNDREDTH for at in (8, 9)):
        return False
    is_a_line = one[5] == SCREEN and " " in str(one[0])
    beside = HALF_A_PX if is_a_line else REDRAWN
    return all(abs(float(one[at]) - float(two[at])) <= beside for at in (6, 7))


def differs(old: list[Thing], new: list[Thing]) -> tuple[list[Thing], list[Thing]]:
    """What only the old and what only the new game has."""
    of_the_old, of_the_new = Counter(old), Counter(new)
    missing = list((of_the_old - of_the_new).elements())
    extra = list((of_the_new - of_the_old).elements())
    for thing in list(missing):
        beside = next((other for other in extra if is_redrawn(thing, other)), None)
        if beside is not None:
            missing.remove(thing)
            extra.remove(beside)
    return missing, extra


def order_of(things: list[Thing]) -> list[str]:
    # Every flat shadow is one color, so which of two lies on the other shows nowhere.
    return [str(thing[0]) for thing in things if thing[5] != SHADOWS]


def main() -> int:
    about = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter, usage=argparse.SUPPRESS
    )
    about.add_argument("old", type=Path, help=argparse.SUPPRESS)
    about.add_argument("new", type=Path, help=argparse.SUPPRESS)
    about.add_argument("--step", type=int, help=argparse.SUPPRESS)
    asked = about.parse_args()
    try:
        old, new = read(asked.old), read(asked.new)
    except (OSError, ValueError, IndexError, struct.error) as why:
        print(f"seen.py: {why}", file=sys.stderr)
        return 2
    both = [step for step in old if all("drawn" in walk.get(step, {}) for walk in (old, new))]
    if not both:
        print("seen.py: no step has `drawn` whole in both", file=sys.stderr)
        return 2
    other, named = 0, dict[tuple[str, str], tuple[list[int], Thing]]()
    in_another_order: list[int] = []
    for step in both:
        shown = seen(old[step]), seen(new[step])
        missing, extra = differs(*shown)
        for who, things in (("the old game alone", missing), ("the new game alone", extra)):
            for thing in things:
                steps, _ = named.setdefault((who, str(thing[0])), ([], thing[5:]))
                steps.append(step)
                if step == asked.step:
                    print(f"{who}: {thing}")
        if missing or extra:
            other += 1
        elif order_of(shown[0]) != order_of(shown[1]):
            in_another_order.append(step)
    print(f"{len(both)} steps, {len(both) - other} the same as they are seen")
    print(f"in another order, flat shadows aside: {len(in_another_order)} {in_another_order[:20]}")
    for (who, name), (steps, where) in named.items():
        print(f"  {who}: {name}, in {len(set(steps))} steps, first in step {steps[0]}: {where}")
    return 1 if other else 0


if __name__ == "__main__":
    sys.exit(main())
