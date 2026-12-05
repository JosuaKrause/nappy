extends "res://tests/crowd_street_rig.gd"
## What the crowd answers the man a van lets out when he asks for a passer-by (`Crowd.walker_near()`)
## and what it does when he takes one (`Crowd.give_up_the_walker_at()`, `LaneMover.be_given_up()`): the
## crowd chooses and moves, and the event reads nothing of it but through these two answers.
## A crowd on a real generated map with no day planned on it, as `test_crowd_bodies.gd` has, since the
## walkers' lanes are the street network only the generator makes; walkers are placed by hand on a
## straight run of ordinary street this seed's map has.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242

func run(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var crowd := a_crowd(t, map)
	var street := a_straight_run(map, Tuning.BLOCK_SIZE)
	t.check(street.x >= 0, "this city has a straight run of ordinary street to stand walkers on")
	if street.x >= 0:
		_test_it_answers_only_a_walker_on_the_sidewalk_inside_the_view_and_the_reach(t, crowd, map, street)
		_test_it_answers_the_nearest_walker(t, crowd, map, street)
		_test_a_walker_given_up_leaves_the_crowd_and_the_count_is_the_days(t, crowd, map, street)
		_test_a_given_up_walker_comes_back_in_a_new_coat(t, crowd, map, street)
		_test_it_gives_up_nobody_where_nobody_is_in_reach(t, crowd, map, street)
	free_crowd(crowd)
	_test_it_answers_nobody_on_a_stretch(t)

## The middle of the straight run, down its sidewalk, `along` tiles from its start.
func _place(crowd: Crowd, map: CityMap, street: Vector2i, along: float, kind := CrowdAgent.Kind.WALKER,
		lane := 0) -> CrowdAgent:
	return place_on(crowd, map, kind, street.x, lane, (float(street.y) + along) * Tuning.TILE_SIZE, 1.0)

static func _view_round(at: Vector2) -> Rect2:
	return Rect2(at - Vector2(200.0, 200.0), Vector2(400.0, 400.0))

func _test_it_answers_only_a_walker_on_the_sidewalk_inside_the_view_and_the_reach(t: TestRunner,
		crowd: Crowd, map: CityMap, street: Vector2i) -> void:
	crowd.clear()
	var walker := _place(crowd, map, street, 3.0)
	var there := walker.position
	t.check(crowd.walker_near(there, 10.0, _view_round(there)) == there,
			"a walker on a sidewalk, whole in the view, within reach is answered where it stands")
	t.check(crowd.walker_near(there + Vector2(0.0, 60.0), 10.0, _view_round(there)) == Vector2.INF,
			"one beyond the reach asked about is not answered")
	# Its picture rises north of its feet: a view that holds the feet and cuts the head off holds nobody.
	var cut := Rect2(there - Vector2(100.0, 10.0), Vector2(200.0, 200.0))
	t.check(walker.picture_box().position.y < cut.position.y and cut.has_point(there),
			"the view the next question uses holds her feet and not her head")
	t.check(crowd.walker_near(there, 10.0, cut) == Vector2.INF, "a walker whose head is out of the view is not answered")
	t.check(crowd.walker_near(there, 10.0, Rect2()) == Vector2.INF, "with no view at all nobody is answered")
	crowd.clear()
	var car := _place(crowd, map, street, 3.0, CrowdAgent.Kind.CAR, CrowdLanes.road_lane(true, 1.0))
	t.check(crowd.walker_near(car.position, 400.0, _view_round(car.position)) == Vector2.INF,
			"a car is never a passer-by")

func _test_it_answers_the_nearest_walker(t: TestRunner, crowd: Crowd, map: CityMap, street: Vector2i) -> void:
	crowd.clear()
	var far := _place(crowd, map, street, 2.0)
	var near := _place(crowd, map, street, 5.0)
	var asked := near.position + Vector2(0.0, 12.0)
	t.check(crowd.walker_near(asked, 400.0, _view_round(asked)) == near.position,
			"of two walkers in reach the nearer is answered (%s, not %s)" % [near.position, far.position])

func _test_a_walker_given_up_leaves_the_crowd_and_the_count_is_the_days(t: TestRunner, crowd: Crowd,
		map: CityMap, street: Vector2i) -> void:
	crowd.clear()
	var taken := _place(crowd, map, street, 3.0)
	_place(crowd, map, street, 6.0)
	_place(crowd, map, street, 8.0)
	var stood := taken.position
	var wore := taken.clothing_colour()
	var given := crowd.give_up_the_walker_at(stood, 10.0)
	t.check(given != null and given.place() == stood and given.coat() == wore,
			"the walker is given up as it stood, in the coat it wore")
	t.check(crowd.agent_count() == 3, "the crowd still has the day's three walkers (%d)" % crowd.agent_count())
	t.check(taken.position.distance_to(stood) > Tuning.OUT_OF_SIGHT,
			"it is out of anybody's view at once, %.0fpx from where it stood" % taken.position.distance_to(stood))
	t.check(crowd.walker_near(stood, 10.0, _view_round(stood)) == Vector2.INF,
			"and none of the crowd is where it stood")

## Each recycle dresses the walker again as a fresh placement does, so over a few it is not always in
## the coat it left in.
func _test_a_given_up_walker_comes_back_in_a_new_coat(t: TestRunner, crowd: Crowd, map: CityMap,
		street: Vector2i) -> void:
	crowd.clear()
	var taken := _place(crowd, map, street, 3.0)
	var coats := {}
	coats[taken.clothing_colour()] = true
	for i in 12:
		var stood := taken.position
		t.check(crowd.give_up_the_walker_at(stood, 10.0) != null, "the walker is given up (%d)" % i)
		coats[taken.clothing_colour()] = true
		taken.position = stood
	t.check(coats.size() > 1, "over twelve takes it comes back in more than the one coat (%d)" % coats.size())

func _test_it_gives_up_nobody_where_nobody_is_in_reach(t: TestRunner, crowd: Crowd, map: CityMap,
		street: Vector2i) -> void:
	crowd.clear()
	var walker := _place(crowd, map, street, 3.0)
	t.check(crowd.give_up_the_walker_at(walker.position + Vector2(0.0, 80.0), 20.0) == null,
			"nobody is given up where nobody is in reach")
	t.check(crowd.agent_count() == 1, "and the crowd is as it was")

## A task scene's crowd walks a stretch of street and nothing beyond it, where a recycle in view turns the
## walker round instead of removing it (`CrowdField.has_stretch()`): nobody there is a passer-by to take.
func _test_it_answers_nobody_on_a_stretch(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var street := a_straight_run(map, Tuning.BLOCK_SIZE)
	if street.x < 0:
		return
	map.begin_stretch()
	for along in range(street.y - 2, street.y + Tuning.BLOCK_SIZE + 2):
		for offset in Tuning.STREET_WIDTH:
			var tile := Vector2i(street.x * CityMap.period() + offset, along)
			map.add_stretch_tile(tile, map.tile_at(tile))
	map.show_stretch()
	var crowd := a_crowd(t, map)
	var walker := _place(crowd, map, street, 3.0)
	var there := walker.position
	t.check(crowd.walker_near(there, 10.0, _view_round(there)) == there,
			"the walker stands where it is asked for before the crowd is a stretch's")
	crowd.use_stretch()
	t.check(crowd.walker_near(there, 10.0, _view_round(there)) == Vector2.INF,
			"on a stretch a recycle in view turns the walker round, so nobody is a passer-by")
	t.check(crowd.give_up_the_walker_at(there, 10.0) == null, "and nobody is given up")
	free_crowd(crowd)
