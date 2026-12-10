# gentle-tapir — The policeman's stop is in his amber caret · 2026-12-07

## The player's words

- The caret is the net gain she very likely gets if she keeps doing what she is doing, and the halo, once she does, roughly matches it (PLAYTEST-115 7).
- His catch is a stop: a substantial cost that ends the day only from a meter already high (inbox #669 in coral-lark).
- A mark raised for a cost she can only walk through is ignored (PLAYTEST-05 3).

**Read as:** he is careted, and by the caret that means a cost. His stop is a cost of 40 points landing in a second, so the amber caret is the mark, and the doubled red caret and the mark over her head (for a thing that ends the day) are not.

## What the entry said, and who filed it

The build of tall-otter, the caret's projection geometry, filed the entry as the plan's result (A): he stops her in nine walks of nine, his rim reaches 40 in seven of them, and in none is any caret up over him (his top net is 7.6, 1.9 or 0.0). Not the planners' proposal and not the player's ask; the player's words above ask whether a caret precedes what lands, and the entry asked how. Two planners, Fable and Opus, designed it together; `docs/evidence/gentle-tapir-policeman-warning-2026-12-08/joint-plan.md` is their one plan and the folder holds their working.

## The rule built

**A pursuer whose catch is a stop is counted as landing his stop, whole, while the gap between them is closing fast enough to shut inside the caret's horizon.** The gap is his distance to her less his catch's reach (26 px); the closing rate is his chase speed (130 px/s) less her velocity along the line from him to her; his stop is counted when the gap is nothing, or when it closes in no more than `Tuning.EXPECTED_IMPACT_HORIZON` at the present rate, the test the mark over her head uses for a closing car. It is his stop times her sensitivity, with no decay netted against it, and `ExcitementSource.expected_impact_at()` answers the larger of that and today's net, so `caret_strength()` is unchanged: amber is still 40 or more and the doubled red caret is still asked first. Nothing is counted while he waits, leaves or has stopped her, or while she is held at a district door (he does not stop her inside a hold).

Two files under `src/`: the private hook `ExcitementSource._expected_catch_at()`, which answers 0.0, and its override in `EventExcitement`. Nothing new is drawn, no number changes, `docs/COSTS.md` is not regenerated. The amber line and the stop are both 40, so awake (sensitivity 1.0) `40.0 * 1.0 >= 40.0` holds with no tolerance; a stop tuned under the line loses his caret, and `tests/test_event_carets.gd` holds that relationship.

## Why the caret's own arithmetic cannot show him

- His stop written into his projected series and netted as built gives a top net of 10.2 to 29.2 (the Fable planner) or 0 to 33.8 (the Opus planner), never 40: the net charges five seconds of decay against a cost that lands in one.
- Even what really landed, read forward, reaches 40 before the stop in 3 of 9 walks (`probe-opus/perfect-forward.txt`). The rim gets there by adding the approach already landed.

## The measurements

The nine walks (open ground, a calm bar, she walks +x at her pace, `tests/probes/tall_otter_follow.gd`, `node follow.js --walks officer`), before and after, at the build's head:

| | Before | After |
|---|---|---|
| He stops her at (ahead 0, 80, 160 by side 48, 96, 144) | 2.65, 3.15, 3.75, 1.20, 1.80, 2.50, 1.30, 1.55, 2.00 s | the same |
| Top rim | 51.3, 55.4, 59.4, 37.4, 43.2, 49.2, 38.6, 40.7, 44.3; 40 or more in 7 | the same |
| First amber | none | 0.05 s in all nine |
| Amber ticks before the stop / ticks before the stop | 0 of 52, 62, 74, 23, 35, 49, 25, 30, 39 | every one |
| Amber before rim 30, before rim 40 | none | 1.65 to 3.75 s, 2.30 to 3.90 s (rim 40 in 7 walks) |
| Top net | 7.6, 1.9, 1.9, then 0.0 six times | 40.0 in all nine |
| Amber from the stop on; doubled red | 0; 0 | 0; 0 |
| `ZFCHECK` mismatches | 0 | 0 |
| Every other group's lines of the summary | | identical |

The four grounds (`tests/probes/gentle_tapir_stop.gd`; the bar gives back the walking decay times 0.02, 1.0, 1.5 and 2.0; nine walks per ground and bar; the rise is the bar's top from the stop on less the bar the tick before it):

| Ground (decay a second) | Bar's rise over his stop | Top rim, calm bar; walks at 40 | Top rim, bar of 30; walks under 30 | After: walks amber on every tick before the stop | Before: walks with an amber tick |
|---|---|---|---|---|---|
| main road (0.12) | +41.1 to +41.4 | 46.4 to 82.3; 9 | 46.4 to 82.3; 0 | 9 of 9, both bars | 0 of 9 |
| ordinary street (6) | +35.3 to +35.6 | 37.4 to 59.4; 7 | 33.9 to 54.8; 0 | 9 of 9, both bars | 0 of 9 |
| precinct (9) | +32.6 to +32.9 | 34.1 to 48.4; 4 | 27.7 to 40.9; 3 (27.7, 27.9, 28.8) | 9 of 9, both bars | 0 of 9 |
| calm ground (12) | +29.9 to +30.2 | 30.8 to 37.6; 0 | 21.5 to 27.5; 9 | 9 of 9, both bars | 0 of 9 |

From a bar of 30 on the main road the bar reaches the cap in two walks and their rise reads lower (28.8 to 35.6 there). Amber ticks from the stop on and doubled red ticks: 0 on every ground. The precinct's rise reads 0.1 over the planners' figure at its low end (32.6 against 32.5) and the calm ground's 0.1 under at its high end (30.2 against 30.3); both ranges sit inside the planners', and before and after are identical, so the rule does not move them.

The extra walks, ordinary street, calm bar (stop; top rim; amber ticks before the stop):

| Walk | He stops her at | Top rim | After |
|---|---|---|---|
| he stands off, she stands, 48, 96, 144 | 1.15, 1.50, 1.90 s | 37.6, 41.0, 44.2 | every tick: 22, 29, 37 |
| he ahead of her, she walks to him | 1.05, 1.30, 1.50 s | 36.3, 38.5, 40.3 | every tick: 20, 25, 29 |
| he behind her, she walks | 3.75, 5.00, 6.25 s | 60.4, 67.2, 67.4 | 74 of 74, 99 of 99, 112 of 124 (off 0.80 to 1.35 s while his catch is more than 5 s away at the present closing rate, on again to the last tick before the stop) |
| he behind her, she runs | never | 0.2, 0.0, 0.0 | 0 ticks |
| he beside her line, she runs along it | never | 2.1, 1.5, 0.3 | 5, 9, 12 ticks, only while his hand is up (to 0.25, 0.45 and 0.60 s), none after |
| the baby asleep (96 px beside her line) | 3.15 s | 22.2 | 0 ticks; top net 22.0 |

Before, none of these has an amber tick except the walks with him behind her, which show 9, 19 and 11 ticks at the start from his field's own net.

The excitement fingerprint (16,207 lines) is identical before and after. The tutorial rig's 22 walks (days 1, 5, 8 and 11 through `tests/probes/curly_puffin_sight.gd` with lilac-hare's kept probe edit, never committed) have identical `ZT` and `ZP` lines on every day (the `ZP` instance-id column left out), and no man out of a patrol car is in any of them. The rig's limits: open ground, no walls, no crowd, no patrol car and one source; the bar's decay is the walking decay times the ground's multiplier on every walk; her own noise is not on the bar; she keeps walking through the stop, which in the game does not hold her either.

**Not run:** the cost probe (`tests/probes/misty_raven_cues_cost.gd`): the hook answers 0 for every row with no stop, on its first line.

## The pick, open to the player's overturn: he is careted whenever he is about to stop her, on every ground

**It departs from PLAYTEST-115 7 where the ground gives part of the stop back.** Those words make the caret the net gain she very likely gets; on a precinct or calm ground from a bar that is not calm, counting the stop whole reads more than she nets (the limit below says how much). The question was on the board as `policeman-warning-calm-ground`; the player's answer is below.

**The stated limit.** From a bar that is not calm, on ground that gives much back, the amber caret is followed by a rim under 30: from a bar of 30, 3 of 9 walks in a precinct and 9 of 9 on calm ground (rims 21.5 to 28.8), while the bar itself rises 30 to 33 points in the second. Amber means 40 or more, so on calm ground from a bar of 30 the caret reads 7 to 10 points above the 30 to 33 the bar rises and more than 10 above the rim's 21.5 to 28.8: counting the stop whole reads more than she nets there.

**Why it is built this way.**

- The entry asks how, not whether.
- The alternative, a caret only where what she nets reaches 40, even built perfectly (amber exactly where his rim then reaches 40) shows him in 9, 7, 4 and 0 of 9 walks on the four grounds from a calm bar and 9, 4, 1 and 0 from a bar of 30.
- From a bar of 60 his stop takes the bar to the cap in 4 of 9 walks on an ordinary street.

**What reopens it:** the player says his caret stood over a stop that did little, or overturns the pick. The way back is then a caret only where what she nets reaches the amber line, or counting what a thing already landed in its caret, which the record tall-otter sends to the board first. The review item `docs/review/2026-12-07-gentle-tapir.md` asks for it in play.

## The player's answer: let's try it

The player answered the question `policeman-warning-calm-ground` (may the amber warning over the policeman a patrol car lets out show whenever he is about to stop her, even where his stop costs less than 40; option A, warn always, is the build) with "let's try it" (inbox #2085 in merry-bison). The pick stands: he is careted whenever he is about to stop her, on every ground. The answer is to build it and judge it in play, not a sign-off that the caret reads right where the ground gives part of the stop back, so the review item `docs/review/2026-12-07-gentle-tapir.md` stays and still asks for that; the way back named under "What reopens it" holds.

## The planners' own calls, not for the player

- The closing rate, not his course with her held still.
- Scaled by her sensitivity.
- Inside `expected_impact_at()`, so one number decides the caret.
- The stop kept out of the projected series, so no other caret's share of the decay moves.
- Hollow and flashing through his raised hand.
- Nothing counted at a door's hold.
- No clear-line test, as the doubled caret has none.

## Rejected

- **The peak of the running net for every caret.** As prototyped it differs from today's net on 15,377 of 53,618 ticks of the other rows and puts a caret on things she is already inside (98 ticks: the pigeon flock 53, the wreck that seals a street 45). As designed (gain above what lands now) it shows him in 3 of 9 walks on an ordinary street. Either form shows him in 0 of 9 on calm ground. No entry is opened for it.
- **A catch time by pure pursuit:** a course model, which the entry rules out.
- **Her held still:** a caret for 29 ticks to a runner he never catches; it would need the board.
- **The projection's two straight lines:** up only 0.05 to 1.25 s before the stop in eight of nine walks and never in one.
- **The mark over her head** (it means the day ends; PLAYTEST-05 3), **the doubled red caret** (his catch does not end the day), **a longer hand or a changed stop** (neither gives a caret).

## What each planner conceded and held

- The Opus planner withdrew the peak, the pure-pursuit catch time and the per-sample horizon interface, and took the Fable planner's rule.
- The Fable planner took the Opus planner's door clause, its fifteen walks and its build checks, and conceded that a number following the rim's top is closer than a flat 40 (3.4 against 7.5 points apart over the nine walks, on the prototype's arithmetic).
- Both hold the limit above.

## What this changes in an earlier record, which is not rewritten

The record tall-otter's result (A), that he carries no caret before his stop, held until this build.

## What the build checks

Each new check in `tests/test_event_carets.gd` fails with its change undone (`built/test-failures-with-the-change-undone.txt` of the evidence folder): the override answering 0 (cases 1, 1b, 4, 5 and the drawn carets), the sensitivity left out (case 2), her velocity not subtracted (case 3), the door clause removed (case 5), and the stop lowered (the relationship and every case). That he raises no mark over her head is held by `_test_only_a_lethal_thing_puts_the_mark_over_her_head` of `tests/test_event_parts.gd`, through the same skip of a thing that does not end the day, so no second check stands for him.

The evidence is `docs/evidence/gentle-tapir-policeman-warning-2026-12-08/`.
