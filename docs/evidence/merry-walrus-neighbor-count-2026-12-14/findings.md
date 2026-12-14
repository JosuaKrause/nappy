# Report: day 10's neighbor start over several ticks (perf-walrus-neighbor-in-pieces)

The trial is `spread-trial.patch` beside this file.

## Verdict

**Yes, the start can be spread over ticks with every placement unchanged, and it is worth building, mostly for one piece.** The trial placed the neighbor over 2 to 22 physics ticks. Of the checks run, the director placement probe (`tests/probes/director_placement_fingerprint.gd`) matches in every mode. The run log's `contact` and `roll` lines match on all three seeds. The `ahead` lines do not match (see the check on exactness below).

Measured on this machine, headless day 10 `--route` walks, 3 rounds with main and the trial interleaved. `tools/machine-quiet.py` read `quiet: true` before and after every run, load 0.012 to 0.047 a core.

| seed | main: `resistance` bucket at the touch | trial: largest `resistance` bucket of one job tick | job ticks | work in all (main) |
|---|---|---|---|---|
| 4242 | 6.4 ms (frame 14.6) | 4.9 | 2 (3.9, 1.0), plus 1.3 to 1.5 for the contact | 4.9 ms (7.4) |
| 1234 | 41.2 to 41.9 ms (frame 49) | 6.3 to 6.8 | 20 to 22 (3.5, 3.1, 2.0, then about 2.1 each), plus 4.0 | 45 ms (43) |
| 67 | 9.0 to 9.3 ms (frame 16.8) | 4.5 to 5.1 | 3 (3.5, 2.6, 1.5), plus 1.3 | 7.7 to 8.0 ms (10.4) |

- **What the spread removes.** The profile differs from the records, which came from a windowed laptop.
  - Seed 4242 draws no unit in the touch.
  - Seed 67 draws one unit in 2.3 ms.
  - Seed 1234 draws one unit in 29 to 30 ms, which is what makes its touch 43 ms.
  - A unit's draw is already stepped work (`MarbleDrawJob`, a `SteppedWork`), and the trial drives it through the existing `UnitDraw.work_ahead_towards()`.
  - That is what a spread removes. The gain on 4242 and 67 is small, so the case rests on a unit landing in the touch.
- **What stays near 3 ms.** The start's draw (`NeighborStarts.offered()` plus the pick, 3.0 to 3.3 ms every run) and the first walk-field lay (3.4 ms on seed 1234) stay near 3 ms unless a builder also slices them.
- **Window length.** The window was 2 ticks on seed 4242, 3 on seed 67 and 20 to 22 (0.37 s) on seed 1234. The budget is wall-clock (2 ms), so a slower machine takes more ticks.

## 1. Streams and plans, and who else touches them

- **One shared stream.** The only shared draw is the start's pick, `_rng.randi_range()` in `_a_neighbor_start()` (main line 2780). `_rng` is the director's own day stream (`calendar.day_rng(day, "resistance")`, `day_director.gd` 321). Its other readers are lines 652, 772, 776, 1314 and 3623, and none runs between the touch and the contact standing.
- **Units.** Each unit draws from its own stream, seeded by the day seed and its name (`placement_unit.gd` 103 to 108), and each bag has its own (`view_bag.gd` 27 and 43).
- **What the job writes.** It writes the units drawn along the walk (`EventsAhead.draw_the_ground_round()`, which records their bodies in `obstructed_tiles()` and tells the reach), the kept walk fields, `_ground`, `_cleared` and the spawned neighbor. It also stands the contact, writes the run log's contact lines and emits `resistance_contact_available`.
- **What the start's draw reads, which moves after the touch.**
  - Her position. A tile at the 400 px edge flips the pick, so it must be snapshot at the touch.
  - The bodies standing, which the events change.
  - The day's record version.
  - The units' drawn state, which every other draw in `EventsAhead` changes.
