class_name RegionDayPlans
extends RefCounted
## `RegionPlanner.plan_day()`'s answer for a (map, day) pair on a generated city, worked out once and
## kept, for the suites that ask it of the same pairs again and again (`tests/test_regions.gd`,
## `tests/test_checkpoints.gd`): repainting the map and planning the day is real work, measured at
## 112ms a pair. Keyed on `map.city_seed()`, which is distinct per generated map, so the cache reads
## the same whichever test asks first.

var _cache: Dictionary[String, RegionPlan] = {}

## The map as day `day`'s dawn leaves it.
static func repaint_for(map: CityMap, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)

## The plan for `day` on `map`, with no tutorial route in its tree.
func plan_for(map: CityMap, day: int) -> RegionPlan:
	var key := "%d:%d" % [map.city_seed(), day]
	if not _cache.has(key):
		repaint_for(map, day)
		var tree := RouteTree.for_day(map, day, null)
		_cache[key] = RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree)
	return _cache[key]

## Every (map, day) pair worth sampling: `Tuning.REGION_WALL_FIRST_DAY` through the end of the run, on
## every map of `maps`, each as `[map, day]`.
static func sampled_days(maps: Array[CityMap]) -> Array[Array]:
	var found: Array[Array] = []
	for map in maps:
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			found.append([map, day])
	return found
