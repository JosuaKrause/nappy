# dotted-hare, the glow line's cross half: the joint plan

2026-12-07. The plan of the two planners (Fable and Opus) for the queue entry **dotted-hare, the glow
line's cross half can be lost to a day's own thing** (`docs/todo/2026-12-07-dotted-hare/README.md`).
A builder works from this file and the review reads the build against it. The working files are
beside it: `design-fable.md`, `plan-opus.md`, the two critiques, `probe/` and `probe-fable/`.

**The glow line** is the sentence on the HUD's teaching line that says what a glow means (the rim
drawn round a noise source while its noise is charged to her). It has two texts in `src/ui/texts.gd`:
`GLOW_LESSON`, "A glow means its noise is reaching her." (the plain text), and `GLOW_LESSON_CROSS`,
the same sentence and "That's why we cross." (the cross text, whose second sentence is the cross
half). `HudLines` (`src/ui/hud_lines.gd`) says it once a run, counted in the run's hint ledger
(`HintLedger`) under `glow_line`.

**A moment**, in this plan, is what `HudLines._look_for_the_glow()` waits for (section 5.4 of
`docs/evidence/sunny-tapir-glow-plans-2026-12-07/plan-final.md`): a thought about a thing to cross
for, to wait out between its beats or to keep away from stands and its fade has not begun; that thing
has a rim drawn; and her words have stood 2.0 s or the thought is obsolete. A **cross moment** is one
whose thought is the cross case ("That's loud. Let's cross at the crosswalk.").

## 1. The player's words

- The player must learn that a halo marks a source of noise and that noise is the reason to cross
  (inbox #2041 in dappled-hawk). The cross half is the build that ties the glow to that reason.
- The words stay, the player is not showered with information, and what matters most is shown
  (inbox #2040 in dappled-hawk). **Read as:** one line of text at a time, which this plan keeps.

## 2. What was measured

Two probes, each `tests/probes/sunny_tapir_sight_two.gd` rebuilt on the game's own seeding (the city
of the run seed; the day's streams as `RunCalendar.day_rng()` draws them, `hash("<run seed>:1:closures")`
and `hash("<run seed>:1:events")`), walking day 1 two ways with the real `HintWatch`, `HudLines` and
the halo's own rim selection. Both reproduce game seed 4400 as the record sunny-tapir-downy-magpie
describes it. Run on each other's seeds they give the same line on every walk compared (300 walks one
way, 98 the other), and stepping the crowd changes nothing, so the two samples pool.

**Day 1, 450 game seeds (1 to 150 and 1000 to 1299), counted by the ledger:**

| Walk | The cross text | The plain text | Nothing counted |
|---|---|---|---|
| The route's line (she walks at the dog walker) | 441 | 9 (2.0 %) | 0 |
| The crossing walk (she crosses at the crosswalk when the dog walker's thought goes up) | 6 (1.3 %) | 399 (89 %) | 45 (10 %): 42 with no moment, 3 whose line stood 0.1 s and was refunded |

- **The entry's gap is 9 of 450 on the route's line** (seeds 44, 1023, 1120, 1173, 1242, 1264, 1266,
  1279, 1280; game seed 4400 is a tenth, outside the sample). A second man shouting near her doorstep
  (the row `homeless_yeller`; on seed 1279 a leaf blower, `leaf_blower`), placed by the day's own
  planning and not by the lesson, has its keep-away or between moment at 1.7 to 3.7 s, and the plain
  text spends the run's one line. On three more seeds (16, 1176, 1273) that plain line stands 0.1 s
  before the dog walker's thought takes the line; it is refunded and the cross text follows at 6.9 s.
- **On all ten the dog walker's cross moment still comes** (6.3 or 6.9 s on eight, 11.0 s on 1266 and
  1279, where his thought goes up at 9.4 s), and today nothing is said at it.
- **Who hears the cross half is decided by how she walks.** A player who crosses as the dog walker's
  thought says almost never has a cross moment (his rim is first drawn after his thought is down), so
  her run's one line is the plain text on 399 walks of 450, mostly at about 22 s about the lesson's
  man shouting. That run can never say "That's why we cross." again, on any day.
- **The reason to cross is read at sight on every walk**: the dog walker's own words go up on every
  seed of both walks.

## 3. The rule

**Each text is said once a run, and the plain text only before the cross text.**

| The moment's case | The line goes up when | Text | Counted under |
|---|---|---|---|
| cross | `glow_line_cross` has its show left | `Texts.GLOW_LESSON_CROSS`, both sentences | `glow_line_cross`, and `glow_line` if it has its show left |
| between, keep away | `glow_line` has its show left (the cross text spends it) | `Texts.GLOW_LESSON` | `glow_line` |

