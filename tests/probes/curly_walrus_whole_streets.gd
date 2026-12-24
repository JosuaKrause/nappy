extends RefCounted
## Measurement for what shuts a whole street (`SealPlanner`, `ClosurePlanner`): each of `CITIES` cities from the `FROM`th on (3 from
## 0) planned on each of `DAYS` (with commas) as the game plans it (`PlacementProbeDay`). A line a day: the streets sealed with each
## hard picture, those closed by each kind, apart by how the street runs, and how many streets are shut at all; and the hash of which
## streets those are, to lay beside another checkout's; then a line a closed street (`OPEN`). Not a suite.
##
##     CITIES=30 tools/test.sh probes/curly_walrus_whole_streets.gd

func run(t: TestRunner) -> void:
	var cities := maxi(1, int(OS.get_environment("CITIES"))) if OS.has_environment("CITIES") else 3
	var from := int(OS.get_environment("FROM"))
	var days := (OS.get_environment("DAYS") if OS.has_environment("DAYS") else "1,2,3,4,5,6,7,8,9,10,11,12,13,14").split(",")
	for i in range(from, from + cities):
		for named in days:
			var day := PlacementProbeDay.prepared(int(named), i, "whole streets", t, true)
			var map := day.map
			var shut: Dictionary[Vector3i, bool] = {}
			var kinds: Dictionary[String, int] = {}
			var once: Dictionary[String, bool] = {}
			for body in day.seals():
				var street := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
				if street == null:
					continue
				var counted := "%s %s" % [body.row_id(), street.key()]
				shut[street.key()] = true
				if not once.has(counted) and body.row_id() in ["burst_water_main", "collapsed_frontage", "fallen_tree", "works_fence",
						"car_accident"]:
					once[counted] = true
					var how := "%s %s%s" % [body.row_id(), "across" if street.horizontal else "up",
							" paved" if TutorialRoute.is_a_precinct(map, street) else ""]
					kinds[how] = int(kinds.get(how, 0)) + 1
			for closure in day.closures():
				if closure is ParkClosure:
					continue
				shut[closure.street_key()] = true
				var how := "closed: %s %s" % [RoadClosure.display_name(closure.kind()), "up" if closure.barrier_runs_across() else "across"]
				kinds[how] = int(kinds.get(how, 0)) + 1
			kinds.sort()
			var keys := shut.keys()
			keys.sort()
			print("WHOLE city %d day %s: %d streets %d, %s" % [i, named, shut.size(), hash(keys), JSON.stringify(kinds)])
			_say_what_is_open(day, i, named)
			day.city.free()
	t.check(true, "ran")

## A line a closed street: how much of its ground somebody can still walk on, by an alley or an archway between the two
## barriers, and whether the road of one closed for roadworks is dug up (`RoadDugUp`).
func _say_what_is_open(day: PlacementProbeDay, city: int, named: String) -> void:
	for closure in day.closures():
		if closure is ParkClosure:
			continue
		var open := 0
		var ground := closure.tiles(day.map)
		for tile in ground:
			open += 0 if day.map.is_closed(tile) else 1
		var dug := "" if closure.kind() != RoadClosure.Kind.ROADWORKS else ", dug up" \
				if RoadDugUp.in_the_street(closure, day.map, [] as Array[float]) != null else ", not dug up"
		print("OPEN city %d day %s %s %s %s: %d of %d%s" % [city, named, closure.street_key(), RoadClosure.display_name(closure.kind()),
				"up" if closure.barrier_runs_across() else "across", open, ground.size(), dug])
