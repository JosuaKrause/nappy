# Design (Fable): tall-otter, the caret's projection geometry

Design only. Measured at 15a22b815 in a detached checkout (removed). Evidence, probes and commands:
`.claude/briefs/designs/caret-geometry/probe-fable/` (its README says what each file is).

## Decision

**Build no course model. Nothing under `src/` changes.** The straight line is not what makes the
caret disagree with the rim. Close the entry with a record, put the straight-walk rig in the tree,
and correct the three sentences that state the old finding.

The caret is the amber mark over a thing projected to net her 40 points
(`Tuning.EXPECTED_IMPACT_POINTS`) in the next 5 s (`Tuning.EXPECTED_IMPACT_HORIZON`) if she keeps
doing what she is doing (PLAYTEST-115 7); the rim is the halo's report of what the thing netted in
the last 5 s, full red at 40.

## What the entry's numbers were

The entry's figures come from the tutorial walk probe (`tests/probes/curly_puffin_sight.gd` with the
lilac-hare instrumentation), a scripted route to the park. Two things in that rig, neither in the game:

1. **It never retires a finished thing.** Its tick calls `EventManager.step_what_is_ahead()` and
   `step_the_encounters()` but not `step_the_repeats()`, which the game's tick runs first and which
   takes every finished instance out (`EventStreaming.retire_finished()`). A finished instance's clock
   stops, so the 5 s ledger of what it landed never drains: it keeps a "rim" at its whole landing from
   1000 px away, and its ledger sits in the total the decay is shared over, which raises every other
   rim. 4522 thing-ticks in the 22 walks read a rim of 5 or more from a thing that landed nothing in
   the last 5 s. The loose dog's "20 low over 1080 ticks" is this; so are both men shouting among the
   full-red rims.
2. **Her route turns.** 5 s at her walking pace (92 px/s) is 460 px, about a block; the route turns
   and walks staircases (her told velocity flips between east and north within a second), so 5 s on
   she is usually 100 to 600 px off the line the caret projected. That is her changing what she is
   doing, which the caret's definition leaves out, not a thing leaving its course.

Same 22 walks with the finished retired as the game does: **5 rims reach full red, all pigeon
flocks; 3 had the amber caret first, 2 did not** (not 5 of 8). In both she turned toward the flock
inside its notice radius (150 px), 183 and 191 px off her line of 5 s before, so no projection of
the flock could have warned earlier. Things that go amber are unchanged at 25 (19 wrecks, 3 flocks,
2 leaf blowers, 1 loudspeaker). Where she kept her line for the 5 s (within 48 px), the projected
landing is on average within 9 points of what landed for every kind; the exceptions are 3 ticks of
the charging dog as it turns onto her (37 low) and the man shouting's turn-around (below).

## Measured where she keeps her line

`tests/probes/tall_otter_follow.gd` (new): she walks a straight line at 92 px/s from a calm bar past
one real `EventInstance` that moves as its row moves it. 170 walks.

| thing, as its row moves it | walks | top rim | top caret net | rim reaches 40 | caret first | projected landing less what landed: mean abs, worst |
|---|---|---|---|---|---|---|
| the man shouting, pacing his 8-tile beat at 30 px/s, every phase of beat and shout, both directions | 136 | 31.3 | 23.9 | 0 | none owed | 8.2; -32.3, +38.0 (his turn at the beat's end) |
| the loose dog, running her sidewalk at 132 px/s, created 180 px out and further | 12 | 26.1 | 7.7 | 0 | none owed | 7.7; -11.2, +11.2 |
| the charging dog that waits (notice 162.5 px) | 4 | 12.5 | 13.1 | 0 | doubled red 1.75 to 3.75 s before it catches her | 4.2; -19.8 |
| the day-3 charging dog, sent at her | 6 | 2.0 | 0 | 0 | doubled red from its first tick | none |
| the pigeon flock, walked through and past | 5 | 45.0 | 52.9 | 1 | amber 5.2 s before full red | 11.8; +18.4 (all over) |
| the wreck that seals a street, walked into | 3 | 66.0 | 66.6 | 3 | amber 5.2 s before full red | 2.4; +/-5.6 |
| the police patrol car at 74 px/s, met and walked beside | 4 | 18.5 | 4.3 | 0 | none owed | 0.4; +/-1.1 |

No walk reaches a full-red rim without a caret before it, and no amber caret is followed by a rim
under 30. Per thing the entry names:

- **The man shouting**: the one real course error (he turns around inside the horizon), mean zero,
  and it cannot flip a caret: his rim tops at 31.3 in 136 walks and never reaches full red in the
  22 retired walks.
- **The loose dog**: its whole pass projects 25.9, under 40, so it can carry no amber caret on any
  course model; the projection of its straight run is right.
- **The charging dog**: its doubled red caret (its own course reaches the reach that ends the day)
  is up from notice and overrides amber; its rim tops at 12.5.
- **The police patrol**: projected to within 1.1 points. Walking beside it the rim reads 18.5 with a
  caret net of 4.3 because the caret counts only the gain beyond what a thing lands now; that is
  the definition, not geometry.
- **The pigeon flock**: reads high by 10 to 18, because the projection holds its full 42 a second
  for the whole horizon while the burst lasts 4 s and fades. Emission over time, not course, and on
  the careful side.

## The wreck's caret, and whether a played walk is needed

**No played walk is needed to decide this entry.** Walked into, the wreck's caret is right: amber
5.2 s before the rim is full red, top net 66.6 against a top rim of 66.0. On the scripted route all
19 wreck carets are followed by nothing landing, shown 0.5 to 11 s; the 15 that do not run into the
walk's end are each ended by her turn (304 to 782 px off her line within 5 s): the caret says what staying on that street costs, and the wreck
seals the street, so turning is the only answer it can get. Whether a mark on a street she never
meant to take annoys is taste, which no headless run answers and which the player has not raised;
it rides on any playtest and blocks nothing. Pick: leave it, file no review item.

## Files

- `tests/probes/tall_otter_follow.gd`: new, as in `probe-fable/tall_otter_follow.gd.txt` (prints,
  asserts nothing; `ZZ_PATROL=1` adds the patrol car).
- `docs/evidence/tall-otter-caret-geometry-2026-12-07/`: the README, `follow.js`, `geometry.js`, the
  tutorial probe's patch (the lilac-hare instrumentation plus her place, each thing's place and
  course, and the retirement step), and the summaries, from `probe-fable/`.