- **A run hears one line when a cross moment comes first, and at most two when a plain one does**: the
  plain text, then the cross text at the run's first cross moment, the same day or any later day.
- **A cross moment after the cross text, and any plain moment after either text, says nothing.** A
  cross text said first spends `glow_line` too, since it holds the plain sentence.
- **Only at a moment.** The cross text is said only while a cross thought stands (its obsolete second
  included) and its thing wears a rim; never once the thought is down, so never as a comment after she
  has crossed.
- **The refund is of the ids the showing counted**: a line that stood under 1.0 s
  (`GLOW_COUNTED_AFTER_SECONDS`) gives each of them back and no other: a first cross text gives both
  back, a cross text that follows the plain text gives back `glow_line_cross` alone. A lost attempt
  gives both back and a saved run keeps both, through `HintLedger` as it is (its counts are by free id,
  photographed and saved whole).
- **A run saved before the build** holds `glow_line` spent and no `glow_line_cross`: it says no plain
  text again and says the cross text once at its next cross moment, also if its line was already the
  cross text. Accepted; no migration.
- **Unchanged:** which cases raise the line, her words first (2.0 s, or an obsolete thought), 3.0 s, a
  newly put up thought that asks a move takes the line, never under the run lesson, none where the
  lessons are learned (an authored mid-game scene), one line of text at a time.

