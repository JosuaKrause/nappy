class_name MarkReach
extends RefCounted
## **How far round where she read a mark its task is looked for**, in px, said in blocks and streets and
## worked out from the city's lattice: the circle a task is placed on the edge of, and the wider rings
## day 13's roadblock is looked for in. One owner, asked by the resistance, which places the task
## (`ResistanceDirector`), and by the dawn, which stands the roadblocks it is to find
## (`RuledRoadblockGround`).
##
## Each is a distance in any direction, so where the streets of the two directions differ in width the
## wider one counts: the circle has to reach past the mark's own block and the street beside it
## whichever way her path goes. Model: no node.

## The radius of the circle round her a task is placed on the edge of: one block and the street beside
## it plus half a block, 18 tiles on the game's lattice, 576px: the mark's own block or the next one.
## *(The player: "576px and larger".)*
static func near(lattice: StreetLattice) -> float:
	return lattice.longest_period_px() + _half_a_block(lattice)

## How far out day 13's roadblock is looked for, in turn: the `near()` circle, half a block and a street
## further, and `widest()`. *(The two past the circle are proposed, not asked for: the player's
## "closeby" sets no number.)*
static func rings(lattice: StreetLattice) -> Array[float]:
	return [near(lattice), near(lattice) + _half_a_block(lattice) + lattice.widest_street_px(),
			widest(lattice)]

## The widest a task's row is searched for: a whole block and a street past the `near()` circle, 1,024px
## on the game's lattice. That is the next block out, still nearer than the far side of a district, and what
## the roadblock phase aims to stand day 13's roadblocks within of every stretch of her routes
## (`DawnRoadblocks`).
static func widest(lattice: StreetLattice) -> float:
	return near(lattice) + lattice.longest_period_px()

static func _half_a_block(lattice: StreetLattice) -> float:
	return minf(lattice.up().period_px() - lattice.up().width_px(),
			lattice.across().period_px() - lattice.across().width_px()) * 0.5
