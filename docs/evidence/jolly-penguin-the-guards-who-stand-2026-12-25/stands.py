"""Renders the policeman, the guard or the robber standing with a small motion: a breath, the weight on either leg, the head
turned a little, and the policeman's blink.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python stands.py -- --man guard --out DIR

Each man is rendered by the script that made his standing picture (`render.py` of quiet-puffin's three folders "in game"),
which is run from its own folder: the model, the camera, the light, the canvas and the checks are that script's. Only the
pose is this one's, worked out from his standing one.

It writes `<man>/stand<pose>_<way>.png`, where the pose is made of these words in this order:

- `_on_left`, `_on_right`: the weight on that leg of his, nothing for both. Not where he is seen from the side, since his
  hips go away from the viewer there and nothing shows;
- `_out`: the breath let out, his chest, arms and head a pixel lower;
- `_looks_left`, `_looks_right`: his head turned to that side of his, his body and his feet as they are. Not the robber's,
  who faces her while he waits;
- `_blinks`: his eyes shut. Only the policeman's, since the guard's visor and the robber's hood show no eye.

`stand_<way>.png` itself is rendered too and has to be the picture the game has, given by `--game`. No foot moves in any
pose. `stands_<man>.json` says how many pictures there are and how many of a picture's pixels each motion changes.
"""

import argparse
import importlib.util
import json
import shutil
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WEIGHTS = {"": 0.0, "_on_left": 1.0, "_on_right": -1.0}
BREATHS = {"": 0.0, "_out": 1.0}
# How far his head turns to either side, in degrees.
TURN = 28.0
LOOKS = {"": 0.0, "_looks_left": TURN, "_looks_right": -TURN}
OTHER_SIDE = {"_on_left": "_on_right", "_on_right": "_on_left", "_looks_left": "_looks_right", "_looks_right": "_looks_left"}
# How far the hips go to the side with the weight on one leg, how far they sink at least, and how they and the shoulders
# tilt: the crowd's walkers' (`stands.py` in jolly-penguin-walkers-who-stand-2026-12-22).
SWAY, SINK, ROLL, TILT = 1.3, 0.4, 4.0, -3.0
STANDS = {"policeman": "waiting", "guard": "standing", "robber": "waiting"}


def script(folder):
    spec = importlib.util.spec_from_file_location(folder.replace("-", "_"), EVIDENCE / folder / "render.py")
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


def moved(man, stance, sway, breath):
    """The stance with the weight on one leg and the breath let out: both feet are where they were."""
    Move, turn = man.Move, man.turn
    pelvis, chest = stance["pelvis"], stance["chest"]
    top = np.array((0.0, 0.0, stance["hips"]))
    longest = man.THIGH + man.SHIN - 0.03
    sink = 0.0
    if sway:
        sink = SINK
        while True:
            shift = Move(to=(0.0, SWAY * sway, -sink)) @ Move.about(top, turn("X", ROLL * sway))
            if max(np.linalg.norm(stance[n]["ankle"] - shift @ stance[n]["hip"]) for n in "LR") <= longest:
                break
            sink += 0.02
    else:
        shift = Move()
    waist = pelvis @ np.array((0.0, 0.0, man.WAIST))
    up_there = Move(to=shift @ waist - waist - (0.0, 0.0, breath / man.UPRIGHT)) @ Move.about(waist, turn("X", TILT * sway))
    nape = chest @ np.array((-0.4, 0.0, man.NAPE))
    made = stance | {
        "pelvis": shift @ pelvis,
        "chest": up_there @ chest,
        "head": Move(to=up_there @ nape - nape) @ stance["head"],
        "hips": stance["hips"] - sink,
    }
    if "baton" in stance:
        made["baton"] = tuple(shift @ np.asarray(end) for end in stance["baton"])
    for name in "LR":
        limb = stance[name]
        hip = shift @ limb["hip"]
        hangs = up_there @ limb["shoulder"] - limb["shoulder"]
        made[name] = limb | {
            "hip": hip,
            "knee": man.bent(hip, limb["ankle"], man.THIGH, man.SHIN, (1.0, 0.0, 0.0)) if sway else limb["knee"],
            "root": up_there @ limb["root"],
        }
        made[name] |= {joint: limb[joint] + hangs for joint in ("shoulder", "elbow", "hand")}
    return made


