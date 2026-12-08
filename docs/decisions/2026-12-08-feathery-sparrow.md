# feathery-sparrow — The dog walker no longer lands her at the market stall · 2026-12-08

Entry: "The sidewalk-is-blocked thought sends her back over the street she crossed for the dog walker". Step 2 of the joint plan of the record olive-yak, as the planners Fable and Opus signed it (`docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/plan/plan.md`, with `plan-opus.md`, `design-fable.md` and `discussion/` beside it). Evidence: `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/`. The player's words: inbox #2066 in velvet-kestrel; the tutorial's lessons and their order are the player's and are kept (gentle-owl #1253).

## The reading of the player's words, open to overturn

Inbox #2066 in velvet-kestrel asks that a thought bubble that teaches nothing, or something wrong, not appear or be altered. The reading: after she crosses at the crosswalk for the dog walker, two thoughts in a row that ask opposite things teach that the first was wrong; the dog walker's *cross* goes up late enough that a player who follows the drawn line walks into his noise before she can act, which teaches that obeying did not help. Under this reading the dog walker's thought is **altered, not left and not removed**: removing it drops lesson (3), which the player's order of lessons keeps (gentle-owl #1253). The alteration is the entry's next item (below), not this change.

## What is built (the plan's parts)

- **(a) The send.** Lesson (3)'s dog walker is sent, going to the park, once she is seven tiles short of the end of lesson (2)'s street, the market stall's (`EventDirector.LESSON_WALKER_SEND_TILES`, counted along her route by `TutorialRoute.steps_short_of()`), so his *cross* goes up as the stall's *fine, far* comes down. Homeward it is as before.
- **The "ahead" rule.** A thing on the sidewalk the route's line leads along, more than a tile on, counts as ahead of her before she has turned to face it (`SeenThings._is_ahead()`), or his thought could not go up until she had turned the corner.
- **(b) The guard** (`FarSidewalk.is_a_way_across()`): no cross thought points toward a sidewalk a thing in her sight is loud on.
- **(d)** A thought she obeyed stays spent: `HintWatch._end_early()` refunds the ledger's show and no longer gives it back to its watcher.
- **(e)** The cross-street thought looks only as far as her way goes on along her street, cut at the first piece of the route's line that turns off it (cosine 0.7, `HerWay.until_it_turns_off()`), so a delivery van on the next street still says cross for lesson (4) and does not shut this street. Its unit test uses lesson (4)'s van; the 0.9 cut is the mutation that silences it.
- **(f)** A *not that way* thought rests after another thought (`SeenThingWatcher.rests_after_another()`), and a resting thought does not replace a standing *not that way*.
- **(g)** A thought that asks a move and does not rest takes the place of a standing *not that way* at once (`HintWatcher.stands_asking_no_move()`).
- **(h)** The pacer rule: the man shouting, who paces and shouts in bursts, is *between* wherever he stands in his pace (`EventInstance.paces_a_beat()`).

Every unit test fails under its mutation (the builder's transcript lists each).

## What was measured (450 seeds, day 1: 1 to 150 and 1000 to 1299, each range apart)

Gates of the plan against the final build; the three walkers are the plan's (`LINE` follows the route's line, `CROSSING` crosses her own street at the nearest crosswalk when his thought goes up, `HIS` crosses his).

| Gate | Limit | Measured |
|---|---|---|
| 1 Back over the street she crossed | 0 | 0 |
| 1 The stall is the first asker after the crossing | 0 | 0 (it is a second asker beside a van or scaffolding on 7 walks) |
| 1 *keep away* straight after his *cross* | 0 | 0 |
| 1 A sidewalk-is-blocked thought before his | at most 5 | 0 |
| 1 Frames holding two texts | 0 | 0 |
| 2 His *cross* said | at least 440 | 447 (the three others, seeds 27, 1133, 1266, are his *keep away* in its place: a true refusal by the guard) |
| 3 The stall's "we're fine" | 428 | 428 |
| 3a The stall's thought stands 3.8 s or more | at least 400 | 407 |
| 3b His thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's coming down | reported | 206 / 207 / 15 (the plan's table has 206 / 110 / 112 for the planners' build) |
| 4 One-second reader over the decay | at most 8, the plan's eight seeds | 8 on both crossing walkers: 1108, 1129, 1142, 1179, 1197, 1210, 1252, 1279 |
| 4 Instant, his street / her street | at most 2 / 6 | 2 / 6 |
| 4a Seeds 2, 17, 18, 82, 134 pass the one-second reader | pass | pass |
| 5 The man shouting *keep away* | 0 | 0 on every walk (his *cross* on 1 to 4, *not that way* on 5 to 14, by walker) |
| 6 A *not that way* under 0.5 s after his thought, line walks | at most 3 | 0 |
| 7 A *not that way* standing under a second before his thought | counted | 24 of 450 walks |
| 8 Day 2: the crash's *not that way* | not below main | **412 of 450 against main's 421: a miss of 9 walks** |

