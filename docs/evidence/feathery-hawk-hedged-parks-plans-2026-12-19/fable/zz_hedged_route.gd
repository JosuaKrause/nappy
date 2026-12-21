extends RefCounted
## Measurement probe for the design of hedged parks (the queue entry feathery-hawk), second of two:
## **the design's own rule, measured**. The first (`zz_hedged_parks.gd`) shows that a hedge laid
## under today's rules loses the park on many days, because a route ends at a park's corner and the
## day's seals stand in the park's own streets. This one lays the hedge on the parks the design
## names (every park of one block but day 1's and the one with day 12's swing) and asks what the
## design's rule buys: **a route goes on from today's end cell to the nearest way in, and no seal
## stands on that stretch**.
##
## - `PARKS`: cities by how many parks carry a hedge under the rule;
## - `STRETCH`: from a route's end cell (the first sidewalk cell beside a corner's junction box) to
##   the nearest way in, in tiles, under the day's closures;
## - `SEALS`: how many of the day's seal bodies stand on such a stretch and would have to stand
##   elsewhere or not at all, of how many planned, and how many park-days have one;
## - `LOST`: park-days on which her doorstep reaches the park without its hedge and not with it,
##   under today's seals, and with the stretches kept clear;
## - `REACH`: calm areas her doorstep reaches a day, no hedge, hedge under today's seals, hedge with
##   the stretches kept clear; and the days with fewer than two.
##
## The stretch is every tile on a shortest walk from the end cell to the nearest way in, so a seal
## on either sidewalk of it counts: an upper bound on what the rule moves. Not a suite: it prints
## rather than asserts. Run by name, copied to `tests/probes/`:
##
##     tools/test.sh probes/zz_hedged_route.gd

static func _seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	found.append(4042)
	found.append(4242)
	for i in 14:
		found.append(20011 + 7907 * i)
	return found

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## Which sides carry a way in at their middle: all four, two facing each other, two that share a
## corner, the design's own (either of the two pairs, rolled for the park), or one.
const VARIANTS: Array[String] = ["four", "two_opposite", "two_adjacent", "two_rolled", "one"]
## How wide a way in is, in tiles.
const GAP := 2

class Park extends RefCounted:
	var block: Vector2i
	var rect: Rect2i
	var hedge: Dictionary[String, Dictionary] = {}
	var gaps: Dictionary[String, Dictionary] = {}

