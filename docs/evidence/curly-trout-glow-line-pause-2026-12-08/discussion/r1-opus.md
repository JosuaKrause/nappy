# curly-trout, round 1: the Opus planner on Fable's design

Read whole: `design-fable.md`, its `probe-fable/commands.txt`, against the code at main (`a9b5a1e9e`). No Godot run (code reading settles every point below).

## Where Fable's design is better than mine (conceded)

1. **The tests.** `tests/test_hud.gd` steps real frames: `_stand()` awaits `process_frame` and reads a `Stopwatch` node. The suite's HUD is added under the runner (`t.add_child(hud)`, `_hud()`), and neither `tests/test_runner.gd` nor `tests.tscn` sets a process mode. So under `get_tree().paused = true` the suite's HUD does not process at all, and **my three tests would pass with the fix removed**. Fable's rule is right and goes in the joint plan: the suite's HUD and its `Stopwatch` get `PROCESS_MODE_ALWAYS`, as `main` gives the HUD, and each paused stand checks that the stopwatch moved.
2. **The evidence that it happens in the game.** Fable ran a played pause (`tools/shot.sh … --press pause 7.24 --press pause 10.74`, pair 3): `up` is followed at once by `gone … after 3.0s` before, and by three seconds of play after. Mine was inferred from code. Fable's window figures are also measured where mine were a bound: 3.3 s at the median, 4.9 s at most, 13% of the walk to the park. Take Fable's.
3. **The chalk mark's message**: a teaching line said at the mark and nowhere else, so a pause there loses it for good. I missed it. It is in Fable's clock table.
4. **The two patches for this same fault**: `HUD._on_controls_chosen()` says the walking lesson again because it "counted down hidden behind the title", and `hold_the_walking_line()` holds it because it "would run out unseen". I missed both. **There is a third, which neither plan names**: `main._engage_the_day()`'s doc says the escape's section title is said once she walks "since the HUD runs through a pause and a line said behind the brief would spend its life there". The call stays where it is, but that reason stops being true, so the joint plan rewords it.
5. **The review item** in `docs/review/2026-12-06-sunny-tapir.md`, where the glow line's other items stand. Mine named only the reviewer. Take Fable's wording.
6. **The probe**: rerun Fable's pair 3 before and after. My batch of played runs read the stamp gap, which Fable's runs could not show: they were `--invincible`, where the stamps read 0.0. And the batch only shows that nothing changes when nothing pauses, which the suites already show. Drop mine.

## Where Fable's design is wrong

1. **The `begin_day()` refund lands after the dawn is photographed, so it can be undone.** `RunFlow.start()` announces `day_started` "once the dawn is photographed" (`src/run/run_flow.gd`, the doc of `start()`). The HUD's `use_the_day()` hears `day_started`, so `HudLines.begin_day()` runs after the dawn snapshot (`HintLedger._dawn_shown`) has already copied the show as counted. Two paths then put it back as counted:
   - a loss on the next day: `HintLedger.give_back()` sets `_shown = _dawn_shown.duplicate()`;
   - a quit from the summary: the day-over save (`main._on_day_finished()` → `_save_now(false)`) was written before any refund, so a resume finds the show counted.
   
   **The fix is to end the line at the day's end, not the next day's start.** `EventBus.day_ended` is emitted inside `DayDirector.finish_day()` (`src/run/day_director.gd`), before `main` writes the day-over save and before the next dawn's snapshot. The HUD connects `EventBus.day_ended` and asks `HudLines` to end a standing glow line through `_end_the_glow()` (refund under `GLOW_COUNTED_AFTER_SECONDS`, `glow_line_ended` said). `begin_day()` also ends, the same way, any line still standing, for a start with no `day_ended` before it (a checkpoint's boot, a restart). Ending twice cannot happen: `_end_the_glow()` zeroes `_glow_left`, and the second call finds nothing standing. A loss cannot double the refund: the line's ids were at zero at dawn, `give_back()` copies the dawn, and `refund_show()` stops at zero, whatever the order. This also settles Fable's F5: the `gone` line lands at the finished day's end, stamped with its frozen clock.
