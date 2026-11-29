extends RefCounted
## `TutorialCities`: a run's city is drawn again from the next seed until day 1 has a tutorial route,
## on the seeds that drew a city with none, and left as it was on a seed that did not.
##
## **Why it builds generated cities.** The guarantee is about the cities the generator makes: the
## seeds below are the ones a measurement over seeds 1 to 400 and 166299 found drawing a city
## `TutorialRoute.for_city()` finds no route on (`tests/probes/fluffy_plover_no_route.gd`), and a
## hand-drawn map holds none of what refused them. The redraw's seeds are checked on a source of maps
## that counts its calls.

const MapCache := preload("res://tests/city_map_cache.gd")

## The seeds whose own city has no tutorial route.
const WITHOUT_A_ROUTE: Array[int] = [166299, 124, 249, 256, 261, 307, 322, 324, 387]
## A seed whose city holds one.
const WITH_A_ROUTE := 1

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	_test_every_seed_that_drew_no_route_now_draws_a_city_with_one(t, rows)
	_test_a_city_with_a_route_is_not_redrawn(t, rows)
	_test_each_redraw_starts_at_the_seed_after_the_last_citys_own(t, rows)

func _generate(seed_value: int) -> CityMap:
	return MapCache.of(seed_value)

func _test_every_seed_that_drew_no_route_now_draws_a_city_with_one(t: TestRunner,
		rows: EventCatalogue) -> void:
	for seed_value in WITHOUT_A_ROUTE:
		t.check(TutorialRoute.for_city(rows, _generate(seed_value)) == null,
				"seed %d draws a city with no route unredrawn" % seed_value)
		var map := TutorialCities.drawn(seed_value, rows, _generate)
		t.check(TutorialRoute.for_city(rows, map) != null,
				"seed %d: the city drawn holds a tutorial route" % seed_value)

func _test_a_city_with_a_route_is_not_redrawn(t: TestRunner, rows: EventCatalogue) -> void:
	var map := TutorialCities.drawn(WITH_A_ROUTE, rows, _generate)
	t.check(map.city_seed() == _generate(WITH_A_ROUTE).city_seed(),
			"a seed whose city holds a route keeps that city")

func _test_each_redraw_starts_at_the_seed_after_the_last_citys_own(t: TestRunner,
		rows: EventCatalogue) -> void:
	var without := _generate(WITHOUT_A_ROUTE[0])
	var with := _generate(WITH_A_ROUTE)
	var asked: Array[int] = []
	var source := func(seed_value: int) -> CityMap:
		asked.append(seed_value)
		return without if asked.size() < 3 else with
	var map := TutorialCities.drawn(WITHOUT_A_ROUTE[0], rows, source)
	t.check(map == with, "the first city with a route is handed back")
	t.check(asked == [WITHOUT_A_ROUTE[0], without.city_seed() + 1, without.city_seed() + 1],
			"each draw after the first starts at the seed after the last city's own (%s)" % [asked])
