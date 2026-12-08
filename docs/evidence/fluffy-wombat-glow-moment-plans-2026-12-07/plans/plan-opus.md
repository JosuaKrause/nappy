# fluffy-wombat, the glow line has no moment on a crossing walk: the Opus plan

Design only. Opus planner, written apart from the Fable planner's `design.md`. Source: main at `15a22b815`.
Probe outputs, run-log excerpts and stills are in `probe-opus/` beside this file.

## 1. Seen in play first

Both causes the entry names show up in the real game (`tools/shot.sh`, `--player-view --invincible --no-save`, the
route's line replayed from the parked probe's `WALKSCRIPT` with bearings rounded to whole degrees; decimal bearings
leave her standing on the doorstep):

- **Seed 8, no man shouting on the lesson's street.** The run log's dawn says
  "day 1's tutorial: homeless_yeller has no tile of its slot the day's rules allow". Lesson street 3 is empty in the
  burst (`stills/seed-8-line-burst2-frame34-lesson-street-empty.png`). On the way, the leaf blower she passes at a
  junction wears a drawn rim, and its only thought was "That's loud. Let's not go that way."
  (`stills/seed-8-line-burst1-frame18-...png`).
- **Seed 63, his thought spent early.** From about 12 s her cloud shows the man shouting and her words say
  "That's loud. Let's not go that way." while the route walks her straight toward him
  (`stills/seed-63-line-burst1-frame30-not-that-way.png`). Three seconds later he stands at the next junction's
  crosswalk with his rim drawn and no thought up (`-burst2-frame30-rim-no-thought.png`). The run log:
  `walk_wide/homeless_yeller (show 1), case not_that_way`.

The parked probe `tests/probes/dotted_hare_glow_cross.gd` on today's main gives the same 15 seeds with no moment on
the crossing walk in 1 to 150 (8, 20, 24, 28, 34, 35, 38, 60, 63, 67, 77, 84, 85, 103, 116).

## 2. What the 42 are