2. **My own pick, keeping the covered line counted, is wrong too, and I withdraw it.** My reason was that a refund would make the run in memory differ from the save. That holds only for a refund at `begin_day()`. At `day_ended` it lands before the save. Rarity was my other reason, but it is no reason to keep a known path where reading (2) fails: a line seen 0.3 s, then the summary, counted.
3. **Minor: "the log's stamps stand at 0.0 through day 1"** reads as a general fact. Fable's runs were all `--invincible` (`F=… --invincible`), and that flag alone stands the clock still (`Telemetry.INVINCIBLE_HEADER_NOTE`). Whether day 1's clock runs in normal play is not shown by those runs. The record should state it only as what those runs show.
4. **Minor: rerunning `dotted_hare_glow_cross.gd` before and after checks nothing.** The probe steps `HudLines` with its own clock, never pauses, and walks one day, so neither the HUD's gate nor the end of the day can reach it. Drop it and spare the engine.

## `hold_the_walking_line()`: delete it (agree with Fable's F1)

Checked in `src/main.gd`. `_play_the_opening_shot()` sets `get_tree().paused = true` itself ("the day waits for the shot's end"), and `_engage_the_day()` unpauses at the shot's end. On a resumed day 1, the brief's continue unpauses (`SummaryScreen.dismiss()`), and `_begin_the_day()` → `_play_the_opening_shot()` pauses again in the same call, with no frame between. With the gate, the walking lesson said at the title's press (`_on_controls_chosen()`, worded by the signal's own `joystick`) waits whole until play begins. The hold then does nothing a reader could tell. Delete `hold_the_walking_line()`, `say_the_walking_line()`, `_walking_line_waits` and `_chosen_joystick`, the two calls in `main` (`_on_title_start()`, `_on_opening_shot_finished()`), and the doc mentions (`_the_opening_shot_route()`, `_play_the_opening_shot()`'s list for taking the shot out). `_on_controls_chosen()`'s doc then gives the wording as the only reason for saying the line again. Fable's test 5 guards it.

## The joint plan, one line per difference

| Difference | Joint plan |
|---|---|
| Reading | (2), both plans: built, open to overturn, not a board question |
| The gate | both: `HUD._process()` works out played seconds once and hands them to `_lines.step()` and the announcement's decay; `HudLines` doc only |
| A glow line the summary covers | **end it at `EventBus.day_ended`** (the HUD asks `HudLines`; refund rule and `gone` line as any end), and in `begin_day()` for a start with none before it. Not Fable's `begin_day()` alone, not my keep-as-counted |
| The walking-line hold | delete it (Fable's F1) |
| `_engage_the_day()`'s doc on the section title | reword its reason (new; neither plan had it) |
| Tests | Fable's 1 to 5, with the suite's HUD and `Stopwatch` on `PROCESS_MODE_ALWAYS` and the stopwatch checked. Fable's 4 (`test_hud_lines`) stays for `begin_day()`, plus **a sixth in `test_hud.gd`**: a glow line up 0.5 s, then `EventBus.day_ended` emitted, so both ids have their show again and `glow_line_ended(true, 0.5, true)` was said. *Mutation*: the HUD's `day_ended` connection removed, so the test fails |
| Probe | Fable's pair 3, rerun on the branch, before and after; not my batch, not the dotted-hare rerun |
| Measurement in the record | Fable's window figures and played pair; my structural reading of the summary (home streets clear, the day goes on past the park) beside its "not measured" |
| Docs | both lists, plus `EventBus.glow_line_ended`'s doc and the `cue` row in `docs/TELEMETRY.md`: a standing line writes its `gone` line at the day's end |
| Review | the fresh Opus reviewer, and Fable's item in `docs/review/2026-12-06-sunny-tapir.md` |
| F2 (the time it had left), F3 (HUD text dimmed under the pause), F4 (no pause line in the log) | agree with Fable's picks; my F1 (the pause lesson comes back for its remaining seconds) is the same rule as Fable's F2 |
| Build | Sonnet |
