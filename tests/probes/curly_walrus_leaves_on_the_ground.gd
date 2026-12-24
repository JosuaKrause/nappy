extends RefCounted
## Where the leaves of the man with the leaf blower lie, on every tile he may stand on in
## three cities: which way he faces there, and on how many the leaves reach over a tile of road or wall.
## Not a suite: it prints and asserts nothing.
##
##     tools/test.sh probes/curly_walrus_leaves_on_the_ground.gd

const MapCache := preload("res://tests/city_map_cache.gd")

func run(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("leaf_blower")
	for seed_value: int in [4242, 7, 99]:
		var map := MapCache.of(seed_value)
		var ways := {}
		var kinds := {}
		var wrong := {}
		var stands := 0
		for x in map.size_in_tiles().x:
			for y in map.size_in_tiles().y:
				var tile := Vector2i(x, y)
				if map.tile_at(tile) not in [GameEnums.TileType.SIDEWALK, GameEnums.TileType.PARK, GameEnums.TileType.SQUARE]:
					continue
				stands += 1
				var at := map.tile_to_world(tile)
				var way := PlanBuilder.unplanned_heading(map, row, at)
				ways[way] = int(ways.get(way, 0)) + 1
				kinds[map.tile_at(tile)] = int(kinds.get(map.tile_at(tile), 0)) + 1
				var ground := row.look().ground_ahead(way)
				for point: Vector2 in [ground.position, ground.end - Vector2.ONE, ground.position + Vector2(ground.size.x - 1.0, 0.0),
						ground.position + Vector2(0.0, ground.size.y - 1.0), way * row.look().ground_ahead(way).size]:
					var kind := map.tile_at(map.world_to_tile(at + point))
					if kind in [GameEnums.TileType.ROAD, GameEnums.TileType.CROSSING, GameEnums.TileType.BUILDING]:
						var key := "%s on %s, %s" % [way, map.tile_at(tile), kind]
						wrong[key] = int(wrong.get(key, 0)) + 1
						break
		print("LEAVES seed %d: %d tiles, kinds %s, ways %s, wrong %s" % [seed_value, stands, kinds, ways, wrong])
	t.check(true, "ran")
