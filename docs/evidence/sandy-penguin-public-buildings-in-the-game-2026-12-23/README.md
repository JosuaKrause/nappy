# sandy-penguin — The public buildings in seven fronts of stone

What the seven fronts of `PublicFront` look like in the game, whole, in the evening, late in the run, with the power out, burning and burnt. Made from commit 12782ecc5a59ed3877c02bd843752b28af10dec1 and the probe added after it, 5 pictures.

- `seven-in-the-street.png`: seven runs of the game, cut to the way in, a pixel of the game two of the picture. `tools/run.sh --seed <S> --day 2 --spawn public:<N> --no-save --walk 1e --screenshot <file> --after 7`, by row: 3 and 1 (the portico), 4 and 0 (ox and heads), 1 and 0 (eagles), 4 and 1 (lions), 2 and 1 (the vase), 4242 and 1 with `--invincible` (the framed window), 5 and 1 (the face).
- `seven-whole.png`, `seven-burning.png`, `seven-burnt.png`: the same seven on houses of three floors side by side, in the game's own pixels, by `tests/probes/public_fronts_in_every_state.tscn` with `PUBLIC_FRONTS_AT=40`; its two rows are put under each other. No city is round them, so they say nothing of light or of what stands before them.
- `dusk-late-day-blackout.png`: the end of day 2 (seed 4, `public:1`, `--day-length 12`), day 13 (seed 2, `public:1`), and day 14 with `--blackout` (seed 4242, `public:1`), by `tools/shot.sh`.

No fire broke out on a public building in a run: the burning ones are the probe's, with the game's own fire on them.

**Draws and the day's start**, against the same commit with the portico as the only front it may deal, which is what the game drew before: 87 draws a frame for 87 at seed 2 `public:1`, 100 for 93 at seed 1 `public:0`; day 2 of seed 2 starts in 3.25 s for 3.56, the median of six boots each, taken in turns with other work on the machine, so the two are the same.
