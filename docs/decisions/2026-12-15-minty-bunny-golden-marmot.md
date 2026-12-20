# minty-bunny — A calm courtyard of the escape is not shut by a seal · 2026-12-20


The bug the review of the first step found (`tools/decisions.sh minty-bunny`), fixed with the game as it is: no city changes, one archway or two.

## What was wrong

On the last night the seals kept clear of a chain's way into a court only where the court has more than one (`FinalePlanner._archways_walked_through()` skipped a court with one). A court with one archway is a calm stop of the chain all the same, and a seal could stand over its mouth.

## What was built

The condition is gone: every archway tile a chain carries is an end tile of the walk, and on a street that holds one `SealPlanner._covers_the_walk()` keeps the seals' bodies off every cell the chain carries, decided before a seal is placed. The ground that has to stay clear is the sidewalk in front of the mouth: in the nine shut cities the old seal reached no tile of the archway itself (craters 57.7 px from the nearest, with a reach of 46). The planner's weakest clearance, the end tiles alone, where no place on the street clears the whole way, would therefore take the old place again; no city planned for this or its review comes to it. That was the whole fault. A street that holds such a mouth is sealed with the same picture, a tile to three along from where it stood, and no street is left unsealed or sealed more weakly: of the 13 plans that moved, every street sealed before is sealed after, with the same pictures.

## Measured

The 140 cities of the item (run seeds 1 to 140 on the game's lattice), planned as a straight boot of the last night plans them: the blocks painted as day 14 leaves them, the seals drawn from the run's own `finale` stream of day 14, flooded with every seal's body and hers (`tests/probes/escape_courts.gd`).

| | before | after |
|---|---|---|
| cities where a seal covers a mouth of a court the chains go through | 12 | 0 |
| cities with a court she cannot get into (seeds 26, 27, 35, 39, 74, 78, 80, 128, 135) | 9 | 0 |
| calm stops of the chains not reached, of 626 | 9 | 0 |
| exits reached, of 280 | 280 | 280 |
| streets off the walk with no seal | 0 | 0 |

127 cities have the same seals and the same whole plan, line for line, the 22 that go through no court among them. 13 differ, each by a seal of one street standing one to three tiles from where it stood, the same picture on the same street: the 12 with a covered mouth, and seed 65, where the collapsed frontage stood clear of the mouth (147.5 px from it, with a reach of 110) and on the chain's way across the street to it. The whole plan's fingerprint, the events on the walk included, changes in exactly the 13.

## Where the case is

`tests/finale_rig.gd` plans the nine seeds on day 14's ground, which its other cases do not (they paint day 1): each fails without the fix, one calm stop each, and passes with it. They are the cities of a measurement, since a chain's search over a whole lattice has no hand-drawn map.

## A save from before

A save holds the run (its seed, day and section) and no plan, and a section's brief is its checkpoint, so a section resumed from a save made before this plans again, from the same city and the same stream, and meets the seals as this build places them: 13 cities in 140 have one moved by a tile or three.

## Set aside

- **A seal moved or weakened for a court with one archway only**: the same rule serves both, and a street with a covered mouth never needed another picture.
