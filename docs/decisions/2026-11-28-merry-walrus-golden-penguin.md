# merry-walrus — Draws worked out ahead · 2026-12-01

The first change of the game's lag item "spread one unit's draw over frames" (the player's ask is that
the game is very laggy, speckled-elk #1811; the item itself is proposed, not asked for). It builds
design steps 0 to 4: the bag in three calls, a unit's draw as a job that stops after any offer, kept
draws in `UnitDraw`, and working ahead in `EventsAhead` under a wall-clock budget. Steps 5 to 8 (an
offer in steps, the rules in steps, the days' tests and the probe's second pass, the docs) are the
rewritten item `spread-a-units-draw-over-frames.md`.

## What was built

- `ViewBag.come_up()`, `take()` and `refuse()` replace `draw(accepts, scale)`, so a draw can stop
  between a marble coming up and its being judged. The same picks in the same order, one roll a pick.
- `SteppedWork` (`advance()`, `is_done()`, `finish()`), `MarbleDrawJob` (one unit's draw, writes nothing
  until `record()`; `MarbleDraw.draw()` is `begin()`, `finish()`, `record()`), `LocationOffer` and
  `LocationGround.begin_offer()`. One step is one offer of a row at a location: the judge answers
  whole inside it.
- `UnitDraw` keeps a draw worked out ahead (`_kept`) and uses it only where the unit would read exactly
  what the job read (`MarbleDrawJob.was_begun_among()`: the plans it is judged among, each at its
  `line_version()`, and the unit's open locations); anything else, a beat laid in or beside the unit
  above all, draws afresh. One kept draw is read again a tick (`read_one_again()`).
- `EventsAhead._work_ahead()` works units within `WORK_AHEAD` (448 px) beyond the draw-ahead band
  nearest first, in rank order, for at most `WORK_AHEAD_BUDGET_USEC` (2000) of a frame, on the first
  events tick of a process frame only. The clock is handed in (`use_clock()`). Units are taken on
  today's schedule, tick for tick.
- The run log names a unit drawn at once that was not worked out, the frame record carries the
  field and its summary (`unit_draw_frames_over_budget`, `unit_draw_max_ms`), `docs/TELEMETRY.md`
  says so.

## Open point 1 is the reading of the player's words

The task words the job as started when the unit enters the draw-ahead band, the unit undrawn until it
ends. Under a wall-clock budget that makes which units have drawn at a given tick, so where a beat
lands (the nearest unit on her way that has not drawn) and when a row handed to her walk reaches the
director, depend on how much work fit into each tick: the same walk a different day, even on one
machine from run to run. The player's words are that a day walked the same way is the same day (inbox
#1521 in breezy-magpie), and that a unit is drawn whole as she comes near so a street holds the same
events whatever her path (inbox #1268 in olive-ferret). So draws are worked out ahead and units are
taken on today's schedule, a kept draw used only when the unit would read what the job read; this is
the reading of those words and not a choice put back to the player. It costs the units worked out and
never taken and a map of kept draws, and buys a day that is main's day tick for tick. The other two
picks are the design's: 448 px ahead and 2 ms a frame, the orchestrator's, open to the player's
overturn (the design's open points 2 and 3).

## Placement is main's

The unit_draw, director and cordon fingerprint probes print the same lines on this change as on main
(10707, 2362 and 21612 lines); they draw every unit whole, so they hold the bag and job conversion and
not working ahead. Working ahead is held by the generated day walked under four clocks
(`tests/test_event_manager_units.gd`), the walks above and the reviewer's two walks on main and the
change; the cross-city days suite is step 7. The day-12 walk of seed 4242 prints the same route, plan, contact and
home lines on both trees (68 lines each).

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own
length, main against the change in alternation, two rounds with the order swapped in the second. Four
walks of the design's twelve, two rounds of its three, and no windowed runs (the design asks for two
walks windowed, two runs each): not done. **The machine was busy for most runs** (1-minute load
0.2 to 0.5 per core; `tools/machine-quiet.py` bar 0.25), recorded beside each run; the coordinator's
word is to record it and go on (inbox #1829). Round 1 and round 2 are shown as a/b. The step here is
an offer, so a unit's whole judging of a row is one step and the worst frame cannot fall below the
largest single offer.

| walk (seed/day) | tree | frames with unit_draw | largest ms | over 2 ms | over 4 ms | over 8 ms | over 16.7 ms | unit_draw in all, ms |
|---|---|---|---|---|---|---|---|---|
| 4242/d1 | main | 1131/1131 | 23.91/22.09 | 4/5 | 3/3 | 2/2 | 1/1 | 86/85 |
| 4242/d1 | change | 1132/1131 | 9.12/8.82 | 19/19 | 6/6 | 1/1 | 0/0 | 171/169 |
| 12345/d3 | main | 1242/1243 | 4.67/3.91 | 4/3 | 1/0 | 0/0 | 0/0 | 51/48 |
| 12345/d3 | change | 1238/1243 | 5.7/4.64 | 13/8 | 3/2 | 0/0 | 0/0 | 163/117 |
| 777/d8 | main | 2149/2148 | 5.29/4.57 | 4/2 | 1/1 | 0/0 | 0/0 | 85/69 |
| 777/d8 | change | 2149/2149 | 6.56/6 | 8/5 | 1/1 | 0/0 | 0/0 | 219/193 |
| 4242/d12 | main | 2367/2391 | 1.87/1.46 | 0/0 | 0/0 | 0/0 | 0/0 | 91/68 |
| 4242/d12 | change | 2396/2372 | 4.05/4.47 | 5/5 | 1/1 | 0/0 | 0/0 | 195/223 |

| walk | tree | frames over 16.7 ms a minute, frame less rig | day start, ms |
|---|---|---|---|
| 4242/d1 | main | 9.5/9.5 | 1413/1457 |
| 4242/d1 | change | 11.1/3.2 | 1432/1475 |
| 12345/d3 | main | 20.2/5.8 | 1486/1233 |
| 12345/d3 | change | 125.5/2.9 | 1818/1190 |
| 777/d8 | main | 5/4.2 | 1621/1650 |
| 777/d8 | change | 4.2/6.7 | 1514/1628 |
| 4242/d12 | main | 13.4/6.7 | 1631/1352 |
| 4242/d12 | change | 6.7/7.5 | 1236/1516 |

Reading, said plainly:

- The one big hitch goes: day 1's largest `unit_draw` frame falls from 22 to 24 ms to 9 ms, and its
  frame over 16.7 ms is gone.
- The rest of the walks do not improve and the largest frame is 1 to 2.5 ms higher: the budget is
  taken on up to 2 ms of most frames now, and a step that begins inside it runs to its end. The
  count of frames over 2 ms rises (4 to 19 on day 1, 0 to 5 on day 12) and the walk's `unit_draw` in
  all roughly doubles. **Where the doubling comes from** is measured below and is not the work.
- No frame is over 8 ms on any walk but day 1 (one, 9 ms), where main had two.
- Frames over 16.7 ms a minute (frame less rig) do not separate the trees at this machine's noise:
  one run of day 3 on the change reads 125 a minute against 3 in its pair, a stall of the machine
  (load 0.26 to 0.36, no `unit_draw` frame over 6 ms in it).
- The day's start does not move beyond run-to-run noise (1.2 to 1.8 s on both trees).

A run of day 12 on the change sat stalled for an hour of wall clock (one 18 s frame, the machine
under load 23) and was taken again; its run log lines equal main's.

What this settles: working ahead is correct and cuts the single largest frame; it does not yet make
the frames smooth, since a step is a whole offer. The design's simulation puts the worst tick at
12.5 ms for a step an offer, 7.5 ms for a tile candidate and 3.8 ms with the line rule a piece at a
time; steps 5 and 6 cut there, and the measurement is repeated after each.

## Where the doubled `unit_draw` goes

Scratch instrumentation (not committed) counted, per walk, what happened to each draw worked out ahead
and where `EventsAhead`'s own time went (headless, the same four walks, load 0.2 to 0.5 per core,
timer overhead included; these runs were taken without `--frame-record`, so the totals sit a little
under the table's):

| walk | draws begun | used at their turn | stale at their turn | dropped stale by a re-read | begun again under way | left at the walk's end, never taken | ms of draw work: used / never taken | ticks, and ms in `_work_ahead()` (re-reads of it) | units drawn at once with no kept draw |
|---|---|---|---|---|---|---|---|---|---|
| 777 / day 8 | 39 | 19 | 0 | 0 | 0 | 20 | 27.0 / 11.6 | 2159, 306.6 (203.5) | 305 |
| 4242 / day 1 | 45 | 21 | 0 | 0 | 0 | 24 | 82.5 / 35.7 | 1140, 259.8 (99.5) | 303 |
| 12345 / day 3 | 29 | 23 | 0 | 0 | 0 | 6 | 16.3 / 21.5 | 1252, 132.2 (70.5) | 309 |
| 4242 / day 12 | 19 | 16 | 0 | 0 | 0 | 3 | 8.9 / 8.7 | 2593, 285.3 (221.5) | 339 |

- **No draw was stale on any of the four walks**, day 3's fire included, and none was under way at its
  turn: nothing was re-worked, and the case the `ahead` line names as stale did not occur here.
- **Units worked out and never taken** are 3 to 24 a walk (16 to 53 percent of those begun), 9 to 36 ms
  of draw work. The units used at their turn took 9 to 83 ms of work that main did on the tick.
- **What is left is the per-tick overhead of working ahead**: `UnitDraw.read_one_again()`, one kept
  draw read again a tick (`was_begun_among(_among_of(unit))`), costs about 70 to 100 µs a read and
  70 to 220 ms over a walk, with the scan of the undrawn units within the work-ahead reach beside it.
  That, not the work, is most of the doubling. A re-read that finds nothing stale on four walks is a
  cost with no gain here; a cheaper way to know a kept draw went stale (a count of the walk's writes
  to the plans and beats that `UnitDraw` compares; design open point 5's third option) or a re-read
  less often is the first thing for steps 5 and 6 to measure, since the table above is what they are
  measured against.

Not measured: the cost of a whole draw (`walk_rows.gd`'s `WQ` lines) main against the change,
interleaved at full length as the design asks; the one run made was not interleaved, ended early and
was taken on a busy machine, so the claim that a whole draw costs no more is not made.

## Mutations shown failing

Each of the design's mutations for these steps was applied alone and the named suite failed: a job
that records as it goes (1), a kept job used without `was_begun_among()` (2: the beat cases of
`event_manager_units`), a job begun again reusing its bag (3), a kept job not forgotten once used
(4), `_among_of()` taking a higher touching unit's rows (5), work ahead beginning a unit before
its lower touching units (6), `refuse()` forgetting (8: the bag's cases; the suite's draw helper
`OneDraw` answers `STUCK` after a thousand refusals so the mutation fails and does not hang), the
budget not read (9), the frame fence removed (10). Numbers 7 and 11 belong to steps 5 and 6.

## Turned down

- A job the tick can see under the wall clock: the same walk, a different day on another machine.
- `await`: every caller up to the tick becomes a coroutine, a suspended draw cannot be dropped cleanly
  and its state cannot be tested.
- A thread: the judge's memos are shared with her walk's siting on the main thread, and the web build
  may have none.
- Running the draw again from its start each tick with the judge's answers remembered: every level
  needs a way to abandon mid-call and the work grows with the square of the steps.
- Drawing further ahead, or everything at the dawn: the first cuts nothing, the second undoes the
  design the player approved.
- Only a cheaper line rule: its reading and survival are 43 percent of a unit's time and one call of
  it is still a frame.
