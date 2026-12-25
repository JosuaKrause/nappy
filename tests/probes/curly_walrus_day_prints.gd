extends RefCounted
## **A fingerprint of every planned day**: its plans, its route tree and its closed streets, over cities by days, to lay beside another
## branch's. `CITIES` is how many, `FROM` the first and `DAYS` the days, `6,7,8`.
##
##     DAYS=6,7,8 CITIES=30 tools/test.sh probes/curly_walrus_day_prints.gd

func run(t: TestRunner) -> void:
	var first := int(OS.get_environment("FROM"))
	for named in OS.get_environment("DAYS").split(","):
		for i in range(first, first + int(OS.get_environment("CITIES"))):
			var the_day := PlacementProbeDay.prepared(int(named), i, "shared_ground", t, true)
			var plans: Array[String] = []
			for plan in the_day.placements():
				plans.append(the_day.fingerprint_of(plan))
			for plan in the_day.standing():
				plans.append(the_day.fingerprint_of(plan))
			var routes: Array = []
			for branch in the_day.tree().branches():
				routes.append(branch.routes)
			print("PRINT %s %d plans %d %d routes %d closed %d" % [named, i, plans.size(), hash(plans), hash(routes),
					hash(the_day.map.closed_tile_set())])
			the_day.city.free()
	t.check(true, "ran")
