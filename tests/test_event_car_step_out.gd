extends RefCounted
## **No step off the curb of a crosswalk is into a moving event car**, whichever way it comes onto it: past a junction
## straight on, or round its corner (`WayOn` drives a corner as a few straight pieces), for the patrol, the fire engine and
## the van, whose driving is one class (`EventCarDriving`), with the baby awake and asleep. The car is stepped by hand and
## told where she is and what she wants (`CrosswalkWish`) as `EventManager` tells it; the wish and the car run together
## because whether the car stands is both their answers. `tests/test_police_car.gd` asks the crosswalk before a junction, and
## `tests/test_crosswalk_step_out_past_a_junction.gd` the same of the crowd's cars.

const STEP := 1.0 / 60.0
const ROWS: Array[String] = ["police_patrol", "fire_truck", "abduction"]
const ANGLES: Array[float] = [0.0, 30.0, -30.0, 45.0, -45.0]
## How far before the junction the car begins.
const FROM := 150.0
const BOX := Vector2i(2, 2)
## How far behind the curb's edge she stands, in px: a little further than she gets while a car notices her
## (`WayPastHer.NOTICES_WITHIN`), since nearer than that an event's car stands for as long as she does, and is met driving
## by nobody.
const BEHIND_THE_EDGE := 2.7

func run(t: TestRunner) -> void:
	for id in ROWS:
		_test_no_step_off_the_curb_meets_it(t, id, StreetMap.full(), false)
		# The street that runs up is the main road here, which only a car that turns onto it gives way on.
		_test_no_step_off_the_curb_meets_it(t, id, StreetMap.full(BOX.x), true)

func _test_no_step_off_the_curb_meets_it(t: TestRunner, id: String, map: CityMap, onto_the_main_road: bool) -> void:
	var row := Shipped.rows().by_id(id)
	var met: Array[String] = []
	var case := 0
	var close := 0
	for vertical: bool in [false] if onto_the_main_road else [true, false]:
		for turning: float in [-1.0, 1.0] if onto_the_main_road else [0.0, -1.0, 1.0]:
			for curb: float in [-1.0, 1.0]:
				for still_waited_for: bool in [false, true]:
					for turned in ANGLES:
						case += 1
						var found := _she_steps_out(t, map, row, vertical, turning, curb, still_waited_for, turned, case)
						close += int(found[1])
						if found[0] != "":
							met.append("%s, a street %s, turning %.0f, curb %.0f, turned %.0f, %s" % [found[0],
									"up" if vertical else "across", turning, curb, turned, "waited for" if still_waited_for else "their turn"])
	t.check(met.is_empty(), "%s meets her on no step off the curb%s (%d: %s)" % [id, " of the main road" if onto_the_main_road else "",
			met.size(), "; ".join(met.slice(0, 6))])
	# The van stops for its man as it sees her (`EventInvestigation`), so it is seldom near her driving.
	t.check(close >= (5 if onto_the_main_road else 15) or row.investigates(),
			"she stepped out close to %s driving (%d of %d times)" % [id, close, case])

## The car's way: down its street to the junction, over it or round its corner, and on.
func _route(vertical: bool, turning: float) -> PackedVector2Array:
	var lattice := Lattices.game()
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, 1.0))
	var from := crossing.start_px(2) - FROM
	var path := PackedVector2Array([CarTurn.world(vertical, from, line)])
	if turning == 0.0:
		path.append(CarTurn.world(vertical, crossing.end_px(2) + 300.0, line))
		return path
	var turn := CarTurn.into_an_arm(lattice, vertical, 1.0, 2, line, 2, CrowdLanes.road_lane(crossing, turning), turning, BOX,
			VehicleFootprint.of(VehicleFootprint.EVENTS_VEHICLE_TURNING))
	path.append(CarTurn.world(vertical, turn.entry_point_along(), line))
	for i in range(1, WayOn.TURN_PIECES + 1):
		path.append(turn.point_at(turn.length() * i / float(WayOn.TURN_PIECES)))
	path.append(turn.lands_at() + turn.landing_heading().round() * 300.0)
	return path

## What met her, or nothing, and whether the car was near and driving as she stepped out.
func _she_steps_out(t: TestRunner, map: CityMap, row: EventDef, vertical: bool, turning: float, curb: float,
		still_waited_for: bool, turned: float, case: int) -> Array:
	var lattice := Lattices.game()
	var over_up := vertical if turning == 0.0 else not vertical
	var street := lattice.streets(over_up)
	var crossing := lattice.cross_streets(over_up)
	var way := 1.0 if turning == 0.0 else turning
	var paint := crossing.end_px(2) - crossing.sidewalk_px() if way > 0.0 else crossing.start_px(2)
	var road := street.start_px(2) + street.sidewalk_px()
	var across := road - BEHIND_THE_EDGE if curb < 0.0 else road + street.road_px() + BEHIND_THE_EDGE
	var at := CarTurn.world(over_up, paint + crossing.sidewalk_px() * fposmod(case * 0.382, 1.0), across)
	var over := CarTurn.world(over_up, 0.0, -curb)
	var steps := over.rotated(deg_to_rad(turned))
	var faces := over if case % 2 == 0 else CarTurn.world(over_up, way, 0.0)
	var wish := CrosswalkWish.new(map)
	if not still_waited_for:
		wish.follow(CrosswalkWish.HOLDS_SECONDS, at, Vector2.ZERO)
	var where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	var path := _route(vertical, turning)
	car.setup(row, path[0], path, (path[1] - path[0]).normalized(),
			EventSurroundings.new().reading(Shipped.rows()).on(map).hearing(where).stopping_at(null))
	t.add_child(car)
	car.set_process(false)
	var touch := VehicleTouch.new(VehicleFootprint.drawn_at(row.ground_shape()))
	# From its nose at the junction's edge to it well past her, by how far this row drives.
	var after := -1
	var steps_at := lerpf(70.0, 330.0, fposmod(case * 0.618, 1.0))
	var going := Vector2.ZERO
	var near := false
	var found := ""
	var crosses := ceili(street.road_px() / Tuning.RUN_SPEED / STEP)
	var driven := 0.0
	for i in 720:
		if after < 0 and (driven >= steps_at or i == 300):
			after = i
			near = car.global_position.distance_to(at) < 130.0
		if after >= 0:
			if i > after + crosses:
				break
			going = Stroller.eased(map.ground_rule().travel(), going, steps, Tuning.RUN_SPEED, STEP)
			at += going * STEP
			faces = faces.rotated(clampf(faces.angle_to(steps), -HerGround.TURNS_AT * STEP, HerGround.TURNS_AT * STEP))
		wish.follow(STEP, at, going)
		if not WishAt.is_level(wish, over_up, at):
			break
		where.tell(at, at + faces * Tuning.PLAYER_BODY_RADIUS, null, after >= 0, case % 3 != 0, false, wish, going)
		var was := car.global_position
		car.step(STEP)
		driven += was.distance_to(car.global_position)
		if car.is_lethal_at(at):
			found = "struck"
			break
		var part := touch.side_touched(car.global_position, car.facing_now(), HerGround.new(at,
				at + faces * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS))
		if part != VehicleTouch.Touched.NONE:
			if part == VehicleTouch.Touched.FRONT_OR_SIDE and not car.global_position.is_equal_approx(was):
				found = "touched"
			break
	car.free()
	return [found, near]
