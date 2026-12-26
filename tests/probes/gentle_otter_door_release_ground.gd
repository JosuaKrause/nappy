extends RefCounted
## gentle-otter: how loud the ground a door lets her out onto can get, walking out of the door from the
## toll, over generated cities.
##
## For each generated city and every day the region wall stands it plans the day with the door's clear
## gap (`Tuning.CHECKPOINT_EVENT_GAP`) and without it, and for every release point of every door body
## (both sides, five lanes across, `_release_points()`) walks her out of the door's own gap from the toll
## (`Tuning.CHAT_EXCITEMENT`) on the worst ground in the city, the meter's peak answered as a ceiling
## (`_peak_walking_out()`: full peak, no telegraph damping, a mover at the nearest point of its route).
## Printed per city (`GENTLE_OTTER_RELEASE`): the release points walked, the highest peak with the gap, the
## highest peak without it and how many of the unguarded walks reach `Tuning.METER_MAX`.
##
## **It is a measurement, not a test**: the suite's check held the guarded peak under `METER_MAX` and asked
## that some unguarded walk reach it "otherwise this sweep is checking nothing", a count that the cities'
## luck moves (whether a day without the gap puts something loud beside a door is the draw's). The rule it
## stood in for is exact and held elsewhere: nothing the day places reaches into a door's gap
## (`tests/test_regions.gd`, `_test_nothing_the_day_places_reaches_into_a_doors_gap`), and the run that
## ended day 7 five times, with its exact distances (`tests/test_checkpoints.gd`,
## `_test_the_run_that_killed_her_five_times`). It reads generated cities because a measurement must come
## from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: `Tuning.CHECKPOINT_EVENT_GAP`,
## `Tuning.CHAT_EXCITEMENT`, `Tuning.METER_MAX`, `Tuning.EXCITEMENT_DECAY_WALKING`, a row's intensity or
## field (the catalogue), `RegionPlanner`'s doors, `DoorClearanceRule` or the generator.
## Run: tools/test.sh probes/gentle_otter_door_release_ground.gd   (prints GENTLE_OTTER lines)

## The cities the figures are read over.
const SEEDS := 6
const BASE_SEED := 771105

var _mast_sites := {}

func run(t: TestRunner) -> void:
	var worst_guarded := 0.0
	var worst_unguarded := 0.0
	var releases := 0
	var unguarded_over := 0
	for i in SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i * 251, Lattices.game())
		_mast_sites[map.city_seed()] = MastSites.compute(Shipped.rows(), map)
		var city_releases := 0
		var city_guarded := 0.0
		var city_unguarded := 0.0
		var city_over := 0
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			RegionDayPlans.repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var region := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree)
			if region.door_plans().is_empty():
				continue
			var doors := PackedVector2Array()
			for body in region.door_plans():
				doors.append(body.placed_at())
			var guarded := _planned_day(map, day, tree, doors)
			var unguarded := _planned_day(map, day, tree, PackedVector2Array())
			# The wall and the door structure stand whatever the catalogue was allowed to place, so
			# both plans carry them.
			guarded.append_array(region.wall_plans())
			guarded.append_array(region.door_plans())
			unguarded.append_array(region.wall_plans())
			unguarded.append_array(region.door_plans())
			for body in region.door_plans():
				for point in _release_points(body):
					var heading := (point - body.placed_at()).normalized()
					city_releases += 1
					city_guarded = maxf(city_guarded, _peak_walking_out(guarded, point, heading))
					var loose := _peak_walking_out(unguarded, point, heading)
					city_unguarded = maxf(city_unguarded, loose)
					if loose >= Tuning.METER_MAX:
						city_over += 1
		print("GENTLE_OTTER_RELEASE seed ", map.city_seed(), " releases ", city_releases, " peak with the gap ",
				"%.1f" % city_guarded, " without ", "%.1f" % city_unguarded, " over ",
				"%.0f" % Tuning.METER_MAX, ": ", city_over)
		releases += city_releases
		worst_guarded = maxf(worst_guarded, city_guarded)
		worst_unguarded = maxf(worst_unguarded, city_unguarded)
		unguarded_over += city_over
	print("GENTLE_OTTER_ALL cities ", SEEDS, " releases ", releases, " highest peak with the gap ",
			"%.1f" % worst_guarded, " without ", "%.1f" % worst_unguarded, " unguarded walks over ",
			"%.0f" % Tuning.METER_MAX, ": ", unguarded_over)

