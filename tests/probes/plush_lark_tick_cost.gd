extends "res://tests/crowd_street_rig.gd"
## **What the crowd's tick costs with her at a junction** (the queue entry plush-lark), where the cars near her are asked
## what she means to their way. Two kinds of run, a `TICK` line each, in ms: the whole tick (`Crowd._physics_process()`),
## mean, the dearest one in a hundred and the dearest, and, on a tree whose crowd keeps that answer (`Crowd._past_her()`),
## the same of a tick's asks alone, done over again after it.
##
## - **a real day**, her walking to and fro over a crosswalk of the main road at a junction, or of the street beside it;
## - **a full junction**: four cars in every lane that comes to it, all of them handed a turn there, and put back as they
##   leave, her standing at the corner or walking over.
##
## It reads nothing a tree from before would miss, so the same file runs on `main`. A machine's load only adds to a run:
## compare the least of a few. Run it with `tools/test.sh probes/plush_lark_tick_cost.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 60
const WINDOW := 900
const DAYS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(31337, 1)]
const HERE := 2

func run(t: TestRunner) -> void:
	for which in DAYS:
		for over_main: bool in [true, false]:
			_a_day(t, which, over_main)
	for walks: bool in [false, true]:
		for main_road: int in [HERE, HERE + 3]:
			_a_full_junction(t, main_road, walks)
	t.check(true, "ran")

func _a_day(t: TestRunner, which: Vector2i, over_main: bool) -> void:
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(2), CityGenerator.generate(which.x, Lattices.game()))
	var map := city.map()
	var row := Tuning.CITY_BLOCKS.y / 2
	var ends := _ends(map.lattice(), map.main_road_corridor(), row, over_main)
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("plush-lark-tick:%d:%d" % [which.x, which.y])
	crowd.start_day(which.y, rng, ends[0])
	_watch(t, crowd, ends, true, "day %d of %d, over %s" % [which.y, which.x, "the main road" if over_main else "the side street"],
			func() -> void: pass)
	city.free()

## Her two ends, from curb to curb over one of the crosswalks at a corner of junction `corridor`, `row`.
func _ends(lattice: StreetLattice, corridor: int, row: int, over_main: bool) -> Array[Vector2]:
	var up := lattice.up()
	var across := lattice.across()
	var low := Vector2(up.start_px(corridor) + up.sidewalk_px() - 5.0, across.start_px(row) + across.sidewalk_px() - 5.0)
	var further := Vector2(up.road_px() + 10.0, 0.0) if over_main else Vector2(0.0, across.road_px() + 10.0)
	return [low, low + further]

func _a_full_junction(t: TestRunner, main_road: int, walks: bool) -> void:
	var map := StreetMap.full(main_road)
	var crowd := a_crowd(t, map)
	crowd.set_physics_process(false)
	var cars: Array[Array] = []
	var keep_them_coming := func() -> void:
		for i in cars.size():
			var car: CrowdAgent = cars[i][0]
			if not is_instance_valid(car) or car.position.distance_to(_middle()) > 420.0:
				cars[i][0] = null
		_fill_up(crowd, cars)
	_watch(t, crowd, _ends(map.lattice(), HERE, HERE, true), walks, "a full junction of %s, her %s" \
			% ["the main road" if main_road == HERE else "ordinary streets", "walking over" if walks else "at the corner"], keep_them_coming)
	free_crowd(crowd)

func _middle() -> Vector2:
	return Vector2(Lattices.up().middle_px(HERE), Lattices.across().middle_px(HERE))

## Four cars in every lane that comes to the junction, the ones gone put in again where there is room.
func _fill_up(crowd: Crowd, cars: Array[Array]) -> void:
	if cars.is_empty():
		for vertical: bool in [true, false]:
			for goes: float in [1.0, -1.0]:
				for back in 4:
					cars.append([null, vertical, goes, back])
	for slot in cars:
		if slot[0] != null:
			continue
		var vertical: bool = slot[1]
		var goes: float = slot[2]
		var street := Lattices.game().streets(vertical)
		var crossing := Lattices.game().cross_streets(vertical)
		var edge := crossing.start_px(HERE) if goes > 0.0 else crossing.end_px(HERE)
		var along := edge - goes * (50.0 + 80.0 * float(slot[3]))
		var lane := CrowdLanes.road_lane(street, goes)
		var at := Vector2(CrowdLanes.lane_centre(street, HERE, lane), along) if vertical \
				else Vector2(along, CrowdLanes.lane_centre(street, HERE, lane))
		if cars.any(func(other: Array) -> bool: return other[0] != null and (other[0] as CrowdAgent).position.distance_to(at) < 75.0):
			continue
		var placed := crowd.add_recipe_actor("car-%d" % crowd.agent_count(), CrowdAgent.Kind.CAR, at,
				Vector2(0.0, goes) if vertical else Vector2(goes, 0.0), 150.0, 1)
		if placed["error"] != "":
			continue
		var car: CrowdAgent = placed["actor"]
		var turning := 1.0 if int(slot[3]) % 2 == 0 else -1.0
		var turn := CarTurn.into_an_arm(Lattices.game(), vertical, goes, HERE, car.position.x if vertical else car.position.y, HERE,
				CrowdLanes.road_lane(crossing, turning), turning, Vector2i(HERE, HERE))
		car.take_the_turn(turn, maxf(0.0, (turn.entry_point_along() - along) * goes))
		slot[0] = car

func _watch(t: TestRunner, crowd: Crowd, ends: Array[Vector2], walks: bool, what: String, before_each: Callable) -> void:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(ends[0], ends[0].direction_to(ends[1]))
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var asks := crowd.has_method("_past_her")
	var whole: Array[float] = []
	var asking: Array[float] = []
	var most := 0
	var toward := 1
	var waits := 0
	for tick in WARMUP + WINDOW:
		before_each.call()
		var going := Vector2.ZERO
		if walks and waits <= 0:
			var left := ends[toward] - her.global_position
			if left.length() <= Tuning.WALK_SPEED * STEP:
				toward = 1 - toward
				waits = 60
			else:
				going = left.normalized() * Tuning.WALK_SPEED
				her.reset_at(her.global_position + going * STEP, going.normalized())
		waits -= 1
		her.velocity = going
		var began := Time.get_ticks_usec()
		crowd._physics_process(STEP)
		var took := float(Time.get_ticks_usec() - began) / 1000.0
		if tick < WARMUP:
			continue
		whole.append(took)
		if asks:
			var cars := crowd.agents().filter(func(agent: CrowdAgent) -> bool: return agent.lane().kind() == CrowdAgent.Kind.CAR)
			var answers: Dictionary = crowd.get("_answers")
			answers.clear()
			began = Time.get_ticks_usec()
			for car: CrowdAgent in cars:
				crowd.call("_past_her", car)
			asking.append(float(Time.get_ticks_usec() - began) / 1000.0)
			most = maxi(most, cars.size())
	print("TICK %s: whole %s%s" % [what, _in_words(whole), "; asks %s, %d cars at most" % [_in_words(asking), most] if asks else ""])
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()

func _in_words(times: Array[float]) -> String:
	times.sort()
	var sum := 0.0
	for one in times:
		sum += one
	return "mean %.2f, 1 in 100 %.2f, dearest %.2f" % [sum / times.size(), times[int(times.size() * 0.99)], times[-1]]