- **The hold.** The trial holds three calls of `EventManager.step_what_is_ahead()` while the job runs: `draw_what_comes_near()`, `site_what_is_on_her_way()` and `stream_around()`. It leaves `place_what_is_owed_ahead()` running, because director-sited rows never obstruct.
- **Is the hold needed?** Without it, the contact lines on all three seeds still equal main's, so these walks do not show the hold is needed. I kept it because three seeds cannot exclude a unit the events' drain draws first, a beat laid in a unit the job needs, or a plan streamed in beside the walk.

## 2. What the player sees, what reads the neighbor, what must hold

- **Distance.** The start is at least 400 px from her (`NEIGHBOR_CLEAR_OF_HER`) and in fact 1400 to 3475 px from the mark. In 0.37 s she walks 34 px at 92 px/s. The stream radius is 900 px against a view of about 400, so streaming held that long has room. The neighbor is off screen throughout.
- **The one visible change.** The HUD's task line blanks at the touch. `Hud._on_resistance_step_completed()` sets `_contact_step = 0` and the line comes back on `resistance_contact_available`. The HUD's comment says the line replaces it before a frame is drawn. The red arrow (`main` line 2796) appears at the job's end. See F1.
- **The route rig.** In the first trial run the rig read the old mark as the task and the day was won early. The trial now answers `current_step()` as null and `contact_position()` as `INF` while the job runs. Telemetry's `_watch_the_contact()` and `VisitCounter._on_task_offered()` read the same signal or position and are only later by the window.
- **Probes and scene recipes.** They call `_begin_step()` and read the contact at once, so they need the job taken to its end with `finish()`.
- **Pause.** `main` ticks the resistance only when the walk stepped, and the job runs from `tick()`, so a pause stops it.
- **Day end or a lost run.** `_clear()` cancels the job and releases the hold.
- **Save.** The step is already recorded complete at the touch, before the job. I did not read `GameSave`, so what a save in the window writes is not examined.

## 3. Cuts and the owner

- **Pieces over 3 ms on main.** The start's draw and the first lay on seed 1234 are the ones.
- **What the trial cut.** It is a stage machine (pass, lay, start, home, units, after, next_which) stepped under a 2 ms budget, with the units stage stepped per point through `UnitDraw`. The first tick (shut, lay, offered and pick) is not sliced, which is why its worst tick is 3.5 to 4.0 ms.
- **State a half-done placement keeps.**
  - Her position and the ground ask at the touch.
  - The step's `at_dawn`, `mark` and `her`.
  - `wanted`, the pass and `which` indices, and the kept start.
  - The current field, start, path and the points' index.
  - Whether any point drew.
  - The monotone union of shut ground and bodies standing since the touch (`ever_shut`, `ever_bodies`).
- **Why the union.** One trial run on seed 1234 had a 35 ms tick, a field swept afresh in pass 2 because a body left inside the window. With the union, the job's largest tick was 6.7 ms in 9 of 9 runs.
- **Owner.** A new `NeighborPlacement` in `src/resistance/` (a name I invented for this paper), extending `SteppedWork`, with `advance()`, `is_done()` and `finish()` as the whole.
  - **Injection.** It is handed the map, `NeighborStarts`, the kept fields, `_rng`, her position and the ground ask as values, and Callables for the director's reads and for the events' stepped draw and spawn.
  - **Callers.** The director owns it while it places, steps it in `_tick_the_day()`, and hands the result to `_stand_the_contact()`, the second half of `_begin_step()`. `_send_the_neighbor_home()` becomes `finish()`, so the probe and scene recipes keep one call.
  - **Hold seam.** The seam on `EventManager` should count holders.
  - **Layering.** No dependency points the wrong way. I did not run `check_layers.py`.

## 5. Exactness checks

- **Placement probe.** The director probe's `^DP ` lines are 3108 lines with hash `6da19ed2fd2ac22b` on main, on the trial with the job run whole, and on the trial with one piece or unit-draw step per call. That last mode made 8464 calls over 40 placements, 1223 in the largest. The probe has no events tick between calls, so this shows that stepping changes nothing, not that the world in between does not.
- **In play.** The `contact` and `roll` lines are equal to main's in 9 of 9 interleaved pairs and in 9 of 9 runs of the final version.
  - On both trees the neighbor stands at (71,48) for seed 4242, at (144,99) for 1234 and at (139,102) for 67.
  - The `ahead` lines differ in 2 of 3 seeds, because later events move with the window. Main is identical to itself run to run.
  - A check of "placement unchanged" therefore reads the start, the walk and the `contact` and `roll` lines, not the later world.
