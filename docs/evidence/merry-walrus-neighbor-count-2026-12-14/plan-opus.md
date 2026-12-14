# Plan: day 10's neighbor placed on a fixed schedule of ticks

Read only: nothing was run in Godot. "Measured" means read from the trial's kept records and run logs.

## Verdict

- **Build it only if a seed sweep (step 0) says the case is common.** The gain is one hitch, once in a 14-day run, only on cities where a heavy unit lies undrawn on the neighbor's walk. Seed 1234 has that case: a 49 ms frame. Seeds 4242 and 67 have frames of 14.6 and 16.8 ms, which do not need it.
- **If built, not the trial's shape.** Three changes make it smaller and safer:
  1. The units are **worked out by the events' existing work-ahead, which writes nothing**. They are recorded whole on a fixed tick. There is no stepped recording and **no hold on the events**.
  2. **Every write lands on a fixed tick.** The clock decides only whether a draw was ready.
  3. `_step` stays null during the window. That is the state a refusal already leaves, so `current_step()` and `contact_position()` need no special case.

## What I checked in the findings

| Claim | What the code or records say |
|---|---|
| Window 0.37 s on seed 1234 | **About 0.65 s.** `project.godot:116` sets 30 physics ticks a second. The job's first and last frames are 628 ms apart in `cmp1/r2-spread` and 669 ms in `union`. The HUD's blank and the late arrow are twice what F1 says. |
| The hold is kept because three seeds cannot exclude a race | Run logs held and not held **match on every line but timings and file names**, on all three seeds. The hold did nothing there. |
| `ahead` lines move "with the window" | They move because the **route rig** walks differently. `current_step()` is null for 20 ticks, so it plans its leg later (34.4 s against 33.8 s on seed 1234) and stands beside the mark's robber. Held or not gives the same lines. |
| The spread's frames are fine | The kept analysis shows 37 ms at seed 1234's last tick. 21.6 ms of it is the rig's planning, so the game's part is about 15 ms. |
| Seed 1234 "draws one unit in 29 to 30 ms" | The lap shows one **point** that drew. `UnitDraw.draw()` pulls every lower-ranked touching unit first, so the number of units is not known. |
| The 35 ms tick was "a field swept afresh" | **Not shown.** `merry-walrus-sunny-quail` has a sweep at 5.5 to 8.4 ms (another machine). One run in many, like the 61.7 ms outlier, so it may be noise. The union is kept anyway, for exactness. |
| A placing window must be hidden from readers | One reader was missed. `SceneRecipeRuntime._bind_task_names()` (from line 797) reads "finished mark, no task" as a refusal and **fails the scene**. |

## 1. The objects

All in `src/resistance/` (simulation). They depend on `SteppedWork`, `WayConfirmation.STEP` and the map below them, so no dependency points up.

**`NeighborWalks`**: what is true of the neighbor's walk all day, derived once.
- It takes over `_neighbor_starts`, `_neighbor_walks`, `_the_neighbors_walks()`, `_neighbor_walk_asked_for()`, `_neighbor_walk_shut()`, `_bodies_standing_but_the_door()` and the dawn's ask.
- Handed the map, the siting, the neighbor's speed and a callable for the reach.
- Methods:
  - `prime()` at the dawn
  - `forget()`
  - `begin(rng, her, draws_round, pinned) -> NeighborPlacement`

**`NeighborPlacement extends PlacementWork`**: one placement. It says where, never who. The director still spawns the neighbor.
- `advance()` does one piece:
  - **lay**: read the shut ground, lay the field.
  - **start**: draw or keep the start, walk home, list the points.
  - **draw**: draw the units round every point, whole, in main's order.
- `is_done()`; `finish()` is inherited and is the whole in one call, for probes.
- `ground_to_draw() -> PackedVector2Array`: the points the next step draws round, empty where it draws nothing.
- `start()` (`NO_TILE` where refused), `walk()`, `tiles_from_home()`.
- State kept: her position, the rng, the pass, which field, the kept start, the field, the path, the points, and the union of ground shut since the touch.

**`PlacementWork extends SteppedWork`**: adds `ground_to_draw()`, empty by default.

**`PlacementPace`**: when a step is taken.
- Handed a `PlacementWork` and `works_ahead_round: func(points) -> bool`. `tick()` takes one step, or counts down a wait.
- The director owns it, makes it at the touch and ticks it first in `_tick_the_day()`.
- `_clear()` drops it and gives the points back.

