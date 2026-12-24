"""Makes the clips of the running game out of the probe's captures.

    uv run --with pillow python clips.py --day SHOTS --dusk SHOTS --out OUT

`--day` and `--dusk` are the folders `tests/probes/curly_walrus_what_shuts_a_sidewalk.gd` wrote with
`CLIP=160`, a picture every 50 ms of one round of eight seconds; a part of each, in the game's own pixels,
becomes `OUT/<clip>.webp`.
"""

import argparse
from pathlib import Path

from PIL import Image

SHOWN = 50  # milliseconds a picture
CLIPS = {  # the captures, and the part of the screen: left, top, width, height
    "restaurant-street-across": ("day", "cafe_tables-upper", (190, 150, 500, 320)),
    "restaurant-street-up": ("day", "cafe_tables-left", (440, 40, 400, 420)),
    "restaurant-street-across-lower": ("day", "cafe_tables-lower", (190, 150, 500, 320)),
    "stall-street-across": ("day", "market_stall-upper", (190, 150, 500, 320)),
    "stall-street-up": ("day", "market_stall-left", (440, 40, 400, 420)),
    "restaurant-at-dusk": ("dusk", "cafe_tables-upper", (190, 150, 500, 320)),
    "stall-at-dusk": ("dusk", "market_stall-left", (440, 40, 400, 420)),
}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("day", "dusk", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for said, (light, shots, (left, top, wide, high)) in CLIPS.items():
        taken = sorted(getattr(options, light).glob(f"{shots}-[0-9]*.png"))
        pictures = [Image.open(one).convert("RGB").crop((left, top, left + wide, top + high)) for one in taken]
        path = options.out / f"{said}.webp"
        pictures[0].save(path, save_all=True, append_images=pictures[1:], duration=SHOWN, loop=0, quality=88, method=6)
        print(f"{path.name}: {len(pictures)} pictures, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
