"""Holds the people of `moves.py`, laid on the empty places as the game lays them, against whole renders of the
same moments.

    uv run --with pillow --with numpy python check.py --moves DIR --whole DIR --empty DIR

`--empty` is the folder with `<place>_empty.png` (`places.py` writes them). Prints, for each place and moment,
how many pixels differ by more than 16 of 255 in a color or in how solid they are, and the largest difference.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

SEEN = 16


def read(path):
    return np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255.0


def over(under, picture, left, top):
    """`picture` laid on `under` as the game's canvas does, on colors that are multiplied by how solid they are."""
    height, width = picture.shape[:2]
    into = under[top : top + height, left : left + width]
    solid = picture[..., 3:4]
    into[...] = picture * [1, 1, 1, 0] * solid + solid * [0, 0, 0, 1] + into * (1.0 - solid)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("moves", "whole", "empty"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    parser.add_argument("--show", type=Path, help="a folder for laid, whole and what differs side by side")
    options = parser.parse_args()
    sets = {notes.stem: json.loads(notes.read_text(encoding="utf-8")) for notes in sorted(options.moves.glob("*.json"))}
    there = [(name, who, one) for name, people in sets.items() for who, one in people.items()]
    for place in sorted({place for *_who, one in there for place in one["middles"]}):
        # Back to front; the waiter of the left sidewalk is a set of his own and stands behind all but one guest.
        people = [(f"{name}_{who}", one) for name, who, one in there if place in one["middles"]]
        people.sort(key=lambda one: one[1]["middles"][place][1] - one[1]["canvas"][1], reverse=True)
        if people:
            said = json.loads((options.empty / f"{place}.json").read_text(encoding="utf-8"))
            x, y = said["anchor"][0], round(said["anchor"][1] - said["ground"][1] / 2.0)
            for path in sorted(options.whole.glob(f"whole_{place}_*.png")):
                step = int(path.stem[-2:])
                made = read(options.empty / f"{place}_empty.png")
                made[..., :3] *= made[..., 3:4]
                for named, one in people:
                    left, top = one["middles"][place]
                    over(
                        made,
                        read(
                            options.moves
                            / f"{named}_{one['order'][(step + one['begins']) % len(one['order'])]:03d}.png"
                        ),
                        round(x - left),
                        y - top,
                    )
                true = read(path)
                true[..., :3] *= true[..., 3:4]
                off = np.abs(made - true).max(axis=2) * 255
                if options.show:
                    options.show.mkdir(parents=True, exist_ok=True)
                    both = [made, true, np.dstack([np.where(off > SEEN, 1.0, 0.0)] * 3 + [np.ones_like(off)])]
                    both = [np.dstack([one[..., :3] + 0.55 * (1.0 - one[..., 3:4]), np.ones_like(off)]) for one in both]
                    Image.fromarray((np.hstack(both) * 255).round().astype("uint8")).save(options.show / path.name)
                print(f"{place} step {step:2d}: {int((off > SEEN).sum())} pixels, at most {off.max():.0f}")


if __name__ == "__main__":
    main()
