extends RefCounted
## Measurement probe for the design of hedged parks (the queue entry feathery-hawk, some parks have
## hedges and only a few ways in). Nothing in the game has a hedge, so the probe lays one itself: the
## outer ring of tiles of a park's own ground, with gaps (the ways in), handed to the map's own
## sweeps as blocked ground. It prints, over generated cities of today's lattice (blocks of 8):
##
## - `KINDS`: the calm areas a city has by kind, and how many one-block parks could carry a hedge
##   (a park of one block that is neither of the tutorial's two parks nor day 12's swing park);
## - `WALK`: how many tiles longer the shortest walk from her doorstep onto the park's calm ground
##   gets with the hedge standing, for each variant of the ways in, crossing streets anywhere;
## - `END`: from the end cell of each of the day's routes to such a park (the first sidewalk cell
##   beside a corner's junction box, where a route ends today), how many tiles to the nearest way in;
## - `REACH`: with the day's closures and seals planned as the dawn plans them, the calm areas her
##   doorstep reaches, without and with the hedges, and the days with fewer than two;
## - `GATES`: of the ways in of the hedged parks, how many the day's closures and seals leave usable,
##   and how many seal bodies reach a way in;
## - `OTHER`: what the hedges do to the walk to every calm area that carries none (a park she can no
##   longer cut across).
##
## Not a suite: it prints rather than asserts. Run by name, copied to `tests/probes/`:
##
##     tools/test.sh probes/zz_hedged_parks.gd

## The city suites' seeds (`tests/probes/route_ends_at_park.gd`'s 26) and 14 more of the sample no
## suite uses (`tests/probes/seal_end_cells.gd`'s).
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
## The variants of the ways in: which sides of the park carry one in the middle, by name. The two
## "corner" variants open the hedge at corners instead (the two tiles of each side nearest it).
const VARIANTS: Array[String] = ["four", "three", "two_opposite", "two_adjacent", "one",
		"corners_diagonal", "corners_four"]
## How wide a way in is, in tiles.
const GAP := 2

## One park that could carry a hedge, and the tiles of its ring and of its ways in by variant.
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

## The sides that carry a way in for `variant`, rolled from the park's block so that a city's parks
## differ and a run of the probe is the same every time.
static func _gated_sides(variant: String, block: Vector2i) -> Array[Vector2i]:
	var roll := absi(hash("hedge:%d:%d" % [block.x, block.y]))
	var sides: Array[Vector2i] = []
	match variant:
		"four":
			sides.assign(SIDES)
		"three":
			for i in 4:
				if i != roll % 4:
					sides.append(SIDES[i])
		"two_opposite":
			sides.append(SIDES[roll % 2])
			sides.append(SIDES[roll % 2 + 2])
		"two_adjacent":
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
		if variant.begins_with("corners"):
			var corners: Array[Vector2i] = [park.rect.position,
					Vector2i(park.rect.end.x - 1, park.rect.position.y),
					park.rect.end - Vector2i.ONE,
					Vector2i(park.rect.position.x, park.rect.end.y - 1)]
			var roll := absi(hash("hedge:%d:%d" % [park.block.x, park.block.y]))
			for i in 4:
				if variant == "corners_diagonal" and i % 2 != roll % 2:
					continue
				for tile: Vector2i in ring:
					var away: Vector2i = (tile - corners[i]).abs()
					if away.x + away.y < GAP:
						open[tile] = true
		else:
			for out in _gated_sides(variant, park.block):
				var side := _side_tiles(park.rect, out)
				var first := (side.size() - GAP) / 2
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
			float(sum) / sorted.size(), sorted[sorted.size() / 2],
			sorted[int(sorted.size() * 0.9)], sorted[sorted.size() - 1]]

## The nearest of `tiles` on `field`, or -1 where the sweep reached none.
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

static func _count(to: Dictionary, key: Variant) -> void:
	to[key] = int(to.get(key, 0)) + 1

