extends RefCounted
## Probe 6 (round 2, the Fable side's critique of plan-opus.md): the generated city on the lattice
## the scratch copy's `Tuning` gives it.  Copied into the scratch export's `tests/probes/` and run
## there, once per block size (`Tuning.BLOCK_SIZE` 8, 10, 12):
##
##     tools/test.sh probes/p6_city_at_block.gd
##
## Over the 40 seeds of `probes-opus/city_walks.gd` (4400 + 31 i) it prints:
## - whether a city is made, and the walk in tiles from the home to the nearest and second calm
##   area over the walkable tiles (the Opus probe's measure) beside the shortest route of day 1's
##   route tree (the Fable probe's measure), so the two are read on the same cities;
## - every building lot by depth and width together (which roofs can carry what);
## - over the first 8 seeds, for every sidewalk tile of a street and both ways along it, whether a
##   pacing beat of 8 tiles laid from it (`RouteSpec.up_to_tiles(8).pacing()`, the homeless yeller's
##   and the chatting mother's) passes a junction box or a side route, which is what keeps such a
##   placement friction and not a wall (`StreetInvalidation._a_beat_reaches_a_way_out()`).

const SEEDS := 40
const BEAT_SEEDS := 8
const BEAT_TILES := 8

func run(t: TestRunner) -> void:
	print("P6 lattice: BLOCK_SIZE %d STREET_WIDTH %d CITY_BLOCKS %s map %s tiles, period %d tiles"
			% [Tuning.BLOCK_SIZE, Tuning.STREET_WIDTH, Tuning.CITY_BLOCKS, CityMap.map_tiles(),
			CityMap.period()])
	var nearest: Array[int] = []
	var second: Array[int] = []
	var tree_shortest: Array[float] = []
	var joint := {}
	var lots := 0
	var made := 0
	var beats := 0
	var beats_with_a_way_out := 0
	var beats_at_a_box := 0
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map := CityGenerator.generate(seed_value)
		if map == null:
			print("P6 seed %d: no city" % seed_value)
			continue
		made += 1
		var home := map.rect_tiles(map.home_tile_rect())
		var field := map.walk_field_from(home)
		var per_area: Array[int] = []
		for anchor: Vector2i in map.calm_blocks_now():
			var best := -1
			for tile in map.rect_tiles(map.lot_rect(anchor)):
				var d := map.distance_at(field, tile)
				if d >= 0 and (best == -1 or d < best):
					best = d
			if best >= 0:
				per_area.append(best)
		per_area.sort()
		if per_area.size() >= 2:
			nearest.append(per_area[0])
			second.append(per_area[1])
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var tree := RouteTree.for_day(map, 1, null)
		var shortest := INF
		for branch: RouteTree.Branch in tree.branches():
			for route: Array in branch.routes:
				var length := 0.0
				for index in range(1, route.size()):
					var a: Vector2i = route[index - 1]
					var b: Vector2i = route[index]
					length += tree.cell_centre(a).distance_to(tree.cell_centre(b))
				shortest = minf(shortest, length)
		if shortest < INF:
			tree_shortest.append(shortest)
		print("P6 seed %d: walk to the calm areas, tiles %s; day 1 tree's shortest route %.0f px"
				% [seed_value, per_area, shortest])
		for rect: Rect2i in map.building_lots():
			lots += 1
			var key := Vector2i(rect.size.y, rect.size.x)
			joint[key] = int(joint.get(key, 0)) + 1
		if i < BEAT_SEEDS:
			var size := CityMap.map_tiles()
			for y in size.y:
				for x in size.x:
					var tile := Vector2i(x, y)
					if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.is_street(tile):
						continue
					if CityMap.junction_at(tile) != Vector2i(-1, -1):
						continue
					var vertical := CityMap.corridor_offset(tile.x) >= 0
					var forward := Vector2i.DOWN if vertical else Vector2i.RIGHT
					for along: Vector2i in [forward, -forward]:
						beats += 1
						var box := false
						var out := false
						var at := tile
						for _step in BEAT_TILES + 1:
							if CityMap.junction_at(at) != Vector2i(-1, -1):
								box = true
							if StreetInvalidation._a_side_route_opens_off(map, at):
								out = true
							at += along
						if box:
							beats_at_a_box += 1
						if box or out:
							beats_with_a_way_out += 1
	nearest.sort()
	second.sort()
	tree_shortest.sort()
	print("P6 cities made: %d of %d" % [made, SEEDS])
	if not nearest.is_empty():
		print("P6 nearest calm area, tiles walked: median %d, least %d, most %d (n %d); in px %d, in s %.1f; in periods %.2f"
				% [nearest[nearest.size() / 2], nearest[0], nearest[-1], nearest.size(),
				nearest[nearest.size() / 2] * Tuning.TILE_SIZE,
				nearest[nearest.size() / 2] * Tuning.TILE_SIZE / Tuning.WALK_SPEED,
				float(nearest[nearest.size() / 2]) / CityMap.period()])
		print("P6 second calm area, tiles walked: median %d, least %d, most %d; in s %.1f"
				% [second[second.size() / 2], second[0], second[-1],
				second[second.size() / 2] * Tuning.TILE_SIZE / Tuning.WALK_SPEED])
	if not tree_shortest.is_empty():
		var mid := tree_shortest[tree_shortest.size() / 2]
		print("P6 day 1 route tree's shortest route: median %.0f px (%.1f s), least %.0f, most %.0f (n %d)"
				% [mid, mid / Tuning.WALK_SPEED, tree_shortest[0], tree_shortest[-1], tree_shortest.size()])
	print("P6 a beat of %d tiles from a sidewalk tile of a street, each way (%d seeds): %d beats, %d pass a junction box (%.1f%%), %d pass a box or a side route (%.1f%%)"
			% [BEAT_TILES, mini(BEAT_SEEDS, SEEDS), beats, beats_at_a_box,
			100.0 * beats_at_a_box / maxf(beats, 1.0), beats_with_a_way_out,
			100.0 * beats_with_a_way_out / maxf(beats, 1.0)])
	var keys := joint.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Vector2i in keys:
		parts.append("%dx%d:%d" % [key.x, key.y, joint[key]])
	print("P6 lots %d, depth x width : count  %s" % [lots, " ".join(parts)])
	t.check(true, "p6 ran")
