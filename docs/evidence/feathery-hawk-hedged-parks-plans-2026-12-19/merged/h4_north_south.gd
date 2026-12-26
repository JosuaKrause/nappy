extends RefCounted
## Probe h4 (feathery-hawk, the merged plan): gaps in the middle of the north and south sides, beside gaps in the
## middle of the east and west sides and of two sides that meet. It is h3's measurement (one way in held with every
## tile within three of it outside, the walk to the other on the day's streets), on h3's cities and parks, with
## three counts added: the walk from each corner of the block into the park on the day's streets, the corners told
## apart by how many sides with a gap end at them (two: the front corner, none: the back corner); the corners with
## no way in within 40 tiles; and the ways in that lead home with the lawn shut. Needs h1 and h3 beside it in
## tests/probes/. Prints, asserts nothing.
##     H_BLOCK=10 H_SEEDS=10 tools/test.sh probes/h4_north_south.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const H3 := preload("res://tests/probes/h3_the_other_gap.gd")
const KINDS: Array[String] = ["mid2ns", "mid2ew", "mid2adj"]
const HELD := 3
const SHORT := 8
const FAR := 40
const CORNER_NAMES: Array[String] = ["back corner", "corner of one side with a gap", "front corner"]

## The ways in of `kind`: `mid2ns` is the north and south sides, `mid2ew` the east and west, anything else h1's.
static func _ways(rect: Rect2i, kind: String, roll: int) -> Array[Array]:
	if kind == "mid2ns":
		return H1._ways_in(rect, "mid2opp", 0)
	if kind == "mid2ew":
		return H1._ways_in(rect, "mid2opp", 1)
	return H1._ways_in(rect, kind, roll)

## How many of `ways` lie on a side of `rect` that ends at the lot corner next to the sidewalk corner `corner`.
static func _gap_sides_at(rect: Rect2i, ways: Array, corner: Vector2i) -> int:
	var last := rect.end - Vector2i.ONE
	var k := Vector2i(clampi(corner.x, rect.position.x, last.x), clampi(corner.y, rect.position.y, last.y))
	var found := 0
	for way: Array in ways:
		var on_row := true
		var on_column := true
		for tile: Vector2i in way:
			if tile.y != k.y: on_row = false
			if tile.x != k.x: on_column = false
		if on_row or on_column: found += 1
	return found

