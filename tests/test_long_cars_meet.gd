extends RefCounted
## **Two of the event's long cars that meet at a junction never drive through each other, and neither stands there for good**:
## each pair of arms they can come from, each way out for both, the second as far off as the first or further; **nor on one
## street, one each way, where she stands at the curb of the one's lane**, which goes over the middle to pass her. Two live army
## trucks are stepped by hand on drawn streets with no crowd about, as in the escape. The suite holds the two together
## (`EventCarDriving`, and the `RoadShare` they ask), since each half is right alone and the meeting is what goes wrong.
##
## `LONG_CARS_MEET=all` has them meet at a junction at seven distances, 756 meetings in all, where the suite takes `SUITE_OFFSETS`,
## and beside her in 1,708 (`PLACES_ALONG` and 61 distances, on each side of each street), where it takes `BESIDE_HER`;
## `LONG_CARS_MEET=beside-her` has only those.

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
## How far past a junction's exit she stands at the curb.
const PLACES_ALONG: Array[float] = [12.0, 50.0, 90.0, 130.0, 170.0, 210.0, 250.0]
## How much road is between two of a column, in px.
const BETWEEN_TWO := 49.0
## The meetings in which one is over the middle for her, or in the junction before her, as it comes to know of the other: whether
## the street runs up the screen, whether the first drives down or right, how far past the exit she stands, how much further off
## the other sets out. Where each of the two lets the other go first, both stand in these for as long as she does.
const BESIDE_HER: Array[Array] = [
	[true, true, 90.0, 800.0], [true, true, 130.0, 700.0], [true, true, 250.0, 480.0],
	[true, false, 130.0, 500.0], [true, false, 210.0, 640.0], [true, false, 250.0, 700.0],
	[false, true, 12.0, 800.0], [false, true, 50.0, 760.0], [false, true, 90.0, 640.0], [false, true, 250.0, 360.0],
	[false, false, 12.0, 300.0], [false, false, 170.0, 520.0],
]

var _map: CityMap

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	if OS.get_environment("LONG_CARS_MEET") != "beside-her":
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
	var not_past: Array[String] = []
	var in_each_other: Array[String] = []
	var in_her: Array[String] = []
	var places := _all_places_beside_her() if OS.get_environment("LONG_CARS_MEET") in ["all", "beside-her"] else _suite_places_beside_her()
	for place: MeetingBesideHer in places:
		var went := _pass_her(t, place)
		if not went.is_past():
			not_past.append("%s: %s" % [place.said(), went.stands()])
		if went.deepest() > RoadShare.GRAZES + 0.5:
			in_each_other.append("%s: %.1f px" % [place.said(), went.deepest()])
		if went.nearest() <= 0.0:
			in_her.append("%s: %.1f px" % [place.said(), went.nearest()])
	t.check(not_past.is_empty(), "with her at the curb both get past her and each other in %d meetings (%d do not): %s"
			% [places.size(), not_past.size(), not_past.slice(0, 40)])
	t.check(in_each_other.is_empty(), "neither is in the other (%d): %s" % [in_each_other.size(), in_each_other.slice(0, 5)])
	t.check(in_her.is_empty(), "and neither touches her (%d): %s" % [in_her.size(), in_her.slice(0, 5)])

## One meeting beside her: on a street up the screen or across it, whether the first drives down or right, on whose side she
## stands, how far past the junction's exit she does, and how much further off than the first the other sets out.
class MeetingBesideHer extends RefCounted:
	var _up: bool
	var _onward: bool
	var _past_the_exit: float
	var _later: float
	var _in_a_column: int

	func _init(up: bool, onward: bool, past_the_exit: float, later: float, in_a_column := 1) -> void:
		_up = up
		_onward = onward
		_past_the_exit = past_the_exit
		_later = later
		_in_a_column = in_a_column

	func is_up() -> bool:
		return _up

	func on() -> float:
		return 1.0 if _onward else -1.0

	func past_the_exit() -> float:
		return _past_the_exit

	func later() -> float:
		return _later

	## How many drive behind each other where the first does, itself counted.
	func in_a_column() -> int:
		return _in_a_column

	func said() -> String:
		var way := ("down" if _onward else "up") if _up else ("right" if _onward else "left")
		return "%d drive %s, she %.0f past the exit, the other %.0f later" % [_in_a_column, way, _past_the_exit, _later]

