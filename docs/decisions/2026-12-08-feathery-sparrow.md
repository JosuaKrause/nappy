# feathery-sparrow — The sidewalk-is-blocked thought never sends her into a noise · 2026-12-08

Entry: "The sidewalk-is-blocked thought sends her back over the street she crossed for the dog walker". Step 2 of the joint plan of the record olive-yak. Evidence: `docs/evidence/feathery-sparrow-dog-walker-crossing-2026-12-08/`. The player's words: inbox #2066 in velvet-kestrel. The tutorial's lessons and their order are kept.

## What was built

**The guard (the plan's 2b).** `FarSidewalk.is_a_way_across()`, the one test both cross thoughts ask (`SeenThings._crossing_answers()`, `CrossStreetWatcher`), also asks that no thing in her sight is louder than the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`) on the far stretch, read with `EventInstance.loudest_at()` at the lane of that stretch farthest from the thing, at the point of that lane nearest it along the street. A cross thought, of either kind, is never the move into a noise she can see. Tests: `tests/test_far_sidewalk.gd` (six cases: loud on the far sidewalk, her own sidewalk's field across the street, a field past the stretch's end, under the decay, out of reach, her own side staying on it), `tests/test_seen_things.gd` (the dog walker is *cross* beside nothing loud and *keep away* with a stall's noise on the far sidewalk), `tests/test_hint_watchers.gd` (a shut sidewalk whose far stretch a loud thing's field reaches asks no thought). With the check removed from `is_a_way_across()`, the new cases fail in each of the three suites.

**Not built: the plan's 2a, in either of its two forms.** The probe decided against both, and against a third layout the plan does not name.

## The geometry the plan did not have

Day 1's first lesson street runs between the arrival box (junction 0) and the box before the dog walker's street (junction 1); the stall stands on its far sidewalk, from the middle, 64 to 74 px short of junction 1; the dog walker comes down the next street toward junction 1. When his thought goes up she is at 4.2 to 4.4 s on that street, 6 to 9 tiles short of junction 1, so the nearest crosswalk across it is the one at junction 0, behind her, and the probe's walker crosses there and lands 3 tiles from the stall. A player who obeys "cross at the crosswalk" can do the same, and the stall then shuts the sidewalk she is on.

## What each option measured (seeds 1 to 30, both walks; `layout-options/seeds-1-30.txt`)

| | thought back over the street (walks) | dog walker's cross | stall's fine, far | other |
|---|---|---|---|---|
| main | 22 of 30 | 30 | 29 | the stall asks on 28 |
| **the guard alone (built)** | **0** | 29 | 29 | the stall asks on 14, no thought follows |
| the send ground starting 3 tiles past the stall (2a, first form) + guard | 0 | 29 | 29 | **13 of 30 walks get a sidewalk-is-blocked thought**; the stall asks on 0; his lead from first whole sight falls to 1.0 to 1.6 s |
| the stall's slot from the arrival box (2a, fallback) + guard | 0 | 29 | **14** | the stall stands on the crosswalk's landing tile, asks on 14 |
| the stall's slot at the far end + guard (not in the plan) | 0 | 29 | 27 | the stall asks on 14 |
| the stall's slot at the far end, no guard | 28 | 30 | 27 | |

The send that waits for the stall to be behind her cuts his lead to a second or so and frees the line for stray sidewalk-is-blocked thoughts that his long first thought used to cover. The slot moves each cost lesson (2)'s own thought or put the stall under the landing. The guard alone costs neither.

## Numbers, before and after the guard (450 seeds, both walks; `probe/`)

- Thought back over the street she crossed, walks: 372 to 0.
- The dog walker's *cross*: 450 to 447 of 450 (the three are walks where another thing's noise is on the far stretch abreast of him: *keep away* in its place, as the guard says it must be where that is true). The plan asked at least 440.
- The stall's *fine, far*: 428 to 428.
- The stall as the first asker after the crossing: 432 to 203 asks, and **0 thoughts**. The plan asked for 0 asks, which only the send that waits for the stall gives, and that costs what the table says.
- Frames holding two texts: 0 to 0.
- Every other thought line compared (the `SHOWS` lines, 900 sequences, sidewalk-is-blocked thoughts dropped from both): 128 differ, 103 of them by one thought added after the dog walker's (a *not that way*, whose turn the line gets once the thought back over the street no longer takes it: of the leaf blower 303 to 364, of the cafe tables 116 to 137), the rest mostly *cross* of the yeller or the leaf blower said as *keep away* where the guard applies, and a few reorderings. Step 3 of the plan owns *not that way*.
- The game's own run (seed 6, the striped-newt walk, windowed): the dog walker's thought at 4.5 s, the crossing, the stall near at 8.2 s, and no sidewalk-is-blocked thought.

## Rejected

- 2a's send ground and its fallback slot (the table). The plan's stop line reads a lead too short as "she cannot act in the time it gives"; 1.0 to 1.6 s is that.
- A count of its own or a tutorial-only silence: the guard is the one rule both cross thoughts share.

## Open

The pick of the record sunny-tapir, that the dog walker is in view while the stall is still ahead, is kept, because its alternative measured worse. The overlap in time stays; the harm of it, a thought that sends her back, is what the guard removes. Whether the stall's silent ask is fine is the review item's question.
