# feathery-sparrow — The walk rig's camera leads her as far as the windowed game's · 2026-12-10

Entry: "His thought gives a player who follows the line time to act", its item `the-probes-camera-leads-her-too-far.md` (the plan's part (1), `plan-opus.md` in `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/plan-send-in-view/`; the record `2026-12-08-feathery-sparrow`, departure 3). Evidence: `docs/evidence/feathery-sparrow-probe-camera-2026-12-10/`. The player's words behind the entry: inbox #2066 in velvet-kestrel and inbox #2040 in dappled-hawk; this change is the test rig only and changes nothing the player meets.

## What is built

- `tests/tutorial_walk_rig.gd`'s `FollowCamera` leads her as the windowed game's camera does at a steady walk: **28 px ahead along her facing** (27.96 px walking west, 14.1 px walking south, where the look-ahead is squashed by `Stroller.OBLIQUE_Y`), where it led her 34 px (19.9 px south). The smoothing chases the place she stood `DRAWN_PLACE_LAG_TICKS` (1.88) ticks ago, so the camera trails her 5.88 ticks of her walk, 18 px at `Tuning.WALK_SPEED`, where the tick-wise smoothing alone trailed her 4 ticks. `TutorialWalkRig.following()` builds it, for the rig's own walk and for the suite.
- `tests/test_follow_camera.gd` holds the lead: west 27.96 and south 14.1 within half a pixel, east and west alike, north and south alike, and a walk along the screen's up-down axis leading less. With the extra lag taken out (the mutation) it fails on 33.7 and 19.9 px.

## Why not the plan's suite

The plan held the rig to the real stroller walked on real frames, within a pixel. Measured, that stroller leads her **39.2 px** at a steady walk on a headless run, and the windowed game 28 px (a diagnostic print of the camera's tick place minus hers, windowed, on the first legs of seed 5152's walk, `--walk 1.7w1.6s4.9w3.5s1.4w9.8s --player-view`: 27.96 west, 14.1 south). The tick place (`CameraTickPlace`) is what the drawn frames' smoothing leaves against the interpolated place of the stroller, which stands a tick behind her, and it depends on the frames' own deltas, which a headless run does not give as a window does (`tests/probes/misty_penguin_camera_places.gd` probes the same dependence). So the real stroller on headless frames is no measure of what the windowed game's events read, and the suite holds the rig to the two numbers read off the windowed game. Models of the drawn camera as two 60 Hz smoothing steps a tick against the previous tick's place and the like gave 29 to 32 px and none fitted, so the rig's lag is the one constant, the 1.88 ticks the tick-wise smoothing falls short of 5.88. It is a measurement at a 60 Hz display; another refresh rate moves it.

## What moved, measured on one commit before and after

The gates' probe `tests/probes/dotted_hare_glow_cross.gd` was retired with the glow line (leafy-goose, the glow line goes), so the gates ran on that commit's parent (`55ee5f8c6`, the last with the probe) with this change's rig as the one difference between a pair of runs: day 1's three walkers (`LINE`, `CROSSING` and `HIS`, instant), `HIS` with a 1.5 s reader, `HIS` standing for 2 s (gate 4b, the entry's open gate) and day 2's `LINE`, each over 450 seeds (1 to 150, 1000 to 1149, 1150 to 1299), twelve runs a side, one Godot at a time. Not run: the plan's 1.0 s reader, the other seconds of gate 4b, and the wall and curb places (`GLOW_ASIDE`), for the hours they cost.

Every sight along her heading comes later by the camera's 6 px, about 0.07 s of her walk, which the probe's 0.1 s step shows as one step later on part of the walks and none on the rest:

- **The dog walker's thought**, decided across her heading, does not move: of the walks whose order of thoughts did not change, the same second on 1311 of 1314 walks of the instant runs (one step later on the three walkers of seed 1133), and on 441 of 442 of gate 4b's runs (1133).
- **The market stall's thought**, decided along her heading, goes up one step later on 620 of 1261 such walks of the instant runs and on 208 of 424 of each gate-4b run.
- **Gate 4b is unchanged**: his noise is over the walking decay (6.0 a second) on 441 of 441 landed walks at the 1.5 s reader before and after, and on 223 of 445 for the reader who stands for 2 s, the same walks; 4 of 890 landed walks of the two crossing walkers, as before.
- **First sights in `curly_puffin_sight.gd`** (1714 sights before, 1703 after; the 287 sights its line format did not parse are left out of both): of 1661 sights paired within a seed and a row, 631 are the same second, 1027 one step later, two later by 1.5 s (seed 4462's alley mouse) and one by 4.8 s (seed 4524's construction); 11 things are no longer seen at all, each at an edge of the view (ten seed-and-row groups lose one sight, scaffolding on seed 71808 two). The 34 `DOGWALKER` lines (created, first sight, whole sight, nearest approach) are identical.
- **The suites** of the rig's users pass unchanged (`test_tutorial_dog_walkers.gd`, `test_remembered_park.gd`, `test_wrong_way_on_the_walk.gd`), and `grassy_beaver_dog_walkers.gd` prints the same lines for every camera (its fixed cameras, 23, 31 and 46 px, do not use the lag). `merry_lark_park_junction_sight.gd` moves the first tile a spoiler is wholly in view from -3.0 to -2.8 tiles from the park junction's box (the nearest) and the farthest from 2.2 to 2.3: 0.1 to 0.2 tile. `mossy_plover_day_two_walk.gd` reaches the park, sleeps and gets home on every seed as before; the peak excitement on the walk home is 0.2 to 0.9 higher on 11 of the 24 seeds, and none moves on the way out.

## Findings, reported and not tuned: where a gate moved by more than the 0.07 s

- **Seed 27's** dog walker's *keep away* goes up 1.1 s earlier (10.0 s to 8.9 s) on every walker, and the cafe tables' thought before it is no longer said.
- **Seeds 1129 and 1279**, two of the plan's ten named late seeds (his send refused, then his *keep away*), now say his *cross* (1129 at 8.9 s, 1279 at 9.9 s) on every walker. The other eight named seeds keep their case.
- **The leaf blower's thought** goes from *cross* to *keep away* on seeds 1086 and 1190 (LINE and HIS), is said where it was not on seeds 15 and 1223 (LINE) and 141, 1131 and 1166 (LINE and HIS), and comes before the way-to-the-park thought where it came after on seeds 20, 88, 1030, 1049 and 1296 (every walker).
- **Counts of the summary lines**: a handful of `HELD` and `FIRSTASK` lines differ by one to three walks of 150 (the runs are in `tally.md`); no limit of the plan's gates is crossed.
- **Not measured**: the plan's gates at the wall and curb places, the game's own twelve windowed runs, and the gate probe on today's `main`, which has no glow line to read.

## What the next item reads

"His thought at his first partial sight" is decided along her heading and reads its sight times off this rig; its gates are measured against this one, whose before-and-after files are in the evidence folder.
