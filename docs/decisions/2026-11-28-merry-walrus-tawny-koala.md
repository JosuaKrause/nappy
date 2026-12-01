# merry-walrus — Working ahead costs a count where nothing moved, and an offer takes a step a tile · 2026-12-01

The second change of the game's lag item "spread one unit's draw over frames" (the player's ask is that
the game is very laggy, speckled-elk #1811; the item itself is proposed, not asked for). It builds the
cheaper re-read of a kept draw, which the record `merry-walrus-golden-penguin` measured as most of the
`unit_draw` its change added, and design step 5, an offer in steps. Steps 6 to 8 (the rules in steps,
the days' tests and the probe's second pass, the docs) stay in the item
`spread-a-units-draw-over-frames.md`.

## What was built

- **A kept draw is read again for the price of a count.** `UnitDraw.read_one_again()` read one kept
  draw's list in full every tick (`_among_of()`, then `MarbleDrawJob.was_begun_among()`: 70 to 100 us).
  What a draw reads of the locations moves only where a beat her walk is laid or given back or a plan is
  assigned, so `DayLocations` counts those writes (`standing_writes()`: `take_for_her_walk()`,
  `give_back()`, `assign()`, `assign_to()`; a draw's own recording is left out, since the rows a kept
  draw read are the plans the recording writes) and `UnitDraw` keeps, for each kept draw, the count it was
  last known to read what its unit reads at. The list is read in full only where the count moved, or where a
  kept draw the unit read was dropped or drawn afresh (that erases the stamps of the units touching it, which
  no write of a location counts). A change neither finds is found at the draw's turn, which reads the list in
  full as before, so the count decides how soon a stale draw is worked out again and never whether one is used.
  `UnitDraw` is handed the day's locations (`DawnDraw` hands them; it is a required argument).
  **No exact read every N asks.** A first cut read a kept draw in full every 16th ask for a plan changed in
  place (`EventPlan.line_version()`); the review found it steps in lockstep with the round robin (one slot
  of 2, 4, 8 or 16 kept draws) and found no in-walk change it catches: `stand_where()` sits between a counted
  give-back and a counted take, `stand_as_a_mast()` follows a counted take, `came_at()` and
  `lay_off_her_path()` are a walk drawn whole or after the day. The turn's full read is the safety net for
  any such change.
