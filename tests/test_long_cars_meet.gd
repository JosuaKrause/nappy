extends RefCounted
## **Two of the event's long cars that meet at a junction never drive through each other, and neither stands there for good**:
## each pair of arms they can come from, each way out for both, the second as far off as the first or further; **nor on one
## street, one each way, where she stands at the curb of the one's lane**, which goes over the middle to pass her. Two live army
## trucks are stepped by hand on drawn streets with no crowd about, as in the escape. The suite holds the two together
## (`EventCarDriving`, and the `RoadShare` they ask), since each half is right alone and the meeting is what goes wrong.
##
## `LONG_CARS_MEET=all` has them meet at seven distances, 756 meetings in all, where the suite takes `SUITE_OFFSETS`.

const StreetMap := preload("res://tests/fixtures/street_map.gd")
const STEP := 1.0 / 30.0
const BOX := Vector2i(3, 3)
const ARMS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const SUITE_OFFSETS: Array[float] = [80.0]
const ALL_OFFSETS: Array[float] = [0.0, 40.0, 80.0, 120.0, 160.0, 200.0, 240.0]
## How far from the box's middle the first sets off, and how far past it each is through.
const BEFORE := 460.0
const PAST := 330.0
const FOR := 30.0

var _map: CityMap

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_test_two_that_meet_at_a_junction(t)
	_test_two_that_meet_beside_her(t)

func _test_two_that_meet_at_a_junction(t: TestRunner) -> void:
	var meetings := 0
	var through_each_other: Array[String] = []
	var stuck: Array[String] = []
	var worst := 0.0
	for a in ARMS.size():
		for b in range(a + 1, ARMS.size()):
			for a_out in _ways_out(ARMS[a]):
				for b_out in _ways_out(ARMS[b]):
					for offset: float in ALL_OFFSETS if OS.get_environment("LONG_CARS_MEET") == "all" else SUITE_OFFSETS:
						var met := _meet(t, [ARMS[a], ARMS[b]], [a_out, b_out], [0.0, offset])
						var which := "%s out %s and %s out %s, %.0f later" % [ARMS[a], a_out, ARMS[b], b_out, offset]
						meetings += 1
						worst = maxf(worst, met.x)
						if met.x > RoadShare.GRAZES + 0.5:
							through_each_other.append("%s: %.0f px" % [which, met.x])
						if met.y < 1.0:
							stuck.append(which)
	t.check(through_each_other.is_empty(), "none of %d meetings has one in the other (%d, %.1f px at the worst): %s"
			% [meetings, through_each_other.size(), worst, through_each_other.slice(0, 5)])
	t.check(stuck.is_empty(), "and both get through (%d do not): %s" % [stuck.size(), stuck.slice(0, 5)])

func _ways_out(way: Vector2i) -> Array[Vector2i]:
	return [way, Vector2i(way.y, way.x), Vector2i(-way.y, -way.x)]

## How deep the two came into each other at the worst, and 1 where both were through within `FOR`.
func _meet(t: TestRunner, ways: Array[Vector2i], outs: Array[Vector2i], later: Array[float]) -> Vector2:
	var trucks: Array[EventInstance] = []
	for i in 2:
		trucks.append(_truck(t, ways[i], outs[i], BEFORE + later[i]))
	var middle := Vector2(JunctionBoxes.centre(_map.lattice().up(), BOX.x), JunctionBoxes.centre(_map.lattice().across(), BOX.y))
	var ground := trucks[0].vehicle_ground()
	var deepest := -INF
	var both := false
	for _tick in ceili(FOR / STEP):
		both = true
		for i in 2:
			trucks[i].step(STEP)
			both = both and (trucks[i].global_position - middle).dot(outs[i]) > PAST
		var cars: Array[RoadShare.Car] = []
		for truck in trucks:
			cars.append(RoadShare.Car.new(truck.global_position, truck.facing_now(), ground.half_extents(truck.facing_now())))
		deepest = maxf(deepest, cars[0].overlap(cars[1].at(), cars[1].heading(), ground.half_extents(cars[1].heading())))
		if both:
			break
	for truck in trucks:
		truck.free()
	return Vector2(deepest, 1.0 if both else 0.0)

