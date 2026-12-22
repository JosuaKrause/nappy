"""Cuts what `carrying.py` beside this rendered into the game's pictures: him without the arm that drops the poles, and that
arm on its own, which the game lays over him.

    uv run python cut.py --men DIR --out DIR [--walk art/illustrated/policeman]

The arm goes to the bundle and back while he walks on, so whole pictures of him would be seven for each picture of his walk.
An arm's picture holds what the whole one has that he does not, so that the two laid over each other give the whole one's
pixels back. It writes to `--out`:

- `<right|left>_<way>_<0 to 31, or stand>.png`, him, on the canvas and with the ground point of his other pictures;
- `<right|left>_<way>_<state>_<0 to 31, or stand>.png`, the arm, on the smallest canvas its state needs;
- `hands.json`, from the ground he stands on, in the game's pixels, y down: for each arm's state where its picture's corner
  goes, and for each of its pictures, the standing one last, where the middle of the hand is.

It stops when the two laid over each other miss the whole picture by more than `--least`, and with `--walk` it says how
many pixels of his feet differ from the approved walk's pictures (higher up a hand, the baton or a pole may cover him).
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops

LINES = {"R": "right", "L": "left"}
WAYS = ("north", "east", "south", "west")
STATES = ("empty000", "empty033", "empty067", "empty100", "held067", "held033", "held000")
FRAMES = [*map(str, range(32)), "stand"]
RENDERED_AT = (36, 50)


def read(path):
    return Image.open(path).convert("RGBA")


def arm_of(whole, him):
    """What laid over `him` gives `whole`, and by how much, of 1, it misses it."""
    arm, worst = Image.new("RGBA", whole.size), 0.0
    if not (box := ImageChops.difference(whole, him).getbbox(alpha_only=False)):
        return arm, worst
    wanted, under, onto = whole.load(), him.load(), arm.load()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            want, below = wanted[x, y], under[x, y]
            if want == below:
                continue
            over, his = want[3] / 255.0, below[3] / 255.0
            # Where he is see-through the arm covers as much as makes up the whole picture's alpha, and all of it where he
            # is solid, or where his colour under it is more than the whole one has.
            left = min(max((1.0 - over) / (1.0 - his), 0.0), 1.0) if his < 1.0 else 0.0
            for band in range(3):
                if below[band] and his:
                    left = min(left, want[band] * over / (below[band] * his))
            covers = over - his * left
            if covers <= 0.0:
                worst = max(worst, abs(over - his))
                continue
            made = [round(min((want[band] * over - below[band] * his * left) / covers, 255.0)) for band in range(3)]
            onto[x, y] = (*made, round(covers * 255.0))
            alpha = covers + his * (1.0 - covers)
            worst = max(worst, abs(alpha - over))
            for band in range(3):
                got = made[band] * covers + below[band] * his * (1.0 - covers)
                worst = max(worst, abs(got - want[band] * over) / 255.0)
    return arm, worst


def differing(a, b):
    """How many pixels of two pictures differ by more than two levels, seen or not being the same."""
    return sum(
        max(abs(m * p[3] - n * q[3]) for m, n in zip((*p[:3], 255), (*q[:3], 255), strict=True)) > 510
        for p, q in zip(a.get_flattened_data(), b.get_flattened_data(), strict=True)
    )


def main():
    parser = argparse.ArgumentParser(
        prog="cut.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--men", type=Path, required=True, help="what carrying.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the game's pictures go to")
    parser.add_argument(
        "--walk", type=Path, help="the folder of the policeman's approved pictures, to compare his legs with"
    )
    parser.add_argument("--least", type=float, default=0.2, help="how far off a pixel may be, of 1 (0.2)")
    parser.add_argument("--canvas", default="44,50,22,43", help="his canvas and the ground on it (44,50,22,43)")
    options = parser.parse_args()
    wide, high, x, y = map(int, options.canvas.split(","))
    left, top = RENDERED_AT[0] - x, RENDERED_AT[1] - y
    options.out.mkdir(parents=True, exist_ok=True)
    table, worst, legs, area = {"canvas": [wide, high], "anchor": [x, y], "arms": {}}, 0.0, 0, 0
    for line, side in LINES.items():
        for way in WAYS:
            him = {n: read(options.men / f"{line}_{way}_body_{n}.png") for n in FRAMES}
            hands = json.loads((options.men / f"{line}_{way}.json").read_text())
            for n, pixels in him.items():
                inside = pixels.crop((left, top, left + wide, top + high))
                box = pixels.getchannel("A").getbbox()
                if box[0] < left or box[1] < top or box[2] > left + wide or box[3] > top + high:
                    raise SystemExit(f"{side}_{way}_{n}: he does not fit {wide}x{high}")
                inside.save(options.out / f"{side}_{way}_{n}.png", optimize=True)
                area += wide * high
                if options.walk:
                    name = f"stand_{way}" if n == "stand" else f"walk_{way}_{n}"
                    walk = read(options.walk / f"{name}.png")
                    low = (0, y - 5, wide, high)
                    legs = max(legs, differing(walk.crop(low), inside.crop(low)))
            for state in STATES:
                arms = {}
                for n in FRAMES:
                    arms[n], off = arm_of(read(options.men / f"{line}_{way}_{state}_{n}.png"), him[n])
                    worst = max(worst, off)
                    if off > options.least:
                        raise SystemExit(f"{side}_{way}_{state}_{n}: misses the whole picture by {off:.3f}")
                boxes = [box for arm in arms.values() if (box := arm.getchannel("A").getbbox())]
                box = (*(min(box[i] for box in boxes) for i in (0, 1)), *(max(box[i] for box in boxes) for i in (2, 3)))
                for n, arm in arms.items():
                    arm.crop(box).save(options.out / f"{side}_{way}_{state}_{n}.png", optimize=True)
                area += (box[2] - box[0]) * (box[3] - box[1]) * len(arms)
                corner = [box[0] - RENDERED_AT[0], box[1] - RENDERED_AT[1]]
                table["arms"][f"{side}_{way}_{state}"] = {"at": corner, "hands": hands[state]}
    lines = json.dumps(table, separators=(",", ":")).replace('"arms":{', '"arms":{\n').replace("]]},", "]]},\n")
    (options.out / "hands.json").write_text(lines + "\n")
    print(f"the arm over him misses the whole picture by {worst:.3f} at most; {area} px in all pictures")
    if options.walk:
        print(
            f"{legs} pixels at most of a picture differ from his approved walk, from his feet up to 5 px over the ground"
        )


if __name__ == "__main__":
    main()
