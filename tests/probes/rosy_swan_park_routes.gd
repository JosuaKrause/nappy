extends RefCounted
## Measurement probe for "no route the game plans goes through a park": over generated cities and
## the days 2 to 14, how many of the day's planned routes hold a cell of a park they are not going
## to, by the kind of park it is, beside the tutorial's two walks and the escape's two chains. It
## reads the routes' cells and the map's tiles alone, never the tree's own bookkeeping, so one probe
## measures main and the branch and the two are compared.
##
## **The kinds of park a route can hold a cell of**, told apart by what she did and what the planner
## answered:
##
## - `unused`: she has not used it this act;
## - `used, kept open`: she used it and `ClosurePlanner.calm_to_shut()` refused to take it off the
##   day's routes (it would have left fewer than two calm areas, or cut ground off), so it is an
##   open park for the day;
## - `used, taken off`: she used it and it is off the routes (`CityMap.shut_calm()`). The tree keeps
##   every route off it whatever else it lets through, so the count is 0 by construction.
##
## **What a count is**: a route (one of a branch's one or two) holding at least one cell whose tiles
## include calm ground of a park the branch is not going to. The `RUNS` figure is the number of
## probes the tree grew again without the park rule (`_r2_fallbacks`, read by name, 0 where the
## tree has none), so the two figures can be compared.
##
## Used parks are those an act would have used by the day, one area a day since the act began
## (`tests/test_spent_park.gd`'s own model of `RunState.calendar().settled_this_act()`), carried
## through the days as the game carries them, the one fence included.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/rosy_swan_park_routes.gd
##
## `FP` lines hold one number a city and day for the tree and the parks taken off it: `diff` the lines
## of a run on main and one on the branch.
##
## Environment: `ROSY_CITIES` (the number of cities, 26 by default), `ROSY_SEEDS` (a list of seeds, comma
## separated, instead), `ROSY_LATTICE` (`game`, or
## `seven_six_10` for blocks of 10 with streets of 7 up and 6 across), `ROSY_FIRST_DAY` (2),
## `ROSY_ESCAPE_ONLY` (any value: only the tutorial's walks and the escape's chains are asked).
##
## `ALONG` counts the routes (and the cells of the trunk and the spur) that walk a street beside an
## open park they are not going to, outside a junction box: the other half of the rule, which the
## park's ground alone does not show. The street the power station's door stands on is left out: a
## route to the door walks it whoever's street it is.

const _KINDS: Array[String] = ["unused", "used, kept open", "used, taken off"]

## The cities of the other route probes (`tests/probes/route_ends_at_park.gd`): the route suites' own
## seeds, and two on which a seal once stood on an end cell, then more of the same spacing.
static func _seeds(count: int) -> Array[int]:
	var found: Array[int] = []
	var named := OS.get_environment("ROSY_SEEDS")
	if named != "":
		for text in named.split(","):
			found.append(int(text))
		return found
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	found.append(4042)
	found.append(4242)
	for i in 40:
		found.append(9100 + i * 17)
	return found.slice(0, count)

static func _lattice() -> StreetLattice:
	if OS.get_environment("ROSY_LATTICE") == "seven_six_10":
		return Lattices.seven_up_six_across(10, 2)
	return Lattices.game()

static func _env_int(name: String, otherwise: int) -> int:
	var text := OS.get_environment(name)
	return otherwise if text == "" else int(text)

## What an act would have used by `day`, most recent first (`tests/test_spent_park.gd`).
static func _used_by(map: CityMap, day: int) -> Array[Vector2i]:
	var order: Array[Vector2i] = map.calm_blocks_now().duplicate()
	var act_start := 1
	for start: int in Tuning.ACT_START_DAYS:
		if start <= day:
			act_start = start
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent:%d:%d" % [map.city_seed(), act_start])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	var used: Array[Vector2i] = []
	for i in mini(day - act_start, order.size()):
		used.push_front(order[i])
	return used

