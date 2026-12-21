# curly-marmot — The crowd does not walk where she cannot · 2026-12-20

Step C of the plan of curly-marmot (section 8), pull request #2480. A walker of the crowd slipped by behind a van parked on a street running across, through a strip of sidewalk she could not pass: the van leaves 20 px there on today's sidewalk of 64 and 27 on the player's of 72, and she needs 28. The plan's pick, built here: the crowd's walkers turn round where she must.

## Measured on main first

`tests/probes/curly_marmot_crowd_beside_vans.gd`: hand-drawn maps at both widths, a van on each sidewalk, three one-minute mornings. On streets running across, main stood between 367 and 1250 walker-frames in a strip under 28 px, and let between 56 and 97 walkers past the van. On streets running up, none but one frame on today's width, a walker placed at the van's rounded end in a 25 px strip, which stays.

## What was built

- **A sidewalk lane whose line (the middle of the lane's tile) lies in a free strip under 28 px beside a body is shut to walkers.** `SidewalkStance.lanes_she_cannot_pass()` names the lanes, `BodyStance.lanes_beside_it_she_cannot_pass()` turns them into tiles in the rows the body's pieces stand in, and `EventSpawner.lanes_shut_by()` puts them in `ShutLanes.walkers()`, beside a body's shut car lanes.
- **The map's blocked record keeps one layer for a body's own tiles and these lanes** (`Mover.WALKER_GROUND`). Only `WalkerStrategy` and `ClearGround` ask it, in place of the bodies' layer; no figure on foot and no car is stopped by it.
- A body known only by its tiles shuts no walker lanes, since it has no stance to read the strip from.
- Today's man with a leaf blower, who leaves a strip of 21 px, now turns walkers round too.

With it, the strip frames and the passes on streets across are 0 at both widths. Over 4 cities, days 2, 6 and 11, 24 parked bodies on streets across with 30 s of crowd round each (`curly_marmot_crowd_at_vans_on_real_days.gd`), floor (54.55), contacts (7378) and walker-frames beside a body (12) are equal to main's; flow along those streets is 6216 on main and 6228 here.

**The crowd's step:** over six alternating rounds the branch's least is 0.4% above main's (74792 against 74504 ms; main's own runs spread from 74504 to 76269). With the rule's line out, so the crowd walks exactly as on main, it is 0.2%: the bit test each query now makes in `BlockedLayer.blocks()`. Both are inside main's spread, and are taken as no slower.

## Tried and not kept

- **A crowd-side copy of the bodies' ground**: it would work out where a body stands a second time, beside the one stance.
- **The walker lanes in a layer of their own**: it cost 0.6% of the crowd's step.
- **Testing the tile's middle in place of the lane's line**: the plan speaks of the walker's line, and a lane whose line the body covers is its own ground already.

## Evidence

`docs/evidence/curly-marmot-crowd-beside-vans-2026-12-20/`: the stills (main above, here below), the figures of the three probes and the times.
