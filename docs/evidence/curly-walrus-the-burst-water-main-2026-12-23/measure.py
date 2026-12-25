"""Measures how far along the street water main B reaches, in pixels of the game from the middle of it, for the body it is to get.

    blender --background --factory-startup --python-exit-code 1 --python measure.py
"""

import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import breaks  # noqa: E402
from pieces import S, Scene  # noqa: E402


def main():
    for name, street in breaks.STREETS.items():
        # On the picture a street running up counts from above, and its `u` from below.
        px = 1.0 if street.runs == "across" else -S
        scene = Scene()
        breaks.ground_b(scene, street)
        points = np.array([street.back(x, y) for part, _faces in scene.parts.values() for x, y, z in part if z > 0])
        flood = breaks.flood_b(street)
        u, v = np.meshgrid(np.arange(-300.0, 300.0, 1.0), np.arange(-street.wall + 1, street.wall - 1, 2.0))
        reach = flood.reach(u, v)
        cones = np.array(breaks.cone_spots(street, flood))
        high = "right" if street.runs == "up" else "upper"
        low = "left" if street.runs == "up" else "lower"
        for zone, a, b in ((f"{high} sidewalk", street.curb, street.wall), ("road", -street.curb, street.curb), (f"{low} sidewalk", -street.wall, -street.curb)):
            row = []
            here = (points[:, 1] >= a - 0.5) & (points[:, 1] <= b + 0.5)
            wet = reach[(v >= a) & (v <= b)], u[(v >= a) & (v <= b)]
            row.append(("broken ground", points[here, 0]))
            row.append(("water one cannot see through", wet[1][wet[0] > 24]))
            row.append(("all water", wet[1][wet[0] > 0]))
            row.append(("cones", cones[(cones[:, 1] >= a) & (cones[:, 1] <= b), 0]))
            text = ", ".join(f"{what} {min(us * px):.0f} to {max(us * px):.0f}" for what, us in row if len(us))
            print(f"MEASURED {name}, {zone}: {text}", flush=True)


if __name__ == "__main__":
    main()
