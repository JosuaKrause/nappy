extends RefCounted
## Probe h1 (feathery-hawk, the Opus planner): what a blocking hedge round some parks does to the day's
## routes and to her walk, for four places of the ways in. A hedge is laid as the tiles of the lot's edge
## row on the map's posts record (`Mover.POSTS`), open at the ways in. Prints, asserts nothing.
##     tools/test.sh probes/h1_ways_in.gd
## H_BLOCK is the block's side (8), H_SEEDS the cities (24), H_KINDS the kinds by comma (all six, "open" first).

static var SEEDS := 24 if OS.get_environment("H_SEEDS") == "" else OS.get_environment("H_SEEDS").to_int()
static var KINDS: PackedStringArray = ("open,mid4,mid2opp,mid2adj,cor2opp,cor2adj" if OS.get_environment("H_KINDS") == ""
		else OS.get_environment("H_KINDS")).split(",")
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## The route tree with the starts at the ways in, and for a way in at a side's middle the near sidewalk from
## either corner's box to it as ground the area's own probes may walk.
class HedgedTree extends RouteTree:
	var gates := {}        # block -> {open edge tile: true}
	var mid := false
	var approach := {}     # block -> {node: true}
	var owner_of := {}     # node -> block

	func _access_nodes(map: CityMap, area: ClosurePlanner.CalmArea) -> Array[int]:
		if not gates.has(area.block):
			return super(map, area)
		var found := {}
		for tile: Vector2i in gates[area.block]:
			for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var beside := tile + offset
				if area.rect.has_point(beside):
					continue
				var node := _grid.node_at(beside)
				if node >= 0:
					found[node] = true
		var result: Array[int] = []
		for node: int in found:
			result.append(node)
		return result

	func _bars_for(map: CityMap, area: ClosurePlanner.CalmArea) -> AreaBars:
		var known := _bars.has(area.block)
		var bars := super(map, area)
		if known or not mid or not gates.has(area.block):
			return bars
		var mine := {}
		for tile: Vector2i in gates[area.block]:
			for side: Vector2i in SIDES:
				var beside := tile + side
				if area.rect.has_point(beside):
					continue
				var along := Vector2i(absi(side.y), absi(side.x))
				for way: int in [-1, 1]:
					var at := beside
					while map.lattice().junction_at(at) == Vector2i(-1, -1) and map.is_walkable(at):
						mine[_grid.node_at(at)] = true
						at += along * way
		for node: int in mine:
			bars.streets.erase(node)
			owner_of[node] = area.block
		approach[area.block] = mine
		return bars

	func _spare(map: CityMap, bars: AreaBars) -> void:
		super(map, bars)
		for node: int in owner_of:
			_spared.erase(node)

	func _is_barred(bars: AreaBars, from: int, to: int, from_start: bool) -> bool:
		if owner_of.has(to):
			return not ((approach[owner_of[to]] as Dictionary).has(from) \
					and _bars.get(owner_of[to]) == bars)
		if owner_of.has(from) and bars.boxes.has(to):
			return false
		return super(bars, from, to, from_start)

class Tally extends RefCounted:
	var routes: Array[int] = []
	var first: Array[int] = []
	var no_branch := 0
	var areas := 0
	var second := 0
	var fallbacks := 0
	var hedged_no_branch := 0
	var hedged_areas := 0
	var fresh_reached: Array[int] = []
	var empty_walk: Array[int] = []
	var day_walk: Array[int] = []
	var day_cut := 0
	var corner_empty: Array[int] = []
	var spread_empty: Array[int] = []
	var corner_day: Array[int] = []
	var corner_cut := 0
	var careless: Array[int] = []
	var careless_cut := 0
	var gates_usable := {}
	var closures := 0
	var seals := 0
	## Days on which the nearest fresh calm area from her door is one of these parks, and all days.
	var nearest_here := 0
	var days := 0

static func lattice() -> StreetLattice:
	var block := OS.get_environment("H_BLOCK").to_int()
	return Lattices.game() if block == 0 else StreetLattice.new(block, 2, 2, 3)

static func _stats(values: Array[int]) -> String:
	if values.is_empty():
		return "none"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0
	for value: int in sorted:
		total += value
	return "n %d mean %.1f median %d p90 %d max %d" % [sorted.size(), float(total) / sorted.size(),
			sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.9)], sorted[sorted.size() - 1]]

