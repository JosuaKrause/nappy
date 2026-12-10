# Round 2, Opus: the sign step (policeman-warning, gentle-tapir)

I read `plan.md` whole and checked it against origin/main at `ba760f89b` (the main checkout is clean at
that commit). **I agree, with edits 1 and 3 below applied to `plan.md`, and I sign.** Edit 1 is a fault in the rule
as written, found in the code. Edit 3 is the answer to point 4. Edit 2 is a note only: it records
something outside this entry and changes nothing in the plan.

## The four points

**1. Test case 1 walks past him; the standing case 1b asserts amber only up to the stop: agreed.**
- **After the stop, walking:** "0 from the stop on" is asserted only where it is measured. In
  tall-otter's `officer-stops.txt`, none of the nine walks has a caret on any tick, the stop and the
  walk back included; the top net is 7.6.
- **After the stop, standing:** not measured. She stays in his field while the stop's rate is projected,
  so the plan is right to assert nothing there.
- **Case 1's setup needs edit 1:** see below.

**2. The hook called inside `expected_impact_at()`: agreed.**
- `rg -n "expected_impact_at\(" src` shows the definition and one caller, `caret_strength()`
  (`excitement_source.gd:519`). No subclass overrides it.
- The suites and probes that call it directly ask it of rows with no stop, so for them the hook answers
  0 and the answer is unchanged. That covers `test_prediction_reuse.gd:781`'s `maxf(gross - 5.0, 0.0)`
  check, `test_halo.gd`, `test_excitement_source.gd`, `test_event_carets.gd`, the fingerprint and the
  cost probe.
- Every member the hook reads exists at origin/main:
  - on `ExcitementSource`: `_player_velocity`, `_player_sensitivity` (1.0 untold) and `is_outranked()`;
  - in `EventExcitement`: `_where`, with `WhereSheIs.is_held_at_a_door()`;
  - `EventDef.pursuit()` and `EventInstance.has_stopped_her()`.

**3. The tutorial rig through lilac-hare's kept probe edit, never committed, with the fingerprint as
fallback: agreed.**
- `git apply --check docs/evidence/lilac-hare-caret-plans-2026-12-07/built/probe-instrumentation-built.patch.txt`
  passes at `ba760f89b`.
- That edit plays the halo: it steps `Baby.decay_taken_over()`, tells `set_expected_horizon()` and then
  asks the game's own `expected_impact_at()` (its README, "Revisions"). So the rig reads the hook as the
  game does.

**4. The no-mark guard (5b): it may not stay as written; edit 3 replaces it with a named existing check.**
- **The plan's own rule is not met.** Section 5's own rule is that every new check is shown failing with
  a change undone. 5b passes before and after this build. Its "can fail" leans on a different test, the
  hunting van's man raising the mark.
- **The code it holds is already held.** What would make it fail is the skip in `WarningBoard` at
  `warning_board.gd:183`: `if instance.is_gone() or not instance.ends_the_day(): continue`. Remove that
  line and `_test_only_a_lethal_thing_puts_the_mark_over_her_head` in the same suite fails already: its
  dog walker, telegraphing on top of her, would raise the flashing mark.
- **So it is a duplicate:** the same behaviour through the same line. The **writing-tests** skill deletes
  a duplicate test, since it is "a second place to edit and no second chance to catch a bug".
- **Against a mark given to him alone:** the protection is the cues skill's rule and its "Proposed, not
  asked for" bullet, plus review, not a test pinning a rejected design.

## Edit 1: closing is his chase speed at her, not his heading (sections 3, 4b, 5a, 8a)

**The fault.**
- `EventsAhead.let_the_officers_out()` puts him down with `EventSpawner.spawn(def, at)`, which calls
  `create(def, at, path)` with the default facing, `Vector2.RIGHT` (`event_spawner.gd:234`).
- `EventInstance.setup()` sets `_heading = face`.
- Through his raised hand nothing turns him:
  - `EventPursuit._chase()` returns while `is_telegraphing_still()`;
  - its notice turn runs only for a pursuer that waits, and he starts in his warning (phase `T` from the
    first tick in both planners' probes).
- So for that second `caret_velocity()` is +x at his chase speed, wherever she is.

**What the plan's test then does.**
- She is beside him, walking +x (case 1, and the nine walks' side positions): closing =
  ((130,0) − (92,0))·(0,−1) = 0. **No caret through his hand**, so case 1 fails at "1 on his first tick
  with his hand up" when the test sets him up as the game does.
- She is on his −x side: closing is negative.
- Her side of the car decides, at random, whether the hollow caret ever shows.

**Why no planner measured it.** Both planners' probes set him up facing her
(`(Vector2.ZERO - at).normalized()`), so this never showed.

**The fix.**
- He runs straight at her (`EventPursuit._chase()`: `turn_to(toward.normalized())`, "Straight at her").
- So his closing rate is his chase speed less her velocity's component along the line from him to her.
  Once he runs, that equals today's `caret_velocity()` term exactly.
- Through his hand it states what he is about to do. It holds present speeds and computes no course and
  no time.
- **No figure in the plan moves.** Both probes faced him toward her, where the two forms are equal.

**Applied, in four places:**
- **Section 3**, the "When" bullet: `closing` is his chase speed (`EventDef.chase_speed()`) less her
  velocity along the line from him to her. The bullet states why: he runs straight at her, and through
  his raised hand he stands facing the way he was set down.
- **Section 4b**, the code: `var closing := _row.chase_speed() - _player_velocity.dot(to_her.normalized())`.
  The docstring's "why the closing rate" reason gains the facing reason.
- **Section 5a**, case 1: he is set up facing `Vector2.RIGHT`, as `EventSpawner.create()` sets him, so
  the hand ticks test the fix. Its "fails with this undone" adds: closing taken from his
  `caret_velocity()`.
- **Section 8a**, the bullet for `references/halo-and-projection.md`: the same wording as section 3.

## Edit 2: the hunting van's man (not changed, recorded)

The doubled red caret's own question, `will_be_lethal()`, reads the same `caret_velocity()`, and the
hunting van's man carries the same +x facing through his hand. His doubled red caret is held down through
the hand anyway (`is_warning_by_his_raised_hand_alone()`), so nothing there needs this build. Not edited,
and outside this entry.

## Edit 3: section 5b

Replaced by: no new check. `_test_only_a_lethal_thing_puts_the_mark_over_her_head` already holds the
mark's rule for a thing that does not end the day, through the same skip, and the pull request names it.

## Still disagreed

