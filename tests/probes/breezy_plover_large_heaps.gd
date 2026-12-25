extends RefCounted
## **How many large heaps a day has, on which walls, and what they do to the ground**, over cities by days: how many stand
## before a house over, under and beside its street, how many of the places a sheet may hang one keeps her from, how many
## leave less than she is wide beside them, and which parts of the city she could walk to are cut off by them.
##
##     CITIES=10 FROM=0 DAYS=12,14 tools/test.sh probes/breezy_plover_large_heaps.gd

func run(t: TestRunner) -> void:
	var first := int(OS.get_environment("FROM"))
	var cities := int(OS.get_environment("CITIES"))
	for named in OS.get_environment("DAYS").split(","):
		var day := int(named)
		var told := {"rolled": 0, "at dawn": 0, "over": 0, "under": 0, "beside": 0, "after the units": 0, "on a wall with sheets": 0,
				"sheet places": 0, "cut off": 0}
		var slowest := 0.0
		var way := 0.0
		for i in range(first, first + cities):
			var the_day := PlacementProbeDay.prepared(day, i, "shared_ground", t, true)
			var drawn := the_day.placements()
			var map := the_day.map
			var asked := Time.get_ticks_usec()
			var sheets := the_day.city.fronts().sheet_ground()
			var sheets_took := (Time.get_ticks_usec() - asked) / 1000.0
			told["sheet places"] += sheets.size()
			var sites := GarbageSacks.sites_on(map, day)
			for site in sites:
				told["rolled"] += int(not TrashKit.solid(site.pictures(day)[0]).is_empty())
			asked = Time.get_ticks_usec()
			var sacks := GarbageSacks.new(map, day, TakenGround.new(map, the_day.standing(), the_day.city.fronts().doorways(), sheets))
			var out: Dictionary[GarbageSacks.Placed, bool] = {}
			for placed in sacks.put_out(sites):
				if placed.stops_her():
					out[placed] = true
					told["over" if placed.site().wall() == Vector2i.UP else "under" if placed.site().wall() == Vector2i.DOWN else "beside"] += 1
			slowest = maxf(slowest, (Time.get_ticks_usec() - asked) / 1000.0)
			told["at dawn"] += out.size()
			for plan in drawn:
				asked = Time.get_ticks_usec()
				for gone: GarbageSacks.Placed in sacks.make_way_for(plan):
					out.erase(gone)
				way = maxf(way, (Time.get_ticks_usec() - asked) / 1000.0)
			told["after the units"] += out.size()
			var home := map.home_tile()
			var before := map.reach_count(map.walk_field(home))
			var shut := {}
			for placed: GarbageSacks.Placed in out:
				for tile in placed.tiles_under(map.grid()):
					shut[tile] = true
				for sheet in sheets:
					told["on a wall with sheets"] += int(placed.body().any(func(rect: Rect2) -> bool: return rect.intersects(sheet)))
			var after := map.reach_count(map.walk_field(home, shut))
			told["cut off"] += before - after - shut.size()
			print("CITY %d day %d: %d large, sheets asked in %.1f ms" % [i, day, out.size(), sheets_took])
			the_day.city.free()
		print("LARGE day %d, %d cities: %s, put out in %.1f ms, a row at most %.2f ms" % [day, cities, told, slowest, way])
	t.check(true, "ran")
