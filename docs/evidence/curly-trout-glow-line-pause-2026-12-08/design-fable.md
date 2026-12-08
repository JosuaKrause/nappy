# curly-trout, the glow line runs under the pause: the Fable planner's plan

2026-12-08. For the queue entry **curly-trout, the glow line runs under the pause: a paused second counts as
shown** (`docs/todo/2026-12-07-curly-trout/README.md`). Design only. The probe's files are in `probe-fable/`
beside this file (`commands.txt` says what each is). Measured at `a9b5a1e9e`.

**The glow line** is the sentence on the HUD's teaching line that says what a glow means ("A glow means its
noise is reaching her.", and for a thing to cross for also "That's why we cross."). `HudLines`
(`src/ui/hud_lines.gd`) puts it up for three seconds (`GLOW_LINE_SECONDS`), each text once a run, counted in
the run's `HintLedger`; a line shown under one second (`GLOW_COUNTED_AFTER_SECONDS`) gives its show back.

## 1. The pick: a paused second does not count (reading 2)

Read against the player's words:

- **inbox #2041 in dappled-hawk**: the player has to *learn* that a halo is a source of noise and the reason
  to cross, and it is not taught enough. Under reading 1 the one sentence that teaches it is counted as said
  while a screen covers it, and being once a run it is never said again: the covered case is a run that was
  not taught. Reading 2 is the only one that serves these words.
- **inbox #2040 in dappled-hawk** (no shower of text, no alert fatigue): reading 2 adds no line and no repeat.
  The same line finishes its own three seconds.
- No words of the player say a paused second counts. Reading 1 is only what the code does; the record
  sunny-tapir-downy-magpie's "a covered line's clock runs on" is about a line covered by another *line*.
  `main.gd` already states the rule for everything else: "Nothing about the run may advance behind a screen
  the player has not dismissed" (the doc of `_open_the_title()`).

Reading 2 overturns nothing the player said, so it is **built first and open to the player's overturn**;
nothing here goes to the board as a blocking question.

## 2. What was measured

**It happens in the game, and the covered line is not readable.** Seed 63, day 1, the route's line replayed
(`probe-fable/commands.txt`):

| Run | What the run log and the picture show |
|---|---|
| before, pause pressed about 0.2 s after the line goes up, continue 3.5 s later | `glow line: cross text up`, then at once `glow line gone: cross text after 3.0s`, before the next line of play (`near dog_walker … 59px`): about 0.2 s shown, 3.0 s counted, nothing given back, not said again that run |
| before, pause never continued, picture 1 s into the pause | the line stands under the pause screen's scrim (`DIM_OVER_THE_CITY`, 78% black) with the continue and restart buttons and their captions across it; 3.9 s in, her words have its place and the log has `gone … after 3.0s` |
| after (scratch fix, section 4), same presses | `up`, then `near` 59, 30, 15 px, `walk_wide obsolete after 2.83 s`, `near moving_van`, then `gone … after 3.0s`: three seconds of play. Never continued: no `gone` line, and the line still stands under the scrim at 3.9 s |

**How wide the window is.** From the 300 day-1 walks of the sweep on disk (seeds 1 to 150, the line walk and
the crossing walk, bare; `glow-no-moment/probe-fable/count-key-change-seeds-1-150.txt`, the code now on main),
289 lines are said and counted. A pause opened anywhere from the later of *her thought goes up* and *the
thing's rim is drawn* to the line's end spends the line:

- the window is **3.3 s at the median, 4.6 s at the 90th percentile, 4.9 s at most**, 3.7 s a walk on average,
  which is 13% of the 28.5 s (median) from her door to the end of the park's thought;
- its head, where her words' two seconds (`WORDS_FIRST_SECONDS`) run out *under* the pause and the line goes
  up under the pause screen, never shown at all: 0.3 s at the median, 1.9 s at most.

**How often a player pauses there is not recorded anywhere**: the run log writes no pause, the played logs on
this machine are older than the glow line's `cue` lines (#2065), and the log's stamps stand at 0.0 through
day 1, so no played log can be read for it. The window is the measured half. Losing focus opens the pause too
(`ReturnWindow`), at any second.

**The day summary** (the screen between days, which pauses the tree and covers the HUD) covers a line only
when a moment comes within about five seconds of a won day's end; a lost day gives its shows back
(`HintLedger.give_back()`). The 289 lines go up 1.7 to 27.6 s into the walk, on the way to the park, which is
all the probe walks and where no day ends, so **how often the summary covers a line is not measured**: it
needs a first moment on the last steps home. Section 4 handles the case.

## 3. Which clocks share the fault

The HUD is never paused (`main` leaves it on `PROCESS_MODE_ALWAYS`), and `HUD._process()` hands every frame's
delta to its clocks. Everything they describe (the cloud, the rim, the dog) runs on the paused tree.