**What it costs** (inbox #2040 in dappled-hawk):

- **On day 1**: one more 3 s line where a plain line came first and a cross moment follows: about 2 %
  of walks at the dog walker (9 of 450), and 2 of 450 crossing walks (seeds 1266 and 1279, where his
  thought comes late). Never beside another text.
- **On a later day**: this is where the rule mostly acts. The 89 % of crossing runs whose line was the
  plain text are owed the cross text once, at the first thing she was told to cross for whose noise
  reaches her while its thought stands. At most one more 3 s line in a run. How often it comes is not
  measured: the probe walks day 1.

## 4. Files

1. **`src/ui/hud_lines.gd`**
   - A constant `GLOW_CROSS_HINT := &"glow_line_cross"` beside `GLOW_HINT`, documented as the id the
     cross text is counted under; `GLOW_HINT`'s doc says it is the id counted when what a glow means has
     been said, by either text; `GLOW_SHOWS_A_RUN` (1) is the limit of each.
   - A member `_glow_ids` (an `Array[StringName]`) beside `_glow_hint`, `_glow_about` and
     `_glow_thing`: the ids the standing line counted, one or two.
   - `_look_for_the_glow()`: the guard on `GLOW_HINT`'s show goes; after the case test
     (`SeenCase.ends_behind_her()`) the table of section 3 decides whether the moment has a show left;
     the words-first test stays after it; a cross moment records `GLOW_CROSS_HINT` and, if it has its
     show left, `GLOW_HINT`, and a plain moment records `GLOW_HINT`; the ids recorded are kept in
     `_glow_ids`.
   - `_end_the_glow()` refunds each id in `_glow_ids`, on the condition it has today.
   - The class doc's paragraph on the glow's line and its count states section 3's rule, in the
     present tense.
   - Nothing else in the class changes, and `src/ui/hud.gd` and `src/run/hint_ledger.gd` are not touched.
2. **`src/ui/texts.gd`**: the comment over `GLOW_LESSON` and `GLOW_LESSON_CROSS` says "said on the
   teaching line once a run"; it says instead that each text is said once a run, the plain one only
   before the cross one. The two strings do not change.
3. **`tests/test_hud_lines.gd`**, section 5.
4. **`docs/EVENTS.md`**, the thought bubble row, the sentence beginning "**The glow's line**": it
   says the line "is said once a run, counted in the hint ledger under its own id"; it states the two
   counts and their order instead. Then `rg -n "glow's line|glow line" docs/*.md .claude/skills` for
   any other sentence that says once a run (the cues skill states no count and is not touched).
5. **`tests/probes/dotted_hare_glow_cross.gd`**, section 6.
6. **The queue and the records**: the entry's folder `docs/todo/2026-12-07-dotted-hare/` is removed;
   a decision record holds section 2's table, the rule, sections 8 and 9; this folder's plans,
   critiques and probe outputs are copied under `docs/evidence/` (the compact outputs, not the
   `.full.txt` files), with the probe's run after the build.

The pull request adds no class and no dependency (a second count in `HudLines`), and
`tests/test_hud.gd` is not touched.

## 5. Tests

All in `tests/test_hud_lines.gd`, over a real `HintLedger` as the suite's header says, with its
helpers (`_lines()`, `_put_up()`, `_stand()`). Each case ends on what is said next, not only on what
the ledger holds. A "says nothing" after a text was said is checked on the line itself (`teaching_line() == ""`
and `not shows_the_glow()`, as the existing once-a-run case does), never with `_silent()`, which also requires
`glow_line` still unspent and so is red on correct code once either text has been said.

**New cases:**

1. **The seed-4400 shape.** A keep-away thought, its rim, obsolete: the plain text. 1.9 s on, a cross
   thought about another thing goes up: the line ends, taken by a thought that asks a move. That
   thing's rim is drawn and its words stand 2.0 s: the cross text goes up and her words are empty
   under it. After it ends, a further cross thing and a further keep-away thing each say nothing. At
   every step of the sequence `teaching_line()` and `words_line()` are never both set.
2. **A cross moment first.** The cross text; then a keep-away moment says nothing, and a second cross
   moment says nothing.
3. **The plain text once.** A keep-away moment says the plain text; a second keep-away thing says
   nothing (the existing once-a-run behaviour, for the plain text).
4. **A lost attempt gives both back.** `photograph()`, the plain text then the cross text said,
   `give_back()`: a new `HudLines` over the ledger says the plain text at a keep-away moment and the
   cross text at a cross moment again.
5. **The refund is of what the showing counted.**
   - A first cross text cut under 1.0 s (a turn-back thought takes the line): nothing is counted; a
     later keep-away moment says the plain text and a later cross moment the cross text.
   - A plain text cut under 1.0 s by a cross thought (the seed-16 shape): the cross text follows at
     that thought's moment, and a later keep-away moment says nothing.
   - The plain text said in full, then the follow-up cross text cut under 1.0 s: a later cross moment
     says the cross text again; a later keep-away moment says nothing.
6. **A save from before the build.** A ledger restored (`HintLedger.restore()`) from data holding one
   show of `glow_line` and none of `glow_line_cross`: a keep-away moment says nothing; a cross moment
   says the cross text, once.
7. **A saved run.** Both texts said, `to_data()` and `restore()` into a new ledger: neither is said
   again.

**Existing cases that change:** none. Every existing check of `GLOW_HINT` holds as written, because a
cross text spends it.

Run: `tools/check.sh`, `tools/test.sh test_hud_lines.gd test_hud.gd`, `tools/lint.sh`.

## 6. The parked probe

`tests/probes/dotted_hare_glow_cross.gd`, typed and commented as the rules ask, made from
`tests/probes/sunny_tapir_sight_two.gd` with the changes both scratch probes share
(`probe/zz_glow_cross_game.gd.txt`, `probe-fable/dotted_hare_glow_first.gd.txt`):

- **The game's seeding**: `RunCity.started_run(<seed>)`; the closures and the events on
  `hash("<seed>:<day>:<stream>")`, the events' stream `DaySpec.for_day(day).events_stream()`; and her
  doorstep handed to `EventManager.start_day()` as its focus, as `DayDirector._plan_the_walk()` does.
- **Day 1, two walks a seed**: the route's line, and the crossing walk.
- **The seeds**: by default a named list, run seeds 1 to 150, then 4400, then the ten lost and
  near-miss seeds of the second sample (1023, 1120, 1173, 1176, 1242, 1264, 1266, 1273, 1279, 1280):
  161 seeds, about a quarter of an hour bare. The environment variable `GLOW_SEEDS` gives another
  list ("a,b,c") or range ("a:b", both ends in), and `GLOW_CROWD=1` steps the crowd.
- **What it prints per walk**: `SAID`, every line the real `HudLines` put up, in order: its second,
  the thing's case and row, which text, how long it stood, and `refunded` when the ledger has that
  text's show again as it ends. `SHOWS`, `RIM` and `TEXT` stay as the base probe has them; the
  per-tick lines print only with `GLOW_VERBOSE=1`.
- **What it prints per kind of walk** (`HELD`), counted from the ledger's view, a refunded line apart, and
  tallied from the walk's `SAID` lines not refunded, never from the ledger as the walk ends (a walk that said
  the cross text alone and one that said both texts end with the same ledger):
  walks that said the cross text, walks that said the plain text, walks that said both, walks with
  nothing counted, walks with a refunded line, frames holding two texts.

One Godot at a time: the run is made in the builder's worktree after `pgrep -fl Godot` shows no other
game run.

## 7. What the build measures

The probe on its default seeds, bare. Expected, from the scratch probes (the seconds are theirs, read
with a second `HudLines` whose ledger was reset after each line):

| | The route's line, 161 walks | The crossing walk, 161 walks |
|---|---|---|
| Said the cross text | 161 | 4 (27, 119, 1266, 1279) |
| Said both texts, the plain one first | 10 | 2 (1266, 1279) |
| Said the plain text | 10 (the same ten) | 141 |
| Nothing counted | 0 | 18: 15 with no moment, 3 with a refunded 0.1 s line (16, 1176, 1273) |
| A refunded plain line, then the cross text | 3 (16, 1176, 1273: 4.9 s, then 6.9 s) | 0 |
| Frames holding two texts | 0 | 0 |