## Whether `cell` is a street cell beside an open park other than `own` (a block, or none): on a
## segment of that park's streets, outside every junction box.
static func _is_along_another(map: CityMap, cell: Vector2i, own: Vector2i,
		street_owners: Dictionary) -> bool:
	var tile := map.route_cells().rect_of(cell).position
	if map.lattice().junction_at(tile) != Vector2i(-1, -1) or Tile.is_calm(map.tile_at(tile)):
		return false
	var segment := map.street_network().segment_containing(tile)
	if segment == null or not street_owners.has(segment.key()):
		return false
	var owners: Dictionary = street_owners[segment.key()]
	return not owners.has(own)

## One number for the day's tree and for what is taken off it, so that a run on main and one on the
## branch are compared city by city and day by day: every branch's routes cell by cell, the tree's
## cells, and the used parks off the routes.
static func _fingerprint(tree: RouteTree, map: CityMap) -> int:
	var text := ""
	for branch in tree.branches():
		text += "%s:" % branch.area
		for route in branch.routes:
			text += "%s;" % [route]
	var cells := tree.cells()
	cells.sort()
	text += "|%s|%s" % [cells, map.shut_calm()]
	return hash(text)

## Tile -> the block of the park whose calm ground it is, over `areas`.
static func _ground_of(map: CityMap, areas: Array[ClosurePlanner.CalmArea]) -> Dictionary:
	var owner := {}
	for area in areas:
		for tile in map.rect_tiles(area.rect):
			if Tile.is_calm(map.tile_at(tile)):
				owner[tile] = area.block
	return owner

