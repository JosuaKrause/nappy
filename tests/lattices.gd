class_name Lattices
extends RefCounted
## **The street lattices a suite stands its ground on** (`StreetLattice`): the game's own, and one
## whose two directions differ. A helper, not a suite: the runner loads only `test_*.gd`.

static var _game: StreetLattice = null

## The lattice the game lays its cities out on, made once a process and never written to.
static func game() -> StreetLattice:
	if _game == null:
		_game = StreetLattice.of_the_game()
	return _game

## The game's streets running up the screen.
static func up() -> StreetSection:
	return game().up()

## The game's streets running across the screen.
static func across() -> StreetSection:
	return game().across()

## The wider of the game's two roads, in px: what a horn has to leave her time to cross whichever street
## the car is on.
static func widest_road_px() -> float:
	return maxf(up().road_px(), across().road_px())

## **A lattice whose streets are seven tiles wide up the screen and six across it**, on blocks of
## `block` tiles with sidewalks of `sidewalk`: what holds a reader to asking for the street it
## means, since one that takes the other direction's number is right on the game's lattice and wrong
## on this one. The road is what is left between the sidewalks.
static func seven_up_six_across(block: int, sidewalk: int) -> StreetLattice:
	return StreetLattice.new(block, sidewalk, 6 - 2 * sidewalk, 7 - 2 * sidewalk)
