# The dog walker's send where she really walks: a change to the signed plan (feathery-sparrow, PR #2072)

Drafted by Fable from the two designs (`design-fable.md`, `plan-opus.md`) and the two round-1 critiques (`discussion/r1-fable.md`, `discussion/r1-opus.md`), for Opus to sign. It changes the signed plan `.claude/briefs/designs/dog-walker-stall-rethink/plan.md` (called "the signed plan" here) for the builder of branch `game-dog-walker-after-stall`. Evidence: `fable-probes/` and `probe-opus/` beside this file; no probe was run for this draft. The player's words it rests on: gentle-owl #1253 (the order of day 1's lessons), inbox #2066 in velvet-kestrel (every thought teaches one true lesson), olive-hedgehog #598 (nothing appears in her view). Settled by the orchestrator and untouched: day 2 takes option (a); a runner may meet him on his street.

Words used here. **The mark**: the point seven tiles short of the end of the market stall's street where lesson (3)'s dog walker is sent (`EventDirector.LESSON_WALKER_SEND_TILES`). **The far end**: the end of his street she has still to come to, where his way toward her begins (`TutorialRoute.way_toward_her_along()`, its first point). **Down-the-screen layouts**: the 222 of the 450 gate seeds (1 to 150, 1000 to 1299) on which his street runs down the screen from the corner and she walks the sidewalk on its side; on the other 228 his drawing clears her view by 68 px or more: 224 **up-the-screen** layouts, and 4 where his street runs down the screen and she walks the sidewalk across from it. **Aside**: her place across her sidewalk on the stall's street, in px from its middle toward his street (the wall side); she has 18 px either way (a 64 px sidewalk, a 14 px body). The probe, its three walkers, "reader" and "over the decay" are the signed plan's.

## The corrected cause

The record's departure 3 says the game's view is wider than the probe's. It is not: across her heading the two agree to 0.03 px, with the same 9.6 px margin (`fable-probes/senddiag-*.txt`, `probe-opus/viewdiag-*.txt`). The dog walker is drawn 82.25 px above his feet (`EventFootprints.footprint_of()`, the danger caret) and 14.5 px below. On the down-the-screen layouts that drawing, at the far end, clears the bottom of her view by 0.15 px when she walks the exact middle of her sidewalk, which only the probe does. The game's scripted walks are 3 px aside: the drawing is 3 px in view, the search for a place out of her sight (`PendingWarning.furthest_out_of_sight_along()`) answers nothing because its first point is in view, and the send is refused every 0.2 s until she has turned onto his street. On the up-the-screen layouts the clearance is 68 px, which is why the three failing game runs are one kind of city.

Measured on the branch, 450 seeds, the line walker 3 or 4 px aside (`probe-opus/C1-shift3-line-*`, `fable-probes/base-lat4-line-*`): all 222 are sent late (217 at 7.9 s, 5 at 8.1 s, against 4.7 s), and his thought is *keep away* in place of *cross* on 17 walks at 3 px and 30 at 4 px, against 3 on the middle. A runner is refused even on the middle: his margin is about 13 px.

## The change to part (a): where he is created

The mark, the retry and the out-of-sight test stay. **Going to the park, his way is searched from the junction corner past the far end, toward her, in 4 px steps.**