The ten on the route's line, plain then cross: 44 (1.7, 6.3 s), 4400 (2.5, 6.3), 1023 (2.6, 6.3), 1120
(1.7, 6.3), 1173 (1.7, 6.3), 1242 (3.3, 6.9), 1264 (3.7, 6.9), 1266 (2.6, 11.0), 1279 (2.6 at a leaf
blower, 11.0), 1280 (3.3, 6.9). On the crossing walk 1266 and 1279 say the cross text at 11.1 s. No
walk says the plain text after the cross text, and none says three lines (on seed 1279 a third moment,
at the lesson's man shouting, stays silent).

The builder reports the table as measured and names any cell that differs; a difference is a finding
for the review, not a number to tune toward. The probe's output goes under `docs/evidence/` with the
plans. The later day's rate is not measured.

## 8. Picks, each open to the player's overturn

1. **The second count.** Overturning it returns to today's rule, one line a run, and closes the entry
   with section 2's number alone (9 of 450 at the dog walker; 89 % of crossing runs never able to hear
   the cross half). It is the pick because that ending leaves the half built for inbox #2041 in
   dappled-hawk out of most runs of a player who does what she is told.
2. **The follow-up is the whole cross text**, instead of a third, shorter string: no new draft, and
   days apart the first sentence is a reminder. Both texts stay drafts.
3. **Any later day**, instead of day 1 only: a later cross moment is a player walking into the noise
   she was told to cross away from, which is when the reason applies.
4. **No migration of a save from before the build** (section 3).

## 9. Rejected

- **Holding the plain text back while a cross case can still come that day**: nothing knows what is
  still ahead (the dog walker is sent at her, not planned), and it would delay the line for the
  crossing runs that get no cross moment.
- **Saying the cross text after the thought is down**, to the player who crossed: the cloud, the rim
  and the line name one thing (the plan's 5.4), and on 127 of 150 crossing walks a thought that asks a
  move ("The sidewalk is blocked. Let's cross the street.") holds the line in those seconds.
- **The plain text only, in every case**: it would drop the reason to cross from the glow line and so
  narrow what was built for inbox #2041 in dappled-hawk; it would need the player first.

## 10. For the player

Nothing. No fork blocks the build and none is put on the board; section 8's picks are built and open
to overturn.

## 11. A new entry, filed by the orchestrator

On 42 of 450 crossing walks no moment for the glow line comes on day 1, from two causes upstream of
`HudLines`: no man shouting stands on the lesson's street at all (11 of the 15 such seeds in 1 to 150),
or his once-a-run thought is already spent on a far first sight sorted *not that way* or on a stray man
near the doorstep (4 of 15). This plan builds nothing for it; the entry carries the seed lists in
`probe-fable/sweep-1-150-bare.txt`, `probe-fable/reconcile-focus-both.txt` and `probe/sweep-1000x300-bare.txt`.

## 12. For the Opus planner to confirm

The critiques crossed on the first point and agree on the rest; the Fable planner settled each as
below.

1. **The cross text spends both ids** (section 3), the form of `design-fable.md` and of the Opus
   critique: a cross text counts `glow_line_cross` and, if it has its show left, `glow_line`; the plain
   text needs `glow_line`'s show. What the player hears is the same as with one id per text in every
   case (the table in `discussion/r1-opus.md`); this form leaves every existing check of `GLOW_HINT`
   true and meaningful and `tests/test_hud.gd` untouched, and costs the standing line remembering up to
   two ids and refunding each.
2. **`src/ui/texts.gd`'s comment is in the build** (section 4.2).
3. **The parked probe**: one probe, the game's seeding with the doorstep as focus, 161 named seeds by
   default and a range by `GLOW_SEEDS`, a `SAID` line per walk, counts by the ledger with a refunded
   line apart, and no second `HudLines` (section 6).
4. **The cost is stated for day 1 and for a later day, and "close with the number" is what an overturn
   of pick 1 returns to**, not a fork for the board (sections 3 and 8).
5. **The side finding is a new entry** (section 11), 42 walks with no moment; the 3 refunded lines are
   counted apart, which makes the pooled crossing walk 6, 399 and 45 (the Opus critique has 400 and
   44, with seed 16's refunded line among the plain).
6. **On the crossing walk seeds 1266 and 1279 say two lines after the build** (section 7): the
   reconcile run finds their cross moment at 11.1 s, so "no crossing walk with two lines" holds on
   seeds 1 to 150 and not on those two.

## Still disagreed

Nothing.

## Signatures

- The Fable planner: signed, 2026-12-07.
- The Opus planner: signed, 2026-12-07.
