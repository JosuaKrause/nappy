extends RefCounted
## Measurement probe for the balance skill's four measures of a day's density, on the dawn
## `placement_rows.gd` plans (its 18 cities from `PlacementProbeDay.BASE` and its streams): **placed
## per day, met on a route, live inside `Tuning.EVENT_STREAM_RADIUS` and on screen at once**, on days
## 1, 2, 4, 9 and 14, **each day handed its tutorial route as the game hands it** (`PlacementProbeDay`'s
## `with_route`: days 1 and 2 walk one, the rest none), so day 2's two lesson rows and the crash stand. Not a suite: it prints rather than asserting, so it lives here under
## `tests/probes/`, where the runner never discovers it, and runs only by name, on either tree:
##
##     tools/test.sh probes/merry_lark_four_measures.gd   (prints ZZM lines)
##
## Per day, averaged over the cities: the placed plans; those on a tile of the day's route corridor
## (`Corridor.depth()` 0); and, standing her at the centre of every cell of the day's route tree
## (`RouteTree.cells()`, `cell_centre()`), the placed plans within the stream radius of her and
## those whose placed point lies inside her view (`Tuning.VIEW_HALF_EXTENT` about her, the camera's
## look-ahead and the picture's extent left out), the most at one cell and the mean over the cells.
## The route tree is the one the day was planned on, grown with the day's route. The record merry-lark compares it before and after the second tutorial park.

const SEEDS := 18
const DAYS: Array[int] = [1, 2, 4, 9, 14]

func run(t: TestRunner) -> void:
	for day in DAYS:
		var placed := 0
		var on_route := 0
		var stream_max := 0.0
		var stream_sum := 0.0
		var screen_max := 0.0
		var screen_sum := 0.0
		var samples := 0
		for i in SEEDS:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, true)
			var map := the_day.map
			var at := PackedVector2Array()
			for plan in the_day.placements():
				if not plan.is_placed():
					continue
				placed += 1
				var tile := map.world_to_tile(plan.placed_at())
				if the_day.corridor.depth(tile) == 0:
					on_route += 1
				at.append(plan.placed_at())
			var tree := the_day.tree()
			var most_stream := 0
			var most_screen := 0
			for cell in tree.cells():
				var her := tree.cell_centre(cell)
				var in_stream := 0
				var on_screen := 0
				for p in at:
					var d := p - her
					if d.length() <= Tuning.EVENT_STREAM_RADIUS:
						in_stream += 1
					if absf(d.x) <= Tuning.VIEW_HALF_EXTENT.x and absf(d.y) <= Tuning.VIEW_HALF_EXTENT.y:
						on_screen += 1
				most_stream = maxi(most_stream, in_stream)
				most_screen = maxi(most_screen, on_screen)
				stream_sum += in_stream
				screen_sum += on_screen
				samples += 1
			stream_max += most_stream
			screen_max += most_screen
			the_day.city.free()
		print("ZZM day %d | placed %.1f a city | on the route %.1f a city | inside the stream radius: most %.1f, mean %.1f | on screen: most %.1f, mean %.2f" % [
				day, placed / float(SEEDS), on_route / float(SEEDS), stream_max / SEEDS,
				stream_sum / maxf(samples, 1), screen_max / SEEDS, screen_sum / maxf(samples, 1)])
	t.check(true, "a probe asserts nothing")
