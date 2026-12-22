extends RefCounted
## Events a screen and what stands on a street of her route, per day, on the game's own sizes.
## DB_FROM (first city, 0), DB_COUNT (cities), DB_DAYS ("2,3,5,6,9,10,12,13"). Cities and streams are
## `PlacementProbeDay`'s (90210 + i*31, run seed 2, heat 0), planned as the game plans a day.
## Prints one DN line a city a day (sums, so that lines add up) and DS lines for the streets of her route.

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("DB_FROM"))
	var count := maxi(1, int(OS.get_environment("DB_COUNT")))
	var days := OS.get_environment("DB_DAYS")
	if days == "":
		days = "2,3,5,6,9,10,12,13"
	var difficulty := RouteDifficulty.new()
	var tile_px := float(Tuning.TILE_SIZE)
	for i in range(from, from + count):
		for word in days.split(",", false):
			var day := int(word)
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
			var map := the_day.map
			var placed: Array[EventPlan] = []
			var moments := 0
			for plan in the_day.placements():
				var mode := plan.spawn_mode_on(day)
				if mode == EventDef.SpawnMode.AHEAD_OF_PLAYER or mode == EventDef.SpawnMode.TOWARD_PLAYER \
						or (plan.is_sent_ahead() and not plan.is_placed()):
					moments += 1
					continue
				if plan.is_placed() and not plan.row().is_ambient():
					placed.append(plan)
			var tree := the_day.tree()
			var radius := Tuning.EVENT_STREAM_RADIUS
			var half := Tuning.VIEW_HALF_EXTENT
			var cells := 0
			var stream_sum := 0
			var screen_sum := 0
			var screen_most := 0
			var empty := 0
			for cell in tree.cells():
				var her := tree.cell_centre(cell)
				var in_stream := 0
				var on_screen := 0
				for plan in placed:
					var d := plan.placed_at() - her
					if d.length() <= radius:
						in_stream += 1
					if absf(d.x) <= half.x and absf(d.y) <= half.y:
						on_screen += 1
				cells += 1
				stream_sum += in_stream
				screen_sum += on_screen
				screen_most = maxi(screen_most, on_screen)
				empty += int(on_screen == 0)
			# The streets of her route, up the screen and across it, and what stands on each.
			var streets := {"up": [0, 0.0, 0, 0.0], "across": [0, 0.0, 0, 0.0]}
			for segment: StreetNetwork.Segment in map.street_network().segments():
				if the_day.corridor.view_of(segment) != PlacementView.View.ON_THE_ROUTE:
					continue
				var rect := segment.tile_rect()
				var way := "up" if rect.size.y > rect.size.x else "across"
				var s: Array = streets[way]
				s[0] += 1
				s[1] += maxi(rect.size.x, rect.size.y) * tile_px
				for plan in placed:
					if map.street_network().segment_containing(map.world_to_tile(plan.placed_at())) == segment:
						s[2] += 1
						var price := difficulty._price_of(plan.row())
						if price != RouteDifficulty.UNPRICED:
							s[3] += price
			var route_events := 0
			var route_price := 0.0
			for plan in placed:
				var tile := map.world_to_tile(plan.placed_at())
				var segment := map.street_network().segment_containing(tile)
				var on := the_day.corridor.view_of(segment) == PlacementView.View.ON_THE_ROUTE if segment \
						else the_day.corridor.depth(tile) == 0
				if on:
					route_events += 1
					var price := difficulty._price_of(plan.row())
					if price != RouteDifficulty.UNPRICED:
						route_price += price
			print("DN city %d day %d act %d placed %d moments %d cells %d stream %d screen %d most %d empty %d route %d price %.0f tiles %d" % [
					i, day, Tuning.act_for_day(day), placed.size(), moments, cells, stream_sum, screen_sum,
					screen_most, empty, route_events, route_price, map.size_in_tiles().x * map.size_in_tiles().y])
			for way: String in streets:
				var s: Array = streets[way]
				print("DS city %d day %d act %d %s streets %d px %.0f events %d price %.1f" % [i, day,
						Tuning.act_for_day(day), way, s[0], s[1], s[2], s[3]])
			the_day.city.free()
	t.check(true, "printed")
