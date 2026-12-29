extends RefCounted
## **The fire engine among the crowd's cars**: it stands behind the one before it and goes on when that does, waits at a
## junction's line while one is in its way there, takes the junction whole on its way through it and lets it go after. The
## car is a live event stepped by hand on drawn streets, and the crowd's half is told by hand (`RoadShare.tell()`), as `Crowd`
## tells it each tick; that the crowd's cars keep out of a box taken so is `tests/test_crowd_yields.gd`'s.

const StreetMap := preload("res://tests/fixtures/street_map.gd")
const STEP := 1.0 / 30.0
const BOX := Vector2i(3, 3)

var _map := StreetMap.full()

func run(t: TestRunner) -> void:
	_test_it_stands_behind_the_car_before_it(t)
	_test_it_waits_at_the_line_for_a_car_in_the_box(t)
	_test_it_takes_the_junction_it_drives_through(t)
	_test_a_car_before_it_goes_through_first(t)
	_test_while_it_stands_for_her_the_junction_is_nobodys(t)

## The engine on its way through `BOX`, driven down the screen and out along `out`, `before` px short of the box's middle.
func _engine(t: TestRunner, out: Vector2i, before := 480.0, where := WhereSheIs.nowhere()) -> EventInstance:
	var lattice := _map.lattice()
	var row := Shipped.rows().by_id("fire_truck")
	var at := Vector2(_line(), JunctionBoxes.centre(lattice.across(), BOX.y) - before)
	var path := WayOn.through(_map, at, Vector2i.DOWN, BOX, out, row.turns_on())
	path.append(path[-1] + Vector2(out) * 200.0)
	var car := EventInstance.new()
	car.setup(row, path[0], path, Vector2.DOWN,
			EventSurroundings.new().reading(Shipped.rows()).on(_map).hearing(where).stopping_at(null))
	t.add_child(car)
	car.set_process(false)
	return car

func _line() -> float:
	var up := _map.lattice().up()
	return CrowdLanes.lane_centre(up, BOX.x, CrowdLanes.road_lane(up, 1.0))

func _crowd_car(at: Vector2) -> RoadShare.Car:
	return RoadShare.Car.new(at, Vector2.DOWN, VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_extents(Vector2.DOWN))

## Steps `engine` with `cars` about and `held` boxes for `seconds`, and answers how many ticks it took `BOX` in.
func _drive(engine: EventInstance, cars: Array[RoadShare.Car], held: Dictionary, seconds: float) -> int:
	var taken := 0
	for _tick in ceili(seconds / STEP):
		if not engine.has_parked():
			engine.step(STEP)
		taken += int(BOX in _map.road_share().boxes_taken())
		_map.road_share().tell(cars, held)
	return taken

func _test_it_stands_behind_the_car_before_it(t: TestRunner) -> void:
	var engine := _engine(t, Vector2i.DOWN)
	var ahead := engine.global_position + Vector2.DOWN * 230.0
	_drive(engine, [_crowd_car(ahead)] as Array[RoadShare.Car], {}, 5.0)
	var bumpers := engine.row().vehicle_ground().half_length(true) + VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_length(true)
	var gap := ahead.y - engine.global_position.y - bumpers
	t.check(gap > 0.0 and gap < 20.0, "it stands behind a car that stands in its lane, and near it (%.1fpx)" % gap)
	_drive(engine, [] as Array[RoadShare.Car], {}, 12.0)
	t.check(engine.has_parked(), "and once that is gone it drives to its stop")
	engine.free()

func _test_it_waits_at_the_line_for_a_car_in_the_box(t: TestRunner) -> void:
	for out: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
		var engine := _engine(t, out)
		var edge := _map.lattice().across().start_px(BOX.y)
		_drive(engine, [] as Array[RoadShare.Car], {BOX: RoadShare.HELD_ACROSS}, 6.0)
		var nose := engine.global_position.y + engine.row().vehicle_ground().half_length(true)
		t.check(nose <= edge and nose > edge - 24.0, "going %s it waits at the line for a car of the crossing street (%.0fpx short)"
				% [out, edge - nose])
		_drive(engine, [] as Array[RoadShare.Car], {}, 12.0)
		t.check(engine.has_parked(), "and goes on once the box is clear")
		engine.free()

func _test_it_takes_the_junction_it_drives_through(t: TestRunner) -> void:
	for out: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
		var engine := _engine(t, out)
		var in_it := 0
		var kept := 0
		var last := false
		while not engine.has_parked() and in_it < 1000:
			engine.step(STEP)
			last = BOX in _map.road_share().boxes_taken()
			_map.road_share().tell([] as Array[RoadShare.Car], {})
			if _map.lattice().junction_at(_map.world_to_tile(engine.global_position)) == BOX:
				in_it += 1
				kept += int(last)
		t.check(in_it > 0 and kept == in_it, "going %s it holds the box all the time it is in it (%d of %d ticks)" % [out, kept, in_it])
		t.check(not last, "and no longer once it has parked past it")
		engine.free()

## A car that waits at the line before it would never go if the box were taken from under its nose.
func _test_a_car_before_it_goes_through_first(t: TestRunner) -> void:
	var engine := _engine(t, Vector2i.DOWN)
	var at_the_line := Vector2(_line(), _map.lattice().across().start_px(BOX.y) - 40.0)
	var taken := _drive(engine, [_crowd_car(at_the_line)] as Array[RoadShare.Car], {}, 5.0)
	t.check(taken <= 1, "with a car before it at the line it leaves the box to that one (%d ticks)" % taken)
	engine.free()

## She stands in its lane before the junction, or past it: it stands for her, and the crossing street's cars and whoever
## walks over its road are held by nothing of it. With nobody there the same engine claims the junction, so the case sees it.
func _test_while_it_stands_for_her_the_junction_is_nobodys(t: TestRunner) -> void:
	var start := JunctionBoxes.centre(_map.lattice().across(), BOX.y) - 480.0
	var nose := start + Shipped.rows().by_id("fire_truck").vehicle_ground().half_length(true)
	var places := {"nobody there": Vector2.INF, "she before the junction": Vector2(_line(), nose + 170.0),
			"she past the junction": Vector2(_line(), nose + 500.0)}
	for case: String in places:
		var at: Vector2 = places[case]
		var where := WhereSheIs.nowhere()
		if at != Vector2.INF:
			where.tell(at)
		var engine := _engine(t, Vector2i.DOWN, 480.0, where)
		var taken := 0
		var cleared := 0
		var held_back := 0
		for _tick in 30:
			engine.step(STEP)
			var share := _map.road_share()
			taken += int(BOX in share.boxes_taken())
			cleared += int(BOX in share.boxes_cleared())
			held_back += int(share.comes_over(Vector2(_line() - 80.0, nose + 100.0), Vector2.RIGHT))
			share.tell([] as Array[RoadShare.Car], {})
		if at == Vector2.INF:
			t.check(cleared > 0 and held_back > 0, "with %s it claims the junction and the road before it (%d and %d ticks)"
					% [case, cleared, held_back])
		else:
			t.check(absf(engine.global_position.y - start) < 1.0 and taken == 0 and cleared == 0 and held_back == 0,
					"with %s it stands, and takes the box %d ticks, clears it %d and holds back who crosses %d"
					% [case, taken, cleared, held_back])
		engine.free()