- **An offer in steps.** `RuledLocationGround.begin_offer()` answers an `_Offer` that keeps what
  `_first_valid()` kept in locals; one `advance()` builds the next tile's candidate and asks the day's
  rules of it once. `offer_on()` (a beat's siting) and `offer()` run the same object to its end.
  The ground-alone memo is told through a callback at the offer's end. `LocationOffer` is an offer
  answered already or a base for one that takes steps (`in_one_step()` is gone).
  `StreetInvalidation.is_reading_among()` tells an offer resumed after another ask announced its own
  list to announce its list again (a matter of cost, never of the answer).
- **The three notes of the review of #1891.** A draw dropped for reading something else before its turn is
  `STALE` in the run log's `ahead` line, not "not begun" (`UnitDraw.readiness()`); the drop branch of
  `work_ahead_towards()` has a test; `is_worked_out()` beside `readiness() == READY` in
  `tests/test_event_manager_units.gd` is gone.

## The count is a pick, open to the player's overturn

The design (open point 5) offered three ways to find a stale kept draw: at its turn only, one re-read a
tick, or a count of her walk's writes that `UnitDraw` compares; the item named the count first. A
first cut kept the count per unit (the writes of the unit's locations and its touching units', summed
a read) and left a tick's median at 35 to 40 us (one round: `unit_draw` in all 156, 113, 163 and 180 ms on
four walks against main's 172, 128, 206 and 210), most of it the method calls of that sum. The day's one count of standing writes costs a comparison and brings the tick to 10 us; it
re-reads every kept draw in full once after any write anywhere, where the per-unit count would re-read
only the units it reaches. Writes are a few a walk, so what is spent is a handful of full reads, one a
tick. Turned down: a re-read less often (a draw found stale a second or more late, and the run log's
lines would depend on the cadence). Nothing in the player's words asks for either.

## Placement is main's

`unit_draw_fingerprint.gd` (10796 lines), `director_placement_fingerprint.gd` (2370) and
`cordon_placement_fingerprint.gd` (21699) print the same lines on this change as on main (`diff` of
their output with the runner's own lines left out). They draw every unit whole, so they hold the
offer's conversion and not working ahead. Working ahead is held by the generated day walked under four
clocks (`tests/test_event_manager_units.gd`, one clock that steps once a tick, so a draw is an offer
taken a tile at a time), which passes, and the cross-city days suite is step 7. `tests/test_ruled_location_ground.gd`
holds that an offer taken a step at a time answers what the whole offer answers, builds each candidate
once and in order, announces its list again only where another was announced, and tells the memo at its end.

**A whole draw costs no more** (`tests/probes/walk_rows.gd`, 18 cities, 14 days, two reaches, main and the change run one
after the other, not interleaved, on a machine that was busy for both): every placement line (`WH`, `WD`, `WV`, `WK`, `WM`,
`WC`, `WZ`, `WB`, `WL`, `WR`, `WS`, `WU`: 1605 lines) is equal, and `WQ all`, one unit's whole draw in microseconds (median, 99th percentile,
worst), reads 401, 15881, 87902 on main and 377, 14210, 78930 on the change at the item's relation, and 406, 14951, 87905
against 389, 14635, 88198 at the 270 px reach: not shown to cost more, which is the claim made (not that it costs less).

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own
length (seeds and days 4242/1, 12345/3, 777/8 and 4242/12 as the first record; and 67/12), main
(`057c2bfed`, the merge of #1891) against the change in alternation, three rounds, the order swapped in the
second, `tools/machine-quiet.py --record` before and after every run. **The machine was busy for part of
the runs** (1-minute load 0.17 to 0.54 per core against the bar of 0.25), recorded beside each run: the
reading before and after of each run is kept in the table's last column. Rounds are shown as a/b/c.

| walk (seed/day) | tree | frames with unit_draw | p50 ms | largest ms | over 2 ms | over 4 ms | over 8 ms | over 16.7 ms | unit_draw in all, ms |
|---|---|---|---|---|---|---|---|---|---|
| 4242/d1 | main | 1132/1133/1133 | 0.051/0.058/0.055 | 8.6/8.53/9.09 | 20/19/19 | 6/6/8 | 1/1/2 | 0/0/0 | 159/167/181 |
| 4242/d1 | change | 1132/1132/1132 | 0.01/0.01/0.01 | 5.75/6.3/7.34 | 24/25/26 | 2/4/6 | 0/0/0 | 0/0/0 | 119/133/141 |
| 12345/d3 | main | 1244/1244/1244 | 0.047/0.051/0.049 | 4.55/4.54/4.38 | 7/7/9 | 2/2/2 | 0/0/0 | 0/0/0 | 110/117/118 |
| 12345/d3 | change | 1244/1244/1244 | 0.008/0.01/0.008 | 4.58/3.87/4.49 | 7/9/9 | 2/0/2 | 0/0/0 | 0/0/0 | 73/77/77 |
| 777/d8 | main | 2151/2152/2152 | 0.05/0.049/0.055 | 5.62/5.76/5.51 | 6/5/8 | 1/1/1 | 0/0/0 | 0/0/0 | 186/179/221 |
| 777/d8 | change | 2152/2152/2151 | 0.013/0.012/0.011 | 5.87/5.58/7.68 | 6/5/9 | 1/1/1 | 0/0/0 | 0/0/0 | 117/111/140 |
| 4242/d12 | main | 2586/2585/2585 | 0.052/0.052/0.055 | 3.89/3.89/5.59 | 5/5/5 | 0/0/1 | 0/0/0 | 0/0/0 | 204/211/236 |
| 4242/d12 | change | 2585/2585/2585 | 0.01/0.01/0.01 | 4.02/3.83/6.09 | 5/5/6 | 1/0/1 | 0/0/0 | 0/0/0 | 116/115/148 |
| 67/d12 | main | 3732/3731/3736 | 0.05/0.052/0.052 | 8.73/8.12/8.57 | 15/15/18 | 5/5/6 | 1/1/2 | 0/0/0 | 338/352/368 |
| 67/d12 | change | 3733/3731/3733 | 0.013/0.011/0.011 | 7.99/7.83/5.42 | 20/23/22 | 4/4/4 | 0/0/0 | 0/0/0 | 219/227/225 |

| walk | tree | frames over 16.7 ms a minute, frame less rig | day start, ms | load per core before-after, per round |
|---|---|---|---|---|
| 4242/d1 | main | 4.8/7.9/4.8 | 1455/1460/1420 | 0.331-0.35 / 0.355-0.368 / 0.251-0.26 |
| 4242/d1 | change | 3.2/3.2/3.2 | 1484/1493/1429 | 0.35-0.31 / 0.477-0.355 / 0.26-0.233 |
| 12345/d3 | main | 2.9/7.2/4.3 | 1176/1195/1158 | 0.31-0.289 / 0.49-0.402 / 0.233-0.22 |
| 12345/d3 | change | 2.9/8.7/2.9 | 1247/1253/1156 | 0.289-0.298 / 0.539-0.49 / 0.22-0.219 |
| 777/d8 | main | 5/3.3/3.3 | 1547/1544/1511 | 0.298-0.322 / 0.369-0.316 / 0.219-0.196 |
| 777/d8 | change | 3.3/3.3/17.5 | 1565/1536/1507 | 0.322-0.365 / 0.402-0.38 / 0.2-0.172 |
| 4242/d12 | main | 4.2/4.9/5.6 | 1182/1214/1191 | 0.365-0.381 / 0.294-0.266 / 0.172-0.266 |
| 4242/d12 | change | 4.9/4.2/8.3 | 1256/1220/1225 | 0.381-0.431 / 0.316-0.298 / 0.266-0.186 |
| 67/d12 | main | 2.4/1.4/6.7 | 1186/1132/1105 | 0.431-0.368 / 0.232-0.251 / 0.201-0.383 |
| 67/d12 | change | 2.9/3.4/3.4 | 1146/1119/1120 | 0.348-0.477 / 0.266-0.22 / 0.383-0.23 |

Reading, said plainly:

- **The per-tick cost of working ahead is gone.** A tick's `unit_draw` median falls from 0.05 to 0.01 ms
  and the walk's `unit_draw` in all falls by 25 to 40 percent (day 1 159 to 181 ms against 119 to 141,
  day 3 110 to 118 against 73 to 77, day 8 179 to 221 against 111 to 140, day 12 204 to 236 against 115 to
  148, seed 67 338 to 368 against 219 to 227). What remains of the added `unit_draw` over the figures before
  #1891 (86, 51, 85 and 91 ms in that record) is the work of draws used at their turn, which main did on the
  tick, and the draws worked out and never taken.
- **Frames over 8 ms are gone on every walk** (main has 1 to 2 on day 1 and on seed 67), and the largest
  `unit_draw` frame falls on day 1 from 8.5 to 9.1 ms to 5.8 to 7.3. Frames over 2 ms rise a little on
  days 1 and 67 (19 to 20 against 24 to 26, 15 to 18 against 20 to 23): a step is a tile now and not an offer, so
  the budget is filled to its 2 ms where a long offer used to run one step past it.
- **The frames that are left are not a step.** Day 1's largest frame, 5.8 to 7.4 ms at tick 269, day 3's 3.9 to
  4.6 ms at ticks 249 and 426 to 428, day 8's 5.5 to 7.7 ms at tick 130 and day 12's 3.8 to 6.1 ms at tick 476 are at the
  same ticks and of the same size on both trees, so cutting the offer finer does not move them: a unit drawn at once
  inside the stream radius, or one rule's ask (the line rule's first ask of a day was 16 to 32 ms in the
  design's probes). Seed 67's frame at ticks 603 to 608 (5.4 to 8 ms) is the same on both. No `ahead` line (a unit
  beyond the stream radius drawn on a tick with its draw not ready) is written on any run. Step 6's measurement names them.
- **Seed 67 day 12, record tick 842**: the unit draw the record `polite-plover` found there (a street unit,
  22 to 28 ms in one frame headless, 32 to 52 ms windowed) is a frame of 2.0 to 2.5 ms on both trees,
  every round: #1891's working ahead already spreads it, and a step a tile holds it to the budget. (The ring
  of 18000 frames overwrote the first 524 to 548 of this 133 s walk, so ticks are counted from the first frame kept; the
  same tick on every run.)
