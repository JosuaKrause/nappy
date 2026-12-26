extends RefCounted
## Measurement probe (never committed), today's tree: the time to lay a city and to plan a day, by stage.
## Stages mirror what the game's dawn does (`DayPlanner._plan_a_day()`), without the run around it.

const BASE := 90210
const STEP := 31
const SEEDS := 10
const DAYS: Array[int] = [1, 2, 5, 9, 14]

func _now() -> int:
	return Time.get_ticks_usec()

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	for i in SEEDS:
		var seed_value := BASE + i * STEP
		var t0 := _now()
		var map := CityGenerator.generate(seed_value)
		print("GEN %d %d attempts=%d" % [seed_value, _now() - t0, map.city_seed() - seed_value + 1])
		t0 = _now()
		var sites := MastSites.compute(rows, map)
		print("ST %d 0 masts %d" % [seed_value, _now() - t0])
		for day in DAYS:
			var marks := {}
			var s := _now()
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			marks["repaint"] = _now() - s
			s = _now()
			var tree := RouteTree.for_day(map, day, null)
			marks["tree"] = _now() - s
			var spec := DaySpec.for_day(day)
			s = _now()
			var region_plan := RegionPlanner.plan_day(rows, map, spec, tree)
			marks["regions"] = _now() - s
			s = _now()
			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("dawn_time closures:%d:%d" % [i, day])
			var closures := ClosurePlanner.plan_day(rows, map, spec, closure_rng, tree, region_plan)
			map.close_streets(closures)
			marks["closures"] = _now() - s
			map.clear_day_holds()
			for closure in closures:
				map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
			for segment in region_plan.wall_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.WALL)
			for segment in region_plan.door_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
			if spec.keeps_the_home_streets_clear():
				for segment in map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
					map.hold_segment(segment.key(), HeldStreets.Why.HOME)
			var boundary := {}
			for segment in region_plan.wall_segments():
				boundary[segment.key()] = true
			for segment in region_plan.door_segments():
				boundary[segment.key()] = true
			for rect in region_plan.walled_alleys():
				boundary[rect.position] = true
			for rect in region_plan.door_alleys():
				boundary[rect.position] = true
			s = _now()
			var seal_rng := RandomNumberGenerator.new()
			seal_rng.seed = hash("dawn_time seals:%d:%d" % [i, day])
			var seals := SealPlanner.plan_day(rows, map, spec, tree, seal_rng, boundary, map.held_streets(),
					null, region_plan.door_plans())
			for seal in seals:
				seal.stand_as_a_seal()
			marks["seals"] = _now() - s
			var doors := PackedVector2Array()
			for body in region_plan.door_plans():
				doors.append(body.placed_at())
			var standing: Array[EventPlan] = []
			standing.append_array(seals)
			standing.append_array(region_plan.wall_plans())
			for body in region_plan.wall_plans():
				body.stand_in_the_wall()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("dawn_time events:%d:%d" % [i, day])
			s = _now()
			var dawn := GameDawn.of(spec, rng, map).on(tree).masts(sites).doors(doors).standing(standing).undrawn().planned()
			marks["build_day"] = _now() - s
			s = _now()
			GameDawn.draw_every_unit(dawn)
			marks["draw_all_units"] = _now() - s
			for k: String in marks:
				print("ST %d %d %s %d" % [seed_value, day, k, marks[k]])
	t.check(true, "dawn time probe ran")
