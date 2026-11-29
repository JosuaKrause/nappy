extends RefCounted
## Measurement probe for the tutorial park that stays calm all run: over the tutorial route probe's
## 144 seeds (the city suites' 24 and seeds 1 to 120) and the redraw probe's 401 (seeds 1 to 400 and
## 166299), how many runs stand a junction sign (`ParkSigns`) with the nearest park kept (the choice
## without a preference for a park that stays calm all run) and with the preference, and what the
## preference changes: the route's length, the park's kind, the swing park.
##
## Not a suite: it prints rather than asserts.
## Run by name:
##
##     tools/test.sh probes/calm_park_signs.gd   (prints CALM_PARK lines and totals)

const Routes := preload("res://tests/probes/grassy_beaver_tutorial_routes.gd")

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var wide: Array[int] = [166299]
	for seed_value in range(1, 401):
		wide.append(seed_value)
	_measure("144 seeds", rows, Routes._seeds())
	_measure("401 seeds", rows, wide)
	t.check(true, "a probe asserts nothing")

func _measure(label: String, rows: EventCatalogue, seeds: Array[int]) -> void:
	var counts := {"cities": 0, "no route": 0, "signs before": 0, "signs after": 0,
			"changed": 0, "changed to seven streets": 0, "changed to a square or courtyard": 0,
			"swing park before": 0, "swing park after": 0}
	for seed_value in seeds:
		var map := CityGenerator.generate(seed_value)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		counts["cities"] += 1
		var after := TutorialRoute.for_city(rows, map)
		if after == null:
			counts["no route"] += 1
			continue
		var before := _nearest(rows, map)
		var signed_before := not ParkSigns.for_route(map, before).signs().is_empty()
		var signed_after := not ParkSigns.for_route(map, after).signs().is_empty()
		counts["signs before"] += 1 if signed_before else 0
		counts["signs after"] += 1 if signed_after else 0
		counts["swing park before"] += 1 if map.plan_of(before.park_block()).is_swing_park() else 0
		counts["swing park after"] += 1 if map.plan_of(after.park_block()).is_swing_park() else 0
		if before.park_block() == after.park_block() \
				and before.lesson_streets() == after.lesson_streets():
			continue
		counts["changed"] += 1
		if after.lesson_streets().size() > before.lesson_streets().size():
			counts["changed to seven streets"] += 1
		if _is_open_ground(map, after) and not _is_open_ground(map, before):
			counts["changed to a square or courtyard"] += 1
		print("CALM_PARK %s seed %d: %d -> %d lesson streets, signs %s -> %s" % [label,
				seed_value, before.lesson_streets().size(), after.lesson_streets().size(),
				signed_before, signed_after])
	print("CALM_PARK %s totals: %s" % [label, counts])

## The route the nearest park gives: the search with no preference for a park that stays calm.
func _nearest(rows: EventCatalogue, map: CityMap) -> TutorialRoute:
	var chooser := TutorialRoute._Chooser.new(rows, map)
	for length: int in [TutorialRoute.LESSON_STREETS, TutorialRoute.LESSON_STREETS + 1]:
		var found := chooser.choose(length, false)
		if found:
			return found
	return null

## Whether the route's calm area is a square or a courtyard, not a park or a calm zone.
func _is_open_ground(map: CityMap, route: TutorialRoute) -> bool:
	return map.calm_lot_blocks(route.park_block()) <= 1 and _is_small(map, route)

func _is_small(map: CityMap, route: TutorialRoute) -> bool:
	for tile in map.rect_tiles(map.lot_rect(route.park_block())):
		var type := map.tile_at(tile)
		if type == GameEnums.TileType.COURTYARD or type == GameEnums.TileType.QUIET_SQUARE:
			return true
	return false
