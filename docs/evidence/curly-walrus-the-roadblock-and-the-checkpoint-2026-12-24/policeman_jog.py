"""Renders the policeman jogging, 8 pictures and 8 long shadows for each of the eight ways he can face.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python policeman_jog.py -- --out DIR

He leaves a roadblock at a jog, as the guard does. The jog is the table `jog.json` of his own model (`policeman.py`,
quiet-puffin), run by the script that made his other pictures (`quiet-puffin-policeman-in-game-2026-12-14/render.py`),
on the canvases the game has him on: 44x50 with the ground at (22, 43), and 49x32 at (35, 6) for the shadow.
"""

import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
FOLDERS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(FOLDERS / "quiet-puffin-policeman-in-game-2026-12-14"))

import render  # noqa: E402

man = render.man
CANVASES = [((44, 50), (22, 43)), ((49, 32), (35, 6))]


def stances():
    """The jog alone, his baton held as in his run."""
    gait = man.Gait(render.MODEL / "jog.json", man.CYCLES["jog"])
    lean = {"mean lean": float(render.np.mean(gait.table["lean"]))}
    made = {}
    for way, view in render.WAYS.items():
        poses = [gait.pose(n, man.FRAMES) | lean | {"baton": man.BATON_RUNNING, "feet": 1.3} for n in range(man.FRAMES)]
        made[way] = {f"jog_{way}_{n}": man.steadied(man.stand(pose), view) for n, pose in enumerate(poses)}
    return made


def canvas_round(boxes, _given=iter(CANVASES)):
    """The canvas the game has, his own first and his shadow's next, once every box fits on it."""
    (wide, high), (x, y) = next(_given)
    left, top = (math.floor(min(box[n] for box in boxes) + 0.02) for n in (0, 1))
    right, bottom = (math.ceil(max(box[n] for box in boxes) - 0.02) for n in (2, 3))
    if left < -x or top < -y or right > wide - x or bottom > high - y:
        raise SystemExit(f"the jog reaches {(left, top, right, bottom)}, off the canvas {(wide, high)} at {(x, y)}")
    return (wide, high), (x, y)


render.stances = stances
render.canvas_round = canvas_round

if __name__ == "__main__":
    render.main()
