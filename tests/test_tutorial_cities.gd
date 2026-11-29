extends RefCounted
## `TutorialCities`: a run's city is drawn again from the next seed until the judge finds a tutorial
## route on it, at most `MAX_DRAWS` times, and the route found is handed back with the city.
##
## The redraw's cases (which seed each draw starts at, the cap and its warning, a city judged once)
## hand it a source of maps, a judge and a warning that are fakes: a map is a `CityMap` with a seed
## and a route is a `TutorialRoute` of nothing. **The last two cases build generated cities, for a stated
## reason**: the guarantee is about the cities the generator makes, and the seeds the first names are
## the ones a measurement on the generator before the tutorial's ground was laid, over seeds 1 to
## 400 and 166299, found drawing a city `TutorialRoute.for_city()` finds no route on
## (`tests/probes/fluffy_plover_no_route.gd`); a hand-drawn map holds none of what refused them.

const MapCache := preload("res://tests/city_map_cache.gd")

## The seeds whose own city had no tutorial route before the generator laid the tutorial's ground.
const WITHOUT_A_ROUTE: Array[int] = [166299, 124, 249, 256, 261, 307, 322, 324, 387]
## A seed whose city holds one.
const WITH_A_ROUTE := 1

## What a test's fake source, judge and warning have been asked.
class Asked extends RefCounted:
	var seeds: Array[int] = []
	var judged := 0
	var warnings: Array[String] = []

func run(t: TestRunner) -> void:
	_test_each_redraw_starts_at_the_seed_after_the_last_citys_own(t)
	_test_a_source_with_no_route_is_asked_the_cap_and_warns(t)
	_test_a_city_is_judged_once(t)
	_test_every_seed_that_drew_no_route_draws_a_city_with_one_unredrawn(t)
	_test_a_city_with_a_route_is_not_redrawn(t)

## A source whose city for `seed_value` is the next seed's, as the generator's is when a seed fails
## its own guarantees, recording what it was asked.
func _source(asked: Asked) -> Callable:
	return func(seed_value: int) -> CityMap:
		asked.seeds.append(seed_value)
		var map := CityMap.new()
		map.generated_from(seed_value + 1)
		return map

## A judge that finds a route on the map it is asked about once it has been asked `after` times.
func _judge(asked: Asked, after: int) -> Callable:
	return func(map: CityMap) -> TutorialRoute:
		asked.judged += 1
		if asked.judged < after:
			return null
		return TutorialRoute.new(map, null, [] as Array[StreetNetwork.Segment],
				[] as Array[Vector2i], Vector2i.ZERO, Rect2i())

func _warn(asked: Asked) -> Callable:
	return func(line: String) -> void:
		asked.warnings.append(line)

func _test_each_redraw_starts_at_the_seed_after_the_last_citys_own(t: TestRunner) -> void:
	var asked := Asked.new()
	var drawn := TutorialCities.drawn(10, _source(asked), _judge(asked, 3), _warn(asked))
	var wanted: Array[int] = [10, 12, 14]
	t.check(asked.seeds == wanted,
			"each draw after the first starts at the seed after the last city's own (%s)"
			% [asked.seeds])
	t.check(drawn.route() != null and drawn.map().city_seed() == 15,
			"the first city with a route is handed back with its route")
	t.check(asked.warnings.is_empty(), "no warning when a city holds a route")

func _test_a_source_with_no_route_is_asked_the_cap_and_warns(t: TestRunner) -> void:
	var asked := Asked.new()
	var drawn := TutorialCities.drawn(10, _source(asked), _judge(asked, 1000), _warn(asked))
	t.check(asked.seeds.size() == TutorialCities.MAX_DRAWS,
			"a source with no route is drawn from MAX_DRAWS times (%d)" % asked.seeds.size())
	t.check(drawn.route() == null and drawn.map().city_seed() == asked.seeds.back() + 1,
			"the last city drawn is handed back with no route")
	t.check(asked.warnings.size() == 1 and asked.warnings[0].contains(str(TutorialCities.MAX_DRAWS)),
			"one warning names the cap (%s)" % [asked.warnings])

func _test_a_city_is_judged_once(t: TestRunner) -> void:
	var asked := Asked.new()
	var map := CityMap.new()
	var kept := TutorialCities.kept(map, _judge(asked, 1))
	t.check(asked.judged == 1 and kept.map() == map and kept.route() != null,
			"a city kept as it is is judged once and handed back with its route")

func _test_every_seed_that_drew_no_route_draws_a_city_with_one_unredrawn(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var judge := func(map: CityMap) -> TutorialRoute:
		return TutorialRoute.for_city(rows, map)
	var warned := Asked.new()
	for seed_value in WITHOUT_A_ROUTE:
		var drawn := TutorialCities.drawn(seed_value, MapCache.source(), judge, _warn(warned))
		t.check(drawn.route() != null, "seed %d: the city drawn holds a tutorial route" % seed_value)
		t.check(drawn.map().city_seed() == MapCache.of(seed_value).city_seed(),
				"seed %d: its own city holds the route and is not redrawn" % seed_value)
	t.check(warned.warnings.is_empty(), "no seed of them needs the whole cap")

func _test_a_city_with_a_route_is_not_redrawn(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var judge := func(map: CityMap) -> TutorialRoute:
		return TutorialRoute.for_city(rows, map)
	var drawn := TutorialCities.drawn(WITH_A_ROUTE, MapCache.source(), judge, _warn(Asked.new()))
	t.check(drawn.map().city_seed() == MapCache.of(WITH_A_ROUTE).city_seed(),
			"a seed whose city holds a route keeps that city")
