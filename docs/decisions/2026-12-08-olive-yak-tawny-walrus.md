# olive-yak — Not that way only where that way is open · 2026-12-09

Entry: "Not that way only where that way is open", step 3 of the joint plan of the record olive-yak, as the signed forks plan (`not-that-way-forks`, Fable and Opus, copied to `docs/evidence/olive-yak-not-that-way-open-2026-12-09/plan/plan.md`) changes it, on top of step 2's record feathery-sparrow (`tools/decisions.sh feathery-sparrow`). Evidence: `docs/evidence/olive-yak-not-that-way-open-2026-12-09/`. The player's words: inbox #2066 in velvet-kestrel, the second statement (a bubble that teaches nothing or something wrong does not appear or is altered); the tutorial's lessons and their order are the player's and are kept (gentle-owl #1253).

## The reading of the player's words, open to overturn

"That's loud. Let's not go that way." teaches that she should not go a way that noise reaches. It is false when the way is shut anyway (the thing stands beyond a sealed street mouth or a closed tile: the barrier, not the noise, is why she cannot go there), when the street is not the one straight on, and when it goes up for under a second and is replaced before it can be read. The reading: it is said only of a thing on the tiles of the street straight on, with that street open to her up to the thing, after a second the player can read it. A thing across the street her way goes on along is *cross* while she is on its side and *fine, far* once she is across (step 2's rule, kept).

## What is built

- **(c) `OpenStreet`** (`src/player/hints/open_street.gd`): a street is open to her when no tile from her tile to the thing's, one whole tile at a time along the street's axis, and across its six tiles each side, is shut by a body or closed. The thing's own tiles are skipped, so a thing that is itself what shuts the street keeps *not that way* (day 2's crash in the route's mouth). Junction boxes are never the street's tiles. The earlier build walked 32 px and could step past a tile; the unit test places a body in each of the 32 places of her tile.
- **(e) On the street straight on:** `SeenThings._case_of` returns no *not that way* for a thing whose tile does not run along the straight-on street's axis.
- **(d) The wait, `SeenThings.NOT_THAT_WAY_AFTER_SECONDS`, 1.2 s:** counted from the first look that sorts the thing in any case, no case included (`_first_sorted`, reset at each walk's start), with `CLOCK_SLACK` (a millisecond) against float drift. Rejected clocks, each with a test that fails under it: counted from the thing's first sight (a thing seen far away would be offered the moment she turns); counted from the first look that finds it *not that way* (a thing sorted *cross* for a second and then *not that way* would wait again); waiting for every case (it delayed *cross* and *keep away* and broke many existing tests).
- **(a) Where a thing is sorted by her sidewalk:** a thing is sorted against her own sidewalk straight on only while she stands on a sidewalk tile that a street runs along (`CityMap.street_runs_along`), and only if that way is not turned off by the route's line (`HerWay.is_turned_off_by()`, cosine 0.7); at a corner and on the carriageway it is sorted against the route's line.

Every unit test fails under its mutation (the builder's transcript lists each): the walk past the thing; the own box not skipped; the runs test dropped; (e) dropped; the wait 0; the clock from the case; the clock from first sight; (a)'s condition dropped; the corner taken by tile type alone; the reversed order of watchers in `HintWatch`.

## The wait, 1.0 s then 1.2 s

The plan's wait was 1.0 s from the first sorted look, with the escalation to 1.2 and then 1.5 s only if a gate flashed. At 1.0 s one flash was measured: seed 65, her place 18 px toward the wall, instant reader, the cafe tables' *not that way* up 0.1 s before the dog walker's thought took its place (it was first sorted 1.1 s earlier). At 1.2 s no run has a *not that way* standing under 2 s. 1.5 s was not needed. The wait has no margin: a longer one gives the day 2 crash on fewer seeds (at 1.2 s seed 1201 loses it to the food cart's *fine, with room*, up since 6.4 s; seed 1163 gains it), and the count stays 419.

## What was not built

The plan's far-side test (a thing on the far side of a street is *fine, far* only once she is across) is not a separate rule; step 2's sorting against her own sidewalk straight on already says it, and the forks plan names no change.

## What was measured (450 seeds, day 1: 1 to 150 and 1000 to 1299, each range apart; day 2 the line walker)

| Gate | Limit | Measured at 1.2 s, mid place (LINE / CROSSING / HIS) |
|---|---|---|
| "Not that way" walks, day 1 | the ruling on seed 1001: 0 | 0 / 0 / 0 (main 230; the box test removes exactly 148, 1001, 1099, 1130, 1163, 1196, 1217, 1265, 1288 of the 9 / 9 / 3 the sorting alone left) |
| A *not that way* up under 1 s / 2 s | 0 | 0 / 0 on every run at the three places and both readers |
| Back over the street / stall first asker / *keep away* straight after his *cross* / two texts | 0 | 0 |
| The stall's "we're fine", standing 3.8 s or more | 428, 407 on main | 430, 423 |
| His *cross* | at least 440 | 445 (keep away 27, 1129, 1133, 1266, 1279) |
| REACHPEAK over 6, instant / one-second | 6 / 8 | 4 / 6 |
| Day 2 crash | at least 419 | 419, the same seeds with and without the box test; the nine other day-2 walks (26, 42, 147, 1027, 1051, 1151, 1189, 1219, 1232) lose the thought |

Wall and curb places, and the one-second reader, are in the evidence README; every one has no flash and no thought under 2 s.

## Open points for the reviewer

- **The man shouting's *cross*** is on more seeds than the plan's limit of 6 on some runs: the HIS walker's 8 at the middle, the wall and the curb with the instant reader (58, 67, 84, 119, 129, 140, 1111, 1172), 7 with the one-second reader at the middle and the curb (58, 67, 84, 129, 140, 1111, 1172), and the crossing walker's 7 at the curb with the one-second reader (58, 67, 82, 129, 140, 1111, 1172); the line walker's is 4 or 5 everywhere. The limit sits in the forks plan's table headed "450 line walks" and step 2's gate 5 counted walker by walker with no limit, so it is read as the line walker's. **Why they are *cross*:** part (a) sorts a thing against her own sidewalk while she stands on a street's sidewalk tile; the HIS and crossing walkers walk the sidewalk off the line's side, so the man shouting just past a junction is on the street across from her, and *cross* sends her to the far sidewalk, back to the line's side (seed 67: she is on column 56, he is at (53, 98) on the cross street; the review's trace). Main said *between* because it sorted him against the line's sidewalk.
- **What this does to the review item the player judges this step by,** `docs/review/2026-12-08-feathery-sparrow.md` (no new item is filed, the forks plan says so): of its questions, "Does the man shouting read as one to time ('Loud in bursts. Let's pass between them.'), from either sidewalk?" has a different answer on those walks, where he is *cross* from the sidewalk off the line's side; and "Walking straight past him instead, does a 'That's loud. Let's not go that way.' still crowd in?" and "Day 2: does the crash on the road still say 'not that way' where it did?" are the questions this step answers (9 walks of 450 say it on day 1; 419 of 450 on day 2).
- **Seed 1001 and the eighteen walks of its shape (the planners' ruling, `ruling-1001.md` in the not-that-way-forks designs folder).** The thought was said of a thing a tile or two inside the cross street's mouth, past the corner her route turns at; as she rounds that corner on her own route the thing lands up to 10.2 a second (cafe tables) or 11.9 (market stall) on her, over the walking decay (6.0) for 0.4 to 0.5 s, so the thought was not a true lesson and the rim lit on her 0.2 to 1.3 s later. The thought is now said only if the thing's noise at the top of its beat is no more than the decay everywhere on the junction box where her route's line turns off (the box test, `SeenThings._is_quiet_where_her_route_turns()`, no new number). **These eighteen walks (nine on day 1, nine on day 2) now get no thought while the noise still lands on her**; a thought for a thing whose noise reaches the box she turns in ("That's loud. Let's keep our distance.") is a new lesson and an entry the orchestrator files, not built here. **On the 900 measured walks only the crash's thought remains** (419 day-2 walks). The test reads the whole box, so it can refuse a true *not that way* where the thing is loud on a part of the box she never walks; that errs to silence and is accepted. Day 1 "not that way" is 0 at the middle, wall and curb for all three walkers and both readers.
- The wait of 1.2 s is measured to the tenth of a second the probe looks at; a change to the look interval needs the gates again.
