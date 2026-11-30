# merry-walrus — The events' unit draw is made a piece at a time, four candidate tiles a tick · 2026-11-29

**Found.** A unit's draw is a few judge offers, each 20 to 110 ms on its first ask of a row: `LocationFit._own_ground()` scans the city once a row a day, and the first unit to ask for a row paid for it. With the scans done as the walk starts, the rest of a unit is pieces of at most about 10 ms (one candidate tile of an offer).

**Built.** `UnitDraw.prepare()` works every row's ground out at `EventsAhead.start_day()`. A unit's draw is a job (`DrawJob`, `MarbleDraw.begin()`; `draw()` is `begin().finish()`, one code path) made a piece at a time: a bag question (`ViewBag.next_to_ask/take/refuse`), a row's layout, one candidate tile of the judge's offer (`OfferJob`, `LocationGround.begin_offer()`). `UnitDraw.step_towards()` runs one job `EventsAhead.DRAW_TILES_A_TICK` (4) candidate tiles a tick (a count, never a time, so which units have drawn when a beat looks for ground does not depend on the machine) for a unit beyond the stream radius, and a draw begins only once every lower-ranked touching unit has drawn. A beat that would stand in or beside the unit whose draw is under way (`WalkSiting`, `UnitDraw.is_drawing_in_or_beside()`), laid or moved, finishes that draw first and is then judged among everything, as the mast and the dusk fire do; no wait is left. The route-line rule reads the plans once an offer.

**The count, chosen by measurement.** `tests/probes/walk_rows.gd` over 3 cities (seed 90210) x days 1 to 14 = 42 walks, at 1, 2, 4 and 8 tiles a tick (`WALK_ROWS_TILES`; the machine at 0.3 per core, `tools/machine-quiet.py`). `WN` is a tick's step of a draw beyond the stream radius; `WI` is a draw finished at once because she came within the stream radius before it was done (the walk's first ask apart); `WE` counts the frames of either over a 60 Hz frame (16.7 ms):

| tiles a tick | ticks stepped | tick p99 / worst | draws finished at the radius | worst of those | ticks over 16.7 ms | finished over 16.7 ms | over 16.7 ms in all | over 8.3 ms in all |
|---|---|---|---|---|---|---|---|---|
| 1 | 30227 | 2.8 / 8.9 ms | 68 | 58.9 ms | 0 | 20 | 20 | 30 |
| 2 | 19838 | 3.9 / 9.7 ms | 40 | 49.8 ms | 0 | 10 | 10 | 24 |
| 4 | 13409 | 5.2 / 12.1 ms | 18 | 49.5 ms | 0 | 8 | 8 | 35 |
| 8 | 10477 | 7.7 / 26.6 ms | 10 | 61.2 ms | 11 | 2 | 13 | 95 |

A draw takes at most 1252, 626, 313 and 157 ticks (30 Hz probe ticks). Fewer tiles leave more draws unfinished when she comes within the stream radius; more make a tick's own draw a frame over. **Four has the fewest frames over a 60 Hz frame (8 in 42 walks), and the worst frame is the same at every count (50 to 61 ms)**: it is a draw finished at the radius, and no count removes it. Four was picked on the frames over 16.7 ms; two has fewer over 8.3 ms (24 against 35).

**A pick open to overturn: the bar is "deterministic and every placement rule held", not "identical to main".** A draw spread over ticks means a beat can look for ground while a unit that main had drawn is not yet drawn, so a beat may land where main would not have put it, and the units that draw round it draw differently. The same seed and the same walk give the same rows at any machine load and at the same tile count; the spacing every event keeps and a lethal field kept clear hold over every placed plan.

**Determinism and the rules, at 4 tiles a tick.** `WF` (every unit's name and rows, hashed), `WG` (pairs nearer than the spacing, pairs inside a lethal field), `WS` and `WR`, 3 cities x 14 days on each of two sets (seeds 90210 and 40123), once at 0.3 per core and once with eight busy loops beside two probes (load up to 200): all 114 lines of each set byte-equal between the two loads. `WG`: no pair breaks the spacing and none stands in a lethal field, over all 84 walks, on this head and on the merge base `d64b79a0e`; no draw was finished by a beat in these walks (`WG`'s last column is 0).

