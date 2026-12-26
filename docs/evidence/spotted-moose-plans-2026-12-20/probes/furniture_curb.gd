extends RefCounted
## Measurement probe for the plan of where the streets' furniture stands
## (`docs/evidence/spotted-moose-plans-2026-12-20/design.md`): **how much of each sidewalk's curb
## row and house row a day's events take, tile by tile along the block.** Not a suite: it prints.
##
##     tools/test.sh probes/furniture_curb.gd
##
## Each day is planned as `PlacementProbeDay` plans it, on ordinary streets only. Every placed plan
## but the region wall's is read as the square round where its body stands
## (`EventPlan.body_at()`), as far to each side as its body blocks the way
## (`EventPlan.obstructs_within()`), eight pixels at least. Prints `FC day seeds curb_tiles
## curb_taken house_taken closed tree bodies n sides n taken` (a side is one sidewalk of one
## block) and, summed over the days, `FK row k tiles taken` for each place `k` along the block,
## counted from the nearer junction's mouth.

const SEEDS := 6
const DAYS := [1, 3, 5, 7, 9, 11, 12, 14]

func run(t: TestRunner) -> void:
	var by_k := {}
	for day: int in DAYS:
		var curb_tiles := 0
		var curb_taken := 0
		var house_taken := 0
		var closed := 0
		var on_trees := 0
		var bodies := 0
		var sides := 0
		var sides_taken := 0
		for i in SEEDS:
			var the_day := PlacementProbeDay.prepared(day, i, "furniture_curb", t)
			var map := the_day.map
			var taken := {}
			var plans: Array[EventPlan] = the_day.placements()
			for plan in plans:
				if not plan.is_placed() or plan.is_in_the_wall():
					continue
				if plan.obstructs_within() > 0.0:
					bodies += 1
				var reach := maxf(plan.obstructs_within(), 8.0)
				var at := plan.body_at()
				var low := ((at - Vector2.ONE * reach) / float(Tuning.TILE_SIZE)).floor()
				var high := ((at + Vector2.ONE * reach) / float(Tuning.TILE_SIZE)).floor()
				for y in range(int(low.y), int(high.y) + 1):
					for x in range(int(low.x), int(high.x) + 1):
						taken[Vector2i(x, y)] = true
			var trees := StreetTrees.footprint_tiles(map)
			for segment in map.street_network().segments():
				if map.is_main_road_segment(segment):
					continue
				var section := segment.section()
				var rect := segment.tile_rect()
				var length: int = rect.size.x if segment.horizontal else rect.size.y
				for offset in section.sidewalk_lanes():
					var is_curb := section.curb_lanes().has(offset)
					var side_taken := false
					for k in length:
						var tile := Vector2i(rect.position.x + k, rect.position.y + offset) \
								if segment.horizontal \
								else Vector2i(rect.position.x + offset, rect.position.y + k)
						var from_mouth := mini(k, length - 1 - k)
						var key := "%s %d" % ["curb" if is_curb else "house", from_mouth]
						var counts: Vector2i = by_k.get(key, Vector2i.ZERO)
						counts.x += 1
						if taken.has(tile):
							counts.y += 1
							if is_curb:
								curb_taken += 1
								side_taken = true
							else:
								house_taken += 1
						by_k[key] = counts
						if is_curb:
							curb_tiles += 1
							if map.is_closed(tile):
								closed += 1
							if trees.has(tile):
								on_trees += 1
					if is_curb:
						sides += 1
						if side_taken:
							sides_taken += 1
			the_day.city.free()
		print("FC %d %d %d %d %d %d %d bodies %d sides %d %d" % [day, SEEDS, curb_tiles,
				curb_taken, house_taken, closed, on_trees, bodies, sides, sides_taken])
	var keys := by_k.keys()
	keys.sort()
	for key: String in keys:
		var counts: Vector2i = by_k[key]
		print("FK %s %d %d" % [key, counts.x, counts.y])
	t.check(true, "furniture curb probe ran")
