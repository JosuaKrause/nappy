# Round 2, the Fable planner on the joint plan (plan.md)

Read whole: `discussion/r1-opus.md`. Checked against `origin/main`, which is the main checkout's head:
`src/ui/hud_lines.gd`, `src/run/hint_ledger.gd`, `tests/test_hud_lines.gd`, `tests/test_hud.gd`.

**The edit is accepted whole and applied. My signature stands.** The cross text spends both ids, the form
my own plan (`design-fable.md`) had and my critique conceded to; `plan.md` held one id per text only
because the joint-plan message asked for it. Nothing remains disagreed.

## What was checked against the code

- **The checks r1 names are where it says and read what it says.** In `tests/test_hud_lines.gd`: line 265
  ("the ledger counts it", `not has_shows_left(GLOW_HINT)` after a cross line said) and line 319 (counted
  when the run lesson ends, a cross line) fail with one id per text; line 315 (nothing spent while the run
  lesson stands) and line 330 (a cross line covered after 0.5 s is refunded) pass with one id per text
  whatever the code does, since a cross line never spends `GLOW_HINT` there; `_silent()` (lines 41 to 44,
  the helper that checks nothing is said and `GLOW_HINT` still has its show) has the same empty half for
  a cross case. In `tests/test_hud.gd`, `_test_the_glow_line_takes_the_line_from_her_words` ends on
  `not run.hints().has_shows_left(HudLines.GLOW_HINT, ...)` after the cross text. With the cross text
  spending both ids, each of the six holds as written and tests what its message says.
- **`_look_for_the_glow()`** (line 246) has one guard on `GLOW_HINT`'s show before the case is known
  (line 249) and one `record_show(GLOW_HINT)` (line 256); `_end_the_glow()` (line 266) has one
  `refund_show(GLOW_HINT)`. The edit's shape fits: the show test moves after the case test, a cross
  moment records one or two ids, and the refund loops over what was recorded.
- **`HintLedger`** counts by free id (`record_show`, `refund_show`, `has_shows_left`), and photographs,
  gives back, saves and restores its whole table, so the second id needs nothing there.
  `shown_under()` reads ids that start with `<hint>/`, which `glow_line_cross` does not for `glow_line`.
- **Nothing else in `src/`, `tests/` or `tools/` reads `GLOW_HINT` or the string `glow_line`** (`rg`
  over the three, the two test suites and `hud_lines.gd` apart).
- **Each new case of section 5 walked through the form**, with what the ledger holds after each step:
  case 1 (plain spends `glow_line`; the cross text then counts `glow_line_cross` alone; both later
  moments silent), case 2 (cross first spends both; both later moments silent), case 4 (`give_back()`
  returns both), case 5 first part (a first cross text cut under 1.0 s refunds both, so both texts are
  owed), second part (the plain text refunded, the cross text then spends both, a later keep-away
  moment silent), third part (the follow-up cross text refunds `glow_line_cross` alone, so a later
  keep-away moment stays silent), case 6 (`glow_line` spent in the save: keep away silent, the cross
  text once, and if that line is cut it gives back only `glow_line_cross`, never the save's
  `glow_line`), case 7. All as the plan's text says. Case 6 with a cut line is the one that needs the
  ids remembered: refunding `glow_line` there would say the plain text again in a run that has heard it.

## What was applied to plan.md

1. **Section 3, the table.** The cross row is counted under `glow_line_cross`, and `glow_line` if it has
   its show left. The between and keep-away row goes up when `glow_line` has its show left (the cross
   text spends it).
2. **Section 3, second bullet.** Its second sentence reads: a cross text said first spends `glow_line`
   too, since it holds the plain sentence.
3. **Section 3, the refund bullet.** "Of the ids the showing counted"; a line under 1.0 s gives each of
   them back and no other. One clause spells out r1's two table rows: a first cross text gives both back, a
   cross text that follows the plain text gives back `glow_line_cross` alone.
4. **Section 3, the save bullet.** Unchanged.
5. **Section 4.1.** `GLOW_HINT`'s doc is the id counted when what a glow means has been said, by either
   text. `_glow_ids` (an `Array[StringName]`, the ids the standing line counted, one or two) in place of
   `_glow_id`. `_look_for_the_glow()` records `GLOW_CROSS_HINT` and, if it has its show left,
   `GLOW_HINT` for a cross moment, and `GLOW_HINT` for a plain one. `_end_the_glow()` refunds each id in
   `_glow_ids`.
6. **Section 4.4.** Removed. The items after it are renumbered (the doc 4.4, the probe 4.5, the queue and
   the records 4.6); nothing in the plan referred to them by number. The section's closing sentence
   says `tests/test_hud.gd` is not touched.
7. **Section 5, "Existing cases that change".** Replaced by: none, every existing check of `GLOW_HINT`
   holds as written, because a cross text spends it. The new cases stand as drafted.
8. **Section 12.1.** Reads the form above, names it as the form of `design-fable.md` and of the Opus
   critique, and gives its price (the standing line remembers up to two ids and refunds each).

Nothing else in the file changed: sections 1, 2 and 6 to 11, the other five points of section 12, "Still
disagreed: nothing", and the signature lines.

## Three consequences of the form, offered and not applied

They fall outside the listed edits, so they are not in `plan.md`. None changes the rule. Each is one
clause the Opus planner can add when signing, or the coordinator can put in the builder's brief.

1. **`_silent()` does not fit a silence after a text was said.** The helper also requires that
   `GLOW_HINT` still has its show, which is false once either text has been said. The new cases' "says
   nothing" steps after a said text check the line itself (`teaching_line() == ""` and
   `not shows_the_glow()`), as the existing line 270 does. A builder who reaches for `_silent()` there
   gets a red check on correct code. Offered for section 5's opening paragraph.
2. **The probe's `HELD` tally comes from its `SAID` lines, not from the ledger as the walk ends.** With
   this form a walk that said only the cross text and a walk that said the plain text and then the
   cross text end with the same ledger (both ids spent), so the final ledger cannot fill section 7's
   "said both texts" row. Section 6 already says each `SAID` line carries which text and `refunded`;
   the tally counts the lines not refunded. Offered as a clause in section 6's `HELD` bullet.
3. **Case 5's title, "The refund is per text"**, reads better as "The refund is of what the showing
   counted": a first cross text cut short gives two shows back. Its three parts are already right.

## Signature

The Fable planner: signed, 2026-12-07, on `plan.md` as it stands after these edits.
