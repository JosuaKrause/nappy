# A city on other sizes than the game's

Why: to show that the flags of "The sizes are settings" (`docs/CITY.md`) lay out a city that is drawn whole, and what the
readout says of it. Each picture is one frame of one seed at the start of day 1. Neither says how a day plays there.

Where: the branch of curly-marmot's settings, `refs/pull/N/head` of the pull request that adds this folder, at commit
c495bcc5c0d22b594cc7a851b8628cce45c79afb with nothing uncommitted under `src/` or `assets/`.

How, both at seed 7:

- `block-10x12-house-rows-4.png`: `tools/shot.sh <file> 6 --block 10x12 --house-rows 4 --seed 7 --no-title --debug --walk down --invincible`
- `block-10x13-tile-48x40-house-rows-4.png`: `tools/shot.sh <file> 6 --block 10x13 --tile 48x40 --house-rows 4 --seed 7 --no-title --debug --walk down --invincible`

`attempts.txt` is what `tests/probes/city_sizes.gd` printed for the corners of the ranges, twenty seeds each, with days 1, 9 and
14 planned on every city:
`CITY_DAYS=1,9,14 CITY_SEEDS=20 CITY_SIZES="<the sizes each line names>" tools/test.sh probes/city_sizes.gd`. It was
taken at 45f1ddbcb96eb5c51187c3f39e958ff8e80a91cd, before the roofs and the paving of #2511 moved; those change no ground.
