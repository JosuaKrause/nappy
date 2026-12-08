# The dog walker no longer lands her at the market stall: the joint plan (feathery-sparrow; step 2 of the olive-yak plan)

Written by Fable from the two round-1 critiques (`discussion/r1-fable.md`, `discussion/r1-opus.md`), for Opus to sign. Branch `game-dog-walker-after-stall`, draft PR #2072. The player's words: inbox #2066 in velvet-kestrel (every thought teaches one true lesson), inbox #2040 in dappled-hawk (not too much at once), gentle-owl #1253 (the order of day 1's lessons), merry-wombat #1841 (no aid only the tutorial has). Evidence of this round: `fable-probes/r2/` beside this file; of the rounds before, `fable-probes/`, `fable-probes/r1/` and `probe-opus/`. Amended to meet the five conditions of `discussion/r2-opus.md`; that round's evidence is `fable-probes/r3/`.

Three names in this plan are mine, made for the debate and found nowhere in the repo: **the "ahead" rule**, **the pacer rule** and **the wait rule**. Each is said in full where it is first used. The probe is `tests/probes/dotted_hare_glow_cross.gd`; its three walkers are the **line walker** (`LINE`, walks the route's line past him), the **her-street walker** (`CROSSING`, crosses the street she is on at its nearest crosswalk when his thought goes up) and the **his-street walker** (`HIS`, added in round 1: crosses the dog walker's own street at the corner). A **reader** is a walker who walks on along the route's line for a stated time after his thought goes up and only then crosses (`GLOW_REACT`). "Over the decay" means his noise on her, at the top of its beat, is above what walking sheds (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a second) at some tick between his thought and her landing on the far sidewalk (the probe's `REACHPEAK` line).

## What is built, in one paragraph

Day 1's lessons keep their order and their places (gentle-owl #1253): the market stall of lesson (2) mid-street across from her line, the dog walker of lesson (3) coming down the line's sidewalk of the next street. What changes is when he is sent and what the thoughts around his do. He is sent when she is seven tiles short of the end of the stall's street, so his thought ("That's loud. Let's cross at the crosswalk.") goes up as the stall's ("Loud, but across the street. We're fine.") comes down, 73 or 137 px before the corner his street begins at, with the crosswalk over his street straight ahead of her. A thing on the sidewalk her line leads along counts as ahead of her before she has turned to face it (the "ahead" rule), or his thought could not go up until she had turned the corner toward him. A cross thought never sends her onto a loud sidewalk (the guard, as built on the branch). A thought she obeyed stays said. The sidewalk-is-blocked thought looks only as far as her way goes on along her street. A *not that way* thought ("That's loud. Let's not go that way.") rests after another thought and gives way at once to one that asks a move. The man shouting on the last street, who paces eight tiles and shouts in bursts, is told by his beat ("Loud in bursts. Let's pass between them.") wherever in his pace he stands (the pacer rule).

## The three points, settled

