"""Renders the swings with chains one can see on a floor of rubber.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_swing.py -- --out DIR --card

The model is `square.py`'s of `sandy-penguin-the-streets-furniture-2026-12-19`, rendered by `render.py` of
`sandy-penguin-the-parks-things-as-pictures-2026-12-22`. One thing differs: the chains are bright galvanized steel, where they were
a gray that a rubber floor has too. The shadow is that folder's still, since no shape moves.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-parks-things-as-pictures-2026-12-22"))

import render  # noqa: E402

CHAIN, BRIGHT = "8d9291", "dfe3e0"
plain = render.STANDING["swing"]


def swing(scene):
    tube = scene.tube

    def bright(points, radius, color, *rest):
        tube(points, radius, BRIGHT if color == CHAIN else color, *rest)

    scene.tube = bright
    return plain(scene)


render.STANDING["swing"] = swing

if __name__ == "__main__":
    if "--only" not in sys.argv:
        sys.argv += ["--only", "swing", "--no-shadows"]
    render.main()
