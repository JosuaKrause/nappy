# Round 1, the Opus planner

An answer to `critique-of-opus-by-fable.md`, then a joint plan. `r1-fable.md` was not opened.

**New figures here** are from `critique/peaks_whole_period.py` (output beside it): arithmetic over the Opus probe `noise.py`, no Godot. "Checks" is the Fable planner's `fable-critique/checks.out.txt`.

**Words.** A *noise px* is a px as a noise counts it. The *share* is what a px of block counts for. The *fall* is what walking takes off the bar each second. *T3* is the pull request that changes noise, *G* the one that makes the blocks 10 tiles long.

## 1. The twelve points

| | Point | Answer |
|---|---|---|
| 1 | The things that chase her are stretched with no figures | **Right.** They keep plain px. The signed plan ties them to the screen and to a person's time (4.3, 4.4). I do not take the question that goes with it (section 3) |
| 2 | T3 is the first time the game runs the new code; the constant goes 8, 10, 8 | **Right, all four parts.** The stretched class runs from the first step with a share of 1.0; T3 sets 0.8; G stays as signed. The cost table's check proves that 1.0 changes nothing |
| 3 | Disc tests are handed a box or a bound | **Right.** A disc test asks the distance; only the coarse filters ask a box. Spacing has to keep the whole route (`EventPlan.gap_to()`). A beat along a street stays a straight line on this ground, so the same arithmetic does it in noise px |
| 4 | Readers missed | **Right** on her thoughts' stretch of far sidewalk and on the tutorial's street mouth. **Right in part** on the danger edge: our table had it under "the badge", without naming the file. One more that neither plan has: `EventPlan.clearance()`, the ground the park cordon and her walk keep free of an event, reads `field_reach()` |
| 5 | Five figures | **Right.** The truck backing in owes 3.76 s, since its catch does not stretch. The protest is 0.4 under the wall line on a street running up. The pass table showed too few rows, and three where they never stand; section 2 redoes it. The player is told that 16 rows warn for longer. The burnt shell keeps its peak |
| 6 | Who holds the number; the telegraph; the crowd; the names | **Right.** I checked the count: `CityMap` is made in 113 places and the catalogue in 17, each with a lattice. I withdraw my own point 14. The row turns its radii into px before it asks `Tuning`. The crowd needs no change for the shape: `eccentric_distance(Vector2.ZERO, velocity, g)` is the formula |
| 7 | The lattice alone answers | **Right that it happens, and I keep it.** Mapping each axis on its own is what makes everything else exact. The band in a large park is said in `docs/EVENTS.md` and pinned by a check. "Today's city to a noise" was too strong: plazas, courts and alleys did not grow |
| 8 | Steps without files; too much in two of them | **Right.** Section 4 |
| 9 | Along a street across, the silent stretch is 62 px where it is 28 | **Right, and I keep 0.8.** A share of 0.7 would close it there and overfill the streets running up. One number, a third of a second, and the player is told |
| 10 | Lopsided; a pass costs by its place | **Right, and I keep it.** It is the price of the quiet corner. The cost table prints the least and the most |
| 11 | Silent rows half said | **Right.** One sentence for every reader: a row with no noise is measured in plain px |
| 12 | The fork's form | **Right on the form.** It falls away, because I now ask nothing (section 3) |

## 2. The peaks, set over a whole period

**The rule I propose:** a row's peak is set so that its pass at 20 px, averaged over the places it can stand, is today's.

- **Street rows that can stand in a junction box, everything that moves, and the masts:** 16 places over a whole period, box included, on a street across and on one up, weighted equally.
- **Standing rows the catalogue never puts in a box** (the café tables, the market stall, the ice cream truck, the food cart, the truck backing in, the poster crew): over the block.
- **The protest and the firefight:** the box only.
- **The street musician:** inside a block's own ground.

