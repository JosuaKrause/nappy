class_name TutorialCities
extends RefCounted
## **The city a run is drawn on, drawn again from the next seed until day 1 has a tutorial route**
## (`TutorialRoute.for_city()`). A guarantee about the city is checked before the city is accepted
## and never repaired after (**city**): a city whose geometry holds no route the day-1 seals can
## close is not a city a run starts on, since day 1 there would have no opening shot and no lessons
## on a route. A few in a hundred seeds draw such a city.
##
## A pure function of the run's seed, the catalogue's rows (the route reads where a seal stands) and
## the source of maps. Each redraw continues from the seed after the last city's own
## (`CityMap.city_seed()`), so the same run seed gives the same city on every boot.

## How many cities are drawn before one without a route is accepted. A city that holds a route is
## met within a handful of seeds; the bound only stops a source that never yields one from drawing
## for ever.
const MAX_DRAWS := 16

## **The first city `draw` yields from `run_seed` that holds a tutorial route.** `draw` is
## `CityGenerator.generate` in the game: a seed in, a map out. The last city drawn, with a warning,
## when none of `MAX_DRAWS` holds a route.
static func drawn(run_seed: int, rows: EventCatalogue, draw: Callable) -> CityMap:
	var map: CityMap = null
	var seed_value := run_seed
	for _draw in MAX_DRAWS:
		map = draw.call(seed_value)
		if TutorialRoute.for_city(rows, map):
			return map
		seed_value = map.city_seed() + 1
	push_warning("TutorialCities: no city from seed %d holds a tutorial route in %d draws"
			% [run_seed, MAX_DRAWS])
	return map