- `.claude/skills/cues/references/halo-and-projection.md`: the last bullet's sentence that the caret
  reads low on a thing that turns toward her or stays with her and high on a standing thing is
  replaced: the straight line is the caret's premise; it is measured only where she keeps her line;
  a rig that reads a thing's ledger retires the finished as the game's tick does; what each kind
  reads there, without the figures.
- `docs/decisions/2026-12-07-tall-otter.md`: the record (this measurement, the rig's two faults, the
  options below and why not). `docs/decisions/2026-12-07-lilac-hare.md` gains one sentence pointing
  at it where it states the 5 of 8; `docs/evidence/lilac-hare-caret-plans-2026-12-07/README.md`
  gains the limit (its rims were read on a rig that kept the finished).
- `docs/todo/2026-12-07-tall-otter/`: removed, with whatever `tools/queue.sh` lists it by.
- Tests: none new. `tests/test_event_carets.gd`'s `_test_the_caret_matches_the_halo_after_the_horizon`
  already holds the straight pass against a standing thing to a few points. `./tools/lint.sh` for the
  governed docs.

## Numbers to measure before and after

Nothing in `src/` changes, so these are the numbers the record states and any later change to the
projection re-measures: the table above (`tools/test.sh probes/tall_otter_follow.gd`, then
`node follow.js`), and on the 22 retired walks the full-red rims with and without a caret first
(5, 3, 2), the things that go amber by day (0, 11, 13, 1) and the count of ledger ticks from
finished things (0 retired, 4522 not).

## Forks that do not block, with my pick

1. **Fold the man shouting's turn-around into his projected course** (a place-at-time read from
   `EventRouteWalk`). Pick: no. It removes a mean-zero error of 8 points and changes no caret; it
   comes back only if a played walk shows him full red from a calm bar.
2. **Project the flock's burst as it fades.** Pick: no. The over-read shows an amber caret where the rim then tops under 40 (at 30 px
   off its middle: net 48.9, rim 37.0; at 60 px no caret); roughly agreeing, careful side.
3. **Retire the finished in the tutorial walk rig itself** (`tests/tutorial_walk_rig.gd`) and the
   probes that step the same two calls. Pick: no; they count what is seen, not ledgers. The rule
   goes in the cues reference and the patch carries the step.
4. **A suite test for the flock (amber before its rim is red on a straight pass).** Pick: no; it
   would hold the row's balance numbers rather than the projection.
5. **A played look at the wreck's caret.** Pick: no item filed (above).
6. **Smooth her told velocity so a staircase reads as a diagonal.** Pick: no. The staircase is the
   rig's route follower; a played diagonal is one heading (`Input.get_vector()` in `Stroller`).

## What would go to the board (none picked)

Nothing picked overturns the player's words; the entry was the planners' proposal, so the report to
the player says it was closed unbuilt and why. Two options were weighed and are not picked because
they would: projecting her along her street or route instead of her present line, which changes
what "keeps doing what she is doing" means (PLAYTEST-115 7), and counting what a thing already
lands in its caret so a thing that stays with her is marked, which overturns the gain beyond the
present that the lilac-hare build signed. Either goes to the board before anyone designs it.