- **Not shown.** I did not run `unit_draw_fingerprint.gd` or `placement_fingerprint.gd` on the trial, so the units drawn are checked only through the director probe. I did not see the walk's corner points in play.

## 6. The other touches

- **Day 11's mast** (5 to 9 ms): the same job and hold serve it. Her position at the touch is snapshot for `_weighted_mast_index()`, which makes one `randf()` from `_rng`. The way confirmation uses the same stepped unit draw. Read, not lapped.
- **The path flood every touch holds** (1.6 to 1.8 ms, plus 0.9 ms for the filter): not worth spreading, each is under 3 ms.
- **Day 12's cordon** (`_set_out()` 5 to 8 ms in three pieces of 1.4 to 2.5 ms): the same way serves it, with `her` snapshot, using the happenings' own stream. But the park is meant to start closing "the instant she has reached the swing", so a delay there is a design question (F4). Read, not lapped.

## Risks

1. **Bodies and the kept start.** `NeighborStarts._stands_on()` still reads live bodies when a later pass re-asks the kept start. That is not covered by the union and was not seen in 18 runs. Snapshot it, or hold `step_the_repeats()` for the window.
2. **Window length.** It depends on machine speed, because the budget is wall-clock. A count of steps per tick is repeatable.
3. **Held draws.** The tick after the hold does the held draws and a stream-in together, and I did not measure it as a tick of its own.
4. **Outlier.** One run had a 61.7 ms `resistance` frame at 12.15 s, 0.85 s before the touch and outside the job. I did not find the cause.
5. **Readers of the step.** The rig and scene recipes must wait for the contact; give the director a named `is_placing()`.

## Tests a build needs

- **`NeighborPlacement`.** `finish()` and one-step-per-call return the same start, walk, order of units and `_rng` state; any budget gives the same result. Mutations: live position, live shut ground, no union.
- **Hold.** It stops draws, beats and streaming but not the owed rows, and releases on the next tick; two holders release independently; `_clear()` releases it.
- **Director.** No contact in the touch tick; the step is null and the contact `INF` while placing; log order is main's; a pause does not step it; a refusal leaves no contact or hold.
- **`draw_the_ground_round_stepped()`.** It equals the whole draw however stepped.
- **HUD.** The line is shown across the window.

## Forks (changes the player can notice)

- **F1. The task's line and red arrow come 0.03 to 0.37 s after the touch here.**
  - (a) Emit `resistance_contact_available` when the job begins, so the line replaces the mark's at once; the arrow and the neighbor come at the end. A refusal then needs a way to take the line down, and `VisitCounter._open_tasks` would hold a step with no contact.
  - (b) Emit it at the end, with a blank line for the window.
  - I pick (a).
  - The closest recorded words are the ask itself (speckled-elk #1811) and the rule that every task has a red arrow (PLAYTEST-122 12), which a delay under half a second keeps. I found no recorded word on the arrow appearing in the touch's frame, but I read only the entry's text.
- **F2. The events' ground waits for the neighbor.** For the window nothing near her draws, no beat is laid and nothing streams in. It is not visible on screen, but it shifts later `ahead` lines. The alternative is to snapshot the bodies and units' state instead of holding, which is larger and was not tried.
- **F3. A step-count budget against a wall-clock one.**
- **F4. Day 12's cordon delay.**

## Not done

- No windowed run, and no test written.
- I did not run `check_layers.py`, `tools/test.sh` or `/verify` for the WIP commit.
- Only the director probe was run, on 3 seeds, day 10.
- The trial code has `NJ_WHOLE`, `NJ_STEP` and `NJ_NOHOLD` environment switches, `LAP` prints and a Dictionary state in place of a class. It exists to measure.

## Helpers

None started.
