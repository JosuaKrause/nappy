extends "res://tests/crowd_street_rig.gd"
## Measurement probe for golden-pelican, the crowd's cars at real size: how the cars turn on the streets of
## `test_crowd_on_the_players_streets.gd`, whose precincts shut two roads, on the mornings 1 to `LAST` (6), a minute each: on the arc of a
## turn into an arm, on the arc of a half turn, and by reversing where they stand. Run on two revisions of
## `CarStrategy._turn_wait_seconds()`, it says what a longer wait for the lane a half turn lands in gains.
##
##     tools/test.sh probes/golden_pelican_turns_before_a_precinct.gd

const TICK := 1.0 / 30.0

func run(t: TestRunner) -> void:
	var last := OS.get_environment("LAST").to_int() if OS.has_environment("LAST") else 6
	var lattice := Lattices.the_players_streets()
	var all: Array[int] = [0, 0, 0]
	for morning in range(1, last + 1):
		var counted := _a_minute(t, lattice, morning)
		print("PRECINCT morning %d: %d into an arm, %d half turns on the arc, %d reversed where they stood" % ([morning] + counted))
		for i in 3:
			all[i] += counted[i]
	print("PRECINCT in all, a road of %.0f px: %d into an arm, %d half turns on the arc, %d reversed where they stood" % ([lattice.up().road_px()] + all))
	t.check(true, "ran")

func _a_minute(t: TestRunner, lattice: StreetLattice, morning: int) -> Array[int]:
	var map := StreetMap.full(5, [Vector4i(1, 3, 2, 3), Vector4i(0, 5, 5, 7)] as Array[Vector4i], lattice)
	var lights := TrafficSignals.new(map)
	var crowd := a_crowd(t, map, null, lights)
	var middle := map.world_size() * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = morning
	crowd.start_day(2, rng, middle)
	crowd.use_focus(FakeCrowdFocus.new(middle))
	var counted: Array[int] = [0, 0, 0]
	var was_on_an_arc: Dictionary[CrowdAgent, bool] = {}
	var pointed: Dictionary[CrowdAgent, Vector2] = {}
	for frame in roundi(60.0 / TICK):
		crowd.step(TICK)
		for car in crowd.agents():
			if not car.is_car():
				continue
			var on_an_arc := car.lane().is_in_the_arc()
			var before: Vector2 = pointed.get(car, car.heading())
			if on_an_arc and not was_on_an_arc.get(car, false):
				counted[1 if car.lane().turn().is_about_face() else 0] += 1
			elif not on_an_arc and not was_on_an_arc.get(car, false) and before.dot(car.heading()) < -0.5 \
					and car.speed() < Tuning.CAR_TURN_SPEED:
				counted[2] += 1
			was_on_an_arc[car] = on_an_arc
			pointed[car] = car.heading()
	free_crowd(crowd)
	return counted
