"""Renders every picture of the dogs and of the man who walks one, their long shadows, and where the leash holds in each.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only FAMILY[:POSE] ...]

`FAMILY` is `man` or a breed of `dog.py`. It writes `raw/<family>/<pose>_<way>_<n>.png`, `raw/shadows/<family>_<pose>_<way>_<n>.png`
and `raw/<family>_<pose>.json`, all on one wide canvas; `pack.py` cuts them to the game's canvases and makes the table. A
picture that is there already is not rendered again without `--again`. `--stills` renders the first picture of each pose alone,
and `--large DIR` keeps every picture eight times as large as well, which the game never shows.

The dogs are the same on both sides, so their western pictures are the eastern ones mirrored; `--check-mirror` prints how far a
mirrored picture is from the true one. `--check-pace` renders nothing and prints how far a standing paw or shoe moves over the
map in each gait and way when the game shows the picture the ground covered asks for. The man holds the leash in his right hand and is rendered in all eight ways.
"""

import argparse
import json
import sys
import tempfile
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import dog  # noqa: E402
import man  # noqa: E402
import shapes  # noqa: E402

CANVAS, ANCHOR = (76, 72), (38, 46)
EAST = ("east", "south-east", "south", "north-east", "north")
AROUND = (90.0, 67.5, 45.0, 22.5, 0.0, -22.5, -45.0, -67.5, -90.0)  # the headings of a turn, against the clock from east
TURNS = [heading for heading in AROUND]

# Each family's poses: how many pictures, and of how many of them the shadow is rendered.
POSES = {
    "man": {"walks": (32, 16), "braced": (8, 1), "stands": (4, 1)},
    "walked": {"walk": (32, 16), "walk_bark": (32, 0), "stands": (8, 1), "looks": (4, 0), "sniffs": (8, 1), "barks": (2, 0), "turn_left": (2, 0), "turn_right": (2, 0)},
    "loose": {"gallop": (24, 12), "gallop_bark": (24, 0), "stands": (8, 1), "looks": (4, 0), "sniffs": (8, 1), "barks": (2, 0)},
    "charging": {"sits": (8, 1), "rises": (6, 3), "alert": (8, 1), "alert_bark": (2, 0), "gallop": (24, 12), "trot": (24, 12), "turn_left": (2, 0), "turn_right": (2, 0)},
}  # fmt: skip


def pose_of(family, pose, n, count):
    """The pose of a dog in picture `n`."""
    at = n / count
    gait, _, bark = pose.partition("_")
    if gait in dog.GAITS:
        return dog.moving(family, gait, at, 1.0 if bark else 0.0)
    if pose == "barks":
        return dog.still(family, "barks", (n + 1) / count)
    if pose == "rises":
        return dog.still(family, "rises", (n + 1) / (count + 1))
    if pose == "alert_bark":
        made = dog.still(family, "alert", 0.0)
        dog.barking(made, (n + 1) / count)
        return made
    if gait == "turn":
        made = dog.still(family, "turns", at)
        if bark == "right":
            mirrored = {"fl": "fr", "fr": "fl", "hl": "hr", "hr": "hl"}
            made["yaw"], made["bend"] = -made["yaw"], -made["bend"]
            made["paws"] = {mirrored[leg]: (x, z, slant, -aside) for leg, (x, z, slant, aside) in made["paws"].items()}
        return made
    return dog.still(family, pose, at)


def figure(family, pose, n, count, way):
    """The figure of a picture, and the point of it the leash is held at or tied to."""
    if family == "man":
        made = man.Man(pose, n / count, way)
        return made, made.hand
    made = dog.Dog(family, dog.coming_at_her(family, pose, pose_of(family, pose, n, count), way, (n + 1) / (count + 1)), way)
    return made, made.collar


def named(way):
    return way if isinstance(way, str) else f"{way:+06.1f}"


