# spry-tapir — no route crosses or runs beside another open park (R2), part C of inbox #1950 in lilac-koala · 2026-12-03 · not from an entry

Inbox #1950, part C of three. **R2 is pick 3 of the design and the one most open to overturn**: a route on its way to
a park does not cross another open park and does not walk either sidewalk of one of its streets. It is one clause of
the growth graph and can be dropped without touching parts A and B.

## What the rule is

`RouteTree._is_another_areas()`, called from `_is_off_the_growths_graph()`: the ground of every open growable area
and every tile of the streets that hold a cell of its edge are out of the graph every probe walks, the trunk and the
spur included. A junction box is out of no set, so a route still crosses at a park's corner. The doorstep's own nodes are
exempt. The witness (`for_the_run()`) keeps the old growth, so no city moves.

**The fallback.** A branch with no way home under R2 is grown again with the clause off (`_grow_a_branch()`); the trunk
and the spur try R2 on with the main road avoided, then R2 off with it avoided, then both off (`_path_by_the_rules()`).
Each fallback is counted (`_r2_fallbacks`, and `_r2_fallback_areas` for branches). The tutorial route's own search runs
without R2: its route is laid ground. The ways caches exist once per mode.

## Measured, `tests/probes/route_ends_at_park.gd`, 26 city seeds, days 1 to 14, part B's head then this branch

| | part B | this branch |
|---|---|---|
| routes | 4624 | 4604 |
| routes standing on another open park's streets | 1770 (13295 cells) | 0 |
| routes crossing another open park's ground | 1056 (11923 cells) | 0 |
| streets beside an open park on the tree | 2254 (another area's route 2249) | 1 (the spur's fallback) |
| probes grown again without R2 | 0 | 1 (seed 5267, day 14, the power-station spur; no branch) |
| reachable areas with no branch | 0 of 2783 | 0 of 2783 |
| second route offered | 1841 of 2783 | 1821 of 2783 |
| own edge cells per route | exactly 1 on all | exactly 1 on all |

Per day: cells per route (median, longest), seals on open parks' streets, and of those the seals covering a cell of the walk.

| day | cells B | cells C | seals B | seals C | covering B | covering C |
|---|---|---|---|---|---|---|
| 1 | 73, 339 | 70, 398 | 974 | 1293 | 16 | 19 |
| 2 | 75, 472 | 68, 422 | 1015 | 1285 | 4 | 5 |
| 3 | 76, 363 | 63, 340 | 927 | 1303 | 4 | 3 |
| 4 | 62, 299 | 64, 416 | 1104 | 1457 | 2 | 1 |
| 5 | 71, 361 | 67, 408 | 1051 | 1497 | 3 | 0 |
| 6 | 68, 412 | 67, 385 | 1058 | 1448 | 3 | 3 |
| 7 | 73, 449 | 72, 338 | 1021 | 1451 | 3 | 2 |
| 8 | 66, 328 | 67, 450 | 1066 | 1401 | 3 | 3 |
| 9 | 68, 386 | 74, 395 | 481 | 625 | 0 | 0 |
| 10 | 71, 344 | 62, 276 | 469 | 569 | 2 | 1 |
| 11 | 73, 434 | 70, 434 | 396 | 476 | 0 | 1 |
| 12 | 68, 446 | 65, 462 | 457 | 577 | 2 | 0 |
| 13 | 67, 406 | 66, 537 | 315 | 412 | 0 | 0 |
| 14 | 70, 388 | 68, 357 | 323 | 402 | 1 | 1 |

The median route length is flat; the longest grows where a branch detours round a park. The seal planner is unchanged: with
every park street off every other route, it seals more of them.

## Seals beside an end cell

`tests/probes/seal_end_cells.gd`, 200 cities, days 1 to 14, part B's head then this branch: seal bodies covering an end cell 0 and
0, on a precinct 0 and 0, end cells touched 0 and 0, seal bodies covering the walk 360 of 640534 and 343 of 644179. The end-cell
rule of the seal planner holds on every day, with no change to the planner; `test_seals`'s real-day test holds it on two
cities.

## Picks open to overturn

