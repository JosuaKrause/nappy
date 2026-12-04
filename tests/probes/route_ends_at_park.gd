extends RefCounted
## Measurement probe for "a route ends where it touches its park" (inbox #1950 in lilac-koala, part B): over the city
## suites' seeds and all fourteen days, what the day's route tree holds of its own parks and of
## every other open park, the seals beside open parks and the escape's chains. Run on main and on the
## branch and compare; the figures are read independently of `RouteTree`'s own bookkeeping, from the
## routes' cells and the map's tiles, so one probe measures both trees. Part C (R2, no route crosses
## or runs beside another open park) adds the routes standing on another open park's streets and the
## probes the growth grew again without R2 (`_r2_fallbacks`, read by name: 0 on a tree that has none).
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/route_ends_at_park.gd   (prints ROUTES, STREETS, SEALS and ESCAPE lines)

## The city suites' seeds: `tests/test_route_tree.gd`'s family, `tests/routes_closures_rig.gd`'s and
## `tests/test_seals.gd`'s, and two seeds on which a seal once stood on a tile of an end cell.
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
	return found

## One open calm area's own facts: its edge, the streets that hold a cell of the edge and the
## junctions at their ends (and any junction whose box holds a cell of it).
class Own extends RefCounted:
	var area: ClosurePlanner.CalmArea
	var edge: CalmEdge
	var streets := {}
	var junctions := {}

static func _own_of(map: CityMap, area: ClosurePlanner.CalmArea) -> Own:
	var own := Own.new()
	own.area = area
	own.edge = CalmEdge.of(map, area.rect)
	for y in range(area.rect.position.y - 3, area.rect.end.y + 3):
		for x in range(area.rect.position.x - 3, area.rect.end.x + 3):
			var tile := Vector2i(x, y)
			if area.rect.has_point(tile) or not own.edge.touches(tile):
				continue
			var junction := CityMap.junction_at(tile)
			if junction != Vector2i(-1, -1):
				own.junctions[junction] = true
			var segment := map.street_network().segment_containing(tile)
			if segment and map.has_street(segment.key()):
				own.streets[segment.key()] = true
				own.junctions[segment.a] = true
				own.junctions[segment.b] = true
	return own

static func _origin_of(cell: Vector2i) -> Vector2i:
	return cell * ReachabilityGrid.CELL

static func _median(values: Array[int]) -> int:
	if values.is_empty():
		return 0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]

