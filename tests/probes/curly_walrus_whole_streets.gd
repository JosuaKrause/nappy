extends RefCounted
## Measurement for what shuts a whole street (`SealPlanner`, `ClosurePlanner`): each of `CITIES` cities from the `FROM`th on (3 from
## 0) planned on each of `DAYS` (with commas) as the game plans it (`PlacementProbeDay`). A line a day: the streets sealed with each
## hard picture, those closed by each kind, apart by how the street runs, and how many streets are shut at all; and the hash of which
## streets those are and of what closed each, to lay beside another checkout's, with how many things the dawn placed; then a line a closed
## street (`OPEN`), one saying what else the roads dug up shut off (`LOST`, which has to be 0), and one (`CLOSED`) saying how many of the
## closed streets are shut to her at both ends and in the middle (`ShutStreets`), which has to be all, and what the day stands
## in one or beside one so that it reaches over it, which has to be no seal. Not a suite.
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
			var closed_by: Array[String] = []
			for closure in day.closures():
				closed_by.append("%s %d" % [closure.street_key(), closure.kind()])
			var keys := shut.keys()
			keys.sort()
			print("WHOLE city %d day %s: %d streets %d, closures %d, %d seals, %d placed, %s" % [i, named, shut.size(), hash(keys), hash(closed_by),
					day.seals().size(), day.placements().size(), JSON.stringify(kinds)])
			_say_what_is_open(day, i, named)
			day.city.free()
	t.check(true, "ran")

## A line a closed street: how much of its ground somebody can still walk on, by an alley or an archway between the two
## barriers, and whether the road of one closed for roadworks is dug up (`RoadDugUp`).
func _say_what_is_open(day: PlacementProbeDay, city: int, named: String) -> void:
	var dug_up := day.city._roads_dug_up(day.closures())
	for closure in day.closures():
		if closure is ParkClosure:
			continue
		var open := 0
		var ground := closure.tiles(day.map)
		for tile in ground:
			open += 0 if day.map.is_closed(tile) else 1
		var dug := "" if closure.kind() != RoadClosure.Kind.ROADWORKS else ", dug up" \
				if dug_up.any(func(road: RoadDugUp) -> bool: return closure.covers_tile(road.tiles()[0])) else ", not dug up"
		print("OPEN city %d day %s %s %s %s: %d of %d%s" % [city, named, closure.street_key(), RoadClosure.display_name(closure.kind()),
				"up" if closure.barrier_runs_across() else "across", open, ground.size(), dug])
	_say_what_is_lost(day, city, named)
	_say_what_stands_on_them(day, city, named)

func _say_what_stands_on_them(day: PlacementProbeDay, city: int, named: String) -> void:
	var streets := ShutStreets.new(day.map)
	var closed := 0
	var shut := 0
	var on_them: Array[String] = []
	for closure in day.closures():
		if closure is ParkClosure:
			continue
		var ground := closure.tiles(day.map)
		var tiles := Rect2i(ground[0], Vector2i.ONE).merge(Rect2i(ground[-1], Vector2i.ONE))
		closed += 1
		var asked: Array[Vector2i] = [tiles.position, tiles.get_center(), tiles.end - Vector2i.ONE]
		shut += 1 if asked.all(streets.is_shut) else 0
		var street := day.map.tile_rect_to_world(tiles)
		for plan: EventPlan in day.seals() + day.placements():
			var stands_on := plan.standing_ground()
			if street.has_point(plan.placed_at()) or not stands_on.is_empty() and stands_on.box().intersects(street):
				on_them.append("%s %s %s" % [plan.row_id(), "in" if street.has_point(plan.placed_at()) else "reaches over", closure.street_key()])
	print("CLOSED city %d day %s: %d streets, %d shut to her, on them %s" % [city, named, closed, shut, on_them])

## The ground open with the closures alone and shut with their roads dug up as well, outside the closed streets.
func _say_what_is_lost(day: PlacementProbeDay, city: int, named: String) -> void:
	var dug_up := day.city._roads_dug_up(day.closures())
	var open: Dictionary[Vector2i, bool] = {}
	day.map.close_streets(day.closures())
	for tile in _reached(day.map):
		open[tile] = true
	day.map.close_streets(day.closures(), dug_up)
	for tile in _reached(day.map):
		open.erase(tile)
	var inside := 0
	for closure in day.closures():
		for tile in closure.tiles(day.map):
			if open.erase(tile):
				inside += 1
	print("LOST city %d day %s: %d outside, %d in the closed streets, %d dug up" % [city, named, open.size(), inside, dug_up.size()])

## Every tile somebody can walk to from her doorstep past the day's closed ground.
func _reached(map: CityMap) -> Array[Vector2i]:
	var closed: Dictionary = {}
	for closure_tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
		if map.is_closed(closure_tile):
			closed[closure_tile] = true
	var grid := ReachabilityGrid.build(map)
	var reached := grid.flood([map.world_to_tile(map.doorstep_world_position())], closed)
	var found: Array[Vector2i] = []
	for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
		if map.is_walkable(tile) and not closed.has(tile) and grid.reaches(tile, closed, reached):
			found.append(tile)
	return found
