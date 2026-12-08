# curly-trout, the glow line under the pause: round 1, the Fable planner on the Opus plan

2026-12-08. Read against the code at `a9b5a1e9e`; no engine run was made for this file. Both plans pick
reading 2 (a paused second does not count), both put the fix in `HUD._process()` as one `played` value
handed to `HudLines.step()` and to the announcement's clock, both reject pausing the whole HUD and handing
`HudLines` the pause state, and both find her thought bubbles free of the fault. What follows is the rest.

## 1. Where my own plan is wrong (Opus's plan is right or better)

1. **My refund in `HudLines.begin_day()` is in the wrong place; Opus's objection holds, and the code is worse
   than it says.** `DayDirector.start()` calls `calendar.begin_day()`, which photographs the run's parts, and
   only then `started.call()`, which is `RunFlow.day_started` and so `HUD.use_the_day()` and
   `HudLines.begin_day()` (`src/run/day_director.gd`, "`started` is called once the dawn is photographed").
   Before that, a won day's `RunCalendar.finish_day()` photographs too, and `main._on_day_finished()` writes
   the day-over save. So a refund at `begin_day()` sets `_shown` to 0 with `_dawn_shown` still at 1: a loss
   on the new day (`HintLedger.give_back()`, `_shown = _dawn_shown`) counts the line again, and a game closed
   on the summary resumes with it counted. My paragraph on "cannot double" looked at the wrong hazard. I
   withdraw that change and my test 4. Section 3 says where the refund can live.
2. **"The log's stamps stand at 0.0 through day 1" is false.** It is `--invincible`, which my rig runs carried:
   `Telemetry.INVINCIBLE_HEADER_NOTE` is "invincible, clock stands still (every line reads 0.0)". Opus's
   stamp gap is right: without that flag a `gone … after 3.0s` stamped under 3.0 s after its `up` is a line
   that ran under a stopped clock, so a played log can show the fault with no new line. My sentence that no
   played log can be read for it goes; what stays true is that no log says how often the pause opens.
3. **The summary case.** I wrote "not measured" and stopped. Opus gives the reason it is rare:
   `DaySpec.keeps_the_home_streets_clear()` ("nothing stands on the street her front door opens onto or
   round the home block: every day's rule, and not the escape's"), and its played batch walks the return leg.
4. **The table.** Opus has the save indicator's row (it runs under the summary on purpose); I did not look.
   Its sample of when lines go up is larger (887 lines on 900 day-1 walks, 86 on day 2).
5. **Length.** Opus's plan is about a third shorter and loses nothing a builder needs. The joint plan should
   be its size. Its fork on the pause lesson (it stands its last seconds after the player comes back; keep,
   no branch for one line) is one I did not name, and I agree with the pick.

## 2. Where the Opus plan is wrong

1. **"No dev flag opens the pause on a schedule" is false.** `--press <action> <seconds>` does, and the README's
   own example is `--press pause 2 --press key:r 3.5`. I ran it: `probe-fable/commands.txt`, pair 3. Before,
   with the pause pressed about 0.2 s after the line goes up and continued 3.5 s later, the log writes
   `glow line: cross text up` and at once `glow line gone: cross text after 3.0s`, before the next line of
   play; with the fix, `gone` comes after `near` 59, 30, 15 px, the obsolete line and `near moving_van`.
   So the pause case is shown in the game, before and after, and need not rest on the tests alone. The
   picture of the line under the scrim with the buttons across it is there too
   (`s63-pause-0.6s-after-up-shot-at-8.6.png`).
2. **The tests call `_process()` by hand, and the suite does not.** `tests/test_hud.gd` never does (it lets
   real frames pass under `Engine.time_scale`, `_stand()` with its `Stopwatch`), and **writing-tests** rules
   it out: "A scene-level test lets real frames pass and calls no frame function by hand", with a count,
   `rg -c '^[^#]*(\._(physics_)?process\(|…)' tests`, that "prints nothing today" (I ran it: nothing). With
   real frames a second thing matters that neither test text says: neither `tests/run_tests.gd` nor
   `test_hud.gd` sets a process mode, so the suite's HUD and `Stopwatch` are pausable and stand still under
   `paused = true`. Every check would pass with the fix removed. They are given `PROCESS_MODE_ALWAYS`, as
   the HUD inherits it from `main`, and each paused stand checks the stopwatch moved.
3. **F2 leaves the summary half of the entry open, and "it measured at about 0" is not a measure.** Section 2
   of the same plan says the return leg is not in the probe. With the pause fixed and `begin_day()` left as
   is, *every* line standing when a won day ends is dropped counted, whatever was shown (today that happens
   only when the player continues inside the line's remaining seconds; otherwise it runs out and writes a
   false `gone … after 3.0s`), and it writes no `gone` line. The entry names the summary beside the pause.
   The reason F2 gives against a refund is right about `begin_day()` (1.1 above) and is met by moving it:
   section 3.
4. **Two sentences in `hud.gd` become false and the plan does not touch them.** `_on_controls_chosen()`'s
   doc: the dawn's walking lesson "counted down hidden behind the title". `hold_the_walking_line()`'s doc:
   "the line said behind it would run out unseen". After the fix neither clock runs behind the title or the
   shot. The hold is section 3's second point.
5. **The window is stated from the constants, and the head is overstated.** "A window of up to 5 s" and "a
   pause opened in the first 2 s … spends it with nothing seen at all": the line can only go up under a pause
   once the thing's rim is drawn (`_look_for_the_glow()` returns without `_rims.has(_thing)`, and no rim
   report arrives while paused). The sweep the plan cites holds no `RIM` lines (its kinds are `SHOWS`, `TEXT`,
   `SAID`, `NOTTHATWAY`), so it cannot say. On the 300 walks that do
   (`glow-no-moment/probe-fable/count-key-change-seeds-1-150.txt`, 289 counted lines): the whole window is
   3.3 s at the median, 4.6 s at the 90th percentile, 4.9 s at most; the head where the line is born under the
   pause is 0.3 s at the median and 1.9 s at most, since the rim is usually drawn about 0.3 s before the line.
