"""Makes the game's pictures of the ground from the rendered pieces of its model.

    uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/family.py --pieces DIR --out DIR

`--alley` is what `make_alley.py` here renders and goes before a piece of the same name in `--pieces`, `--paths` is what
`make_paths.py` here renders (a park's round places and the bends of its paths), and `--pieces` is what `make.py` and `make_front.py` of `docs/evidence/sandy-penguin-the-ground-2026-12-19/` render, by default the
pieces kept there. Nothing is drawn or colored here: lengths of one strip are laid end to end, so that a strip is one picture that
repeats, and what is empty round a piece is cut off, so that the game can lay it at any width a street has.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
PIECES = HERE.parent / "sandy-penguin-the-ground-2026-12-19/renders"
FLOORS = ("asphalt", "sidewalk", "alley", "square", "quiet_square", "courtyard", "precinct")
# A strip lies along a street: its lengths, and whether they go on to the east or to the south.
STRIPS = {
    **{f"curb_{side}": ("ab", side in "ns") for side in "nsew"},
    **{f"curb_main_{side}": ("ab", False) for side in "ew"},
    **{f"gutter_{side}": ("abcd", side in "ns") for side in "nsew"},
    "line_across": ("ab", True),
    "line_up": ("ab", False),
    "line_main": ("ab", False),
    "alley_gutter_across": ("ab", True),
    "alley_gutter_up": ("ab", False),
}
# A part of a piece: the piece and the box of it, from (x0, y0) to (x1, y1).
PARTS = {
    "crossing_up_a": ("crossing_up_a", (4, 0, 124, 72)),  # five bars, one to every 24
    "crossing_up_b": ("crossing_up_b", (4, 0, 124, 72)),
    "crossing_main_n": ("crossing_main_up", (0, 0, 128, 8)),
    "crossing_main_s": ("crossing_main_up", (0, 64, 128, 72)),
    "crossing_main_w": ("crossing_main_across", (0, 0, 8, 96)),
    "crossing_main_e": ("crossing_main_across", (72, 0, 80, 96)),
    "stop_north": ("stop_north", (6, 0, 60, 8)),
    "stop_south": ("stop_south", (4, 24, 58, 32)),
    "stop_west": ("stop_west", (0, 3, 8, 44)),
    "stop_east": ("stop_east", (24, 3, 32, 44)),
    "lawn_edge_n": ("lawn_edge_n", (0, 0, 64, 6)),
    "lawn_edge_s": ("lawn_edge_s", (0, 26, 64, 32)),
    "lawn_edge_w": ("lawn_edge_w", (0, 0, 6, 64)),
    "lawn_edge_e": ("lawn_edge_e", (26, 0, 32, 64)),
    "path_up": ("path_up", (12, 0, 52, 128)),
    "path_across": ("path_across", (0, 11, 128, 53)),
    "mouth_n": ("mouth_n", (12, 0, 52, 8)),
    "mouth_s": ("mouth_s", (12, 24, 52, 32)),
    "mouth_w": ("mouth_w", (0, 11, 8, 53)),
    "mouth_e": ("mouth_e", (24, 11, 32, 53)),
    # A bend, as far as it reaches along each of its two arms.
    "path_bend_ne": ("path_bend_ne", (28, 24, 72, 69)),
    "path_bend_nw": ("path_bend_nw", (24, 24, 68, 69)),
    "path_bend_se": ("path_bend_se", (28, 27, 72, 72)),
    "path_bend_sw": ("path_bend_sw", (24, 27, 68, 72)),
}
WHOLE = (
    *(f"corner_{which}" for which in ("ne", "nw", "se", "sw")),
    *(f"corner_main_{which}" for which in ("ne", "nw", "se", "sw")),
    *(f"ramp_{side}" for side in "nsew"),
    "ramp_main_e",
    "ramp_main_w",
    "crossing_across_a",
    "crossing_across_b",
    *(f"alley_mouth_{side}" for side in "nsew"),
    "alley_drain",
    *(f"{harm}_{letter}" for harm in ("hairline", "cracked", "broken") for letter in "abcdef"),
    "lid",
    "valve",
    "plate",
    "patch_a",
    "patch_b",
    "patch_c",
    "seam_a",
    "seam_b",
    *(f"drain_{side}" for side in "nsew"),
    "her_steps",
)
# The round places where a park's paths meet: half of each, as `make_paths.py` has them, and how far in an opening reaches.
ROUND = {"large": (84, 60), "middle": (64, 46), "small": (46, 32)}
LANE, LEVEL = 20, 21  # half of a path running up, and of one running across


def round_places(piece):
    """Each round place closed, cut to its rim, and the four openings a path makes in it, each cut as wide as the path."""
    made = {}
    for name, (wide, high) in ROUND.items():
        closed, opened = piece(f"round_{name}"), piece(f"round_{name}_open")
        middle = closed.width // 2
        # The rim stands up a hair, so a picture has a row more at its foot and its head, and a column each side.
        half_wide, half_high = wide + 1, high + 1
        made[f"round_{name}"] = closed.crop(
            (middle - half_wide, middle - half_high, middle + half_wide, middle + half_high)
        )
        up = half_high - int(high * (1 - (LANE / wide) ** 2) ** 0.5) + 4
        side = half_wide - int(wide * (1 - (LANE / high) ** 2) ** 0.5) + 4
        for letter, box in {
            "n": (-LANE, -half_high, LANE, up - half_high),
            "s": (-LANE, half_high - up, LANE, half_high),
            "w": (-half_wide, -LEVEL, side - half_wide, LEVEL),
            "e": (half_wide - side, -LEVEL, half_wide, LEVEL),
        }.items():
            made[f"round_{name}_{letter}"] = opened.crop(tuple(middle + edge for edge in box))
    return made


def end_to_end(pictures, across):
    """Lengths of a strip as one picture."""
    wide, high = pictures[0].size
    count = len(pictures)
    made = Image.new("RGBA", (wide * count, high) if across else (wide, high * count))
    for k, one in enumerate(pictures):
        made.paste(one, (wide * k, 0) if across else (0, high * k))
    return made


def family(pieces, alley, paths):
    """Every picture of the family by its name."""

    def piece(name):
        for folder in (alley, paths, pieces):
            if (folder / f"{name}.png").exists():
                return Image.open(folder / f"{name}.png").convert("RGBA")
        sys.exit(f"{name}: in none of the folders of pieces")

    made = {name: piece(name) for name in (*FLOORS, *WHOLE)}
    for name, (letters, across) in STRIPS.items():
        made[name] = end_to_end([piece(f"{name}_{letter}") for letter in letters], across)
    for name, (source, box) in PARTS.items():
        whole = piece(source)
        made[name] = whole.crop(box)
        left = whole.copy()
        left.paste((0, 0, 0, 0), box)
        if left.getbbox() and not source.startswith(("crossing_main", "path_bend")):
            sys.exit(f"{name}: a part of {source} lies outside {box}")
    made.update(round_places(piece))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pieces", type=Path, default=PIECES, help="the folder of the rendered pieces")
    parser.add_argument("--alley", type=Path, default=HERE / "alley", help="the folder of the alley's pieces")
    parser.add_argument("--paths", type=Path, default=HERE / "paths", help="the folder of the paths' pieces")
    parser.add_argument("--out", type=Path, required=True, help="the folder the family goes to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for name, picture in sorted(family(options.pieces, options.alley, options.paths).items()):
        picture.save(options.out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main()