- Frames over 16.7 ms a minute (frame less rig) do not separate the trees at this machine's noise
  (one run of day 8 on the change reads 17.5 a minute against 3.3 on its other rounds, load 0.17 to 0.2: a stall
  of the machine with no `unit_draw` frame over 8 ms in it). The day's start does not move beyond run-to-run
  noise (1.1 to 1.6 s on both trees).

**Windowed** (`tools/run.sh` with the same flags, seed 4242 day 1, `--after 46 --no-focus-pause`, no window
raised, no other Godot on the machine by `ps`; two runs each, order base, change, change, base; the machine was
busy, 0.2 to 0.5 per core): the largest `unit_draw` frame 8.8 and 8.7 ms on main against 6.0 and 6.0 on the change, frames
over 8 ms 1 and 1 against 0 and 0, the walk's `unit_draw` 169 and 176 ms against 134 and 132; frames over
16.7 ms a minute 31.7 and 112.5 against 14.3 and 4.8, a window's noise (a browser and `mdworker` beside it).

## Mutations shown failing

Each applied alone, the named suite failed: an offer that builds a candidate again on resuming (design
mutation 7: `test_ruled_location_ground`, eight checks); `is_reading_among()` answering always no or always
yes; the ground-alone memo not told at the end; a standing write not counted in `take_for_her_walk()` or
in `give_back()`; a dropped draw not erasing its neighbours' stamps (the higher unit read first and last by the round robin);
an offer that makes its stream again on resuming; the drop in `work_ahead_towards()` left out (the review's untested
branch); `readiness()` not naming a dropped draw stale; the count taken as always equal.

## Turned down

- **A per-unit count**, built and measured first (above): a tick's median of 35 to 40 us against 10.
- **A re-read less often**: a stale draw found late, and a run log that depends on a cadence.
- **Telling the offer's stream and memo apart from the job**: the offer holds its own stream and the
  callback, as the design's section 6 says; the memo stays the ground's.

## Open to the player's overturn

The count's grain (the day's one, not a unit's) and that `DayLocations`
counts the writes (a model class counting for another), are the builder's picks where the player's words
leave the way open (inbox #1831 in dotted-raven).
