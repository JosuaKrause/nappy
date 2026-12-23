extends RefCounted
## **What a car that pulls off does to her on a played street**: four crowds, each walked eight ways for a minute on
## the physics tick, printed as one `PULL_OFF_WALK_JSON` line a walk. It asks nothing a branch could have renamed (her
## position in, the crowd's tick, each car's place, heading, speed and own speed out), so the same file runs on main
## and on a branch and the two outputs are compared line by line. A car's reach is worked out here from the horn of
## the road under her (`Tuning.car_horn_time()`) and the rate a car speeds up at (`CarStrategy.CAR_ACCELERATE`):
## the way its nose covers in the horn's seconds, speeding up from the speed it has to its own.
##
## - `places`: a hash of where every walker and car stood on every tick, so two runs whose crowds moved alike print
##   the same one;
## - `horns`, `horn_count`, `sounding`, `points`, `strikes`: as `golden_pelican_horn_walks.gd` counts them;
## - `struck`: each strike in the window as `[tick, car, seconds since that car's horn at her began, -1 for none in the walk]`;
## - `near`: every car that pulled off from a stand with her on the road in its path (as near its line as the
##   strike reaches, `Tuning.CAR_STRIKE_HALF_WIDTH`), nearer than its reach from a stand, as `[tick, car, px from its nose, its own speed, on a crosswalk, on the main road]`: the half of the
##   entry's item no horn can be early enough for;
## - `far`: how many times a car speeding up had her in front of it, within the horn's band of its line, within its reach and beyond the reach of a horn
##   counted at the speed it has, the half a horn counted while it speeds up answers;
## - `stood_for_her`: car-seconds a car stood with her on the road in its path within its reach from a stand, and
##   `stands`, each such stand as `[seconds, how it ended, on a crosswalk, first tick, car]`: `pulled off` with her
##   still there, `she left`, or `walk ended` (a stand the window ends prints only its first three);
## - `standing`: car-seconds every car of the crowd stood, and `in_a_box`: car-seconds a car too slow to strike stood
##   in a junction box (the record pebbly-gecko), and `boxes`, each such stand that ended in the window as
##   `[first tick, seconds, car, whether she stood in its path within its reach from a stand at any tick of it,
##   whether the car ahead of it did so with her, the box and whether the car went up or down the screen]`.
##
## Run it with `tools/test.sh probes/golden_pelican_pull_off_walks.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 300
const WINDOW := 1800
## A city's seed, the day of the crowd.
const CROWDS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(90210, 9), Vector2i(478156010, 13),
		Vector2i(31337, 5)]
const WALKS: Array[String] = ["over the main road mid-block", "over the main road at a crosswalk",
		"over the main road at a crosswalk, standing in its lane", "over a street mid-block",
		"over a street at a crosswalk", "over a street, stopping in its middle", "down the main road", "down a street"]
const RUN_SEED := 2
## A car below this is standing, for the probe.
const STILL := 0.01

var _horns := 0
var _strikes := 0

func run(t: TestRunner) -> void:
	var on_horn := func(_at: Vector2) -> void: _horns += 1
	var on_strike := func(_why: String) -> void: _strikes += 1
	EventBus.car_near_miss.connect(on_horn)
	EventBus.hard_fail_triggered.connect(on_strike)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	for which in CROWDS:
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED),
				CityGenerator.generate(which.x, Lattices.game()))
		for walk in WALKS:
			print("PULL_OFF_WALK_JSON " + JSON.stringify(_walk(city, her, which, walk)))
		RunCity.crowd(city).use_player(null)
		RunCity.crowd(city).use_focus(null)
		city.free()
	her.free()
	EventBus.car_near_miss.disconnect(on_horn)
	EventBus.hard_fail_triggered.disconnect(on_strike)
	t.check(true, "ran")

## How far a car going `speed` covers in `seconds`, speeding up to `own` at `CarStrategy.CAR_ACCELERATE`.
static func _covered(seconds: float, speed: float, own: float) -> float:
	var rate := CarStrategy.CAR_ACCELERATE
	if speed >= own:
		return speed * seconds
	var speeding := (own - speed) / rate
	if seconds <= speeding:
		return speed * seconds + rate * seconds * seconds * 0.5
	return (own * own - speed * speed) / (2.0 * rate) + own * (seconds - speeding)

