# curly-marmot — The crowd does not walk where she cannot · 2026-12-20

Step C of the plan of curly-marmot (section 8), pull request #2480. A walker of the crowd slipped by behind a van parked on a street running across, through a strip of sidewalk she could not pass: the van leaves 20 px there on today's sidewalk of 64 and 27 on the player's of 72, and she needs 28. The plan's pick, built here: the crowd's walkers turn round where she must.

## Measured on main first

`tests/probes/curly_marmot_crowd_beside_vans.gd`: hand-drawn maps at both widths, a van on each sidewalk, three one-minute mornings. On streets running across, main stood between 367 and 1250 walker-frames in a strip under 28 px, and let between 56 and 97 walkers past the van. On streets running up, none but one frame on today's width, a walker placed at the van's rounded end in a 25 px strip, which stays.

## What was built

- **A sidewalk lane whose line (the middle of the lane's tile) lies in a free strip under 28 px beside a body is shut to walkers.** `SidewalkStance.lanes_she_cannot_pass()` names the lanes, `BodyStance.lanes_beside_it_she_cannot_pass()` turns them into tiles in the rows the body's pieces stand in, and `EventSpawner.lanes_shut_by()` puts them in `ShutLanes.walkers()`, beside a body's shut car lanes.
- **The map's blocked record keeps one layer for a body's own tiles and these lanes** (`Mover.WALKER_GROUND`). Only `WalkerStrategy` and `ClearGround` ask it, in place of the bodies' layer; no figure on foot and no car is stopped by it.
- A body known only by its tiles shuts no walker lanes, since it has no stance to read the strip from.
- **Every body that leaves such a strip turns walkers, not only a van.** On today's streets: the delivery van and the skip on a street running across (20 px up the screen of them), the reversing lorry's nose on streets of both kinds (20 px toward the curb, the curb lane shut), and the man with a leaf blower (21 px each side, both lanes shut). On the player's streets: the delivery van and the skip across (27 px), the ice cream van, the moving van and the repair van across (24 px), the lorry's nose (27 px up, 26 across), the leaf blower across (25 px each side; 29 on a street up, which she passes), and any body 32 px wide on its sidewalk's middle, as the plan puts the steam vent (20 to 24 px a side). The moving van, the repair van and the ice cream van on today's streets leave 16 px, whose edge is on the houses' lane's line, a tile already theirs; on a street running up no van leaves a lane.
- **A walker she pushes is kept out of that ground** (`Crowd._pushed`, review finding 7): a push slid a walker at a van's end 3 px into the strip, from where it walked on by behind the van. `WALKER_GROUND` is now a day's layer a mover standing in may walk off, like `TODAY` (`Mover.LEFT_FROM_INSIDE`, which the swept step and the navigator ask), so a walker already in the strip is pushed over the ground as any other and stops at the houses.

With it, the strip frames and the passes on streets across are 0 at both widths, and near the van fewer walkers stand and fewer bump into each other (on today's street across, walker-frames near it 13583 on main and 10331 here, contacts 1107 and 681): no crowd piles up at a van on the hand-drawn streets.

**The real days do not bear on a pile-up.** A first run took the first two parked bodies a day on streets across over 4 cities, days 2, 6 and 11: 14 of its 24 were moving vans, whose edge on today's sidewalk is on the lane's line, a tile already theirs, so the rule shut nothing new there, and main's walkers came beside the other ten in 12 frames; its equal figures (floor 54.55, contacts 7378) said only that the crowd hardly met the change (review finding 5). The probe now takes only bodies whose strip holds a lane's line (20 delivery vans and 4 skips). The floor is equal (42.85), contacts 4347 on main and 4312 here, flow 5978 and 5971, and beside-frames 9 on main and 160 here, 151 of them one walker: on seed 4242's day 2 a second skip stands three tiles along the same sidewalk, the crowd starts a walker on the two tiles between them, and with both strips shut it paces a stride, 35 px, from one strip to 29 px short of the other, for the whole 30 s.

**A walker shut between two bodies goes in until the next tile is shut and turns there, as M156 has it** (PLAYTEST-78: the pacing PLAYTEST-66 complained of came from walkers never walking to the edge, and walkers go into a section until they cannot go on), as main's walker does at any barrier. The rule makes more such stretches than two footway-filling bodies made on main. An about-face costs a stride (`LaneMover._turn_round()`), so on two open tiles the walker paces one stride and never covers the stretch. Measured in a rig of two vans on one sidewalk:

| open tiles | the walker's pace | about-faces | its ends |
|---|---|---|---|
| 2 (64 px) | 35 px, one stride | one every 0.58 s | from one strip's edge to 29 px short of the other, or 14 and 15 px short of both, by where it starts |
| 4 (128 px) | 65 px | one every 1.08 s | about 31 px short of each strip |
| 5 (160 px) | 97 px | one every 1.62 s | about 31 px short of each strip |

From three open tiles up it turns a tile short of each strip, as a walker turns at any barrier where there is room for it.

**A walkers' pocket was built and taken out:** the orchestrating session's instruction had a stretch of at most two tiles refused to placement and its walker recycled unseen, under a reading of PLAYTEST-66 that PLAYTEST-78 corrected, so it reversed M156. Its review found a walker on three open tiles paced the same 35 px as on two, and each rebuild of it took 10 to 19 ms on a real day.

**The crowd's step:** over six alternating rounds of the first run's 24 bodies, the branch's least is 0.4% above main's (74792 against 74504 ms; main's own runs spread from 74504 to 76269). With the rule's line out, so the crowd walks exactly as on main, it is 0.2%: the bit test each query now makes in `BlockedLayer.blocks()`. Both are inside main's spread, and are taken as no slower. On the probe's new bodies, four alternating rounds give main 75015 to 75818 ms and the branch 74936 to 76510: the branch's least is 0.1% under main's.

## Tried and not kept

- **A crowd-side copy of the bodies' ground**: it would work out where a body stands a second time, beside the one stance.
- **The walker lanes in a layer of their own**: it cost 0.6% of the crowd's step.
- **Testing the tile's middle in place of the lane's line**: the plan speaks of the walker's line, and a lane whose line the body covers is its own ground already.

## Evidence

`docs/evidence/curly-marmot-crowd-beside-vans-2026-12-20/`: the stills (main above, here below), the figures of the three probes and the times.
