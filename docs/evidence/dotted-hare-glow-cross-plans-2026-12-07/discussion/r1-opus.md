# Round 1, the Opus planner on the joint plan (plan.md)

Read whole: `plan.md` and `critique-of-opus-by-fable.md`. Checked against `origin/main` (`src/ui/hud_lines.gd`,
`tests/test_hud_lines.gd`, `tests/test_hud.gd`, `src/ui/texts.gd`) and my sweeps (`probe/sweep-1x150-bare.full.txt`,
`probe/sweep-1000x300-bare.full.txt`) beside Fable's `probe-fable/reconcile-focus-both.txt`.

**Not signed: point 1 is contested, with the edit below.** Points 2 to 6 are confirmed. If the Fable planner accepts the
edit, I sign with it as written. Everything else in the plan stands as drafted.

## 1. The bookkeeping: contested; the cross text spends both ids

The coordinator asks for the form with less churn for the same play. **The play is the same in every case.** Write
form A for the plan's one id per text, and form B for a cross text that counts `glow_line_cross` and also `glow_line`
if it is unspent:

| Case | A | B |
|---|---|---|
| Cross first | one line; plain blocked (cross spent) | one line; plain blocked (meaning spent) |
| Plain first, then a cross moment | the cross text once | the same |
| A first cross line cut under 1.0 s | cross refunded; both texts owed again | both refunded; the same |
| A follow-up cross line cut under 1.0 s | cross refunded | the cross id alone refunded (the only one it counted); the same |
| Plain cut under 1.0 s, then cross (seed 16) | cross said; a later plain moment silent | the same |
| A save from before the build (`glow_line` 1) | cross once at the next cross moment | the same |
| A lost attempt, a saved run | the ledger photographs and saves every id | the same |

**The churn is not the same, and B has less.** The existing checks at `origin/main` that read `GLOW_HINT` after a cross
line are `tests/test_hud_lines.gd` lines 265 and 319 (`not has_shows_left`: they **fail** under A), lines 315 and 330
(`has_shows_left` after a cross line that was not said, or was refunded: under A they **pass and test nothing**, because
a cross line never spends `GLOW_HINT`), `_silent()` at line 44 (its ledger half tests nothing for a cross case under A),
and `tests/test_hud.gd`'s `_test_the_glow_line_takes_the_line_from_her_words` (its last check fails under A). Under
B **every one of these holds as written and still means what it says**, so `tests/test_hud.gd` is not touched and no
existing case of `tests/test_hud_lines.gd` changes. The new cases of section 5 are the same under both forms. The
price of B is in `hud_lines.gd`: the showing remembers up to two ids (`_glow_ids: Array[StringName]`, or `_glow_id`
and a bool), and `_end_the_glow()` refunds each one, a loop of two lines in place of one call. The vacuous checks
are the deciding cost. A builder who misses lines 315 and 330 leaves a green suite that no longer checks the
cross line's refund or its wait under the run lesson. Under B nothing can be missed that way.

B also keeps `glow_line` meaning one thing in the ledger, "what a glow means has been said", which is true after
either text. Under A, a run that has heard the cross text holds `glow_line` unspent, and only the second id's
check keeps the plain text from being said.

**The edit I propose** (sections listed so the Fable planner can accept or answer each):

- **Section 3, the table**: the cross row's "Counted under" reads `glow_line_cross`, and `glow_line` if it has its
  show left. The between/keep-away row's "goes up when" reads `glow_line` has its show left (the cross text spends it).
- **Section 3, second bullet**: "After a cross text said first, `glow_line` stays unspent ..." becomes: "A cross
  text said first spends `glow_line` too, since it holds the plain sentence."
- **Section 3, the refund bullet**: "of the ids the showing counted"; a line that stood under 1.0 s gives each of
  them back.
- **Section 3, the save bullet**: unchanged (same play).
- **Section 4.1**: `_glow_ids` (the ids the standing line counted, one or two) in place of `_glow_id`;
  `_look_for_the_glow()` records `GLOW_CROSS_HINT` and, if it has its show left, `GLOW_HINT` for a cross moment,
  and `GLOW_HINT` for a plain one; `_end_the_glow()` refunds each id in `_glow_ids`. `GLOW_HINT`'s doc reads: the
  id counted when what a glow means has been said, by either text.
- **Section 4.4**: removed (`tests/test_hud.gd` is not touched).
- **Section 5, "Existing cases that change"**: replaced by "None: every existing check of `GLOW_HINT` holds as
  written, because a cross text spends it." Section 5's new cases stay. In case 2, "`glow_line` ... says nothing" is
  read through what is said next, as it already is.
- **Section 12.1**: reads the form above.

## 2. `src/ui/texts.gd`'s comment: confirmed

At `origin/main` the comment over the two texts says "said on the teaching line once a run", which is untrue
after the build. My plan was wrong to leave the file out.

## 3. The parked probe: confirmed

One probe, the game's seeding with the doorstep as focus, 161 named seeds by default, `GLOW_SEEDS` for a range or
list, `GLOW_CROWD=1`, a `SAID` line per walk, `HELD` counted by the ledger with a refunded line apart, and no
second `HudLines`. Once the build says the follow-up itself, a second instance is not needed. My 301-seed constant is
withdrawn: my 300-seed sweep held the engine for 31 minutes.

## 4. The cost on day 1 and on a later day; closing as the overturn: confirmed

Sections 3 and 8 say it as I would. Closing with the number is what overturning pick 1 returns to, not a fork, since
neither of us picks it.

## 5. The side finding as a new entry; 399 and 45: confirmed

My crossing walk on seed 16 shows it: the plain line goes up at 4.9 s, the dog walker's thought takes the line at
5.0 s, the line ends after 0.1 s and is refunded, and no later thought raises it. The same happens on 1176 and 1273. So the
pooled crossing walk is 6, 399 and 45 (42 with no moment, 3 refunded). My critique's 400 and 44 counted seed 16
among the plain.

## 6. Seeds 1266 and 1279 say two lines on the crossing walk: confirmed

My sweep: on both, the dog walker's thought goes up at 9.4 s, and the probe crosses at once. His rim is drawn from
10.1 s, and the thought goes obsolete at 11.1 s with its fade not begun. That is a cross moment at 11.1 s (released by
the obsolete thought), matching Fable's `MOMENTS` line. My plan's "no crossing walk with two lines" is wrong for these two. On 1279 the
third moment (20.7 s, the lesson's man shouting) stays silent under either form.

## Checked and agreed beyond the six

Section 7's table adds up from both sweeps: on the crossing walk, 2 + 2 cross, 132 + 1 + 8 plain = 141, and 15 + 3
nothing = 18; on the route's line, both texts on 44, 4400 and the 8. Section 2's pooled table and section 11 agree with my
files.
