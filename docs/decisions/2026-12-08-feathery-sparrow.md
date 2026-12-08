# feathery-sparrow — The sidewalk-is-blocked thought never sends her into a noise · 2026-12-08

Entry: "The sidewalk-is-blocked thought sends her back over the street she crossed for the dog walker". Step 2 of the joint plan of the record olive-yak. Evidence: `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/`. The player's words: inbox #2066 in velvet-kestrel (a reading, not a statement of the fix); the tutorial's lessons and their order are the player's and are kept.

## What is built

**The guard (the plan's 2b).** `FarSidewalk.is_a_way_across()`, the one test both cross thoughts ask (`SeenThings._crossing_answers()`, `CrossStreetWatcher`), also asks that no thing in her sight is louder than the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`) on the far stretch, read with `EventInstance.loudest_at()` at the lane of that stretch farthest from the thing, at the point of that lane nearest it along the street. Each thing is judged alone, as the walking decay is a rate her excitement falls at and the baby sums sources only when they land on her; two quiet things on one lane are not summed here. A thing's own field reaching the far lane at all (`SeenThings._crossing_answers()`'s own test) refuses *cross* for that thing; the guard lets another thing's field up to the decay through, since that is *fine, far*'s line. Tests: `tests/test_far_sidewalk.gd` (six cases), `tests/test_seen_things.gd` (the dog walker is *cross* beside nothing loud and *keep away* with a stall's noise on the far sidewalk), `tests/test_hint_watchers.gd` (a shut sidewalk whose far stretch a loud thing's field reaches asks no thought). With the check removed the new cases fail in all three suites.

**Held: this PR does not ship the guard alone.** The plan ships the guard with 2a in one PR (r2-opus, pick 5), and the guard alone leaves the sequence it was filed for in other words (the numbers below).

## What 2a measured (450 seeds, day 1, both walks; the plan's own test)

2a as the plan words it: lesson (3)'s dog walker may be sent, going to the park, only once her line has passed lesson (2)'s stall by its reach (two tiles, 64 px, from the middle of the street the stall stands on), so he comes into whole view with the stall behind her. Built as an experiment in `TutorialRoute.is_coming_to_lesson()`, measured, **not shipped**.

**The plan's fallback test passes, so the earlier reading was wrong.** The plan sends the stall's slot to `From.ARRIVAL_BOX` where, at his first whole sight, she cannot reach the crosswalk before his field reaches her on more than 10 of 450 seeds. The probe's new `REACH` line reads it directly: from the second the dog walker's *cross* goes up, the stripes are 12 to 76 px off (median 21) and she is on them within 1.0 s (median 0.4 s); his noise is on her at the stripes on **6 of 441** crossings begun (on her already when the thought goes up on 12). The first record said "1.0 to 1.6 s is too short on every seed"; that read the lead to his nearest approach, which is not the plan's test.

| CROSSING walks, 450 seeds | main | guard alone | send after the stall + guard (2a) |
|---|---|---|---|
| thought back over the street she crossed | 372 | **0** | **0** |
| the stall asks first after the crossing (walks) | 432 | 203, no thought follows | **0** |
| the dog walker's *cross* said | 450 | 447 | 445 |
| his *keep away* said (the gate is zero) | 0 | 4: seeds 27, 1133 and 1266 in place of *cross*, 1114 after it | **36: 31 straight after his *cross*, 5 in its place** |
| the stall's *fine, far* | 428 | 428 | 428 |
| the stall's *not that way*, the thought right after his | 6 | 27 | 40 |
| a sidewalk-is-blocked thought before his (walks) | 5 | 4 | **224**, asked for by a moving van, scaffolding or (once) cafe tables shutting her own sidewalk 290 to 318 px ahead |
| *not that way* of other rows, walks (leaf blower, cafe tables, stall, pigeons, man shouting) | 180, 65, 31, 16, 14 | 241, 86, 44, 20, 18 | 191, 119, 63, 16, 24 |
| that thought starts under 0.5 s / 0.5 to 2 s / over 2 s after his thought ends | 82 / 14 / 171 | 143 / 90 / 102 | **0** / 29 / 244 |
| frames holding two texts | 0 | 0 | 0 |

The other layouts, 30 seeds each (`layout-options/`), sort the options: the stall's slot from the arrival box loses the stall's *fine, far* on half the walks (28 of 60 against 58); the slot at the far end loses 4 and leaves the stall asking on 14 walks of 30; the send from 3 tiles past the stall has *keep away* on 4 of 60 and 13 of 30 walks gain a sidewalk-is-blocked thought first. The send at reach 0 and at reach 4 tiles (30 seeds, `send-after-the-stall-reach-*`): 3 and 2 *keep away* walks of 30 crossing, 2 and 1 right after his *cross*, and 13 of 30 stray sidewalk-is-blocked thoughts in both.

**Why 2a fails the plan's gate.** Her crossing answers his *cross*; the thought is then obsolete and its show is given back (`walk_wide/dog_walker taken down after 0.80 s, its show given back`). Sent late, he is 140 px from her when she lands, still in view, so he is sorted again from the far side, where the sidewalk she would cross to is the one he walks and his own field reaches it: crossing is no answer, and the second thought is *keep away*, 0.1 s after the first. The same re-sort does not happen on main (0 of 450 walks). The plan's later steps carry the cure (step 3(a): *fine, far* once she is across, the dog walker declaring *fine across* in step 4); the step-2 PR does not.

## Departures from the plan and from the review, each my pick, open to the planners' overturn

1. **The guard is not shipped without 2a.** My pick; the alternative is 2a with the guard, which the plan names, and which this record shows fails its own gate on 36 of 450 crossing walks until the later steps' *fine across* lands (the order of the plan's steps 2 and 3 is the planners').
2. **2a is built as an experiment only**, its code and the probe's `REACH` line measured; only the probe line stays.
3. **The sunny-tapir pick**, that the dog walker is in view while the stall is still ahead, is kept: no layout that moved it passes.
4. **The entry's queue item stays**, rewritten to what is open (2a or an accepted guard alone, and the silent stall).

## What happens to her after the crossing, with the guard alone

She stands pressed against the stall with its rim lit and no word on 203 of 450 walks: the stall asks and the guard silences the thought. The only way on is the road, which draws "Not on the road. Let's use the crosswalk." The stall's own *not that way* follows his *cross* on 27 walks (6 on main), and 103 more *not that way* of the rows the "false lesson today" list already holds go up (143 under 0.5 s after his thought, 82 on main). These are the sequence the entry was filed for in other words; the plan's answer is 2a, which removes the first two (the stall asks on none) and moves the rest later, not away.