func run(t: TestRunner) -> void:
	var first_day := _env_int("ROSY_FIRST_DAY", 2)
	var routes := 0
	var branches := 0
	var routes_across := {}
	var cells_across := {}
	var extra_cells := {}
	for kind in _KINDS:
		routes_across[kind] = 0
		cells_across[kind] = 0
		extra_cells[kind] = 0
	var routes_along := 0
	var cells_along := 0
	var days := 0
	var days_across := 0
	var days_with_a_kept_open_park := 0
	var days_with_a_probe_grown_again := 0
	var runs := 0
	var open_areas_with_no_branch := 0
	var days_below_two := 0
	var walk_tiles_across := 0
	var walks := 0
	var chains := 0
	var chains_across := 0
	var chains_cut_short := 0
	var chains_out_of_order := 0
	var chains_in_the_others_parks := 0
	var last_days := 0
	var last_days_without_the_door := 0
	var chain_cells_across := 0
	var made := 0
	for seed_value in _seeds(_env_int("ROSY_CITIES", 26)):
		var map := CityGenerator.generate(seed_value, _lattice())
		made += 1
		var all_walks := TutorialWalks.on(map)
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			if OS.get_environment("ROSY_ESCAPE_ONLY") != "":
				break
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.set_spent_calm([] as Array[Vector2i])
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			var used := _used_by(map, day)
			map.set_spent_calm(used)
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			fenced = map.fenced_park_block()
			fenced_act = map.fenced_park_act()
			if day < first_day:
				continue
			days += 1
			var spec := DaySpec.for_day(day)
			var walked := all_walks.route_for(spec.tutorial_walk())
			var tree := RouteTree.for_day(map, day, walked)
			var fallbacks: Variant = tree.get("_r2_fallbacks")
			if fallbacks != null and int(fallbacks) > 0:
				days_with_a_probe_grown_again += 1
				runs += int(fallbacks)
				print("RUN seed %d day %d: %d probes grown again without the park rule"
						% [seed_value, day, int(fallbacks)])
			if day == Tuning.POWER_STATION_DAY and map.has_power_station():
				last_days += 1
				var reached := false
				for tile in map.rect_tiles(map.power_station_door_tiles()):
					if tree.carries_a_route(tile):
						reached = true
				if not reached:
					last_days_without_the_door += 1
					print("DOOR seed %d day %d: the tree does not reach the power station's door"
							% [seed_value, day])
			var areas := ClosurePlanner.calm_areas(map)
			var owner := _ground_of(map, areas)
			var kind_of := {}
			var kept_open := false
			for area in areas:
				if area.block in map.shut_calm():
					kind_of[area.block] = "used, taken off"
				elif area.block in used:
					kind_of[area.block] = "used, kept open"
					kept_open = true
				else:
					kind_of[area.block] = "unused"
			if kept_open:
				days_with_a_kept_open_park += 1
			if areas.size() - map.shut_calm().size() < ClosurePlanner.MIN_CALM_AREAS_REACHABLE:
				days_below_two += 1
			var street_owners := {}
			for area in areas:
				if area.block in map.shut_calm():
					continue
				for key: Vector3i in CalmEdge.of(map, area.rect).streets():
					var owners: Dictionary = street_owners.get(key, {})
					owners[area.block] = true
					street_owners[key] = owners
			if day == Tuning.POWER_STATION_DAY and map.has_power_station():
				street_owners.erase(map.power_station_door_street().key())
			print("FP seed %d day %d %d" % [seed_value, day, _fingerprint(tree, map)])
			var on_a_route := {}
			var crossed_today := false
			branches += tree.branches().size()
			for area in areas:
				if area.block in map.shut_calm():
					continue
				var has_a_branch := false
				for branch in tree.branches():
					if branch.area == area.block:
						has_a_branch = true
				if not has_a_branch:
					open_areas_with_no_branch += 1
			for branch in tree.branches():
				for route in branch.routes:
					routes += 1
					var kinds := {}
					var cells_here := 0
					var along_here := 0
					for i in route.size():
						var cell: Vector2i = route[i]
						on_a_route[cell] = true
						if _is_along_another(map, cell, branch.area, street_owners):
							along_here += 1
						for tile in map.rect_tiles(map.route_cells().rect_of(cell)):
							var block: Variant = owner.get(tile)
							if block == null or block == branch.area:
								continue
							var kind: String = kind_of[block]
							kinds[kind] = true
							cells_here += 1
							cells_across[kind] = int(cells_across[kind]) + 1
							break
					for kind: String in kinds:
						routes_across[kind] = int(routes_across[kind]) + 1
					if along_here > 0:
						routes_along += 1
						cells_along += along_here
						crossed_today = true
						print("ALONG seed %d day %d: a route to %s walks %d cells beside another open park"
								% [seed_value, day, branch.area, along_here])
					if not kinds.is_empty():
						crossed_today = true
						print("ROUTE seed %d day %d: a route to %s holds %d cells of %s"
								% [seed_value, day, branch.area, cells_here, kinds.keys()])
			# The tree's cells no branch's route lists (the trunk's and the spur's own stretch).
			for cell in tree.cells():
				if on_a_route.has(cell):
					continue
				if _is_along_another(map, cell, Vector2i(-1, -1), street_owners):
					cells_along += 1
					crossed_today = true
					print("ALONG seed %d day %d: a cell of the trunk or the spur is beside an open park"
							% [seed_value, day])
				for tile in map.rect_tiles(map.route_cells().rect_of(cell)):
					var block: Variant = owner.get(tile)
					if block == null:
						continue
					var kind: String = kind_of[block]
					extra_cells[kind] = int(extra_cells[kind]) + 1
					crossed_today = true
					print("TREE seed %d day %d: a cell of the trunk or the spur stands on %s park %s"
							% [seed_value, day, kind, block])
					break
			if crossed_today:
				days_across += 1
		# The tutorial's two walks: the ground the line walks, against every park but the walk's own.
		var ground_owner := _ground_of(map, ClosurePlanner.calm_areas(map))
		for walk_kind: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST,
				DaySpec.TutorialWalk.SECOND]:
			var walk := all_walks.route_for(walk_kind)
			if walk == null:
				continue
			walks += 1
			var here := 0
			for tile: Vector2i in walk.line_ground():
				var block: Variant = ground_owner.get(tile)
				if block != null and block != walk.park_block():
					here += 1
			walk_tiles_across += here
			if here > 0:
				print("TUTORIAL seed %d walk %s: %d tiles of its line are another park's ground"
						% [seed_value, walk_kind, here])
		# The escape's two chains: cells on calm ground that is none of the chain's own stops.
		var plan := FinalePlanner.route(map)
		var every_calm := ground_owner
		for chain in plan.chains:
			chains += 1
			if not chain.complete:
				chains_cut_short += 1
			var stops := {}
			for stop in chain.stops:
				for tile in stop.tiles:
					stops[tile] = true
			var other: FinalePlanner.Chain = plan.chains[1 - plan.chains.find(chain)]
			var stop_of := {}
			for at in chain.stops.size():
				for node in chain.stops[at].nodes:
					stop_of[node] = at
			var foreign := {}
			for stop in other.stops:
				for node in stop.nodes:
					foreign[node] = true
			var met: Array[int] = []
			var in_foreign := 0
			for node in chain.nodes:
				if foreign.has(node):
					in_foreign += 1
				var at: int = stop_of.get(node, -1)
				if at >= 0 and (met.is_empty() or met[met.size() - 1] != at):
					met.append(at)
			var wanted: Array[int] = []
			for at in chain.stops.size():
				wanted.append(at)
			if met != wanted:
				chains_out_of_order += 1
				print("ESCAPE seed %d: a chain meets its own stops as %s, not in order" % [seed_value, met])
			if in_foreign > 0:
				chains_in_the_others_parks += 1
				print("ESCAPE seed %d: a chain walks %d nodes of the other chain's parks" % [seed_value, in_foreign])
			var here := 0
			for cell: Vector2i in chain.cells:
				for tile in map.rect_tiles(map.route_cells().rect_of(cell)):
					if every_calm.has(tile) and not stops.has(tile):
						here += 1
						break
			chain_cells_across += here
			if here > 0:
				chains_across += 1
				print("ESCAPE seed %d: a chain holds %d cells of a park that is none of its stops"
						% [seed_value, here])
	print("\n== no route through a park: %d cities, lattice %s, days %d to %d (%d city-days) =="
			% [made, "game" if OS.get_environment("ROSY_LATTICE") == "" else OS.get_environment("ROSY_LATTICE"),
			first_day, Tuning.RUN_LENGTH_DAYS, days])
	print("PLANNED %d routes of %d branches | open areas with no branch %d | days with fewer than two open areas (the city's own arcs) %d"
			% [routes, branches, open_areas_with_no_branch, days_below_two])
	print("ACROSS routes holding a cell of another park %s (cells %s) | cells of the trunk or the spur %s | days with one %d"
			% [routes_across, cells_across, extra_cells, days_across])
	print("ALONG routes walking a street beside another open park %d (%d cells, the trunk's and the spur's included)"
			% [routes_along, cells_along])
	print("RUNS probes grown again without the park rule %d, on %d days | days with a used park kept open %d"
			% [runs, days_with_a_probe_grown_again, days_with_a_kept_open_park])
	print("TUTORIAL %d walks, tiles of the line on another park's ground %d" % [walks, walk_tiles_across])
	print("ESCAPE %d chains, %d holding a cell of a park that is none of their stops (%d cells), %d cut short, %d meet their own stops out of order, %d walk the other chain's parks"
			% [chains, chains_across, chain_cells_across, chains_cut_short, chains_out_of_order,
			chains_in_the_others_parks])
	print("DOOR %d last days, %d on which the tree does not reach the power station's door"
			% [last_days, last_days_without_the_door])
	t.check(routes > 0 or chains > 0, "there were routes to ask (%d routes, %d chains)" % [routes, chains])