| Row | Peak x | Near: today | mean [least..most] | Far: today | mean [least..most] |
|---|---|---|---|---|---|
| man who shouts | 0.889 | 10.9 | 10.9 [9.2..12.4] | 0.9 | 0.8 [0.4..1.3] |
| loudspeaker | 0.891 | 14.5 | 14.5 [12.6..16.2] | 1.3 | 1.1 [0.1..1.9] |
| curfew's announcement | 0.882 | 73.0 | 73.0 [67.6..77.4] | 33.5 | 33.1 [29.3..36.5] |
| leaf blower | 0.884 | 22.5 | 22.5 [19.4..25.1] | -1.6 | -1.9 [-2.4..-1.5] |
| police patrol | 0.898 | 3.3 | 3.3 [2.6..3.8] | -2.5 | -2.6 [-2.8..-2.2] |
| army column | 0.885 | 29.6 | 29.6 [26.4..32.5] | 22.3 | 22.0 [19.4..24.2] |
| fire truck | 0.887 | 31.7 | 31.7 [29.1..33.9] | 25.5 | 25.6 [23.5..27.7] |
| night raid | 0.892 | 36.3 | 36.3 [34.8..37.4] | 25.9 | 25.8 [24.1..27.4] |
| ice cream truck | 0.882 | -0.3 | -0.3 [-1.5..0.3] | -6.2 | -6.5 [-6.8..-6.1] |
| truck backing in | 0.875 | 5.5 | 5.5 [5.0..6.2] | -5.1 | -5.8 [-6.2..-5.5] |
| firefight | 0.885 | 66.3 | 66.3 [65.7..66.9] | 54.6 | 53.8 [53.2..54.1] |
| dog walker | 0.882 | 15.3 | 15.3 [13.2..16.7] | 0 | 0 |
| loose dog | 0.878 | 28.0 | 28.0 [24.4..30.8] | 0.2 | 0.1 |
| schoolchildren | 0.882 | 13.4 | 13.4 [11.7..14.7] | 0 | 0 |
| cyclist | 0.885 | 5.4 | 5.4 [4.7..5.8] | 0 | 0 |

The output has 32 rows; the chasers, the explosion and the two rows indoors are left out, since they keep plain px.

**Far passes hold as well**, within 0.8 of a point of today's in this table.

**What it costs.** These peaks are about 0.02 higher than those set over the block, so the cost through the middle rises. That figure is read at its dearest, on whichever street is worst.

- **The protest** would be 49.0, over the wall line of 48. It is set by hand at **0.88**: 46.6 through the middle (checks), and a pass of 21.3 where it is 22.9 today.
- **The dog walker** rises from 42.7 to 46.8, 1.2 under the line. No role changes.
- **The cyclist's** full pass is pinned at 16.0 by a suite and would be 17.5. About **0.84** keeps the pin.
- **The loose dog's** mean is 25.3 a second, under the line of 28.3, so it needs no special cut.
- **Loud reaches:** the food cart 29.2 (limit 32), the dog walker 97.3 and the schoolchildren 108.2 (limit 112), also in a junction box.

All of these are start values. T3 sets each from the real cost table.

## 3. The joint plan, one line a difference

| Difference | Proposed | State |
|---|---|---|
| The rule | a distance between two places: a block's px count 0.8, a street's 1, each axis apart | settled |
| Corner, parks, no jump | follow from the rule; no fade, no fork | settled |
| Evenness along a block | accept the drift; print the least and the most | settle on it |
| What chases her | plain px, the row answers it (`EventDef.pursues()`) | settled; **open: told or asked** |
| Day 14's explosion | plain px, peak kept. Its row says it is "sized against the screen and not against taste", and the screen did not grow. The signed plan keeps it too | **open**: the Fable plan stretches it |
| Rows with no noise | plain px for every reader | settled |
| Bodies and catches | plain px. A denied place is the body in px **or** the loud reach in noise px | settled, if Fable takes my point 7 |
| The number | `Tuning.NOISE_BLOCK_SHARE` (new): 1.0 until T3, then 0.8 | settled |
| Who holds it | the lattice, as its fifth number. It makes the one distance object and answers it; the map hands that on, and a map with no streets answers plain px. The arithmetic stays in its own class | settled for me |
| The object | `FieldDistance` (new) with `between()`, `box_round()`, `furthest()`, `place()`; `PlainFieldDistance` and `LatticeFieldDistance` (new) | the names are open to a better one |
| Who picks plain or stretched | the row: `EventDef.measured_by(distance)` (new) is handed the map's distance and answers it or the plain one. It names no map, so the layers hold | settle on it |
| The caret | asks both projected places | settled |
| Placement | Fable's reader table on this object; discs ask the distance, filters ask a box, spacing keeps the route | settled |
| The telegraph | the field's edge by `furthest()`, less a plain core where the core ends the day | settled |
| The cost through the middle | the dearest line: `furthest()` over both kinds of street | settle on it |
| Peaks | section 2 | **open** until Fable agrees the rule |
| The protest | 0.88 as a start | settled |
| The cost table | from T3 a mean over 16 places, with the least and the most; pulsing rows also over the beat, as today | settle on it; its running time is measured |
| The player | no question; five things told (below) | **open** |

