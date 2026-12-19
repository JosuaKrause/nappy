extends RefCounted
## Probe a3 (feathery-hawk, the amended plan): **the kinds of hedge on planned days, park by park.**
## It is h4's measurement made for any number of ways in and any size of park. The parks a hedge is
## laid round are every park but day 1's and the swing's, of one block or more. Two ways of giving
## them a kind are run on the same cities and days:
##
## - `rule`: a park of one block has two ways in, in the middle of two sides that meet; a park of two
##   or four blocks has four, in the middle of every side (on a side two blocks long that middle is
##   where a street ends against the park);
## - `all4`: every park has four.
##
## For every day such a park is calm, by the park's size, it prints: whether the day's tree comes to
## it, by how many routes and to how many of its ways in; how much longer her walk from her door onto
## its lawn is than with no hedge under the same closed streets and roadblocks; how many of its ways
## in lead home with the lawn shut; the walk from each corner of its lot onto the lawn on empty
## streets and on the day's, and the corners with none within 40 tiles; and, with one way in held
## (everything within three tiles of it), the walk from 8 tiles short of it to the nearest other.
##
## And for each city with such a park, the escape's two chains with no hedge and with each kind's hedges.
##
## The city's size and parks come from the scratch patch (`A_COLS`, `A_ROWS`, `A_PARKS`), the lattice
## from `H_BLOCK`, the cities from `A_SEEDS` (10). Needs h1 and h3 beside it. Prints, asserts nothing.
##     H_BLOCK=10 A_PARKS=p2 tools/test.sh probes/a3_kinds.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const H3 := preload("res://tests/probes/h3_the_other_gap.gd")
const A1 := preload("res://tests/probes/a1_city_census.gd")
const HELD := 3
const SHORT := 8
const FAR := 40

static var SEEDS := 10 if OS.get_environment("A_SEEDS") == "" else OS.get_environment("A_SEEDS").to_int()
static var KINDS: PackedStringArray = ("rule,all4" if OS.get_environment("A_KINDS") == ""
		else OS.get_environment("A_KINDS")).split(",")

static func _kind_for(kind: String, blocks: int) -> String:
	if kind == "all4":
		return "mid4"
	return "mid2adj" if blocks == 1 else "mid4"

static func _size_name(blocks: int) -> String:
	return "one block" if blocks == 1 else "two blocks" if blocks == 2 else "four blocks"

func run(t: TestRunner) -> void:
	# The city's size and the parks' option are put back, so that the run leaves the game's settings as it found them.
	var blocks_before := Tuning.CITY_BLOCKS
	var parks_before := OS.get_environment("A_PARKS")
	for config in A1.configs():
		A1.use(config)
		_run_one()
	Tuning.CITY_BLOCKS = blocks_before
	OS.set_environment("A_PARKS", parks_before)
	t.check(true, "printed")