**A. Lesson (6)'s man shouting is not placed** (about 11 of the 15). `DawnTutorial` offers him his slot tile by tile,
and the unused-calm rule refuses every tile, because his field would reach the tutorial park she has not used yet. On
the route's line, 31 of the 450 seeds have no man-shouting thought at all (11 of 150 and 20 of 300). This is lesson
(6)'s own placement gap, recorded with every alternative measured (the records grassy-beaver-golden-puffin and
golden-sparrow-frosty-beaver: "no cheap construction raises" him). The choice it rests on (the man shouting on lesson
(5)'s crossing, or the man shouting on almost no day) waits on the player in the review item grassy-beaver-calm-newt.

**B. A wrong "not that way" spends his thought** (4 of the 15: 63, 67, 84, 103). He is first seen from an earlier
street, 330 to 390 px off, where her ten-tile way (`HerWay`) bends near him but his noise does not yet reach it, while
the street straight on does. `SeenThings._case_of()` sorts him *not that way*. His row's once-a-run thought
(`walk_wide/homeless_yeller`) goes up with that case, so when her way reaches him and he sorts *between* or
*keep away*, no thought can go up, and with no thought there is no moment. This is not only a glow-line gap. **The
thought is false**: it tells the player not to go toward the man the route sends her past for lesson (6), timing the
yeller (gentle-owl #1253), and then says nothing when she meets him. It happens on the route's line too.

Measured with the probe in verbose mode, seeds 1 to 150, both walks (`probe-opus/flips-1-150.txt`): on **33 of
300 walks** a thing first sorted *not that way* later sorts *cross*, *between* or *keep away* (16 men shouting, 17
leaf blowers). On **13** of them the false thought was said: 6 about the lesson's man shouting (61, 63, 67 and 103 on
the line; 63, 67 and 103 crossing) and 7 about leaf blowers. The four cause-B seeds the entry counts are 63, 67 and
103 here, plus 20 (a leaf blower: "not that way" at 8.5 s, then *keep away* at 26.1 s with its rim drawn from
26.0 s). Seed 84's man shouting never re-sorts, so 84 stays in A's kind.

**C. A stray man near the doorstep takes his row** (seed 38: a *between* thought at 4.3 s that stood 1.1 s). This is
once a run for a row, as built (curly-moose #819, a few times for each lesson). Not changed.

## 3. Decision

1. **Build: *not that way* waits while the route still comes within reach of the thing** (cause B). It is a planners'
   rule (the tutorial plan's 3.3 table, open to overturn), corrected to what it says it means: "her way turns off
   before its noise reaches her". `HerWay.covers()` already leaves a thing past the ten tiles "not yet decided". This
   extends that to a thing whose nearest approach on the route lies past the ten tiles.
2. **No build for cause A.** Any change either places something else on lesson (6)'s street or bends the
   unused-calm rule. The first replaces the player's lesson, so it goes to the board, not to a pick here. The second
   is option (b) of grassy-beaver-golden-puffin, already measured (18 of 144) and waiting on the player. Raising the
   line when the dog walker's rim is first drawn after his thought is down is the rejection in the record dotted-hare
   (the cloud, the rim and the line name one thing) and is not reopened.
3. **Measure the entry's way 1**, the later days, for the closing number only (section 6). No build waits on it.

## 4. The rule

In `SeenThings._case_of()`, on a day that walks the route (`way.is_the_routes()`), where it would answer
`NOT_THAT_WAY`: take **the route ahead**, the route's line from her nearest point to its end
(`RouteLine.from(position, INF)` as a `HerWay`). Read the same reach test the avoid cases use, at that line's
nearest point to the thing: the rate at the top of its beat at the farthest lane of the route's sidewalk there,
above `Tuning.EXCITEMENT_DECAY_WALKING` (`FarSidewalk.new(_map, ahead.nearest_to(at), ahead.direction_at(at))
.farthest_lane_from(at)`). If the test holds, the answer is `NONE` (not yet decided). The look re-sorts every thing in
sight each `LOOK_EVERY_SECONDS`, so when her ten tiles reach it, the ordinary sort names its avoid case and that
thought goes up, once a run for its row as today. If the route never comes within reach, the answer stays
*not that way*.

- **Shape** (**designing-classes**): no new class. `SeenThings` builds the route ahead once a look, beside
  `_her_way()`, only on a route day, and hands it to `_sort()` and `_case_of()`. `RouteLine.from()` already
  takes a length, and the extra field read runs only on the *not that way* branch.
- **Words**: the comment on `SeenCase.Kind.NOT_THAT_WAY` (`src/player/hints/seen_case.gd`), the doc comment of
  `SeenThings`, and the *not that way* clause in `docs/EVENTS.md`'s "Thought bubble over the player" row gain
  "and the route does not bring her within its reach later; until her way reaches such a thing it has no case".
  `Texts.THOUGHT_NOT_THAT_WAY` is unchanged.
- **Unchanged**: every day with no route (*not that way* needs one), the other cases, once a run for a row, the
  glow line's rules (`HudLines`), the placement of every row.

## 5. Tests

- `tests/test_seen_things.gd` (the suite of `SeenThings`; **writing-tests**):
  - A hand-laid route that bends past a loud beating thing standing on the street straight on, and then turns onto
    its street. At first sight from beyond the ten tiles the thing has **no case**. When her way reaches it, its case
    is *between*, met head-on. With the change undone the first check reads *not that way* and fails.
  - `_test_not_that_way_is_a_loud_thing_on_the_street_the_route_turns_off` holds as written (the route never comes
    back), along with a variant where the route passes the thing's street later but outside its reach (still
    *not that way*).
  - Day 2's loud car accident, in the mouth straight on at the bend, stays *not that way*: a route never nearer than
    its reach.
- `tests/test_hint_watchers.gd`: a thing first sighted beyond reach gives one thought, its avoid case, and no
  *not that way* in between; its row is counted once.
- Every existing check holds as written.

## 6. Numbers, before and after

With the parked probe, bare, seeds 1 to 150 (default) and `GLOW_SEEDS=1000:1299`. The probe gains one line per walk,
`NOTTHATWAY`: each *not that way* sort, said or not, and the case it later re-sorts to, so the flip count needs no
scratch parser (`GLOW_VERBOSE` is what made `flips-1-150.txt` today).

| | Before (main 15a22b815) | After, predicted |
|---|---|---|
| Crossing walks with no moment, 450 | 42 (15 in 1 to 150) | about 31 (11 in 1 to 150: 20, 63, 67, 103 recover) |
| *Not that way* said, then re-sorted to an avoid case, seeds 1 to 150 | 13 of 300 walks | 0 |
| The lesson's man shouting said as *not that way*, route's line, 450 | 11 | 0, and his *between* or *keep away* thought said instead |
| Route's line says the cross text, 450 | 450 | 450 |
| Frames holding two texts | 0 | 0 |
| *Not that way* thoughts never contradicted (seed 8's leaf blower) | the same set | the same set |
| Longest unbroken stretch of text (`TEXT`), max over walks | as printed | no longer by more than one thought's 4 s |

And, for the entry's way 1, **a run that missed the line on day 1** (the about 31 left): carry its `HintLedger` through
days 2 to 5, walking each day to its first area. Print the first day and second the glow line is said, or "never by
day 5". Day 2's tutorial walk likely gives none (the sunny-tapir record: day 2 has no rim on her route that lasts a
second). The number closes the entry. If most say "never by day 5", that goes to the orchestrator as a finding for
the board, not as a build here.

## 7. Forks that do not block, with picks

1. **Wait for the avoid case, or sort the far thing against the whole route at first sight?** Pick: **wait**. A
   *between* thought from 388 px, two turns early, stands its 4 s and is down before she reaches his street (seed 63:
   up at 12.0 s, down at 16.0 s, his rim from 16.9 s), so it would neither teach the timing nor give a moment.
   Waiting is what `covers()` already does for a thing past the ten tiles. The thought still comes at sight of the
   thing on her way (inbox #2045 in teal-gecko), 2 to 4 s before she meets it.
2. **A second count per case for a row, so a later *between* can follow a *not that way*?** Pick: **no**. Two
   contradicting thoughts about one man, and more text (inbox #2040 in dappled-hawk).
3. **Cause A by placement** (another loud row on lesson street 3, or the calm rule bent): **not picked**. It replaces
   the player's lesson (6) row or rests on a choice already waiting on them (grassy-beaver-calm-newt). If the
   orchestrator wants it, it is a board question, not a pick.
4. **The stray man near the doorstep** (seed 38): **no change**.

No pick here overturns the player's words, and nothing goes to the board from this plan.