func run(t: TestRunner) -> void:
	var out := {}
	for kind in KINDS:
		out[kind] = {"park days": 0, "two routes": 0, "two routes to two ways in": 0, "ways in held": 0,
				"held, park never reached": 0, "turned back, no way": 0, "not reached by the streets": 0,
				"held, longer from her door": [] as Array[int],
				"turned back 8 tiles short, walk to the other": [] as Array[int],
				"ways in that lead home with the lawn shut": {}}
		for name in CORNER_NAMES:
			out[kind]["%s, into the park, empty streets" % name] = [] as Array[int]
			out[kind]["%s, into the park, the day's streets" % name] = [] as Array[int]
			out[kind]["%s, over %d tiles or never" % [name, FAR]] = 0
	var parks := 0
	var made := 0
	for i in H1.SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, H1.lattice())
		if map == null:
			continue
		made += 1
		var walks := TutorialWalks.on(map)
		var day_one := walks.route_for(DaySpec.for_day(1).tutorial_walk()).park_block()
		var eligible: Array[Vector2i] = []
		for area in ClosurePlanner.calm_areas(map):
			if map.starting_purpose(area.block) == GameEnums.BlockPurpose.PARK and area.block != day_one \
					and area.block != CityGenerator.swing_park(map) \
					and map.layout_of(area.block).open_ground().size == Vector2i.ONE * map.lattice().block():
				eligible.append(area.block)
		parks += eligible.size()
		if eligible.is_empty():
			continue
		var base: Array[Vector2i] = []
		for tile: Vector2i in map.post_tiles():
			base.append(tile)
		var home := map.world_to_tile(map.doorstep_world_position())
		for kind in KINDS:
			var o: Dictionary = out[kind]
			var posts := base.duplicate()
			var gates := {}
			var ways_of := {}
			for block in eligible:
				var rect := ClosurePlanner.calm_area_rect(map, block)
				var ways := _ways(rect, kind, absi(hash("%d:%s" % [map.city_seed(), block])))
				var open := {}
				for way in ways:
					for tile: Vector2i in way:
						open[tile] = true
				ways_of[block] = ways
				gates[block] = open
				posts.append_array(H1._hedge(rect, ways))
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
				for block in eligible:
					if not map.calm_blocks_now().has(block): continue
					o["park days"] += 1
					var rect := ClosurePlanner.calm_area_rect(map, block)
					for branch in tree.branches():
						if branch.area != block or branch.routes.size() < 2: continue
						o["two routes"] += 1
						var ends := {}
						for route in branch.routes:
							ends[H3._gate_by(map, ways_of[block], (route as Array)[0])] = true
						if ends.size() == 2: o["two routes to two ways in"] += 1
					# h1's counts: from each corner of the block into the park, and the ways in that lead home.
					for corner in H1._corners(rect):
						var name := CORNER_NAMES[_gap_sides_at(rect, ways_of[block], corner)]
						(o["%s, into the park, empty streets" % name] as Array[int]).append(
								H1._nearest(map, map.walk_field(corner), rect))
						var into := H1._nearest(map, map.walk_field(corner, blocked), rect)
						if into < 0 or into > FAR: o["%s, over %d tiles or never" % [name, FAR]] += 1
						else: (o["%s, into the park, the day's streets" % name] as Array[int]).append(into)
					var shut := blocked.duplicate()
					for tile in map.rect_tiles(rect): shut[tile] = true
					var round_it := map.walk_field(home, shut)
					var usable := 0
					for way: Array in ways_of[block]:
						var leads := false
						for tile: Vector2i in way:
							for side in H1.SIDES:
								if not rect.has_point(tile + side) and map.reaches(round_it, tile + side): leads = true
						if leads: usable += 1
					var lead_home: Dictionary = o["ways in that lead home with the lawn shut"]
					lead_home[usable] = int(lead_home.get(usable, 0)) + 1
					# h3's measurement, unchanged.
					var free := H3._by_gate(map, field, ways_of[block])
					var lawn := blocked.duplicate()
					for tile in map.rect_tiles(rect):
						if not (gates[block] as Dictionary).has(tile): lawn[tile] = true
					var streets := map.walk_field(home, lawn)
					for g in 2:
						if free[g] < 0: continue
						o["ways in held"] += 1
						var held := blocked.duplicate()
						for tile: Vector2i in ways_of[block][g]:
							for y in range(-HELD, HELD + 1):
								for x in range(-HELD, HELD + 1):
									var near := tile + Vector2i(x, y)
									if not rect.has_point(near) or near == tile: held[near] = true
						for tile in map.rect_tiles(rect):
							if not (ways_of[block][1 - g] as Array).has(tile): held[tile] = true
						var other := H3._by_gate(map, map.walk_field(home, held), ways_of[block])[1 - g]
						var best := mini(free[g], free[1 - g]) if free[1 - g] >= 0 else free[g]
						if other < 0:
							o["held, park never reached"] += 1
						else:
							(o["held, longer from her door"] as Array[int]).append(other - best)
						if H3._by_gate(map, streets, ways_of[block])[g] < 0:
							o["not reached by the streets"] += 1
							continue
						var at := H3._back_from(map, streets, ways_of[block][g], SHORT)
						var again := H3._by_gate(map, map.walk_field(at, held), ways_of[block])[1 - g]
						if again < 0: o["turned back, no way"] += 1
						else: (o["turned back 8 tiles short, walk to the other"] as Array[int]).append(again)
		map._blocked.lay_posts(base)
	print("H4 block %d, cities %d, parks %d" % [H1.lattice().block(), made, parks])
	for kind in KINDS:
		print("H4 == %s" % kind)
		for key: String in out[kind]:
			var value: Variant = out[kind][key]
			print("H4   %s: %s" % [key, H1._stats(value) if value is Array else str(value)])
	t.check(true, "printed")