func run(t: TestRunner) -> void:
	var lengths := {}
	var longest := {}
	var routes_total := 0
	var edge_cells := {}
	var ground_cells := 0
	var street_cells_not_the_end := 0
	var boxes := {}
	var own_streets_on_the_tree := 0
	var other_streets_on_the_tree := 0
	var park_street_pairs := 0
	var routes_crossing_another_park := 0
	var cells_in_another_park := 0
	var routes_beside_another_park := 0
	var cells_beside_another_park := 0
	var fallbacks := 0
	var areas_without_branch := 0
	var areas_asked := 0
	var second_possible := 0
	var second_offered := 0
	var seals_beside_open_parks := {}
	var seals_covering_the_walk := {}
	var escapes := 0
	var chain_streets_along_a_stop := 0
	var chain_streets := 0
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value)
		var tutorial := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var spec := DaySpec.for_day(day)
			var walked: TutorialRoute = tutorial if spec.walks_the_tutorial() else null
			var tree := RouteTree.for_day(map, day, walked)
			var home := ClosurePlanner.home_street(map)
			var fell_back: Variant = tree.get("_r2_fallbacks")
			fallbacks += 0 if fell_back == null else int(fell_back)
			if fell_back != null and int(fell_back) > 0:
				print("R2 FALLBACK seed %d day %d: %d probes grown again without R2, branches %s"
						% [seed_value, day, int(fell_back), tree.get("_r2_fallback_areas")])
			var open: Array[Own] = []
			for area in ClosurePlanner.calm_areas(map):
				if not area.block in map.shut_calm():
					open.append(_own_of(map, area))
			var by_block := {}
			for own in open:
				by_block[own.area.block] = own
			var grid := tree.reachability_grid()
			var park_street_keys := {}
			for own in open:
				park_street_keys.merge(own.streets)
			for branch in tree.branches():
				var own: Own = by_block.get(branch.area)
				if own == null:
					continue
				for route in branch.routes:
					routes_total += 1
					var cells: Array = route
					lengths[day] = (lengths.get(day, []) as Array)
					(lengths[day] as Array).append(cells.size())
					var touching := 0
					var in_another := 0
					var beside_another := 0
					var visited := {}
					for i in cells.size():
						var cell: Vector2i = cells[i]
						var tile := _origin_of(cell)
						if own.edge.touches(tile):
							touching += 1
						# A courtyard's end cell straddles its edge: part of the archway cell is
						# the court's own ground, so the first cell is not counted.
						if i > 0 and own.area.rect.has_point(tile) \
								and Tile.is_calm(map.tile_at(tile)):
							ground_cells += 1
						var segment := map.street_network().segment_containing(tile)
						if segment and own.streets.has(segment.key()) and i > 0:
							street_cells_not_the_end += 1
						var junction := CityMap.junction_at(tile)
						if junction != Vector2i(-1, -1) and own.junctions.has(junction):
							visited[junction] = true
						for other in open:
							if other != own and other.area.rect.has_point(tile) \
									and Tile.is_calm(map.tile_at(tile)):
								in_another += 1
							elif other != own and segment and other.streets.has(segment.key()) \
									and not own.streets.has(segment.key()) \
									and not Tile.is_calm(map.tile_at(tile)) \
									and CityMap.junction_at(tile) == Vector2i(-1, -1):
								beside_another += 1
					edge_cells[touching] = int(edge_cells.get(touching, 0)) + 1
					boxes[visited.size()] = int(boxes.get(visited.size(), 0)) + 1
					if in_another > 0:
						routes_crossing_another_park += 1
						cells_in_another_park += in_another
					if beside_another > 0:
						routes_beside_another_park += 1
						cells_beside_another_park += beside_another
			for day_lengths: Array in [lengths.get(day, [])]:
				for length: int in day_lengths:
					longest[day] = maxi(int(longest.get(day, 0)), length)
			# The streets of open parks that are on the tree, whose branch it is.
			for own in open:
				var branch_here: RouteTree.Branch = null
				for branch in tree.branches():
					if branch.area == own.area.block:
						branch_here = branch
				for key: Vector3i in own.streets:
					if not tree.is_on_the_tree(key):
						continue
					park_street_pairs += 1
					# Whose route runs through the street (a route's first cell is its end and
					# does not put its street on the walk, so only the others count).
					var own_route := false
					var other_route := false
					for branch in tree.branches():
						for route in branch.routes:
							for i in range(1, route.size()):
								var cell: Vector2i = route[i]
								var segment := map.street_network().segment_containing(
										_origin_of(cell))
								if segment and segment.key() == key:
									if branch == branch_here:
										own_route = true
									else:
										other_route = true
					if own_route:
						own_streets_on_the_tree += 1
					if other_route:
						other_streets_on_the_tree += 1
			# Areas with no branch, and a second route where the lattice allows one.
			var blocked := map.blocked_segments()
			for area in ClosurePlanner.calm_areas(map):
				if area.block in map.shut_calm():
					continue
				if map.street_network().route_count(home, area.access, blocked, 1) < 1:
					continue
				areas_asked += 1
				var found: RouteTree.Branch = null
				for branch in tree.branches():
					if branch.area == area.block:
						found = branch
				if found == null:
					areas_without_branch += 1
				elif map.street_network().route_count(home, area.access, blocked, 2) >= 2:
					second_possible += 1
					if found.routes.size() >= 2:
						second_offered += 1
			# The seals: how many stand on a street of an open park, how many have a body that,
			# with hers beside it, covers a cell the tree carries.
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("route_ends_at_park:%d:%d" % [seed_value, day])
			var plans := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, {}, null, walked)
			var beside := 0
			var covering := 0
			for plan in plans:
				var tile := map.world_to_tile(plan.placed_at())
				var segment := map.street_network().segment_containing(tile)
				if segment and park_street_keys.has(segment.key()):
					beside += 1
				var reach := plan.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
				var around := int(ceil(reach / Tuning.TILE_SIZE))
				var covers := false
				var at := map.world_to_tile(plan.body_at())
				for y in range(at.y - around, at.y + around + 1):
					for x in range(at.x - around, at.x + around + 1):
						var near := Vector2i(x, y)
						if tree.carries_a_route(near) \
								and map.tile_to_world(near).distance_to(plan.body_at()) <= reach:
							covers = true
				if covers:
					covering += 1
			seals_beside_open_parks[day] = int(seals_beside_open_parks.get(day, 0)) + beside
			seals_covering_the_walk[day] = int(seals_covering_the_walk.get(day, 0)) + covering
		# The escape: the streets either chain runs through that lie along a stop of the chains.
		var plan := FinalePlanner.route(map)
		escapes += 1
		var stop_tiles := {}
		for chain in plan.chains:
			for stop in chain.stops:
				for tile in stop.tiles:
					stop_tiles[tile] = true
		for segment in plan.open_streets:
			chain_streets += 1
			var along := false
			for tile in map.rect_tiles(segment.tile_rect()):
				for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
					if stop_tiles.has(tile + step):
						along = true
			if along:
				chain_streets_along_a_stop += 1
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		print("ROUTES day %2d | cells per route median %3d, longest %3d | seals on open parks' streets %3d, covering a cell of the walk %3d"
				% [day, _median(_ints(lengths.get(day, []))), int(longest.get(day, 0)),
				int(seals_beside_open_parks.get(day, 0)), int(seals_covering_the_walk.get(day, 0))])
	print("ROUTES %d routes | own edge cells per route %s | own ground cells %d | own street cells beyond the first %d | own junction boxes per route %s"
			% [routes_total, edge_cells, ground_cells, street_cells_not_the_end, boxes])
	print("STREETS beside an open park on the tree: %d (a route of the park's own runs through %d, a route of another area's through %d) | routes crossing another open park's ground %d (%d cells)"
			% [park_street_pairs, own_streets_on_the_tree, other_streets_on_the_tree,
			routes_crossing_another_park, cells_in_another_park])
	print("R2 routes standing on another open park's streets %d (%d cells) | routes crossing another open park's ground %d | probes grown again without R2 %d"
			% [routes_beside_another_park, cells_beside_another_park, routes_crossing_another_park,
			fallbacks])
	print("OFFER %d reachable areas, %d with no branch | second route offered %d of %d the lattice allows"
			% [areas_asked, areas_without_branch, second_offered, second_possible])
	print("ESCAPE %d cities | chain streets %d, lying along a stop of a chain %d"
			% [escapes, chain_streets, chain_streets_along_a_stop])
	t.check(routes_total > 0, "there were routes to ask (%d)" % routes_total)

static func _ints(values: Array) -> Array[int]:
	var found: Array[int] = []
	for value: int in values:
		found.append(value)
	return found