## How one went: whether both were past her and each other, how deep in each other and how near her they came, and where they were.
class WentBesideHer extends RefCounted:
	var _past: bool
	var _deepest: float
	var _nearest: float
	var _stands: String

	func _init(past: bool, deepest: float, nearest: float, stands: String) -> void:
		_past = past
		_deepest = deepest
		_nearest = nearest
		_stands = stands

	func is_past() -> bool:
		return _past

	func deepest() -> float:
		return _deepest

	func nearest() -> float:
		return _nearest

	func stands() -> String:
		return _stands

func _suite_places_beside_her() -> Array[MeetingBesideHer]:
	var places: Array[MeetingBesideHer] = []
	for up: bool in [true, false]:
		for later: float in [-300.0, -200.0, -100.0, 0.0, 100.0, 200.0, 350.0, 500.0, 700.0, 900.0]:
			places.append(MeetingBesideHer.new(up, true, 170.0, later))
	for told in BESIDE_HER:
		places.append(MeetingBesideHer.new(told[0] as bool, told[1] as bool, told[2] as float, told[3] as float))
	places.append_array(_columns_beside_her())
	return places

## Three behind each other and one that comes toward them: where the first of them lets it by, those behind it stand in the
## junction it has to drive through.
func _columns_beside_her() -> Array[MeetingBesideHer]:
	return [MeetingBesideHer.new(true, true, 161.0, 245.0, 3), MeetingBesideHer.new(true, false, 207.0, 545.0, 3),
			MeetingBesideHer.new(false, true, 171.0, 544.0, 3), MeetingBesideHer.new(false, false, 36.0, 398.0, 3)]

func _all_places_beside_her() -> Array[MeetingBesideHer]:
	var places: Array[MeetingBesideHer] = []
	for up: bool in [true, false]:
		for onward: bool in [true, false]:
			for past_the_exit: float in PLACES_ALONG:
				for i in 61:
					places.append(MeetingBesideHer.new(up, onward, past_the_exit, -300.0 + 20.0 * i))
	places.append_array(_columns_beside_her())
	return places

func _pass_her(t: TestRunner, place: MeetingBesideHer) -> WentBesideHer:
	var lattice := _map.lattice()
	var ground := Shipped.rows().by_id("military_convoy").vehicle_ground()
	var up := place.is_up()
	var street := lattice.streets(up)
	var way := (Vector2.DOWN if up else Vector2.RIGHT) * place.on()
	var along := JunctionBoxes.exit(lattice.cross_streets(up), BOX.y, true) + place.past_the_exit()
	var first_line := CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, place.on()))
	var second_line := CrowdLanes.lane_centre(street, BOX.x, CrowdLanes.road_lane(street, -place.on()))
	var her := CarTurn.world(up, along, street.middle_px(BOX.x) + signf(first_line - second_line) * (street.road_px() * 0.5 + 0.1))
	var where := WhereSheIs.nowhere()
	var from := CarTurn.world(up, along - 700.0 * place.on(), first_line)
	var back_from := CarTurn.world(up, along + (700.0 + place.later()) * place.on(), second_line)
	# The first, those behind it, and last the one that comes toward them.
	var trucks: Array[EventInstance] = []
	for i in place.in_a_column():
		var behind := from - way * i * (2.0 * ground.half_length(up) + BETWEEN_TWO)
		trucks.append(_on_its_way(t, PackedVector2Array([behind, behind + way * 2400.0]), where))
	trucks.append(_on_its_way(t, PackedVector2Array([back_from, back_from - way * 2100.0]), where))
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
		var other := trucks[-1]
		both = (other.global_position - her).dot(way) < -250.0
		for truck: EventInstance in trucks.slice(0, -1):
			deepest = maxf(deepest, RoadShare.Car.new(truck.global_position, way, ground.half_extents(way)).overlap(
					other.global_position, -way, ground.half_extents(way)))
			both = both and (truck.global_position - her).dot(way) > 250.0
		if both:
			break
	var first := trucks[0].global_position - her
	var second := trucks[-1].global_position - her
	var over := absf((trucks[0].global_position - from).dot(way.orthogonal()))
	var went := WentBesideHer.new(both, deepest, nearest, "%.0f before her and %.1f over, the other %.0f beyond her"
			% [-first.dot(way), over, second.dot(way)])
	for truck in trucks:
		truck.free()
	return went
