priority: next

# gentle-squirrel — A café's tables never stand inside a moving van, a delivery van or a works fence · filed 2026-12-14

**Source: a measurement, not the player.** The height trial of the pull request #2275 (the entry plaid-puffin) came across it: the day plan sometimes puts a café's tables on the same ground as a moving van, a delivery van or a works fence, so the two stand inside each other. It happened 11 times in 40 runs; one case is seed 901, day 7, about 28.7 s in, run with `--route mark,task,calm,home`. No playtest file holds it, no entry covers it, and no record states what may share ground (searched with `tools/decisions.sh --in all café` and in the queue for what may share ground).

**What is wrong.** A café's tables and a moving van, a delivery van or a works fence are placed on one stretch of ground at once, and what is drawn and solid there overlaps: tables through a van's body, or a fence through the tables.

**Item.** [a-cafes-tables-and-a-vehicle-or-fence-never-share-ground.md](a-cafes-tables-and-a-vehicle-or-fence-never-share-ground.md).

**Proposed, not asked for:** the band `next`; that the fix is a check before a placement is accepted and not a repair afterwards (**events** and **city**: closures and events are checked before they are accepted); and which of the two is moved or refused when they collide, which is the builder's to pick. Whether other kinds of ground-sharing exist is not known from this measurement.
