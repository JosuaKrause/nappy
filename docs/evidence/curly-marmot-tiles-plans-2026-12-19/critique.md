# The two plans for the streets' tiles, criticized (curly-marmot, 2026-12-19)

By the merging designer, who wrote neither. Checked against main at 0c9da89d3 and the branch of #2416. "She needs 28" is the 28 px the mother with the stroller needs to pass. No probe was run: no difference turned on a number that arithmetic or the planners' own outputs did not give.

## The Fable plan (`design-fable.md`)

**Wrong**
- **The road of a street running up as two tiles of 64 px.** Its gain is smaller than claimed: the block of 10 moves every tile past the first block, so a test "written for a street of six" is pinned again either way. It leaves the counts three things are built on: #2416 (tested on the fixture of seven and six tiles), the modelled ground (#2410, its line "in the middle tile") and the hedged parks' long park of 27 tiles (#2447, two blocks and a street of seven). And a tile of 64 doubles the widest distance between two tiles' middles; whatever asks "is this tile free" at a middle then misses a body up to 36 px wide between two lanes. That last point is reasoning, not a traced bug. Nothing was run on a tile of 64.
- **The horn at 2.8 s** for a need of 2.78 s (`Tuning.required_horn_time()`: twice the road's 128 px over her 92 px a second). The room is 0.017 s, one tick of the game.
- **The parked vehicle's place left in step I, after the flip.** From the flip to I the game stands today's bodies on the new sidewalks, and the Opus probe shows what that gives: the delivery van and the skip leave 32 and 38 px.
- **"F can start now."** F and #2416 change the same files of the crowd, and #2416 is not merged.
- **Noise left as signed.** With a px of street at 1 on streets a quarter and a half wider, the pass from the far sidewalk falls to a quarter (the curfew's loudspeaker 33.5 points to 8.5 on a street across, under zero on one up; the Opus arithmetic). That is the "road that swallows noise" the noise plan set aside, because crossing then answers nearly everything.

**Unproved**
- Nothing ran in px. Its cities and its 27,166 closure checks count tiles, and say so.
- The ground's drawing (W4) and its frame time.
- Its probes (`fable/`) are not beside the plan in this worktree, so its counts of readers were checked only against a search of main (303 reads in 89 files there).

**Forgotten**
- The region wall on a street running up (below).
- The far sidewalk off the screen; the fifth more bodies; today's bodies between the flip and I.

**Right, and taken**: the grid's two walks along a line and "half a tile is not 16 px everywhere"; the lint check against arithmetic by hand; the corner's formula; the crowd kept out of the strip she cannot use; the amber's need of 2.27 s, which follows the signed relation (below).

## The Opus plan (`plan-opus.md`)

**Wrong**
- **The amber's need, "2.16 s".** The signed relation is the slowest car's braking distance (26.4 px), the box along the main road and the car's half length, over 130 px a second. It gives the signed plan's 1.88 s (192 px, half length 26) and 1.90 s (28.45). At 240 px it gives 2.27 s. 2.3 s holds it by two ticks.
- **The ground on cells of 4 px.** A tile becomes 64 to 144 cells. `SceneryGround` already spreads a region's `set_cell()` calls over frames under a budget, so a hundred times the cells is not a start. The plan says it was not tried.
- **Noise as a second share with N2 to N7 kept.** At 0.8 and 0.8 the distance object multiplies by 0.8. The plan says so and keeps six pull requests for a freedom nobody asked to have built.
- **The corner: a vehicle moved along its street by up to half a tile.** That moves a body after it was accepted; golden-pelican measured that 8 of 93 moved bodies land where a rule refuses them. The city's rule is to check before accepting.
- **Its table of bodies leaves out the hard seal's wreck**, which its own output (`opus/o2_dawns.players_widths.out.txt`, `burnt_out_car`) prints with free strips of 24 to 48 px and twice as many stood.
- **"A tile is one person wide, 28 to 56" is given as the code's rule.** It is the plan's own. No skill or check states it. The bound the code rests on is 32 (a search steps 32 px and must not skip a tile). Both are kept, each named as what it is.

**Unproved**
- The fifth more bodies: counted, not traced.
- The 84 failing checks of `test_turns` and `test_crowd_bodies` on the player's widths: not traced.
- The ground's drawing; the day's length.

**Forgotten**
- The region wall (below).
- **A standing body on a road tile's middle.** The tile at the curb is 44 px, its middle 22 px from the curb; the lane's line is 32. A fire truck 53 px wide stood on the tile's middle reaches 4.5 px over the curb.
- The crowd's walkers behind a van on a street across: their lane's line is 18 px from the houses and the van begins at 27.

**Right, and taken**: the signed counts; the prototype (`opus/tile_grid.gd`, the patch); the place rule before the flip; the horn at 2.9 s; the row for the lower sidewalk; that the noise "could come from larger radii and no shape at all".

## Forgotten by both, found in the code

- **The region wall has two holes of 40 px on a street running up.** `StreetSpread.by_bands()` stands one body on each band's middle, and a wall's body is 64 px wide. On 80, 128 and 80 px the bodies cover 8 to 72, 112 to 176 and 216 to 280, so 40 px are free on each side of the road's body. On a street across the holes are 20 px.
- **`EventScheduler._closes_the_band_by_its_own_placement()` reads one sidewalk width** (`StreetLattice.sidewalk_px()`). It needs the width of each direction, and a row whose two answers differ.

## Where they differ, decided

| Point | Fable | Opus | Decided | By |
|---|---|---|---|---|
| Tiles across a street up | 6: road 64, 64 | 7: road 44, 40, 44 | **7** | the prototype ran whole dawns on it; three pieces of work in flight count on 7; no tile over 48 |
| The grid's object | two axes, in W1 with the widths | `TileGrid`, at 32 first | `TileGrid`, widths in a later step | it exists and gave main's dawns by hash |
| The vehicle's place | in I | before the flip | **before the flip** | 32 to 38 px free otherwise |
| Noise | as signed | a second share, 0.8 | **one scale of 1.25, no shape** | at these widths the two shares are one number |
| Amber | 2.4 s | 2.3 s | **2.4 s** | need 2.27 s; a tenth of room, as 2.0 has over 1.88 |
| Horn on 128 px | 2.8 s | 2.9 s | **2.9 s** | need 2.78 s; 2.8 leaves one tick |
| The ground | each tile's picture into its rectangle | cells of 4 px | **into its rectangle** | the cell count |
| The corner | withhold the tile by formula | move, then withhold | **withhold** | check before accepting |
| A man with a leaf blower | no wall by such a body alone | accept the 29 px | **accept** | he is a wall by his noise (54 points), not by his body |
| F | now | after #2416 | **after #2416** | shared files |