**On the events**: `EventManager.work_ahead_round(points) -> bool`, through to `EventsAhead`. It hands over the ground a placement will draw and answers whether any unit there is undrawn. An empty list ends it. `_work_the_way_ahead()` (`events_ahead.gd:574`) already does this for a way to one fixed tile, so the list of units gets a second source. While set, these units go before her own.

**`_begin_step()` splits in two.** The second half, `_stand_the_contact(step, neighbor, ...)`, is everything from the `at` choice down. Other days call both halves in one tick, as now.

## 2. Exactness

| Input | Rule |
|---|---|
| Her position | Snapshot at the touch. The 400 px edge decides the start (`NeighborStarts._is_clear_of()`). |
| The mark, `at_dawn`, the mover's ask | Snapshot. |
| Ground shut and bodies standing | Read at the touch, then **only added to**: each pass lays over the union of everything seen since. A body that leaves does not reopen ground, which is main's answer and saves a sweep. |
| The day stream `_rng` | Live and safe: with `_step` null, no other reader of it runs on day 10. |
| Units | Live. A unit's draw is a function of the dawn and the seed in any order (`UnitDraw`'s contract), except beside a beat. |
| The kept start's tile in a later pass | Live **on purpose** (the findings' risk 1). A body that arrived on it makes the start wrong, and a redraw is right. |

**One new rule is needed without a hold.** The events' own drain may draw a unit along the walk during the wait, and the draw step then finds nothing to draw. So another pass is taken when **the points had an undrawn unit at the start step, or the path crosses ground shut since the pass's lay**. In `finish()` the second half is never true, so the whole is main's loop.

**The hold is dropped.** It did nothing measurable. It also pauses the director's siting clock, leaves a lump for its last tick, and needs a seam that counts holders.

**What may still differ from main:**
- **A body that arrives on ground the placement reads during the window.** The result is valid, and better informed than main's.
- **A beat laid in the window in a unit main had already drawn.** The unit then draws round it, as `UnitDraw` allows.
- Both are functions of her walk and the tick, never of the machine.

**The `ahead` lines.** For the player nothing moves them but those two races. For the rig they move because it waits for the task. The check is a walk that does not head for the task, `--route mark,calm,home`, where all `contact`, `roll` and `ahead` lines must equal main's. On `mark,task,...` only `contact` and `roll` are held.

## 3. The budget: neither a clock nor a count of steps, but a fixed schedule

The player's words decide this: "if the player were to do exactly the same everything would behave exactly the same" (inbox #1521 in breezy-magpie).
- **A wall-clock budget breaks it.** The neighbor would set out on a different tick on each machine.
- **A count of steps breaks it too.** How much of a unit is already worked out depends on earlier clock budgets.

The schedule:
- One piece a tick.
- **If any unit along the walk is undrawn, a flat wait of `GROUND_WAIT_TICKS` = 10 (0.33 s)**, then the draw, whole.
- The work in the wait is wall-clock: 4 ms a tick in place of the usual 2 ms (`WORK_AHEAD_BUDGET_USEC`), in the `unit_draw` bucket. 40 ms covers seed 1234's 30.
- If the wait ends with a draw not ready, the rest is done whole in that tick. That is never worse than today, and the run log names it, as `_note_a_draw_not_worked_out()` does now.
- Never ended early when the draw is ready, since that would depend on the clock.

