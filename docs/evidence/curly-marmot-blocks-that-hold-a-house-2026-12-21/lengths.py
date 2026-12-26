"""What a block's size does to the city's lengths and times: arithmetic, no run of the game.

    python3 -I lengths.py

The settings are those of `src/autoload/tuning.gd` at the commit the README names, each beside its name.
"""

import math

TILE, BLOCKS = 32, 11  # `TILE_SIZE`, `CITY_BLOCKS`
UP, ACROSS = 2 * 80 + 128, 2 * 72 + 96  # a street running up is so wide and one running across so deep, in px
UP_TILES, ACROSS_TILES = 7, 6
WALK, SHORTER = 92.0, math.sin(math.radians(40))  # `WALK_SPEED`; what the camera shows of ground up the screen
CAR, WAVE = (130.0 + 185.0) / 2, 3  # the middle of `CAR_SPEED`, `SIGNAL_PROGRESSION_BLOCKS`
SIDE_GREEN, AMBER = 5.0, 2.4  # `SIGNAL_SIDE_GREEN_SECONDS`, `signal_amber_seconds(240)`
FILL = 100 / (0.42 * 16)  # a sleep meter of 100 at `SLEEPINESS_GAIN_WALKING` times the calm multiplier
ROWS_A_METRE, CAP = 25 * SHORTER, 7.04  # the roof's rows a metre, and those of its raised far edge


def line(wide, deep):
    tiles = UP_TILES + BLOCKS * (wide + UP_TILES), ACROSS_TILES + BLOCKS * (deep + ACROSS_TILES)
    px = UP + BLOCKS * (wide * TILE + UP), ACROSS + BLOCKS * (deep * TILE + ACROSS)
    along, down = wide * TILE + UP, deep * TILE + ACROSS
    cycle = 2 * WAVE * down / CAR
    zone = math.hypot(2 * wide * TILE + UP, 2 * deep * TILE + ACROSS) / WALK
    roof = deep * TILE - 64 - 192
    return [
        f"{wide} by {deep}",
        f"{tiles[0]} by {tiles[1]}",
        f"{px[0]:,} by {px[1]:,}",
        f"{tiles[0] * tiles[1] / (194 * 182):.2f}",
        f"{along / WALK:.1f}",
        f"{down / WALK:.1f}",
        f"{down / WALK / SHORTER:.1f}",
        f"{cycle:.1f}",
        f"{cycle - SIDE_GREEN - 2 * AMBER:.1f}",
        f"{zone:.1f}",
        f"{zone / FILL:.2f}",
        f"{roof}",
        f"{(roof - CAP) / ROWS_A_METRE:.1f}",
    ]


HEAD = [
    "block, tiles", "map, tiles", "map, px", "tiles to 10 by 10", "block and street across, s", "up, s",
    "up at 0.643 of the speed, s", "lights' cycle, s", "main road's green, s", "calm zone corner to corner, s",
    "that to the meter's fill", "her roof under 3 floors, px", "her house, m deep",
]  # fmt: skip

if __name__ == "__main__":
    print(" | ".join(HEAD))
    for size in [(n, n) for n in range(10, 15)] + [(10, n) for n in range(11, 15)]:
        print(" | ".join(line(*size)))
