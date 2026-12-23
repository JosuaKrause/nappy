extends RefCounted
## **The tiles along the rim of a park of four blocks**, as the generator lays it: how wide its columns and how high its rows
## are, in px, and which of them make a way in. Not a suite: it prints one line of JSON, which `sheet.py` of
## `docs/evidence/sandy-penguin-the-parks-things-as-pictures-2026-12-22/` lays the hedge on. Run by name:
##
##     tools/test.sh probes/park_rim_tiles.gd
##
## The ways in are four of different lengths, since a hedge has to close beside each: on the north the route cell in the middle
## of the side, the road of the street the park took in; on the east three tiles, that road and the tile south of it; on the
## south the cell of that street's western sidewalk; on the west three tiles in a block.

const SEEDS := 40

func run(t: TestRunner) -> void:
	for seed_value in range(1, SEEDS + 1):
		var map := CityGenerator.generate(seed_value, Lattices.game())
		for block in map.calm_blocks_now():
			var lot := map.lot_rect(block)
			var is_a_park := map.starting_purpose(block) == GameEnums.BlockPurpose.PARK
			if is_a_park and map.lot_blocks(block).size == Vector2i(2, 2):
				print("PARK_RIM ", JSON.stringify(_rim(map, lot, seed_value)))
				return
	t.check(false, "a park of four blocks is found in %d cities" % SEEDS)

func _rim(map: CityMap, lot: Rect2i, seed_value: int) -> Dictionary:
	var columns: Array[int] = []
	var rows: Array[int] = []
	for x in range(lot.position.x, lot.end.x):
		columns.append(int(map.grid().size_of(Vector2i(x, lot.position.y)).x))
	for y in range(lot.position.y, lot.end.y):
		rows.append(int(map.grid().size_of(Vector2i(lot.position.x, y)).y))
	var middle := lot.position + lot.size / 2
	var road := map.route_cells().rect_of(map.route_cells().cell_of(middle))
	var beside := map.route_cells().rect_of(map.route_cells().cell_of(road.position - Vector2i.ONE))
	var ways_in := {
		"n": range(road.position.x - lot.position.x, road.end.x - lot.position.x),
		"e": range(road.position.y - lot.position.y, road.end.y - lot.position.y + 1),
		"s": range(beside.position.x - lot.position.x, beside.end.x - lot.position.x),
		"w": range(4, 7),
	}
	return {"seed": seed_value, "lot": [lot.position.x, lot.position.y], "columns": columns, "rows": rows, "ways_in": ways_in}
