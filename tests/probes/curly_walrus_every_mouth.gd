extends RefCounted
## Measurement for the side streets of the tutorial's walk (`SealPlanner._body_in_a_mouth()`): on seeds 1 to 60, days 1 and
## 2, how many of their mouths have a sidewalk open in the half of the street next to the walk, what shuts them, and how
## many trees and cities `StreetTrees._kept_for_what_shuts_a_side_street()` touches. Not a suite.
##
##     tools/test.sh probes/curly_walrus_every_mouth.gd

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var asked := 0
	var open := 0
	var trees_gone := 0
	var cities := 0
	var used: Dictionary[String, int] = {}
	for number in range(1, 61):
		var map := CityGenerator.generate(number, Lattices.game())
		# A window in every bay of every house, so that every dumpster with a house behind it is moved below one.
		var windows := UpperWindows.new()
		for lot in map.building_lots():
			var front := map.tile_rect_to_world(lot)
			for bay in FrontGrid.new().bays_in(lot.size.x):
				windows.add(Vector2(front.position.x + (bay + 0.5) * FrontGrid.new().bay_width(), front.end.y))
		var bare := StreetTrees._kept_for_what_shuts_a_side_street(map)
		var gone := 0
		for run in StreetTrees.runs(map):
			for offset in map.lattice().streets(not run.horizontal).curb_lanes():
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("street_tree:%d:%d:%d:%d:%d" % [map.city_seed(), 0 if run.horizontal else 1, run.index, run.first, offset])
				for tree in StreetTrees._plant_side(map.lattice(), run, offset, rng, StreetTrees._door_tile(map), {}):
					gone += 1 if bare.has(tree.tile()) else 0
		trees_gone += gone
		cities += 1 if gone > 0 else 0
		for day: int in [1, 2]:
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var tutorial := TutorialWalks.on(map).route_for(DaySpec.for_day(day).tutorial_walk())
			var tree := RouteTree.for_day(map, day, tutorial)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("seals:%d:%d" % [number, day])
			var seals := SealPlanner.plan_day(rows, map, DaySpec.for_day(day), tree, rng, {}, null, tutorial,
					[] as Array[EventPlan], [] as Array[EventPlan], windows)
			for mouth in tutorial.side_street_mouths():
				var segment: StreetNetwork.Segment = mouth[0]
				var at_a := bool(mouth[1])
				var street := map.tile_rect_to_world(segment.tile_rect())
				var long := street.size.x if segment.horizontal else street.size.y
				var shut := {}
				for body in seals:
					if not street.has_point(body.placed_at()):
						continue
					var box := body.shut_ground().box()
					var gap := box.position - street.position if at_a else street.end - box.end
					if (gap.x if segment.horizontal else gap.y) > long * 0.5 + Tuning.PLAYER_BODY_RADIUS:
						continue
					var offset := map.world_to_tile(body.placed_at()) - segment.tile_rect().position
					shut[(offset.y if segment.horizontal else offset.x) < segment.section().road_start()] = true
					used[body.row_id()] = int(used.get(body.row_id(), 0)) + 1
				asked += 1
				if shut.size() < 2 and not tutorial.named_mouths().has(TutorialRoute.mouth_key(segment, at_a)):
					open += 1
					print("OPEN seed ", number, " day ", day, " ", segment.key(), " at_a ", at_a, " shut ", shut)
	print("ASKED ", asked, " open ", open, " trees gone ", trees_gone, " in cities ", cities, " used ", used)
	t.check(true, "ran")
