extends RefCounted
## `LongTurn` and `TrailingBack`: the four turns of a vehicle longer than a road is wide, driven as an event's car drives
## them (`WayOn.through()`), on the game's own streets, which their circles are laid for. **The two are held together**: the
## circles are laid for a back that follows as the one says, and only the two of them keep the whole of it off the sidewalk.

const StreetMap := preload("res://tests/fixtures/street_map.gd")
const BOX := Vector2i(3, 3)
## How far a corner of it may be over a curb, in px: less than one can see, and what the circles were found to.
const OVER := 1.5
## The most it turns in one px it drives, in radians: a place it turned round on the spot at would turn it by a whole piece's.
const MOST_IN_A_PX := 0.06

var _map := StreetMap.full()

func run(t: TestRunner) -> void:
	_test_only_the_long_one_turns_so(t)
	_test_no_part_of_it_comes_over_a_sidewalk(t)
	_test_it_keeps_to_its_lane_beside_a_car_that_waits(t)

func _truck() -> VehicleFootprint:
	return VehicleFootprint.of(&"fire_truck")

func _test_only_the_long_one_turns_so(t: TestRunner) -> void:
	t.check(LongTurn.is_for(_truck()), "the fire engine turns as a long one")
	for other: StringName in [VehicleFootprint.CROWD_CAR, &"police_car", VehicleFootprint.EVENTS_VEHICLE_TURNING]:
		t.check(not LongTurn.is_for(VehicleFootprint.of(other)), "%s does not" % other)

## Its poses round the box from `way` out along `out`, a px apart: where its middle is and which way it faces.
func _poses(way: Vector2i, out: Vector2i) -> Array[Transform2D]:
	var lattice := _map.lattice()
	var vertical := way.y != 0
	var street := lattice.streets(vertical)
	var line := CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, float(way.x + way.y)))
	var from := _middle() - Vector2(way) * 420.0
	var path := WayOn.through(_map, Vector2(line, from.y) if vertical else Vector2(from.x, line), way, BOX, out, _truck())
	path.append(path[-1] + Vector2(out) * 200.0)
	var back := TrailingBack.new(lattice.ground_rule().drawn())
	var poses: Array[Transform2D] = []
	for i in range(1, path.size()):
		var long := path[i - 1].distance_to(path[i])
		for on in ceili(long):
			var faces := back.facing(path, i, on)
			poses.append(Transform2D(faces, faces.orthogonal(), path[i - 1].move_toward(path[i], on)))
	return poses

func _middle() -> Vector2:
	return Vector2(JunctionBoxes.centre(_map.lattice().up(), BOX.x), JunctionBoxes.centre(_map.lattice().across(), BOX.y))

func _turns() -> Array[Array]:
	var turns: Array[Array] = []
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		for out: Vector2i in [Vector2i(way.y, way.x), Vector2i(-way.y, -way.x)]:
			turns.append([way, out])
	return turns

func _test_no_part_of_it_comes_over_a_sidewalk(t: TestRunner) -> void:
	var truck := _truck()
	var road := Vector2(_map.lattice().up().road_px(), _map.lattice().across().road_px()) * 0.5
	for turn in _turns():
		var worst := 0.0
		var sharpest := 0.0
		var poses := _poses(turn[0], turn[1])
		for i in poses.size():
			var at := poses[i].origin
			var faces := poses[i].x
			for end: float in [-1.0, 1.0]:
				for side: float in [-1.0, 1.0]:
					var corner := (at + truck.place_in_it(faces, Vector2(end, side)) - _middle()).abs() - road
					worst = maxf(worst, minf(corner.x, corner.y))
					worst = maxf(worst, -truck.distance_to(at, faces, _middle() + road * Vector2(end, side)))
			if i > 0:
				sharpest = maxf(sharpest, absf(poses[i - 1].x.angle_to(faces)))
		t.check(worst < OVER, "%s out %s: no part of it is over a sidewalk (%.1fpx)" % [turn[0], turn[1], worst])
		t.check(sharpest < MOST_IN_A_PX, "and it turns as it drives and never on the spot (%.3f)" % sharpest)
		t.check(poses[-1].x.dot(Vector2(turn[1] as Vector2i)) > 0.9999, "and comes out straight")

## A car of the crowd stands at the line of each street that comes to the box, but the one it comes down itself.
func _test_it_keeps_to_its_lane_beside_a_car_that_waits(t: TestRunner) -> void:
	var truck := _truck()
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	for turn in _turns():
		var deepest := -INF
		for comes: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if comes == turn[0]:
				continue
			var vertical := comes.y != 0
			var on := float(comes.x + comes.y)
			var street := _map.lattice().streets(vertical)
			var line := CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, on))
			var along := GiveWay.box_near_edge(_map.lattice().cross_streets(vertical), BOX.x, on) \
					- on * (car.half_length(vertical) + Tuning.CAR_STOP_LINE_SPARE)
			var waits := RoadShare.Car.new(Vector2(line, along) if vertical else Vector2(along, line), Vector2(comes),
					car.half_extents(Vector2(comes)))
			for pose in _poses(turn[0], turn[1]):
				deepest = maxf(deepest, waits.overlap(pose.origin, pose.x, truck.half_extents(pose.x)))
		t.check(deepest <= 0.0, "%s out %s: it passes every car that waits at its line (%.1fpx)" % [turn[0], turn[1], -deepest])
