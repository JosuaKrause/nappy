"""Makes the game's pictures here from one burst's folder: `game_pictures.py <burst folder> <out folder>`."""

import json
import sys
from itertools import pairwise
from pathlib import Path

from PIL import Image

WALL = (0, 400, 355, 570)
PIECE = (0, 440, 260, 560)
STILL = 9

burst, out = Path(sys.argv[1]), Path(sys.argv[2])
frames = json.loads((burst / "burst.json").read_text())["frames"]
shots = [Image.open(burst / frame["file"]).convert("RGB") for frame in frames]
shots[STILL].crop(WALL).save(out / "game-still.png", optimize=True)
piece = [shot.crop(PIECE).resize((780, 360), Image.Resampling.NEAREST) for shot in shots]
piece[STILL].save(out / "game-still-3x.png", optimize=True)
times = [frame["elapsed_seconds"] for frame in frames]
lasts = [round(1000 * (b - a)) for a, b in pairwise(times)] + [250]
wide = [shot.crop(WALL).resize((710, 340), Image.Resampling.NEAREST) for shot in shots]
moving = [shot.quantize(64, dither=Image.Dither.NONE) for shot in wide]
moving[0].save(out / "game.gif", save_all=True, append_images=moving[1:], duration=lasts, loop=0)
