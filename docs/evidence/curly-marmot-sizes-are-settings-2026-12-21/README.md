# A city on other sizes than the game's

Why: to show that the flags of "The sizes are settings" (`docs/CITY.md`) lay out a city that is drawn whole, and what the
readout says of it. Each picture is one frame of one seed at the start of day 1. Neither says how a day plays there.

Where: the branch of curly-marmot's settings, `refs/pull/2539/head`, at commit
49c6a7ec7624f337ffbf2bf408c04b1128c09201 with nothing uncommitted under `src/` or `assets/`.

How, both at seed 7:

- `block-10x13.png`: `tools/shot.sh <file> 6 --block 10x13 --seed 7 --no-title --debug --walk 1s6e --invincible`
- `block-12x12.png`: `tools/shot.sh <file> 6 --block 12x12 --seed 7 --no-title --debug --walk 1s6e --invincible`

In each she has walked from her door along the sidewalk, and the readout's `set` line names the block.

`attempts.txt` is what `tests/probes/city_sizes.gd` printed for eight sizes, twenty seeds each, with days 1, 9 and 14 planned
on every city, 480 days in all: blocks of 10 by 12 and of 12 by 12 with four house rows, and six more, most
of them at the ends of the ranges. It says that a city comes out and that a day keeps the calm areas it owes, and nothing of how the day plays. Taken at
184849a891112fc90a0000609d855d90b4219297, where the generator may still lay a precinct across the main road:

`CITY_DAYS=1,9,14 CITY_SEEDS=20 CITY_SIZES="<the sizes each line names>" tools/test.sh probes/city_sizes.gd`, the comma inside
one setting written as a plus sign.
