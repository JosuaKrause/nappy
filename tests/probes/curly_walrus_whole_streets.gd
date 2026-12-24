extends RefCounted
## Measurement for what shuts a whole street (`SealPlanner`, `ClosurePlanner`): each of `CITIES` cities from the `FROM`th on (3 from
## 0) planned on each of `DAYS` (with commas) as the game plans it (`PlacementProbeDay`). A line a day: the streets sealed with each
## hard picture, those closed by each kind, apart by how the street runs, and how many streets are shut at all; and the hash of which
## streets those are, to lay beside another checkout's. Not a suite.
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
			_say_what_falls(day)
			day.city.free()
	t.check(true, "ran")

func _say_what_falls(day: PlacementProbeDay) -> void:
	for segment in day.map.street_network().segments():
		if not day.map.has_street(segment.key()):
			continue
		var why := ""
		for body in day.seals():
			if body.row_id() == "collapsed_frontage" and segment.tile_rect().has_point(day.map.world_to_tile(body.placed_at())):
				why = "front"
		for closure in day.closures():
			if closure.street_key() == segment.key() and closure.kind() == RoadClosure.Kind.RUBBLE:
				why = "wall"
		if why == "" and not (day._i % 5 == 0 and day._day == 4):
			continue
		var found := {}
		var street := day.map.tile_rect_to_world(segment.tile_rect())
		var over := street.get_center().y if segment.horizontal else street.get_center().x
		var from := street.position.x if segment.horizontal else street.position.y
		var to := street.end.x if segment.horizontal else street.end.y
		var spots := 0
		var colored: Dictionary[int, int] = {}
		for along in range(int(from) + 70, int(to) - 69, 8):
			var house := _house_for(day.city, not segment.horizontal, along, over, segment.section().width_px())
			if house != null:
				spots += 1
				var color := posmod(house.look_variant(), 6)
				colored[color] = int(colored.get(color, 0)) + 1
		print("FALL %s %s%s spots %d %s" % [why if why != "" else "any", "across" if segment.horizontal else "up",
				" paved" if TutorialRoute.is_a_precinct(day.map, segment) else "", spots, colored])

func _house_for(city: City, vertical: bool, along: float, over: float, wide: float) -> Building:
	var edge := Vector2(over + wide * 0.5, along) if vertical else Vector2(along, over + wide * 0.5 - 16.0)
	var found: Building = null
	for house: Building in city.buildings():
		if house.is_power_station() or house.is_a_front_yard():
			continue
		var lot := Rect2(house.global_position - Vector2(house._footprint.x * 0.5, house._footprint.y), house._footprint)
		var roof := Rect2(lot.position - Vector2(0.0, 16.0), Vector2(lot.size.x, lot.size.y + 16.0 - house.wall_tiles() * 32.0))
		if vertical:
			if absf(lot.position.x - edge.x) < 2.0 and roof.position.y < along - 78.0 and roof.end.y > along + 74.0:
				found = house
			continue
		if absf(lot.position.y - 16.0 - edge.y) < 2.0 and lot.position.x < along - 74.0 and lot.end.x > along + 74.0:
			found = house
		if absf(house.global_position.y - (over - wide * 0.5)) < 2.0 and lot.has_point(Vector2(along, over - wide * 0.5 - 5.0)):
			if absf(house.to_global(house.way_in_local_point(0.0)).x - along) < 60.0:
				return null
	if found == null:
		return null
	for entry in found._roof_layout():
		var foot := found.to_global(found._foot_of(entry)) - edge
		if vertical and foot.x < 80.0 and absf(foot.y - 30.0) < 95.0 or not vertical and absf(foot.x) < 88.0 and foot.y < 112.0:
			return null
	return found
