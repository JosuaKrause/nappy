# The tutorial's things in sight and the man shouting's beat (curly-puffin build 0)

## Claim

Walking the real city on days 1 and 2 with the real baby, on the six seeds of the joint plan
(4400, 5152, 71717, 4431, 5165, 71808) and on the city suites' other eighteen, the first sight of each
thing the plan teaches with, its decay at the far lane of her sidewalk and its case (plan section 3.3),
which seeds meet the dog walker, the glow at half strength, and what a pass of the man shouting costs by
the beat of his shout, are the figures below. Most of the plan's figures hold. Three do not and are
marked **differs**: the dog walker's half-strength glow, the second group of delivery-van seeds, and
section 3's "pass between the bursts", which the figures support for a meeting pass and not an
overtaking one.

## Limits

- One probe, one revision of the game (the pull request's base, main at 55479fb11); no human played anything. A figure is
  a figure of this probe's walker, who walks the route's line at 92 px/s and is told the view each tick.
- "First sight" is the whole drawn box in the 640 by 360 px view and ahead of her, or a thing in view
  for half a second that is never wholly in view (plan section 7, rule 1). "Far lane" is the lane of her
  sidewalk furthest from the thing, its rate read at the top of the thing's beat, against the walking
  decay of 6.0 a second. The cases are the probe's reading of plan section 3.3, decided on the first
  twenty tiles of her way; they are not the build-1 classifier.
- Bare walks (no crowd, no cars) carry the tables; twelve walks with the crowd were run for the
  glow and the counts and the lines are in the output. The pass rig is the man alone on an empty street.
- A pass's cost is the net rise of her meter through the pass (his field at her position less the walking
  decay, summed), not a play outcome. Whether a thought is read in time is not measured.
