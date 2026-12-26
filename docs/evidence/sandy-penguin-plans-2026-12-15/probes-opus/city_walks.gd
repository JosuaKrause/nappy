extends RefCounted
## Opus round-2 probe (not for the repository): over many seeds of today's city, the walking
## distance from the home to the nearest and to the second calm area (tiles, 4-connected walk over
## walkable tiles, the map's own walk field), the lot depths and widths of every building, and the
## map's size. Run in a scratch copy: tools/test.sh probes/opus_city_walks.gd

func run(_t: TestRunner) -> void:
	var seeds: Array[int] = []
	for i in 40:
		seeds.append(4400 + i * 31)
	var nearest: Array[int] = []
	var second: Array[int] = []
	var depth_hist := {}
	var width_hist := {}
	var lots := 0
	print("MAP tiles=", CityMap.map_tiles(), " period=", CityMap.period())
	for s in seeds:
		var map := CityGenerator.generate(s)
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
		print("SEED ", s, " calm_areas=", map.calm_blocks_now().size(), " walk_tiles=", per_area,
				" home_to_nearest_calm=", map.home_to_nearest_calm())
		for rect: Rect2i in map.building_lots():
			lots += 1
			depth_hist[rect.size.y] = int(depth_hist.get(rect.size.y, 0)) + 1
			width_hist[rect.size.x] = int(width_hist.get(rect.size.x, 0)) + 1
	nearest.sort()
	second.sort()
	print("NEAREST median=", nearest[nearest.size() / 2], " min=", nearest[0], " max=", nearest[-1])
	print("SECOND median=", second[second.size() / 2], " min=", second[0], " max=", second[-1])
	var keys := depth_hist.keys()
	keys.sort()
	for k: int in keys:
		print("LOT_DEPTH ", k, " ", depth_hist[k], " of ", lots)
	keys = width_hist.keys()
	keys.sort()
	for k: int in keys:
		print("LOT_WIDTH ", k, " ", width_hist[k], " of ", lots)