def poses(name, view, blinks):
    """The words of every pose he is rendered in, seen from `view`."""
    side = view.startswith("side")
    weights = [""] if side else list(WEIGHTS)
    if blinks:
        return [] if view.startswith("back") else [(weight, breath, "") for weight in weights for breath in BREATHS]
    looks = [""] if name == "robber" else list(LOOKS)
    return [(weight, breath, look) for weight in weights for breath in BREATHS for look in looks]


def mirrored(words):
    return tuple(OTHER_SIDE.get(word, word) for word in words)


def stance_of(name, model, man, view, words):
    weight, breath, look = words
    stands = model.stand if name == "guard" else man.stand
    stance = moved(man, stands(model.posed(STANDS[name], view)), WEIGHTS[weight], BREATHS[breath])
    stance = model.steadied(stance, view) if name == "robber" else man.steadied(stance, view)
    # Turned after his head is laid on whole pixels, so that it turns where it is.
    return stance | {"head": stance["head"] @ man.Move.about(man.SKULL, man.turn("Z", LOOKS[look]))}


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="stands.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--man", choices=list(STANDS), required=True, help="which of the three")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--game", type=Path, help="art/illustrated, to compare his plain standing picture with the game's")
    options = parser.parse_args(given)
    name, out = options.man, options.out.resolve()
    work = out / f"work-{name}"
    walks = script("leafy-stork-men-walk-in-32-2026-12-21")
    report = {"pictures": 0, "pixels changed, at least and at most": {}}
    (out / name).mkdir(parents=True, exist_ok=True)
    plain = {}
    for blinks in (False, True) if name == "policeman" else (False,):
        folder = walks.MEN[name][0]
        his = script(folder)
        man = his.man
        model = {"policeman": man, "guard": getattr(his, "guard", None), "robber": getattr(his, "robber", None)}[name]
        if blinks:
            man.EYE = man.SHADED
        walks.keep_canvases(his, name, folder)
        named = {}
        ways = {way: view for way, view in his.WAYS.items() if poses(name, view, blinks)}
        for way, view in ways.items():
            rows = poses(name, view, blinks)
            if name != "policeman" and view.endswith("_west"):
                # His script lays the eastern picture half the row on, mirrored, over each western one.
                half = len(rows) // 2
                rows = [mirrored(rows[(n + half) % len(rows)]) for n in range(len(rows))]
            named[way] = rows
        if name == "policeman":
            made = {
                way: {f"{n}_{way}": stance_of(name, model, man, ways[way], words) for n, words in enumerate(rows)}
                for way, rows in named.items()
            }
            his.WAYS, his.stances = ways, lambda made=made: made
        else:
            by_view = {ways[way]: rows for way, rows in named.items()}
            his.POSES = {"stand": STANDS[name]}
            model.stances = lambda _pose, view, by_view=by_view, model=model, man=man: [
                stance_of(name, model, man, view, words) for words in by_view[view]
            ]
        shutil.rmtree(work, ignore_errors=True)
        sys.argv = ["render.py", "--", "--out", str(work)]
        his.main()
        for way, rows in named.items():
            for n, words in enumerate(rows):
                numbered = f"{n}_{way}.png" if name == "policeman" else f"stand_{way}_{n}.png"
                source = work / name / numbered
                if not source.exists():
                    continue
                pixels = seen(source)
                if words == ("", "", "") and not blinks:
                    # The picture the game has already: only compared.
                    plain[way] = pixels
                    if options.game and np.abs(pixels - seen(options.game.resolve() / name / f"stand_{way}.png")).max() > 0:
                        raise SystemExit(f"stand_{way}: not the picture the game has")
                    continue
                shutil.copyfile(source, out / name / f"stand{''.join(words)}{'_blinks' if blinks else ''}_{way}.png")
                report["pictures"] += 1
                motion = "blink" if blinks else " ".join(word.strip("_") for word in words if word)
                apart = int((np.abs(pixels - plain[way]).max(axis=2) > 8.0 / 255.0).sum())
                least, most = report["pixels changed, at least and at most"].get(motion, (apart, apart))
                report["pixels changed, at least and at most"][motion] = (min(least, apart), max(most, apart))
        shutil.rmtree(work)
    (out / f"stands_{name}.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


def seen(path):
    """The colors of a picture, each weighted by its alpha, and the alpha."""
    image = bpy.data.images.load(str(path), check_existing=False)
    image.colorspace_settings.name = "Non-Color"
    wide, high = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(high, wide, 4)
    bpy.data.images.remove(image)
    pixels[..., :3] *= pixels[..., 3:]
    return pixels


main()
