# mossy-dolphin — Which sizes of the city play best? · 2026-12-21

The size of a block, of its tiles and of the streets can be given when the game starts, so they are tried by playing and not from pictures. Nothing changes without them.

- `tools/run.sh --block 10x12 --house-rows 4`: blocks 10 wide and 12 deep, no house under four rows, the sizes you leaned to.
- `tools/run.sh --block 10x13 --house-rows 4`: one row deeper.
- `tools/run.sh --block 12x12 --house-rows 4`: wider too.

`--streets-up 80,128` and `--streets-across 72,96` are the sidewalk and the road of a street, up the screen and across; `--tile 32x40` is a tile's width and height. The noise and the length of a day are those of the game's own sizes, so judge the look and the walking, not how hard a day is.

**Which sizes do you want the game to have?**