func run(t: TestRunner) -> void:
	var kinds := {}
	var eligible_per_city := {}
	var parks_total := 0
	var walk_extra := {}
	var walk_share := {}
	var other_extra := {}
	var end_extra := {}
	var route_tiles: Array[int] = []
	var reach_plain := {}
	var reach_hedged := {}
	var days_under_two_plain := 0
	var days_under_two := {}
	var park_days := {}
	var park_days_lost := {}
	var gates_usable := {}
	var seal_bodies_on_a_gate := {}
	var seals_total := 0
	var city_days := 0
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var width := map.size_in_tiles().x
		var walks := TutorialWalks.on(map)
		var home := map.world_to_tile(map.doorstep_world_position())
		var tutorial := {}
		var both: Array[DaySpec.TutorialWalk] = [DaySpec.TutorialWalk.FIRST,
				DaySpec.TutorialWalk.SECOND]
		for walk in both:
			var route := walks.route_for(walk)
			if route:
				tutorial[route.park_block()] = true
		# Day 1's city: what each calm area is, and which parks could carry a hedge.
		var first := CityState.new()
		first.begin_day(map.plans_by_block(), 1)
		map.repaint(first)
		var parks: Array[Park] = []
		var plain: Array[ClosurePlanner.CalmArea] = []
		for area in ClosurePlanner.calm_areas(map):
			var plan: BlockPlan = map.plans_by_block()[area.block]
			var one_block := map.lot_rect(area.block) == map.lattice().block_rect(area.block)
			var purpose: String = GameEnums.BlockPurpose.keys()[plan.starting_purpose()]
			var kind := "%s%s" % [purpose, "" if one_block else " zone"]
			var could := false
			if plan.starting_purpose() == GameEnums.BlockPurpose.PARK and one_block:
				if tutorial.has(area.block) and plan.is_swing_park():
					kind = "PARK tutorial and swing"
				elif tutorial.has(area.block):
					kind = "PARK tutorial"
				elif plan.is_swing_park():
					kind = "PARK swing"
				else:
					kind = "PARK could be hedged"
					could = true
			_count(kinds, kind)
			if could:
				var park := Park.new()
				park.block = area.block
				park.rect = area.rect
				_lay(park)
				parks.append(park)
			else:
				plain.append(area)
		_count(eligible_per_city, parks.size())
		parks_total += parks.size()
		# WALK and OTHER: the shortest walk from her doorstep, with nothing of a day standing.
		var open_field := map.walk_field(home)
		for variant in VARIANTS:
			var blocked := {}
			for park in parks:
				blocked.merge(park.hedge[variant])
			var field := map.walk_field(home, blocked)
			for park in parks:
				var before := _nearest(map, open_field, _calm_tiles(map, park.rect))
				var after := _nearest(map, field, _calm_tiles(map, park.rect, blocked))
				if before < 0 or after < 0:
					print("WALK seed %d park %s %s: not reached (before %d, after %d)"
							% [seed_value, park.block, variant, before, after])
					continue
				_add(walk_extra, variant, after - before)
				_add(walk_share, variant, int(round(100.0 * (after - before) / maxi(before, 1))))
			for area in plain:
				var tiles := _calm_tiles(map, area.rect)
				var before := _nearest(map, open_field, tiles)
				var after := _nearest(map, field, tiles)
				if before >= 0 and after >= 0:
					_add(other_extra, variant, after - before)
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
			# END: from each route's end cell to the nearest way in.
			for branch in tree.branches():
				for park in parks:
					if park.block != branch.area:
						continue
					for route: Array in branch.routes:
						if route.is_empty():
							continue
						var end_cell: Vector2i = route[0]
						var from: Array[Vector2i] = []
						for tile in map.rect_tiles(map.route_cells().rect_of(end_cell)):
							if map.is_walkable(tile):
								from.append(tile)
						route_tiles.append(route.size() * 2)
						for variant in VARIANTS:
							var sweep := map.walk_field_from(from, park.hedge[variant])
							var to := _nearest(map, sweep, _keys(park.gaps[variant]))
							_add(end_extra, variant, to - 1)
			# The day's closures and seals, as the dawn plans them.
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
			var standing := {}
			standing.merge(map.closed_tile_set())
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
							standing[tile] = true
							covered[tile] = true
				bodies.append(covered)
			city_days += 1
			var plain_field := map.walk_field(home, standing)
			var plain_reached := 0
			for block in calm_today:
				if _nearest(map, plain_field, _calm_tiles(map, calm_today[block].rect)) >= 0:
					plain_reached += 1
			_add(reach_plain, day, plain_reached)
			if plain_reached < 2:
				days_under_two_plain += 1
			for variant in VARIANTS:
				var blocked := standing.duplicate()
				var hedged_today: Dictionary[Vector2i, Park] = {}
				for park in parks:
					if calm_today.has(park.block):
						blocked.merge(park.hedge[variant])
						hedged_today[park.block] = park
				var field := map.walk_field(home, blocked)
				var reached := 0
				for block in calm_today:
					var rect := calm_today[block].rect
					var here := _nearest(map, field, _calm_tiles(map, rect, blocked)) >= 0
					if here:
						reached += 1
					if hedged_today.has(block):
						_count(park_days, variant)
						var was := _nearest(map, plain_field, _calm_tiles(map, rect)) >= 0
						if was and not here:
							_count(park_days_lost, variant)
				_add(reach_hedged, "%s:%d" % [variant, day], reached)
				if reached < 2:
					_count(days_under_two, variant)
				# The ways in the day leaves usable: one whose every tile is closed ground or under
				# a seal's body, or which her doorstep no longer reaches, is not.
				for block in hedged_today:
					var park := hedged_today[block]
					var ways := _ways_in(park, variant)
					var usable := 0
					for way: Array in ways:
						var open_way := false
						for tile: Vector2i in way:
							if field[tile.y * width + tile.x] >= 0:
								open_way = true
						if open_way:
							usable += 1
					_count(gates_usable, "%s: %d of %d" % [variant, usable, ways.size()])
					for covered in bodies:
						var on_a_gate := false
						for tile: Vector2i in park.gaps[variant]:
							if covered.has(tile):
								on_a_gate = true
						if on_a_gate:
							_count(seal_bodies_on_a_gate, variant)
	print("KINDS over %d cities: %s" % [_seeds().size(), kinds])
	print("KINDS parks that could be hedged, cities by how many they have: %s (%d parks)"
			% [eligible_per_city, parks_total])
	print("END routes to such parks, their length in tiles: %s" % _stats(route_tiles))
	for variant in VARIANTS:
		print("WALK %-16s extra tiles from her doorstep onto the park: %s | as a share of the walk, percent: %s"
				% [variant, _stats(_list(walk_extra, variant)), _stats(_list(walk_share, variant))])
	for variant in VARIANTS:
		print("OTHER %-16s extra tiles to a calm area with no hedge: %s"
				% [variant, _stats(_list(other_extra, variant))])
	for variant in VARIANTS:
		print("END %-16s tiles from a route's end cell to the nearest way in: %s"
				% [variant, _stats(_list(end_extra, variant))])
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var line := "REACH day %2d | no hedge %s" % [day, _mean(_list(reach_plain, day))]
		for variant in VARIANTS:
			line += " | %s %s" % [variant, _mean(_list(reach_hedged, "%s:%d" % [variant, day]))]
		print(line)
	print("REACH city-days %d | with fewer than two calm areas reached, no hedge: %d | with hedges: %s"
			% [city_days, days_under_two_plain, days_under_two])
	print("REACH days a hedged park stands calm: %s | of them reached without its hedge and not with it: %s"
			% [park_days, park_days_lost])
	var gate_keys: Array[String] = []
	for key: String in gates_usable:
		gate_keys.append(key)
	gate_keys.sort()
	for key in gate_keys:
		print("GATES %s usable: %d park-days" % [key, int(gates_usable[key])])
	print("GATES seal bodies planned %d | reaching a tile of a way in, by variant: %s"
			% [seals_total, seal_bodies_on_a_gate])
	t.check(parks_total > 0, "there were parks to hedge (%d)" % parks_total)

## The ways in of `park` under `variant`, each as its tiles: the gap tiles that hang together.
static func _ways_in(park: Park, variant: String) -> Array[Array]:
	var left: Dictionary = park.gaps[variant].duplicate()
	var ways: Array[Array] = []
	while not left.is_empty():
		var start: Vector2i = left.keys()[0]
		var way: Array[Vector2i] = []
		var queue: Array[Vector2i] = [start]
		left.erase(start)
		while not queue.is_empty():
			var tile: Vector2i = queue.pop_back()
			way.append(tile)
			for step in SIDES:
				if left.has(tile + step):
					left.erase(tile + step)
					queue.append(tile + step)
		ways.append(way)
	return ways

static func _mean(values: Array[int]) -> String:
	if values.is_empty():
		return "-"
	var sum := 0
	for value in values:
		sum += value
	return "%.2f" % (float(sum) / values.size())