1. R2 itself, for every open park (the narrower reading, R1 alone, is part B).
2. A box at a park's corner is not barred, so a route may pass the junction beside a park.
3. The fallback is per probe and counted, not per street: a branch is never left off the tree.
4. The tutorial route's search runs without R2.
5. **The witness does not apply R2** (`for_the_run()`, as it does not apply R1, part B's choice in tiny-toad): the
   generator places a city's dead ends against a witness that still walks parks' streets, so no city moves. The cost:
   a day's tree can need R2's fallback where a witness grown by R2 would not have let the generator place a dead end
   that forces one. Measured on day 14's spur only, cities 5267 and 627221 (the review's 40 cities), and never on a
   branch. The fallback is part B's growth, so it can lose no area part B kept.

## The branch fallback, held by a hand map

No city of the probe's 26 or the review's 40 falls back on a branch, so `tests/test_route_tree.gd` holds it on a hand
map (`StreetMap`): a park at block (8,5) with an open park on each of its four diagonal blocks, so every street leaving
one of its corners is another open park's street. Its branch is on the tree, `_r2_fallback_areas` names it and only it,
and its route stands on a diagonal park's street. Dropping the reset of `bars.reach` before the regrowth, or returning
before it, fails the test (2 failures each). The seed-pinned case (5267, day 14) is the spur's and is named so.

## Pinned fixtures moved with the tree

Re-picked to a seed that holds, nothing loosened: `test_route_rules` city 4243 to 4246; `test_resistance_reach_relocated`'s
day-12 no-room city 20 to 46 (21 to 40 had none); `test_seals` end-cell cases now (27918, 3) and (162337, 3); `trailer-choice`
blower tile (69,61) to (66,60). The route rig's day-6 and day-12 golden walks are re-recorded from the rig's printout. The day-8
golden is replaced by day 10's (run seed 2), so the three goldens still walk one day of each of acts 2, 3 and 4 (days 6,
10 and 12): the new day-8 walk reaches its goal inside the window and idles in a 12 px back-and-forth whose phase
differed on CI's runner, and day 8 on run seeds 1, 2, 3, 5 and 9 each idles that way from about sample 32, so no day-8
walk tried is the same between machines. Day 10 on run seed 2 never idles (its smallest step between samples is
24.6px) and meets no body of the crowd on a turn. Day 13's walk
(run seed 2) stood in for day 8 until the review, which left act 3 with no golden. `tests/fixtures/observed_run_log.txt`
(city 4243) is re-recorded for the days' new walk length, closure and event counts. `test_event_manager_units`' crew case
now picks the first far unit with three rows or more, since the first far unit of city 4242 placed no row once a crew
was laid on its location.

## The day-9 scene recipe

Under R2 the scene recipe `task-09-crossing` lost its gate: street (7,2,1) is no longer a day-9 checkpoint on city 258, and
no other city tried (189 whose alley holds the mark's tile) accepted the recipe as drafted. The recipe has lost its gate the
same way with every route change (part B moved it from city 1917501 and gate (7,1,1) to city 258 and (7,2,1)): a door off
the main road stands only on a boundary street the day's route tree uses (`RegionPlanner.plan_day()`), and a main-road
door stands on every day the region wall does. **The recipe is kept and redrafted on a main-road door** (the orchestrator's
call, open to the player's overturn): gate (8,4,1) on the same city 258, the mark at tile (108,49), one tile into the alley
off the street north of it, her start five tiles west at (103,47). The gatehouse the task names is 594px from the mark (the
other is about 637px); the distance check is 540 to 676px again, its window before part B widened it to 830px for the
827px gate.

The walk reads the mark (tick 67), walks east along the street across the main road for six seconds, back to the main
road's west sidewalk and down it to the gatehouse, is inspected and let through (the task done by tick 640). The robber
the task sends first stands at about 270px south of her on that sidewalk (tick 656), so his approach street is on the
stretch her walk drafts and `draft.include` is empty; he pursues her by tick 670, is within 240px by tick 678, and the
scene ends at 22.7s, before he catches her (about tick 689, where a longer scene pauses as a loss, most likely the
pause the first attempt on gate (8,1,1) met). **The cat stays**: every task scene's bag puts a cat first and asserts that
she saw it, which is a rule of the task scenes rather than of the crossing, and it holds here (in the picture from tick
185) once the first six seconds of walking head away from the mark's robber and the door. A walk heading for the door
from the mark met no cat, nor did one with a four-second leg east. `tools/scene-draft.sh` sends no route event while it
drafts, so the cat's and the robber's ticks are read from runs of the stretch itself.

## Design gaps found

The design expects the fallback on branches; it fired on none in 364 city-days, once on the spur.