- The thought-bubble up and down rule (build 1's) is not measured.
- Output lines for seeds beyond the six are kept only for the lesson things; the rest of the run is
  reproduced by the command.

## Command

`tools/test.sh probes/curly_puffin_sight.gd` (about four minutes). The kept output is
`output.txt`; `tests/probes/curly_puffin_sight.gd` is the probe.

## Day 1, the six seeds, each figure against the plan's

| Thing | Plan | Measured | Far lane rate (decay 6.0) | Case |
|---|---|---|---|---|
| Market stall, far sidewalk | 1.8 s, 328 px; beside it 5.5 s at 128 px | 1.2 to 2.1 s, 338 to 361 px; nearest 128 px at 4.9 to 5.8 s (23 of 24 seeds see it, all the same) | 0 | fine, far |
| Dog walker, sent ahead | 7.9 to 8.1 s, 177 px, met on 3 seeds | 6.4 to 7.1 s, 132 to 221 px (3 whole, 3 by the half-second fallback); met on 6 of 6 and 24 of 24; nearest 3 px at 8.2 to 8.8 s. With the view not told each tick: 7.9 to 8.1 s, 177 px, 3 seeds, 4 px at 9.3 to 9.5 s, the plan's timings; his rim is still at half strength there (3 of 3, 0.3 s from 9.9 to 10.1 s, 70 px, net 4.7) | 33 | cross |
| Delivery van | 10.3 s, 177 px, three seeds; 12.3 s, 209 px, 112 px off her line, the other three | 10.4 s, 168 px on 4400, 4431, 71808 (48 px off her way); 10.7 s, 195 px on 5152, 71717, 5165 (112 px off her way). Straight on of her heading, the van is 16 px off her line on all six | 0 | shuts her sidewalk read straight on from her heading (6 of 6, 24 of 24; room 26 px beside its body); read on her way, it stands on it on the first three seeds only; where she stands at 10.7 s on the others is not measured |
| Man shouting | 15.9 to 17.3 s; 174 px on two seeds | 16.1 to 17.5 s, 150 to 238 px (5 whole, 1 by fallback); nearest 16 px at 17.8 to 21.3 s, 119 px on 4400 | 20 | between (6 of 6, 24 of 24) |
| Leaf blowers off her route | 9.0 to 16.7 s, 1.2 to 11.4 a second | not a lesson; rim half strength on none of the six, 3 of 18 across 24 seeds | per thing | none |

Things in sight on a walk: 29 to 37 on day 1 (plan 22 to 36), 22 to 25 of them quiet (plan 19 to 24).

## Day 2, the six seeds

| Thing | Plan | Measured | Far lane rate | Case |
|---|---|---|---|---|
| Repair van | as the delivery van | 10.3 s, 177 px on 4400, 4431, 71808; 10.7 s, 195 px on the others; room 24 px | 0 | shuts her sidewalk (6 of 6, 23 of 23) |
| Food cart, curb of her sidewalk | 3.5 to 4.1 s; beside it 8.4 to 9.3 s at 16 px; 4.7 at the far lane | 3.5 to 4.0 s, 345 to 371 px (3 whole, 3 fallback); nearest 16 px at 8.4 to 9.3 s | 4.7 | fine, room (6 of 6) |
| Loud crash, mouth at the bend | 6.3 or 6.9 s, 324 px; never nearer than 279 px | 5.5 to 6.1 s, 396 px, always by the fallback, never wholly in view; nearest 279 px at 6.8 to 7.4 s | 0 | not that way |

Things in sight on a walk: 25 to 33 (plan 22 to 36), 19 to 24 of them quiet.

## The glow at half strength

Half strength is the rim's alpha at half of its maximum, a net of about 3.75 at the thing's source.

| Thing | Six seeds | All 24 seeds (things, not seeds: two walks carry two men shouting) | Top net |
|---|---|---|---|
| Man shouting (day 1) | 3 of 6: 71717 from 19.8 s, 5165 from 19.7 s, 4431 from 21.1 s (0.9 to 1.8 s) | 15 of 26 men shouting | 24.6 |
| Dog walker | **differs**: 6 of 6, 0.4 s each, from 8.6 or 9.2 s, 53 px from her and 0.4 s after his nearest approach (he is already behind her: the log says "ahead false"); with the view not told, 3 of 3 at 0.3 s, net 4.7 | 24 of 24 walkers | 13.6 (7.9 on the six); plan: never, net at most 1.4 |
| Leaf blower, day 1 | 0 of 6 | 3 of 18 blowers | 8.5 |
| Food cart, ice cream van, day 2 leaf blower | 0 | 0 | 0 |

The plan's three seeds for the man shouting (19.8 or 21.3 s) hold to a tenth of a second.

## The man shouting, three passes across the beat

His field is 20 a second at the top of a 5-second beat, pulsing between 0.25 and 1.0 times that;
he paces 256 px at 30 px/s and turns at each end. 172 arrivals over 86 s, binned by the beat's phase at her
nearest approach, rate in meter points of net rise:

| Pass | Meeting him (he did not turn) | Overtaking him |
|---|---|---|
| His side, 16 px | 0.3 at the trough rising to 21.7 at the top (mean 11.2) | 21 to 22 at every phase |
| The far side, 119 px | minus 5.7 to 10.4 (mean 2.5) | 0.2 to 8.8 |

**Differs for an overtaking pass, holds for a meeting one.** A meeting pass at the trough costs 0.3 on
his side against a mean of 11.2 untimed, and minus 5.7 on the far side against 2.5, so timing pays.
Overtaking him on his side costs 21 to 22 whatever the phase (she is inside his reach 6.8 s, longer
than one beat), so the line "pass between the bursts" holds only when she meets him. Whether she can
choose the phase she meets him at is not measured here.

## Which seeds meet the dog walker, and why only some in the plan's probes

All 24 seeds meet him: the director sends him when a thing is wanted ahead, 390 px from her, at 3.7 or
4.3 s. The plan's three of six came from probes that did not tell the view focus where she was each tick,
so the director's sitings were made as if she looked at the opening shot. With the focus told (the real
game's behaviour) he is met on all of them. The focus explains the meeting rate and his timings, not the
glow: with it not told his rim still reaches half strength on 3 of 3 walks, so the plan's "never, net at
most 1.4" is not reproduced in either mode.

## What the plan should change

1. The dog walker is first in sight at 6.4 to 7.1 s and met on every seed, not three; his rim reaches
   half strength on all of them (net 7.9), 0.4 s after he has reached her, so he, not the man
   shouting, is the first glow, as he passes.
2. The delivery van is seen at 10.4 or 10.7 s, never later; on the second group of seeds her way
   has turned and the van is 112 px from it (16 px off the straight line from her heading); where she
   stands at 10.7 s is not measured, so the plan's "her way already across: nothing" row stands.
3. The man shouting's "between the bursts" line holds for a meeting pass and not for an overtaking
   one; see above.
4. The loud crash is first sighted 0.8 s earlier than the plan says, by the fallback.

## Files kept, and why

`output.txt` holds the probe's lines that the tables above are read from: the SEEN lines of the lesson things
(stall, dog walker, vans, man shouting, food cart, loud crash) on bare walks of the 24 seeds, then every GLOW,
DOGWALKER, WALK, PASS and PASSBEAT line. The other SEEN lines (every thing on every walk, with the crowd and
with the view untold) are about 1.1 MB and reproduced by the command, so they are not kept. No screenshot or
run log was made. The probe is `tests/probes/curly_puffin_sight.gd`.

**Limit, found by the record tall-otter:** the probe kept finished things in the world where the game's tick retires them. A rim's strength here can read high, never low; not re-measured.
