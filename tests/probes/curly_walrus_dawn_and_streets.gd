extends RefCounted
## Measurement for the seals of a day (`SealPlanner`): for each seed and day, how many streets have a seal and how many
## are shut whole (on both sidewalks or across the road), how many bodies of each row stand in them, and how long the planning of the seals took. Not a suite.
##
## `SEEDS` is how many seeds from 1 on (3) and `DAYS` which days, with commas (1,5).
##
##     tools/test.sh probes/curly_walrus_dawn_and_streets.gd

func run(t: TestRunner) -> void:
	var seeds := maxi(1, int(OS.get_environment("SEEDS"))) if OS.has_environment("SEEDS") else 3
	var days := (OS.get_environment("DAYS") if OS.has_environment("DAYS") else "1,5").split(",")
	for number in range(1, seeds + 1):
		var map := CityGenerator.generate(number, Lattices.game())
		for named in days:
			var day := int(named)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walk := DaySpec.for_day(day).tutorial_walk()
			var tutorial: TutorialRoute = null if walk == DaySpec.TutorialWalk.NONE else TutorialWalks.on(map).route_for(walk)
			var tree := RouteTree.for_day(map, day, tutorial)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("seals:%d:%d" % [number, day])
			var began := Time.get_ticks_msec()
			var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, rng, {}, null, tutorial)
			var took := Time.get_ticks_msec() - began
			# The ways each street is shut: by a body on its upper or left sidewalk, on the other, or on its road.
			var streets: Dictionary[Vector3i, Dictionary] = {}
			var rows: Dictionary[String, int] = {}
			for body in seals:
				var street := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
				if street != null:
					var into := map.world_to_tile(body.placed_at()) - street.tile_rect().position
					var across := into.y if street.horizontal else into.x
					var ways: Dictionary = streets.get_or_add(street.key(), {})
					ways["road" if street.section().is_road(across) else ("low" if across < street.section().road_start() else "high")] = true
				rows[body.row_id()] = int(rows.get(body.row_id(), 0)) + 1
			var whole := streets.values().filter(func(ways: Dictionary) -> bool: return ways.has("road") or ways.size() > 1).size()
			rows.sort()
			print("SEALS seed %d day %s: %d streets, %d of them whole, %d bodies, %d ms, %s"
					% [number, named, streets.size(), whole, seals.size(), took, rows])
	t.check(true, "ran")
