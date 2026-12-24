extends RefCounted
## Measurement probe for minty-ibis: **what a park is to her with its playground**, on the first `PARKS` parks of the cities of
## `PlacementProbeDay` and the days of `DAYS`, every second calm area used. To be run on two checkouts, one after the other.
##
## Prints:
##
## - `PP`: the parks, how many px of their ground are free for her middle with everything solid of the park standing, as a share of
##   all of it, and the mean of what that ground does to the sleepiness and to the excitement (`City.sleepiness_multiplier()`,
##   `City.decay_multiplier()`), and how many solid things stand there;
## - `PD day`: the things the day places in the whole city, how many of them in parks, and how many of those have a body;
## - `PR row count`: the same by row, over all days.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/minty_ibis_playground_day.gd

const PARKS := 40
const DAYS: Array[int] = [2, 5, 8, 11]
const STEP := 8.0

func run(t: TestRunner) -> void:
	var rows := {}
	for day in DAYS:
		var parks := 0
		var asked := 0
		var free := 0
		var sleep := 0.0
		var decay := 0.0
		var solids := 0
		var things := 0
		var in_parks := 0
		var with_a_body := 0
		var city := 0
		while parks < PARKS:
			var the_day := PlacementProbeDay.prepared(day, city, "placement_rows", t, false, true)
			city += 1
			var map := the_day.map
			var lots: Array[Rect2] = []
			for block: Vector2i in map.blocks_with_layouts():
				if map.tile_at(map.lot_rect(block).position) != GameEnums.TileType.PARK:
					continue
				var ground := map.tile_rect_to_world(map.lot_rect(block))
				lots.append(ground)
				if parks == PARKS:
					continue
				parks += 1
				var feet: Array[Rect2] = []
				for thing in map.park_furniture(block).solids():
					feet.append(thing.foot().grow(Tuning.PLAYER_BODY_RADIUS))
				solids += feet.size()
				for row in floori(ground.size.y / STEP):
					for column in floori(ground.size.x / STEP):
						var at := ground.position + (Vector2(column, row) + Vector2.ONE * 0.5) * STEP
						asked += 1
						if not feet.any(func(foot: Rect2) -> bool: return foot.has_point(at)):
							free += 1
							sleep += the_day.city.sleepiness_multiplier(at)
							decay += the_day.city.decay_multiplier(at)
			for plan in the_day.placements():
				if not plan.is_placed():
					continue
				things += 1
				rows[plan.row_id()] = int(rows.get(plan.row_id(), 0)) + 1
				if lots.any(func(lot: Rect2) -> bool: return lot.has_point(plan.placed_at())):
					in_parks += 1
					with_a_body += int(plan.row().has_a_body())
			the_day.city.free()
		print("PP day %d: %d parks of %d cities, %.1f%% of their ground free for her, sleepiness x%.3f, decay x%.3f, %d solid things" % [
				day, parks, city, 100.0 * free / asked, sleep / free, decay / free, solids])
		print("PD day %d: %d things placed, %d in parks, %d of them with a body" % [day, things, in_parks, with_a_body])
	var names := rows.keys()
	names.sort()
	for named: String in names:
		print("PR %s %d" % [named, rows[named]])
	t.check(true, "ran")