**Why no question.** The skill **board** says a choice their words leave open "is built on My pick and played, not asked", unless a pick cannot be built, is very costly to undo, or would overturn what they asked for. Neither crossing nor the chasers is any of these; each is one number or one line to turn over. The record does say that what carries across is "not settled by these words", so it must be **told as our pick**, in the pull request and under "Proposed, not asked for".

**Told:**
1. Crossing the street gets her as far out of a noise as today.
2. What chases her, and the last explosion, keep their round reach.
3. Peaks come down by about a ninth, because a block takes longer to walk.
4. Sixteen rows warn for longer, the firefight by 1.2 s.
5. The quiet between two noises is a third of a second longer along a street running across.

## 4. The steps

Each builder reads its file list again from `origin/main`. Suites go with their files.

| | Mechanism | Files | Waits on | Changes in play |
|---|---|---|---|---|
| **N0** | the cost table shows the far sidewalk: a column at the far sidewalk's middle, asked of the lattice | `tools/cost_table.gd`, `tests/probes/m174_pass.gd`, `docs/COSTS.md` | nothing | nothing |
| **N1** | the caret prices each sample at the two projected places | `src/world/excitement_source.gd`, `src/events/simulation/event_excitement.gd`, `src/crowd/crowd_excitement.gd` (its override takes the new argument); `tests/test_prediction_reuse.gd`, `tests/fixtures/prediction_reference.gd` | #2341 (men pop out of a vehicle), which changes `event_excitement.gd` | nothing, to a float's rounding |
| **N2** | a field is priced by the distance its map answers, share 1.0 | new: `src/field_distance.gd` and its two kinds. Changed: `src/city/street_lattice.gd`, `src/autoload/tuning.gd`, `src/world/world_map.gd`, `src/city/city_map.gd`, `src/ground_shape.gd`, `src/events/data/event_def.gd`, `parts/field_spec.gd`, `src/events/simulation/event_instance.gd`, `event_excitement.gd`, `warning_board.gd`, `behaviours/event_flock.gd`, `event_route_walk.gd`, `event_investigation.gd`, `src/player/hints/far_sidewalk.gd`, `seen_things.gd`, `src/ui/danger_edge.gd`, `src/dev/debug_layers.gd`, `tools/check_lattice_readers.py`, `tools/layer_map.py` | N1, #2341, and the branch for lanes and turns, which holds the lattice, the map, `tuning.gd` and `ground_shape.gd` | nothing; the frame's cost is measured |
| **N3** | a plan is handed its map | `event_plan.gd`, and the 16 files that call `EventPlan.new()` | nothing | nothing |
| **N4** | what a day places asks the distance | `src/events/model/`: `event_plan.gd`, `plan_boxes.gd`, `street_invalidation.gd`, `mast_sites.gd`, `event_scheduler.gd`; the street rules for doors, calm, route ground, sidewalk, line and pacing; the dawn phases for masts, ambient rows, spoilers and the ruled roadblock; `src/routes/seal_planner.gd`; `src/events/simulation/event_director.gd`, `nearby_plans.gd`; `src/dev/scene_recipe_runtime.gd`, `dev_rig.gd` | N2, N3 | nothing: the placement probes, main beside the branch |
| **N5** | the contracts ask it: telegraph, crouch, created outside its field, cost through the middle | `src/events/data/event_def.gd`, `src/autoload/tuning.gd` | N2 | nothing |
| **G** | as signed; the share stays 1.0 | as signed | as signed | as signed |
| **T3** | the share 0.8, the fall 5.4, the peaks and the telegraphs | `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `tools/cost_table.gd` and `m174_pass.gd` (the places, least and most), `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md` | N0 to N5, and the signed plan's order | noise that fills a block as it does today |

N2 to N5 are tested at 0.8 on the lattice fixture of 10 before the game uses it. N4 also holds that all six masts find a place there.

## 5. Open

1. **Told or asked**, for the chasers and for crossing. I say told, by the **board** rule.
2. **Day 14's explosion.** I say plain px.
3. **The peaks' rule** of section 2, and equal weight for the two kinds of street.
4. **The dog walker at 1.2 under the wall line.** I accept it. If Fable wants more room, his peak set over the block (0.85) gives 44.6, and his pass is then 14.3 where it is 15.3 today.

**What would change my mind:** on 2, a figure showing the escape's explosion reads too weak on the longer blocks; on 3, a count of where the day stands its things on blocks of 10 that is far from even along a period.