- `src/routes/tutorial_route.gd`: a new answer beside `way_toward_her_along()`: the point his way may be searched from, the middle of the sidewalk tile on the far side of the junction corner past the far end, two tiles on along the same row; `Vector2.INF` for a crossing, a route too short, or ground there that is not sidewalk. **Picked over a constant in the director** (each planner conceded this to the other in round 1): two tiles is the corner's depth, a fact of the route's ground, and a number in the director would restate the city's geometry and go stale in silence. That the ground is his and open there on every layout is measured (`probe-opus/runA-line-viewdiag-*`, every `VIEWDIAG2` line at the mark).
- `src/events/simulation/event_director.gd`, `_down_the_lessons_street()`: not homeward, one call of `furthest_out_of_sight_along()` from that point toward her with a step of 4 px (a new constant; the step is given at this call only, the function's half tile stays for its other callers). Where the route gives no point or the search answers nothing from it, the search runs from the far end as today. The walk home is unchanged. The function's comment, the comment on `LESSON_WALKER_SEND_TILES` and the sentence of `docs/EVENTS.md` on where the first dog walker is created ("from its far end or from the edge of her view") say "from the corner past its far end".
- **Why 4 px and not the half tile.** On the half tile his start sits on a 16 px grid while the view's edge moves with her, so his thought moves with her place: on the up-the-screen walks 1.2 s after the send on the middle, 1.3 s at 3 px to the curb side, 1.4 s at 9 px and 1.6 s at 4 px to the wall side (`runA`, `C1`, `exp-b1-s16-lat9-*`, `base-lat4-line-*`), which takes his thought out of the 0.3 s after the stall's comes down on 119 of them. At 4 px it is 1.2 s at 0, 18 and -18 px. On the down-the-screen walks it is 1.9 s at 0 and 4 px and 2.0 s at 18 px either way.
- **On the middle nothing moves**, by the numbers: an up-the-screen start is 64 px inside the far end with 67.95 px of clearance, so the next 4 px point is 0.05 px in view and the start is the same px; a down-the-screen start is the far end as before. Gate M below holds this over 450 seeds.

Measured with the search from one tile past the far end at 4 px (`fable-probes/exp-b1-s4-*`; two tiles is the same on seeds 1 to 30, `exp-b2-*`): at 18 px aside over 450 seeds, his-street walker with a second, 440 sent at the mark, the ten late ones the list below; *cross* on 449; the stall's thought 3.8 s or more on 406 of 429; his thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's coming down 206 / 107 / 116 (the signed plan: 206 / 110 / 112). In the windowed game with Opus's variant (`probe-opus/game-beyond8-*`): seeds 5152, 71717 and 5165 sent on the first try at the mark, *cross* at 7.5 to 7.6 s, where the branch says *keep away* at 9.2 s.

## Tests, each with its mutation

- `tests/test_tutorial_route.gd`: the new point is on the row of `way_toward_her_along()`, two tiles past its far end, on sidewalk, on the suite's seeds; nothing for a crossing. Mutations: it answers the far end; it answers one tile past.
- `tests/test_event_director.gd`, with its route double, beside the three cases of the far end, the view's edge and the seven tiles, which stay:
  1. *His drawing at the far end 3 px in her view*: sent on the first ask at the mark, everything he draws out of her view. Mutation: the search from the far end; nothing is sent.
  2. *A runner*: the same with the view's margin at running speed (about 13 px, `VisibleView.margin_after()` at 168 px a second). Mutation: the same.
  3. *A step toward the wall at the mark*: the same with the view 32 px further down the screen (her camera's lead foreshortened, 46 px by 0.7). Mutation: as case 1. One tile would not reach here, which the route's test holds.
  4. *The edge is found to the step*: with her moved a px at a time across her 36 px of room, his drawing stays within 4 px of the view's edge. Mutation: the half-tile step.
  5. *The route gives no point*: he is sent from the far end where it is out of her sight, as today. Mutation: no fallback.
- `tests/tutorial_walk_rig.gd`: `walk()` takes her place aside on the stall's street. `tests/test_tutorial_dog_walkers.gd` walks the 24 seeds once more at 18 px, walking only, and holds what it holds today: he is in her view before she is on his street. Mutation: the director's search from the far end; it fails on 5152, 71717 and 5165 among others. The runner is held by case 2, since the suite cannot tell a late send from one on time for her.
- `tests/test_no_pop_in.gd`: where it walks the lesson's send, it gains a start past the far end.

## The probe (`tests/probes/dotted_hare_glow_cross.gd`)

- **`GLOW_ASIDE=<px>`**: her place aside, toward his street (never a screen direction), on the stall's street only, from the point after the one she lands on from her first crossing, the corner she steps across his street from moved with her. `fable-probes/experiments.patch` has this rule (as `GLOW_LATERAL`). The corner left behind is an artifact: 14 of 14 up-the-screen readers over the decay (`fable-probes/corner-not-moved/`).
- **`DOGSENT`** gains: the tries refused since the mark; which test refused the last (the view, or the room test `clear_to_send()`); by how many px his drawing at the far end clears her view at the mark (negative: in view); how far past the far end he is created. **`DOGSENTSUMMARY`** names every walk sent more than 0.3 s after the mark.
- **The rig's camera is not corrected in this PR** (Fable conceded Opus's camera suite while Opus withdrew it; this is the pick). The rig's camera (`FollowCamera` in `tests/tutorial_walk_rig.gd`) stands 34 px ahead of her at a steady walk, the windowed game's 28 px (`probe-opus/viewdiag-game-5152.txt`, every try), the headless game's 46 px (`fable-probes/senddiag-game-headless-5152.txt`). The reasons: this send and his first sight are decided across her heading, where all three agree; correcting it here would move every gate for a second cause and move three suites and six probes that walk the rig; and the branch's gates were measured on the rig as it is, so gate M can compare line for line. **What it costs, said plainly:** along her heading the probe sees a thing 6 px, about 0.07 s of her walk, before a player does, so a sight time a gate reads is early by that much. 18 px of lead (windowed against headless) moved his thought by at most 0.1 s. The record states the three numbers, and the orchestrator files the note "the test rig's camera leads her 6 px more than the windowed game's" as work of its own, with Opus's suite design (`plan-opus.md`, part (1)) as its start.

## Gates (they replace nothing in the signed plan; they add places and name the seeds)

**A limit is a list of seeds. A seed outside its list fails the gate**, and is explained before merging; a listed seed that passes is no failure. The lists:
- **Late** (sent more than 0.3 s after the mark): 27, 1108, 1129, 1142, 1179, 1197, 1210, 1252, 1266, 1279, each refused by the room test (read on 27, 1108, 1129, 1266, 1279: `fable-probes/diag-*`). **Refused by the view: no seed, at any place.**
- **His thought not *cross***: on the middle 27, 1133, 1266; aside those and 1129, 1279.
- **The one-second reader over the decay**, each crossing walker: on the middle the signed plan's eight (1108, 1129, 1142, 1179, 1197, 1210, 1252, 1279); aside those and 44, 1133, 1266. On 44 and 1133 he is sent on time and another thought holds his back 0.5 s (44 does it on the branch too, `base-lat18-his-seed-44.txt`); 1266 is a late send whose thought on the middle is the guard's *keep away*. They go to step 3.

**Runs.** One Godot at a time, each seed range apart.
- **Middle (0 px):** every gate of the signed plan, 1 to 10, with its limits and the lists above: three walkers, instant and with a second, 450 seeds; gate 8 (day 2) once, which must not move from 419 of 450.
- **Gate M, the middle is unchanged:** the line walker's `DOGSENT` lines (time, tiles; the new fields apart) and `SHOWS` lines (each thought, its case and its seconds) are the same on all 450 seeds as in the branch's `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/gates/day1-instant.txt`. Any seed that differs is named. If an up-the-screen walk's thought moves, the builder stops and reports; the step is not put back to a half tile, whose cost off the middle is measured above.
- **Wall side (18 px):** the same runs as the middle bar day 2. Gate 1's zeros; *cross* at least 440 and the list; the stall's thought 3.8 s or more on at least 400 walks, every other walk named with the thought that cut it; the reader's list; gate 4a's five seeds pass; gate 3b and the count of the stall's thought reported; gates 5, 6 and 7 at the signed plan's limits (not measured there by either planner).
- **Curb side (-18 px)** (Opus holds it; Fable ran it on seeds 1 to 30 only): the three walkers with a second, 450 seeds, the wall side's gates and lists. The view only clears further there, so what it can show is a thought's order, as on seed 44.
- **Gate S, the send does not depend on her place:** at each of the three places his thought's delay after the send is 1.2 s on the up-the-screen walks and 1.9 to 2.0 s on the down-the-screen walks, within 0.1 s, on every walk sent at the mark; a walk outside that is named with the thought that held his back (44 and 1133 at 18 px, one walk on the middle).
- **The game's three seeds at 4 px** (5152, 71717, 5165), to set beside the game runs: sent at 4.7 s, *cross* at 6.6 s (`exp-b1-s4-lat4-game-seeds.txt`).
- **The twelve game runs, windowed** (`tools/shot.sh`, the signed plan's walks), before and after, every thought-bubble line and the `ahead dog_walker` line of the run log. Day 1: on 5152, 71717 and 5165 he is sent with her on the mark's tile and his thought is *cross* at about 7.5 s, never *keep away*; 4400, 4431 and 71808 as now. Day 2: no line changes. A headless run does not count: its camera is the steady one.
- **Gates 9 and 10** as signed, with the cases above.

## Printed once and reported, not built

A temporary print in `_down_the_lessons_street()`, not committed, through `Rig.walk()` on the 24 suite seeds; its output goes to the evidence folder.
- **The walk home's dog walker.** He is created at the other end of his street by the same test, and his drawing then points at her on the up-the-screen layouts; if her row home is the sidewalk next to that end the clearance computes to the same 0.15 px. Printed at the first homeward try, on the middle and 18 px toward his street on the street she comes home along: the tries refused by the view and the clearance. **Any refusal by the view: the builder stops and reports to the orchestrator**; the mirrored search is small, but where she then meets him is not designed here. A clearance under 22 px (her 18 px and the 4 px more of a runner's margin) with no refusal is reported as a finding.
- **A runner**, going to the park, on the middle and at 18 px: tries refused by the view, which must be none.

## The record and the documents

- `docs/decisions/2026-12-08-feathery-sparrow.md`: departure 3 is rewritten to "The corrected cause" above, with the three camera leads; the gates' table gains the places and the lists. The evidence README's sentence that the game runs differ from the probe goes, and `gates/` gains the wall and curb files, the two prints and the game runs' `ahead` lines.
- The signed plan: part (a) gains this search; "Gates" gains the places, the lists, M and S; fork 3 (the refused sends, accepted and named) names all ten; "What was not measured" gains the list below. The review item is unchanged.

## Not measured

Two tiles over 450 seeds (one tile is; the two agree on 30); the curb side, the her-street walker and the instant walkers off the middle; the windowed game with the 4 px step (Opus's three runs used a quarter tile); the walk home; a runner in the probe; any sight along her heading in the player's camera (the 6 px above).

## Forks that do not block, with the pick

1. **The camera**: noted and filed, not corrected here (above). The other answer is Opus's suite as its own commit before the send, with seeds 1 to 30 run before and after it.
2. **The point past the far end**: the route's answer, not a director constant (above).
3. **The curb side's size**: the three walkers with a second over 450 seeds; the other answer is seeds 1 to 30, reported.
4. **Seeds 44 and 1133 aside**: named and left to step 3.

Nothing here overturns the player's words, so nothing goes to the board.

Drafted: Fable, 2026-12-08. Opus's signature below, with any line it strikes.


Signed: Opus, 2026-12-08, with four amendments, which are part of the plan:

1. **A seed outside its list at a place neither planner measured over 450 seeds stops the builder.** That is the curb side, and gates 5, 6 and 7 at the wall side. The builder reports such a seed to the orchestrator for the planners and does not explain it and merge. The lists there are borrowed from the wall side and the middle, so they are expectations, not measurements. At the middle and at the wall side's measured gates the rule stays as drafted.
2. **Director case 3 uses a lead the game can reach at the mark, not 32 px.** With 18 px of room she crosses to the wall in about 0.2 s at walking speed. In that time the look-ahead eases to about 15 px down the screen (`Stroller.CAMERA_LOOK_AHEAD` 46 px times `OBLIQUE_Y` 0.7, eased at `CAMERA_LOOK_AHEAD_EASE` 3 a second). The case computes that from the constants and adds the 18 px. A view 32 px down holds a state the game cannot reach (**writing-tests**). Two tiles past the far end still stands: the route's ground, and the runner's margin on top.
3. **Gate S names its "one walk on the middle"** with the thought that held his back, as it names 44 and 1133.
4. **"A runner is refused even on the middle" is computed**, from `VisibleView.margin_after()` at 168 px a second, not measured. The runner print and director case 2 are what measure it.

The rest is signed as drafted: the rig's camera noted and filed, not corrected here (0.07 s along her heading, deciding nothing in this send); the point past the far end answered by `TutorialRoute`, not a director constant; gate M (on the middle the start falls on the same px by arithmetic: two tiles is 64 px, 16 steps of 4); and director cases 1, 2, 4 and 5 with their mutations.
