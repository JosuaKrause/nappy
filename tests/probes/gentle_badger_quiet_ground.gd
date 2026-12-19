extends RefCounted
## What the dawn of day 1 leaves loud on the tutorial route's quiet ground (`TutorialRoute.quiet_ground()`: the
## dog walker's street and the junction box at each end of it, the one she comes onto it by going to the park and
## the one she comes onto it by going home), by game seed (`QUIET_SEEDS`, a list "a,b,c" or a range "a:b", both
## ends in; default 1:150): one `QUIET` line a plan that counts against her line and is over the walking decay on
## that ground (`EventPlan.is_loud_on()`), with its row, its tile and whether it is one of the day's lessons or
## a fixed part (the seals), and a `QUIETSEED` line a seed with the counts of rows placed. The rule keeps every
## row it judges off the ground, so what is left on it is the lessons (stood before the rule is told) and what
## a phase before the tutorial's stands. Run by its path: `tools/test.sh probes/gentle_badger_quiet_ground.gd`.
## A measurement, not a test: it plans a generated city a seed and has no expected result to fail on.

func run(t: TestRunner) -> void:
	var seeds := _seeds()
	var lessons := {}
	for slot in TutorialLessons.layout_for(DaySpec.TutorialWalk.FIRST).slots():
		lessons[slot.row_id()] = true
	var loud_total := 0
	var plans_total := 0
	var by_row := {}
	var by_row_all := {}
	for seed_value in seeds:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var route := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var spec := DaySpec.for_day(1)
		map.clear_day_holds()
		for segment in map.street_network().around_blocks(
				Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			map.hold_segment(segment.key(), HeldStreets.Why.HOME)
		var tree := RouteTree.for_day(map, 1, route)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, {},
				map.held_streets(), route)
		var dawn := GameDawn.of(spec, rng, map).on(tree).standing(seals).tutorial(route).planned()
		var ground: Array[Rect2] = []
		for unit in route.quiet_ground():
			ground.append(map.tile_rect_to_world(unit).grow(_grow()))
		var placed := 0
		var loud := 0
		for plan in dawn.events().placements():
			if not plan.is_placed():
				continue
			placed += 1
			by_row_all[plan.row_id()] = int(by_row_all.get(plan.row_id(), 0)) + 1
			if not plan.counts_against_the_line():
				continue
			for rect in ground:
				if plan.is_loud_on(rect):
					loud += 1
					var kind := "lesson" if lessons.has(plan.row_id()) else "other"
					by_row[kind + " " + plan.row_id()] = int(by_row.get(kind + " " + plan.row_id(), 0)) + 1
					print("QUIET seed %d %s %s at %s" % [seed_value, kind, plan.row_id(),
							RunTrace.tile(map.world_to_tile(plan.placed_at()))])
					break
		print("QUIETSEED seed %d placements %d placed %d loud_on_quiet_ground %d" % [seed_value,
				dawn.events().placements().size(), placed, loud])
		loud_total += loud
		plans_total += placed
	print("QUIETTOTAL seeds %d placed %d loud_on_quiet_ground %d by row %s" % [seeds.size(), plans_total,
			loud_total, by_row])
	print("QUIETROWS %s" % [by_row_all])
	t.check(seeds.size() > 0, "the probe walked some seeds (%d)" % seeds.size())

## `QUIET_GROW` pixels the quiet ground is grown by, 0 by default: a run with a margin shows the probe sees the rows
## standing beside the ground, so a count of 0 on the ground itself is not a probe that finds nothing.
static func _grow() -> float:
	return float(OS.get_environment("QUIET_GROW")) if OS.get_environment("QUIET_GROW") != "" else 0.0

static func _seeds() -> Array[int]:
	var spec := OS.get_environment("QUIET_SEEDS")
	if spec == "":
		spec = "1:150"
	var seeds: Array[int] = []
	if spec.contains(":"):
		var ends := spec.split(":")
		for value in range(int(ends[0]), int(ends[1]) + 1):
			seeds.append(value)
	else:
		for part in spec.split(","):
			seeds.append(int(part))
	return seeds