func _truck(t: TestRunner, way: Vector2i, out: Vector2i, before: float) -> EventInstance:
	var lattice := _map.lattice()
	var row := Shipped.rows().by_id("military_convoy")
	var vertical := way.y != 0
	var street := lattice.streets(vertical)
	var line := CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, float(way.x + way.y)))
	var middle := Vector2(JunctionBoxes.centre(lattice.up(), BOX.x), JunctionBoxes.centre(lattice.across(), BOX.y))
	var from := middle - Vector2(way) * before
	var path := WayOn.through(_map, Vector2(line, from.y) if vertical else Vector2(from.x, line), way, BOX, out, row.turns_on())
	path.append(path[-1] + Vector2(out) * 400.0)
	return _on_its_way(t, path, WhereSheIs.nowhere())

func _on_its_way(t: TestRunner, path: PackedVector2Array, where: WhereSheIs) -> EventInstance:
	var row := Shipped.rows().by_id("military_convoy")
	var truck := EventInstance.new()
	truck.setup(row, path[0], path, path[0].direction_to(path[1]),
			EventSurroundings.new().reading(Shipped.rows()).on(_map).hearing(where).stopping_at(null))
	t.add_child(truck)
	truck.set_process(false)
	truck.arrive_from_its_warning()
	truck.restore(EventSave.aged(EventSpawner.age_when_warned(row)))
	return truck

## She stands at the very edge of the curb, and the two meet before her, beside her and past her, each from beyond a junction.
func _test_two_that_meet_beside_her(t: TestRunner) -> void:
	var lattice := _map.lattice()
	var ground := Shipped.rows().by_id("military_convoy").vehicle_ground()
	for vertical: bool in [true, false]:
		var street := lattice.streets(vertical)
		var way := Vector2.DOWN if vertical else Vector2.RIGHT
		var lane := func(on: float) -> float: return CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, on))
		# Halfway between two junctions, on the side the first drives on.
		var along := JunctionBoxes.exit(lattice.cross_streets(vertical), BOX.y, true) + 170.0
		var first_line: float = lane.call(1.0)
		var second_line: float = lane.call(-1.0)
		var side := signf(first_line - second_line)
		var her := CarTurn.world(vertical, along, street.middle_px(BOX.x) + side * (street.road_px() * 0.5 + 0.1))
		for later: float in [-300.0, -200.0, -100.0, 0.0, 100.0, 200.0, 350.0, 500.0, 700.0, 900.0]:
			var where := WhereSheIs.nowhere()
			var from := CarTurn.world(vertical, along - 700.0, first_line)
			var back_from := CarTurn.world(vertical, along + 700.0 + later, second_line)
			var trucks: Array[EventInstance] = [_on_its_way(t, PackedVector2Array([from, from + way * 1700.0]), where),
					_on_its_way(t, PackedVector2Array([back_from, back_from - way * 2100.0]), where)]
			var stands := HerGround.new(her, her + way * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)
			var touch := VehicleTouch.new(ground)
			var deepest := -INF
			var nearest := INF
			var both := false
			for _tick in ceili(FOR / STEP):
				where.tell(her, her + way * Tuning.PLAYER_BODY_RADIUS, null, false, true, false, null, Vector2.ZERO)
				for truck in trucks:
					truck.step(STEP)
					nearest = minf(nearest, touch.there(truck.global_position, truck.facing_now()).gap(stands))
				deepest = maxf(deepest, RoadShare.Car.new(trucks[0].global_position, way, ground.half_extents(way)).overlap(
						trucks[1].global_position, -way, ground.half_extents(way)))
				both = (trucks[0].global_position - her).dot(way) > 250.0 and (trucks[1].global_position - her).dot(way) < -250.0
				if both:
					break
			var here := "on a street %s, the other %.0f px further off" % ["up" if vertical else "across", later]
			t.check(both and deepest <= RoadShare.GRAZES + 0.5 and nearest > 0.0,
					"%s: both pass her and each other (%s, %.1f px in each other, %.1f px from her)" % [here, both, deepest, nearest])
			for truck in trucks:
				truck.free()
