# The neighborhood round her door, before and after the tutorial's ground (golden-sparrow)

**Claim.** In a city laid round the tutorial's ground the blocks beside the route are plain residential and a one-block park with a playground stands a few blocks from her door, along the route's first run (leaving east in seed 1, west in seed 2, away from the main road). The same seeds on `main` lay none of this: in seed 1 a large calm courtyard stands east of her block and in seed 2 a large block with a courtyard stands to the west, where the after frames have plain blocks and a small park.

**Limits.** One frame each, a day-1 start with the crowd and events of that run standing in it; the debug readout is on at the right of each frame (a dev flag turns the run's save off). The frames show the ground only: the laid route and its marked streets are not drawn (day 1 still walks the searched route), so the reader finds the route by the blocks, not by a line. Two seeds are two cities, not a measurement; the 401-city measurements are in the decision record.

**Revisions.** Before: `origin/main` at a8db2bde0 (a clean worktree). After: this branch's working tree at e846a2169 plus the uncommitted edits of the review pass, which touch validation and tests only and leave the city the generator makes unchanged.

**Command**, run once per frame from the tree named (windowed, no focus taken, no other Godot window open), the frame then shrunk to 1280 wide with `sips --resampleWidth 1280`:

```sh
RESOLUTION=1920x1080 tools/shot.sh <name>.png 4 --seed <1 or 2> --zoom 0.15 --layers 2
```

**Files.** `before-seed1.png`, `after-seed1.png` (east); `before-seed2.png`, `after-seed2.png` (west). All four are kept: each pair is the whole comparison for its seed. Two scratch frames (a closer zoom and a whole-city overview of seed 1) are not kept.
