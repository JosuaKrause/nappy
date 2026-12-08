# fluffy-wombat, the glow line has no moment on a crossing walk: the joint plan

2026-12-07. The plan of the two planners (Fable and Opus) for the queue entry **fluffy-wombat, the glow
line has no moment on a crossing walk** (`docs/todo/2026-12-07-fluffy-wombat/README.md`). A builder works
from this file and the review reads the build against it. Source: main at `15a22b815`. The working files
are beside it: `design-fable.md`, `plan-opus.md`, the two critiques, `probe-fable/` and `probe-opus/`
(absolute: `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/glow-no-moment/`).

**The glow line** is the sentence on the HUD's teaching line that says what a glow means (the rim drawn
round a noise source while its noise is charged to her): "A glow means its noise is reaching her.", and for
a thing to cross for the same with "That's why we cross." `HudLines` (`src/ui/hud_lines.gd`) says each text
once a run, and only at a **moment**: a thought about a thing to cross for, to wait out between its beats
or to keep away from stands, that thing has a rim drawn, and her words have stood 2 s.

**A thought about a thing she sees** is `SeenThingWatcher` (`src/player/hints/seen_thing_watcher.gd`): the
cloud over her and the same thought in words. `SeenThings` sorts each thing in sight into a case. Three
cases are for a thing she passes (*cross*, *between*, *keep away*: "passing thoughts" below). ***Not that
way*** ("That's loud. Let's not go that way.") is for a loud thing on the street straight on, which the
tutorial route turns off. A thought is counted in the run's `HintLedger` under an id, once a run.

## 1. The player's words