**Differences from the merge base** (`WF`, 84 walks, the base's probe patched to print the head's line):

| tiles a tick | 90210 set | 40123 set |
|---|---|---|
| 1 | day 3, city 1 differs (115 rows against 114) | day 3, city 1 differs |
| 2 | equal | day 3, city 1 differs |
| 4 | equal | day 3, city 1 differs |
| 8 | equal | equal |

At 4 tiles one walk of 84 differs: day 3, city 1 of the 40123 set, 76 rows both sides, a different place for one of them. Day 3's fire (the burning building her walk lays ahead of her) stands on ground a drawn unit left empty (`WS 3`: in-undrawn 4, in-empty 15) where the base stood it in a unit that had not drawn (in-undrawn 5, in-empty 14), and the units that draw round it draw differently; `WR` there counts no unit differing from the dawn drawn whole (the base counts 1). It is a consequence of the count: **which units have drawn when a beat looks for ground depends on the count a tick, which a budget changes by design**, and no beat met a draw under way in these walks. The line is the same at every machine load, and it differs from the base at 1 and 2 tiles and equals it at 8.

**The frame record, headless** (`--route mark,task,calm,home --no-title --invincible --frame-record --after 60 --quit-when-still 3`, four rounds interleaved head, base, one tree at a time; load before each run 2.8 to 5.3 on 8 cores, another agent's Godot beside it, so the runs are not like for like with a quiet machine, but head and base alternate under the same load). The events' tick is `events` plus `unit_draw` per frame; frames over 16.7 ms are `frame_usec` less `rig_usec`, per minute of walk:

| walk | | events+unit_draw max | p99 | p95 | frames over 10 ms | frames over 16.7 ms a minute |
|---|---|---|---|---|---|---|
| seed 4242 day 1 | base | 47.3 to 52.4 ms | 2.3 ms | 1.7 ms | 4 to 5 | 14.2 |
| | head | 16.1 to 29 ms | 2.5 ms | 1.8 ms | 2 to 4 | 14.2 |
| seed 777 day 8 | base | 60.6 to 71.1 ms | 2.9 ms | 2.4 ms | 6 to 8 | 11.8 |
| | head | 60 to 65.5 ms | 3.3 ms | 2.5 ms | 4 to 7 | 11.6 |

Seed 4242's 50 ms draw at 18.4 s is spread (9 ms on the head). Seed 777's 63 ms draw at 4.3 s, 375 px from the doorstep, is a unit finished at the stream radius on both trees: the same frame, the same cost. The first frames of that walk fall from 60 ms to 27 ms.

**Windowed** (`tools/run.sh` with the same flags, no window raised, `ps` after showed no Godot of this checkout left; every frame drawn): most windowed runs ended in their first seconds (a one-frame record, or 0.01 to 0.06 minutes), the cause not found, so the comparison rests on the five that ran 0.2 minutes or longer: base 0.36 and 0.42 minutes, 58 frames over 16.7 ms in 0.78 minutes (74 a minute); head 0.77, 0.23 and 0.26 minutes, 56 frames in 1.26 minutes (44 a minute). The events' tick max is 47 and 48 ms on the base and 14 to 16 ms on the head, seed 4242 day 1. Machine load 0.4 per core. The figures are indicative and not a bar.

**Left.** The draw of a heavy unit takes up to 313 ticks at 4 tiles and is finished at once when she comes within the stream radius before it is done (the 50 to 60 ms spike that remains, 8 times over 16.7 ms in 42 probe walks; seed 777 day 8 at 4.3 s): `name-the-events-spikes.md`. Day 3, city 1 of the 40123 set differs from the base, as above. `EventStreaming.add()` takes 58 ms on the first frame of seed 777 day 8, recording one plan's body. A person has not played a day on this head and felt it.
