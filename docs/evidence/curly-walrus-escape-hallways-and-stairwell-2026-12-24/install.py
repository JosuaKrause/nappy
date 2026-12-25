"""Puts the pictures of `held/` into the game's folder under the names it knows them by, and makes the haze under the lower
hallway's ceiling: sixteen of the forty-eight pictures `lay.haze()` goes through, in the fire's middle light.

    uv run --with numpy --with pillow python docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/install.py
"""

import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from lay import haze  # noqa: E402

GAME = HERE.parents[2] / "art/illustrated/escape-rooms"
NAMES = {
    "stairwell-power-out": "stairwell",
    "stairwell-rails-power-out": "stairwell_rails",
    "stairwell-burning-power-out": "stairwell_burning",
    "stairwell-burning-firelight": "stairwell_burning_firelight",
    "stairwell-burning-rails-upper-power-out": "stairwell_burning_rail_upper",
    "stairwell-burning-rails-upper-firelight": "stairwell_burning_rail_upper_firelight",
    "stairwell-burning-rails-lower-power-out": "stairwell_burning_rail_lower",
    "stairwell-burning-rails-lower-firelight": "stairwell_burning_rail_lower_firelight",
    "hallway-top-power-out": "hallway_top",
    "hallway-top-flash": "hallway_top_flash",
    "hallway-burning-power-out": "hallway_lower",
    "hallway-burning-flash": "hallway_lower_flash",
    "hallway-burning-firelight": "hallway_lower_firelight",
    "chandelier-power-out": "chandelier",
    "chandelier-flash": "chandelier_flash",
}
LOOPS = {"fire": 8, "smoke": 16, "sparks": 16}
HAZE_PICTURES = 16


def main():
    GAME.mkdir(parents=True, exist_ok=True)
    for held, name in NAMES.items():
        shutil.copyfile(HERE / "held" / f"{held}.png", GAME / f"{name}.png")
    for loop, many in LOOPS.items():
        for n in range(many):
            shutil.copyfile(HERE / "held" / f"{loop}_{n}.png", GAME / f"{loop}_{n}.png")
    for n in range(HAZE_PICTURES):
        haze(n * 48 // HAZE_PICTURES, 1.0).save(GAME / f"haze_{n}.png", optimize=True)


if __name__ == "__main__":
    main()
