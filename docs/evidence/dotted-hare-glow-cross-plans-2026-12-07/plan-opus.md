# dotted-hare, the glow line's cross half can be lost to a day's own thing: the Opus planner's plan

Design only. Answers the queue entry **dotted-hare, the glow line's cross half can be lost to a day's own thing**
(`docs/todo/2026-12-07-dotted-hare/README.md`). The player's words: the player must *learn* that a halo marks a source
of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk); one line of text at a time, ranked, no
alert fatigue (inbox #2040 in dappled-hawk). The rule today (`HudLines._look_for_the_glow()`, `src/ui/hud_lines.gd`):
the glow's line is said once a run, counted under one ledger id `glow_line` (`GLOW_HINT`), at the first standing
*cross*, *between* or *keep away* thought whose thing has a rim drawn (after her words have stood 2.0 s or the thought
is obsolete); the text is `Texts.GLOW_LESSON_CROSS` ("A glow means its noise is reaching her. That's why we cross.")
for a *cross* and `Texts.GLOW_LESSON` (the first sentence alone) otherwise.

## 1. The measurement (done; no game change)

**The probe.** `probe/zz_glow_cross_game.gd.txt` beside this file is `tests/probes/sunny_tapir_sight_two.gd`'s day-1
walks (the route's line, and the crossing walk that crosses at the dog walker's crosswalk when his thought goes up),
with the real `HintWatch`, watchers, `HudLines` and the halo's own rim selection, changed only to **build the day the
way the game does**: the run started on the seed (`RunCity.started_run(seed)`), the closures and events on the
game's day streams (`hash("<seed>:1:closures")` and `hash("<seed>:1:events")`, as `RunCalendar.day_rng()` makes
them), and the events planned round her doorstep, as `DayDirector._plan_the_walk()` hands `EventManager.start_day()`
the start position. It adds one `SUMMARY` line per walk: the glow line's moment, thing and case; the first *cross*
thought; the dog walker's rim. Run on `origin/main` c0ca89765 in a detached checkout, `GLOW_SEEDS=1000:300
tools/test.sh probes/zz_glow_cross_game.gd`. Outputs: `probe/sweep-1000x300-bare.txt` (the `SUMMARY`, `GLOWLINE`,
`SHOWS` and `HELD` lines) and `.full.txt`, `probe/lost-seeds-crowd.full.txt`.

**It reproduces the game's seed 4400**: a man shouting placed by the day's own events, across her first street,
keep-away thought at 1.2 s, rim drawn at 2.5 s, the plain line at 2.5 s (released because the thought went obsolete),
cut at 4.4 s by the dog walker's *cross* thought after 1.9 s (counted, since it stood over 1.0 s); his rim is drawn
at 6.1 s and nothing more is said. This matches the record's still.

**Day 1, 300 game seeds (1000 to 1299), no crowd:**

| Walk | Cross text said | Plain line said | Never said |
|---|---|---|---|
| The route's line (she walks into the dog walker) | 292 (all at the dog walker) | **8**, before the dog walker's thought: 7 at a man shouting (5 *keep away*, 2 *between*), 1 at a leaf blower (*keep away*) | 0 |
| The crossing walk (she crosses as his thought asks) | 4 (dog walker 2, a man shouting 1, a leaf blower 1, each a *cross*) | 269 (mostly the lesson's man shouting at about 18 to 25 s; the same 10 seeds as below at the doorstep) | 27 |

- **The entry's gap is 8 of 300 walks on the route's line (2.7%)**. In those walks the plain line goes up at 1.7 to
  3.7 s and stands 1.3 to 2.7 s before the dog walker's thought (at 4.4, 5.0 or 9.4 s), a thought that asks a move,
  takes the line. The plain line is never said in full, and the cross half is never said. Two more seeds (1176, 1273) narrowly escape:
  the plain line is cut after 0.1 s, so it is refunded (`GLOW_COUNTED_AFTER_SECONDS`, 1.0 s) and the dog walker's
  cross text follows at 6.9 s.
- **The crowd changes nothing**: the ten seeds (the 8 and the two near misses) give the same moments on both walks
  with the crowd stepped.
- **The thing is the man shouting's own row** (`homeless_yeller`) and the leaf blower's, placed by the day's
  planning round her doorstep, not by the lesson (the lesson's man shouting still meets her at about 17 s). Which
  placement pass puts them there is not measured, and the rule does not need it.
- **What the crossing walk shows** (not the entry's question, but it bears on "does it matter"): a player who crosses as
  the dog walker's thought asks almost never hears "That's why we cross." (4 of 300). His thought is obsolete once she
  is on the stripes and down before his rim is drawn, so the line falls to the next *between* or *keep away* thing,
  with the plain text. This is what the signed plan's table predicted for the crossing walk (the record
  sunny-tapir-downy-magpie). That player hears the dog walker's words ("That's loud. Let's cross at the
  crosswalk.", noise as the reason to cross) and then the plain line (a glow is noise).

## 2. Does it matter: yes, a little, and the fix is cheap

On the route's line, the walk of the player who did *not* cross, the cross half is the one line that ties the glow on
the dog walker to the reason to cross, at the moment she is walking into him (inbox #2041 in dappled-hawk). One run
in 37 loses it to a thing near the doorstep, and in the same run the plain line is cut short. That is rare but not
negligible, since the game's seed is fresh per run. The fix below changes nothing in the other 292 walks or in any
crossing walk where no cross case wears a rim while its thought stands. It keeps one line at a time.

**Pick: no further measurement before the build; the rule of section 3.** The measurement is option 1 of the entry,
already done. Closing with the number alone (the entry's other ending) would leave 2.7% of the walks most in need
of the reason without it.

## 3. The rule: the cross half has its own count

1. **Two ledger ids, each once a run**: `glow_line` for the plain text (`GLOW_HINT`, as now) and a new
   `glow_line_cross` (`GLOW_CROSS_HINT`) for the cross text.
2. **A *cross* case** (conditions 1 to 3 of the plan's 5.4 unchanged) says `Texts.GLOW_LESSON_CROSS` when
   `glow_line_cross` has its show left, **whether or not the plain line was said**, and records it under
   `glow_line_cross`.
3. **A *between* or *keep away* case** says `Texts.GLOW_LESSON` only while **both** ids have their show left (the
   cross text already holds the plain sentence), and records it under `glow_line`.
4. **The refund and the give-back are per id**: the standing line remembers the id it recorded
   (`_glow_id`), and `_end_the_glow()` refunds that one when it stood under 1.0 s. A lost attempt gives both back
   through the ledger's photograph, and a saved run keeps both, since `HintLedger` already saves every id it
   counted. `src/run/hint_ledger.gd` does not change.
5. **Unchanged**: one line of text at a time (the glow's line is still one slot of `HudLines`), 3.0 s, taken by a
   newly put up thought that asks a move, never under the run lesson.

**What a player hears then.** At most two glow lines a run, and the second is always the cross text after a plain
one. In the 8 walks: the plain line (cut by the dog walker's thought as now), his words for 2.0 s, then the cross
text at 6.4 or 7.0 s, as in the other 292. On a later day, a run that has heard only the plain line (most crossing
players) hears the cross text at the first *cross* thought whose thing wears a rim while the thought stands, which
means a player who did not cross that time. That is the moment the reason applies.

**Forks, with picks (none for the board):**

- **a. The second line's text.** The cross text as it is, both sentences (pick), *instead of* a new shorter line
  ("That glow is why we cross."): no new string, and the first sentence again costs one second of reading after a
  plain line that was cut short. Both are drafts the player has not read.
- **b. The cross text on a later day**, as point 3 above implies (pick), *instead of* holding the cross id to day 1:
  inbox #2041 asks that the reason be learned, and a later day's *cross* case that wears a rim is a player walking
  into the noise she was told to cross away from. Each is once a run, so the cost is at most one line in a run.
- **c. Make the plain line wait while a cross case can still come that day** (the entry's other rule), rejected: no
  watcher knows what is still ahead on a day that is not the tutorial's, and on day 1 waiting would delay the plain
  line for the 269 crossing walks that never get a cross line.
- **d. Speak to the crossing player** (say the cross text when the rim of a thing whose *cross* thought she just
  obeyed is drawn after the thought is down), not picked: it breaks "the cloud, the rim and the line name one thing"
  and "a thing no standing thought names has no cloud to tie the line to" (the plan's 5.4, both planners'), and
  that player already hears noise given as the reason to cross in the dog walker's words. It is listed so the
  critique can weigh it.

**Board check.** Nothing here drops, narrows or reinterprets the player's words: the rule adds the cross half where it
was lost and keeps one line at a time (inbox #2040 in dappled-hawk). The second line is the orchestrator-side pick,
open to the player's overturn. The one reading a player might dispute is the crossing walk (bullet d), which the
signed plan already made and the record states, so it is not put back to them.

## 4. Files

- `src/ui/hud_lines.gd`: `GLOW_CROSS_HINT := &"glow_line_cross"`; `_glow_id`; `_look_for_the_glow()` checks and
  records the id of its case (point 2, 3); `_end_the_glow()` refunds `_glow_id`; the class doc's "once a run"
  paragraph says the two counts.
- `tests/test_hud_lines.gd`: the tests below; existing checks of `GLOW_HINT` after a *cross* line move to
  `GLOW_CROSS_HINT` (lines near 265, 276, 286, 295, 315 to 330 read the ledger).
- `tests/test_hud.gd`: the check near line 1042 (the ledger spent after the cross text) reads `GLOW_CROSS_HINT`.
- `docs/EVENTS.md`, the thought bubble row's "**The glow's line**" sentence: once a run for each text, the plain
  one only before the cross one.
- The probe, parked as `tests/probes/dotted_hare_glow_cross.gd`: this folder's probe with the seeds as a constant
  (4400, then 1000 to 1299) rather than read from the environment, and two counts added to `HELD`: walks hearing
  the cross text, walks with two glow lines.
- Not touched: `src/run/hint_ledger.gd`, `src/ui/texts.gd` (fork a's pick), the cues skill (it states no count).

## 5. Tests (`tests/test_hud_lines.gd`, over a real `HintLedger`, the fixture the suite already has)

1. A *keep away* thought with a rim, words 2.0 s: the plain text, `glow_line` spent, `glow_line_cross` not.
2. The seed-4400 shape: the plain line stands 1.9 s, a *cross* thought takes the line, its thing's rim is drawn, its
   words stand 2.0 s: the cross text goes up, and both ids are spent.
3. A *cross* line first, then a *keep away* thought with a rim: nothing; `glow_line` unspent.
4. Two *keep away* things: the second says nothing (the existing once-a-run test, kept).
5. The refund per id: a cross line cut under 1.0 s gives back `glow_line_cross` only; the plain id stays spent.
6. The give-back: photograph, both lines said, `give_back()`: both said again on the retry.
7. A saved run: `restore()` with `glow_line` spent and `glow_line_cross` not: a *keep away* says nothing, a *cross*
   says the cross text.
8. Never two texts in one frame through test 2's sequence (`teaching_line()` and `words_line()` never both set).

## 6. Numbers the build's probe reports (`dotted_hare_glow_cross.gd`, bare; crowd on the ten seeds of section 1)

- The route's line: cross text heard on **300 of 300** (today 292); **8** walks with two glow lines; in those the
  second goes up 2.0 s after the dog walker's thought (his words first) and the gap between the two lines is at least
  that; seed 4400: plain at 2.5 s, cut at 4.4 s, cross text at 6.4 s.
- The crossing walk: today's 4 / 269 / 27 split, and the number of walks with a second line (expected near zero on
  day 1).
- Every walk: frames holding two texts 0; the longest unbroken stretch of text, against today's (8.3 to 9.8 s), and
  read by the reviewer if a second line lengthens it.
