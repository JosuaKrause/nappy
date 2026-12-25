"""The first version's booths (`hut.py` of its folder) with ground left free for the boom beside them: the boom's cabinet and counterweight stand at
one corner of the right booth on a street running up and of the upper one on a street running across, and no sandbag lies where the weight sinks to.
Everything else of the two is the first version's, laid out with its own functions and numbers.
"""

import math

from frame import Frame, bags, without_power
from hut import THINGS as FIRST
from hut import booth, duckboard, rail
from pieces import S, flat


def right(scene, opened):
    """On the sidewalk to the right of a street running up: the stack at the corner toward the road is left out."""
    flat(scene)
    on = Frame(scene)
    rail(on, 27.0, 39.5, 14.0)
    rail(on, -39.5, -27.0, 14.0)
    booth(on, 27.0, -7.0, 40.0, 1, opened)
    duckboard(on, -13.0, 13.0, -32.0 / S + 3.0, -20.0)
    bags(Frame(scene, (27.0, 0.0, 0.0), math.pi / 2), -32.0 / S + 1.0, -14.0, 0.0, 3, 22, rows=1, long=11.5, deep=10.0)


def upper(scene, opened):
    """On the upper sidewalk of a street running across: the stack before the guard's place is one row deep, the one away from the boom."""
    flat(scene)
    booth(Frame(scene, (-10.0, 0.0, 0.0)), 21.0, -8.0, 32.0 / S - 1.0, -1, opened, narrow=True)
    bags(Frame(scene, (-26.0, 0.0, 0.0), math.pi / 2), -34.0 / S, -16.0, 0.0, 4, 31, rows=1, long=11.5, deep=10.0)
    bags(Frame(scene, (27.5, 0.0, 0.0), math.pi / 2), -33.0 / S, -21.0, 0.0, 3, 41, rows=1, long=11.5, deep=9.0)
    bags(Frame(scene, (23.0, 0.0, 0.0), math.pi / 2), 21.0, 33.0 / S, 0.0, 3, 42, rows=2, long=11.5, deep=9.0)
    duckboard(Frame(scene, (22.0, 0.0, 0.0)), -9.0, 9.0, -12.0, 12.0)


OURS = {
    "hut_right": lambda scene: right(scene, False), "hut_right_open": lambda scene: right(scene, True),
    "hut_upper": lambda scene: upper(scene, False), "hut_upper_open": lambda scene: upper(scene, True),
}  # fmt: skip
THINGS = FIRST | OURS | {f"{name}_dark": without_power(build) for name, build in OURS.items()}
