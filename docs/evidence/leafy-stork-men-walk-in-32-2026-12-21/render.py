"""Renders the policeman, the guard or the robber walking in 32 pictures to a cycle of two steps, and the shadow of each.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render.py -- --man policeman --out DIR

Each man is rendered by the script that made his 8 pictures (`render.py` of quiet-puffin's three folders "in game"), which
is run from its own folder and asked for his walks alone, in 32 pictures: the model, the camera, the checks and the files'
names are that script's, and every fourth picture is one of its own. The policeman and the guard walk alone and holding
somebody, the robber walks off and comes at her slowly. **The canvases are the ones his 8 pictures have**, read from the
`pictures.json` beside that script; it stops when a picture does not fit them.

It writes `<man>/<pose>_<way>_<0 to 31>.png` and `long-shadows/<man>_<pose>_<way>_<0 to 15>.png`, the shadow of every second
picture (`--shadows 32` keeps them all), and `feet_<man>.json`: for each
way he faces and each picture, where on the ground each standing foot is, in the game's pixels from the point he stands
over, y down, with the ground one cycle of the walk covers. `--only feet` writes that alone. Two runs at once need a folder
each, since his script renders by way of one file in it.
"""

import argparse
import importlib.util
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
PICTURES, SHADOWS = 32, 16
# The folder of each man's own script, and his walks: the game's name of each, and his model's.
MEN = {
    "policeman": ("quiet-puffin-policeman-in-game-2026-12-14", {"walk": "walk", "hold": "walk"}),
    "guard": ("quiet-puffin-guard-in-game-2026-12-15", {"walk": "walk", "hold": "leading"}),
    "robber": ("quiet-puffin-robber-in-game-2026-12-15", {"walk": "walk", "creep": "creep"}),
}


def his_script(folder):
    spec = importlib.util.spec_from_file_location("his_render", EVIDENCE / folder / "render.py")
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


def ask_for_walks(his, name, walks):
    """Has his script make his walks alone, in `PICTURES`."""
    his.man.FRAMES = PICTURES
    if name == "policeman":
        his.STILL, his.STRIDES = {}, tuple(walks)
        return
    model = his.guard if name == "guard" else his.robber
    model.FRAMES = PICTURES
    his.POSES = walks


def keep_canvases(his, name, folder):
    """Has his script lay every picture on the canvas his 8 have: his own first, then his shadows'."""
    kept = json.loads((EVIDENCE / folder / "pictures.json").read_text())
    left = [kept[name], kept["long-shadows"]]

    def fixed(needs):
        def canvas_of(boxes):
            (wide, high), (x, y) = needs(boxes)
            canvas, anchor = left[0]["canvas"], left.pop(0)["anchor"]
            if x > anchor[0] or y > anchor[1] or wide - x > canvas[0] - anchor[0] or high - y > canvas[1] - anchor[1]:
                raise SystemExit(f"{name}: a walk needs {(wide, high)} round {(x, y)} and has {canvas} round {anchor}")
            return tuple(canvas), tuple(anchor)

        return canvas_of

    his.canvas_round, his.man.whole = fixed(his.canvas_round), fixed(his.man.whole)


def find_feet(his, name, walks):
    """Where each standing foot is in each picture, from the poses the pictures are rendered from."""
    man, told = his.man, {}
    for pose in walks:
        table = "sprint" if pose == "sprint" else "walk"
        gait = man.Gait(man.Path(man.__file__).parent / f"{table}.json", man.CYCLES[table])
        wide = {"creep": 3.4, "sprint": 1.3}.get(pose, gait.table.get("feet_wide", man.FEET_WIDE))
        told[pose] = {"cycle": gait.cycle, "ways": {}}
        for way, view in his.WAYS.items():
            facing, rows = man.turn("Z", man.VIEWS[view]), []
            for frame in range(PICTURES):
                row = {}
                for foot, side in (("L", 1.0), ("R", -1.0)):
                    leg = gait.pose(frame, PICTURES)[foot]["leg"]
                    if "ball" in leg:
                        x, y, _z = facing @ (leg["ball"], side * wide, 0.0)
                        row[foot] = [round(float(x), 4), round(float(-y * man.DOWN), 4)]
                rows.append(row)
            told[pose]["ways"][way] = rows
    return told


def thin_shadows(folder, name, walks, kept):
    """Keeps `kept` of a walk's shadows, evenly spaced, and numbers them from 0."""
    step = PICTURES // kept
    # The folder may hold what his own script made besides: his other gaits, and poses with no number.
    shadows = [path for walk in walks for path in folder.glob(f"{name}_{walk}_*_*.png")]
    for path in sorted(shadows, key=lambda path: int(path.stem.rsplit("_", 1)[1])):
        base, number = path.stem.rsplit("_", 1)
        if int(number) % step:
            path.unlink()
        else:
            path.rename(folder / f"{base}_{int(number) // step}.png")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--man", choices=list(MEN), required=True, help="which of the three")
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--run", action="store_true", help="his run in the place of his walks, to compare")
    parser.add_argument("--shadows", type=int, choices=[8, 16, 32], default=SHADOWS, help="of a walk (16)")
    parser.add_argument("--only", choices=["pictures", "feet"], help="one of the two alone")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    folder, walks = MEN[options.man]
    if options.run:
        walks = {"sprint": "sprint"}
    his = his_script(folder)
    ask_for_walks(his, options.man, walks)
    if options.only != "pictures":
        (out / f"feet_{options.man}.json").write_text(json.dumps(find_feet(his, options.man, walks)) + "\n")
    if options.only != "feet":
        keep_canvases(his, options.man, folder)
        sys.argv = ["render.py", "--", "--out", str(out)]
        his.main()
        thin_shadows(out / "long-shadows", options.man, walks, options.shadows)


if __name__ == "__main__":
    main()
