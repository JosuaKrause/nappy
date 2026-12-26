"""Cuts the stills of this folder from the rig's pictures, the films and the baked pages.

    uv run --with pillow python compose.py BEFORE AFTER OUT

BEFORE and AFTER are two folders with the same things in them, from the commit before and the one after: the rig's
four pictures, `arm.mp4` and `boom.mp4`, and the baked pages `events.png`, `shadows.png` and `regions.json` of
`assets/atlases/baked/`. Writes `posted.png`, `grip.png`, `arm.png`, `hut.png`, `poses.png` and `badges.png` into OUT.
"""

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

WAYS = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
EAST_OF = {"south-west": "south-east", "west": "east", "north-west": "north-east"}
GAITS = ["walk", "jog", "sprint", "hold"]
# Where the ground is on his pictures and on his shadows (`ModelledFigure.guard()`).
FEET, FEET_ON_THE_SHADOW = (22, 43), (37, 6)
CELL, FEET_IN_THE_CELL = (62, 76), (36, 44)
PAVING, SHADOW = (0x9F, 0x8D, 0x78, 255), (0, 0, 0)
BADGES = [
    ("checkpoints/guard_standing", "illustrated/guard/stand_south"),
    ("checkpoints/guard_lunging", "illustrated/guard/lunge_south"),
    ("checkpoints/guard_lunging_side", "illustrated/guard/lunge_east"),
    ("checkpoints/guard_lunging_back", "illustrated/guard/lunge_north"),
    ("checkpoints/guard_lunging_front_diagonal", "illustrated/guard/lunge_south-east"),
]


def side_by_side(left: Image.Image, right: Image.Image) -> Image.Image:
    both = Image.new("RGB", (left.width + right.width + 6, max(left.height, right.height)), "white")
    both.paste(left, (0, 0))
    both.paste(right, (left.width + 6, 0))
    return both


def stacked(*rows: Image.Image) -> Image.Image:
    all_rows = Image.new("RGB", (max(r.width for r in rows), sum(r.height + 6 for r in rows) - 6), "white")
    y = 0
    for row in rows:
        all_rows.paste(row, (0, y))
        y += row.height + 6
    return all_rows


def picture(baked: Path, name: str) -> Image.Image:
    region = json.loads((baked / "regions.json").read_text())["regions"][name]
    x, y, w, h = region["rect"]
    return Image.open(baked / f"{region['group']}.png").convert("RGBA").crop((x, y, x + w, y + h))


def poses(after: Path) -> Image.Image:
    columns = ["stand", "alert", "lunge"] + [f"{gait}:{i}" for gait in GAITS for i in range(8)]
    sheet = Image.new("RGBA", (CELL[0] * len(columns), CELL[1] * len(WAYS)), PAVING)
    for row, way in enumerate(WAYS):
        for column, what in enumerate(columns):
            pose, _, frame = what.partition(":")
            mirrored = way in EAST_OF
            his = f"_{(int(frame) + (4 if mirrored else 0)) % 8}" if frame else ""
            man = picture(after, f"illustrated/guard/{pose}_{EAST_OF.get(way, way)}{his}")
            if mirrored:
                man = man.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            ours = f"_{frame}" if frame else ""
            dark = picture(after, f"illustrated/long-shadows/guard_{pose}_{way}{ours}").getchannel("A")
            shadow = Image.new("RGBA", dark.size, (*SHADOW, 0))
            shadow.putalpha(dark.point(lambda a: int(a * 0.22)))
            at = (column * CELL[0] + FEET_IN_THE_CELL[0], row * CELL[1] + FEET_IN_THE_CELL[1])
            sheet.alpha_composite(shadow, (at[0] - FEET_ON_THE_SHADOW[0] + 1, at[1] - FEET_ON_THE_SHADOW[1]))
            sheet.alpha_composite(man, (at[0] - FEET[0], at[1] - FEET[1]))
    return sheet.convert("RGB")


def badges(before: Path, after: Path) -> Image.Image:
    sheet = Image.new("RGBA", (104 * len(BADGES), 54), PAVING)
    for column, names in enumerate(BADGES):
        for side, (baked, name) in enumerate(zip((before, after), names, strict=True)):
            shown = picture(baked, name)
            sheet.alpha_composite(shown, (column * 104 + side * 50 + 25 - shown.width // 2, 52 - shown.height))
    return sheet.resize((sheet.width * 2, sheet.height * 2), Image.Resampling.NEAREST).convert("RGB")


def frame(film_of: Path, number: int, crop: str, out: Path) -> Image.Image:
    still = out / f"frame-of-{film_of.parent.name}.png"
    cut = f"select='eq(n,{number})',crop={crop}"
    film = ["ffmpeg", "-y", "-loglevel", "error", "-i", str(film_of)]
    subprocess.run([*film, "-vf", cut, "-frames:v", "1", str(still)], check=True)
    shown = Image.open(still).convert("RGB")
    still.unlink()
    return shown


def main() -> None:
    before, after, out = (Path(a) for a in sys.argv[1:4])

    def cut(name: str, box: tuple[int, int, int, int]) -> Image.Image:
        return side_by_side(*(Image.open(side / name).convert("RGB").crop(box) for side in (before, after)))

    stacked(
        cut("posted-across.png", (390, 40, 890, 680)),
        cut("posted-end-on.png", (390, 120, 890, 600)),
    ).save(out / "posted.png")
    stacked(*(cut(f"grip-{i}.png", (60, 20, 1220, 690)) for i in range(2))).save(out / "grip.png")
    arms = side_by_side(*(frame(side / "arm.mp4", 267, "200:170:590:290", out) for side in (before, after)))
    twice = arms.resize((arms.width * 2, arms.height * 2), Image.Resampling.NEAREST)
    stacked(arms, twice).save(out / "arm.png")
    huts = [(744, "400:300:340:120"), (834, "400:300:200:120")]
    stacked(*(side_by_side(*(frame(s / "boom.mp4", *at, out) for s in (before, after))) for at in huts)).save(
        out / "hut.png"
    )
    poses(after).save(out / "poses.png")
    badges(before, after).save(out / "badges.png")


if __name__ == "__main__":
    main()