| Clock | Where | Under a pause today |
|---|---|---|
| the glow line's three seconds and its shown seconds (`_glow_left`, `_glow_stood`) | `HudLines.step()` | runs out, counted (section 2) |
| her words' two seconds before the glow line (`_stood`) | `HudLines.step()` | run out, so the glow line goes up under the pause screen |
| her words' fade (`_fade_left`, 0.4 s) | `HudLines.step()` | words gone while the cloud, frozen, is mid-fade |
| the teaching line (`_teach_left`): the walking lesson, the pause lesson, the chalk mark's message, an escape section's title (7 s each), the run lesson (the chaser's warning plus 5 s) | `HudLines.step()` | runs out: the mark's message is said at the mark and nowhere else, and the run lesson once on its attempt |
| the status line's announcement ("the city went quiet", 7 s, `_announcement_for`) | `HUD._process()` | runs out |
| the pause lesson's standing count (`_stood_for`) | `HUD._teach_the_pause()` | already asks `get_tree().paused` and resets: right, unchanged |
| **her thought bubbles**: the cloud's four seconds, its obsolete second, its fade, the rest, every watcher's own count | `HintWatch._physics_process()` and the `HintFrame` delta it hands the watchers (`src/player/hints/`) | **no fault**: the watch is under the simulation, which pauses with the city; no wall clock is read anywhere in `src/player/hints/`. In the rig the cloud stood frozen under the pause and was obsolete after 2.83 s of play, as unpaused |

Two patches for this same fault exist for one line: the walking lesson is said again when the controls are
chosen (`HUD._on_controls_chosen()`, because it "counted down hidden behind the title"), and held back for
the opening shot (`hold_the_walking_line()`, because it "would run out unseen").

## 4. The fix, in the one shared place

**The HUD's clocks count seconds of play.** `HUD._process()` hands `HudLines.step()` and the announcement's
clock nothing while `get_tree().paused`: one value, worked out once at the top of `_process()`, no branch on
which line stands. `HudLines` stays a `RefCounted` that knows no tree; what changes for it is what "seconds"
means, said in its doc. This covers every row of section 3 at once: the pause screen, the day summary, the
title, the opening shot, the beat a lost day holds and the escape's walk-in all pause the tree.

**A new day ends a standing glow line as any other end does.** `HudLines.begin_day()` calls `_end_the_glow()`
where it now zeroes `_glow_left`: a line the summary covered is still standing when the next day or the retry
begins (today it has usually run out under the summary), so it must give its show back if it was shown under
a second, and say `glow_line_ended`. Without this the fault comes back through the summary: shown 0.3 s,
dropped, counted. A lost day's `give_back()` and this refund cannot double: the ids a line counts were at
zero when it went up, and `refund_show()` stops at zero.

**Rejected.** (a) *Pause the whole HUD* (`main._pauses_with_the_game(_hud)`): the home and task arrows
(`HomeArrow._process()`) and the status line would stop following a screen turned while paused, and no suite
could hold it at the HUD: only a booted `main` sees it, and what it could assert is a property. (b) *A paused
flag or a clock object handed to `HudLines`*: a collaborator for what its one caller decides by which seconds
it hands. (c) *A guard in the glow line's branch only*: the branch keyed on one line.

## 5. Files

- `src/ui/hud.gd`: `_process()` as above, with the reason in its doc (the HUD is the frame and keeps drawing
  under a pause; its clocks are the game's). The doc of `_on_controls_chosen()`: the line is said again for
  its wording, no longer because it counted down. Fork F1: `hold_the_walking_line()`,
  `say_the_walking_line()`, `_walking_line_waits`, `_chosen_joystick` go.
- `src/ui/hud_lines.gd`: `begin_day()`; the class doc and `step()`'s doc say the seconds are seconds of play
  and that no clock here runs while the game is stopped.
- `src/autoload/event_bus.gd`: `glow_line_ended`'s doc loses "but for a line a new day finds standing".
- `src/main.gd` (F1 only): the two calls (`_on_title_start()`, `_on_opening_shot_finished()`) and the three doc
  mentions of the hold (`_the_opening_shot_route()`, `_play_the_opening_shot()`'s take-out list).
- Docs: `docs/EVENTS.md` ("What is shown at once": every line's clock counts seconds of play), `docs/TELEMETRY.md`
  (the `cue` row: a line a new day finds standing writes its `gone` line, with `its show given back` when
  shown under a second). Layer: view; nothing new is fetched (the HUD already reads the tree's `paused`).

## 6. Tests, each with the mutation that fails it

The HUD suite drives real frames, so **its HUD and its `Stopwatch` are given `PROCESS_MODE_ALWAYS`, as `main`
gives the HUD by inheritance**, and each paused stand checks the stopwatch moved: otherwise nothing processes
under the pause and every check below passes with the fix removed.

1. `tests/test_hud.gd`, **no line's clock runs while the tree is paused**: a teaching line said
   (`say_once()`), the tree paused for more than `TEACH_SECONDS` of frames: the label still shows it whole;
   unpaused, it is gone after its seven seconds and not before. *Mutation: `_lines.step(delta)` with every
   frame's delta.*
2. `tests/test_hud.gd`, **a paused glow line is neither spent nor put up**, on the suite's own bus reports
   (`EventBus.thought_put_up`, `rim_drawn`, as its glow line test sends them): (a) the line up 0.5 s, then paused past three seconds: the label still
   shows it, no `glow_line_ended` was said, and unpaused it ends after 2.5 s more with `ended(…, 3.0, false)`;
   (b) the thought up one second with its rim drawn, then paused past two seconds: no glow line on the label,
   `glow_line` still has its show. *Mutation: the same.*
3. `tests/test_hud.gd`, **the announcement waits too**: `EventBus.city_went_quiet`, paused past 7 s, the
   status line still says it. *Mutation: `_announcement_for` counts down by `delta`.*
4. `tests/test_hud_lines.gd`, **a new day ends a standing glow line**: stood 0.5 s then `begin_day()`: both
   ids have their show again and the bus heard `ended(cross, 0.5, true)`; stood 1.5 s then `begin_day()`:
   `ended(cross, 1.5, false)`, the shows stay counted. *Mutation: `begin_day()` zeroes `_glow_left`.*
5. (F1) `tests/test_hud.gd`, the block that holds the hold becomes **the line chosen behind the shot is whole
   when play begins**: tree paused, controls chosen (joystick), frames past `TEACH_SECONDS`, unpaused: the
   label shows day 1's line in the joystick wording at full strength. *Mutation: the one of test 1.*

With the scratch fix (`probe-fable/scratch-fix.patch.txt`) `test_hud.gd`, `test_hud_lines.gd` and
`test_main.gd` pass as they are (577 checks), so no test there leans on a clock running under a pause.

## 7. The probe, and the numbers before and after

No new probe file. The builder reruns pair 3 of `probe-fable/commands.txt` on the branch and keeps both logs:
**before**, `gone … after 3.0s` directly after `up`; **after**, `gone … after 3.0s` only after the lines of
play that follow the continue. And `GLOW_SEEDS=1:150 tools/test.sh probes/dotted_hare_glow_cross.gd` before
and after: the two `HELD` lines are unchanged (the probe steps the real `HudLines` itself and never pauses).

## 8. The record and the review line

- **Record** `docs/decisions/<date>-curly-trout.md`: the two readings against inbox #2041 and #2040, the table
  of section 2, the window figures with the sweep they come from, the table of section 3, the rejected options
  of section 4, the picks of section 9 as proposed and not asked for, and that the pause rate is unmeasured.
- **Review line**, added to `docs/review/2026-12-06-sunny-tapir.md` where the glow line's other items stand:
  "**A pause over a line of text.** Pause while a line stands (the glow line at the dog walker on day 1, the
  walking lesson, a chalk mark's message) and continue: the line is still there with the time it had left. Is
  that right, or should the time under the pause count? Under the pause screen the line shows through the
  scrim, behind the buttons." And "the clocks of the HUD's lines count seconds of play" joins its picks open
  to overturn.

## 9. Forks that do not block, with my pick

- **F1. The opening shot's hold of the walking line.** With the fix it changes nothing the player sees: the tree
  is paused and the HUD hidden from the title's press to the shot's end, so the line said at the choice waits
  whole (read from `_open_the_title()`, `_play_the_opening_shot()` and `_engage_the_day()`; the builder confirms
  it on a resumed day 1, whose brief unpauses the tree within the call that starts the shot). *Pick: delete it in the same pull request* (a method no caller would miss goes, and its stated reason
  is no longer true). Cost: two calls and three doc mentions in `main.gd`, one test block. The other answer,
  keep it and reword its doc, leaves a second mechanism for the one fault.
- **F2. What a continued line gets.** *Pick: the time it had left*, not its three seconds again: starting over
  is a rule for one line and one screen, and a line shown 2.7 s before the pause was read.
- **F3. HUD text under the pause screen** (the picture: the line dimmed behind the buttons). *Pick: leave it*,
  named in the review line; hiding the HUD's lines under the pause is a drawing change of its own.
- **F4. A pause line in the run log**, so a played run could say how often a pause meets a line. *Pick: no*:
  after the fix no line is lost to a pause, so the count would decide nothing here.
- **F5. Where the new day's `gone` line lands in the log** (the last day's end or the new day's start).
  *Pick: where `begin_day()` says it*, and `docs/TELEMETRY.md` states which; no day-end hook is added for it.

## 10. For the player

Nothing blocks. The one thing put to them is the review line of section 8.
