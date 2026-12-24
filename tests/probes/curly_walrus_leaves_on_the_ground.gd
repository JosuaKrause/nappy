extends RefCounted
## Where the leaves of the man with the leaf blower lie, on every tile he may stand on in
## three cities: which way he faces there, how many the day refuses him since the leaves have no ground there either
## way (`GroundAheadRule`), and on how many of the others what lies ahead of him has not the ground it needs, looked at
## place by place: the road, a wall, a tree's pit, a tree or anything solid of a park, or a street for a man off it.
## Not a suite: it prints and asserts nothing.
##
##     tools/test.sh probes/curly_walrus_leaves_on_the_ground.gd

const MapCache := preload("res://tests/city_map_cache.gd")

func run(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("leaf_blower")
	for seed_value: int in [4242, 7, 99]:
		var map := MapCache.of(seed_value)
		var fixtures := map.fixtures()
		var rule := GroundAheadRule.new(map)
		var nobody: Array[EventPlan] = []
		var ways := {}
		var wrong := {}
		var stands := 0
		var refused := 0
		var in_parks := 0
		for x in map.size_in_tiles().x:
			for y in map.size_in_tiles().y:
				var tile := Vector2i(x, y)
				if not row.stands_on(map.tile_at(tile)) or fixtures.refused_tiles().has(tile):
					continue
				stands += 1
				var at := map.tile_to_world(tile)
				var way := PlanBuilder.unplanned_heading(map, row, at)
				var plan := EventPlan.new(row, at)
				plan.face(way)
				if not rule.allows(plan, tile, nobody, nobody):
					refused += 1
					continue
				ways[way] = int(ways.get(way, 0)) + 1
				var ground := BodyStance.of(map, row, at, way).ground_ahead()
				var what := {}
				for px in range(floori(ground.position.x), ceili(ground.end.x), 4):
					for py in range(floori(ground.position.y), ceili(ground.end.y), 4):
						var kind := map.tile_at(map.world_to_tile(Vector2(px, py)))
						if kind != map.tile_at(tile) and not (kind == GameEnums.TileType.PLAYGROUND and not map.is_street(tile)):
							what[GameEnums.TileType.find_key(kind)] = true
				if fixtures.has_a_pit_under(ground):
					what["a tree's pit"] = true
				var park := map.park_furniture(map.lot_holding(at)) if map.tile_at(tile) == GameEnums.TileType.PARK else null
				if park != null:
					in_parks += 1
					if park.trees().any(func(tree: ParkFurniture.Planted) -> bool: return ground.has_point(tree.at())):
						what["a park's tree"] = true
					if park.solids().any(func(thing: ParkFurniture.Standing) -> bool: return ground.intersects(thing.foot())):
						what["something of a park"] = true
				if not fixtures.standing_in(ground).is_empty():
					what["a fixture"] = true
				if not what.is_empty():
					var corner := "corner" if map.is_street(tile) and map.pavement_inward(tile) == Vector2i.ZERO else "side"
					var key := "%s %s: %s" % [GameEnums.TileType.find_key(map.tile_at(tile)), corner, ", ".join(what.keys())]
					wrong[key] = int(wrong.get(key, 0)) + 1
		print("LEAVES seed %d: %d tiles, %d refused, %d of the others in parks, ways %s" % [seed_value, stands, refused, in_parks, ways])
		for key: String in wrong:
			print("LEAVES   wrong %5d  %s" % [wrong[key], key])
	t.check(true, "ran")
