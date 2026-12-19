extends RefCounted
## Measurement probe (never committed), the tree of 2026-11-10: the same stages as dawn_time_new.gd.

const BASE := 90210
const STEP := 31
const SEEDS := 10
const DAYS: Array[int] = [1, 2, 5, 9, 14]

func _now() -> int:
	return Time.get_ticks_usec()

func run(t: TestRunner) -> void:
	for i in SEEDS:
		var seed_value := BASE + i * STEP
		var t0 := _now()
		var map := CityGenerator.generate(seed_value)
		print("GEN %d %d attempts=%d" % [seed_value, _now() - t0, map.city_seed() - seed_value + 1])
		t0 = _now()
		var sites := MastSites.compute(map)
		print("ST %d 0 masts %d" % [seed_value, _now() - t0])
		for day in DAYS:
			var marks := {}
			var s := _now()
			var state := CityState.new()
			state.begin_day(map.block_plans, day)
			map.repaint(state)
			marks["repaint"] = _now() - s
			s = _now()
			var tree := RouteTree.for_day(map, day)
			marks["tree"] = _now() - s
			var spec := DaySpec.for_day(day)
			s = _now()
			var region_plan := RegionPlanner.plan_day(map, spec, tree)
			marks["regions"] = _now() - s
			s = _now()
			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("dawn_time closures:%d:%d" % [i, day])
			var closures := ClosurePlanner.plan_day(map, spec, closure_rng, tree, region_plan)
			map.close_streets(closures)
			marks["closures"] = _now() - s
			map.clear_day_holds()
			for closure: RoadClosure in closures:
				map.hold_segment(closure.segment.key(), HeldStreets.Why.CLOSURE)
			for segment: StreetNetwork.Segment in region_plan.walls:
				map.hold_segment(segment.key(), HeldStreets.Why.WALL)
			for segment: StreetNetwork.Segment in region_plan.doors:
				map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
			for segment: StreetNetwork.Segment in map.network.around_blocks(
					Rect2i(map.home_block, Vector2i.ONE)):
				map.hold_segment(segment.key(), HeldStreets.Why.HOME)
			var boundary := {}
			for segment in region_plan.walls:
				boundary[segment.key()] = true
			for segment in region_plan.doors:
				boundary[segment.key()] = true
			for rect in region_plan.alley_walls:
				boundary[rect.position] = true
			for rect in region_plan.alley_doors:
				boundary[rect.position] = true
			s = _now()
			var seal_rng := RandomNumberGenerator.new()
			seal_rng.seed = hash("dawn_time seals:%d:%d" % [i, day])
			var seals := SealPlanner.plan_day(map, spec, tree, seal_rng, boundary, map.held_streets())
			for seal in seals:
				seal.stand_as_a_seal()
			marks["seals"] = _now() - s
			var doors := PackedVector2Array()
			for body in region_plan.door_bodies:
				doors.append(body.position)
			var standing: Array[EventScheduler.Planned] = []
			standing.append_array(seals)
			standing.append_array(region_plan.wall_bodies)
			for body in region_plan.wall_bodies:
				body.stand_in_the_wall()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("dawn_time events:%d:%d" % [i, day])
			var consumed: Array[String] = []
			s = _now()
			var guarded := ResistanceSteps.guarded_row_on(day)
			EventScheduler.build_day(spec, rng, map, CalmAreas.of(map), sites, consumed, [], tree, 0, doors, standing, null,
					EventCatalogue.by_id(guarded) if guarded != "" else null)
			marks["build_day"] = _now() - s
			for k: String in marks:
				print("ST %d %d %s %d" % [seed_value, day, k, marks[k]])
	t.check(true, "dawn time probe ran")
