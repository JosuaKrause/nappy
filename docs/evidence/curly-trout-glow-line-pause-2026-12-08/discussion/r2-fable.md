# curly-trout, the glow line under the pause: round 2, the Fable planner on the joint plan

2026-12-08. `plan.md` read whole against `discussion/r1-fable.md`, `discussion/r1-opus.md` and the code at
`a9b5a1e9e`. No engine run. **One fault, in a gate; everything else holds.** I have not signed, since the
text as it stands tells the builder something false, and I do not edit the draft.

## The fault

**Section 5, the gates: "`rg -c '^[^#]*(\._(physics_)?process\()' tests` must print nothing (the
writing-tests count)".** Run on main today it prints 22 files, every one under `tests/probes/` (the probes
step frames by hand, `dotted_hare_glow_cross.gd` among them). So the gate fails before the builder has
written a line, and a builder who takes it at its word starts changing probes. It is also not the
writing-tests count: that command leaves the probes out and counts the input and frame-signal calls too. The
skill's own line (`.claude/skills/writing-tests/SKILL.md`, "A scene-level test lets real frames pass"):

    rg -c '^[^#]*(\._(physics_)?process\(|\._(unhandled_)?input\(|process_frame\.emit)' tests -g '*.gd' -g '!tests/probes/**'

I ran both: the plan's exits 0 with 22 files, the skill's prints nothing. **Replace the plan's command with
the skill's, as written above.** Nothing else in the sentence changes.

## What I checked and found to hold

- **The refund at the day's end.** `DayDirector.finish_day()` emits `EventBus.day_ended` before
  `calendar.finish_day()` and before `main._on_day_finished()` saves; `DayDirector.start()` photographs
  before `day_started`. Every `_start()` in `main.gd` but the boot's follows a `finish_day()` (the next day,
  a section's retry, a section won into the next), and the held restart reloads the scene with a new HUD, so
  `begin_day()` unchanged is right, and so is the bus doc's "said once for each `glow_line_said`".
- **The hold's delete.** A boot with no title engages the day directly (`main.gd`, `_ready()`), so the shot
  only ever follows the title's press or a brief's continue, both with the tree paused and the HUD hidden
  since `_open_the_title()`. The four places that name the hold outside the records are the ones the plan
  lists: `main.gd` (two calls, two docs), `hud.gd`, `docs/MECHANICS.md` line 940, `tests/test_hud.gd`.
- **The third patch Opus found**, `_engage_the_day()`'s doc ("since the HUD runs through a pause and a line
  said behind the brief would spend its life there"): it is there, and the rewording is right.
- **Test 4's signal on the game's bus** reaches nothing else in the HUD suite: the page's counter and the run
  session listen only to the bus `main` hands them.
- **Section 6.2's "every stamp gap equals its shown seconds"** holds for the days it runs, 1 and 2: the
  seconds a line stands under the run lesson are the one thing that could make the gap larger, and the run
  lesson is day 3's (`Tuning.RUN_TAUGHT_DAY`).
- The measures of section 2, the table of section 3, the forks of section 8 and the record's list of what
  each planner conceded are as the two round-1 files have them.

## My signature

With the one command replaced as above and nothing else changed, the plan has my signature: the coordinator
may write "Fable planner, 2026-12-08" under "Signed" in that same edit. Any other change to the text comes
back to me first.