def main():
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", action="append", help="a family, or one pose of it as family:pose (repeatable)")
    parser.add_argument("--stills", action="store_true", help="the first picture and shadow of each pose alone")
    parser.add_argument("--large", type=Path, help="a folder for the same pictures eight times as large")
    parser.add_argument("--again", action="store_true", help="render what is there already too")
    parser.add_argument("--way", action="append", help="one way of those rendered (repeatable)")
    parser.add_argument("--no-shadows", action="store_true", help="the pictures alone")
    parser.add_argument("--check-mirror", action="store_true", help="compare the mirrored western pictures instead")
    parser.add_argument("--check-pace", action="store_true", help="measure how far a standing foot slides instead")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    raw = options.out.resolve() / "raw"
    studio = shapes.Studio(CANVAS, ANCHOR)
    if options.check_pace:
        check_pace()
        return
    if options.check_mirror:
        check_mirror(studio, raw)
        return
    (raw / "shadows").mkdir(parents=True, exist_ok=True)
    scratch = Path(tempfile.mkdtemp()) / "pass.png"
    for family, poses in POSES.items():
        for pose, (count, shadows) in poses.items():
            if options.only and not {family, f"{family}:{pose}"} & set(options.only):
                continue
            (raw / family).mkdir(parents=True, exist_ok=True)
            turning = pose.startswith("turn")
            ways = TURNS if turning else list(shapes.WAYS) if family == "man" else EAST
            told = {"pictures": count, "shadows": shadows, "leash": {}}
            for way in ways:
                held = []
                if options.way and named(way) not in options.way:
                    continue
                for n in range(1 if options.stills else count):
                    path = raw / family / f"{pose}_{named(way)}_{n:02d}.png"
                    made, leash = figure(family, pose, n, count, way)
                    held.append([round(c, 2) for c in shapes.seen_at(leash, way)])
                    if path.exists() and not options.again:
                        continue
                    skins = made.skins()
                    if options.large:
                        options.large.mkdir(parents=True, exist_ok=True)
                        small, large = studio.picture(skins, way, scratch, 8)
                        shapes.walker.save(options.large.resolve() / f"{family}_{pose}_{named(way)}_{n:02d}.png", large)
                    else:
                        small = studio.picture(skins, way, scratch)
                    shapes.walker.save(path, small)
                told["leash"][named(way)] = held
            if shadows and not options.no_shadows:
                for way in shapes.WAYS:
                    if options.way and way not in options.way:
                        continue
                    for k in range(1 if options.stills else shadows):
                        path = raw / "shadows" / f"{family}_{pose}_{way}_{k:02d}.png"
                        if path.exists() and not options.again:
                            continue
                        made, _leash = figure(family, pose, k * count // shadows, count, way)
                        shapes.walker.save(path, studio.shadow(made.skins(), way, scratch))
            if family != "man" and pose.partition("_")[0] in dog.GAITS:
                told["cycle"] = round(dog.cycle_of(family, pose.partition("_")[0]), 3)
            elif pose == "walks":
                told["cycle"] = round(man.CYCLE, 3)
            (raw / f"{family}_{pose}.json").write_text(json.dumps(told) + "\n")
            print(f"done: {family} {pose}", flush=True)


def check_pace():
    """Walks each figure two cycles over the map in steps of a sixth of a pixel, in the picture the game would show, and says
    how far from where it came down a standing foot is seen at most."""
    for family, poses in POSES.items():
        for pose, (count, _shadows) in poses.items():
            gait = pose if family != "man" else "walks"
            if (family == "man" and pose != "walks") or (family != "man" and gait not in dog.GAITS):
                continue
            pictures = [standing(family, gait, n / count) for n in range(count)]
            for way in ("east", "south-east", "south", "north"):
                cycle = (man.CYCLE if family == "man" else dog.cycle_of(family, gait)) * shapes.ground_share(way)
                goes = np.array(shapes.seen_at((1.0, 0.0, 0.0), way))
                goes /= np.linalg.norm(goes)
                worst, down = 0.0, {}
                for sixth in range(int(2 * cycle * 6)):
                    covered = sixth / 6.0
                    told = pictures[int(covered / cycle * count) % count]
                    for foot in ("R", "L", *dog.LEGS):
                        if foot not in told:
                            down.pop(foot, None)
                            continue
                        spot = np.array(shapes.seen_at(told[foot], way)) + goes * covered
                        worst = max(worst, float(np.linalg.norm(spot - down.setdefault(foot, spot))))
                print(f"pace: {family} {gait} {way}: a cycle covers {cycle:.1f} px, a standing foot strays {worst:.2f} px at most", flush=True)


def standing(family, gait, at):
    """Where each foot that stands is in the model, by its name."""
    if family != "man":
        b = dog.BREEDS[family]
        told = dog.GAITS[gait]
        pose = dog.moving(family, gait, at)
        return {leg: (x, dog.LEGS[leg][1] * b["stand"] * pose["narrow"], 0.0) for leg, (x, z, _slant) in pose["paws"].items() if (at - told["down"][leg]) % 1.0 <= told["stands"]}
    moves, _hand = man.bones("walks", at)
    made = {}
    for foot, start in (("R", 0.0), ("L", 0.5)):
        phase = 8.0 * ((at + start) % 1.0)
        if shapes.walker.stands(phase):
            # The end of the sole that is on the ground, less its place along a flat sole, so that a shoe that rolls has one spot.
            end = shapes.walker.HEEL if shapes.walker.told("sole", phase) > 0.0 else shapes.walker.BALL
            at_ground = moves[f"foot.{foot}"] @ man.Vector((end, 0.0, 0.0))
            made[foot] = (at_ground.x - end, at_ground.y, 0.0)
    return made


def check_mirror(studio, raw):
    """How far the mirrored picture is from the dog truly headed west, whose legs are in the other's places."""
    raw.mkdir(parents=True, exist_ok=True)
    swapped = {"fl": "fr", "fr": "fl", "hl": "hr", "hr": "hl"}
    for family, pose in (("walked", "walk"), ("loose", "gallop"), ("charging", "gallop"), ("charging", "alert")):
        count = POSES[family][pose][0]
        for east, west in (("east", "west"), ("south-east", "south-west"), ("north-east", "north-west")):
            most, many = 0.0, 0
            for n in range(0, count, max(1, count // 4)):
                one = pose_of(family, pose, n, count)
                other = {**one, "paws": {swapped[leg]: at for leg, at in one["paws"].items()}, "wag": -one["wag"], "bend": -one["bend"]}
                a = studio.picture(dog.Dog(family, one, east).skins(), east, raw / "pass.png")
                b = studio.picture(dog.Dog(family, other, west).skins(), west, raw / "pass.png")
                # The anchor lies between two pixels, so the mirror is that of the whole canvas.
                apart = np.abs(a[:, ::-1] - b).max(axis=2) * 255.0
                most, many = max(most, float(apart.max())), max(many, int((apart > 8.0).sum()))
            print(f"mirror: {family} {pose} {west}: at most {most:.0f} of 255, {many} pixels over 8 in one picture", flush=True)


if __name__ == "__main__":
    main()
