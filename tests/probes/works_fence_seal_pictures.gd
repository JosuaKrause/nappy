extends RefCounted
## How often each seal picture stands, on pedestrian streets (precincts) and on every other street,
## on day 1, days 2 and 3, and days 4 to 14. Printed, not asserted; not a suite, run by name:
##
##     tools/test.sh probes/works_fence_seal_pictures.gd     (prints SEAL_PICTURES lines)
##
## A day's seals are `SealPlanner.plan_day()`'s, on `RouteTree.for_day()`'s tree and the rng
## `tests/test_seals.gd` seeds them with, the tutorial route handed in on the day she walks it, as in
## `tests/probes/crisp_beaver_precinct_seals.gd`, over its seeds. A seal is counted once per street
## and picture, so a soft pair is one seal, and a picture is named by its rows.

const SEEDS: Array[int] = [67, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
		20, 24757, 71717]

func run(_t: TestRunner) -> void:
	var counts := {}
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var tutorial := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var spec := DaySpec.for_day(day)
			var route: TutorialRoute = tutorial if spec.walks_the_tutorial() else null
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var plans := SealPlanner.plan_day(Shipped.rows(), map, spec,
					RouteTree.for_day(map, day, route), rng, {}, null, route)
			var pictures := {}
			for plan in plans:
				var segment := map.street_network().segment_containing(
						map.world_to_tile(plan.placed_at()))
				if segment == null:
					continue
				var key := segment.key()
				var entry: Dictionary = pictures.get(key, {"precinct":
						TutorialRoute.is_a_precinct(map, segment), "rows": {}})
				var rows: Dictionary = entry["rows"]
				rows[plan.row_id()] = true
				pictures[key] = entry
			var band := "day 1" if day == 1 else ("days 2-3" if day <= 3 else "days 4-14")
			for key: Vector3i in pictures:
				var entry: Dictionary = pictures[key]
				var rows: Dictionary = entry["rows"]
				var names: Array = rows.keys()
				names.sort()
				var label := "%s %s %s" % [band, "precinct" if entry["precinct"] else "other",
						"+".join(names)]
				counts[label] = int(counts.get(label, 0)) + 1
	var labels: Array = counts.keys()
	labels.sort()
	for label: String in labels:
		print("SEAL_PICTURES %s %d" % [label, counts[label]])