Gate 4b (his-street walker, the line-following reader's reading time; reported, no limit until the next item): over the decay on 8 of 450 at 1.25 s, on every landed walk (443) at 1.5 s and (445) at 2.0 s, and on 225 of 447 for the reader who stands for 2 s (`GLOW_STAND=1 GLOW_REACT=2.0`). The seeds are in the files under `gates/`.

## Where the build misses or departs from the plan, each for the planners

1. **Day 2, gate 8: 412 against 421.** The nine walks main says the crash's *not that way* on and this build does not are seeds 56, 148, 1059, 1121, 1136, 1143, 1170, 1275 and 1286. On each, another thought came down 1.0 s before the crash's would go up, and part (f)'s two-second rest holds the crash's until the food cart's *fine, with room* (a harmless thought, which also rests) is offered in the same second and wins; the crash's moment is then past. The plan's own measure of the build without (g) was 54 of 60 on seeds 1 to 30; this is its day-2 cost at 450. Choices: accept 9 of 450 (2%); rest only after the dog walker's *cross* rather than after any thought; or rank the crash above the food cart's. Nothing is built; the plan said to stop and report.
2. **`tests/test_tutorial_dog_walkers.gd`, gate 9.** The plan said the suite stays green. It does not: the suite's assertion that his first sight comes before she is short of his junction box failed on 22 checks, walking and running alike. The plan said the sunny-tapir probe under the new send was not measured; measured, he comes into whole view with her 23 px from the box (seeds 4400, 4431, 4462, 4493, 5191) or in it (4524, 4555, 5152, 5165, 5178) and the lead to his nearest approach is 1.4 to 1.6 s against 3.0 to 4.1 s before (`sunny-tapir-dog-walker-after.txt` in the evidence folder is the probe's output). The suite now asserts "before she is on his street", which holds for walking on every seed, and does not hold a runner to it, who fails it on 11 seeds: a seven-tile count is a runner's little more than half the time, and a runner is in sight 3 tiles into his street. The run is not held to the box. The planners decide whether a runner should be.
3. **The game's own twelve runs differ from the probe's on day 1.** On seeds 5152, 71717 and 5165 (the three where the route goes on along the stall's street) the dog walker is created at about 8.5 s, when she is nearly on his street, and his thought is *keep away* at 9.2 to 9.3 s; the plan expected none of his *keep away*. The probe sends him at 4.7 s on the same seeds. The cause is not measured: the game has a neighbor, a crowd and physics the probe has not. On seed 5152 a sidewalk-is-blocked thought goes up at 1.3 s, 0.13 s after the stall's *not that way*, and replaces it by (g), so lesson (2)'s thought stands 0.13 s. `game-runs-before.txt` and `game-runs-after.txt` in the evidence folder hold all twelve runs; day 2's seed 5165 shows the same loss as gate 8 (the crash's thought is the food cart's).
4. **(f) and (g) read.** A resting *not that way* winner still waits its second (the measured patch); the plan's "a resting thought never replaces a standing *not that way*" could be read as: never, even when its rest is over. The build follows the measured patch.

The probe's walkers have no physics, no crowd and no neighbor; a player who walks the route finds what the game's twelve runs found, not only what the probe counts.

## What happens next

The entry stays open with one item, in its todo file: his thought gives a player who follows the line time to act (gate: the 1.5 s line-follower and the 2 s standing reader over the decay on at most 5 of 450). Candidates in order: his thought at his first partial sight; the dog's stop with the send moved; the cloud pointing at the crosswalk straight ahead.
