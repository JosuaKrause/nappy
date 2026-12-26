extends "res://tests/test_resistance_neighbor_walks.gd"
## Measurement for the neighbor who leaves for work and the car crashes on his way, beside another checkout: how each of
## his walks ends, how long he stands still at most, and how he comes past every crash he is ever within `NEAR` of. Not a
## suite: it prints rather than asserts. He is walked as `golden_pelican_the_neighbors_door.gd` walks him, with nobody of
## the crowd about, and she stands at her door throughout.
##
## `FROM` and `TO` are the cities; each is walked on the days `1 + (city + n * 4) % 9` for n below `DAYS` (1). A line
## `WALK city day end seconds longest-stand` for each walk, and `PAST city day tile seconds-near longest-stand gap` for each
## crash, the gap being the px between the middle of his feet and the nearest solid ground of it.
##
##     FROM=1 TO=30 tools/test.sh probes/sunny_trout_the_neighbor_at_a_crash.gd

## How near the middle of a crash he has to come to count as meeting it: over the whole width of a street.
const NEAR := 128.0
const A_STEP := 0.1

## Overrides test_resistance_neighbor_walks.run.
func run(t: TestRunner) -> void:
	var days := maxi(1, int(OS.get_environment("DAYS")))
	for seed_value in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO")) + 1):
		for n in days:
			var day := 1 + (seed_value + n * 4) % 9
			var walker := _morning_neighbor(t, day, seed_value)
			if walker == null:
				print("WALK %d %d nobody" % [seed_value, day])
			else:
				_say_how_he_walks(walker, seed_value, day)
			_free_the_directors()
	_free_city()
	t.check(true, "ran")

func _say_how_he_walks(walker: EventInstance, seed_value: int, day: int) -> void:
	var crashes: Array[EventPlan] = []
	for plan in RunCity.events(_city).plans():
		if plan.row_id() == "car_accident" and plan.is_placed():
			crashes.append(plan)
	var near: Array[float] = []
	var stands: Array[float] = []
	var gaps: Array[float] = []
	near.resize(crashes.size())
	stands.resize(crashes.size())
	gaps.resize(crashes.size())
	gaps.fill(NEAR)
	var time := 0.0
	var standing := 0.0
	var longest := 0.0
	var last := walker.global_position
	while time < LONGEST_WALK and not walker.is_gone() and not walker.is_on_its_way_out():
		var before := walker.global_position
		last = before
		walker.step(A_STEP)
		time += A_STEP
		if walker.is_gone():
			break
		var at := walker.global_position
		standing = standing + A_STEP if at.distance_to(before) < 0.01 else 0.0
		longest = maxf(longest, standing)
		for k in crashes.size():
			if at.distance_to(crashes[k].placed_at()) < NEAR:
				near[k] += A_STEP
				stands[k] = maxf(stands[k], standing)
				gaps[k] = minf(gaps[k], _gap(crashes[k], at))
	var end := "in" if walker.is_gone() else "still-walking" if not walker.is_on_its_way_out() \
			else "no-way-left" if _fewest_road_tiles(last, EventInstance.mover_for(walker.row())) == -1 else "gave-up"
	print("WALK %d %d %s %.1f %.1f" % [seed_value, day, end, time, longest])
	for k in crashes.size():
		if near[k] > 0.0:
			print("PAST %d %d %s %.1f %.1f %.0f" % [seed_value, day,
					_city.map().world_to_tile(crashes[k].placed_at()), near[k], stands[k], gaps[k]])

## The px from `at` to the nearest ground a body of the crash covers.
func _gap(crash: EventPlan, at: Vector2) -> float:
	var ground := crash.body_ground()
	for px in int(NEAR):
		if ground.is_within(at, float(px)):
			return float(px)
	return NEAR