func _run_one() -> void:
	var out := {}
	var counts := {}
	var parks := {}
	var escape := {}
	var fallbacks := {}
	var day_count := {}
	var made := 0
	for i in SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, H1.lattice())
		if map == null:
			continue
		made += 1
		var walks := TutorialWalks.on(map)
		var day_one := walks.route_for(DaySpec.for_day(1).tutorial_walk()).park_block()
		var eligible: Array[Vector2i] = []
		var size_of := {}
		for area in ClosurePlanner.calm_areas(map):
			if map.starting_purpose(area.block) == GameEnums.BlockPurpose.PARK and area.block != day_one \
					and area.block != CityGenerator.swing_park(map):
				eligible.append(area.block)
				var lot := map.lot_blocks(area.block).size
				size_of[area.block] = lot.x * lot.y
				var name := _size_name(lot.x * lot.y)
				parks[name] = int(parks.get(name, 0)) + 1
		if eligible.is_empty():
			continue
		var base: Array[Vector2i] = []
		for tile: Vector2i in map.post_tiles():
			base.append(tile)
		var home := map.world_to_tile(map.doorstep_world_position())
		map._blocked.lay_posts(base)
		for chain in FinalePlanner.route(map).chains:
			escape["no hedge, chains"] = int(escape.get("no hedge, chains", 0)) + 1
			escape["no hedge, cells"] = int(escape.get("no hedge, cells", 0)) + chain.cells.size()
			if not chain.complete: escape["no hedge, incomplete"] = int(escape.get("no hedge, incomplete", 0)) + 1
		for kind in KINDS:
			var posts := base.duplicate()
			var gates := {}
			var ways_of := {}
			for block in eligible:
				var rect := ClosurePlanner.calm_area_rect(map, block)
				var ways := H1._ways_in(rect, _kind_for(kind, size_of[block]),
						absi(hash("%d:%s" % [map.city_seed(), block])))
				var open := {}
				for way in ways:
					for tile: Vector2i in way:
						open[tile] = true
				ways_of[block] = ways
				gates[block] = open
				posts.append_array(H1._hedge(rect, ways))
			map._blocked.lay_posts(posts)
			for chain in FinalePlanner.route(map).chains:
				escape["%s, chains" % kind] = int(escape.get("%s, chains" % kind, 0)) + 1
				escape["%s, cells" % kind] = int(escape.get("%s, cells" % kind, 0)) + chain.cells.size()
				if not chain.complete: escape["%s, incomplete" % kind] = int(escape.get("%s, incomplete" % kind, 0)) + 1
			for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
				map._blocked.lay_posts(posts)
				var state := CityState.new()
				state.begin_day(map.plans_by_block(), day)
				map.repaint(state)
				var spec := DaySpec.for_day(day)
				var walked: TutorialRoute = walks.route_for(spec.tutorial_walk()) if day == 1 else null
				var tree := H1.HedgedTree.new()
				tree.gates = gates
				tree.mid = true
				tree._tutorial = walked
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
				RouteTree._grow_into(tree, map, ClosurePlanner.home_street(map), RouteTree._growable_areas(map),
						map.blocked_segments(), RouteTree._lattice_grid(map), rng)
				fallbacks[kind] = int(fallbacks.get(kind, 0)) + tree._r2_fallbacks
				day_count[kind] = int(day_count.get(kind, 0)) + 1
				var regions := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
				var closing := RandomNumberGenerator.new()
				closing.seed = hash("h3:%d:%d" % [map.city_seed(), day])
				var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, closing, tree, regions)
				map.close_streets(closures)
				var skip := {}
				for segment in regions.wall_segments(): skip[segment.key()] = true
				for segment in regions.door_segments(): skip[segment.key()] = true
				for rect in regions.walled_alleys(): skip[rect.position] = true
				for rect in regions.door_alleys(): skip[rect.position] = true
				for closure in closures: skip[closure.street_key()] = true
				var sealing := RandomNumberGenerator.new()
				sealing.seed = hash("h3 seals:%d:%d" % [map.city_seed(), day])
				var blocked := EventScheduler.blocked_by(map,
						SealPlanner.plan_day(Shipped.rows(), map, spec, tree, sealing, skip, null, walked))
				for segment in regions.wall_segments():
					for tile in map.rect_tiles(segment.mouth_rect(true)): blocked[tile] = true
				var field := map.walk_field(home, blocked)
				# The same day with no hedge standing: what the hedge alone adds to her walk.
				map._blocked.lay_posts(base)
				var unhedged := map.walk_field(home, blocked)
				map._blocked.lay_posts(posts)
				for block in eligible:
					if not map.calm_blocks_now().has(block): continue
					var tag := "%s, park of %s" % [kind, _size_name(size_of[block])]
					if not out.has(tag):
						out[tag] = {}
						counts[tag] = {"park days": 0, "the tree comes to it": 0, "by two routes": 0,
								"by routes to two or more ways in": 0, "ways in held": 0,
								"held, the lawn never reached from her door": 0, "turned back, no other way in": 0,
								"a way in the day's streets do not reach": 0,
								"corners with no way in within %d tiles, the day's streets" % FAR: 0,
								"ways in that lead home with the lawn shut": {}}
					var o: Dictionary = out[tag]
					var c: Dictionary = counts[tag]
					var ways: Array = ways_of[block]
					c["park days"] += 1
					var rect := ClosurePlanner.calm_area_rect(map, block)
					for branch in tree.branches():
						if branch.area != block: continue
						c["the tree comes to it"] += 1
						if branch.routes.size() < 2: continue
						c["by two routes"] += 1
						var ends := {}
						for route in branch.routes:
							ends[H3._gate_by(map, ways, (route as Array)[0])] = true
						if ends.size() >= 2: c["by routes to two or more ways in"] += 1
					var with := H1._nearest(map, field, rect)
					var without := H1._nearest(map, unhedged, rect)
					if with >= 0 and without >= 0:
						A1._add(o, "her door onto its lawn, longer than with no hedge, tiles", with - without)
						A1._add(o, "her door onto its lawn, tiles", with)
					for corner in H1._corners(rect):
						A1._add(o, "a corner of its lot onto the lawn, empty streets, tiles",
								H1._nearest(map, map.walk_field(corner), rect))
						var into := H1._nearest(map, map.walk_field(corner, blocked), rect)
						if into < 0 or into > FAR: c["corners with no way in within %d tiles, the day's streets" % FAR] += 1
						else: A1._add(o, "a corner of its lot onto the lawn, the day's streets, tiles", into)
					var shut := blocked.duplicate()
					for tile in map.rect_tiles(rect): shut[tile] = true
					var round_it := map.walk_field(home, shut)
					var usable := 0
					for way: Array in ways:
						var leads := false
						for tile: Vector2i in way:
							for side in H1.SIDES:
								if not rect.has_point(tile + side) and map.reaches(round_it, tile + side): leads = true
						if leads: usable += 1
					var lead_home: Dictionary = c["ways in that lead home with the lawn shut"]
					lead_home[usable] = int(lead_home.get(usable, 0)) + 1
					# One way in held: the walk to the nearest other, from 8 tiles short of it.
					var free := H3._by_gate(map, field, ways)
					var lawn := blocked.duplicate()
					for tile in map.rect_tiles(rect):
						if not (gates[block] as Dictionary).has(tile): lawn[tile] = true
					var streets := map.walk_field(home, lawn)
					var by_streets := H3._by_gate(map, streets, ways)
					for g in ways.size():
						if free[g] < 0: continue
						c["ways in held"] += 1
						var held := blocked.duplicate()
						for tile: Vector2i in ways[g]:
							for y in range(-HELD, HELD + 1):
								for x in range(-HELD, HELD + 1):
									var near := tile + Vector2i(x, y)
									if not rect.has_point(near) or near == tile: held[near] = true
						# The lawn is no way through: she is after another way in from the streets.
						for tile in map.rect_tiles(rect):
							if not (gates[block] as Dictionary).has(tile) or (ways[g] as Array).has(tile): held[tile] = true
						var from_home := H3._by_gate(map, map.walk_field(home, held), ways)
						var other := -1
						var best := free[g]
						for h in ways.size():
							if h == g: continue
							if from_home[h] >= 0 and (other < 0 or from_home[h] < other): other = from_home[h]
							if free[h] >= 0: best = mini(best, free[h])
						if other < 0: c["held, the lawn never reached from her door"] += 1
						else: A1._add(o, "one way in held, longer from her door, tiles", other - best)
						if by_streets[g] < 0:
							c["a way in the day's streets do not reach"] += 1
							continue
						var at := H3._back_from(map, streets, ways[g], SHORT)
						var again_by := H3._by_gate(map, map.walk_field(at, held), ways)
						var again := -1
						for h in ways.size():
							if h != g and again_by[h] >= 0 and (again < 0 or again_by[h] < again): again = again_by[h]
						if again < 0: c["turned back, no other way in"] += 1
						else: A1._add(o, "one way in held, turned back 8 tiles short, the walk to the nearest other, tiles", again)
		map._blocked.lay_posts(base)
	print("A3 block %d, city %s blocks, parks option '%s', cities %d, parks a hedge is laid round: %s"
			% [H1.lattice().block(), Tuning.CITY_BLOCKS, OS.get_environment("A_PARKS"), made, parks])
	var tags := out.keys()
	tags.sort()
	for tag: String in tags:
		print("A3 == %s" % tag)
		for key: String in counts[tag]:
			print("A3   %s: %s" % [key, counts[tag][key]])
		var keys: Array = (out[tag] as Dictionary).keys()
		keys.sort()
		for key: String in keys:
			print("A3   %s: %s" % [key, H1._stats(out[tag][key])])
	print("A3 searches run again through another park's ground or streets (the tree's last resort), by kind: %s, over days: %s" % [fallbacks, day_count])
	print("A3 the escape's two chains in the cities with such a park (chains, their cells in sum, the incomplete): %s" % escape)
	print("A3 ==")