## The run's mast sites on `map` as it was built.
func _masts_of(map: CityMap) -> Array[MastSites.Site]:
	var sites: Array[MastSites.Site] = _mast_sites[map.city_seed()]
	return sites

## The summed field of a day's plan at a point, with the boundary kit collapsed to its strongest —
## the same rule `EventSources.sources_at()` applies, read off plans rather than live
## instances so a whole day can be swept without streaming it in.
func _planned_field_at(plans: Array[EventPlan], at: Vector2) -> float:
	var total := 0.0
	var strongest := 0.0
	for plan in plans:
		if not plan.is_placed() or plan.row().peak() <= 0.0:
			continue
		var gap := plan.distance_from(at)
		if plan.ground_shape() != null and plan.ground_shape().is_segment():
			# The field is a capsule about the body's own spine. Read as a disc grown by the spine's
			# half length, which is the conservative direction: too loud off the axis, never too
			# quiet along it.
			gap = maxf(0.0, gap - plan.ground_shape().spine_half_length())
		if gap > plan.heard_within():
			continue
		var rate := plan.row().emission_at_distance(gap)
		if plan.row().counts_as_one_barrier():
			strongest = maxf(strongest, rate)
		else:
			total += rate
	return total + strongest

## Walks her out of a door from `from` along `heading`, starting at the toll, and answers the
## highest the meter ever reaches before she is clear of the door's own gap. Decay at the worst
## ground in the city, so the answer is a ceiling rather than a measurement of one street.
func _peak_walking_out(plans: Array[EventPlan], from: Vector2,
		heading: Vector2) -> float:
	var decay := Tuning.EXCITEMENT_DECAY_WALKING * City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER
	var step := 4.0
	var seconds_per_step := step / Tuning.WALK_SPEED
	# Only what could possibly reach any point of this walk. A whole day is several hundred plans
	# and the walk asks at forty-odd points; filtering once against the far end of the walk plus the
	# row's own reach costs one distance check each and leaves a handful.
	var near: Array[EventPlan] = []
	for plan in plans:
		if not plan.is_placed() or plan.row().peak() <= 0.0:
			continue
		if plan.distance_from(from) <= Tuning.CHECKPOINT_EVENT_GAP + plan.field_reach():
			near.append(plan)
	var meter := Tuning.CHAT_EXCITEMENT
	var peak := meter
	var walked := 0.0
	while walked <= Tuning.CHECKPOINT_EVENT_GAP:
		var here := from + heading * walked
		meter = maxf(0.0, meter + (_planned_field_at(near, here) - decay) * seconds_per_step)
		peak = maxf(peak, meter)
		walked += step
	return peak

## The release points a door body has: `CheckpointController.CHECKPOINT_RELEASE_MARGIN` past its own solid edge
## on each side of the crossing, sampled across the pavement band because the release preserves
## whatever cross-street offset she walked in on.
func _release_points(body: EventPlan) -> Array[Vector2]:
	var axis: Vector2 = body.faces()
	var across := Vector2(-axis.y, axis.x)
	var clearance := body.obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
			+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
	var points: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for lane: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			points.append(body.placed_at() + axis * side * clearance
					+ across * lane * float(Tuning.TILE_SIZE))
	return points

## One day's catalogue placements against `doors`, with a rig's empty run history — the same call
## `EventManager.start_day()` makes, minus the scars and settled calm a real run carries.
func _planned_day(map: CityMap, day: int, tree: RouteTree,
		doors: PackedVector2Array) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("checkpoint-gap:%d:%d" % [map.city_seed(), day])
	var consumed: Array[String] = []
	var scars: Array[Dictionary] = []
	var used_calm: Array[Vector2i] = []
	return GameDawn.of(DaySpec.for_day(day), rng, map).masts(_masts_of(map)) \
			.calm(CalmAreas.of(map, used_calm)).spent(consumed).scars(scars).on(tree) \
			.doors(doors).plan().placements()

func _placed_count(plans: Array[EventPlan]) -> int:
	var total := 0
	for plan in plans:
		if plan.is_placed():
			total += 1
	return total
