class_name CoolingMachines
extends RefCounted
## **How cooling machines are dealt to the houses' fronts**: how many columns of windows have them, on how many of
## a column's floors, whether in the windows or through the wall under them, and which cage a house has round those
## of its ground floor. `CityKit` has the pictures and says where each may stand.
##
## **One column has one kind of machine and one house one kind of cage.** Homes over each other are cooled alike, and
## one smith made a house's bars. Only what can be reached from the street is caged: the windows of the ground
## floor and, of the machines through the wall, the ones right over it.
##
## **Data, with no roll of its own**: a house deals its machines from here with its own rolls, since the deal reads
## what else stands in a bay.

## How a column is cooled: by machines in its windows, or by ones through the wall under them.
enum Kind { IN_THE_WINDOW, THROUGH_THE_WALL }

## The share of a house's columns of windows that have machines, and of such a column's floors that have one.
const COLUMNS := 0.25
const FLOORS := 0.75

# The shares of the houses by cage, and of the cooled columns by kind; each table adds up to 1. The box of bars and the
# mesh are the two the player likes most (inbox #2631 in grassy-walrus).
const _CAGES: Dictionary[CityKit.Cage, float] = {
	CityKit.Cage.BOX: 0.35, CityKit.Cage.MESH: 0.35, CityKit.Cage.BELLY: 0.12, CityKit.Cage.TOP: 0.1,
	CityKit.Cage.WHITE: 0.08,
}
const _KINDS: Dictionary[Kind, float] = {Kind.IN_THE_WINDOW: 0.85, Kind.THROUGH_THE_WALL: 0.15}

## The cage of every caged window of a house, by the house's one `roll` for it, from 0 to 1.
static func cage(roll: float) -> CityKit.Cage:
	for which: CityKit.Cage in _CAGES:
		roll -= _CAGES[which]
		if roll < 0.0:
			return which
	return CityKit.Cage.BOX

## The kind of a cooled column's machines, by the column's one `roll` for it, from 0 to 1.
static func kind(roll: float) -> Kind:
	return Kind.IN_THE_WINDOW if roll < _KINDS[Kind.IN_THE_WINDOW] else Kind.THROUGH_THE_WALL