- The player must learn that a halo marks a source of noise and that noise is the reason to cross
  (inbox #2041 in dappled-hawk). The glow line is the build for it, and a thought is what it waits for.
- A thought and the routing decision come when she sees an obstacle (inbox #2045 in teal-gecko). **Read
  as:** the thing she is about to pass gets its thought at sight, which this plan restores where it is lost.
- The player is not showered with information (inbox #2040 in dappled-hawk). **Read as:** every thought
  this build adds is counted and stated (sections 5 and 6).
- A thought shows a few times for each new lesson (curly-moose #819). Once a run for a thing's row is the
  planners' pick on top of that (section 3.4 of `docs/evidence/sunny-tapir-glow-plans-2026-12-07/plan-final.md`),
  open to the player's overturn, and so is this change to it.
- The tutorial's lessons are the player's (gentle-owl #1253, minty-dolphin #834), and no aid exists only in
  the tutorial (merry-wombat #1841). Nothing here changes what a lesson places, and the rule is one rule
  for every day.

## 2. What was found

The entry's number: on 42 of 450 game seeds (1 to 150 and 1000 to 1299) the probe's crossing walk of day 1
gets no moment. Each of the 42 was looked at, with the dawn's own refusals and every sort printed per
thing (`probe-fable/`):

| Seeds | Cause | This plan |
|---|---|---|
| 29 | Lesson (6)'s man shouting, who paces her sidewalk on the last street before the park, is not placed at dawn. | Not built; context to the review item (section 7.5). |
| 11 | He stands and gets no thought. **A second man shouting**, one the day's ordinary draw stood on a street off the route, was seen first and sorted *not that way*. Both are the row `homeless_yeller`, a thought is counted under hint and row (`walk_wide/homeless_yeller`), so the lesson's own man is silent. | **Built** (section 3). |
| 2 | A second man shouting near her door gets the passing thought itself first (38, 1149). | No change: she was given the passing thought, which is what once a run for a row means. |

- **It is two things, never one thing sorted twice.** On seed 63 the man sorted *not that way* stands at
  (3600,3164); the lesson's man paces x=3152, y 3600 to 3792, 731 px away. Of the 33 row-keyed "flips" in
  seeds 1 to 150 (`probe-opus/flips-1-150.txt`), 30 are another thing of the row, 326 to 1617 px from the
  first (`probe-fable/critique-opus-flips-per-thing.txt`). A rule that holds *not that way* back while the
  route comes within reach was built as a scratch and holds none of 176 such sorts, so it is not built.
- **The same loss on the route's line**, glow line or not: lesson (6)'s man stands and gets no thought on
  10 of the 450 seeds (61, 63, 67, 103, 1049, 1079, 1108, 1191, 1245, 1284). Leaf blowers lose their
  passing thought the same way.
- **Seen in play** (`tools/shot.sh --walk`, `--invincible`). Seed 63, route's line: her words say "Let's not
  go that way" about the far man, and 5 s later she walks past the lesson's man, his rim lit for 3.8 s,
  with no cloud and no words (`probe-fable/s63-line-burst-2-sheet.png`, `probe-opus/stills/`). Seeds 28 and
  8: the run log reads "day 1's tutorial: homeless_yeller has no tile of its slot the day's rules allow"
  and no glow line comes.
- **What 42 of 450 measures:** seeds, for a player who leaves the dog walker's sidewalk inside the 2 s
  between his thought and the cross text. It is not a share of players. On the route's line the cross text
  is said on every walk.

## 3. The change

**A *not that way* thought has its own count, so it no longer spends the row's passing thought.**
`SeenThingWatcher.counted_as()` answers

| The candidate's case | Counted under | Shows a run |
|---|---|---|
| *not that way* | `walk_wide/not_that_way/<row>` (new) | 1 |
| *cross*, *between*, *keep away* | `walk_wide/<row>` (as today) | 1 |
| *fine, far*, *fine, with room* | `walk_past/<row>` (as today) | 1 |
| *fine, quiet* | `walk_past/fine_quiet` (as today) | `Tuning.HINT_SHOWS_PER_LESSON` |

The whole code change is one branch in that function, after the *fine, quiet* branch:

```gdscript
	if _candidate.case() == SeenCase.Kind.NOT_THAT_WAY:
		return StringName("%s/%s/%s" % [hint, SeenCase.id_of(_candidate.case()), _candidate.row()])
```

- **Layer:** simulation (`src/player/hints/`). No new class, no new dependency, nothing fetched.
- **One thing still gets one thought.** `SeenThings` marks a thing spoken for by its instance
  (`_spent[thing.id()]`), and a spoken-for thing is offered no more this walk. The new key only frees the
  row for **another** thing of it.
- **`HintWatch` is not changed.** It keeps the id it counted at the show (`_counted`) and gives that one
  back, so a *not that way* thought replaced inside its first second refunds its own id. The run log
  follows by itself: the `cue` line reads `thought bubble: walk_wide/not_that_way/homeless_yeller (show 1),
  case not_that_way`, and the `plan` line's listing reads `walk_wide spent not_that_way/homeless_yeller 1`
  (`HintLedger.shown_under()` gives what follows `walk_wide/`).
- **No save migration.** A run saved before the build with `walk_wide/<row>` spent by a *not that way*
  thought shows no passing thought for that row, as today, and may show one more *not that way* for it.
- **Not changed:** `SeenThings` and every sort, the glow line's rules, the placement of every row, the
  texts.

## 4. Files

1. `src/player/hints/seen_thing_watcher.gd`: the branch; the class comment's "Counted in the ledger"
   paragraph and the method's `##` line say the three ways a thought is counted, in the present tense
   (**godot**, "Code style").
2. `src/player/hints/hint_watcher.gd`: the comment on `counted_as()` says an id may name the thing "so each
   thing is taught once"; make it true of a row that now has two ids.
3. `tests/test_hint_watchers.gd`, `tests/test_hint_watch.gd` (section 5).
4. `tests/probes/dotted_hare_glow_cross.gd` (section 6).
5. `docs/EVENTS.md`, the row "Thought bubble over the player": where it says a thing seen is counted once a
   run for its own row, add that a *not that way* thought is counted once a run for its row apart from the
   row's passing thought. `docs/TELEMETRY.md`: the `cue` row (the form
   `thought bubble: <hint>/not_that_way/<row> (show N), case not_that_way`) and the `plan` row (the listing
   names `not_that_way/<row>` beside `<row>`). Then `rg -n "once a run" docs .claude/skills src/player/hints`
   and make every sentence about a thing's thought true. `./tools/lint.sh`.
6. The queue move (section 7).

**Order of work:** the probe's two additions and the "before" runs on main's code; the two failing tests;
the branch; the "after" runs; the docs and the queue move; the pull request, whose description answers the
architecture questions (**pr-review**) and embeds the burst of section 6.

## 5. Tests

The first two fail with the branch removed; say so in the pull request with the failing output.

- `tests/test_hint_watchers.gd`, beside `_test_a_seen_things_thought_is_counted_named_and_spent`
  (**writing-tests**). The suite's `_avoid()` begins a walk with no route, where nothing sorts *not that
  way*; lay the route that turns off the way `tests/test_seen_things.gd` does for
  `_test_not_that_way_is_a_loud_thing_on_the_street_the_route_turns_off` (`tests/fake_line_route.gd`), or
  hand the watcher a double of `SeenThings` that answers a `SeenThing` of a named case.
  1. **A thing sorted *not that way* is counted `walk_wide/not_that_way/<row>`, once a run** (`counted_as()`,
     `shows_a_run() == 1`, `about() == &"not_that_way"` once shown). Undone, it reads `walk_wide/<row>`.
  2. **Two things of one row, one *not that way* and one to keep away from, are counted under two ids**,
     in either order. Undone, the two ids are equal.
  3. The existing checks hold as written: `walk_wide/dog_walker` for a passing case,
     `walk_past/fine_quiet` three a run.
- `tests/test_hint_watch.gd`, with the suite's own fake watcher (it takes any id): a thought counted under
  `walk_wide/not_that_way/x` and then one under `walk_wide/x` both go up; the `plan` line lists
  `walk_wide spent not_that_way/x 1, x 1`; a thought under the three-part id replaced inside its first
  second gives that id back. These pin what the build relies on and pass before it.
- A spoken-for thing is offered no more this walk: name the existing check that holds it
  (`tests/test_seen_things.gd`), or add one there if none does.
- `tools/check.sh`, the whole suite and `./tools/lint.sh` green (**verify**).

## 6. The probe and the numbers

`tests/probes/dotted_hare_glow_cross.gd` walks day 1 two ways a seed (the route's line, and crossing at the
crosswalk when the dog walker's thought goes up), bare, with the real `HintWatch`, `HudLines` and rim
selection. It gains two things, **before** the change to `src/`, so that "before" is run on main's code:

- **`GLOW_DAY=2`** walks day 2's route (the walk already branches on `_day`; read it from the environment
  and put the day in every tag as today). Day 2 is walked as `tests/probes/sunny_tapir_sight_two.gd` walks
  it: a fresh city state and a fresh ledger. Say that limit beside the numbers: a played day 2 has day 1's
  thoughts spent and its park used.
- **A `NOTTHATWAY` line per walk, keyed by thing** (`SeenThing.id()`, never by row): for each thing sorted
  *not that way*, its row and whether its thought was said; whether **another** thing of that row was later
  sorted *cross*, *between* or *keep away*, and whether that one's thought was said. A summary line
  counts the walks where a *not that way* thought was said and another thing of the row was passed with
  no thought.

Runs, each with `GLOW_SEEDS=1:150` and `GLOW_SEEDS=1000:1299` (450 seeds; about 12 minutes per 150 on the
player's machine), day 1 and `GLOW_DAY=2`, before and after: `tools/test.sh probes/dotted_hare_glow_cross.gd`.
One Godot at a time (**verify**, **orchestrating**).

| Day 1, 450 seeds | Before | Expected after (measured as a scratch on the seeds named) |
|---|---|---|
| Crossing walks with no moment | 42 | 30: 20, 63, 67, 103, 1079, 1108, 1109, 1137, 1171, 1191, 1245, 1284 gain the plain text |
| Route's-line walks saying the cross text | 450 | 450 |
| Route's-line walks where lesson (6)'s man stands and gets no thought after a *not that way* of his row | 10 | 0 |
| `NOTTHATWAY` summary, seeds 1 to 150 (300 walks) | 13 | 1 (seed 15, route's line: the man shouting's own thought goes up in the same second) |
| Her thoughts, seeds 1 to 150 | 679 on the line, 827 crossing | 684 and 836; no walk gains more than one |
| Thoughts added, by row | | report it; in 1 to 150: 7 the lesson's man, 5 a leaf blower she passes, 2 a leaf blower's *not that way* after his passing thought |
| Most thoughts one walk gains | | 2 at most seen (seed 1109 crossing, two rows one each) |
| Frames holding two texts | 0 | 0 |

**Day 2, 450 seeds, required** (no scratch number exists): her thoughts per walk before and after and the
most one walk gains; the `NOTTHATWAY` summary; that day 2's loud car accident, whose lesson is a *not that
way* thought, is said on every walk it is said on today; `SAID` for the glow line. If any day-2 walk gains
more than two thoughts, stop and report before the pull request.

**The two thoughts back to back.** `HintWatch.STAND_SECONDS` (1.0) does **not** keep them apart. It is a
floor under the first thought (a thought that does not pre-empt replaces a standing one only after that one
has stood 1 s), not a pause between two. `HintWatch.REST_SECONDS` (2 s) is the pause, and it applies only
to harmless thoughts. Measured on 382 walks with the change: 22 walks have a *not that way* thought and
next a passing thought of the same row; on 6 the cloud changes in the same tenth of a second (seeds 103 and
1108 both walks, 1049 line, 1171 crossing), on 11 inside a second, on 5 later. The first had stood 2.6 s or
more every time, so neither thought is a flash. **Pick: no pause is added.** A passing thought has to come
at sight (inbox #2045 in teal-gecko): the lesson's man is first sorted about 150 to 250 px ahead and she walks
92 px a second, so a 2 s rest would put his thought beside him. The cost is up to 8 s of thought about two
men who look alike, each true of its own man. The builder reports the same three counts for the 450, and
the pull request shows the pair to the player: a burst of seed 103's route's-line walk across the change
(about 16.6 s into the walk), embedded in the description.

## 7. The queue move, in the same pull request

**committing** and **playtest-feedback** govern; names come from `tools/new-name.sh`.

1. **The entry is deleted**: `docs/todo/2026-12-07-fluffy-wombat/`. Grep for what points at it first.
2. **The record**: `tools/new-name.sh --entry fluffy-wombat decision "<title>"`. It holds section 2's table
   and what 42 of 450 measures; the change and its reason; the measured numbers of section 6, day 2 with
   its limit; the back-to-back counts and the pick; "Proposed, not asked for" (the new count, no pause);
   and **rejected**: holding *not that way* back while the route comes within reach (built as a scratch,
   held 0 of 176 sorts, since the flips are two things); *not that way* counted by case alone, three a run
   (a fourth loud thing off her way would get none, which narrows inbox #2045 in teal-gecko); a count
   apart for the tutorial's own things (merry-wombat #1841); anything on lesson (6)'s street for the 29
   seeds (the player's lesson); saying the line with no thought standing (the record dotted-hare).
3. **The evidence**: `docs/evidence/fluffy-wombat-glow-no-moment-2026-12-07/` with a README, the probe's
   outputs before and after (day 1 and day 2), the commands, and from the planners' folders
   `probe-fable/s28-crossing-burst-1-sheet.png`, `s63-line-burst-2-sheet.png`, `s28-crossing.out`,
   `s63-line.out`, `critique-opus-flips-per-thing.txt`, `slots-28-seeds-with-no-man-shouting-thought.txt`
   and `probe-opus/stills/` and `probe-opus/verbose-8-63.txt` (**session-captures**, **verify**; a still
   proves the one frame it shows).
4. **Two new entries** (`tools/new-name.sh --priority next todo "<title>"`; the band is the planners'
   proposal, as is each entry: proposed, not asked for by the player):
   - **The run log says when the glow line is said.** Serves inbox #2041 in dappled-hawk. The open
     question it answers is this entry's remainder: when does a run that got no glow line on day 1 get
     it (30 of 450 seeds for a prompt crosser after this build; put day 2's measured number beside it).
     Today only a thought going up is a `cue` line, so no played run shows whether or when the line came.
     The build: `HudLines` reports the line going up (which text) and ending (how long it stood, given
     back or not) on the event bus, as `ExcitementHalo` reports a rim, and the telemetry observer writes a
     `cue` line; nothing in `src/ui` holds the run's trace. **telemetry** applies (no roll, a kind reused,
     `docs/TELEMETRY.md`). The later-days count follows from it; a probe that walks a later day to its
     first area along the route tree, as `tests/probes/grassy_beaver_dog_walkers.gd` walks day 1, is the
     other instrument and is named there.
   - **After crossing for the dog walker, the "sidewalk is blocked" thought follows on most crossing
     walks: which thing asks for it, and does it send her back** (an investigation). Measured: on 372 of
     450 probe crossing walks that thought ("The sidewalk is blocked. Let's cross the street.") goes up 8
     to 11 s into the walk, 3 to 6 s after the dog walker's. **The entry names no thing**: which thing asks
     is not measured, and the two single observations in this build's evidence folder disagree. Steps:
     first the probe prints, per crossing walk, the row of the thing the thought is asked for, counted
     over the 450; then a played walk (`tools/shot.sh --walk`, crossing when the dog walker's thought goes
     up) on a seed of each row found; only then is it called a defect or the lesson's own move. Serves
     inbox #2040 in dappled-hawk and the question of the review item below, whether each lesson reads as
     one thing after another.
5. **The review item's context**: `docs/review/2026-10-24-grassy-beaver-calm-newt.md`, which holds the open
   choice between the man shouting on lesson (5)'s crossing and the man shouting on almost no day, gains
   one paragraph in its own words and tense, asking nothing new:
   - On 29 of 450 game seeds (1 to 150 and 1000 to 1299) lesson (6)'s man shouting is not placed: the rule
     that nothing makes noise onto a park she has not used refuses all his tiles on 22; on the other 7 the rule
     that keeps her line free at the junction refuses most or half of them and the park rule the rest. On those days the walk to the park has no timing
     lesson.
   - For a player who crosses when the dog walker's thought says so, those days also have no glow line on
     day 1 ("A glow means its noise is reaching her."); it waits for a later day's passing thought with a
     rim.
   - The measured alternatives stay those of the record grassy-beaver-golden-puffin.
   The orchestrator adds the same lines to the question on the board if it stands there (**board**).

## 8. Picks, built and open to the player's overturn

1. A *not that way* thought is counted for its row apart from the row's passing thought (section 3).
2. No pause between a *not that way* thought and the passing thought that follows it (section 6).
3. The 29 seeds with no man shouting are left as they are; their cost goes to the review item.

## 9. For the player

Nothing blocks and nothing new goes on the board. No pick overturns the player's words.

## 10. For the Opus planner to confirm

1. The build is the count key alone; the scratch of the route-ahead rule held 0 of 176 sorts, and the plan
   says so under "rejected" (section 7.2).
2. `STAND_SECONDS` is stated as a floor under the first thought, not a gap, with the counts 6, 11 and 5 of
   22 and the pick of no pause (section 6).
3. The run-log line is its own entry, written the bus way (section 7.4).
4. The "sidewalk is blocked" entry names no thing, and its first step is the probe naming the asker
   (section 7.4).
5. Day 2 is required, walked with a fresh ledger and state as the sunny-tapir probe did, limit stated; the
   flip count is keyed by thing (section 6).
6. The review item's context is the three lines of your critique, with the free-line rule refusing most or
   half of his tiles on its 7 seeds and the park rule the rest (section 7.5).
7. Both new entries are proposed at `next`.

## Still disagreed

Nothing.

## Signatures

- The Fable planner: signed, 2026-12-07.
- The Opus planner: signed, 2026-12-07.
