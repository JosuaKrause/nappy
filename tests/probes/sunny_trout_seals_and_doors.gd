extends "res://tests/test_seals.gd"
## Measurement for what shuts a street among the houses' doors, beside another checkout: each hard seal of a day planned
## with a door in every house (`_doors_on()`), as a line `SEAL city day street row place`, and at the end `BEFORE a b of c`:
## how many crashes stand before a door or across an alley's mouth where they were drawn first (a) and where they took a burst
## water main's place (b), of how many crashes there are (c). Not a suite.
##
## `FROM` and `TO` are the cities, over days 1 to 14.
##
##     FROM=1 TO=30 tools/test.sh probes/sunny_trout_seals_and_doors.gd

## Overrides test_seals.run.
func run(t: TestRunner) -> void:
	var before := [0, 0]
	var crashes := 0
	var rows := Shipped.rows()
	var none: Array[EventPlan] = []
	for number in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO")) + 1):
		var map := CityGenerator.generate(number, Lattices.game())
		_mast_sites[number] = MastSites.compute(rows, map)
		var doors := _doors_on(map)
		for day in range(1, 15):
			var tree := _tree_for(map, day)
			_repaint_for(map, day)
			var plain := _pictures_by_street(map, SealPlanner.plan_day(rows, map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day)))
			var seals := SealPlanner.plan_day(rows, map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day), none, none, null, doors)
			var said: Array[String] = []
			for body in seals:
				var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
				if segment == null:
					continue
				said.append("SEAL %d %d %s %s %s" % [number, day, segment.key(), body.row_id(), body.placed_at()])
				if body.row_id() == "car_accident":
					crashes += 1
					if SealPlanner._shuts_a_way_in(map, segment, body, doors, SealPlanner._mouths_onto(map, segment)):
						before[int(plain.get(segment.key(), "") == "burst_water_main")] += 1
			said.sort()
			for line in said:
				print(line)
	print("BEFORE %d %d of %d" % [before[0], before[1], crashes])
	t.check(true, "ran")
