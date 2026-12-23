"""Cuts the game's pictures out of the frames of `moving.py`: of each frame the part that moves, the pictures of
`art/illustrated/moving-rooms/`.

    uv run python docs/evidence/busy-goose-something-moves-in-the-rooms-2026-12-22/cut.py --frames DIR --out DIR

Where a piece lies on its window is printed, for `src/city/room_moves.gd`. A frame that is the window at rest has no piece.
"""

import argparse
from pathlib import Path

from PIL import Image

# By mover: the part of the window's canvas that moves (left, top, right, bottom), `box()` of `clip.py`, and the frames at rest.
PARTS = {
    "film_shelves": ((21, 14, 43, 42), ("still",)),
    "film_doorway": ((21, 14, 43, 42), ("still",)),
    "pot": ((23, 18, 37, 28), ("still",)),
    "shadow": ((27, 17, 43, 26), ("0", "nobody", "dark")),
    "mirrored_pot": ((27, 16, 40, 28), ()),
    "mirrored_shadow": ((21, 17, 37, 27), ("0", "nobody", "dark")),
    "cat": ((23, 33, 34, 42), ("still",)),
    "draft": ((20, 14, 44, 43), ("00", "dark")),
    "mirrored_draft": ((20, 14, 44, 43), ("00", "dark")),
    "straight_film_shelves": ((21, 14, 43, 42), ("still", "dark")),
    "straight_film_doorway": ((21, 14, 43, 42), ("still", "dark")),
}
# Behind a ground floor's bars the same part of the same room moves, seen between them.
PARTS |= {f"barred_{mover}": part for mover, part in PARTS.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder moving.py rendered into")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for mover, (box, at_rest) in PARTS.items():
        names = sorted(options.frames.glob(f"{mover}_*.png"))
        if not names:
            raise SystemExit(f"no frame of {mover} in {options.frames}")
        for path in names:
            if path.stem[len(mover) + 1 :] not in at_rest:
                Image.open(path).convert("RGBA").crop(box).save(options.out / path.name)
        print(mover, "lies at", box[:2])


if __name__ == "__main__":
    main()
