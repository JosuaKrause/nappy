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
	return CityMap.period() + CrowdLanes.road_lane(false, direction)

## The world coordinate of the box's low edge along the lane.
static func box_low() -> float:
	return float(BOX * CityMap.period() * Tuning.TILE_SIZE)

## The world y of the centre of the lane a car travelling `direction` drives in.
static func lane_y(direction: float) -> float:
	return (float(lane_row(direction)) + 0.5) * Tuning.TILE_SIZE

## Overrides WorldMap.has_street_lattice.
func has_street_lattice() -> bool:
	return true

## Overrides WorldMap.is_carriageway.
func is_carriageway(tile: Vector2i) -> bool:
	return CityMap.is_road_offset(CityMap.corridor_offset(tile.y))

## Overrides WorldMap.is_crossing.
func is_crossing(tile: Vector2i) -> bool:
	if not is_carriageway(tile):
		return false
	var in_box := tile.x - BOX * CityMap.period()
	return in_box >= 0 and in_box < Tuning.STREET_WIDTH \
			and (in_box < Tuning.SIDEWALK_WIDTH or in_box >= Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH)

## Overrides WorldMap.street_kind_at.
func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
	return GameEnums.StreetKind.ORDINARY
