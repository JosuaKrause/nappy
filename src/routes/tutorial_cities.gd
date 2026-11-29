class_name TutorialCities
extends RefCounted
## **The city a run is drawn on, drawn again from the next seed until day 1 has a tutorial route**
## (`TutorialRoute.for_city()`), held with the route it found. A guarantee about the city is checked
## before the city is accepted and never repaired after (**city**): a city whose geometry holds no
## route the day-1 seals can close is not a city a run starts on, since day 1 there would have no
## opening shot and no lessons on a route. A few in a hundred seeds draw such a city. The route is
## worked out once, here, and handed on with the map (`use_tutorial_route()`): nothing searches
## again.
##
## A pure function of the run's seed, the source of maps and the judge of a map. Each redraw
## continues from the seed after the last city's own (`CityMap.city_seed()`), so the same run seed
## gives the same city on every boot.

## How many cities are drawn before one without a route is accepted. A city that holds a route is
## met within a handful of seeds; the bound only stops a source that never yields one from drawing
## for ever.
const MAX_DRAWS := 16

var _map: CityMap
var _route: TutorialRoute

func _init(map: CityMap, route: TutorialRoute) -> void:
	_map = map
	_route = route

## The city.
func map() -> CityMap:
	return _map

## The city's tutorial route, null for a city that holds none: an authored scene's, a run resumed on
## a city it already played, or the last city of `MAX_DRAWS` draws that held none.
func route() -> TutorialRoute:
	return _route

## **The first city `draw` yields from `run_seed` that `judge` finds a route on.** `draw` is
## `CityGenerator.generate` in the game, a seed in and a map out; `judge` is a map in and its
## `TutorialRoute` (or null) out; `warn` is told, with a line, when none of `MAX_DRAWS` holds a
## route, and the last city drawn is kept.
static func drawn(run_seed: int, draw: Callable, judge: Callable, warn: Callable) -> TutorialCities:
	var map: CityMap = null
	var route: TutorialRoute = null
	var seed_value := run_seed
	for _draw in MAX_DRAWS:
		map = draw.call(seed_value)
		route = judge.call(map)
		if route:
			return TutorialCities.new(map, route)
		seed_value = map.city_seed() + 1
	warn.call("TutorialCities: no city from seed %d holds a tutorial route in %d draws"
			% [run_seed, MAX_DRAWS])
	return TutorialCities.new(map, null)

## `map` as it is, judged once: a city the run already plays, or an authored scene's.
static func kept(map: CityMap, judge: Callable) -> TutorialCities:
	var route: TutorialRoute = judge.call(map)
	return TutorialCities.new(map, route)
