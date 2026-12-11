# curly-llama, a thought where the noise reaches the corner she turns at: the design

The lighter path: one design (Fable), one Opus critique (`critique.md` beside this file), one revision (inbox #2106 in azure-stork). This is the revised design; "Revised after the critique" near the end answers each of the critique's points. Design only: nothing here is code, and the pick builds nothing under `src/` or `tests/`.

The entry is `docs/todo/2026-12-10-curly-llama/`, its item `a-thought-where-the-noise-reaches-her-corner.md`. The probes, their outputs and how to rerun them are in `probes/` beside this file (`probes/RERUN.txt`). Every run is of 648fb22c4.

## The answer

**For the cafe tables and the market stall, the two rows the item's walks are about, no thought at that corner teaches one true lesson, and none is added.** The item's question is whether a bubble there passes the player's rule that a bubble which teaches nothing, or something wrong, does not appear (inbox #2066 in velvet-kestrel). Measured on the gates' 450 walks a day, each candidate fails it:

- ***Keep away*, keyed the only way the game can key it today (the box test)**, speaks on 35 of 450 day-1 line walks. Whether it is true depends on which side of the junction she then walks, which the sorter cannot know: on 26 of the 35 the line walker never gets the thing's noise over what walking recovers, and on all 35 it flashes for a second in front of the tutorial's first lesson.
- ***Keep away*, keyed on the way she actually walks** (which the game has no reader of), speaks on 9 day-1 and 8 day-2 line walks. The noise costs her 1.2 or 2.0 points of the baby's excitement meter (which runs to 100) on the middle of the sidewalk, up to 4.9 or 7.2 if she cuts the corner 18 px closer, for about half a second. The game's own test of whether a noise reaches her way already answers no there. Built, the thought would give the sentence a second meaning.
- **A thought that only names the thing** has no lesson to state: the one sentence that would give it one, that she can get by, is the *fine, with room* thought, which olive-yak's audit took from these two rows because it tells her a loud thing is fine to pass.
- **None** leaves 19 line walks of 900 (10 on day 1, 9 on day 2) where a rim lights for half a second with no thought.

**The leaf blower is the open part, and it is not small.** The same refused branch also silences the leaf blower, the worker whose blower roars across a whole box, beside the first junction of day 1. The line walker never gets it over the decay. A walker who leaves the line at the dog walker's *cross* thought does: up to 32.8 points, with no thought, while the dog walker's thought holds the bubble. No corner thought can reach those walks, so this design does not answer them; it proposes an entry for them ("Proposed entry", below).

## What stands at that corner (measured)

Every number here is the probe's line walker, the middle of her sidewalk, the instant reader, on run seeds 1 to 150 and 1000 to 1299 (450 walks a day), unless a line says otherwise. `diag` in the probe folder is main's own thoughts with two printed lines added; a control with the patch reversed says the same thoughts at the same seconds on 21 walks (`runs/control-main-d*.txt.gz`), and the critic's rerun of 20 walks matched the kept runs to the hundredth.

**The things.** Two rows make the line walker's shape: the cafe tables, a cafe's tables and chairs out on the sidewalk (`cafe_tables`, field 12 a second falling to nothing 64 px from its body, beating every 6 s), and the market stall, a market trestle taking the sidewalk (`market_stall`, 14 a second, the same 64 px reach, every 8 s). Neither is ever placed in a junction box (both rows weigh a junction box's ground 0), so the nearest either stands to a box is half a tile inside a street's mouth.

**The place.** A junction box is the six-by-six tiles where two streets cross. On all 19 walks the tutorial's route changes sidewalk at the box: she comes down one side of a street and leaves on the other, crossing the street on one of the box's two crosswalks. The thing stands half a tile inside the mouth of the cross street, on the sidewalk her crossing walks toward. While she crosses she faces it, so it is "on the street straight on", and her route turns away 48 px short of it. The probe's walker rounds that corner on the exact middle of the sidewalk (the route tree's cell centers).

**What lands.** `Tuning.EXCITEMENT_DECAY_WALKING` (6.0 a second) is what walking recovers; noise under it does not raise her meter.

| | Cafe tables | Market stall |
|---|---|---|
| Walks, day 1 | 8 (seeds 148, 1001, 1093, 1099, 1130, 1196, 1217, 1288) | 2 (1163, 1265) |
| Walks, day 2 | 6 (26, 42, 1027, 1151, 1158, 1219) | 3 (1051, 1189, 1232) |
| Loudest on her, at the top of its beat | 10.2 a second | 11.9 a second |
| Time over the walking decay | 0.4 s | 0.5 s |
| Points over the decay, at the top of its beat (the reading the sorter uses), on the middle of the sidewalk | 1.16 | 2.04 |
| Points it really added on that walk, on its own beat, before decay | 1.1 to 2.3 | 4.8 to 5.6 |
| The rim (the thin glow round a thing while it is charging her meter) | lit 0.5 to 0.6 s | lit 0.6 s |
| Her walked way moved 18 px nearer the thing (cutting the corner close) | 12.0 a second, 2.6 to 4.9 points | 14.0 a second, 4.0 to 7.2 points |
| Moved 6 px farther from it | 7.3 to 7.5 a second, 0.10 to 0.28 points | 8.7 a second, 0.40 points |
| Moved 12 px farther | 2.5 to 3.4 a second: never over the decay | 3.5 to 4.0: never over |
| Moved 16 px or 18 px farther | 0.0: not heard | 0.0: not heard |

**What the moved rows are.** They are the probe's reading of the walker's own way with each leg shifted sideways (`Walk._moved_from()` in the patch), not a walk and not the game's test. The 0.0 at 16 px sits exactly on the edge of the field: the walker passes 48 px from the body, the field ends at 64 px, and 48 + 16 is the whole reach. The margin is zero; a few pixels of placement or body width make it a small positive number.

For scale: the cafe's row prices a walk straight through it on its own sidewalk at 6.1 points and the stall's at 8.5 (the catalogue's comments on the two rows); the dog walker (the man whose dog barks, whose thought says to cross) and the man shouting, the walk's two loud lessons, read 32 and 31 points on the same measure.

**The wall and curb places** of the probe change nothing here: the same 19 walks are grazed by the same amounts (`runs/d*-wall-*`, `runs/d*-curb-*`), because the walker crosses a box on the cell centers wherever she walked the street.

**Which crossing.** On 12 of the 19 walks the corner square beside the thing is the one she turns at on entering the box, and the box's other crosswalk, the same length, lies four tiles from the thing (by the map; the probe's walker does not take it). On the other 7 the square beside the thing is the one she leaves the box by, whichever crosswalk she takes, and only her lane on it can change (`probes/corner-shape.js`).

**How the item's eighteen walks read against this.** The item counts the eighteen walks that lost the *not that way* thought ("That cafe is noisy. I'm not going that way.") to the box test. Seventeen of them are among these 19. The eighteenth, day 2 seed 147, is another shape: her route turns at the near corner of the box, the tables stand past its far mouth, she never comes within 176 px of them, and she hears nothing. Two walks are grazed that never had the thought, because another thought held the bubble then (day 1 seed 1093, day 2 seed 1158).

**What the box test refuses beyond the 19.** The box test (`SeenThings._is_quiet_where_her_route_turns()`: the thing's top-of-beat noise is no more than the decay everywhere on the box her route's line turns in) refuses 41 things on 39 day-1 line walks and 10 things on 10 day-2 walks. On day 1, 10 walks are the grazes above; on 5 a leaf blower (`leaf_blower`) is heard under the decay (3.5 a second, the rim lit 0.6 s); on 24 nothing is heard at all, the thing standing across the box from the corner she turns at. On day 2, 9 are the grazes and one is seed 147. For the two walkers who leave the line it refuses more, the leaf blower among them ("Proposed entry").

## The three candidates, measured

Walks each speaks on, of 450 (mid place, instant reader):

| Candidate (the probe's variant) | Day 1, line | Day 1, crossing | Day 1, his side | Day 2, line |
|---|---|---|---|---|
| A, *keep away* keyed on the box test (`keep`) | 35 | 35 | 29 | 9 |
| A, *keep away* keyed on the way she walks (`keepway`) | 9 | 9 | 3 | 8 |
| B, a naming thought at the time *not that way* was said (`name`) | 9 | 11 | 5 | 9 |
| C, none | 0 | 0 | 0 | 0 |

The three walkers are the gates' (record `feathery-sparrow`). The line walker follows the route's line, which walks at the dog walker. The crossing walker crosses her own street at the nearest crosswalk when his thought goes up, then comes back to the line. The his-side walker crosses his street and walks its far sidewalk. Day 2 has no dog walker thought, so its three walkers are one. `keepway` reads the probe's planned path, which is the line walker's own way; for the two other walkers it is not shown to be theirs, so their `keepway` counts are the variant's output and no more.

### A, *keep away* ("That cafe is noisy. I'd better keep away.")

**Keyed on the box test.** This is the item's shape as the ruling defines it, and the only key the game has.

- Day 1, line: 35 walks. On 9 the noise then lands (below). On 26 the line walker never gets it over the decay: 21 hear nothing, 5 are the leaf blower under the decay.
- **True or false by which side she walks.** On those same 26 seeds the his-side walker, who goes straight on across the box, is grazed by a flagged thing on every one: the cafe's 1.16 points on 14, the stall's 2.07 on 2, the leaf blower's 3.0 on 7 and 32.8 on 5 (28 things, two walks having two). The sorter decides at the first look and cannot know which walk follows.
- **It lands on the first lesson.** All 26 go up as she nears the first box, stand 1.1 s (the gates allow no *not that way* thought to stand under 2 s, and this is the same flash), and push the dog walker's *cross* thought 0.2 to 1.0 s later (0.9 s or more on 16).
- Counted under the row's own once-a-run count, the early bubble takes a later thought of the same row on 2 walks (seeds 121 and 1228, a leaf blower she does pass). Counted on its own (`keepown`), those two walks have two thoughts about a leaf blower.
- Day 2: 9 walks, one of them seed 147, where she hears nothing.
- **Verdict: set aside.** It speaks about a whole box the sorter deliberately does not read as her way, a second before the lesson it delays, and on the line it is wrong three times in four.

**Keyed on the way she walks.** The probe hands the sorter the walker's own waypoints; the game has no such reader.

- 9 walks on day 1 (148, 1001, 1099, 1130, 1163, 1196, 1217, 1265, 1288) and 8 on day 2 (26, 42, 1027, 1051, 1151, 1189, 1219, 1232). Seeds 1093 and 1158 stay silent: another thought holds the bubble.
- **The rim lights after it on all 17**, for a walker who holds the middle: 1.3 s after the thought goes up on 13, 1.0 s on 2, 0.5 s on 2. The walker's way moved 16 px to the far side reads 0.0 throughout, so a walker there would light no rim (a reading, not a walk).
- On seeds 1196 and 1288 the bubble is free only 0.6 s before the noise, and the thought cuts the thought that points her to the park (`way_to_park`) from 4.0 s to 1.1 s.
- Against the four ways a bubble is false (the cues skill's readings): the lesson is not false for the thing on the walker's line; the picture is the row's own; she can act in the time given on 15 of 17; no thought after it undoes it. It is true only of a walker on the middle of the sidewalk or nearer the thing; for one on the far lane or the other crosswalk it says to keep away from a noise she does not get.
- **Verdict: set aside, for the reason in the pick: it is a second meaning of the sentence.**

### B, a thought that names the thing and asks nothing

- At the time the old thought was said it speaks on 9 day-1 line walks and 9 day-2 walks (seed 147 among them). The rim lights 0.2 s after it goes up on 4 walks, 0.5 s on 2, 1.0 to 1.3 s on 11, and it stands its 4 s through the noise and after it.
- **It has no lesson.** Every case in the table of thoughts (`docs/EVENTS.md`, "What each thought teaches") pairs her name for the thing with what the player then knows or does. A sentence that stops at "That cafe is noisy." fills neither column, and a bubble that teaches nothing does not appear (inbox #2066 in velvet-kestrel).
- The two sentences that would give it one are both taken. "I'm not going that way." is the thought the box test removed, because the rim lighting on her undoes it. "…, but I can get by." is *fine, with room*, which olive-yak's audit took from the cafe tables and the market stall (record `olive-yak-velvet-beaver`: keeping it "brings back a thought that tells her a loud thing is fine to pass").
- **Verdict: nothing true to say that is not already ruled out.**

### C, none

- 19 line walks of 900 keep a rim that lights for 0.5 to 0.6 s with no thought before it, at 1.2 or 2.0 points on the middle of the sidewalk and up to 4.9 or 7.2 cutting the corner close.
- Nothing in the game changes. `docs/EVENTS.md` already says it ("where the noise lands on that box, keeping to the route is the way into it, the thought is not said and no other thought names the thing there"), and `tests/test_seen_things.gd` already holds it ("the same thing, its field reaching the box her route turns in, is named by no case").
- **A rim with no thought is allowed.** The rim answers "the meter is going up right now and nothing on screen says which of the things around her is doing it" (the cues skill, "A glow, not a field"). "No text says what a rim means" says how the rim is learned, by matching it with her thoughts unaided (inbox #2086 in merry-bison); it does not ask for a thought at every rim. The two-channel rule (inbox #1976 in dotted-heron) is met without one: that this thing is costing her now reaches the player as the rim on the thing and as the meter climbing.

## The pick: none, for the cafe tables and the market stall

1. **The game's own test already answers no.** Every thought about a noise is said by one test: the thing's top-of-beat noise at the middle of the lane of her sidewalk farthest from it (`FarSidewalk.farthest_lane_from()`), against the walking decay (`SeenThings._case_of()`, its first branch). Main raises no *keep away* or *cross* at this corner on any of the 19 walks, so at every look that reading is at most 6.0. The probe's moved way reading 0.0 agrees with it and is not it.
2. ***Keep away* would get a second meaning.** Everywhere else the sentence means even the far side of her sidewalk is loud (`docs/EVENTS.md`: "its noise reaches her way"). Keyed on the walker's line it would mean one lane of a corner is loud, which a step aside avoids completely. A cafe whose noise reaches only her near lane on a straight street gets no thought at all, since the audit took *fine, with room* from it; a box reader consistent with that speaks on none of the 19. Building the near-lane meaning in the same words is a decision about what the sentence means, and the player's rule decides it: the bubble would teach that a cafe a step away is as much to keep away from as the man shouting.
3. **The key that exists cannot be right.** Keyed on the box, the thought is true or false by which side she walks, flashes for 1.1 s, and delays the first lesson. The true key is not the game's to read: in a box a thing is sorted against the route's line (`RouteLine`), a computed line that nothing in play draws, which crosses the box where the noise does not reach (`tests/test_seen_things.gd`: the box is "read whole, never the route's line"). Where she walks inside a box is hers: both crosswalks and both lanes are on the route.
4. **It is the least important thing on the walk.** The player asks that the game judge which information matters most at each point and not tire the player with alerts (inbox #2040 in dappled-hawk). Here it is 1 to 2 points, 7 at most, against the 31 and 32 of the lessons on the same walk. A *keep away* the player can ignore at no visible cost teaches that *keep away* can be ignored, one bubble before the man shouting's. The review item sunny-tapir (play day 1 and 2 of the tutorial) already asks the player whether day 1's five thoughts in half a minute are too many.
5. **The player's note on warning ahead was read, and it does not carry this.** The tutorial is to say ahead of time which obstacles to avoid and which are harmless, so that the player need not fail to learn it (inbox #2045 in teal-gecko). On these walks no thought ever names the cafe, and the rim at the corner is its only appearance as a cost, so the note does bear on the corner. It is set aside here because the cost is too small to be the failure the note means to spare her. It applies in full to the leaf blower below.
6. **The rim is the cue for this, and it is allowed to stand alone** (C, above).
7. **Silence at the corner is how the walk already is.** Counted by the row (no thought of that row anywhere on the walk), things to avoid put noise over the decay on her 106 times on 92 of 450 day-1 line walks and 205 times on 166 of 450 day-2 walks: 311 in all, 17 of them this corner. Of the other 294, 234 are at least the cafe's 1.16 points and 126 are over the stall's 2.04; the leaf blower and, on day 2, the ice cream van carry most of them. Counted by the thing (no thought named that thing) it is 374, but 63 of those are a row whose thought was said about another thing of it, the man shouting 35 times (`probes/silent-grazes.js` prints both, row by row).

**What would overturn it.**

- **The game's far-lane test reading over the decay at such a corner.** Then the standing rule already says *keep away* or *cross*, and the question is why no bubble showed. For the two rows on the line walker the probe's stand-in for it, the walked way moved 16 px, reads 0.0 on all 19 with no margin (the edge of the 64 px reach). A wider field on either row, or a row of this reach allowed onto a box's ground, moves it.
- **It is already over for the leaf blower off the line.** On the crossing walker's 25 walks with a flagged leaf blower, her crossing moved 16 px away still reads 16.9 to 19.0 a second on 13 and 7.7 on 12. That is this condition met, for another row and another walker, and it is why the pick is scoped to the two rows. The his-side walker's moved readings are drawn from the line's path and not her own (on seeds 121, 1078, 1087, 1159 and 1164 she takes 32.8 points from a leaf blower whose moved reading is 0), so they prove nothing either way.
- **The player sees the flicker and reads it as unexplained.** A playtest note that a rim lit at a corner with no thought outweighs every measurement here.

## Proposed entry: the leaf blower beside the first junction, unannounced under the dog walker's thought

Not designed here; this is what was measured and what a design would have to settle. It serves the player's note that the tutorial warns ahead (inbox #2045 in teal-gecko).

**What happens.** On day 1 the dog walker's *cross* thought ("That dog is barking. I'll cross the street.") goes up as she nears the first junction, and stands 3 to 4 s. A leaf blower stands half a tile inside one of that junction's mouths on some seeds. The box test refuses it a thought, and the dog walker's thought holds the bubble anyway. A walker who leaves the line at the thought walks beside it.

| Walker | Walks with that leaf blower over the decay, of 450 | Points over the decay at the top of its beat (really added) |
|---|---|---|
| Line (walks at the dog walker) | 0 (heard under the decay on 5) | none |
| His side (crosses the dog walker's street, the walk the thought means) | 15 | 32.8 (25.6) on 5: seeds 121, 1078, 1087, 1159, 1164. 3.0 (3.3 to 4.9) on 10 |
| Crossing (crosses her own street, then returns to the line) | 25 | 29.3 (22.1 to 27.7) on 12; 15.8 (11.6) on 1; 3.4 (4.9 to 7.8) on 12 |

- On all 40 the leaf blower's noise begins while the dog walker's thought still stands, within three seconds of it going up, and no thought names that leaf blower. On three of the his-side walks (seeds 121, 1030, 1228) a later thought names another leaf blower.
- **Seed 40, the crossing walker's trail, read as the critique asked.** The thought goes up at 5.3 s with her at tile (65, 84). She walks 121 px to the stripes across her own street, lands on its far corner at 8.0 s, 48 px from a leaf blower in the mouth below it (over the decay 6.9 to 9.5 s, 29.3 points), then returns to the line and walks up the dog walker's sidewalk into him (9.1 to 10.6 s, 32.5 points). The his-side walker on the same seed goes straight on across the box on the stripes to the far sidewalk of his street and meets neither.
- **So the crossing walker is not a walker the lesson spares.** She takes the dog walker's own noise over the decay on 441 of 450 walks (median 32.5 points); the his-side walker on 1. Her 25 leaf blower walks show what waits across her own street, for a player who reads the thought as "cross the street I am on". The walks where the lesson is obeyed as meant and still costs her are the his-side walker's 15, five of them at the size of the walk's biggest lesson.
- **No corner thought reaches them.** With *keep away* keyed on the box (`keep`), the crossing walker's 25 get no leaf blower thought (the dog walker's holds the bubble), and 10 of the his-side walker's 15 get one that stands 1.1 s and ends as his thought goes up, 0.7 to 1.2 s before the noise.

**What a design would settle.** Whether the dog walker's *cross* may be said when the far side it sends her to is itself loud (`SeenThings._crossing_answers()` reads the far sidewalk abreast of the dog walker, not the box she crosses into); or whether a leaf blower may be placed in a mouth of the junction the first lesson crosses at; or which thought is said first. And which street the thought means, since the two walkers differ by that alone. The per-walk lines are the `GRAZE` and `CORNER` lines of `runs/d1-mid-instant-xh-diag-*`.

**The wider count it sits in.** Landings no thought named, on day 1: the leaf blower 74 on the line walker's walks (24 over 10 points), 153 on the crossing walker's (48) and 82 on the his-side walker's (30); 66, 138 and 60 of them on walks with no leaf blower thought at all. I counted these and did not sort their causes.

## If the pick is overturned: what the thought would be

- **It is a second meaning of the sentence, not a missing reader.** `keepway` asks whether the noise is over the decay anywhere on the line she walks: a near-lane test. The game's *keep away* is a far-lane test. Building it means deciding that *keep away* may also mean "one lane of it", which is the player's decision and not a builder's step.
- **"True on 17" is the line walker's.** On the two other walkers the variant spoke on 9 and 3 walks, and whether the path it read was theirs is not shown.
- **The row declares it.** Both rows keep `ThoughtSpec.to_avoid().crossed_for().fine_across()`; the corner thought needs one more declared answer on `ThoughtSpec`, set on the cafe tables and the market stall only, each with its `# **Thought**:` comment, and a row in `docs/EVENTS.md`'s table.
- **Where the condition is computed.** In `SeenThings._case_of()`, in the branch that today returns no case when the box test refuses the thought (simulation layer, `src/player/hints/`). It needs a value object for the ways through a junction box (entering edge to leaving edge, by either crosswalk, two lanes), derived once a look and handed to `SeenThings`. That is geometry, so the step is a structural one and takes the debate.
- **The gate it must meet.** Exactly the line walker's 9 and 8 walks, no thought standing under 2 s, the dog walker's *cross* on 449 line walks at its present seconds, no other walk of the `diag` runs changed, and the gates again at three places with two readers and three walkers.
- **Tests.** In `tests/test_seen_things.gd`, beside the box test's, three cases or more (the thing beside the corner square of a box the route changes side in; the same thing across the box from a corner the route turns at; the same thing with the declared answer taken off its row), and a suite for the new object.
- **Size.** About one structural step, comparable to olive-yak's "Not that way only where that way is open", for 17 walks at 1 to 2 points.

## Found outside the item (reported, not fixed)

1. **The leaf blower**, above, as a proposed entry. The review item sunny-tapir (`docs/review/2026-12-06-sunny-tapir.md`, which has the player meet "the leaf blower where the route turns off its street") is the nearest thing filed.
2. **The box test costs one true thought in 900 walks, and the record misstates two walks.** Day 2 seed 147 lost "I'm not going that way." about tables she never hears. On day 1 the same over-refusal touches 24 walks and costs nothing, since the dog walker's thought holds the bubble on each. The ruling accepted erring to silence and one walk does not reopen it. The record `olive-yak-tawny-walrus` says the eighteen walks, seed 147 among day 2's nine, get no thought while the noise still lands on her: that is false of 147, and two walks it does not count, day 1 seed 1093 and day 2 seed 1158, are grazed without ever having had the thought. A record is not rewritten; the curly-llama record states the correction (17 of the shape, 19 grazed).
3. **olive-yak's committed gate runs are of 62897a18c, and cannot be rerun or compared as written.** Against today's `diag` runs, 419 of the 450 day-1 line walks under `docs/evidence/olive-yak-not-that-way-open-2026-12-09/gates/ruling-1001/` say other thoughts and none is identical (the man shouting's "between the bursts" case is gone, and most thoughts end 0.1 s off). The stall's "we're fine" standing 3.8 s or more, held at 407 in the record, reads 325 on main, because 98 walks now stand 3.7 s: a gate that reads as failed with no real change. The folder's README names `tests/probes/dotted_hare_glow_cross.gd` and `GLOW_` variables; the probe is `tests/probes/walk_thoughts_by_seed.gd` with `WALK_` variables, and the README names no commit. As evidence of its own step it stands. As a baseline today it does not, though the item tells the design to count against it; this design counted against its own `diag` runs. Whether the README and the 3.8 s threshold are fixed is the orchestrator's call.

## What "none" asks of the orchestrator

- No change under `src/`, `tests/` or `docs/EVENTS.md`: each already says the corner is silent.
- The entry closes with a record under `docs/decisions/` holding the corner's table, the three candidates and why each was set aside, the reading under "For the player" named open to the player's overturn, what would overturn the pick, the correction to `olive-yak-tawny-walrus`, and that its runs are of 648fb22c4 where olive-yak's are of 62897a18c. The probes are copied under `docs/evidence/` as the lighter path says.
- The proposed entry is filed, named in the record as the reason the corner is the small question.
- The scratch worktree `.claude/worktrees/curly-llama` holds the experiment patch uncommitted on `design-curly-llama`; nothing in it is to be committed.

## What was not measured

- **The game's far-lane reading at the corner.** Nothing prints it; it is known only to be at most 6.0 at every look, from main raising no thought.
- **The two other walkers' own ways.** Their moved readings and their `keepway` counts read the probe's planned path, which is their own on the crossing leg (seed 40) and the line's elsewhere (the his-side walker on seed 121).
- **The one-second reader, and the full 450 at the wall and the curb.** The wall and curb were run on the line walker's flagged seeds only (39 on day 1, 10 on day 2), where they equal the middle.
- **The variants on unflagged seeds.** Each variant differs from main only inside the branch the flag marks, so a walk with no flagged thing cannot change; this is by construction, not by a run.
- **A walker who sidesteps or takes the other crosswalk.** None exists in the probe.
- **The crowd** (off, as on the gates), and **days after 2**, where there is no route line.

## Evidence a reviewer reruns

- `probes/RERUN.txt`: the patch, the variants, every run kept and the counting commands.
- The table of the corner: `node corner-count.js corners runs/d1-mid-instant-line-diag-1*.txt.gz runs/d2-mid-instant-line-diag-1*.txt.gz`.
- A candidate's walks: `node gate-compare.js 1 LINE runs/d1-mid-instant-line-diag-1*.txt.gz -- runs/d1-mid-instant-line-keep-flagged.txt.gz` (and `keepown`, `keepway`, `name`; `xh` for the two other walkers; `d2` for day 2).
- The silent landings, by the thing and by the row: `node silent-grazes.js 1 LINE runs/d1-mid-instant-line-diag-1*.txt.gz` (`silent` is the count by the thing; each row's `rowSilentAllWalk` is its count by the row, and the by-row total is their sum; `CROSSING` and `HIS` on the `xh` files).
- The leaf blower's table: `node corner-count.js corners runs/d1-mid-instant-xh-diag-1*.txt.gz`, the `leaf_blower` rows; seed 40's trail is the `DOGTHOUGHT`, `REACH`, `HISCROSS`, `GRAZE` and `CORNER` lines of `runs/d1-mid-instant-xh-diag-1-150.txt.gz`.
- One run from scratch: apply `probes/experiments-curly-llama.patch` to 648fb22c4 and `./chain.sh <worktree> diag 1 LINE check "" "" 148,1001,1163`.

## Revised after the critique

Each point of `critique.md`, adopted or set aside.

1. **Scope the pick to the two rows; the leaf blower is the open part.** Adopted: the answer, the pick's heading and the proposed entry.
2. **The far-lane 0.0 is the probe's moved way, not the game's test.** Adopted: the table says what the moved rows are, pick reason 1 rests on the game's own test declining, and "What was not measured" says the reading itself is not printed.
3. **0.0 has no margin.** Adopted: 48 + 16 is the whole 64 px reach.
4. **"0.0 on every walk" is false off the line; the overturn condition is met for the leaf blower.** Adopted, with the critic's caveat on the his-side walker's lanes stated.
5. **"1.2 or 2.0 points" is the middle, not the worst.** Adopted: up to 4.9 and 7.2 cutting the corner close, in the answer, candidate C and the reading.
6. **Silent landings counted by the row: 311, not 374.** Adopted; both counts are given and the comparison uses the by-row one (234 and 126 of the other 294).
7. **A rim with no thought, against the cues rules.** Adopted: checked under candidate C.
8. **"False three times in four" is the line walker's.** Adopted: "true or false by which side she walks", with the his-side walker's grazes on the same 26 seeds.
9. **The teal-gecko note cuts both ways.** Adopted: reason 5 says it was read, why it is set aside for the corner, and that it applies to the leaf blower.
10. **The walker's-own-way thought is a second meaning, and its size.** Adopted: pick reason 2 and the opening of "If the pick is overturned".
11. **The leaf blower: 29.3 and 32.8 points, the box-test flag, the seed-40 check.** Adopted with one correction from the check. The critique calls the 40 walks obeying walks. The seed-40 trail and the record `feathery-sparrow` show the crossing walker crosses her own street and returns to the line, taking the dog walker's noise on 441 of 450 walks, so only the his-side walker's 15 are the lesson obeyed as meant: 5 at 32.8 points and 10 at 3.0. The crossing walker's 25 are kept in the table as what they are.
12. **Seed 147 and the record's sentence.** Adopted: finding 2 names the sentence and the three seeds.
13. **The stale gate runs.** Adopted: finding 3 has both commits, the 325 against 407, and the README's removed probe.
14. **The fork is answered by the player's words.** Adopted: the fork is dropped and the reading stated below.

## For the player

**No fork.** The one question this design could put, whether she should think "I'd better keep away" at this corner, is read from the player's recorded words and not put back to them.

- **The words.** For every possible bubble, think what it would teach the player and how; one that teaches nothing or a wrong lesson does not appear or is changed to make sense (inbox #2066 in velvet-kestrel, its second statement). Take care not to shower the player with information, judge which information matters most at each point, and avoid alert fatigue (inbox #2040 in dappled-hawk).
- **The reading** (mine, open to the player's overturn): no thought is said where the tutorial's route changes sidewalk at a junction and a cafe or a market stall stands just inside the side street beside her crossing. A *keep away* there would teach that a cafe a step away is as much to keep away from as the man shouting, in the words that everywhere else mean even the far side of her sidewalk is loud; the cost is about 1 to 2 points of the baby's excitement meter on the middle of the sidewalk and up to about 7 cutting the corner close; and it is the least important thing to say on that walk.
- **Searched before writing it:** `docs/playtests/` for the cafe tables, a corner beside a thought, a bubble or a rim, and a rim or halo with no thought. No statement of the player's speaks of this corner; the two places that put cafe tables beside a crossing are an assistant's context text on other matters.
- **What the player may want to know instead** is the proposed entry: a leaf blower by the first junction that costs up to about 30 points just after the dog walker's thought, with no thought of its own. That is filed as work, not asked as a question.
