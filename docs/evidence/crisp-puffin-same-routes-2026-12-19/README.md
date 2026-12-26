# crisp-puffin: a day's routes worked out faster, the same routes

The profile of `RouteTree.for_day()` before and after the cuts of pull request 2406, the timings of
main's `src/routes/route_tree.gd` against the branch's in turns, and the proofs that every answer is
the same. The measurements are of one machine shared with other agents, so a pair is read against
its partner only; the loads are in the files.

**Source revisions.** The code measured is commit `70c4f687703df5854a4b659091b5ed8d3275c692` (the
pull request's `refs/pull/2406/head` holds it and what was added after it: this folder and the
description). The old code is `origin/main` at `7d22f1bd896b13b290c66024de5a4f43a5fe1441`, whose
`src/routes/route_tree.gd` is the branch's merge base's too. Cuts 1 to 3 are `1d6bb61fc`,
`44d6d1fb1` and `7e85e5730` of the branch; the fourth is the commit above.

**Footprint:** 26 files, 108 KB.

## What was measured, and how it is run again

Each probe is copied to `tests/probes/` of a clean checkout of the revision and run as a suite is,
`tools/test.sh probes/<file>.gd`; for the old code `src/routes/route_tree.gd` is replaced with
`git show origin/main:src/routes/route_tree.gd` and put back after. Every run takes a fresh scratch
directory for its output.

| file | what it is |
|---|---|
| `probes/for_day_time.gd` | the mean time of `for_day()` on ten cities (seeds 90210 + 31 i) on the days 1, 2, 5, 9 and 14: 50 trees |
| `probes/dawn_time_new.gd` | the same ten cities and days, the whole dawn by stage (`tree` is `for_day()`); the probe of `tawny-heron-suite-time-2026-12-15` with `Lattices.game()` handed to `generate()`, which it takes now |
| `probes/for_day_profile.gd` and `laps/*.py` | the laps: each script writes timers into a copy of the `route_tree.gd` of its row (`main.py` the old code, `cut2.py`, `cut3.py`, `cut4.py` for the heads of the cuts) and the probe prints them per tree. A copy is never committed. |
| `probes/route_fingerprint_outside.gd` | `tests/probes/route_fingerprint.gd` for twelve seeds outside its 48, on the game's lattice and on one seven tiles wide up and six across: 336 days and 24 escapes |

## The profile, before and after

Laps in milliseconds a tree (50 trees, ten cities, five days), **inclusive and nested** (the ways filter
runs inside the floods and the walks, so the rows do not add up to the total), the four heads one
after the other in one script, so the load differs a little from one to the next (17 to 23): read the
shares, not the figures. Files `results/profile_<head>.txt`.

| part | main | cut 2 | cut 3 | cut 4 (this head) |
|---|---|---|---|---|
| `for_day` | 1195 | 1028 | 644 | 522 |
| the lattice grid, built anew each day | 166 | 183 | 143 | 126 |
| the floods back from the parks (`_reach_home`, 7 a tree) | 485 | 284 | 232 | 174 |
| the walks home (`_walk_home`, 9 a tree) | 430 | 443 | 172 | 141 |
| the ways filter (`_ways_uncached`, 5.4k nodes) | 238 | 219 | 178 | 130 |
| the second probe of an area (`_shortest_home`) | 58 | 59 | 48 | 42 |
| `end_is_clear` (337 calls, inside the walks) | 26 | 28 | 23 | 21 |
| the tails settled again | 24 | 25 | 23 | 18 |
| a probe adopted into the tree | 25 | 27 | 25 | 19 |

Main to cut 2 is the first two cuts together: the floods back from the parks walk a once-made table
of the graph's steps backwards, and the lattice is asked once a cell (the floods fall from 485 to 284).
Cut 3 keeps a node's open ways under one area's bars (the walks fall from 443 to 172). Cut 4 keeps the
ways filter's answer for a tile.