6. **The table's teaching-line row leaves out the chalk mark's message** (`_on_resistance_step_completed()`,
   7 s), the line with the most to lose: `hud.gd` says the task "is announced at the mark and nowhere else".
7. **The probe spends twenty engine runs on what holds by construction.** Unpaused, `played` is `delta` and
   `HudLines` is unchanged, so before equals after. What the batch does give is the count nobody has: lines
   standing when a played day ends. One batch answers that.
8. Small: `docs/EVENTS.md`, "What is shown at once", is where the lines' clocks are documented ("A line that
   is covered is not dropped: its clock runs on") and should say the clocks count played seconds.

## 3. The two points the coordinator named

**The summary refund.** Not in `begin_day()` (mine, wrong) and not nothing (Opus's). **The standing glow
line is ended when the day ends**: the HUD hears `EventBus.day_ended` and tells `HudLines`, which calls
`_end_the_glow()` if a line stands. `DayDirector.finish_day()` emits `day_ended` "before the calendar
moves", so the refund is in the ledger before a won day's photograph and before the day-over save; memory,
photograph and save agree, which is Opus's objection answered. On a lost day `give_back()` follows and the
refund changes nothing. Every `up` then has its `gone` line, under its own day, with `its show given back`
when it was shown under a second. `begin_day()` stays as it is. One thing it changes on screen: on a lost
day the line leaves the teaching label on the frame the day ends, so the beat a lost day holds (`LossHold`)
shows her words there, or nothing, and not the glow line. Cost: one handler, one method, two checks
(`test_hud_lines.gd`: stood 0.5 s then the day's end gives both shows back and says `ended(…, 0.5, true)`,
stood 1.5 s stays counted, *mutation: the method does nothing*; `test_hud.gd`: the same through
`EventBus.day_ended`, *mutation: not connected*). It is cheap, and I would build it; if Opus holds to no
change, this is the one fork left, and the played batch's count decides how much it matters.

**The opening shot's hold.** With the fix it does nothing the player can see: the tree is paused and the HUD
hidden from `_open_the_title()` to `_engage_the_day()`, so the line said when the controls are chosen waits
whole (read, not run; the resumed day 1, whose brief unpauses the tree inside the call that starts the shot,
is the path to confirm). My pick was to delete it in the same pull request. Against that: the shot is "an
experiment the player tries before it is kept", its doc lists the hold in what to take out, and the delete
reaches `main.gd` in a change that otherwise stays in the view. **For the joint plan: the two false sentences
of 2.4 are reworded in this pull request, which cannot be left out; the delete is a fork with my pick still
*delete here*** (two calls and three doc mentions in `main.gd`, one test block rewritten to "the line chosen
behind the shot is whole when play begins"), and I sign either answer.

## 4. The joint plan, one line per difference

| Point | Take |
|---|---|
| Reading, the `played` gate, what is rejected | the same in both |
| Length and shape | Opus's |
| The stamp gap as the check on played logs; `--invincible` stands the clock still | Opus's; my day-1 sentence goes |
| The pause case in the game | mine: pair 3 of `probe-fable/commands.txt`, before and after, two runs |
| The window figures | Opus's sample for when lines go up; my 300 walks for the window and its head |
| The clock table | Opus's, with the chalk mark's message added to its teaching-line row |
| Tests | Opus's three cases, by real frames with the HUD and the stopwatch on `PROCESS_MODE_ALWAYS` and the stopwatch checked, never `_process()` by hand |
| The summary | the line ends at `day_ended` (section 3); `begin_day()` unchanged |
| The hold | its two docs reworded for certain; the delete a fork, pick delete |
| The played batch | Opus's, run once on the branch for the summary-covered count, not twice |
| Docs | Opus's (`TELEMETRY.md`'s played seconds, the pause lesson's doc) plus `EVENTS.md` and the two sentences of 2.4 |
| Forks named | Opus's F1 (pause lesson) and F3 (no pause line in the log), my F2 (a continued line has the time it had left) and F3 (HUD text under the pause screen, left, in the review line) |
| Review line | mine, in `docs/review/2026-12-06-sunny-tapir.md`; the reviewer is a fresh Opus, as Opus says; the build is Sonnet |

## Still disagreed

Nothing I know of yet. Open until Opus answers: the line ended at `day_ended`, and the hold's delete.
