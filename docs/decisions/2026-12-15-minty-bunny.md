# minty-bunny — How many archways a courtyard has is one number · 2026-12-15

Step B3 of the plan of sandy-penguin. **No city changes by it:** `CityGenerator.COURTYARD_ARCHWAYS` is 1, and the step that changes the streets and the blocks sets it to 2, so that every city changes once. The entry stays open for that, and for a bug of the last night the review found.

## What the player asked

"inner court yards should have two entrances" (PLAYTEST-24 1), read as: in by one archway and out by another, onto a different street. That the two archways are on opposite sides of the court, and that the large court of a joined block has two as well, are the filer's proposals and not the player's words; the plainer alternative was a second archway onto whichever side the roll gives.

## What was built

The number is handed to `generate()` as the least rows are, and kept nowhere: what a court has is asked of its layout (`BlockLayout.passage_rects()`). The first archway is on the side the block's roll gives; the second, at two, on the opposite side, which always has room. A piece of the lot the cut leaves too shallow is joined to its neighbor as beside any archway. A recipe file writes a second archway only where there is one.

The escape is the one reader that needed a rule: a seal stood over the second archway of a court the route goes through and cut the bridge off in 5 of 62 cities. The archways' tiles of such a court are now among the tiles the seals keep clear of, decided before a seal is placed.

## Measured

200 cities a column, the routes on 30 cities of 14 days; the fixture is the plan's longer blocks.

| | game, 1 | game, 2 | fixture, 1 | fixture, 2 |
|---|---|---|---|---|
| blocks with a court | 550 | 554 | 554 | 552 |
| courts reached from two different streets | 108 | 554 | 121 | 552 |
| shorter through than round, in tiles | | 11.4 | | 14.0 |
| walks from the doorstep to a calm place through another court | 0 of 1755 | 1 of 1756 | 0 of 1755 | 0 of 1754 |

So a court is a shortcut on its block and on the way to nothing unless she chooses it. At one archway 60 cities on each lattice are the ones main makes, line for line. The escape at two: both exits reached on the 62 cities and in a further 470 plans.

## Set aside

- **A closure rule for a court's second street**: built first, then removed. A courtyard's streets are never closed, as before (PLAYTEST-20 1).
- **The next-best side where the opposite has no room**: it never fired in 1,106 courts.
- **The robber in the court's middle**, between the two ways: he stays at its inner end ("robber at inner end of the courtyard is fine", crisp-moose 3), judged in play once there are two.
- **The seals' rule for a court with one archway** in the same change: it changes today's escape, so it is an item of its own.
