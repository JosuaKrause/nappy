# The yellow ends at a courtyard's archway

**What it shows.** Two streets where a route ends in a courtyard partway along, each drawn with the whole street yellow (before) and with the yellow ending at the archway's far jamb (now), at the game's own size. A still says where the yellow stops; it says nothing about whether it gives the way away, which only play can.

| picture | seed, day | she stands | the yellow comes from |
|---|---|---|---|
| `yellow-from-the-west.png` | 4042, day 3 | tile 43,161, walked east for 0.7 s | the west |
| `yellow-from-the-east.png` | 4462, day 3 | tile 33,112, walked west for 0.7 s | the east |

**Revision.** Commit `756095dee6bb6e2cb3c64a48d97b8c7ee7be9022` (`refs/pull/2700/head`), the tree the stills were taken from.

**How.** `tools/shot.sh <out> 10 --seed <seed> --day 3 --invincible --spawn at:<x>,<y> --walk <0.7e or 0.7w> --press key:4 3`, the two stills of one street put one over the other with a label. Two temporary lines, committed nowhere, were added for the capture: a `--spawn at:<x>,<y>` target that puts her on a tile, and an environment switch that made `RouteTree.marks_the_kerb_at()` answer the whole street, for the "before" still.