| Tick (seed 1234, main's lap figures) | Work |
|---|---|
| T, the touch | snapshot, ground read, lay: 3.5 ms |
| T+1 | start 3.0, walk home, point lookups: about 4 ms |
| T+2 to T+11 | the events work ahead: at most 4 ms |
| T+12 | draw, recording kept draws: expected about 1 ms, not measured |
| T+13, T+14 | lay again, walk: under 1.5 ms |
| T+15 | spawn and the way confirmed: 4.2 ms |

That is 0.5 s with a unit to draw and 2 ticks (0.07 s) without.

**The trial's 3.5 to 4 ms first tick is handled by putting the lay and the start in separate ticks.** Neither is sliced. Beside about 8 ms of other work, 4 ms fits 16.7.

## 4. What the player sees

- **The task line: no blank, ever.** On a mark's completion the HUD shows the unlocked task's line itself. `_warm_the_words_of_the_touch()` already finds that task with `by_index(step.index + 1)`. The same on every day.
- **A refusal** emits one new signal, `resistance_task_refused(step)`, and the HUD clears the line.
- **`resistance_contact_available` still comes when the contact stands**, so `VisitCounter` never opens a task that has no place.
- **The red arrow and the neighbor** come at the end: 0.07 s, or 0.5 s with a unit to draw. The arrow cannot come sooner, since a later pass may move the start.
- **The first frame** shows the mark crossed through, its message and the task line, as now. The neighbor is off screen throughout.

## 5. Pause, save, end, second touch

- **Pause.** `main._physics_process()` ticks the resistance only while the walk steps. The work-ahead runs from the events' own tick, which pauses with the city. Both stop.
- **Save: nothing in the window is ever written.**
  - `_save_now()` is called only at a day's or section's start, on its outcome, on a brief, and for a resumed run (`main.gd` 1322, 1708, 1710, 2341, 2362, 2371, 2479, 2552).
  - "The save is the run, never the moment inside a day" (`game_save.gd`).
  - Closing the game in the window resumes as a lost day at its dawn, as closing it a second later does.
  - The mark's completion is in memory only, as on main.
- **The day's end or a lost run.** Ticks stop, and the next `_start_the_day()` calls `_clear()`. No neighbor stands half placed. Units drawn are the day's own. One small difference: a day that ends inside the window does not count `task-skipped` in GoatCounter.
- **A second touch.** Impossible: the mark is finished, and nothing else is on offer.
- **Readers.** `_bind_task_names()` waits on a new `is_placing()`. The route rig needs nothing, since its resolve timeout is 2 s. `_tick_the_day()` already returns on a null `_step`.

## 6. The findings' risks

1. **Live bodies in a later pass.** Kept on purpose (section 2).
2. **Window length by machine speed.** Gone.
3. **The tick after the hold.** Gone with the hold.
4. **The 61.7 ms outlier.** One run in nine, 0.85 s before the touch, all in `resistance`. The same run's siblings do not have it. Left as a lead.
5. **New: a draw of her own already under way is finished first** (`UnitDraw._working`, one at a time), which can eat the wait. The run-log line counts it. If it is common, let `UnitDraw` set one job aside.
6. **New: `KeptWalkField` sweeps the city afresh at the touch if any body has left since the dawn.** Not seen on three seeds. Step 3's walks must count it.
7. **New: the way confirmed at T+15 may itself draw a heavy unit.** Step 0 counts it. If common, `reach.keep_a_way_ahead_to(start)` during the wait already exists for this.

## 7. Days 11 and 12

Neither is built here.
- **Day 11's mast** becomes a `PlacementWork` on the same pace, with her position snapshot for its one `randf()`.
- **Day 12's cordon** needs no ground drawn. Its `_set_out()` becomes a `PlacementWork` with an empty `ground_to_draw()`, on a pace `ResistanceHappenings` owns.
- Nothing in `PlacementPace` names the neighbor or the director. Whether the park may close a few ticks late is a question for then.

## 8. Steps

**Step 0. The probe. No `src/` change. It decides everything.**
- `tests/probes/neighbor_touch_over_seeds.gd`, seeds 1 to 60, day 10.
- It draws the ground along the way from home to the mark as her walk would (stream radius plus `EVENT_DRAW_AHEAD`), then prints per city:
  - units undrawn along the neighbor's walk, pulled ones included
  - their cost in ms
  - units drawn by the way confirmation
  - how many different starts eight touch bearings 36 px round the mark give (the test of rejected options A and B below)
- **Drop the whole item if fewer than 1 city in 10 has units over 10 ms.** Then record the figures and close the bullet.
- The 90th percentile of the cost sets `GROUND_WAIT_TICKS`, capped at 15.

**Step 1. `NeighborWalks` and `NeighborPlacement` come out of the director; the touch calls `finish()`.**
- Files: the two classes, `placement_work.gd`, `resistance_director.gd`, the fingerprint probe's call.
- Lands if `director_placement_fingerprint.gd` and `unit_draw_fingerprint.gd` print main's lines and the touch is not slower.
- `tests/test_neighbor_placement.gd`, on a hand-drawn street with a stand-in for the draw:

| Test | Must fail when |
|---|---|
| stepped and finished give the same start, walk, draws and rng state | a step draws the start again |
| her walking on between steps changes nothing | the live position is read |
| a body that leaves between passes keeps its ground shut | the union is dropped |
| a body put on the walk between steps makes another pass | only "had an undrawn unit" is asked |
| a body on the kept start draws another start | the kept start is not asked again |
| a walk still blocked after the last pass falls to the second field, then refuses | the last open check is removed |
| `ground_to_draw()` is what the next step draws round | a corner is left out |

**Step 2. The HUD names the unlocked task at the touch, and a refusal takes it down.**
- Files: `hud.gd`, `event_bus.gd`, `resistance_director.gd`. Invisible on its own.
- Tests:
  - `test_hud.gd`: the line is up after the mark's completion with no contact yet (fails if `_contact_step = 0` stays). A refusal clears it (fails with no handler). A finished perform step still blanks it.
  - `test_resistance_sent_places.gd`: a refused place tells the bus once.

**Step 3. The schedule.**
- Files: `placement_pace.gd`, `resistance_director.gd`, `events_ahead.gd`, `event_manager.gd`, `scene_recipe_runtime.gd`, and the test helpers that read a mark (they tick until `is_placing()` is false).
- Tests:
  - `test_placement_pace.gd`: the same ticks whether the draw is ready or not (fails if the wait ends early). No wait with nothing undrawn. One step a tick.
  - `test_event_manager_units.gd`: working ahead round points records nothing (fails if it draws). The recorded draw equals the draw made at once. These units go before her own. An empty list ends it.
  - `test_resistance_neighbor_walks.gd`: in the window the step is null, there is no arrow, and no neighbor stands. Ticked and finished stand the same start and walk. A new day in the window drops it and gives the points back (fails if `_clear()` forgets).
  - `test_resistance_recipe_task.gd`: a scene does not fail in the window.
- **Measured**:
  - Headless and windowed records of seeds 4242, 67, 1234 and step 0's three worst, 3 rounds, main and change interleaved, `tools/machine-quiet.py` beside each.
  - The `--route mark,calm,home` line check.
- **Lands if** all hold:
  - in the window no tick has `resistance` plus `unit_draw` over 8 ms
  - no headless frame without the rig is over 16.7 ms
  - the windowed worst frame falls on every seed where main's touch is over 16 ms
  - placements are equal
- **Drop if** the windowed gain is not seen, as `merry-walrus-round-sparrow` was dropped, or if draws are not ready on more than 1 touch in 10.

**After it:** refile the item's other bullets with the new shape, and correct "0.37 s".

## Rejected

- **A. Predict the start before the touch and work ahead then.** No window at all, so the most attractive. But the start depends on which tiles lie within 400 px of her. On seed 1234 the mark is about 70 tiles' walk from home and the band is 71 to 87, so the edge probably cuts the band on the very seed that matters. A miss costs today's hitch.
- **B. The same, with the 400 px measured from the mark.** Predictable, but it changes some days' start, against the item's rule, which is the filer's and not the player's. It also misses a runner, who covers the last 114 px in 0.7 s, under the 1 s "seen" dwell. **If step 0 shows the eight bearings nearly always agree, A beats this plan and steps 2 and 3 should not be built.** Step 1's object serves it unchanged, since `her` is handed in.
- **C. The trial's stepped recording under a hold.** It needs a second way to draw ground and a hold seam, and its window depends on the machine.
- **D. Slicing the start's draw or the lay.** Under 4 ms each; not needed.

## For the player

**One question: may day 10's neighbor and the red arrow to them appear up to half a second after the mark is touched?**

- **Context.** On day 10 you touch a chalk mark, and the game picks where the neighbor who is walking home starts, far off screen. On some cities that freezes the game for about 50 ms, two or three dropped frames, once in the day. Spreading the work removes the freeze.
- **What changes.** The mark's message and the task line still appear at once. The red arrow comes 0.07 s later on most cities measured so far, and 0.5 s later where the pick is heavy. The neighbor sets out that much later too.
- **Yes (my pick).** No freeze there. The arrow's delay falls while the mark's message is being read.
- **No.** The arrow stays instant and the freeze stays on those cities.
- **Closest recorded words.** "it is now very laggy we need to sort that out" (speckled-elk #1811), and "yeah let's just always do arrows" (busy-quail), which says every task has an arrow and not how soon. I found no word on the timing.
- **When to ask.** Only if step 0 shows the freeze is common enough to fix.