static func _edge_tile(rect: Rect2i, side: Vector2i, i: int) -> Vector2i:
	if side == Vector2i.UP: return Vector2i(rect.position.x + i, rect.position.y)
	if side == Vector2i.DOWN: return Vector2i(rect.position.x + i, rect.end.y - 1)
	if side == Vector2i.LEFT: return Vector2i(rect.position.x, rect.position.y + i)
	return Vector2i(rect.end.x - 1, rect.position.y + i)

## Each way in as a list of its open edge tiles: two tiles at a side's middle, or the corner tile and the
## next one along each of its two sides.
static func _ways_in(rect: Rect2i, kind: String, roll: int) -> Array[Array]:
	var found: Array[Array] = []
	if kind.begins_with("mid"):
		var sides: Array[Vector2i] = SIDES.duplicate()
		if kind == "mid2opp":
			sides = [SIDES[roll % 2], SIDES[roll % 2 + 2]]
		elif kind == "mid2adj":
			sides = [SIDES[roll % 4], SIDES[(roll + 1) % 4]]
		for side in sides:
			var length := rect.size.x if side.y != 0 else rect.size.y
			found.append([_edge_tile(rect, side, length / 2 - 1), _edge_tile(rect, side, length / 2)])
		return found
	var last := rect.end - Vector2i.ONE
	var corners: Array[Vector2i] = [rect.position, Vector2i(last.x, rect.position.y), last,
			Vector2i(rect.position.x, last.y)]
	var picks: Array[int] = [roll % 2, roll % 2 + 2]
	if kind == "cor2adj":
		picks = [roll % 4, (roll + 1) % 4]
	for pick in picks:
		var at := corners[pick]
		var dx := 1 if at.x == rect.position.x else -1
		var dy := 1 if at.y == rect.position.y else -1
		found.append([at, at + Vector2i(dx, 0), at + Vector2i(0, dy)])
	return found

static func _hedge(rect: Rect2i, ways: Array[Array]) -> Array[Vector2i]:
	var open := {}
	for way in ways:
		for tile: Vector2i in way:
			open[tile] = true
	var found: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			var edge := x == rect.position.x or y == rect.position.y or x == rect.end.x - 1 or y == rect.end.y - 1
			if edge and not open.has(tile):
				found.append(tile)
	return found

static func _nearest(map: CityMap, field: PackedInt32Array, rect: Rect2i) -> int:
	var best := -1
	for tile in map.rect_tiles(rect):
		if Tile.is_calm(map.tile_at(tile)) and map.reaches(field, tile):
			var d := map.distance_at(field, tile)
			if best < 0 or d < best:
				best = d
	return best

## The four corner-box tiles that touch the lot's corners diagonally.
static func _corners(rect: Rect2i) -> Array[Vector2i]:
	return [rect.position - Vector2i.ONE, Vector2i(rect.end.x, rect.position.y - 1), rect.end,
			Vector2i(rect.position.x - 1, rect.end.y)] as Array[Vector2i]

