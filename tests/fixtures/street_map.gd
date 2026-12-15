class_name StreetMap
extends RefCounted
## **A full-size map with nothing on it but its streets**, painted the way every generated city's
## are (`StreetLayout.lay()`): the whole lattice of sidewalks, roads and crossings round blocks that
## are all `BUILDING`, with the main road on a corridor of the caller's choosing.
##
## **For a suite whose subject reads the streets** — the crowd, navigation, siting — and only for
## one interaction or edge case on them (writing-tests, "Which map a test uses"). It has no home,
## no calm ground and no block plans, so it is never the map of a booted day or of a measurement: a
## day planned on it plans hundreds of events with nowhere to win. Full size because the street
## network and the crowd's corridors are fixed to the whole lattice (`Tuning.CITY_BLOCKS`), and on a
## smaller map the crowd's lanes run on past its edge.

## The main road's corridor when a caller names none: a vertical corridor inland of the city's
## edge, as the generator's own draw always is.
const MAIN_ROAD := 5

## The streets of a full-size map, with the main road on vertical corridor `main_road` and a
## precinct on each of `precincts`, `(axis, corridor, first block, last block)` with axis 0 for a
## horizontal street and 1 for a vertical one, painted as the generator paints them, on `lattice`'s
## streets.
static func full(main_road := MAIN_ROAD, precincts: Array[Vector4i] = [],
		lattice := Lattices.game()) -> CityMap:
	var map := CityMap.new(lattice)
	map.lay_main_road(main_road)
	for span in precincts:
		map.add_precinct(span)
	map.index_posts()
	StreetLayout.lay(map)
	return map

## The centre of the first `CROSSING` tile of `map` on an east-west carriageway lane, at a junction off the
## main road, or `INF`.
static func a_zebra(map: CityMap) -> Vector2:
	var across := map.lattice().across()
	var up := map.lattice().up()
	for y in range(1, map.size_in_tiles().y - 1):
		if across.offset_at(y) < 0 or not across.is_road(across.offset_at(y)):
			continue
		for x in range(12, map.size_in_tiles().x - 16):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.CROSSING:
				continue
			if map.tile_at(tile - Vector2i(5, 0)) != GameEnums.TileType.ROAD:
				continue
			if map.is_main_road(true, up.index_at(x + 2)):
				continue
			return map.tile_to_world(tile)
	return Vector2.INF

## The row of the first road lane that comes to `map`'s main road from the west, or -1.
static func lane_to_the_main_road(map: CityMap) -> int:
	var across := map.lattice().across()
	var up := map.lattice().up()
	for y in range(1, map.size_in_tiles().y - 1):
		if across.offset_at(y) == across.road_start() \
				and map.tile_at(Vector2i(up.start_of(map.main_road_corridor()) - 4, y)) \
						== GameEnums.TileType.ROAD:
			return y
	return -1