static func _side_tiles(rect: Rect2i, out: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if out == Vector2i.UP or out == Vector2i.DOWN:
		var y: int = rect.position.y if out == Vector2i.UP else rect.end.y - 1
		for x in range(rect.position.x, rect.end.x):
			found.append(Vector2i(x, y))
	else:
		var x: int = rect.position.x if out == Vector2i.LEFT else rect.end.x - 1
		for y in range(rect.position.y, rect.end.y):
			found.append(Vector2i(x, y))
	return found

static func _gated_sides(variant: String, block: Vector2i) -> Array[Vector2i]:
	var roll := absi(hash("hedge:%d:%d" % [block.x, block.y]))
	var sides: Array[Vector2i] = []
	match variant:
		"four":
			sides.assign(SIDES)
		"two_opposite":
			sides.append(SIDES[roll % 2])
			sides.append(SIDES[roll % 2 + 2])
		"two_adjacent":
			sides.append(SIDES[roll % 4])
			sides.append(SIDES[(roll + 1) % 4])
		"two_rolled":
			if (roll >> 3) % 2 == 0:
				sides.append(SIDES[roll % 2])
				sides.append(SIDES[roll % 2 + 2])
			else:
				sides.append(SIDES[roll % 4])
				sides.append(SIDES[(roll + 1) % 4])
		"one":
			sides.append(SIDES[roll % 4])
	return sides

static func _lay(park: Park) -> void:
	var ring := {}
	for out in SIDES:
		for tile in _side_tiles(park.rect, out):
			ring[tile] = true
	for variant in VARIANTS:
		var open := {}
		for out in _gated_sides(variant, park.block):
			var side := _side_tiles(park.rect, out)
			var first := int((side.size() - GAP) / 2.0)
			for i in GAP:
				open[side[first + i]] = true
		var hedge := {}
		for tile: Vector2i in ring:
			if not open.has(tile):
				hedge[tile] = true
		park.hedge[variant] = hedge
		park.gaps[variant] = open

static func _stats(values: Array[int]) -> String:
	if values.is_empty():
		return "none"
	var sorted: Array[int] = values.duplicate()
	sorted.sort()
	var sum := 0
	for value in sorted:
		sum += value
	return "n %d mean %.1f median %d p90 %d max %d" % [sorted.size(),
			float(sum) / sorted.size(), sorted[int(sorted.size() / 2.0)],
			sorted[int(sorted.size() * 0.9)], sorted[sorted.size() - 1]]

static func _nearest(map: CityMap, field: PackedInt32Array, tiles: Array[Vector2i]) -> int:
	var best := -1
	var width := map.size_in_tiles().x
	for tile in tiles:
		var at := field[tile.y * width + tile.x]
		if at >= 0 and (best < 0 or at < best):
			best = at
	return best

static func _calm_tiles(map: CityMap, rect: Rect2i, without: Dictionary = {}) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for tile in map.rect_tiles(rect):
		if Tile.is_calm(map.tile_at(tile)) and not without.has(tile):
			found.append(tile)
	return found

static func _keys(of: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for tile: Vector2i in of:
		found.append(tile)
	return found

static func _add(to: Dictionary, key: Variant, value: int) -> void:
	if not to.has(key):
		var fresh: Array[int] = []
		to[key] = fresh
	var list: Array[int] = to[key]
	list.append(value)

static func _list(of: Dictionary, key: Variant) -> Array[int]:
	var none: Array[int] = []
	if not of.has(key):
		return none
	var list: Array[int] = of[key]
	return list

static func _count(to: Dictionary, key: Variant, by := 1) -> void:
	to[key] = int(to.get(key, 0)) + by

static func _mean(values: Array[int]) -> String:
	if values.is_empty():
		return "-"
	var sum := 0
	for value in values:
		sum += value
	return "%.2f" % (float(sum) / values.size())

func run(t: TestRunner) -> void:
	var per_city := {}
	var parks_total := 0
	var stretch := {}
	var no_stretch := {}
	var seals_total := 0
	var seals_moved := {}
	var park_days := 0
	var park_days_with_a_moved_seal := {}
	var lost_today := {}
	var lost_clear := {}
	var reach_plain := {}
	var reach_today := {}
	var reach_clear := {}
	var under_two := {}
	var city_days := 0
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var width := map.size_in_tiles().x
		var walks := TutorialWalks.on(map)
		var home := map.world_to_tile(map.doorstep_world_position())
		var first_park := Vector2i(-1, -1)
		var first_route := walks.route_for(DaySpec.TutorialWalk.FIRST)
		if first_route:
			first_park = first_route.park_block()
		var first := CityState.new()
		first.begin_day(map.plans_by_block(), 1)
		map.repaint(first)
		var parks: Array[Park] = []
		for area in ClosurePlanner.calm_areas(map):
			var plan: BlockPlan = map.plans_by_block()[area.block]
			var one_block := map.lot_rect(area.block) == map.lattice().block_rect(area.block)
			if not one_block or plan.starting_purpose() != GameEnums.BlockPurpose.PARK:
				continue
			if area.block == first_park or plan.is_swing_park():
				continue
			var park := Park.new()
			park.block = area.block
			park.rect = area.rect
			_lay(park)
			parks.append(park)
		_count(per_city, parks.size())
		parks_total += parks.size()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var spec := DaySpec.for_day(day)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walked := walks.route_for(spec.tutorial_walk())
			var tree := RouteTree.for_day(map, day, walked)
			var calm_today: Dictionary[Vector2i, ClosurePlanner.CalmArea] = {}
			for area in ClosurePlanner.calm_areas(map):
				calm_today[area.block] = area
			var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region)
			map.close_streets(closures)
			map.clear_day_holds()
			for closure in closures:
				map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
			var boundary := {}
			for segment in region.wall_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.WALL)
				boundary[segment.key()] = true
			for segment in region.door_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
				boundary[segment.key()] = true
			for rect in region.walled_alleys():
				boundary[rect.position] = true
			for rect in region.door_alleys():
				boundary[rect.position] = true
			if spec.keeps_the_home_streets_clear():
				for segment in map.street_network().around_blocks(
						Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
					map.hold_segment(segment.key(), HeldStreets.Why.HOME)
			rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary,
					map.held_streets(), walked, region.door_plans())
			var closed: Dictionary = map.closed_tile_set().duplicate()
			var bodies: Array[Dictionary] = []
			for plan in seals:
				if plan.blocking_radius() <= 0.0:
					continue
				seals_total += 1
				var reach := plan.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
				var centre := plan.body_at()
				var around := int(ceil(reach / Tuning.TILE_SIZE))
				var at := map.world_to_tile(centre)
				var covered := {}
				for y in range(at.y - around, at.y + around + 1):
					for x in range(at.x - around, at.x + around + 1):
						var tile := Vector2i(x, y)
						if map.tile_to_world(tile).distance_to(centre) <= reach:
							covered[tile] = true
				bodies.append(covered)
			var standing: Dictionary = closed.duplicate()
			for covered in bodies:
				standing.merge(covered)
			city_days += 1
			var plain_field := map.walk_field(home, standing)
			var plain_reached := 0
			for block in calm_today:
				if _nearest(map, plain_field, _calm_tiles(map, calm_today[block].rect)) >= 0:
					plain_reached += 1
			_add(reach_plain, day, plain_reached)
			var hedged_today: Array[Park] = []
			for park in parks:
				if calm_today.has(park.block):
					hedged_today.append(park)
			park_days += hedged_today.size()
			for variant in VARIANTS:
				var hedges := {}
				for park in hedged_today:
					hedges.merge(park.hedge[variant])
				var built: Dictionary = closed.duplicate()
				built.merge(hedges)
				# The stretches: from each route's end cell to the nearest way in of its park.
				var moved := {}
				for branch in tree.branches():
					for park in hedged_today:
						if park.block != branch.area:
							continue
						var park_has_a_moved_seal := false
						for route: Array in branch.routes:
							if route.is_empty():
								continue
							var end_cell: Vector2i = route[0]
							var from: Array[Vector2i] = []
							for tile in map.rect_tiles(map.route_cells().rect_of(end_cell)):
								if map.is_walkable(tile):
									from.append(tile)
							var gates := _keys(park.gaps[variant])
							var out_field := map.walk_field_from(from, built)
							var far := _nearest(map, out_field, gates)
							if far < 0:
								_count(no_stretch, variant)
								continue
							_add(stretch, variant, far - 1)
							var back_field := map.walk_field_from(gates, built)
							for i in bodies.size():
								if moved.has(i):
									continue
								for tile: Vector2i in bodies[i]:
									if tile.x < 0 or tile.y < 0 or tile.x >= width \
											or tile.y >= map.size_in_tiles().y:
										continue
									var a := out_field[tile.y * width + tile.x]
									var b := back_field[tile.y * width + tile.x]
									if a >= 0 and b >= 0 and a + b == far:
										moved[i] = true
										park_has_a_moved_seal = true
										break
						if park_has_a_moved_seal:
							_count(park_days_with_a_moved_seal, variant)
				_count(seals_moved, variant, moved.size())
				var blocked_today: Dictionary = standing.duplicate()
				blocked_today.merge(hedges)
				var blocked_clear: Dictionary = built.duplicate()
				for i in bodies.size():
					if not moved.has(i):
						blocked_clear.merge(bodies[i])
				var field_today := map.walk_field(home, blocked_today)
				var field_clear := map.walk_field(home, blocked_clear)
				var reached_today := 0
				var reached_clear := 0
				for block in calm_today:
					var rect := calm_today[block].rect
					var was := _nearest(map, plain_field, _calm_tiles(map, rect)) >= 0
					var now := _nearest(map, field_today, _calm_tiles(map, rect, hedges)) >= 0
					var kept := _nearest(map, field_clear, _calm_tiles(map, rect, hedges)) >= 0
					if now:
						reached_today += 1
					if kept:
						reached_clear += 1
					if hedges.has(rect.position):
						if was and not now:
							_count(lost_today, variant)
						if was and not kept:
							_count(lost_clear, variant)
							if day > 2:
								print("LOST seed %d day %d park %s %s: not reached with its stretch clear"
										% [seed_value, day, block, variant])
				_add(reach_today, "%s:%d" % [variant, day], reached_today)
				_add(reach_clear, "%s:%d" % [variant, day], reached_clear)
				if reached_today < 2:
					_count(under_two, "%s, today's seals" % variant)
				if reached_clear < 2:
					_count(under_two, "%s, stretches clear" % variant)
	print("PARKS over %d cities, cities by how many parks carry a hedge: %s (%d parks)"
			% [_seeds().size(), per_city, parks_total])
	for variant in VARIANTS:
		print("STRETCH %-12s tiles from a route's end cell to the nearest way in: %s | routes with no way to one under the day's closures: %d"
				% [variant, _stats(_list(stretch, variant)), int(no_stretch.get(variant, 0))])
	print("SEALS planned with a body, over %d city-days: %d" % [city_days, seals_total])
	for variant in VARIANTS:
		print("SEALS %-12s standing on a stretch: %d | park-days with one: %d of %d"
				% [variant, int(seals_moved.get(variant, 0)),
				int(park_days_with_a_moved_seal.get(variant, 0)), park_days])
	for variant in VARIANTS:
		print("LOST %-12s park-days reached without the hedge and not with it: today's seals %d, stretches clear %d, of %d"
				% [variant, int(lost_today.get(variant, 0)), int(lost_clear.get(variant, 0)),
				park_days])
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var line := "REACH day %2d | no hedge %s" % [day, _mean(_list(reach_plain, day))]
		for variant: String in ["two_rolled", "two_opposite", "two_adjacent"]:
			line += " | %s: today's seals %s, stretches clear %s" % [variant,
					_mean(_list(reach_today, "%s:%d" % [variant, day])),
					_mean(_list(reach_clear, "%s:%d" % [variant, day]))]
		print(line)
	print("REACH city-days with fewer than two calm areas reached: %s" % under_two)
	t.check(parks_total > 0, "there were parks to hedge (%d)" % parks_total)