func run(t: TestRunner) -> void:
	var tallies := {}
	for kind in KINDS:
		tallies[kind] = Tally.new()
	var census := {}
	var eligible_counts: Array[int] = []
	var posts_before := {}
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map := CityGenerator.generate(seed_value, lattice())
		if map == null:
			continue
		var walks := TutorialWalks.on(map)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var taught := map.tutorial_ground().park_blocks()
		var swing := CityGenerator.swing_park(map)
		var eligible: Array[Vector2i] = []
		for area in ClosurePlanner.calm_areas(map):
			var purpose := map.starting_purpose(area.block)
			var name: String = GameEnums.BlockPurpose.keys()[purpose]
			var shape := "%dx%d" % [map.lot_blocks(area.block).size.x, map.lot_blocks(area.block).size.y]
			var tag := "%s %s%s%s" % [name, shape, " tutorial" if area.block in taught else "",
					" swing" if area.block == swing else ""]
			census[tag] = int(census.get(tag, 0)) + 1
			if purpose != GameEnums.BlockPurpose.COURTYARD and purpose != GameEnums.BlockPurpose.QUIET_SQUARE \
					and not area.block in taught and area.block != swing \
					and map.layout_of(area.block).open_ground().size == Vector2i.ONE * map.lattice().block():
				eligible.append(area.block)
		eligible_counts.append(eligible.size())
		if eligible.is_empty():
			continue
		var base_posts: Array[Vector2i] = []
		for tile: Vector2i in map.post_tiles():
			base_posts.append(tile)
		var home := map.world_to_tile(map.doorstep_world_position())
		# She settles in the nearest calm area she has not used this act, on every kind alike.
		var settled := {}
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var start: int = Tuning.ACT_START_DAYS[Tuning.act_for_day(day) - 1]
			var used: Array[Vector2i] = []
			for past in range(day - 1, start - 1, -1):
				if settled.has(past):
					used.append(settled[past])
			for kind in KINDS:
				var tally: Tally = tallies[kind]
				map._blocked.lay_posts(base_posts)
				state = CityState.new()
				state.begin_day(map.plans_by_block(), day)
				map.set_spent_calm(used)
				map.repaint(state)
				var open_field := map.walk_field(home)
				var gates := {}
				var ways_of := {}
				var posts := base_posts.duplicate()
				if kind != "open":
					for block in eligible:
						var rect := ClosurePlanner.calm_area_rect(map, block)
						var ways := _ways_in(rect, kind, absi(hash("%d:%s" % [seed_value, block])))
						ways_of[block] = ways
						var open := {}
						for way in ways:
							for tile: Vector2i in way:
								open[tile] = true
						gates[block] = open
						posts.append_array(_hedge(rect, ways))
					map._blocked.lay_posts(posts)
				var spec := DaySpec.for_day(day)
				var walked := walks.route_for(spec.tutorial_walk())
				var tree := HedgedTree.new()
				tree.gates = gates
				tree.mid = kind.begins_with("mid")
				tree._tutorial = walked
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
				RouteTree._grow_into(tree, map, ClosurePlanner.home_street(map), RouteTree._growable_areas(map),
						map.blocked_segments(), RouteTree._lattice_grid(map), rng)
				tally.fallbacks += tree._r2_fallbacks
				for area in RouteTree._growable_areas(map):
					tally.areas += 1
					var hedged := eligible.has(area.block)
					if hedged: tally.hedged_areas += 1
					var branch: RouteTree.Branch = null
					for found in tree.branches():
						if found.area == area.block: branch = found
					if branch == null:
						tally.no_branch += 1
						if hedged: tally.hedged_no_branch += 1
						continue
					if branch.routes.size() > 1: tally.second += 1
					if hedged:
						for route in branch.routes:
							tally.routes.append(route.size())
						tally.first.append((branch.routes[0] as Array).size())
				var regions := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
				var closing := RandomNumberGenerator.new()
				closing.seed = hash("h1:%d:%d" % [seed_value, day])
				var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, closing, tree, regions)
				tally.closures += closures.size()
				map.close_streets(closures)
				var skip := {}
				for segment in regions.wall_segments(): skip[segment.key()] = true
				for segment in regions.door_segments(): skip[segment.key()] = true
				for rect in regions.walled_alleys(): skip[rect.position] = true
				for rect in regions.door_alleys(): skip[rect.position] = true
				for closure in closures: skip[closure.street_key()] = true
				var sealing := RandomNumberGenerator.new()
				sealing.seed = hash("h1 seals:%d:%d" % [seed_value, day])
				var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, sealing, skip, null, walked)
				tally.seals += seals.size()
				var blocked := EventScheduler.blocked_by(map, seals)
				for segment in regions.wall_segments():
					for tile in map.rect_tiles(segment.mouth_rect(true)): blocked[tile] = true
				var field := map.walk_field(home, blocked)
				var empty := map.walk_field(home)
				var fresh := 0
				var nearest := Vector2i(-1, -1)
				var nearest_at := -1
				for area in ClosurePlanner.calm_areas(map):
					if used.has(area.block): continue
					var d := _nearest(map, field, area.rect)
					if d < 0: continue
					fresh += 1
					if nearest_at < 0 or d < nearest_at:
						nearest_at = d
						nearest = area.block
				tally.fresh_reached.append(fresh)
				tally.days += 1
				if eligible.has(nearest): tally.nearest_here += 1
				if kind == "open" and nearest_at >= 0:
					settled[day] = nearest
				for block in eligible:
					if not map.calm_blocks_now().has(block) or used.has(block): continue
					var rect := ClosurePlanner.calm_area_rect(map, block)
					tally.empty_walk.append(_nearest(map, empty, rect))
					var d := _nearest(map, field, rect)
					if d < 0: tally.day_cut += 1
					else: tally.day_walk.append(d)
					var corner_steps: Array[int] = []
					var first_corner := -1
					var first_at := -1
					for corner in _corners(rect):
						var e := _nearest(map, map.walk_field(corner), rect)
						corner_steps.append(e)
						tally.corner_empty.append(e)
						var c := _nearest(map, map.walk_field(corner, blocked), rect)
						var there := map.distance_at(field, corner)
						if there >= 0 and (first_at < 0 or there < first_at):
							first_at = there
							first_corner = c if c >= 0 else 9999
						if c < 0 or c > 40: tally.corner_cut += 1
						else: tally.corner_day.append(c)
					# She walks to the corner nearest her door without looking, then goes round to a way in.
					if first_at >= 0 and d >= 0:
						if first_corner > 40: tally.careless_cut += 1
						else: tally.careless.append(first_at + first_corner - d)
					tally.spread_empty.append(corner_steps.max() - corner_steps.min())
					if kind != "open":
						# How many of the ways in lead home with the park itself shut to walking.
						var shut := blocked.duplicate()
						for tile in map.rect_tiles(rect): shut[tile] = true
						var round_it := map.walk_field(home, shut)
						var usable := 0
						for way: Array in ways_of[block]:
							var leads := false
							for tile: Vector2i in way:
								for side in SIDES:
									if not rect.has_point(tile + side) and map.reaches(round_it, tile + side): leads = true
							if leads: usable += 1
						tally.gates_usable[usable] = int(tally.gates_usable.get(usable, 0)) + 1
		map._blocked.lay_posts(base_posts)
	print("H1 block %d, %d seeds, days 1-%d" % [lattice().block(), SEEDS, Tuning.RUN_LENGTH_DAYS])
	var tags := census.keys()
	tags.sort()
	for tag: String in tags:
		print("H1 census %-40s %d" % [tag, census[tag]])
	print("H1 parks of one block that are neither a tutorial's nor the swing's, per city: %s  %s" % [_stats(eligible_counts), eligible_counts])
	for kind in KINDS:
		var y: Tally = tallies[kind]
		print("H1 == %s" % kind)
		print("H1   tree: areas %d, with no branch %d (of %d hedged: %d), second route %d, probes grown again through another park %d"
				% [y.areas, y.no_branch, y.hedged_areas, y.hedged_no_branch, y.second, y.fallbacks])
		print("H1   cells of a route to such a park: %s" % _stats(y.routes))
		print("H1   fresh calm areas reached under the day's closures, wall and seals: %s; days with fewer than 2: %d"
				% [_stats(y.fresh_reached), y.fresh_reached.filter(func(n: int) -> bool: return n < 2).size()])
		print("H1   days such a park is the nearest fresh calm area from her door: %d of %d" % [y.nearest_here, y.days])
		print("H1   closures %d, seal bodies %d" % [y.closures, y.seals])
		print("H1   door to such a park, tiles, empty streets: %s" % _stats(y.empty_walk))
		print("H1   door to such a park, tiles, the day's streets: %s; never reached %d" % [_stats(y.day_walk), y.day_cut])
		print("H1   from a corner of the block into it, tiles, empty streets: %s" % _stats(y.corner_empty))
		print("H1   worst corner less best corner: %s" % _stats(y.spread_empty))
		print("H1   from a corner into it, the day's streets: %s; over 40 or never %d" % [_stats(y.corner_day), y.corner_cut])
		print("H1   steps lost by walking to the nearest corner first: %s; none lost %d; over 40 or never %d"
				% [_stats(y.careless), y.careless.filter(func(n: int) -> bool: return n <= 0).size(), y.careless_cut])
		print("H1   ways in that lead home by themselves: %s" % y.gates_usable)
	t.check(true, "printed")