**(1) A *not that way* standing in front of his thought: his thought takes its place at once. Pick: Opus's proposal, in step 2; olive-yak step 3(b) then removes the flash it leaves.**
The fault: on 5 of 148 walks (seeds 2, 17, 18, 82, 134) a *not that way* about cafe tables or a leaf blower beyond a sealed street takes the stall's thought's place, and his *cross* has to wait out `HintWatch.STAND_SECONDS` (1.0 s, the time a lower thought must have stood before a higher one may replace it); it goes up 0.8 s late and the one-second reader walks into his noise.
- **Opus's proposal** (a standing thought that asks no move gives way at once to one that asks a move; runs `t7-p1-*`): the failures go from 3 of 29 to 0 on seeds 1 to 30 and to 0 on all 5 named seeds. The *not that way* still goes up and stands 0.3 s (four seeds) or 0.7 s (one) before his thought replaces it; a show replaced that early is refunded and given back, as today.
- **The wait rule** (my third option: a thought that rests after another never takes a standing thought's place; runs `t7-n1-*`): 0 failures and no flash on day 1, and **rejected on day 2**, where it loses the day's own lesson: the crash in the route's mouth says *not that way* on 54 of 60 walks without the rule and on 0 of 60 with it (`day2-with-the-wait-seeds-1-30.txt` against `day2-without-the-wait-seeds-1-30.txt`), because the food cart's "We can squeeze past this one." is standing when the crash comes into view.
- **Waiting for step 3(b)** (*not that way* only where that way is open) leaves step 2 with these failures until step 3 merges; 3(b) is not built, so its effect is not measured. It is still the cure of the cause (all five are things beyond a seal), so it stays in step 3 and gains a gate: no *not that way* standing under a second before his thought.

**(2) No pause between the stall's thought and his on about half the walks: left, with the measure. Her time to act is worth more than the pause, and the two trade one for one.**
Over 450 seeds (428 walks show both thoughts), his thought goes up within 0.3 s of the stall's coming down on 206, 0.3 to 1 s after on 110, over 1 s after on 112. On main it is 416 within 0.3 s, and there his thought cuts the stall's short (the stall's stands 3.8 s or more on 6 of 428 walks; in this build on 421 of 428). What she has to read in that moment: one cloud at a time on every frame (frames holding two texts: 0); the stall's line, seven words that ask nothing, has stood its full four seconds and is finished; his line is seven words and asks one move, whose crosswalk is straight ahead. Why it is left: a pause can only come from sending him later, and every 0.35 s (one tile of her walking) comes off the time she has before the corner. Sent six tiles short, the pause is there (within 0.3 s on 5 of 29 walks, not 14), and the one-second reader is inside the edge of his field on 15 of 29 walks (4.9 a second, under the decay; at seven tiles it is 0.0 on 29 of 29). The cues rule that she can act on a thought in the time it gives decides it. The review item asks the player whether the two clouds crowd.

**(3) The send tile: seven.** One-second reader, seeds 1 to 30, 29 walks with his *cross* (`t6-*`, `t7-*`, `t8-*`):

| Sent when she is this short of the end of the stall's street | his-street reader over the decay | her-street reader over the decay | his loudest on her | his thought within 0.3 s of the stall's | the stall's thought stands its 4 s |
|---|---|---|---|---|---|
| 8 tiles | 14 of 29 | 0 | 8.7 on 14 (his street), 1.6 on 14 (hers) | 24 | 14 of 29 |
| **7 tiles** | **0** | **0** | **0.0 on 29** | 14 | 28 of 29 |
| 6 tiles | 0 | 0 | 4.9 on 15 | 5 | 28 of 29 |

Earlier and he is at the corner before her; later and she is nearer the corner when the thought goes up.

## The line-follower's window: a wrong lesson, the cure tried, and the question for the player

**The thought gives a player who follows the line about a second and a quarter; a player who keeps her heading has no limit.** At his thought the corner is 73 or 137 px on along her way, and the way over his street is straight on, over stripes (the probe's `HISCROSS` line, 149 of 149 walks on seeds 1 to 150). The route's line turns at that corner onto his sidewalk, toward him. So a player who reads while holding her direction crosses his street on the crosswalk without doing anything else (the instant his-street walker walks exactly that path: 0.0 on 447 walks, over the decay on 2 of 450). A player who follows the line round the corner has: 1.0 s, 0.0 on 29 of 29; 1.25 s, under the decay on 29 of 29 (3.2 on 15); 1.5 s, over it on 29 of 29 (16.2 and 24.3), because she has turned toward him. A player who stops to read fares worse: standing 2 s, 14 of 29 over; 3 s, 29 of 29, since he walks to the corner meanwhile (`t7-walking-reader-*`, `t7-standing-reader-*`; `GLOW_STAND` is the probe's new standing reader). On main and under 2a the one-second reader fails 29 of 29, so this is the first build in which the lesson can be obeyed at all; it is still a narrow window, and it is the screen's: on a street that runs up or down the screen he cannot be wholly in view more than 180 px away (`Tuning.VIEW_HALF_EXTENT`), and his field is 105 px. Opus holds that this is a wrong lesson to cure and not a fork (`discussion/r2-opus.md`, 2), and I agree: on day 1 following the drawn line is what she is asked to do, and a player who does so and reads for a second and a half obeys the thought and still walks into his noise.

**The cure tried: every dog walker's dog stops to look at the pram** (Opus's; `r3/stop-experiment.patch`, `EXP_STOP=1.5`). The first time he is wholly in her view he stands 1.5 s, his noise going on, and then walks on: a behaviour of the row on every day, not of the lesson's dog walker alone (merry-wombat #1841). Seeds 1 to 30, the send at seven tiles, (g) in (`r3/stop-*` against `r3/nostop-instant-seeds-1-30.txt` and `r2/t7-*`):

| 29 walks with his *cross* | no stop | the dog stops 1.5 s |
|---|---|---|
| a player who follows the line and crosses after 1.5 s, over the decay (his-street and her-street walker alike) | 29 of 29 (16.2 and 24.3 a second) | **15 of 29** (8.8 a second, the walks whose corner is 73 px on at his thought); 0.0 on the 14 whose corner is 137 px on |
| the same after 1.0 s | 0 | 0 |
| the instant walkers | 0 | 0 |
| back over the street; the stall asking first; *keep away* after his *cross*; a sidewalk-is-blocked thought before his; frames holding two texts | 0 each | 0 each |
| the stall's "we're fine"; his thought within 0.3 s / 0.3 to 1 s / over 1 s of it | 29; 12 / 12 / 5 | 29; 12 / 12 / 4 |
| his thought said | 30 of 30 (seed 27 *keep away*, a leaf blower loud across his street) | 29 of 30: seed 27's never goes up |
| his thought stands, line walks | 3.4 to 3.6 s | 3.8 to 4.0 s |
| thoughts on the 30 line walks | 137 | 131 |

**It fails the bar Opus set** (the 1.5 s line-follower over the decay on at most 5 of 450): it halves the failures and lowers his noise on her from 16 to 24 a second to 8.8, and half the walks still fail, so **it is not in the build**. Its cost on day 1's other gates is small: no zero row moves, one walk loses his thought, six thoughts fewer. **Its cost on later days is not measured**: the probe's day 2 has no dog walker on seeds 1 to 30 (no line of `r2/day2-*` names him) and no balance probe was run. By the rule's own arithmetic, a dog walker met later stands 1.5 s once, his field (105 px, 33 a second at its middle, a beat every 3.5 s) still on, so one coming at her arrives 48 px later (1.5 s at his 32 px a second), one walking ahead of her the same way is caught up 48 px sooner, and the walk home's second dog walker on day 1 stops too. A longer stop, and the send chosen again with the stop (Opus's sweep of 6, 7 and 8 tiles), were not run.

**The question for the player.** For the orchestrating session to put on the board (the planners write no board); it carries everything needed to answer it:

> **Day 1, the dog walker's cloud: is a second and a quarter enough for a player who follows the drawn line?**
> Lesson (3) is the dog walker coming down the sidewalk the drawn line turns onto; his cloud says "That's loud. Let's cross at the crosswalk." On main nobody who reads it for a second can obey it: he reaches the corner first, and the crossing lands her at the market stall, which then sends her back (the fault this entry was filed for). The change planned sends him later, so his cloud goes up just before the corner with the crosswalk over his street straight ahead. A player who keeps walking straight crosses on the stripes and never hears him (447 of 450 measured walks). A player who follows the drawn line round the corner while reading has about a second and a quarter: turning for the crosswalk 1.0 s after the cloud works on 29 of 29 walks, 1.25 s still works, 1.5 s walks into his noise on 29 of 29, and standing still to read for 2 s fails on 14 of 29 because he walks to the corner meanwhile.
> **What it collides with:** your audit that every thought teaches one true lesson (inbox #2066 in velvet-kestrel), since a player who obeys a little late is taught that obeying did not help; against the order of day 1's lessons (gentle-owl #1253) and the screen, on which a walker coming down a street that runs up the screen is in whole view at most 180 px away while his noise reaches 105 px.
> **Tried:** every dog walker's dog stopping a second and a half to look at the pram when he first comes into view. The player who turns after 1.5 s then fails on 15 of 29 walks, not 29, with his noise much weaker (8.8 against 16 to 24 a second); it does not clear it, and it changes every dog walker on every day.
> **A. Ship the change as planned (the pick).** Cost: the line-follower's second and a quarter stays; you judge it by playing day 1 (the review item). Everything else the change fixes is kept.
> **B. Ship it with the dog's stop.** Cost: a new habit of every dog walker on every day, whose effect on later days is not measured yet (he reaches her 48 px later; one she walks behind is caught up 48 px sooner), and half the late line-followers still fail; a longer stop needs its own measure.
> **C. Hold the change until the window is wider** (his cloud at his first part sight; the cloud pointing at the crosswalk straight ahead; his street laid along the screen, where he is seen 320 px away). Cost: main stays as it is meanwhile (the stall asks first after the crossing on 432 of 450 walks, and no reader can obey), and a new design round.
> **Pick: A**, with C's cures filed as an entry of their own, because A is the first build in which the lesson can be obeyed at all and it closes the fault you named.

## The parts: files, layers, tests with their mutations

One pull request on PR #2072's branch. Layers as `tools/layer_map.py` names them: `src/routes` is model; `src/events/simulation` and `src/player` are simulation; `src/simulation_builder.gd` is root. Nothing new crosses a layer the wrong way: the director asks the route, never the reverse.

**(a) The send.** `src/events/simulation/event_director.gd`: `_send_the_lessons_dog_walker()`, going to the park, also asks that she is within `LESSON_WALKER_SEND_TILES` (7, a new constant beside `LESSON_WALKER_HEAD_START`) of the end of lesson (2)'s street. `src/routes/tutorial_route.gd` answers the count with a new method, `steps_short_of(lesson, tile) -> int`: her steps along the route from `tile` to one past the last tile of that lesson's street, -1 off the route or past it. `is_coming_to_lesson()` is left as it is, and the walk home is untouched. He is created as today, at the edge of her view down his street (`_down_the_lessons_street()`). The experiment measured the gate as three tiles before the middle of an eight-tile street (`EXP_2A=-3` in `r2/gate-build.patch`), which is seven short of the end; the builder states it from the end, since the distance to his corner is what decides.
- `tests/test_tutorial_route.gd`: the count is the street's length at its first tile, 1 at its last, -1 off the route. Mutation: counted from the street's middle.
- `tests/test_event_director.gd`, with a route double: not sent at eight tiles short, sent at seven; the walk home's send does not ask. Mutation: the gate dropped (main's send from her front step).
- `tests/test_tutorial_dog_walkers.gd` (the existing combined suite: she meets him on his street and he is in view while she is short of the junction box, walking and running) must stay green. **Not measured: my run of it did not finish.**

**(b) The guard**, as built on the branch: `FarSidewalk.is_a_way_across()` refuses a far stretch louder than the walking decay. Its tests stand.

**(c) The "ahead" rule.** `src/player/hints/seen_things.gd`, in the look that decides whether a thing in view is ahead of her (`_is_ahead()`, which today asks that it lie within about 72 degrees of her facing, `AHEAD_COSINE` 0.3): on a walk with a route line, a thing within `ON_HER_SIDEWALK_PX` of the line from her on, whose nearest point on that line is more than a tile from her, is ahead. `tests/test_seen_things.gd`:
- a thing round the corner on the sidewalk the line leads along, wholly in view, is sorted. Mutation: the rule dropped.
- the same thing on the other sidewalk round that corner is not ahead.
- on a day with no route, a thing round a corner is not ahead (Opus's addition).

**(d) An obeyed thought stays said** (Opus). `src/player/hints/hint_watch.gd`: `_end_early()` still refunds the ledger, so the walk home's dog walker is still taught (PLAYTEST-05 6), and no longer calls `show_given_back()`; that call stays only where a higher thought replaces one within its first second. `tests/test_hint_watch.gd`, its fake watcher counting the call: a thought obsolete within `COUNTED_AFTER_SECONDS` is refunded and not given back; one replaced within it is given back. Mutation: the call put back.

**(e) The sidewalk-is-blocked thought looks only as far as her way goes on along her street** (Opus, with the 0.7 cut that corrects my 0.9). `src/player/hints/cross_street_watcher.gd` cuts its look (`HerWay.straight_on()`, ten tiles) at the corner where the route's line turns onto a crossing street: the first piece of the line whose direction is under `ALONG_COSINE` (0.7) against her street's axis. Where the line only changes side and goes on (lesson (4)'s junction: that piece's cosine is 0.868) there is no cut, so the delivery van still says cross. The line comes from `SeenThings.route_way(at) -> HerWay` (new; empty off the route), which `SimulationBuilder` hands the watcher; the cut is a method of `HerWay`, `until_it_turns_off(route) -> HerWay`, tested in `tests/test_her_way.gd`. Off the route and on days with no route nothing changes (merry-wombat #1841). `tests/test_hint_watchers.gd`:
- a body shutting the sidewalk straight on past the turn asks nothing. Mutation: no cut.
- the same body before the turn asks.
- a body shutting the sidewalk straight on where the line changes side and goes on asks. Mutation: the cut at 0.9, which silences lesson (4).

**(f) *Not that way* rests after another thought** (Opus). `src/player/hints/seen_thing_watcher.gd`: `rests_after_another()` is true for a *not that way* candidate too (`HintWatch.REST_SECONDS`, 2.0 s). `tests/test_hint_watchers.gd`: a *not that way* thing's watcher rests, a *cross* one does not. Mutation: the old line.

**(g) A standing thought that asks no move gives way at once to one that asks a move** (point 1). `src/player/hints/hint_watcher.gd` gains `stands_asking_no_move() -> bool`, false by default; `SeenThingWatcher` answers true while the thing it is showing is *not that way*; `HintWatch._must_wait_for_the_standing()` does not wait where the standing watcher answers true and the winner does not itself rest after another. `tests/test_hint_watch.gd`, fake watchers: a higher thought takes such a thought's place on the tick it wins (mutation: the answer dropped, so it waits a second); a higher thought that rests still waits; a standing thought that asks a move still stands its second. `tests/test_hint_watchers.gd`: the answer is true only while *not that way* stands. **A winner that itself rests after another thought never takes a standing *not that way*'s place, so (f) and (g) cannot chain two thoughts that ask no move**: only a thought that asks a move (*cross*, *keep away*, *between*) pre-empts it.

**(h) The pacer rule.** `src/events/simulation/event_instance.gd` gains `paces_a_beat() -> bool` (a row that walks to and fro on a fixed stretch and is loud in bursts; today the man shouting). `SeenThings._case_of()`: such a thing, loud and with no crossing that answers, is *between*, and is never read as walking her way. Without it his thought depends on which way he happens to face. Step 4's `.timed()` declaration takes this over. `tests/test_seen_things.gd`: the man shouting pacing away from her is *between* (mutation: the rule dropped, *keep away*); a dog walker walking her way stays *keep away*.

**The probe** keeps what both planners added: the his-street walker, `GLOW_MODES`, `GLOW_REACT`, `GLOW_STAND`, and the lines `REACHPEAK`, `DOGTHOUGHT`, `HISCROSS`, `DOGSENT` (where he is created and when) and Opus's `DOGWALKERSUMMARY`, so the gates are printed, not counted by hand. `r2/final-experiments.patch` holds all of it as measured, with every experiment behind an environment variable; it is evidence, not the code to ship.

**Docs:** docs/EVENTS.md ("What each thought teaches", and the two dog walkers of lesson (3)'s street), docs/TODO entry feathery-sparrow closed.

## Numbers: 450 seeds (1 to 150 and 1000 to 1299), day 1

The joint column is the build of `r2/gate-build.patch` with **the wait rule in place of (g)**, because the 450-seed runs were made before day 2 ruled the wait rule out. The two differ only on walks where a *not that way* wants the line while another thought stands (5 of 148 walks); every row not about that moment carries over, and the builder runs all of them again with (g) (the gates below). **Every limit in the gates is this column's, and the head's re-run with (g) decides.** The two rows the wait rule may have protected (it kept every resting thought, harmless ones included, from taking a standing thought's place) read as follows with (g) on seeds 1 to 30 (`r3/nostop-instant-seeds-1-30.txt`): the stall's thought stands 3.8 s or more on 27 of 29 walks, 28 under the wait rule (seed 17's is cut at 3.5 s by the cafe tables' *not that way*, the flash of point 1; seed 16's at 1.7 s in both builds by the man shouting's *between*, a thought that asks a move); his thought follows within 0.3 s / 0.3 to 1 s / over 1 s on 12 / 12 / 5, against 14 / 10 / 5; the longest unbroken stretch of text on a line walk is 13.8 s.

| | main | Opus's round-1 build (2a and three cures) | joint |
|---|---|---|---|
| thought back over the street she crossed, crossing walks | 372 | 0 | 0, both crossing walkers, instant and one-second reader |
| the stall asks first after the crossing | 432 | 0 | 0 |
| his *cross* said | 450 | 445 | 447 |
| *keep away* in its place | 0 | 5 (seeds 27, 1129, 1133, 1266, 1279) | 3 (27, 1133, 1266) |
| *keep away* straight after his *cross* | 0 | 0 | 0 |
| a sidewalk-is-blocked thought before his | 5 | 0 | 0 |
| the stall's "we're fine" | 428 | 428 | 428 |
| the stall's thought stands 3.8 s or more | 6 of 428 | 407 | 421 |
| his thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's coming down | 416 / 0 / 12 | 0 / 0 / 428 | 206 / 110 / 112 |
| one-second reader over the decay, his-street and her-street walker | 29 of 29 (seeds 1 to 30) | 29 of 29 (seeds 1 to 30) | **8 of 450 each** |
| instant walker over the decay | not run | not run | his street 2, her street 6 |
| the man shouting on line walks: *between* / *keep away* | 307 / 95 | 311 / 97 | 405 / 0 |
| the man shouting after a crossing: *between* / *keep away* | 97 / 308 | 81 / 315 | 401 (her street), 410 (his) / 0 |
| a *not that way* under 0.5 s after his thought, line walks | 3 | 0 | 0 |
| thoughts on the 450 line walks | 2045 | 1954 | 1979 |
| frames holding two texts | 0 | 0 | 0 |

**The 12 walks that fail somewhere, each named:**
- **Seeds 1108, 1142, 1179, 1197, 1210, 1252** (one-second readers, both walkers; the instant walkers pass): his send is refused every 0.2 s (`LESSON_SEND_RETRY`) from the seven-tile mark until she stands on his street, so he is created at 7.1 s, not 4.1 s, and his thought finds him 151 px straight ahead. The streets are the usual ones (the `DOGSENT` line); what refuses the place at the edge of her view is not measured. A send with main's gate and a head start of 0.5 s, which creates him at the far end of his street, passes all six (fork 1).
- **Seeds 1129, 1279** (every walker): he is created at 8.1 s under every send, main's included, when she already stands on his street. Opus's build says *keep away* on both.
- **Seeds 1110, 1114, 1118, 1163** (the instant her-street walker only): her line runs down the side of the stall's street away from his, so the crosswalk over her own street lands her on his corner. The his-street walker and both readers pass. This is the olive-yak fork "which crosswalk is hers to guess", left there.

## Gates for the builder (the head with (g), not the wait rule; every limit is the joint column's)

Run `GLOW_DAY=1 GLOW_SEEDS=1:150` and `1000:1299`, `GLOW_MODES=LINE,CROSSING,HIS`, once instant and once with `GLOW_REACT=1.0` for the two crossing walkers (about 2.4 s a seed and walker; one engine died at seed 1275 of a 58-minute run here, so run the two seed ranges apart).
1. Back over the street she crossed 0; the stall asking first 0; *keep away* straight after his *cross* 0; a sidewalk-is-blocked thought before his 0 (limit 5); frames holding two texts 0.
2. His *cross* at least 440, every other seed named with its reason.
3. The stall's "we're fine" 428, unchanged.
   - *3a (Opus's 1a).* The stall's thought stands 3.8 s or more on at least 400 of 428 walks, every other walk named with the thought that cut it.
   - *3b (1b).* His thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's coming down, and the longest unbroken stretch of text (the probe's `TEXT` line), reported beside the joint column's 206 / 110 / 112.
4. One-second reader over the decay: at most 8 for each crossing walker, and only the eight seeds above; any other seed is a failure to explain before merging. Instant: his street at most 2, her street at most 6, the same seeds.
   - *4a (1c).* Seeds 2, 17, 18, 82 and 134, the five walks (g) cures, pass the one-second reader on both crossing walkers (measured here on the his-street walker: 0.0 on each, `r2/t7-p1-react1-bad.txt`).
   - *4b (2a).* Reported over 450 seeds, every seed over the decay named: the line-following reader at 1.25, 1.5 and 2.0 s and the standing reader at 2 s (`GLOW_STAND=1 GLOW_REACT=2.0`). From seeds 1 to 30: 0 of 29 at 1.25 s, 29 of 29 at 1.5 s, 14 of 29 standing 2 s. These are the board question's numbers and carry no limit until the player answers it.
5. The man shouting: *keep away* 0 on every walk; the walks where he is *cross* (2 to 4) or *not that way* (4 to 17) are counted and left to step 3.
6. A *not that way* under 0.5 s after his thought on line walks: at most main's 3 (the condition Opus set for (f)).
7. A *not that way* standing under a second before his thought: counted (about 5 of 148 expected) and handed to step 3 as its gate of zero.
8. **Day 2** (`GLOW_DAY=2`, 450 seeds): the crash's *not that way* is not below the count at main's head (olive-yak's figure is 420 of 450). (g) on day 2 is not measured here; the build without it gives 54 of 60 walks on seeds 1 to 30.
9. `tests/test_tutorial_dog_walkers.gd` green, walking and running, and `tests/probes/sunny_tapir_dog_walker.gd` read again for where she stands at his first whole sight.
10. Every unit test above fails under its mutation; `tools/test.sh` and `tools/lint.sh` clean.

## The game, the burst, the record, the review item

- **The twelve game runs** of `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/game-runs-fable.txt` (`tools/shot.sh`, days 1 and 2, six seeds), at main and at the head, every thought-bubble line of the run log. Expected on day 1: the stall's thought stands its four seconds; his *cross* goes up about 0.3 to 1.6 s later than on main (in the probe, 5.3 or 6.6 s against 4.4 or 5.0 s); none of his *keep away*; no sidewalk-is-blocked thought before his; the man shouting never *keep away* (seeds 4400 and 4431 say it on main). Expected on day 2: no line changes but where a *not that way* follows another thought by under two seconds. Then the seven striped-newt walks, scripted again from the probe's trail, as bursts before and after. Any other difference is reported.
- **The bursts**, in the description (**session-captures**): seed 6 (his thought 0.1 s after the stall's comes down, the crowding condition 3 of `discussion/r2-opus.md` asks to be shown on the screen; the corner 137 px on), from the stall's last second to her landing across his street, once holding her heading and once following the line for a second; seed 1 (the corner 73 px on) following the line for 1.5 s, the walk that fails; seed 2, where a *not that way* about cafe tables stands 0.3 s before his thought takes its place.
- **The record** `docs/decisions/2026-12-08-feathery-sparrow.md` is rewritten to these parts: 2a as measured and why it is rejected (the one-second reader, 29 of 29), the three points above with their numbers, the wait rule and day 2, the twelve named walks, the reading window.
- **The review item** `docs/review/2026-12-08-feathery-sparrow.md`, what the player judges by playing day 1: does the stall's cloud finish before the dog walker's goes up, and do the two crowd? When the dog walker's cloud goes up, is it clear that the crosswalk straight ahead is the one meant, and is there time to take it? After crossing, does anything say the crossing was wrong? Walking straight past him, does a *not that way* still crowd in? Does the delivery van on the next street still say cross? Does the man shouting read as one to time, from either sidewalk? It replaces the olive-yak plan's wording for step 2 (do lessons (2), (3) and (4) read as one thing after another), which it asks and goes beyond.

## Steps of the olive-yak plan that change

- **Step 2:** 2a is replaced by (a) and (c); 2b is (b), kept; the step gains (d), (e), (f), (g) and (h); the fallback (the stall's slot from the arrival box) is struck; its numbers are the gates above. "Never *keep away* in its place" becomes: at most 5, each a true refusal by the guard, named. It also lists the measure of the dog's stop (15 of 29 at 1.5 s, not built) and the board question that follows from it; since the stop is not built, docs/EVENTS.md's dog walker row gains nothing for it. Its review item is this plan's.
- **Step 3:** (a) (a thing across the street her way goes along is *cross* from its side and "we're fine" from across) stays here and takes the rule I conceded in round 1, that a thing is sorted where she stands; it no longer carries step 2's cure. (b) gains the gate of point 1 and the man shouting's odd cases. Its numbers start from step 2's head.
- **Step 4:** `.timed()` takes over (h); "fine across" is no longer a precondition of step 2.
- **Steps 0, 1, 1b, 5:** unchanged.

## Forks that do not block, with the pick (none overturns the player's words; the one question for the board is the line-follower's window, above)

1. **The send as a tile count or as a head start.** Pick: the tile count, measured over 450 seeds. The alternative keeps main's gate and cuts `LESSON_WALKER_HEAD_START` from 2.5 s to 0.5 s (one number, and it passes the six refused-send seeds), but on seeds 1 to 30 it cuts the stall's thought short on 12 of 29 walks, and its band is a quarter second wide: 0.25 s puts the one-second reader over the decay on 14 of 29, 0.75 s leaves 4.5 on 29 of 29, 1.0 s fails 29 of 29 (`h*-reader1-*`). Measured on 30 seeds and the 12 named ones only.
2. **The line-follower's window is not a fork**: it is the board question above. The build is briefed meanwhile, since answers A and B both keep every part of it; the merge waits for the answer.
3. **The six walks where his send is refused until she is on his street.** Pick: accepted and named; the builder runs the `SENDDIAG` line of the patch on seed 1108 and records which test refuses. The alternative is fork 1.
4. **The flash of *not that way* before his thought until step 3(b).** Pick: accepted in step 2 (0.3 to 0.7 s on about 5 of 148 walks, and his thought on time), with step 3's gate of zero.
5. **Opus's four**, kept as Opus picked: (e)'s line from `SeenThings.route_way()`; the true *keep away* refusals accepted and listed (now 3); (f) in step 2; the ledger refund on an early obeyed thought kept.

## Rejected, and why

- **The dog's stop of 1.5 s as the cure of the line-follower's window:** 29 to 15 of 29 at 1.5 s, short of the bar; it is answer B of the board question and not in the build.
- **2a (send him once the stall is behind her):** withdrawn by Opus in round 1. The thought goes up after she has turned onto his street; the one-second reader is over the decay on 29 of 29.
- **The wait rule:** day 2's crash loses its thought, 54 of 60 to 0 of 60.
- **Sending early where the far end of his street is about to come into view** (`EXP_E1`): no effect with a margin of 0 or 2 tiles; with 4 it sends at 1.5 s and the reader is at 12.7 (his street) and 6.3 (hers).
- **Six or eight tiles:** point 3.
- **My 0.9 cut for (e):** it silences lesson (4); Opus's 0.7 cut stands.
- **My rule that a thing is sorted where she stands, in step 2:** (d) does its work here; the rule goes to step 3(a).
- **The guard alone; the dog walker on the stall's sidewalk or on another street; the stall's slot at the arrival box or the far end; a different trigger for his thought; step 3(a)'s "we're fine" as the cure:** as `plan-opus.md` gives them, unchanged.

## What was not measured

The 450-seed runs with (g) in place of the wait rule; (g) on day 2; day 2 at 450 seeds; `tests/test_tutorial_dog_walkers.gd` and the sunny-tapir probe under the new send; the cause of the six refused sends; step 3(b)'s effect; the game's own twelve runs (the probe has no physics, no crowd, no neighbor). the dog's stop beyond seeds 1 to 30, on later days, with a longer stop or another send tile; the readers of gate 4b at 450 seeds. Each is a gate above or a line of the board question.

Signed: Fable, 2026-12-08, amended the same day for the five conditions of `discussion/r2-opus.md`.

Opus's signature below, with any line it strikes.

Signed: Opus, 2026-12-08, on the plan as amended. The five conditions of `discussion/r2-opus.md` are met: gates 3a, 3b, 4a and 4b; the sentence in (g); step 2's list and review item; the bursts of seeds 6, 1 and 2. One sweep was not run: the stop re-measured with the send at 6 and 8 tiles. I accept it unrun, since the stop is not built and its 15 failures all sit on the layout whose corner is 73 px on.

**Struck: the board question (A, B, C) and the pick A in "The line-follower's window".** The player's recorded words answer it, so it is stated as a reading, not asked (CLAUDE.md: an open point the player's words answer is never put back to them).

**The reading.** Inbox #2066 in velvet-kestrel: a thought that teaches nothing or something wrong does not appear or is altered. A player who follows the drawn line, reads for 1.5 s and then crosses walks into his noise on 29 of 29 walks. The thought has taught her that obeying did not help. So the words decide two things:
- **A as it stands is not their answer.** It ships that thought unaltered for that player.
- **C, holding the change, is not their answer either.** Main teaches the same wrong lesson to every one-second reader (29 of 29), and sends her back from the market stall on 432 of 450 walks.

**What the reading means for the build.**
1. **Step 2's parts ship as planned.** Each one removes a wrong lesson main teaches.
2. **"Does not appear" is not available as the whole answer.** Never raising his thought removes lesson (3), which the player's order of lessons keeps (gentle-owl #1253).
3. **So his thought is altered until a player who follows the line can act on it.** This is the next item of this entry, briefed with step 2 and built after it, with gate 4b's bar as its gate: the line-following reader at 1.5 s and the standing reader at 2 s over the decay on at most 5 of 450.
4. **Candidates, measured in this order:** his thought at his first part sight; then the dog's stop (B) with the send re-swept; then the cloud and its line pointing at the crosswalk straight ahead. The last cannot be measured by the probe and is judged by the player in the review item.
5. **Gate 4b's numbers are the record of the window, not a question.** The reading is the planners', open to the player's overturn, and goes on the board as a statement, not as a question.