func _walk(city: City, her: Stroller, which: Vector2i, walk: String) -> Dictionary:
	var map := city.map()
	var path := _path_of(map, walk)
	var points: Array = path[0]
	var waits: Array = path[1]
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pull-off-walks:%d:%d" % [which.x, which.y])
	var start: Vector2 = points[0]
	crowd.start_day(which.y, rng, start)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	crowd.use_bus(EventBus)
	_strikes = 0
	var here := start
	var at := 0
	var step_by := 1
	var waiting := 0
	var places := 0
	var horns: Array[Array] = []
	var sounding := 0
	var points_charged := 0.0
	var near: Array[Array] = []
	var far := 0
	var stood_for_her := 0
	var stands: Array[Array] = []
	var standing := 0
	var in_a_box := 0
	var boxes: Array[Array] = []
	var box_began := {}
	var box_for_her := {}
	var box_behind := {}
	var box_at := {}
	var was := {}
	var horned_at := {}
	var struck: Array[Array] = []
	var speed_was := {}
	var far_was := {}
	var stand_began := {}
	var stand_on_paint := {}
	var main_road := map.main_road_corridor()
	for tick in WARMUP + WINDOW:
		var stride := Tuning.WALK_SPEED * STEP
		var going := Vector2.ZERO
		if waiting > 0:
			waiting -= 1
		else:
			var target: Vector2 = points[at]
			var left := target - here
			if left.length() <= stride:
				here = target
				waiting = waits[at]
				if at + step_by < 0 or at + step_by >= points.size():
					step_by = -step_by
				at += step_by
			else:
				going = left.normalized()
				here += going * stride
		her.global_position = here
		her.velocity = going * Tuning.WALK_SPEED
		_horns = 0
		var strikes_were := _strikes
		crowd._physics_process(STEP)
		var counting := tick >= WARMUP
		var her_tile := map.world_to_tile(here)
		var on_the_road := Tile.is_road(map.tile_at(her_tile))
		var on_paint := map.is_crossing(her_tile)
		var on_main := map.lattice().up().index_at_px(here.x) == main_road
		var horn := Tuning.car_horn_time(map.road_px_at(her_tile)) if on_the_road else 0.0
		var agents := crowd.agents()
		var told := _horns
		var held: Array[CrowdAgent] = []
		var boxed_now: Array[CrowdAgent] = []
		for index in agents.size():
			var agent := agents[index]
			places = hash([places, agent.position])
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var key := agent.get_instance_id()
			var loud := agent.mood().is_startled()
			if counting and loud:
				sounding += 1
			if told > 0 and loud and not was.get(key, false):
				told -= 1
				horned_at[key] = tick
				if counting:
					horns.append([tick - WARMUP, index, roundi(agent.speed())])
			was[key] = loud
			var speed := agent.speed()
			var before: float = speed_was.get(key, speed)
			speed_was[key] = speed
			if counting and speed < STILL:
				standing += 1
			var boxed := speed < Tuning.CAR_STRIKE_MIN_SPEED \
					and map.junction_box_at(map.world_to_tile(agent.global_position)).x >= 0
			if counting and boxed:
				in_a_box += 1
			var forward := agent.heading()
			var offset := here - agent.global_position
			var ahead := offset.dot(forward)
			var across := absf(offset.dot(Vector2(-forward.y, forward.x)))
			# In the horn's band beside its line, and in its path: as near its line as the strike reaches.
			var in_front := on_the_road and ahead > 0.0 and across <= TheCar.half_width(Vector2.DOWN) * 2.0
			var in_its_path := in_front and across <= TheCar.half_width(Vector2.DOWN)
			var own := agent.lane().cruise_speed()
			var nose := TheCar.half_length(Vector2.DOWN)
			var from_a_stand := in_its_path and ahead <= nose + _covered(horn, 0.0, own)
			# A stand with her in front of it, from its first tick to its last.
			var stands_for_her := from_a_stand and speed < STILL
			if from_a_stand and speed < Tuning.CAR_STRIKE_MIN_SPEED:
				held.append(agent)
			if stands_for_her:
				if counting:
					stood_for_her += 1
				if not stand_began.has(key):
					stand_began[key] = tick
					stand_on_paint[key] = on_paint
			elif stand_began.has(key):
				var ended := "pulled off" if from_a_stand and speed >= STILL else "she left"
				if counting:
					stands.append([snappedf((tick - int(stand_began[key])) * STEP, 0.01), ended,
							stand_on_paint[key], int(stand_began[key]) - WARMUP, index])
				stand_began.erase(key)
			# A stand in a junction box, from its first tick to its last, and whether she stood in its path.
			if boxed:
				if not box_began.has(key):
					box_began[key] = tick
					box_for_her[key] = false
					box_behind[key] = false
					var box := map.junction_box_at(map.world_to_tile(agent.global_position))
					box_at[key] = [box.x, box.y, agent.travelling_vertically()]
				box_for_her[key] = box_for_her[key] or from_a_stand
				boxed_now.append(agent)
			elif box_began.has(key):
				if counting:
					boxes.append([int(box_began[key]) - WARMUP, snappedf((tick - int(box_began[key])) * STEP, 0.01),
							index, box_for_her[key], box_behind[key], box_at[key]])
				box_began.erase(key)
			if counting and before < STILL and speed >= STILL and from_a_stand:
				near.append([tick - WARMUP, index, roundi(ahead - nose), roundi(own), on_paint, on_main])
			var main_nose := nose if speed >= Tuning.CAR_STRIKE_MIN_SPEED else 0.0
			var late := in_front and speed > before and ahead - main_nose > speed * horn \
					and ahead - nose <= _covered(horn, speed, own)
			if counting and late and not far_was.get(key, false):
				far += 1
			far_was[key] = late
		# A car in a box whose leader, the nearest car ahead of it in its lane, stands with her in its path.
		for agent in boxed_now:
			if box_behind[agent.get_instance_id()]:
				continue
			var leader := _leader_of(agent, agents)
			if leader != null and leader in held and not box_behind[agent.get_instance_id()]:
				box_behind[agent.get_instance_id()] = [tick - WARMUP, agents.find(leader)]
		if counting:
			points_charged += crowd.sources().total_at(here) * STEP
		if counting and _strikes > strikes_were:
			var striker := crowd.car_that_struck_her()
			var since := -1.0
			if striker != null and horned_at.has(striker.get_instance_id()):
				since = snappedf((tick - int(horned_at[striker.get_instance_id()])) * STEP, 0.01)
			struck.append([tick - WARMUP, agents.find(striker), since])
	for key: int in stand_began:
		stands.append([snappedf((WARMUP + WINDOW - int(stand_began[key])) * STEP, 0.01), "walk ended",
				stand_on_paint[key]])
	return {"seed": which.x, "day": which.y, "walk": walk, "places": places, "horn_count": horns.size(),
			"sounding": snappedf(sounding * STEP, 0.01), "points": snappedf(points_charged, 0.1),
			"strikes": _strikes, "near": near, "far": far,
			"stood_for_her": snappedf(stood_for_her * STEP, 0.01), "stands": stands,
			"standing": snappedf(standing * STEP, 0.1), "in_a_box": snappedf(in_a_box * STEP, 0.1), "boxes": boxes,
			"horns": horns, "struck": struck}

