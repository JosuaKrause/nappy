# curly-trout — A paused second is not a second shown: the HUD's line clocks stop with the game · 2026-12-08

## The player's words

- The player must learn that a halo marks a source of noise and that noise is the reason to cross, which is not taught sufficiently (inbox #2041 in dappled-hawk). The glow line, the HUD teaching line's sentence on what a glow means ("A glow means its noise is reaching her.", and for a thing to cross for also "That's why we cross."), is the build for it, said once a run.
- The player is not showered with information (inbox #2040 in dappled-hawk).
- No words of the player say whether a paused second counts as shown.

## The question and the two readings

The HUD is never paused: `main` adds it under `Main`, which processes always, so `HUD._process()` stepped `HudLines` while the tree was paused. Reading 1: a paused second counts, as the clocks ran, so a line the pause or the day summary covers is spent. Reading 2: a paused second does not count, so a covered line keeps the seconds it had left.

## The pick, open to the player's overturn: reading 2

Proposed, not asked for. While the tree is paused no HUD line's clock runs. Reading 1 counts as said, while a screen covers it, the one sentence that teaches what a halo means, and being once a run it is then never said again; it could even go up under the pause, since `HudLines.step()` kept counting her words' two seconds and looking for the glow's moment. Reading 2 adds no line and no show (inbox #2040 in dappled-hawk): a covered line finishes only the seconds it had left. `main` already states the rule for the rest of the run: nothing about the run may advance behind a screen the player has not dismissed (the doc of `_open_the_title()`). It is not a board question, because it narrows nothing the player asked for.

## What was measured

- **It happened in the game.** Seed 63, day 1, `--press pause 7.24 --press pause 10.74` (the joint plan's section 6, pair 3). Before: `glow line: cross text up`, then at once `glow line gone: cross text after 3.0s`, before the next line of play; about 0.2 s shown, 3.0 s counted, nothing given back, and never said again that run. After: `up`, then the lines of play (`near dog_walker` 59, 30, 13 px, `walk_wide obsolete after 2.87 s`, `near moving_van`), and only then `gone … after 3.0s`. Under the pause the line stands behind the pause screen's scrim with the buttons across it.
- **The window.** 300 day-1 walks, seeds 1 to 150, the line walk and the crossing walk, 289 counted lines (`docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/probe-fable/count-key-change-seeds-1-150.txt`): a pause opened from the later of her thought going up and the thing's rim being drawn to the line's end spends the line. That window is 3.3 s at the median, 4.6 s at the 90th percentile and 4.9 s at most: 13% of the 28.5 s (median) from her door to the park's thought; its head, where the line is born under the pause and never shown, 0.3 s at the median and 1.9 s at most.
- **When lines go up** (`docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/probe/after-day1.txt`, `after-day2.txt`): 887 day-1 lines go up 1.7 to 27.6 s into the walk to the park (median 6.9 s), 86 day-2 lines 2.3 to 25.3 s (median 11.4 s).
- **How often a player pauses is recorded nowhere.** The run log writes no pause, and the played logs on the machine predate the glow line's `cue` lines. The focus-loss pause (`ReturnWindow`, `main._pause_on_focus_lost()`) opens at any second, with no choice by the player. No pause line is added to the log: after the fix no line is lost to a pause, and the gap between the stamps of `up` and `gone` shows the old fault in any log written before it (the day clock stops under a pause; `--invincible` stands it still, so only a run without it shows the gap).
- **The day summary** covers a line only when one goes up in the last seconds of a won day: rare, since the day ends at home after the park and the return leg and the home block holds no event.

## Which clocks shared the fault

| Clock | Where | Under a pause before |
|---|---|---|
| The glow line's 3 s and its shown seconds | `HudLines.step()` | ran out, counted |
| Her words' 2 s before the glow line | `HudLines.step()` | ran out, so the line went up under the pause screen |
| Her words' fade (0.4 s) | `HudLines.step()` | her words went while the frozen cloud was mid-fade |
| The teaching line: the walking lesson, the pause lesson, the chalk mark's message, an escape section's title, the run lesson | `HudLines.step()` | ran out |
| The status line's announcement (7 s) | `HUD._process()` | ran out |
| The pause lesson's standing count | `HUD._teach_the_pause()` | already reset while paused |
| Her thought bubbles (the cloud's 4 s and the rest) | `HintWatch._physics_process()` | no fault: it stands under the world's simulation, which pauses with the city |
| The save indicator | its own `_process` | runs, deliberately: the save it reports is made while the summary stands |

One fix in one shared place covers every faulty row: `HUD._process()` is the one place that hands the HUD's line clocks their seconds, and it hands them none while `get_tree().paused`. No branch keys on which line stands.

## What was built

- `HUD._process()` works out `played`, 0 under a pause and the frame's delta otherwise, and hands it to `HudLines.step()` and to the announcement's decay; `_teach_the_pause()` still takes the frame's delta.
- A day's end ends a standing glow line: `HUD` connects `EventBus.day_ended` and calls the new `HudLines.end_the_day()`, which ends it as any end does (its shows given back if it was shown under a second, said on the bus). The refund is at `day_ended` and not in `begin_day()`: `DayDirector.start()` photographs the dawn (`HintLedger._dawn_shown`) before `day_started` reaches the HUD, and the day-over save is written before then too, so a refund in `begin_day()` could be undone by a loss on the next day (`HintLedger.give_back()` copies the dawn) or by a game closed on the summary. `DayDirector.finish_day()` emits `day_ended` before the calendar moves and before the save, so the ledger in memory, the next dawn's photograph and the save agree. On a lost day `give_back()` copies a dawn at which the line's ids were zero and `refund_show()` stops at zero, so nothing doubles.
- The opening shot's hold is deleted (`HUD.hold_the_walking_line()`, `say_the_walking_line()`, their two fields, and `main`'s two calls): once no line's clock runs while the tree is paused, the walking line said at the title's choice waits whole behind the title and the shot (the tree is paused from the title's press to `_engage_the_day()`, and a resumed day 1's brief unpauses and `_play_the_opening_shot()` pauses again in the same call).
- The docs: `docs/TELEMETRY.md`'s `cue` row, `docs/EVENTS.md`'s "What is shown at once", `docs/MECHANICS.md`'s opening-shot bullet, the doc comments of `HudLines`, `HUD`, `main` and `EventBus.glow_line_ended`.

## Rejected

(a) Reading 1. (b) Making the whole HUD pausable (`main._pauses_with_the_game(_hud)`): the home and task arrows and the status line's group lookup would stop for a fault that lives only in the clocks, and no suite could hold it at the HUD. (c) Handing `HudLines` a pause flag or a clock object: a second place to ask what pauses. (d) A guard in the glow line's branch only: a branch keyed on one line. (e) The refund in `begin_day()` (above). (f) Keeping a line the summary covers counted: it leaves the summary half of the entry open.

## Forks that do not block, proposed and open to the player's overturn

- **F1, what a continued line gets**: the time it had left, not its full time again. Starting over would be a rule for one line and one screen, and a line shown 2.7 s before the pause was read.
- **F2, the pause lesson after unpausing**: it says "press [pause] to pause"; if the player pauses during it, it stands its remaining seconds after they come back. No branch for one line.
- **F3, the HUD's text under the pause screen**: it shows dimmed behind the buttons. Left as it is, and named in the review item; hiding it would be a drawing change of its own.
- **F4, a pause line in the run log**: not added (above).
- **F5, the opening shot's hold**: deleted. It does nothing once no line's clock runs while paused, and keeping it would leave a second mechanism for the one fault.

## What each planner conceded and held

The Fable and Opus planners signed the joint plan (`docs/evidence/curly-trout-glow-line-pause-2026-12-08/joint-plan.md`). Fable conceded the `begin_day()` refund and the day-1 stamp sentence. Opus conceded the hand-called `_process()` tests, the missing chalk mark's message, keeping a covered line counted, and the claim that no dev flag pauses on a schedule (`--press pause` does). Nothing was left disagreed.

## Verified

Six tests (`tests/test_hud.gd`: no line clock runs while the tree is paused, a paused glow line is neither spent nor put up, the announcement waits out a pause, the day's end ends a standing glow line, the walking lesson chosen behind the shot is whole when play begins; `tests/test_hud_lines.gd`: `end_the_day()`), each failing with its mutation: `_lines.step(delta)` for `played` (the paused-line cases fail), the announcement counted by `delta`, the HUD's `day_ended` connection removed, `end_the_day()` emptied. The paused cases set the suite's HUD and stopwatch to `PROCESS_MODE_ALWAYS`, as the HUD inherits it from `main`, and check the stopwatch moved past the seconds each stand stands for. The played pair (seed 63, day 1, pause at 7.24 s and continue at 10.74 s) on `main` and on the branch, and the pause with no continue on the branch (no `gone` line, the line under the scrim), are kept in `docs/evidence/curly-trout-glow-line-pause-2026-12-08/`, with the played batch of five seeds on days 1 and 2: ten runs said ten glow lines (eight shown the full 3.0 s, one 2.0 s and one 1.1 s, each ended sooner), the gap between each `up` and `gone` stamp equals its shown seconds, and none ended at a day's end, so the day's end refund is held by the suites alone. Seeds 8, 63 and 103 were first run without `--no-focus-pause` and stalled at the start when the window lost focus; those runs are not kept.
