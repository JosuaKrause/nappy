extends RefCounted
## What stands on a sidewalk on real days, and the room left beside it, on the game's own sizes: every placed or
## standing plan with a solid body that does not move, on a sidewalk of a street. CB lines: row, street up or across,
## which sidewalk, the body's place across the street (px from its low edge), its reach, and the widest free strip
## left across that sidewalk beside it, counting every other such body overlapping it along the street (px; she is 28
## wide). DB_FROM, DB_COUNT, DB_DAYS as the density probe.

const HER := 28.0

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("DB_FROM"))
	var count := maxi(1, int(OS.get_environment("DB_COUNT")))
	var days := OS.get_environment("DB_DAYS")
	if days == "":
		days = "2,3,5,6,9,10,12,13"
	for i in range(from, from + count):
		for word in days.split(",", false):
			var day := int(word)
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
			var map := the_day.map
			var all: Array[EventPlan] = []
			for plan in the_day.placements():
				if plan.is_placed():
					all.append(plan)
			all.append_array(the_day.standing())
			var bodies: Array[EventPlan] = []
			for plan in all:
				if plan.row().has_a_body() and not plan.row().moves() and plan.obstructs_within() > 0.0:
					bodies.append(plan)
			for plan in bodies:
				var at := plan.body_at()
				var tile := map.world_to_tile(at)
				var segment := map.street_network().segment_containing(tile)
				if segment == null or map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
					continue
				var width := segment.section().width_px()
				var walk := segment.section().sidewalk_px()
				var place := SpanningStreets.across(map, segment, at)
				var high := place > width * 0.5
				var low_edge := width - walk if high else 0.0
				var reaches: Array[Vector2] = []
				for other in bodies:
					var d := other.body_at() - at
					var along := absf(d.x) if segment.horizontal else absf(d.y)
					if along <= plan.obstructs_within() + other.obstructs_within() \
							and map.street_network().segment_containing(map.world_to_tile(other.body_at())) == segment:
						reaches.append(Vector2(SpanningStreets.across(map, segment, other.body_at()) - low_edge,
								other.obstructs_within()))
				reaches.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x - a.y < b.x - b.y)
				var covered := 0.0
				var widest := 0.0
				for reach in reaches:
					widest = maxf(widest, minf(reach.x - reach.y, walk) - covered)
					covered = maxf(covered, reach.x + reach.y)
				widest = maxf(widest, walk - covered)
				print("CB city %d day %d row %s %s %s place %.0f reach %.0f beside %d free %.0f" % [i, day, plan.row_id(),
						"across" if segment.horizontal else "up", "high" if high else "low", place,
						plan.obstructs_within(), reaches.size() - 1, widest])
			the_day.city.free()
	t.check(true, "printed")
