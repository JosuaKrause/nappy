# fluffy-wombat — A not-that-way thought has its own count: the lesson's man shouting keeps his thought · 2026-12-07

## The player's words

- The player must learn that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk). The glow line, the sentence on the HUD's teaching line that says what a glow means, is the build for it, and it is said only at a *moment*: a thought about a thing to cross for, to wait out between its beats or to keep away from stands, that thing has a rim drawn, and her words have stood 2 s. A thought is what the line waits for.
- A thought and the routing decision come when she sees an obstacle (inbox #2045 in teal-gecko). Read as: the thing she is about to pass gets its thought at sight, which this build restores where it was lost.
- The player is not showered with information (inbox #2040 in dappled-hawk). Read as: every thought the build adds is counted and stated below.
- A thought shows a few times for each new lesson (curly-moose #819). Once a run for a thing's own row is the planners' pick on top of that, open to the player's overturn, and so is this change to it.
- The tutorial's lessons are the player's (gentle-owl #1253, minty-dolphin #834), and no aid exists only in the tutorial (merry-wombat #1841). Nothing here changes what a lesson places, and the rule is one rule for every day.

## What was found

On 42 of 450 game seeds (1 to 150 and 1000 to 1299) the probe's crossing walk of day 1 gets no moment. Each of the 42 was looked at, with the dawn's own refusals and every sort printed per thing:

| Seeds | Cause | Result |
|---|---|---|
| 29 | Lesson (6)'s man shouting, who paces her sidewalk on the last street before the park, is not placed at dawn: the rule that nothing makes noise onto a park she has not used refuses all his tiles on 22 of them, and on the other 7 the rule that keeps her line free at the junction refuses most or half of them and the park rule the rest. | Not built. Context to the review item grassy-beaver (calm-newt): on those days the walk to the park has no timing lesson and, for a player who crosses at the dog walker's thought, no glow line on day 1. |
| 11 | He stands and gets no thought. **A second man shouting**, one the day's ordinary draw stood on a street off the route, was seen first and sorted *not that way*. Both are the row `homeless_yeller`, a thought is counted under hint and row (`walk_wide/homeless_yeller`), so the lesson's own man is silent. | **Built**: the *not that way* thought has its own count. |
| 2 | A second man shouting near her door gets the passing thought itself first. | No change: she was given the passing thought, which is what once a run for a row means. |

**It is two things, never one thing sorted twice.** On seed 63 the man sorted *not that way* stands at (3600,3164) and the lesson's man paces x=3152, y 3600 to 3792, 731 px away. Of the 33 row-keyed "flips" in seeds 1 to 150, 30 are another thing of the row, 326 to 1617 px from the first.

**The same loss on the route's line**, glow line or not: lesson (6)'s man stands and gets no thought on 10 of the 450 seeds (61, 63, 67, 103, 1049, 1079, 1108, 1191, 1245, 1284). Leaf blowers lose their passing thought the same way.

**What 42 of 450 measures**: seeds, for a player who leaves the dog walker's sidewalk inside the 2 s between his thought and the cross text; not a share of players. On the route's line the cross text is said on every walk.

## The change

`SeenThingWatcher.counted_as()` answers `walk_wide/not_that_way/<row>` for a thing sorted *not that way* (once a run); a thing to cross for, to wait out between or to keep away from stays `walk_wide/<row>`; *fine, far* and *fine, with room* stay `walk_past/<row>`; *fine, quiet* stays `walk_past/fine_quiet`, three a run. One branch of one function. Layer: simulation (`src/player/hints/`); no new class, no new dependency.

- **One thing still gets one thought.** `SeenThings` marks a thing spoken for by its instance and offers it no more this walk (`tests/test_seen_things.gd`, "a spent thing is not offered until given back"). The new key only frees the row for another thing of it.
- **`HintWatch` is not changed.** It keeps the id it counted at the show and gives that one back, so a *not that way* thought replaced inside its first second refunds its own id. The run log follows by itself: `thought bubble: walk_wide/not_that_way/homeless_yeller (show 1), case not_that_way` and a `plan` line listing `walk_wide spent not_that_way/homeless_yeller 1, homeless_yeller 1`.
- **No save migration.** A run saved before the build with `walk_wide/<row>` spent by a *not that way* thought shows no passing thought for that row, as before, and may show one more *not that way* for it.
- Not changed: `SeenThings` and every sort, the glow line's rules, the placement of every row, the texts.

## Measured (probe `tests/probes/dotted_hare_glow_cross.gd`, bare, 450 seeds, 900 walks on day 1 (the line and the crossing) and 450 on day 2; evidence `docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/`)

**Day 1**

| | Before | After |
|---|---|---|
| Crossing walks with no moment | 42 | 30 (20, 63, 67, 103, 1079, 1108, 1109, 1137, 1171, 1191, 1245, 1284 gain the plain text) |
| Route's-line walks saying the cross text | 450 | 450 |
| Route's-line walks with a *not that way* thought said and another thing of its row passed with no thought (seeds 1 to 150) | 5 | 1 (seed 15: his own thought goes up in the same second) |
| Walks of either kind with that (450 seeds) | 44 (16 on the line, 28 crossing) | 6 (line 15, 1223; crossing 1005, 1155, 1190, 1230) |
| Her thoughts, seeds 1 to 150 | 679 on the line, 827 crossing | 684 and 836 |
| Her thoughts, seeds 1000 to 1299 | 1346 and 1640 | 1361 and 1661 |
| Frames holding two texts | 0 | 0 |

The seeds 1 to 150 count of walks with that loss is 13 before (5 on the line, 8 crossing) and 1 after, which is the plan's 13 and 1. Of the 900 walks 49 gain a thought and one (seed 1109 crossing) gains two, two rows one each; no walk gains more. Thoughts added over the 450 seeds, by row: the lesson's man shouting 14 *between* and 8 *keep away* and 2 *not that way*; a leaf blower 15 *keep away*, 2 *cross* and 10 *not that way*. In seeds 1 to 150: 7 the lesson's man, 5 a leaf blower she passes, 2 a leaf blower's *not that way* after his passing thought. The 10 seeds where lesson (6)'s man stood with no thought gain it on the route's line.

**One walk loses a thought it had** (seed 1155, route's line): a second leaf blower, passed after the first one's *not that way* thought, now has the passing thought (15.8 to 19.0 s), and that cloud stands while the lesson's man is passed (his thought stood 16.1 to 19.2 s before). The cloud is one at a time and the two thoughts are one watcher's rank, so neither replaces the other. 1 of 900 walks; it is the cost of a thought per thing.

**Day 2** (a fresh city state and ledger with day 1's park settled, as `sunny_tapir_sight_two.gd` walks it; a played day 2 has day 1's thoughts spent and its park used, so the glow numbers are for a player who has heard nothing yet): on day 2 the crossing walk is the route's-line walk (every one of the 450 seeds has the same thoughts and glow lines either way), so each seed is counted once: her thoughts over the 450 seeds are 1550 before and 1552 after (536 + 1014, then 536 + 1016); only seeds 1221 (a leaf blower's *not that way*) and 1240 (the ice-cream van's *cross*, after his *not that way*) change, one thought each, so no seed gains more than one. Day 2's loud car accident, whose lesson is a *not that way* thought, is said on 420 of 450 seeds before and after, and on none fewer. The glow line is said on 42 of 450 seeds before and 43 after (the cross text on 8 to 9 of the 300 seeds of 1000 to 1299), so **a run with no glow line on day 2 is 408 of 450 seeds before and 407 after**, against day 1's 30 of 450 for a prompt crosser: the glow line waits for a later day on most runs of a player who has seen none of it, and a played run has the number of its own.

**After main moved** (the record tall-otter added `step_the_repeats()` to the probe's tick, so finished things leave the total a rim's net is shared over), day 1 re-measured on the merged code over both seed ranges: 900 of 900 walks' thought lists (450 seeds, two walks each) are identical to the numbers above, and so are the glow numbers (30 crossing walks with no moment, the same seeds; 6 walks with the loss). Day 2 was not re-run.

## The two thoughts back to back

`HintWatch.STAND_SECONDS` (1 s) is a floor under the first thought: a thought that does not pre-empt replaces a standing one only after that one has stood 1 s. It is not a pause between two thoughts. `HintWatch.REST_SECONDS` (2 s) is the pause, and it applies only to harmless thoughts. Measured on the 900 day-1 walks with the change: 25 walks have a *not that way* thought and next a passing thought of the same row; on 6 the cloud changes in the same tenth of a second (seeds 103 and 1108 both walks, 1049 line, 1171 crossing), on 14 inside a second, on 5 later. The first had stood 2.6 s or more every time, so neither thought is a flash; the two clouds together span 4.8 to 9.3 s. (The plan counted 22 walks on 382, with 11 inside a second; the 6 and the 5 are the same.) **Pick: no pause is added.** A passing thought has to come at sight (inbox #2045 in teal-gecko) and the lesson's man is first sorted about 150 to 250 px ahead while she walks 92 px a second, so a 2 s rest would put his thought beside him. The cost is up to 8 s of thought about two men who look alike, each true of its own man.

## Seen in the game

Seed 63 on the route's line, with the build, one burst from about 15 s in that holds the change (`build/in-game/s63-line-pair-burst-sheet.png`, every third frame of 36, `s63-pair-burst.json`, `s63-pair-run-log-cues.txt`; windowed, `--player-view`, `--invincible`, revision `9c8e56f59` plus uncommitted docs): the far man's cloud and "That's loud. Let's not go that way." are up from 0.01 to 0.50 s of the burst and fading at 0.76 s; nothing shows at 1.00 or 1.26 s; the lesson's man's cloud and "Loud in bursts. Let's pass between them.", his rim lit, show from 1.50 s. The gap is about half a second to three quarters (between 0.76 and 1.50 s on the sheet), and no frame holds two. Before the change the second thought is absent (the planners' replay, `probe-fable/s63-line-burst-2-sheet.png`: rim lit, no cloud, no words). The earlier two bursts of seed 63 (`s63-line-burst-1-sheet.png`, `s63-line-burst-2-sheet.png`) each hold one thought and not the change. Seed 103, whose probe walk has the pair back to back at 16.6 s, did not reproduce it in the game: the dev rig's walk met a cafe-table *not that way* first, a different row.

## Proposed, not asked for

Both are the planners' picks, open to the player's overturn: a *not that way* thought is counted for its row apart from the row's passing thought, and no pause is added between the two. The plainer alternative is the row's one count as before. The player's words behind them (inbox #2041 in dappled-hawk, inbox #2045 in teal-gecko, inbox #2040 in dappled-hawk) name neither.

## Rejected

- **Holding *not that way* back while the route comes within reach.** Built as a scratch, it held 0 of 176 such sorts, since the flips are two things.
- ***Not that way* counted by case alone, three a run.** A fourth loud thing off her way would get none, which narrows inbox #2045 in teal-gecko.
- **A count apart for the tutorial's own things.** The tutorial's lessons are the player's and no aid exists only in the tutorial (merry-wombat #1841); the rule is one rule for every day.
- **Anything on lesson (6)'s street for the 29 seeds.** The street's lesson is the player's; the cost goes to the review item.
- **Saying the line with no thought standing**, the cross text said after the thought is down (the record dotted-hare names the cloud, the rim and the line as one thing).

## Tests

`tests/test_hint_watchers.gd`: a thing sorted *not that way* is counted `walk_wide/not_that_way/<row>`, once a run, and two things of one row, one *not that way* and one passed, are counted under two ids in either order; the two checks fail with the branch removed (the ids are equal). `tests/test_hint_watch.gd`: a thought under the three-part id and one under its row both go up and the plan line lists them apart, and a three-part thought replaced inside its first second gives that id back; they pass before the build and pin what it relies on.

## What the build leaves open

When a run that got no glow line on day 1 gets it, and which thing asks for the "sidewalk is blocked" thought that follows the dog walker's on most crossing walks, are two entries of their own: speckled-gecko, the run log says when the glow line is said, and striped-newt, which thing asks for the "sidewalk is blocked" thought.
