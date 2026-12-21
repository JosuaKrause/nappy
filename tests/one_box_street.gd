extends WorldMap
## One east-west street across one junction box, ordinary traffic, a zebra on each side of the box:
## the street lattice a car that drives asks about as it gives way (`EventCarDriving`,
## `GiveWay`), answered for that one street and nothing else; each direction has its own lane, the
## row `CrowdLanes.road_lane()` gives it. Open ground everywhere else, so no
## generated map and no seed stands behind a case that hands it to `EventInstance.setup()`.
##
## The answers are the ones `StreetMap.full()` gives for such a lane, read off it: the lattice is
## there, the two sidewalk-deep tiles at each end of the box are crossings on the lane's road rows,
## the street is an ordinary one that gives way, and the carriageway is a corridor's road rows.

## The index of the one junction box (the crossing corridor `GiveWay.box_index()` counts).
const BOX := 1

## The tile row of the lane a car travelling `direction` along the street drives in.
static func lane_row(direction: float) -> int:
	return Lattices.across().period() + CrowdLanes.road_lane(Lattices.across(), direction)

## The world coordinate of the box's low edge along the lane.
static func box_low() -> float:
	return Lattices.up().start_px(BOX)

## The world y of the line of the lane a car travelling `direction` drives in (`CrowdLanes.lane_centre()`).
static func lane_y(direction: float) -> float:
	return CrowdLanes.lane_centre(Lattices.across(), 1, CrowdLanes.road_lane(Lattices.across(), direction))

## Overrides WorldMap.lattice.
func lattice() -> StreetLattice:
	return Lattices.game()

## Overrides WorldMap.is_carriageway.
func is_carriageway(tile: Vector2i) -> bool:
	return Lattices.across().is_road(Lattices.across().offset_at(tile.y))

## Overrides WorldMap.is_crossing.
func is_crossing(tile: Vector2i) -> bool:
	if not is_carriageway(tile):
		return false
	var in_box := tile.x - BOX * Lattices.up().period()
	return in_box >= 0 and in_box < Lattices.up().width() \
			and (in_box < Lattices.game().sidewalk() or in_box >= Lattices.up().width() - Lattices.game().sidewalk())

## Overrides WorldMap.street_kind_at.
func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
	return GameEnums.StreetKind.ORDINARY
