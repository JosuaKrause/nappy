extends RefCounted
## `CarsComingBy`: where a car is put down so that it comes to one crosswalk, down the crosswalk's own street, out of her
## sight.
##
## The streets are `StreetMap.full()`'s, plain state, and what is open on a lane is a surveyor's whose answers the case writes
## (`FakeSurveyor`), through the real `LanePlaces`, which only keeps those answers. No car and no crowd is built.

const SIGHT := 500.0
const REACH := 900.0
## The street the crosswalk is over, one that runs up the screen, and the junction it is at, its upper end.
const JUNCTION := Vector2i(3, 3)

var _map: CityMap
var _street: StreetNetwork.Segment

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	for segment in _map.street_network().at_junction(JUNCTION):
		if segment.other_end(JUNCTION) == JUNCTION + Vector2i.DOWN:
			_street = segment
	_test_it_comes_down_the_street_to_the_crosswalk(t)
	_test_it_is_put_down_out_of_her_sight(t)
	_test_the_next_one_comes_behind_the_last(t)
	_test_it_stands_before_no_shut_ground(t)

func _coming(closed: Array[int] = []) -> CarsComingBy:
	return CarsComingBy.new(_map.lattice(), _street, JUNCTION,
			LanePlaces.new(_map, FakeSurveyor.new(_map.world_size().y, closed)))

## Where the crosswalk is along the street: the end of the street's ground at the junction.
func _crosswalk() -> float:
	return _map.tile_rect_to_world(_street.tile_rect()).position.y

## A place on the street's middle line, `off` px short of the crosswalk on the side she comes from.
func _her(off: float) -> Vector2:
	return Vector2(_map.tile_rect_to_world(_street.tile_rect()).get_center().x, _crosswalk() - off)

func _test_it_comes_down_the_street_to_the_crosswalk(t: TestRunner) -> void:
	var coming := _coming()
	t.check(coming.lane().is_vertical() and coming.lane().heading() == Vector2.UP,
			"it drives the lane that goes to the crosswalk's junction")
	var at := coming.next_place(0.0, _her(600.0), SIGHT, REACH)
	t.check(at != Vector2.INF and coming.before_the_crosswalk(at) > 0.0,
			"and is put down before the crosswalk (%.0f px)" % coming.before_the_crosswalk(at))
	t.close_to(coming.before_the_crosswalk(at), at.y - _crosswalk(), "as many px as the street says", 0.01)
	t.check(coming.before_the_crosswalk(at) <= TheCar.half_length(Vector2.UP) + CarStrategy.braking_distance(Tuning.CAR_SPEED.x)
			+ 2.0 * CarsComingBy.STEP,
			"no further back than it has to be: she is far off, so it is the first car's place at the line")

func _test_it_is_put_down_out_of_her_sight(t: TestRunner) -> void:
	var coming := _coming()
	var nearest := INF
	for off in range(-100, 700, 25):
		var at := coming.next_place(0.0, _her(float(off)), SIGHT, REACH)
		if at != Vector2.INF:
			nearest = minf(nearest, at.distance_to(_her(float(off))))
	t.check(nearest < INF and nearest >= SIGHT, "from wherever she comes it is out of her sight (%.0f px at the nearest)" % nearest)
	t.check(coming.next_place(0.0, _her(REACH + 100.0), SIGHT, REACH) == Vector2.INF,
			"and where the street is out of the crowd's reach there is no place")

func _test_the_next_one_comes_behind_the_last(t: TestRunner) -> void:
	var coming := _coming()
	var first := coming.next_place(0.0, _her(600.0), SIGHT, REACH)
	var second := coming.next_place(coming.before_the_crosswalk(first), _her(600.0), SIGHT, REACH)
	t.check(second == Vector2.INF or second.distance_to(first) >= CarsComingBy.APART,
			"the next one is put down a car's way behind the last on its way there")
	t.check(second != Vector2.INF, "where the street has room for it")

func _test_it_stands_before_no_shut_ground(t: TestRunner) -> void:
	var along := _map.lattice().cross_streets(true)
	var shut := along.coordinate_at(_crosswalk() + 300.0)
	var coming := _coming([shut])
	var behind := coming.next_place(290.0, _her(600.0), SIGHT, 2000.0)
	t.check(behind == Vector2.INF, "none is put down behind ground that is shut to it, from where it would never come")
