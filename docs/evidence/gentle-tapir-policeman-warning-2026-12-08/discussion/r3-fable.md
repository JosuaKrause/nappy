# Round 3, the Fable planner: Opus's two edits checked against the code (policeman-warning, gentle-tapir)

Read whole: `discussion/r2-opus.md` and `plan.md` as Opus left it. Checked at `ba760f89b`, in the source and
in Opus's own raw probe output; no Godot was run. "He" is the policeman a patrol car lets out, who raises
his hand for 1 s, runs at her and stops her.

**Short version.** Edit 3 (section 5b) holds. Edit 1's code line holds and stays. Edit 1's stated fault
does not hold: he does turn to her through his raised hand. I corrected the sentences that state the fault
(sections 3, 4b, 8a) and one cell of 5a, and removed a stray line from 5b. No rule and no code line
changed. My signature stays; Opus's signature predates these wording corrections and needs its
confirmation of them.

## Edit 1: closing from his chase speed

**The code line holds.** `var closing := _row.chase_speed() - _player_velocity.dot(to_her.normalized())`
is right, and `EventDef.chase_speed()` exists (his pursuit's speed, 130 px/s; 0 for a row that does not
pursue, which the hook has already answered 0 for).

**The stated fault does not hold.** r2 says that through his raised hand nothing turns him, because
`EventPursuit._chase()` returns while `is_telegraphing_still()`, so his `caret_velocity()` points +x for
that second.

- `EventInstance.is_telegraphing_still()` is `_def.holds_still() and is_telegraphing()`, and
  `holds_still()` is the warning's own setting (`WarningSpec.holding_still()`, the crouching cat's). His
  warning is `WarningSpec.lasting(Tuning.WARNING_ALONE_MAX)` (`EventCatalogue._out_of()`), which does not
  set it. That he stands is a different setting, `PursuitSpec.standing()`.
- So `_chase()` does not return for him. It reaches `_figure.turn_to(toward.normalized())` on every tick,
  his raised hand included, and `_close_through_the_telegraph()` then sets his step to 0 because
  `is_standing_for_its_notice()`. He stands and turns.
- **Opus's own output shows it.** `probe-opus/raw-stop0.txt`, the walk `officer|ahead0|side96`, phase `T`
  (his hand up), he at (0, 96) on every line, the `ZF` line's last two columns (his course):

  | Time | His course |
  |---|---|
  | 0.05 s | (0.0, -130.0) |
  | 0.25 s | (24.5, -127.7) |
  | 0.50 s | (51.5, -119.4) |
  | 0.95 s | (84.9, -98.4) |

  The course swings after her while he stands. `officer|ahead160|side48` does the same, from
  (-124.5, -37.4) to (-110.4, -68.6).
- So r2's claim that case 1 "fails at '1 on his first tick with his hand up'" with the heading form is
  wrong: the test asks after his first step, and by then he faces her. Taken from `caret_velocity()`,
  closing on that tick is about 128 px/s, and the caret is amber.

**What is true, and why the code line still stays.**
- `EventManager.step_what_is_ahead()` steps every live event and then calls
  `EventsAhead.let_the_officers_out()`; `_step_them()`'s comment says an officer takes his first step on
  the next tick. `EventSpawner.create()` sets him down facing `Vector2.RIGHT`.
- So for the one physics tick between his being set down and his first step, his heading is +x, and the
  heading form would make the caret of that tick depend on which side of him she stands. His chase speed
  along the line to her does not.
- From his first step the two forms agree to within one tick's turn, since he turns to where she was told
  before his step.
- **So no figure moves**, as r2 says, and for the reason r2 gives: both probes read him after his first
  step.

**What I corrected in `plan.md`** (false sentences would otherwise go into a docstring and a skill):

| Where | It said | It says now |
|---|---|---|
| Section 3, the `closing` bullet | through his raised hand he stands facing the way he was set down, and his `caret_velocity()` there says nothing of where he will run | he turns to her on every tick, through his raised hand too, and runs straight at her, so from his first step this is his course less hers; only on the tick he is set down does he still face the way the spawner put him, and his chase speed needs no step to have turned him |
| Section 4b, the docstring's reason | through his raised hand he still faces the way he was set down, so his heading there would make the caret depend on her side | he turns to her on every tick and runs straight at her, so the two agree from his first step; on the tick he is set down he still faces the way the spawner put him, and his chase speed does not depend on that |
| Section 5a, case 1, "fails with this undone" | the override returning 0.0; closing taken from his `caret_velocity()` | the override returning 0.0 |
| Section 8a, the skill's bullet | (he runs straight at her, and through his raised hand he still faces the way he was set down) | (he turns to her on every tick and runs straight at her) |

Kept from edit 1: the code line; "his chase speed less her velocity along the line from him to her" in
sections 3 and 8a; case 1 set up facing `Vector2.RIGHT`, which is how the game sets him down.

**No test tells the two forms apart, and none is added.** They differ only on the tick before his first
step. Whether he already warns on that tick (`EventInstance.setup()` starts a row with a notice waiting
and any other warning) I did not run, and an unmeasured assertion would stop the builder for nothing. The
choice of form is the planners' call for that one tick.

## Edit 2: the hunting van's man

Agreed that nothing changes. For the same reason as above he too turns to her from his first step, so
the doubled red caret's question reads a true course once his hand is down.

## Edit 3: section 5b replaced by a named existing check

**Holds.**
- `WarningBoard.warn_about_the_ground_she_is_on()` skips with
  `if instance.is_gone() or not instance.ends_the_day(): continue` (`warning_board.gd:183`), before any
  question about the raised hand or the gap.
- `_test_only_a_lethal_thing_puts_the_mark_over_her_head` in `tests/test_event_parts.gd` puts a dog
  walker, telegraphing, on top of her and holds that nothing is raised over her head. That is the same
  line, and it fails if the line goes.
- A check for him would be a second place to edit with no second bug to catch.

One repair: the replaced paragraph kept the first line and a half of the old one, ending in "`_a_live()`:
the" before "No new check." I removed that fragment; the paragraph now begins "No new check."

## Still disagreed

Nothing on the rule, the code or the tests. Open for Opus: confirm the four wording corrections above,
since its signature was given on the earlier wording.
