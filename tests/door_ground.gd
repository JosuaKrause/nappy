extends RefCounted
## **The ground a street door's three bodies stand on**, for a suite or a rig that finds a door's
## bodies by where they stand. A helper, not a suite: the runner loads only `test_*.gd`.
##
## A door off the main road stands on its segment's mouth tile, and a main-road door stands
## `RegionPlanner.MAIN_ROAD_DOOR_INSET` tiles further in, so a rig that reads the segment's mouth
## tile (`mouth_rect()`) finds nothing at a main-road door and would pass over it. Reading the
## door's own points (`RegionPlanner.door_positions()`) finds every door's bodies wherever it
## stands.

## The world rect one tile deep and a street wide that centres on `segment`'s door, where its two
## huts and its gate stand.
static func rect(map: CityMap, segment: StreetNetwork.Segment) -> Rect2:
	var points := RegionPlanner.door_positions(map, segment)
	var centre := points[points.size() / 2]
	var tile := float(Tuning.TILE_SIZE)
	var size := Vector2(tile, Lattices.across().width() * tile) if segment.horizontal \
			else Vector2(Lattices.up().width() * tile, tile)
	return Rect2(centre - size / 2.0, size)
