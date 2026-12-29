extends "res://tests/step_out_rig.gd"
## **Every car goes on past somebody who stands still at the curb of a crosswalk, and touches her nowhere**, however near the
## curb's edge she stands: three cars in a row on a map of nothing but streets, on a street running up the screen and on one
## across it, straight on before the junction and past it, and out of a turn. A car on its lane's line would touch her at
## the very edge, so it keeps over toward the middle inside its lane (`LaneBerth`); and it goes on past her though she could
## step into its side (`WayPastHer`), since she waits. With her stroller out over the road in its way it waits for her, for
## as long as she stands there.
##
## **And past somebody who runs up along the curb from behind it and stops there**: it slows for her before she is level with
## it, and has to have come over by then, since a car that stands cannot steer.
##
## It runs the crowd, her wish and the cars together, as the rig says: that a car gets past is the three's.

## How far behind the curb she stands, in px, and the ones asked again of the other ways a car comes.
const BACKS: Array[float] = [0.0, 1.0, 5.0, 10.0, 14.0]
const FEWER_BACKS: Array[float] = [1.0, 10.0]
const CARS := 3
## Each car's share of the time in all: the seconds she is waited for at the curb and the traffic's turn after them, twice.
const EACH_WITHIN := 2.0 * (CrosswalkWish.HOLDS_SECONDS + CrosswalkWish.GOES_SECONDS)

## How far behind the car she comes from, running along the curb, and how far behind the curb's edge she does.
const COMES_FROM_BEHIND: Array[float] = [50.0, 100.0, 150.0]
const RUNS_UP_AT: Array[float] = [1.0, 4.0]

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	for vertical: bool in [true, false]:
		for goes: Goes in [Goes.BEFORE, Goes.PAST, Goes.TURNS_LOW, Goes.TURNS_HIGH]:
			var way := "a street %s, %s" % ["up" if vertical else "across", Goes.keys()[goes]]
			for back in BACKS if goes == Goes.BEFORE else FEWER_BACKS:
				var went := _cars_go_by(t, map, vertical, goes, back, false)
				t.check(went.past == CARS, "%s: every car goes past her standing %.0f px behind the curb (%d of %d)"
						% [way, back, went.past, CARS])
				t.check(went.nearest > 0.0, "%s: and none touches her there (%.1f px)" % [way, went.nearest])
			var over_the_curb := _cars_go_by(t, map, vertical, goes, 0.0, true)
			t.check(over_the_curb.past == 0 and over_the_curb.nearest > 0.0,
					"%s: with her stroller over the road at the edge they wait, short of it (%d past, %.1f px)"
					% [way, over_the_curb.past, over_the_curb.nearest])
	for vertical: bool in [true, false]:
		for behind in COMES_FROM_BEHIND:
			for back in RUNS_UP_AT:
				var after := _she_runs_up_on_it(t, map, vertical, behind, back)
				t.check(after < INF, "a street %s: a car goes past her who ran up from %.0f px behind it and stopped %.0f px behind the curb"
						% ["up" if vertical else "across", behind, back])
	give_up_the_crowd()

## How many of the cars had passed her when the time was up, and the nearest any came to her.
class Went extends RefCounted:
	var past := 0
	var nearest := INF

## She stands `back` px behind the curb the cars pass her at, half way along the crosswalk, along the street or turned to
## the road.
func _cars_go_by(t: TestRunner, map: CityMap, vertical: bool, goes: Goes, back: float, faces_the_road: bool) -> Went:
	var crowd := _the_crowd(t, map)
	var turning := -1.0 if goes == Goes.TURNS_LOW else 1.0 if goes == Goes.TURNS_HIGH else 0.0
	var direction := 1.0 if turning == 0.0 else turning
	var hers := vertical if turning == 0.0 else not vertical
	var street := Lattices.game().streets(hers)
	var crossing := Lattices.game().cross_streets(hers)
	var near := crossing.start_px(2) if direction > 0.0 else crossing.end_px(2)
	if goes != Goes.BEFORE:
		near += direction * (crossing.width_px() - crossing.sidewalk_px())
	var along := near + direction * crossing.sidewalk_px() * 0.5
	var curb_side := street.lane(CrowdLanes.road_lane(street, direction)).curb_side()
	var across := street.start_px(2) + (street.sidewalk_px() - back if curb_side < 0.0
			else street.sidewalk_px() + street.road_px() + back)
	var forward := Vector2(0.0, direction) if hers else Vector2(direction, 0.0)
	var over := (Vector2.RIGHT if hers else Vector2.DOWN) * -curb_side
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(Vector2(across, along) if hers else Vector2(along, across), over if faces_the_road else forward)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var cars: Array[CrowdAgent] = []
	for i in CARS:
		cars.append(place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(Lattices.game().streets(vertical), 1.0),
				Lattices.game().cross_streets(vertical).start_px(2) - 130.0 - 110.0 * i, 1.0, vertical, [], 150.0))
		if turning != 0.0:
			_have_it_turn(cars[i], vertical, 1.0, turning)
	var touch := VehicleTouch.new(TheCar.footprint())
	var went := Went.new()
	var has_passed: Dictionary[CrowdAgent, bool] = {}
	for _tick in ceili(EACH_WITHIN * (1 if faces_the_road else CARS) / TICK):
		crowd._physics_process(TICK)
		for car in cars:
			if has_passed.has(car):
				continue
			went.nearest = minf(went.nearest, touch.there(car.position, car.heading()).gap(her.ground()))
			if car.heading().dot(forward) > 0.99 and touch.there(car.position, car.heading()).is_past(her.ground()):
				has_passed[car] = true
		if has_passed.size() == CARS:
			break
	went.past = has_passed.size()
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
	crowd.clear()
	return went

## She runs along the curb from `behind` px behind a car, `back` px from the edge, and stops at the corner before the other
## street's road. The seconds until the car has gone past her, `INF` where it had not when its time was up.
func _she_runs_up_on_it(t: TestRunner, map: CityMap, vertical: bool, behind: float, back: float) -> float:
	var crowd := _the_crowd(t, map)
	var street := Lattices.game().streets(vertical)
	var crossing := Lattices.game().cross_streets(vertical)
	var lane := CrowdLanes.road_lane(street, 1.0)
	var across := street.start_px(2) + (street.sidewalk_px() - back if street.lane(lane).curb_side() < 0.0
			else street.sidewalk_px() + street.road_px() + back)
	var car_at := crossing.start_px(2) - 130.0
	var stops_at := crossing.start_px(2) + crossing.sidewalk_px() - 6.0
	var forward := Vector2.DOWN if vertical else Vector2.RIGHT
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(Vector2(across, car_at - behind) if vertical else Vector2(car_at - behind, across), forward)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane, car_at, 1.0, vertical, [], 145.0)
	var touch := VehicleTouch.new(TheCar.footprint())
	var took := INF
	for tick in ceili(EACH_WITHIN / TICK):
		var runs := her.global_position.dot(forward) + Tuning.RUN_SPEED * TICK < stops_at
		var going := forward * Tuning.RUN_SPEED if runs else Vector2.ZERO
		her.reset_at(her.global_position + going * TICK, forward)
		her.velocity = going
		crowd._physics_process(TICK)
		if not runs and touch.there(car.position, car.heading()).is_past(her.ground()):
			took = tick * TICK
			break
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
	crowd.clear()
	return took
