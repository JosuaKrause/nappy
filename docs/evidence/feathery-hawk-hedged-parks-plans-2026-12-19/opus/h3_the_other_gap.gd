extends RefCounted
## Probe h3 (feathery-hawk, the Opus planner's critique): when something holds one of a hedged park's two ways in,
## what does the other cost her, for gaps at two sides' middles and at two corners? The parks are the Fable
## planner's: every PARK of one block but day 1's and the swing's. A held way in is its gap and every tile within
## three of it outside. On the day's streets (closures, region wall, seals; the route tree grown to the gaps and
## its stretch along the park kept, so the seals stand off it). Prints, asserts nothing.
##     H_BLOCK=10 H_SEEDS=14 tools/test.sh probes/h3_the_other_gap.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const KINDS: Array[String] = ["mid2opp", "mid2adj", "cor2opp", "cor2adj"]
const HELD := 3
const SHORT := 8

func run(t: TestRunner) -> void:
	var out := {}
	for kind in KINDS:
		out[kind] = {"park days": 0, "two routes": 0, "two routes to two ways in": 0, "ways in held": 0,
				"held, park never reached": 0, "turned back, no way": 0, "not reached by the streets": 0, "held, longer from her door": [] as Array[int],
				"turned back 8 tiles short, walk to the other": [] as Array[int]}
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
				var ways := H1._ways_in(rect, kind, absi(hash("%d:%s" % [map.city_seed(), block])))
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
				tree.mid = kind.begins_with("mid")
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
							ends[_gate_by(map, ways_of[block], (route as Array)[0])] = true
						if ends.size() == 2: o["two routes to two ways in"] += 1
					var free := _by_gate(map, field, ways_of[block])
					# The walk up to each way in by the streets alone, the lawn no way through.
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
						# The park itself is no way through: she is after the other gap from the streets.
						for tile in map.rect_tiles(rect):
							if not (ways_of[block][1 - g] as Array).has(tile): held[tile] = true
						var other := _by_gate(map, map.walk_field(home, held), ways_of[block])[1 - g]
						var best := mini(free[g], free[1 - g]) if free[1 - g] >= 0 else free[g]
						if other < 0:
							o["held, park never reached"] += 1
						else:
							(o["held, longer from her door"] as Array[int]).append(other - best)
						if _by_gate(map, streets, ways_of[block])[g] < 0:
							o["not reached by the streets"] += 1
							continue
						var at := _back_from(map, streets, ways_of[block][g], SHORT)
						var again := _by_gate(map, map.walk_field(at, held), ways_of[block])[1 - g]
						if again < 0: o["turned back, no way"] += 1
						else: (o["turned back 8 tiles short, walk to the other"] as Array[int]).append(again)
		map._blocked.lay_posts(base)
	print("H3 block %d, cities %d, parks %d" % [H1.lattice().block(), made, parks])
	for kind in KINDS:
		print("H3 == %s" % kind)
		for key: String in out[kind]:
			var value: Variant = out[kind][key]
			print("H3   %s: %s" % [key, H1._stats(value) if value is Array else str(value)])
	t.check(true, "printed")

## The walk to each way in by `field`, -1 where it has none.
static func _by_gate(map: CityMap, field: PackedInt32Array, ways: Array) -> Array[int]:
	var found: Array[int] = []
	for way: Array in ways:
		var best := -1
		for tile: Vector2i in way:
			if map.reaches(field, tile):
				var d := map.distance_at(field, tile)
				if best < 0 or d < best: best = d
		found.append(best)
	return found

## The tile `steps` back along a shortest walk from her door to the way in.
static func _back_from(map: CityMap, field: PackedInt32Array, way: Array, steps: int) -> Vector2i:
	var at := Vector2i.ZERO
	var best := 1 << 30
	for tile: Vector2i in way:
		if map.reaches(field, tile) and map.distance_at(field, tile) < best:
			best = map.distance_at(field, tile)
			at = tile
	for i in steps:
		for side in H1.SIDES:
			if map.reaches(field, at + side) and map.distance_at(field, at + side) < map.distance_at(field, at):
				at += side
				break
	return at

static func _gate_by(map: CityMap, ways: Array, cell: Vector2i) -> int:
	var at := map.route_cells().rect_of(cell).get_center()
	var best := 0
	var near := 1 << 30
	for g in ways.size():
		for tile: Vector2i in ways[g]:
			if (tile - at).length_squared() < near:
				near = (tile - at).length_squared()
				best = g
	return best