**What cut 4 measured.** After cut 3 the filter was asked 38k times a tree for about 22k distinct tiles,
because an edge and the one back the other way cross the same tile. With the answer kept a tile it
takes 130 ms where it took 178 in the table, which also differs by load (23 and 19). The two heads
profiled one after the other at a load of about 14 (`results/profile_cut3_beside.txt` and
`profile_cut4_beside.txt`) say the same: the filter 156 to 128 ms (a sixth less), a tree 568 to 523
(a twelfth). That is over a twentieth of the search, so it is kept. **A first version gained nothing**
(`results/profile_cut4_first_version.txt`: 159 ms): it asked the lattice for the map's size on every call,
which cost what the table saved; the size is kept once now. What the memo does not do is make the filter
cheaper per edge: about 38k edges a tree still cost about 3 microseconds each in GDScript, and each
directed edge is asked once.

**What is left in `for_day` and is worked out once or by need.** The grid is built anew each day for a
city that is the same (126 ms, about a quarter of a tree): keeping it needs a change counter in
`CityMap`, a step of its own and the open item of the entry. The floods back from the parks and the walks
home are made once per park, since each park has bars of its own (the record `tiny-toad`). The ways
filter and the table of the steps into a node are made once a tree and mode.

## The same routes

- **The 48 cities of `tests/probes/route_fingerprint.gd`, every day**: 721 lines (`RF` a day, `RFE` a
  city), main's and the head's, equal byte for byte (sha256 `cbbc56c89ab64df21e2314b8f43627c3d7fb11a473b6ee2f53dec0e4ab606171`
  both; `results/fingerprint_48_main.fp.gz` holds the one).
- **Twelve seeds outside the 48** (700001 to 700506 and 800003 to 800508 in steps of 101), **on the game's
  lattice and on streets seven tiles wide and six across**, 14 days each: 361 lines, equal byte for byte
  (sha256 `3b987c82348c05cf6972c98bd5815de85c30dee13ecf812486fc4a39eae2475f` both;
  `results/fingerprint_outside_main.fp.gz`). The probe hashes each day's tree (every branch's routes,
  the cells, streets, rim, gaps, junctions and end tiles), corridor, closures and seals, and each
  escape's chains.
- **After main's generator of an odd width was merged** (`300a37df3`), the same twelve seeds on both lattices,
  main's `route_tree.gd` against the head's on the merge result: 361 lines again, equal byte for byte and equal
  to the lines above (the generator leaves these cities as they were).
- The suites `test_routes_*`, `test_route_tree*`, `test_tutorial_route`, `test_corridor`,
  `test_dawn_tutorial`, `test_route_cells` and `test_checkpoints` pass on the head: no failure.

Limits: the fingerprints cover generated cities; a recipe's hand-changed ground and the odd lattice are
the suites' (CI's) and `generator-odd`'s.

## The time, in turns

`results/for_day_turns.txt`: `for_day()` alone, mean of 50 trees, main and the head in turns (the order
changes each round), the load at the start of the run, after it and after the dawn run beside it:

| round | order | main | head | head / main |
|---|---|---|---|---|
| 1 | main, head | 1432 ms | 749 ms | 0.52 |
| 2 | head, main | 1024 ms | 602 ms | 0.59 |
| 3 | main, head | 1251 ms | 686 ms | 0.55 |

`results/dawn_r<round>_<head|main>.gz` and `results/dawn_turns_loads.txt`: the probe of the whole dawn,
the `tree` stage (`for_day()`, mean of 50 dawns) and the dawn without the city's masts:

| round | main tree | head tree | head / main | main whole dawn | head whole dawn |
|---|---|---|---|---|---|
| 1 | 859 ms | 464 ms | 0.54 | 2489 ms | 2039 ms |
| 2 (head first) | 845 ms | 546 ms | 0.65 | 2432 ms | 2410 ms |
| 3 | 823 ms | 447 ms | 0.54 | 2454 ms | 1984 ms |

The load was 11 to 25 during all of them (the files give each run's), higher than the 459 ms a quiet machine
shows for a tree; round 2's head ran at the time of heaviest load. In all six pairs the head is faster:
a tree takes 52 to 65 percent of main's time, about 55 in the middle.
