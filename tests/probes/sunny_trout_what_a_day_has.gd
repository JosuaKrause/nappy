extends RefCounted
## Measurement for what a day has beside another checkout: for each city and day, every event of the day, those that stand
## before she sets off and those a street draws as she comes near alike, counted by its row. Not a suite. Each day is
## planned as the game plans it (`PlacementProbeDay`), with its closures, its seals and its tutorial route.
##
## `FROM` and `TO` are the cities (0 to 29), over days 1 to 14. A line `HAS city day row count` for each row of a day, and
## `STANDS city day hash`, a number made of every row and its place, so that two days with the same rows elsewhere show.
##
##     FROM=0 TO=9 tools/test.sh probes/sunny_trout_what_a_day_has.gd

func run(t: TestRunner) -> void:
	for i in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO")) + 1):
		for day in range(1, 15):
			var the_day := PlacementProbeDay.prepared(day, i, "what_a_day_has", t, true)
			var counts := {}
			var said: Array[String] = []
			var plans := the_day.standing()
			plans.append_array(the_day.placements())
			for plan in plans:
				var id := plan.row_id()
				counts[id] = int(counts.get(id, 0)) + 1
				said.append("%s %s" % [id, plan.placed_at()])
			for id: String in counts:
				print("HAS %d %d %s %d" % [i, day, id, counts[id]])
			said.sort()
			print("STANDS %d %d %d" % [i, day, hash("|".join(said))])
			the_day.city.free()
	t.check(true, "ran")
