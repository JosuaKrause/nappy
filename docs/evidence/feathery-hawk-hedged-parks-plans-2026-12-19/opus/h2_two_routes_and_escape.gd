extends RefCounted
## Probe h2 (feathery-hawk, the Opus planner): whether the two routes the day's tree grows to a hedged park end at
## its two different ways in; how many route cells lie on an open park the route is not going to (rosy-swan's count);
## and what the hedge does to the escape's two chains. Prints, asserts nothing. The block is 8, or H_BLOCK; the cities 24, or H_SEEDS.
##     H_BLOCK=10 tools/test.sh probes/h2_two_routes_and_escape.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
static var SEEDS: int = H1.SEEDS
const KINDS: Array[String] = ["open", "cor2opp", "cor2adj"]

static func _eligible(map: CityMap) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var taught := map.tutorial_ground().park_blocks()
	for area in ClosurePlanner.calm_areas(map):
		var purpose := map.starting_purpose(area.block)
		if purpose != GameEnums.BlockPurpose.COURTYARD and purpose != GameEnums.BlockPurpose.QUIET_SQUARE \
				and not area.block in taught and area.block != CityGenerator.swing_park(map) \
				and map.layout_of(area.block).open_ground().size == Vector2i.ONE * map.lattice().block():
			found.append(area.block)
	return found

func run(t: TestRunner) -> void:
	var parks: Array[int] = []
	var made := 0
	var out := {}
	for kind in KINDS:
		out[kind] = {"park days": 0, "one route": 0, "two routes": 0, "two ways in": 0, "fallbacks": 0,
				"cells on another open park": 0, "escapes": 0, "chains": 0, "incomplete": 0, "stops": 0,
				"hedged stops": 0, "hedged stops left by the way she came": 0, "nodes": [] as Array[int]}
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map := CityGenerator.generate(seed_value, H1.lattice())
		if map == null:
			print("H2 seed %d makes no city" % seed_value)
			continue
		made += 1
		var walks := TutorialWalks.on(map)
		var eligible := _eligible(map)
		parks.append(eligible.size())
		var base_posts: Array[Vector2i] = []
		for tile: Vector2i in map.post_tiles():
			base_posts.append(tile)
		for kind in KINDS:
			var o: Dictionary = out[kind]
			map._blocked.lay_posts(base_posts)
			var gates := {}
			var ways_of := {}
			var posts := base_posts.duplicate()
			if kind != "open":
				for block in eligible:
					var rect := ClosurePlanner.calm_area_rect(map, block)
					var ways := H1._ways_in(rect, kind, absi(hash("%d:%s" % [seed_value, block])))
					ways_of[block] = ways
					var open := {}
					for way in ways:
						for tile: Vector2i in way:
							open[tile] = true
					gates[block] = open
					posts.append_array(H1._hedge(rect, ways))
			for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
				map._blocked.lay_posts(posts)
				var state := CityState.new()
				state.begin_day(map.plans_by_block(), day)
				map.repaint(state)
				var tree := H1.HedgedTree.new()
				tree.gates = gates
				tree._tutorial = walks.route_for(DaySpec.for_day(day).tutorial_walk())
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
				RouteTree._grow_into(tree, map, ClosurePlanner.home_street(map), RouteTree._growable_areas(map),
						map.blocked_segments(), RouteTree._lattice_grid(map), rng)
				o["fallbacks"] += tree._r2_fallbacks
				var ground := {}
				for area in ClosurePlanner.calm_areas(map):
					for tile in map.rect_tiles(area.rect):
						if Tile.is_calm(map.tile_at(tile)):
							ground[map.route_cells().cell_of(tile)] = area.block
				for branch in tree.branches():
					for route in branch.routes:
						for cell: Vector2i in route:
							if ground.has(cell) and ground[cell] != branch.area:
								o["cells on another open park"] += 1
					if not eligible.has(branch.area):
						continue
					o["park days"] += 1
					if branch.routes.size() < 2:
						o["one route"] += 1
						continue
					o["two routes"] += 1
					var rect := ClosurePlanner.calm_area_rect(map, branch.area)
					var ends := {}
					for route in branch.routes:
						ends[_nearest_corner(map, rect, (route as Array)[0])] = true
					if ends.size() == 2:
						o["two ways in"] += 1
			# The escape's city: the run's last state of the blocks.
			map._blocked.lay_posts(posts)
			var last := CityState.new()
			last.begin_day(map.plans_by_block(), Tuning.RUN_LENGTH_DAYS)
			map.repaint(last)
			var plan := FinalePlanner.route(map)
			o["escapes"] += 1
			for chain in plan.chains:
				o["chains"] += 1
				o["stops"] += chain.stops.size()
				(o["nodes"] as Array[int]).append(chain.nodes.size())
				if not chain.complete:
					o["incomplete"] += 1
				for stop in chain.stops:
					for block in eligible:
						if ClosurePlanner.calm_area_rect(map, block).has_point(stop.tiles[0]):
							o["hedged stops"] += 1
							var seen := {}
							for cell: Vector2i in chain.cells:
								for way: Array in ways_of.get(block, []):
									for tile: Vector2i in way:
										if map.route_cells().cell_of(tile) == cell:
											seen[way[0]] = true
							if seen.size() < 2:
								o["hedged stops left by the way she came"] += 1
		map._blocked.lay_posts(base_posts)
	print("H2 block %d, cities made %d of %d; parks that could be hedged, per city: %s  %s"
			% [H1.lattice().block(), made, SEEDS, H1._stats(parks), parks])
	for kind in KINDS:
		var o: Dictionary = out[kind]
		print("H2 == %s" % kind)
		for key: String in o:
			print("H2   %s: %s" % [key, H1._stats(o[key]) if key == "nodes" else str(o[key])])
	t.check(true, "printed")

static func _nearest_corner(map: CityMap, rect: Rect2i, cell: Vector2i) -> int:
	var at := map.route_cells().rect_of(cell).get_center()
	var best := 0
	var corners := H1._corners(rect)
	for i in corners.size():
		if (corners[i] - at).length_squared() < (corners[best] - at).length_squared():
			best = i
	return best
