extends "res://tests/crowd_street_rig.gd"
## **She steps off the curb of a crosswalk while the traffic has its turn, in front of one car**: a real `Crowd` with one
## car on a map of nothing but streets (`tests/fixtures/street_map.gd`), her standing at the curb until the seconds she
## is waited for are over (`CrosswalkWish`), then stepping out a given number of ticks later, straight across at a given
## pace. The car either stood at its line for her and sets off, or comes at the fastest a car drives. Whether she is let
## across is the wish's, whether the car stops the car's (`CarStrategy`) and what strikes her the crowd's, and the
## fairness contract is the three together, which is why the suite that asks it (`tests/test_crosswalk_step_out.gd`) and
## the probe that sweeps every tick (`tests/probes/plush_lark_step_out.gd`) combine them.

const BUS := preload("res://src/autoload/event_bus.gd")
const TICK := 1.0 / 30.0

## How far behind the curb's edge her middle is while she stands, in px, and whether she stands turned to the road, her
## stroller over the curb, or along it.
var back_by := 1.0
var faces_the_road := false

## Every way the case can be set: whether the street runs up the screen, its lane, which curb she stands at (-1 the
## low one), and whether the car comes at full speed.
func ways() -> Array[Array]:
	var all: Array[Array] = []
	for vertical: bool in [true, false]:
		for lane: int in Lattices.game().streets(vertical).road_lanes():
			for curb: int in [-1, 1]:
				for comes_fast: bool in [false, true]:
					all.append([vertical, lane, curb, comes_fast])
	return all

func in_words(way: Array) -> String:
	return "a street %s, lane %d, her at the %s curb, a car that %s" % ["up" if way[0] else "across", way[1],
			"low" if way[2] < 0 else "high", "comes fast" if way[3] else "sets off"]

## She steps out `after` ticks into the traffic's turn at `pace` px a second. Whether she was struck, where the car stood
## relative to her when she stepped (px ahead of its centre), its speed then, and whether it had stopped by the time she
## was across.
##
## The crowd is stepped by its own whole tick, called by hand (`Crowd._physics_process()`, what the engine calls), since a
## case is some two hundred ticks of one car and there are hundreds of cases: awaited, the suite takes minutes.
func stepped_out(t: TestRunner, map: CityMap, way: Array, after: int, pace: float) -> Dictionary:
	var vertical: bool = way[0]
	var lane: int = way[1]
	var curb: int = way[2]
	var comes_fast: bool = way[3]
	var street := Lattices.game().streets(vertical)
	var crossing := Lattices.game().cross_streets(vertical)
	var direction := CrowdLanes.road_direction(street, lane)
	# The crosswalk the car comes to first, its near half: the side a car that passes it is longest beside her.
	var near := crossing.start_px(2) if direction > 0.0 else crossing.end_px(2)
	var along := near + direction * crossing.sidewalk_px() * 0.5
	var road_low := street.start_px(2) + street.sidewalk_px()
	var road_high := road_low + street.road_px()
	var across := road_low - back_by if curb < 0 else road_high + back_by
	var forward := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	var over := (Vector2.RIGHT if vertical else Vector2.DOWN) * float(-curb)
	var crowd := _the_crowd(t, map)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(Vector2(across, along) if vertical else Vector2(along, across), over if faces_the_road else forward)
	var from := her.global_position
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var met := {"struck": false, "ahead": 0.0, "speed": 0.0, "slowest": INF, "crossed": false}
	bus.hard_fail_triggered.connect(func(_why: String) -> void: met["struck"] = true)
	# The car that sets off is given a second and a half to come to its line while she is waited for.
	var stands_for := 0 if comes_fast else 45
	var wish := crowd.crosswalk_wish()
	var car: CrowdAgent = null
	if not comes_fast:
		car = place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane, near - direction * 90.0, direction, vertical, [],
				Tuning.CAR_SPEED.y)
	else:
		car = place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane, near - direction * 230.0, direction, vertical, [],
				Tuning.CAR_SPEED.y)
	var touch := VehicleTouch.new(car.shape())
	var out_at := stands_for + after
	if stands_for == 0:
		wish.follow(CrosswalkWish.HOLDS_SECONDS, from, Vector2.ZERO)
	for ran in out_at + ceili(street.road_px() / pace / TICK) + 2:
		if ran == stands_for and stands_for > 0:
			wish.follow(CrosswalkWish.HOLDS_SECONDS - stands_for * TICK, from, Vector2.ZERO)
		if ran == out_at:
			met["ahead"] = (from - car.position).dot(forward)
			met["speed"] = car.speed()
		if ran >= out_at:
			her.velocity = her.velocity.move_toward(over * pace, Tuning.ACCELERATION * TICK)
			# A car's body stops her, which the engine's own steps would do.
			if met["struck"] or touch.gap(car.position, car.heading(), her.ground().moved_to(her.global_position + her.velocity * TICK)) >= 0.0:
				her.global_position += her.velocity * TICK
			else:
				her.velocity = Vector2.ZERO
			met["slowest"] = minf(met["slowest"], car.speed())
		crowd._physics_process(TICK)
		if met["struck"]:
			break
	met["crossed"] = absf((her.global_position - from).dot(over)) >= street.road_px()
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	bus.free()
	her.free()
	crowd.clear()
	if met["struck"]:
		# A crowd strikes her once a day.
		give_up_the_crowd()
	return met

## The one crowd the cases share, emptied after each: building one costs more than a case. Freed by `give_up_the_crowd()`.
var _crowd: Crowd = null

func _the_crowd(t: TestRunner, map: CityMap) -> Crowd:
	if _crowd == null:
		_crowd = a_crowd(t, map)
		_crowd.set_physics_process(false)
	return _crowd

func give_up_the_crowd() -> void:
	if _crowd != null:
		free_crowd(_crowd)
		_crowd = null
