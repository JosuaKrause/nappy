extends RefCounted
## **How much garbage a day has, and how much of it stands inside something**, over cities by days: as `GarbageSacks` puts it
## out, with how much of any place a chalk mark may stand its pictures cover, the dawn's plans first and then every row drawn after told to it, beside the rule it replaced (a sack 8 px off its
## tile's middle, whatever stands there). `CITIES`, `FROM` and `DAYS` as `curly_walrus_day_prints.gd` has them.

func run(t: TestRunner) -> void:
	var first := int(OS.get_environment("FROM"))
	var cities := int(OS.get_environment("CITIES"))
	for named in OS.get_environment("DAYS").split(","):
		var day := int(named)
		var told := {"sites": 0, "piles": 0, "out": 0, "piles out": 0, "old inside": 0, "new inside": 0, "px of trash": 0, "px of old": 0,
				"in alleys": 0, "marks": 0, "marks covered": 0, "most of one": 0}
		var kinds := {}
		var slowest := 0.0
		for i in range(first, first + cities):
			var the_day := PlacementProbeDay.prepared(day, i, "shared_ground", t, true)
			var drawn := the_day.placements()
			var started := Time.get_ticks_usec()
			var sites := GarbageSacks.sites_on(the_day.map, day)
			var rolled := Time.get_ticks_usec()
			var doorways := the_day.city.fronts().doorways()
			var sacks := GarbageSacks.new(the_day.map, day, TakenGround.new(the_day.map, the_day.standing(), doorways))
			var out := {}
			for placed in sacks.put_out(sites):
				out[placed] = true
			slowest = maxf(slowest, (Time.get_ticks_usec() - started) / 1000.0)
			print("TOOK rolls %.1f, putting out %.1f ms" % [(rolled - started) / 1000.0, (Time.get_ticks_usec() - rolled) / 1000.0])
			var longest := 0
			for plan in drawn:
				var asked := Time.get_ticks_usec()
				var moved := sacks.make_way_for(plan)
				longest = maxi(longest, Time.get_ticks_usec() - asked)
				for gone: GarbageSacks.Placed in moved:
					out.erase(gone)
					if moved[gone] != null:
						out[moved[gone]] = true
			print("WAY %d rows put down, the longest %.2f ms" % [drawn.size(), longest / 1000.0])
			var all := drawn.duplicate()
			all.append_array(the_day.standing())
			told["sites"] += sites.size()
			for site in sites:
				told["piles"] += int(site.is_a_pile())
				var wide := 42.0 if site.is_a_pile() else 28.0
				told["px of old"] += int(wide)
				var at := the_day.map.tile_to_world(site.tile())
				if the_day.map.tile_at(site.tile()) != GameEnums.TileType.ALLEY:
					at += Vector2(site.wall()) * 8.0
				told["old inside"] += int(_is_inside(Rect2(at - Vector2(wide * 0.3, 5.0), Vector2(wide * 0.6, 8.0)), all))
			var seen: Array[Rect2] = []
			for placed: GarbageSacks.Placed in out:
				told["in alleys"] += int(the_day.map.tile_at(the_day.map.world_to_tile(placed.at())) == GameEnums.TileType.ALLEY)
				seen.append(Rect2(placed.at() - TrashKit.ground_point(placed.picture()),
						AtlasTable.baked().native_size(TrashKit.picture(placed.picture()))))
				told["out"] += 1
				told["piles out"] += int(placed.site().is_a_pile())
				told["px of trash"] += int(placed.ground().size.x)
				told["new inside"] += int(_is_inside(placed.ground(), all))
				kinds[placed.picture()] = int(kinds.get(placed.picture(), 0)) + 1
			for tile in the_day.map.chalk_marks().tiles():
				var mark := Rect2(the_day.map.tile_to_world(tile) - Vector2(16.0, 16.0), Vector2(32.0, 32.0))
				var most := 0
				for picture in seen:
					most = maxi(most, roundi(picture.intersection(mark).get_area() / mark.get_area() * 100.0))
				told["marks"] += 1
				told["marks covered"] += int(most > 0)
				told["most of one"] = maxi(told["most of one"], most)
			the_day.city.free()
		print("GARBAGE day %d, %d cities: %s %s, slowest %.1f ms" % [day, cities, told, kinds, slowest])
	t.check(true, "ran")

static func _is_inside(ground: Rect2, plans: Array[EventPlan]) -> bool:
	var body := ShutGround.rect(ground)
	for plan in plans:
		if not plan.is_spent() and plan.standing_ground().overlaps(body):
			return true
	return false