## The nearest car ahead of `agent` in its lane within two car lengths and a half, or null.
func _leader_of(agent: CrowdAgent, agents: Array[CrowdAgent]) -> CrowdAgent:
	var forward := agent.heading()
	var nearest: CrowdAgent = null
	var best := 3.0 * TheCar.least_gap(Vector2.DOWN)
	for other in agents:
		if other == agent or other.lane().kind() != CrowdAgent.Kind.CAR or other.heading().dot(forward) < 0.9:
			continue
		var offset := other.global_position - agent.global_position
		var along := offset.dot(forward)
		if along > 0.0 and along < best and absf(offset.dot(Vector2(-forward.y, forward.x))) < 8.0:
			best = along
			nearest = other
	return nearest

## The points of a walk and the ticks she waits at each, walked there and back for the whole window.
func _path_of(map: CityMap, walk: String) -> Array:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var row := Tuning.CITY_BLOCKS.y / 2
	var main := walk.contains("main road")
	var street := map.main_road_corridor() if main else _an_ordinary_street(map, row)
	var near_curb := up.start_px(street) + up.sidewalk_px() - 8.0
	var far_curb := up.end_px(street) - up.sidewalk_px() + 8.0
	if walk.begins_with("down"):
		var x := up.middle_px(street)
		return [[Vector2(x, across.end_px(row)), Vector2(x, across.start_px(row + 2))], [0, 0]]
	var y := across.end_px(row) + 4.0 * Tuning.TILE_SIZE
	if walk.contains("at a crosswalk"):
		y = _crosswalk_y(map, street, row + 1)
	if walk.ends_with("in its middle") or walk.ends_with("in its lane"):
		# To the line of the lane by her curb, a second and a half there or six, and on over.
		var lane := CrowdLanes.lane_centre(up, street, up.road_lanes()[0])
		var stands := 45 if walk.ends_with("in its middle") else 180
		return [[Vector2(near_curb, y), Vector2(lane, y), Vector2(far_curb, y)], [30, stands, 30]]
	return [[Vector2(near_curb, y), Vector2(far_curb, y)], [30, 30]]

## The middle of the first crosswalk tile across the road of `street` in the corridor of the street across `row`.
func _crosswalk_y(map: CityMap, street: int, row: int) -> float:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var column := up.start_of(street) + up.road_start()
	for along in range(across.start_of(row), across.end_of(row)):
		if map.is_crossing(Vector2i(column, along)):
			return (float(along) + 0.5) * Tuning.TILE_SIZE
	return across.start_px(row)

func _an_ordinary_street(map: CityMap, row: int) -> int:
	var up := map.lattice().up()
	var across := map.lattice().across()
	for street in range(1, Tuning.CITY_BLOCKS.x):
		var open := true
		for along in range(across.end_of(row), across.start_of(row + 2)):
			open = open and map.street_kind(true, street, along) == GameEnums.StreetKind.ORDINARY \
					and Tile.is_road(map.tile_at(Vector2i(up.start_of(street) + up.road_start(), along)))
		if open:
			return street
	return 1
