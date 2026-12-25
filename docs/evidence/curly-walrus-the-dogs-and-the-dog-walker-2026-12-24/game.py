"""Puts the pictures `tests/probes/curly_walrus_dogs_shots.gd` took of the running game together into the clips of `in-game/`.

    uv run python game.py --shots DIR --name waits-upper --out FILE.webp [--from N] [--to N] [--slow N] [--close W H] [--cut X Y W H]

Above is the running game as large as it is, a picture every 50 ms, and beneath it the same pixels round the dog three times as
large, where the log's `AT` lines say it stands. `--slow 3` shows every picture three times as long.
"""

import argparse
import re
from pathlib import Path

from PIL import Image

PAGE = (38, 36, 42)
CLOSE = 3


def places(log: Path, name: str) -> dict[int, tuple[int, int]]:
    """Where in each picture of the scene `name` the dog stands."""
    found = re.findall(rf"^AT {re.escape(name)} (\d+) (-?\d+) (-?\d+)$", log.read_text(), re.M)
    return {int(n): (int(x), int(y)) for n, x, y in found}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--name", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--from", dest="first", type=int, default=0)
    parser.add_argument("--to", dest="last", type=int, default=100000)
    parser.add_argument("--slow", type=int, default=1)
    parser.add_argument("--close", type=int, nargs=2, default=(170, 80))
    parser.add_argument("--cut", type=int, nargs=4, default=None)
    parser.add_argument("--quality", type=int, default=80)
    asked = parser.parse_args()
    stands = places(asked.shots / "log.txt", asked.name)
    frames: list[Image.Image] = []
    for n in sorted(stands):
        if not asked.first <= n < asked.last:
            continue
        whole = Image.open(asked.shots / f"{asked.name}-{n:04d}.png").convert("RGB")
        x, y, w, h = asked.cut or (0, 0, *whole.size)
        wide, high = asked.close
        at = stands[n]
        corner = (at[0] - wide // 2, at[1] - high * 2 // 3)
        near = whole.crop((*corner, corner[0] + wide, corner[1] + high)).resize((wide * CLOSE, high * CLOSE), Image.Resampling.NEAREST)
        beside = h > w
        size = (w + 6 + near.width, max(h, near.height)) if beside else (max(w, near.width), h + 6 + near.height)
        page = Image.new("RGB", size, PAGE)
        page.paste(whole.crop((x, y, x + w, y + h)), (0, 0))
        page.paste(near, (w + 6, 0) if beside else (0, h + 6))
        frames.append(page)
    frames[0].save(asked.out, save_all=True, append_images=frames[1:], duration=50 * asked.slow, loop=0, quality=asked.quality, method=4)
    print(f"{asked.out.name}: {len(frames)} pictures, {frames[0].size}, {asked.out.stat().st_size // 1024} kB")


if __name__ == "__main__":
    main()
