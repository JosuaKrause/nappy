# curly-trout, the glow line runs under the pause: the joint plan

2026-12-08. Joint plan of the Fable and Opus planners, from `design-fable.md`, `plan-opus.md`, the two critiques in `discussion/r1-fable.md` and `discussion/r1-opus.md`. Read against main at `a9b5a1e9e`. For a Sonnet build. The entry: `docs/todo/2026-12-07-curly-trout/README.md`.

**The glow line** is the sentence on the HUD's teaching line that says what a glow means: "A glow means its noise is reaching her.", and for a thing to cross for also "That's why we cross.". `HudLines` (`src/ui/hud_lines.gd`) puts it up for 3 s (`GLOW_LINE_SECONDS`). Each text is said once a run, counted in the run's `HintLedger`, and a line shown under 1 s (`GLOW_COUNTED_AFTER_SECONDS`) gives its show back.

## 1. The pick: a paused second is not a second shown (reading 2)

**While the tree is paused, no HUD line's clock runs.** A line the pause or the day summary covers keeps the seconds it had left. Built on the pick and open to the player's overturn. It is not a board question, because it narrows nothing the player asked for:

- **The player must *learn* that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk).** Under reading 1, the one sentence that teaches this is counted as said while a screen covers it. Being once a run, it is then never said again. It can even go up *under* the pause: `HudLines.step()` keeps counting her words' 2 s and calling `_look_for_the_glow()` while paused.
- **No shower of text (inbox #2040 in dappled-hawk)**: reading 2 adds no line and no show. A covered line finishes only the seconds it had left.
- No words of the player say a paused second counts. `main` already states the rule for the rest of the run: "Nothing about the run may advance behind a screen the player has not dismissed" (the doc of `_open_the_title()`).

## 2. What was measured (for the record)

- **It happens in the game.** Fable's played pair (`probe-fable/commands.txt`, pair 3; seed 63, day 1, `--press pause 7.24 --press pause 10.74`). *Before*: `glow line: cross text up`, then at once `glow line gone: cross text after 3.0s`, before the next line of play (`near dog_walker … 59px`). About 0.2 s was shown, 3.0 s counted, nothing given back, and the line was never said again that run. *After* (a scratch fix): `up`, then `near` 59, 30, 15 px, `walk_wide obsolete after 2.83 s`, `near moving_van`, and only then `gone … after 3.0s`. Under the pause the line stands behind the pause screen's 78% scrim with the buttons across it (`probe-fable/s63-pause-0.6s-after-up-shot-at-8.6.png`).
- **The window**: 300 day-1 walks, seeds 1 to 150, the line walk and the crossing walk (`.claude/briefs/designs/glow-no-moment/probe-fable/count-key-change-seeds-1-150.txt`), 289 counted lines. A pause opened anywhere from the later of *her thought goes up* and *the thing's rim is drawn* to the line's end spends the line. That window is 3.3 s at the median, 4.6 s at the 90th percentile and 4.9 s at most: 13% of the 28.5 s (median) from her door to the park's thought. Its head, where the line is born under the pause and never shown, is 0.3 s at the median and 1.9 s at most.
- **When lines go up**: the saved sweep `docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/probe/after-day1.txt` and `after-day2.txt`. 887 day-1 lines go up 1.7 to 27.6 s into the walk to the park (median 6.9 s), and 86 day-2 lines 2.3 to 25.3 s (median 11.4 s).
- **How often a player pauses is recorded nowhere.** The run log writes no pause, and the played logs on this machine predate the glow line's `cue` lines (#2065). The focus-loss pause (`ReturnWindow`, `main._pause_on_focus_lost()`) opens at any second, with no choice by the player.
- **The day summary** covers a line only when one goes up in the last few seconds of a won day. That is rare by construction: the day ends at home after the park and the return leg, and `DaySpec.keeps_the_home_streets_clear()` keeps every event off her own street and the home block. The probe walks only to the park, so the played batch in section 6 gives the count.
- **The played log can show the fault without a new line**: a stamp is the day clock (`Telemetry.set_clock()`), which stops under the pause. A `gone … after 3.0s` stamped under 3.0 s after its `up` is a line that ran under a pause. `--invincible` stands the clock still (`Telemetry.INVINCIBLE_HEADER_NOTE`), so only a run without it can show the gap.

## 3. Which clocks share the fault

| Clock | Where | Under a pause today |
|---|---|---|
| The glow line's 3 s and its shown seconds (`_glow_left`, `_glow_stood`) | `HudLines.step()` | run out, counted |
| Her words' 2 s before the glow line (`_stood`) | `HudLines.step()` | run out, so the line goes up under the pause screen |
| Her words' fade (`_fade_left`, 0.4 s) | `HudLines.step()` | her words go while the frozen cloud is mid-fade |
| The teaching line (`_teach_left`): the walking lesson, the pause lesson, the chalk mark's message (`_on_resistance_step_completed()`, said at the mark and nowhere else), an escape section's title (7 s each), the run lesson (the chaser's warning plus 5 s) | `HudLines.step()` | runs out |
| The status line's announcement, "The loudspeakers cut out mid-sentence." (`_announcement_for`, 7 s) | `HUD._process()` | runs out |
| The pause lesson's standing count (`_stood_for`) | `HUD._teach_the_pause()` | already resets while paused: unchanged |
| **Her thought bubbles**: the cloud's 4 s, its obsolete second, its fade, the rest, every watcher's count | `HintWatch._physics_process()` (`src/player/hints/`) | **no fault**: `HintWatch` stands under the world's `WorldSimulation`, which pauses with the city; no wall clock is read in `src/player/hints/` |
| The save indicator (`src/ui/save_indicator.gd`) | its own `_process` | runs, **deliberately**: the save it reports is made while the summary stands. Unchanged |

**One fix in one shared place covers every faulty row**: `HUD._process()` is the one place that hands the HUD's line clocks their seconds. There is no branch on which line stands (designing-classes: the fix in the shared mechanism).

## 4. The change

### `src/ui/hud.gd`
1. **`_process(delta)`**: at the top, `var played := 0.0 if get_tree().paused else delta`. Hand `played` to `_lines.step()` and to the announcement's decay (`_announcement_for = maxf(0.0, _announcement_for - played)`). `_teach_the_pause(delta)` is unchanged. Its doc: the HUD is the frame and keeps drawing under a pause; its lines' clocks count seconds of play. A second the tree is paused for (the pause screen, the day summary, the title, the opening shot, the beat a lost day holds, the escape's walk-in) is not a second a line was read in.
2. **The day's end ends a standing glow line.** In `_ready()`, `EventBus.day_ended.connect(_on_day_ended)`. `_on_day_ended(_day: int, _result: GameEnums.DayResult, _cause: String, _elapsed: float)` calls `_lines.end_the_day()`, then `_show_the_lines()`.
3. **Delete the opening shot's hold**: `hold_the_walking_line()`, `say_the_walking_line()`, `_walking_line_waits` and `_chosen_joystick`, with their docs. `_on_controls_chosen()` becomes: on day 1, `_say_the_walking_lesson(joystick)`. Its doc: the lesson said at dawn was worded for the scheme in force before the player chose one, so it is said again in the chosen wording for its full length. It waits whole behind the title and the opening shot because no line's clock runs while the tree is paused. Drop "counted down hidden behind the title" and the hold.
4. **The pause lesson's doc** ("`HUD` itself keeps running behind the title, the pause and the between-days summary"): add that its lines' clocks do not.

### `src/ui/hud_lines.gd`
1. **New public `end_the_day()`**: "The day is over: a standing glow line ends as any end does, giving back its shows if it was shown under `GLOW_COUNTED_AFTER_SECONDS` and saying so on the bus." Body: `if _glow_stands(): _end_the_glow()`.
2. **`begin_day()` is unchanged.** Every way a day ends goes through `DayDirector.finish_day()`, which emits `day_ended`.
3. **Docs**: the class doc's "every frame's time" becomes "every second of play (the HUD hands none while the tree is paused)", and `step()`'s doc says the same. The class doc adds that a line standing when the day ends is ended then (`end_the_day()`).

**Why `day_ended` and not `begin_day()`** (both critiques): `DayDirector.start()` photographs the dawn (`RunCalendar.begin_day()` → `HintLedger._dawn_shown`) before `day_started` reaches `HUD.use_the_day()`, and the day-over save is written before then too. A refund in `begin_day()` could therefore be undone: by a loss on the next day (`HintLedger.give_back()` sets `_shown = _dawn_shown`), or by a game closed on the summary. `DayDirector.finish_day()` emits `day_ended` before the calendar moves and before `main._on_day_finished()` saves, so the ledger in memory, the next dawn's photograph and the save agree. On a lost day, `give_back()` copies the dawn, at which the line's ids were zero, and `refund_show()` stops at zero, so nothing doubles. Seen on screen: on a lost day the glow line leaves the teaching label on the frame the day ends, so the beat a lost day holds (`LossHold`) shows her words there, or nothing.

### `src/main.gd` (the hold's delete)
- `_on_title_start()`: drop `if shot_route != null: _hud.hold_the_walking_line()` and its `shot_route` local if nothing else reads it.
- `_on_opening_shot_finished()`: drop `_hud.say_the_walking_line()`.
- Docs: `_the_opening_shot_route()` ("the HUD holds the walking line for the shot"), `_play_the_opening_shot()` ("The walking line is said when it ends (`HUD.hold_the_walking_line()`)" and "the HUD's hold" in its list for taking the shot out).
- **`_engage_the_day()`'s doc** on the escape section's title: the call stays where it is, said once she walks it. Its reason "since the HUD runs through a pause and a line said behind the brief would spend its life there" becomes: the title is the walk's first line, said as the walk begins.

Why the delete is safe, from the code: the tree is paused and the HUD hidden from the title's press to `_engage_the_day()`. `_play_the_opening_shot()` sets `get_tree().paused = true` itself. On a resumed day 1, the brief's continue unpauses (`SummaryScreen.dismiss()`), and `_begin_the_day()` → `_play_the_opening_shot()` pauses again in the same call, with no frame between. The builder confirms that resumed path by reading it once more.

### Other docs
- `src/autoload/event_bus.gd`, `glow_line_ended`'s doc: "the seconds it was shown leave out those it stood under the run lesson and under a pause"; replace "but for a line a new day finds standing, which is dropped unsaid" with "a line standing when the day ends is ended then".
- `docs/TELEMETRY.md`, the `cue` row: the seconds after `gone` are seconds of play, leaving out those under a pause as well as those under the run lesson. Replace "A line a new day finds standing writes no `gone` line" with "a line standing when the day ends writes its `gone` line then, with `, its show given back` when it was shown under a second".
- `docs/EVENTS.md`, "What is shown at once": after "A line that is covered is not dropped: its clock runs on", add that every line's clock counts seconds of play, none running while the game is paused, and that a glow line standing when the day ends is ended then.
- `docs/MECHANICS.md` (around line 940): the sentence naming `HUD.hold_the_walking_line()` / `say_the_walking_line()` now says the walking line said at the choice waits whole behind the opening shot because no line's clock runs while the tree is paused.
- Grep for `hold_the_walking_line`, `say_the_walking_line` and "HUD runs through a pause" / "keeps running behind" afterwards: none may be left saying the old thing outside `docs/decisions/` and `docs/evidence/`.

**Rejected** (for the record): (a) reading 1; (b) making the whole HUD pausable (`main._pauses_with_the_game(_hud)`): the home and task arrows (`HomeArrow._process()`) and the status line's group lookup would stop for a fault that lives only in the clocks, and no suite could hold it at the HUD; (c) handing `HudLines` a pause flag or a clock object: a second place to ask what pauses; (d) a guard in the glow line's branch only: a branch keyed on one line; (e) the refund in `begin_day()` (above); (f) keeping a line the summary covers counted (Opus's first plan): it leaves the summary half of the entry open.

## 5. Tests, each with the mutation that fails it

All of them follow **writing-tests**: real frames, never `_process()` called by hand. **In `tests/test_hud.gd`, a paused case sets the suite's HUD and its `Stopwatch` to `PROCESS_MODE_ALWAYS`**, as the HUD inherits it from `main`; neither `tests/run_tests.gd` nor the suite sets one, so otherwise nothing processes under the pause and every check passes with the fix removed. Each paused stand asserts the stopwatch moved past the seconds it stands for. Each case sets `t.get_tree().paused = true` as `tests/test_pause.gd` does, and puts it back to `false` before it returns, on every path. Use the suite's `_stand()` with its `Stopwatch`.

1. **`_test_no_line_clock_runs_while_the_tree_is_paused`**: `say_once("x")`; pause; stand longer than `TEACH_SECONDS` (7 s) of frames, stopwatch checked. The teaching label still says "x" at alpha 1. Unpause; the line is still there just before its 7 s of play are out, and gone after. *Mutation*: `_lines.step(delta)` in place of `played`.
2. **`_test_a_paused_glow_line_is_neither_spent_nor_put_up`**, on `EventBus` as `_test_the_glow_line_takes_the_line_from_her_words` sends it (`thought_put_up` with `walk_wide`, the cross case and a thing id; `rim_drawn(thing, true)`), with `glow_line_said` and `glow_line_ended` recorded:
   - (a) the line up and stood 0.5 s; pause and stand past 3 s. The label still shows the glow text, and no `glow_line_ended` was heard. Unpause; it ends after about 2.5 s more with `ended(true, ≈3.0, false)`.
   - (b) a fresh HUD and run: the thought up 1 s with its rim drawn; pause and stand past 2 s. No `glow_line_said`, no glow text on the label, and the run's ledger still has the show of `HudLines.GLOW_HINT` and `GLOW_CROSS_HINT`.
   
   *Mutation*: the same as test 1.
3. **`_test_the_announcement_waits_out_a_pause`**: `EventBus.city_went_quiet.emit()`; pause and stand past 7 s. The status line still says `Texts.CITY_WENT_QUIET`. *Mutation*: `_announcement_for` counts down by `delta` while `_lines` still gets `played`.
4. **`_test_the_days_end_ends_a_standing_glow_line`**: a glow line (cross case) up and stood 0.5 s, unpaused, then `EventBus.day_ended.emit(1, GameEnums.DayResult.WON, "", 10.0)`. The label no longer shows it, `glow_line_ended(true, ≈0.5, true)` was heard, and both ids have their show again in the run's ledger. *Mutation*: the HUD's `day_ended` connection removed.
5. **The walking lesson chosen behind the shot is whole when play begins**: rewrite the block at `tests/test_hud.gd` ~761 that calls `hold_the_walking_line()` / `say_the_walking_line()`. A day-1 run; pause; `EventBus.controls_chosen.emit(true, false)`; stand past `TEACH_SECONDS`, stopwatch checked; unpause. The teaching label shows `Texts.WALKING_LESSON % Texts.RUN_JOYSTICK` (as `_run_phrase(true)` words it) at alpha 1. *Mutation*: the same as test 1.
6. **`tests/test_hud_lines.gd`, `end_the_day()`**, with the suite's own bus: a cross line stood 0.5 s, then `end_the_day()`. Both `GLOW_CROSS_HINT` and `GLOW_HINT` have their show again, and the bus heard `ended(true, 0.5, true)`. A second case: stood 1.5 s, then `end_the_day()`, gives `ended(true, 1.5, false)` and the shows stay counted. Calling `end_the_day()` with no line standing says nothing. *Mutation*: `end_the_day()`'s body empty.

The builder runs each mutation once, sees its test fail, restores, and says so in the PR. Then the gates: `tools/test.sh test_hud test_hud_lines test_main test_pause test_telemetry_observer test_day_loop`; also `rg -c '^[^#]*(\._(physics_)?process\(|\._(unhandled_)?input\(|process_frame\.emit)' tests -g '*.gd' -g '!tests/probes/**'` must print nothing (the writing-tests count); `tools/check.sh`; `tools/lint.sh`; `uv run python tools/check_layers.py`.

## 6. The played runs, before and after

The engine rules: one Godot at a time, after `pgrep -fl Godot`; a detached checkout (`tools/agent-setup.sh --detach origin/main <name>`), removed at the end; never delete or commit `override.cfg`.

1. **The pause pair** (the evidence that the fix works in the game): rerun pair 3 of `.claude/briefs/designs/glow-line-pause/probe-fable/commands.txt` exactly (its `W`, `F` and `Q`), once on `origin/main` and once on the branch:
   `tools/shot.sh <name>.png 16 $F --walk "$Q" --press pause 7.24 --press pause 10.74`.
   *Before*: `glow line gone: cross text after 3.0s` directly after `up`. *After*: `gone` only after the lines of play that follow the continue (`near` …, `walk_wide obsolete after …`). Also rerun pair 2 on the branch (`--press pause 7.6`, shot at 11.5 s): no `gone` line, and the line still under the scrim. Keep both run logs and the pictures.
2. **The played batch, once on the branch** (the count of lines standing at a day's end, which nobody has): `tools/run.sh --seed S --day D --route calm,home` (no `--invincible`, so the stamps run) for S in 8, 63, 103, 4400, 5152 and D in 1, 2. For each glow line, a table row: seed, day, text, `up` stamp, `gone` stamp, shown seconds, `given back`, and whether the `gone` line came from the day's end. Expected: every stamp gap equals its shown seconds, and few or none end at the day's end. A Haiku measuring job: a fixed table, no conclusion.

Outputs go to `.claude/briefs/designs/glow-line-pause/build/`, then with the plans to `docs/evidence/curly-trout-plans-2026-12-08/` (**orchestrating**, "Where the files go").

## 7. The record, the queue, the review

- **Record `docs/decisions/2026-12-08-curly-trout.md`**: the player's words (inbox #2041 and #2040 in dappled-hawk); the two readings and why reading 2; section 2's measures with the files they come from; section 3's table; the change; the rejected options of section 4; the forks of section 8 as proposed, not asked for; that the pause rate is unmeasured; and what each planner conceded and held. Fable conceded the `begin_day()` refund and the day-1 stamp sentence. Opus conceded the hand-called `_process()` tests, the missing chalk mark's message, keeping a covered line counted, and the claim that no dev flag pauses on a schedule.
- **Queue**: delete `docs/todo/2026-12-07-curly-trout/` in the same PR. The signed plan lives as `docs/todo/2026-12-07-curly-trout/plan.md` only while the entry is open; with the entry deleted, it lives in `docs/evidence/curly-trout-plans-2026-12-08/` as `joint-plan.md`, beside the plans, the critiques, the discussion and the probe outputs.
- **Review item**, added to `docs/review/2026-12-06-sunny-tapir.md` beside the glow line's bullets: "**A pause over a line of text.** Pause while a line stands (the glow line at the dog walker on day 1, the walking lesson, a chalk mark's message) and continue: the line is still there with the time it had left. Is that right, or should the time under the pause count? Under the pause screen the line shows through the scrim, behind the buttons." Add "the clocks of the HUD's lines count seconds of play, and a glow line standing when the day ends ends then" to that file's picks open to overturn.
- **The PR body** says *Proposed, not asked for, open to the player's overturn*, cites inbox #2041 and #2040 in dappled-hawk, and has the answers to the architecture questions, as #2065 did. Layers: view only, plus the bus signal it already has; nothing new is fetched (the HUD already reads `get_tree().paused`).
- **Build**: Sonnet. **Review**: a fresh Opus reviewer (neither planner), since the change alters what every HUD line does under a pause. The review checks: the reading against inbox #2041 and #2040; that `HUD._process()` is the one place both clocks get `played`; that the refund is at `day_ended` and not `begin_day()`; that each test fails with its mutation and the HUD suite's paused cases run under `PROCESS_MODE_ALWAYS` with the stopwatch checked; that no doc still names the hold or says a line's clock runs under a pause; and that the before and after run logs of the pause pair read as section 6 says.

## 8. Forks that do not block: the picks, open to the player's overturn

- **F1, what a continued line gets**: the time it had left, not its full time again. Starting over would be a rule for one line and one screen, and a line shown 2.7 s before the pause was read.
- **F2, the pause lesson after unpausing**: it says "press [pause] to pause". If the player pauses during it, it stands its remaining seconds after they come back. Kept, with no branch for one line.
- **F3, the HUD's text under the pause screen**: it shows dimmed behind the buttons. Left as it is, and named in the review item. Hiding it would be a drawing change of its own.
- **F4, a pause line in the run log**: not added. After the fix no line is lost to a pause, and the stamp gap shows the old fault in any log written before it.
- **F5, the opening shot's hold**: deleted here (section 4). It does nothing once no line's clock runs while paused, and keeping it would leave a second mechanism for the one fault.

## For the player

Nothing blocks. The one thing put to them is the review item of section 7.

## Still disagreed

Nothing.

## Signed

- Opus planner, 2026-12-08.
- Fable planner, 2026-12-08 (signed in `discussion/r2-fable.md` for the gate command's replacement, applied by the coordinator).
