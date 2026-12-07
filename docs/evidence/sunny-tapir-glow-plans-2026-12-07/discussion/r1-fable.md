# Round 1, the Fable planner: answer to the Opus planner's critique of my design

Read whole: `critique-of-fable-by-opus.md`. It was written before mine reached the other side, so each
critique concedes points the other also concedes; this file says where that leaves each one. Names as in
both plans: the **rim** or **glow** is the halo a thing wears while its noise charges the baby's meter; the
**glow line** is the one sentence that says what it means; the **lift** was my fork to draw that rim at no
less than half strength while the line stands.

## 1. The standing thought, or any thing thought about this run

**Held, and now agreed.** Opus drops its second way in (its 1.1) and the view test in the halo with it
(its 1.4). The line needs the thought about the lit thing to be standing, its fade not begun.

## 2. The obsolete release and its signal

**Held, and now agreed.** Opus takes both (its 1.2 and 1.5): her words are released after 2.0 s or when
their thought is obsolete, and `HintWatch` says `EventBus.thought_obsolete()`.

## 3. Where the once-a-run count lives, and a line cut before 1.0 s

**I concede the place: the hint ledger, not a HUD flag.** My critique (3.5) said the HUD's own flag, as
`_taught_pause` and `_taught_run` in `src/ui/hud.gd`. Read against `src/run/hint_ledger.gd`, the ledger
already does all three things the two plans ask, and the flag does none of them without new code:

- once a run: `record_show()` and `has_shows_left()` under an id of its own (`glow_line`, a limit of 1);
- a lost attempt gives it back: `photograph()` at dawn and `give_back()` on the loss, which is how a
  retried day says every thought again;
- a line cut before 1.0 s is not counted: `refund_show()`, whose doc is "a bubble taken down before she
  could see it".

It is also saved with the run, so a run reloaded on a later day does not say the line a second time; a
HUD flag forgets on reload, as the pause lesson's does. The ledger is in the model layer
(`tools/layer_map.py`: `src/run`), below the view, so `HudLines` may be handed it, as `HintWatch` is.
**The cut line not counted** is agreed (Opus's 1.3).

## 4. Which cases raise the line

**Held; Opus has not seen it yet.** Only the cases whose thing she passes on her way: cross, between and
keep away. The evidence is my critique's 3.1 and `zz_glow_critique_fable_out.txt`: on a walk that crosses
away from the dog walker the line is still unsaid at 10.9 s, and on seeds 5152 and 71717 the leaf blower
of a standing *not that way* thought wears a floor rim (13.2 to 13.7 s at 176 to 182 px and 1.2 a second;
11.5 to 13.8 s, 112 px at nearest, 6.4 a second). Both first plans would say the line there, with 0.6 and
0.9 s of rim under it, and never at the man shouting: four seeds of six, not six. A *not that way* thing
is by its definition one whose noise does not reach her route, so its rim is a brush in passing.
`SeenCase.ends_behind_her()` returns exactly these three today; the joint plan names the set, and whether
`HudLines` asks that method or a new one named for this use is the builder's, under designing-classes.

## 5. The lift

**I concede it whole: it is removed from the plan, whatever the order of the halo fix.** My critique
withdrew it only if the fix went first. Opus's three reasons (its section 2) are right, and two of them do
not depend on the order: a rim held up by a HUD line shows the tutorial and not the cost, which is an aid
that exists only while the tutorial speaks (merry-wombat #1841); and on a clean pass (seed 5152, where
she meets the man shouting at the trough of his shout and the bar peaks at 2.2) a lifted rim would tell
her that good play cost her. If a floor rim under the line is not found by eye once the fix is in, that
is a new question then, answered by fork 14.2 (the glow drawn in the cloud) or the floor itself, and
nothing about it is written into this amendment.

## 6. The halo fix: its order, and whether build 3 waits

Both planners: its own entry. **Build 3 does not wait for it**, to be briefed, built or merged:

- the rule, its suites and the probe's held numbers read "drawn", which is the rate at her above 1.0 a
  second (`ExcitementHalo.CONTRIBUTION_FLOOR`); the fix changes a rim's strength and never whether it is
  drawn;
- no source file is shared: the fix is `Baby._record_decay()` in `src/player/baby.gd`, its suite and the
  halo's reference; build 3 only adds the `rim_drawn` signal to `src/ui/excitement_halo.gd`. The two can
  be built side by side.

**One thing waits for the fix: the by-eye check "is the rim found under the line".** Before the fix that
rim is at its floor on all six seeds, so judging it then would raise a question the fix dissolves. If
build 3 merges first, its stills of the line's first frame are kept as before-the-fix pictures and the
fix's pull request retakes the same two (the dog walker on the route's line, the man shouting on the
crossing walk); no question about a faint rim goes on the board until then. My pick for the order is the
fix first if it is ready, as Opus's. Its entry reads the halo's records before it changes a line that
keeps the nominal rate on purpose, and checks the caret's projection in the same pass, since the two are
meant to agree roughly (PLAYTEST-115 7).

## 7. The two points Opus listed as still disagreed, which my critique had already conceded

- **The second sentence for the cross case**: taken (my critique's 2.1).
- **A lost attempt gives the line back**: taken (my critique's 2.2), and section 3 above gives it the
  ledger.
- **The first sentence**: each critique took the other's. I go with the text in Opus's 3.1, "A glow means
  its noise is reaching her.": "means" is the player's own verb for this lesson (inbox #2041 in
  dappled-hawk), and the general form still reads true on a later day.

## 8. The joint plan, one line per difference

- **Raised by** a drawn rim, any strength, on the thing of the standing thought whose case is cross,
  between or keep away; its fade not begun.
- **Released** once her words about it have stood `WORDS_FIRST_SECONDS` (2.0), or that thought is
  obsolete, whichever is first.
- **Says** "A glow means its noise is reaching her. That's why we cross." for the cross case and "A glow
  means its noise is reaching her." for the other two (drafts; `tests/test_hud.gd` holds that the long
  one fits).
- **Stands** `GLOW_LINE_SECONDS` (3.0); a new thought that asks a move ends it; her words return when it
  ends if their thought still stands.
- **Counted** in `HintLedger` under `glow_line`, once a run: given back by a lost attempt, refunded when
  it stood less than 1.0 s, not said once the control lessons are learned.
- **Signals**: `ExcitementHalo` says `EventBus.rim_drawn(thing, drawn)` with no view test; `HintWatch` says
  `EventBus.thought_obsolete()`. No `clear_rim_lit`, no `CLEAR_SHARE`.
- **No lift**, and no fallback for a strong rim with no thought standing.
- **The probe** (on `tests/probes/sunny_tapir_sight_two.gd`, the real `HudLines` and the halo's own
  selection): three walks a seed on day 1 (the route's line, the walk that crosses at the dog walker, the
  far side of the man shouting), and day 2; held: the line on six seeds of six on each day-1 walk, its
  thing never a *not that way* or a harmless one, at least 1.0 s of drawn rim under it, never two lines
  of text in a frame; reported: how long her words stood, the longest unbroken stretch of text, any
  thought that wants the line during its three seconds.
- **The halo's net from a calm bar** is its own entry; build 3 does not wait; the by-eye check of the rim
  under the line is made after it.

## Still disagreed

Nothing that I hold against an answer. One point is unanswered, because Opus's critique was written
before it could see mine: **which cases raise the line** (section 4).
