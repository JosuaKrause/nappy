# Blocks that are less deep

Pictures for the player's question whether blocks would look right if they were rectangular (inbox #2502): the four blocks
round a crossing with blocks 320 wide and 256 or 208 deep, beside the 320 by 320 of the plan of the new streets.

**Claim.** This is how such blocks look with the parts there are, and which houses they can hold.
**Limits.** Nothing here is in the game. The pictures are put together and not captured from a run; where a thing, a car or a person stands is
picked by hand. They show no speed and no distance, and say nothing about how a day plays.

**What is less deep is the ground alone.** No front, roof, tree, person or vehicle is squashed, and the streets keep their widths: sidewalks of
80 and a road of 128 on a street running up, 72 and 96 on one running across. 256 is 8 tiles. 208 is what the camera shows of 320, 0.643
of it, rounded; it is six and a half tiles.

| Picture | What it shows |
|---|---|
| `side-by-side.webp` | All three depths at one scale, a pixel of the picture for a pixel of the game, half as large as on the screen |
| `four-blocks-256.webp`, `four-blocks-208.webp` | Each alone, as large as on the screen. That of 320 is `four-blocks.webp` in `sandy-penguin-the-ground-2026-12-19` |
| `screen-lower-256.png`, `screen-lower-208.png` | One whole screen with her on the lower sidewalk. That of 320 is `screen-lower.png` there |
| `her-home.png` | Her home at each depth, and the other form it could have at 208 |

## What had to go

A front stands inside its block, 64 for each floor, and its roof is behind it. So 64 less of depth is a floor less, or a roof.

| | 256 deep | 208 deep |
|---|---|---|
| Row house | its roof is 64 in place of 128 | its top floor; two floors and a roof of 80 |
| Bread shop | its roof is 128 in place of 192, and still holds the water tower and the stair house | its roof is 80, too short for the water tower, which stands on the grocer's here |
| Her home | its top floor; two floors, steps, garden and the whole roof stay | its top floor and the roof but for a strip of 16, with no chimney or skylight. The other way is one floor and a roof of 80 |
| Corner house with the blue door, beside the two rows | its roof is 128 in place of 192 | its roof is 80, with no air handler (the box with two fans) |
| Two rows of houses with an alley | nothing whole: both rows and the alley stay, but each row's roof is a strip of 32 with nothing on it | the second row and its alley; the grocer's roof is 144 |
| Park | two lamps and a bin, left out since it is crowded | those, and the long flower bed |
| The van parked beside the park | stands 20 over the block's end, before the corner | left out: 72 are free between the park's way in and the corner, and it is 114 long |

With the plan's rule of at least two rows of roof, the tallest house on one block has four floors at 320, three at 256 and two at 208.

## The pick, by eye: 256

It reads as a rectangle at once, and still as the same city: every kind of house is there, her home has its door, steps, garden and
roof, and the alley between two rows is left. At 208 the houses are thin slabs, all of one or two floors, and the park is mostly trees.

**What looks wrong at 256:**

- The two rows have a roof so narrow that it looks like a ledge.
- Her home is a floor lower, no taller than the bread shop over the street.
- The park's trees stand so near each other that two crowns cover its ways in from the west and the east.
- 256 is 0.8 of the width, not the 0.643 the camera would show of a square, so on the ground such a block is still a quarter deeper than it is wide.

**What looks wrong at 208 besides:** her home seems to have no roof; a crown in the park reaches over the hedge onto the sidewalk
north of it; the things of a street running up stand close.

**At either depth** the sidewalk's slabs no longer lie the same on every street: they are 20 deep, and a street with its block is 496 or
448, which 20 does not divide. It hardly shows. At 240 or 260 it would divide again, and neither is a whole number of tiles.

## Choices nobody asked for

- The park's round place is the same picture, since it was rendered with the camera's tilt and is already wider than deep.
- The hedge has an even number of rows, so a way in from the west or the east is 48 between the hedges in place of 72.
- Trees, lamps, cars and people beside a street running up are moved together by the block's share; a birch stands north of the park's gate.

## How it is made

From the commit 8a44f81881697b5229e54559b3c0f7beac0b44b6 of `main`, with every part from `sandy-penguin-the-ground-2026-12-19` and the
folders its `town.py` names. A sparse worktree has to have those. From the repository's root:

```sh
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg \
  art/props/civic_portico.svg art/props/chalk_mark.svg
uv run python docs/evidence/curly-marmot-blocks-less-deep-2026-12-21/less_deep.py --today DIR
```

The pictures were made twice and came out the same to the byte. The 320 of `side-by-side.webp` is drawn by that folder's own `town.py`, which
gave its `four-blocks.webp` and `screen-lower.png` again to the byte here.
