extends "res://tests/crowd_street_rig.gd"
## **She steps off the curb of a crosswalk while the traffic has its turn, in front of one car**: a real `Crowd` with one
## car on a map of nothing but streets (`tests/fixtures/street_map.gd`), her standing at the curb until the seconds she
## is waited for are over (`CrosswalkWish`), then stepping out a given number of ticks later, straight across or at an
## angle, starting and turning as she does in the game. The car either stood at its line for her and sets off, or comes
## at the fastest a car drives. Whether she is let across is the wish's, whether the car stops the car's
## (`CarStrategy`) and what strikes her the crowd's, and the fairness contract is the three together, which is why the
## suite that asks it (`tests/test_crosswalk_step_out.gd`) and the probe that sweeps every tick
## (`tests/probes/plush_lark_step_out.gd`) combine them.

const BUS := preload("res://src/autoload/event_bus.gd")
const TICK := 1.0 / 30.0

## How she stands and steps out.
class Step extends RefCounted:
	## Her speed over the ground, and the degrees her way is turned from straight across, toward the car above nothing and
	## along with it below.
	var pace := Tuning.WALK_SPEED
	var turned := 0.0
	## How far behind the curb's edge her middle is, in px, and how far along the crosswalk, as a share of its depth from
	## the side the car comes from.
	var back_by := 1.0
	var along := 0.5
	## Whether she stands turned to the road, her stroller over the curb, or along it, the way the car goes.
	var faces_the_road := false
	## She steps out as soon as the car's middle is no more than this many px short of her, below nothing past her, and at
	## her tick at the latest.
	var once_ahead := -INF

	func in_words() -> String:
		return "at %.0f px/s turned %.0f, %.0f px behind the curb at %.2f of the paint, facing %s" % [pace, turned, back_by,
				along, "the road" if faces_the_road else "along it"]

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

## The degrees her way is turned that the suite and the probe's grid ask.
const ANGLES: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0]

## Whether the way's lane is the one beside the curb she stands at.
func is_beside_her(way: Array) -> bool:
	var lanes := Lattices.game().streets(way[0]).road_lanes()
	return way[1] == (lanes.min() if way[2] < 0 else lanes.max())

func in_words(way: Array) -> String:
	return "a street %s, lane %d, her at the %s curb, a car that %s" % ["up" if way[0] else "across", way[1],
			"low" if way[2] < 0 else "high", "comes fast" if way[3] else "sets off"]

## She steps out as `step` says, `after` ticks into the traffic's turn. Whether she was struck on the crosswalk, where the
## car stood relative to her when she stepped (px ahead of its centre), its speed then, and `touched`: the speed the car
## had when the ground of the two first met anywhere but at its rear end, or nothing where it stood by then or never met
## her; `at_its_side` where that was behind its nose, and `waiting` where she had not stepped out yet.
##
## The crowd is stepped by its own whole tick, called by hand (`Crowd._physics_process()`, what the engine calls), since a
## case is some two hundred ticks of one car and there are hundreds of cases: awaited, the suite takes minutes.
func stepped_out(t: TestRunner, map: CityMap, way: Array, after: int, step: Step) -> Dictionary:
	var vertical: bool = way[0]
	var lane: int = way[1]
	var curb: int = way[2]
	var comes_fast: bool = way[3]
	var street := Lattices.game().streets(vertical)
	var crossing := Lattices.game().cross_streets(vertical)
	var direction := CrowdLanes.road_direction(street, lane)
	# The crosswalk the car comes to first: the side a car that passes it is longest beside her.
	var near := crossing.start_px(2) if direction > 0.0 else crossing.end_px(2)
	var along := near + direction * crossing.sidewalk_px() * step.along
	var road_low := street.start_px(2) + street.sidewalk_px()
	var road_high := road_low + street.road_px()
	var across := road_low - step.back_by if curb < 0 else road_high + step.back_by
	var forward := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	var over := (Vector2.RIGHT if vertical else Vector2.DOWN) * float(-curb)
	var heading := (over * cos(deg_to_rad(step.turned)) - forward * sin(deg_to_rad(step.turned))).normalized()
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
	var from := Vector2(across, along) if vertical else Vector2(along, across)
	var faces := over if step.faces_the_road else forward
	her.reset_at(from, faces)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var met := {"struck": false, "ahead": 0.0, "speed": 0.0, "slowest": INF, "crossed": false, "touched": 0.0,
			"at_its_side": false, "waiting": false}
	bus.hard_fail_triggered.connect(func(_why: String) -> void: met["struck"] = true)
	# The car that sets off is given a second and a half to come to its line while she is waited for.
	var stands_for := 0 if comes_fast else 45
	var wish := crowd.crosswalk_wish()
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane, near - direction * (230.0 if comes_fast else 90.0),
			direction, vertical, [], Tuning.CAR_SPEED.y)
	var out_at := stands_for + after
	if stands_for == 0:
		wish.follow(CrosswalkWish.HOLDS_SECONDS, from, Vector2.ZERO)
	var going := Vector2.ZERO
	var have_met := false
	var crosses_in := ceili((street.road_px() + step.back_by) / (step.pace * cos(deg_to_rad(step.turned))) / TICK) + 6
	for ran in out_at + crosses_in:
		if ran < out_at and ran > stands_for and (from - car.position).dot(forward) <= step.once_ahead:
			out_at = ran
		if ran >= out_at + crosses_in:
			break
		if ran == stands_for and stands_for > 0:
			wish.follow(CrosswalkWish.HOLDS_SECONDS - stands_for * TICK, from, Vector2.ZERO)
		if ran == out_at:
			met["ahead"] = (from - car.position).dot(forward)
			met["speed"] = car.speed()
		if ran >= out_at:
			going = Stroller.eased(map.ground_rule().travel(), going, heading, step.pace, TICK)
			var left := faces.angle_to(heading)
			faces = faces.rotated(clampf(left, -HerGround.TURNS_AT * TICK, HerGround.TURNS_AT * TICK))
			her.reset_at(her.global_position + going * TICK, faces)
			her.velocity = going
			met["slowest"] = minf(met["slowest"], car.speed())
			# Off the end of the crosswalk she is no more on it.
			var into := ((her.global_position - from).dot(forward) + crossing.sidewalk_px() * step.along) / crossing.sidewalk_px()
			if into < 0.0 or into > 1.0:
				break
		crowd._physics_process(TICK)
		if not have_met and _touches(car, her.ground()):
			have_met = true
			if car.speed() >= 1.0:
				met["touched"] = car.speed()
				met["at_its_side"] = (her.global_position - car.position).dot(forward) < Tuning.CAR_STRIKE_HALF_LENGTH
				met["waiting"] = ran < out_at
		if met["struck"]:
			break
	met["crossed"] = (her.global_position - from).dot(over) >= street.road_px()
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

## Whether some of `her` ground is within a px of `car`'s, and not behind its rear end.
func _touches(car: CrowdAgent, her: HerGround) -> bool:
	var shape := car.shape()
	for circle in her.circles():
		var local := (Vector2(circle.x, circle.y) - car.position).rotated(-car.heading().angle())
		if local.x >= -shape.reach() and shape.distance_to_spine(local) - shape.rounding_radius() - circle.z <= 1.0:
			return true
	return false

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
