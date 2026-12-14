# Plan: day 10's neighbor stays placed in the touch's tick, and the ticks are spent before the touch

Entry: merry-walrus, the game is laggy again; item `place-the-task-in-pieces.md`, first bullet. The neighbor is day 10's task: a figure who walks home from out in the city and must be reached before the door.

## The call

**I keep the brief's aim and move the ticks: the heavy work is done in the seconds before the touch, written nowhere, and the placement still runs whole in the tick that touches the chalk mark.** This departs from the brief's letter ("in place of the one tick of the touch"), so my decisions for a window after the touch are in their own section below.

- **A window after the touch cannot pass the item's own check** of equal `contact`, `roll` and `ahead` lines. The walker gets the task some ticks later, so her walk differs, and so does everything sited from her walk.
- **Work before the touch passes it by construction.** The placement, its tick, the task line, the red arrow, the route rig and the save are all main's.
- **The mechanism is already in the tree** (#1909). `EventsAhead._work_the_way_ahead()` (events_ahead.gd 574-594) works out the draws of the units along a way a task will confirm, under the 2 ms `WORK_AHEAD_BUDGET_USEC` (438). `UnitDraw._draw_alone()` (unit_draw.gd 166-176) uses a kept draw only where `MarbleDrawJob.was_begun_among()` says its unit reads what the draw read.
- **It gains less on the worst tick than the trial.** On seed 1234 I expect a touch of about 12 to 13 ms in the `resistance` bucket after step 2, and about 8 to 9.5 after step 3. The trial's worst tick was 6.3 to 6.8 ms. Mine are estimates from the laps, not measurements.

## What I checked

- **What the touch costs on main** (`figures/lap-lines-main-timing-patch.txt`, headless):

| seed | units drawn along the walk | lay | start's draw | way search | whole |
|---|---|---|---|---|---|
| 4242 | none | 0.6 ms | 3.2 to 3.3 | 1.25 | 5.7 to 5.9 |
| 67 | one, 2.3 to 2.4 ms | 0.5 | 2.9 to 3.1 | 1.2 | 8.7 to 9.0 |
| 1234 | one, 29.1 to 29.7 ms | 3.4 | 3.0 | 4.0 | 38.4 to 39.1, plus the way |

- **The hold is not what moves the `ahead` lines.** I compared the run logs in the investigation's scratch folder. The trial with the hold and without it (`nohold/`) write the same `contact`, `roll` and `ahead` lines on all three seeds. Main with the lap patch differs from both in `ahead` lines on seeds 1234 and 67: a loose dog sent at her on main and not in the trial, and a cat at (109,102) against (108,102).
- **The trial's 37 ms frame on seed 1234 is the route rig.** In the frame where the contact stands, the record has `rig` 21.9 ms, `resistance` 6.7 and `unit_draw` 2.2. Without the rig the frame is 15.5 ms headless. On main the rig plans one frame after the touch.
- **The day's stream has no reader between the mark's last move and the touch.** Its readers are lines 652, 772, 776, 1314, 2780 and 3623 of `resistance_director.gd`. Line 3623 (`_move_the_mark()`) runs only while the mark is unseen and she is more than `NOTICE_RADIUS` (400 px, line 51) from it.
- **Her place at the touch is known ahead.** A mark is touched within `ContactPoint.REACH` (36 px, contact_point.gd 19).
- **A unit lands in most touches by geometry.** The two starts logged are 77 and 85 tiles (2464 and 2720 px) of walk from her door. The day's start draws 900 + 896 px round the door (`START_DRAW_AHEAD`, events_ahead.gd 647). Whether the unit is heavy is the unit's own cost.
- **No save is written inside a walk.** `GameSave` says "The save is the run, never the moment inside a day" (game_save.gd 15). `main` writes at the day's engagement, a brief, the day's end and a section's end (main.gd 1322, 1708-1710, 2341, 2362, 2371, 2479, 2552).
- **Two records rejected related options.**
  - tiny-panda rejected "predicting the start and drawing ahead" because "a unit drawn early reads a state the draw did not". That holds for a recorded draw. A kept draw is recorded nowhere and is checked at its turn.
  - Both records rejected spreading after the touch because "it changes when the neighbor starts". The trial confirms that.

## The eight decisions

### 1. The object

**`NeighborPlacement`** (the findings' invented name, kept), in `src/resistance/neighbor_placement.gd`, extends `SteppedWork`. It is the loop of `_send_the_neighbor_home()` (2644-2684) with its helpers `_walk_home()`, `_walk_is_open()`, `_draw_the_ground_along()`, `_a_neighbor_start()` and `_is_a_neighbor_start()`.

- **Handed:** the map, `NeighborStarts`, the walk fields (`Array[KeptWalkField]`, tried in order), a stream, `her` as a value, `wanted`, the ground ask, the scene's pin, and two Callables.
  - `reach_shut` is `() -> Dictionary`, the reach's shut ground.
  - `draws_round` is `(at, reach) -> bool`, which is `EventManager.draw_the_ground_round`.
- **Methods:**
  - `advance()` does one stage: lay, start, walk, one ground point, or judge.
  - `is_done()`, `has_a_start()`, `start()`, `walk()` and `walk_tiles()` read the result.
  - `ground_points()` gives the points whose ground it draws round. It is the placement's own list, as `WayConfirmation.ground_round()` is for the way.
- **State:** the pass, the field index, the kept start, the current field, start, walk and point index, and whether a point drew.
- **It decides and the director acts.** The spawn, `_ground`, the run log's line and the scene's error stay in the director.
- **One call stays one call.** `_send_the_neighbor_home()` keeps its name and makes a placement, calls `finish()` and spawns. The placement probe (line 199) and `start_recipe_task()` do not change.

**`NeighborForecast`** (a name I invent), in `src/resistance/neighbor_forecast.gd`, is the first walk the touch would lay if it came now.

- **It is a `NeighborPlacement` in another configuration, not a copy of the code.** It gets a copy of the stream (same `seed`, then same `state`), `her` set to the mark, one walk field of its own (`KeptWalkField.copy()` of the dawn's), and a `draws_round` that draws nothing and answers false. It therefore ends on the first walk.
- **Methods:** `step(stream, mark)` takes one `advance()` and begins again when what it read moved. `drop()` forgets it.
- **What it reads, as a stamp:** the stream's state, the mark's place, `DayReach.times_shut_more()`, `WorldMap.obstruction_version()` and `day_record_version()`.
- **When done it tells the events** `keep_the_ground_ahead_round(ground_points())`.
- **Owner:** the director steps it in `_tick_the_day()`, in the pickup branch after `_track_sight_and_reposition()`. It runs while the mark's task is the neighbor's, the walk has a unit draw, no start is pinned and she is within `NOTICE_RADIUS` of the unread mark. It is dropped at the touch (beside `keep_no_way_ahead()`, 671), in `_clear()` and when she leaves the radius.

**Events side:** `EventManager.keep_the_ground_ahead_round(points)` passes to `EventsAhead`. That keeps the units round the points and works them last in `_work_ahead()`, after her own units, the reach and the way. Empty points and `clear()` forget them.

### 2. Exactness

- **Nothing is snapshot, because nothing is placed outside the touch's tick.** The touch reads the live world once, as main does.
- **The forecast writes nothing of the day.** It has its own stream copy and its own field. Kept draws are recorded nowhere.
- **A wrong forecast costs its work and leaves main's touch.** It is wrong when a body changes the list of starts just before the touch, or a band tile lies within about 36 px of the 400 px edge round the mark.
- **No hold is needed, and nothing replaces it.**
- **Equal `ahead` lines are kept.** One caveat: the run log's note "is drawn on a tick with its draw not begun" depends on the clock already. A far draw under way can delay one of her own by up to about half a second of the 448 px work-ahead band. The step's measurement counts those notes.
- **With a window after the touch, equal `ahead` lines cannot be had.** For the player it would mean the neighbor sets out up to 0.4 s later and the task appears that much later. No rule changes.

### 3. The budget

- **Wall clock, and the existing one.** The 2 ms a frame of `EventsAhead` is shared with her own units. The clock decides only whether a draw was ready, so the same seed and walk place the same on every machine.
- **The forecast takes one `advance()` a tick.** The trial's first tick of 3.5 to 4 ms becomes separate ticks before the touch: the lay (up to 3.4 ms) and the start's draw (3.0 to 3.3 ms).
- **At the touch both stay as on main** until step 3.

### 4. What the player sees

**Nothing changes.** The contact stands in the touch's call. The HUD's comment that the task's line "replaces this one before a frame is drawn" (hud.gd 506-509) stays true. The red arrow reads `red_arrow_target()` in the same frame. A refusal is main's: no contact, no line, `_step` null.

### 5. Pause, save, reload, day's end, a lost run, a second touch

- **Pause:** the forecast steps only from `tick()`, which `main` calls only on a tick the walk stepped (main.gd 2745-2756).
- **Save and reload:** the forecast is derived state and is never saved. A resume starts the day at dawn.
- **Day's end and a lost run:** no tick runs. `_start_the_day()` calls `_clear()`, and `EventsAhead.clear()` forgets the points.
- **A second touch:** a read mark is finished and cannot be touched again. A mark that moves changes the stamp, so the forecast is made again.
- **A save in a window after the touch, examined:** it could only be the day's-end write. It would hold the mark's step complete and the task neither done nor failed. That is what main writes when a day ends with the neighbor unreached. A loss gives back the dawn's lists (`ResistanceRunState.give_back()`).

### 6. The findings' risks

- **`NeighborStarts` reading live bodies in a later pass:** it does not arise. Every pass is in the touch's tick.
- **The tick after the hold:** there is no hold.
- **The 61.7 ms outlier:** it is inside `ResistanceDirector.tick()`, about 0.87 s before the touch, with her 98 px from the mark. The run log shows it right after the mark's guard warns her. It came in one of nine runs of the same walk. The forecast would run in that same second, so step 2's record must tell its ticks apart with the lap patch.

### 7. Day 11's mast and day 12's cordon

- **Neither draws far ground at its touch.** Both place near her on drawn ground and read her place for every piece, so there is nothing to work ahead.
- **The shape does not shut them out.** A placement is a `SteppedWork` that decides while the director acts, so a later mast placement could be stepped after its touch. That would be a delay the player sees and is their fork.
- **`keep_the_ground_ahead_round()` is general.** Any task whose placement draws far ground can name it.

### 8. Is it worth it

- **The window after the touch is not worth it.** It changes five readers (the HUD, the rig, the run log's watch, the visit counter, scene recipes) and adds a hold and a snapshot. It cannot be checked by the item's own lines.
- **Work before the touch is worth it only if heavy touches are common.** Three seeds do not say. Geometry says a unit lands in most touches, but only one of the three is heavy.

## Steps

**Step 0, a measurement, no pull request.** Run `probes/lap-timing-patch-on-main.patch` over 30 city seeds of day 10, headless `--route` walks with the frame-record harness the investigation copied, `tools/machine-quiet.py` beside each.

- **Read per seed:** the units drawn at the touch and their milliseconds, the lay, the start's draw and the way.
- **Go** (my bar, proposed): at least 3 of 30 seeds draw 8 ms or more of units in the touch.
- **Otherwise** write a record and close the bullet.
- **It also shows** how often the touch sweeps a walk field afresh (a lay over 10 ms). That would be a hitch of its own.

**Step 1, the placement is an object.**

- **Files:** new `neighbor_placement.gd`; the director loses the loop and helpers; new `tests/test_neighbor_placement.gd`.
- **Test setup:** a drawn map, with fakes extending `NeighborStarts` and `KeptWalkField` made in two steps, and a recording `draws_round`.
- **Tests, each with the mutation it must fail on:**
  - `_test_whole_and_a_step_at_a_time_place_the_same`: fails when the kept start is dropped between steps.
  - `_test_a_pass_that_drew_keeps_its_start_while_offered`: fails on always drawing again, which moves the stream twice.
  - `_test_a_kept_start_no_longer_offered_is_drawn_again`.
  - `_test_a_walk_a_body_stands_on_after_the_last_draw_is_refused`: fails with the open-walk check removed.
  - `_test_no_start_moves_no_stream`.
  - `_test_a_pinned_start_is_taken_or_none`.
  - `_test_the_ground_is_asked_round_ground_points_in_order`: fails when the draw loop and `ground_points()` differ.
- **Lands if** the three placement probes print main's lines (`director_placement_fingerprint`, `unit_draw_fingerprint`, `placement_fingerprint`) and the touch's bucket is inside main's spread on the three seeds.
- **Started only on step 0's go.**

**Step 2, the forecast and the ground worked ahead.**

- **Files:** new `neighbor_forecast.gd`; `KeptWalkField.copy()`; the director's wiring; `EventManager` and `EventsAhead.keep_the_ground_ahead_round()`.
- **Tests in `tests/test_neighbor_forecast.gd`:**
  - `_test_a_forecast_moves_nothing_of_the_day`: fails when handed the day's stream.
  - `_test_the_ground_told_is_the_first_walks`.
  - `_test_it_is_made_again_when_what_it_read_moved`: fails with any stamp part removed.
  - `_test_one_step_a_tick`: fails on `finish()` in `step()`.
  - `_test_dropped_tells_no_ground`.
- **Tests in `tests/test_event_manager_units.gd`:** `_test_the_ground_a_placement_will_draw_is_worked_out_ahead`, beside the way's case. It fails with the list never worked, with a list not forgotten, and with a recorded draw in place of a kept one.
- **Tests in `tests/test_kept_walk_field.gd`:** a copy lays what the original lays, and laying the copy leaves the original as it was.
- **Tests in `tests/test_resistance_placement_kinds.gd`:** the same city placed under a clock that never spends and one that always does gives the same start, walk, stream state and drawn units.
- **Lands if**, on step 0's heavy seeds over three interleaved rounds:
  - the `contact`, `roll` and `ahead` lines equal main's in every pair;
  - the probes' hashes are main's;
  - the touch's `resistance` bucket is under 14 ms in at least 8 of 10 runs;
  - no tick before the touch has a `resistance` or `unit_draw` bucket over 8 ms that main lacks.
- **Dropped if** the forecast is right in under 8 of 10.

**Step 3, only if step 2's record leaves the heavy seeds' touch frame over 16.7 ms.** The forecast also lays the touch's own fields, and says `DayReach.keep_a_way_ahead_to(start)`.

- **`KeptWalkField` must then also keep its first field.** It makes over from that where a tile shut since has opened, so a forecast's lay can never cause a fresh sweep at the touch.
- **Test:** such a lay equals `walk_field()` and sweeps nothing. It fails with the fallback removed.
- **Lands if** the bucket drops by 3 ms or more with the same line equality.

## If the window after the touch is built anyway

- **Snapshot at the touch:** her place, the shut ground and the bodies standing. The placement reads the snapshot plus what stood since, as the trial's union does. This is needed because a body left inside the window in one trial run and a field was swept afresh for 35 ms.
- **The hold stays.** Without it a unit the events draw beside the walk adds bodies main's touch never read. Holders are counted, and `EventManager.start_day()` releases them, since the director learns of a day's end only at the next dawn.
- **Budget: a count of steps.** The neighbor then sets out on the same tick on every machine (inbox #866 in minty-dolphin). A wall clock would let a faster machine start the task's deadline earlier.
- **HUD:** `resistance_contact_available` is emitted when the contact stands, so a refusal never has a line to take down. The window is capped at 30 ticks, after which `finish()` runs.
- **Readers:** `is_placing()` is added for the rig and recipes. `_clear()` cancels the job. Nothing is saved.

## Rejected

- **The contact stood at the start in the touch's tick, the neighbor spawned later.** A later pass can move or refuse the start, and a shown task would vanish.
- **A forecast at dawn.** Every unit drawn on her way changes the list of starts, and a mark's move spends the stream.
- **Recording the forecast's units early.** Bodies drawn earlier move the start (`START_DRAW_AHEAD`'s comment says so).
- **A window of fixed length with one counted tick.** It reads the world some ticks later than main.

## For the player

**With this plan nothing in play changes, so the mechanism has no fork for them.** One judgment and one conditional fork remain.

1. **How rare may a three-frame hitch be before it is left alone?**
   - **Context:** on current main, one of three measured cities has a 49 ms frame at day 10's mark, once in a run. The others have 15 and 17 ms.
   - **"Fix it if at least one city in ten has it" (my pick):** costs steps 0 to 2.
   - **"Fix it regardless":** skips the go bar of step 0.
   - **"Leave single frames":** closes the bullet.
   - **Closest words:** "it is now very laggy we need to sort that out" (speckled-elk #1811). They name no single frame.
2. **Only if the window after the touch is chosen: may the task line, the red arrow and the neighbor's setting out come up to 0.4 s after the touch?**
   - **Yes:** costs a blank task line for that long.
   - **No (my pick):** is this plan.
   - **Closest words:** "yes, day 10 always felt right" (inbox #1919 in fluffy-sparrow), and "yeah let's just always do arrows" (busy-quail).
