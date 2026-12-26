extends RefCounted
## **How many building pieces the generator makes that are one tile deep**, and what each one stands
## beside, printed so a change to the cuts can be shown to remove them. Not a suite: it prints
## rather than asserts. Run by name:
##
##     tools/test.sh probes/no_one_tile_buildings.gd
##
## Per seed of the sweep, every lot `CityMap.building_lots()` holds is counted, and each one a
## single row deep is filed under the tile types directly north and south of it (what the cut
## went round). `NOT_DEEP_TOTAL` is the number of such lots over the whole sweep, and each seed
## prints a `NOT_DEEP_FP` line, the hash of its tiles and of its lots, so the tiles a change moves
## are told from the pieces it only recuts (`grep NOT_DEEP_FP` before and after, and `diff`).

const SEEDS := 300

func run(t: TestRunner) -> void:
	var lots := 0
	var shallow := 0
	var seeds_with := 0
	var by_sides := {}
	var examples: Array[String] = []
	var drawn := {}
	for i in SEEDS:
		var seed_value := 1000 + i * 7919
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var found := false
		print("NOT_DEEP_FP %d tiles %d lots %d" % [seed_value, hash(map.tile_types()), hash(str(map.building_lots()))])
		for lot in map.building_lots():
			lots += 1
			if lot.size.y > 1:
				continue
			found = true
			shallow += 1
			var north := _name(map, lot.position + Vector2i(lot.size.x / 2, -1))
			var south := _name(map, lot.position + Vector2i(lot.size.x / 2, 1))
			var key := "%s/%s w%d" % [north, south, mini(lot.size.x, 3)]
			by_sides[key] = int(by_sides.get(key, 0)) + 1
			var purpose: GameEnums.BlockPurpose = map.starting_purpose(Lattices.game().block_of(lot.position))
			var tagged := "%s %s" % [key, str(GameEnums.BlockPurpose.keys()[purpose])]
			by_sides[tagged] = int(by_sides.get(tagged, 0)) + 1
			if int(drawn.get(key, 0)) < 2:
				drawn[key] = int(drawn.get(key, 0)) + 1
				examples.append("seed %d lot %s %s %s\n%s" % [seed_value, lot, key, str(GameEnums.BlockPurpose.keys()[purpose]), _ascii(map, lot)])
		if found:
			seeds_with += 1
	print("NOT_DEEP lots %d shallow %d seeds_with %d of %d" % [lots, shallow, seeds_with, SEEDS])
	for key: String in by_sides:
		print("NOT_DEEP_KIND %s x%d" % [key, int(by_sides[key])])
	for example in examples:
		print("NOT_DEEP_EXAMPLE ", example)
	print("NOT_DEEP_TOTAL %d" % shallow)
	t.check(true, "printed")

## The block's tiles one character each (B building, S sidewalk, a alley, c courtyard, h home,
## s square, r road), the shallow lot's own tiles as #.
func _ascii(map: CityMap, lot: Rect2i) -> String:
	var block := Lattices.game().block_of(lot.position)
	var around := Lattices.game().block_rect(block).grow(1)
	var text := ""
	for y in range(around.position.y, around.end.y):
		for x in range(around.position.x, around.end.x):
			var tile := Vector2i(x, y)
			if lot.has_point(tile):
				text += "#"
				continue
			match map.tile_at(tile):
				GameEnums.TileType.BUILDING: text += "B"
				GameEnums.TileType.SIDEWALK: text += "S"
				GameEnums.TileType.ALLEY: text += "a"
				GameEnums.TileType.COURTYARD: text += "c"
				GameEnums.TileType.HOME: text += "h"
				GameEnums.TileType.SQUARE: text += "s"
				_: text += "."
		text += "\n"
	return text

func _name(map: CityMap, tile: Vector2i) -> String:
	var type: GameEnums.TileType = map.tile_at(tile)
	return str(GameEnums.TileType.keys()[type])
