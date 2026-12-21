extends RefCounted
## Scratch probe of a critique (azure-elk): how far from the nearer junction box the day stands its
## noisy things on a street, along the street. Prints, asserts nothing.

func run(t: TestRunner) -> void:
	var found := {}
	for day: int in [6, 11]:
		for i in 4:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
			var map := the_day.map
			var lattice := map.lattice()
			for plan in the_day.placements():
				if not plan.is_placed() or plan.row().peak() <= 0.0 or plan.row().pursues():
					continue
				var at := plan.body_at()
				var offsets := lattice.offsets_at(map.world_to_tile(at))
				if (offsets.x >= 0) == (offsets.y >= 0):
					continue
				var section := lattice.cross_streets(offsets.x >= 0)
				var coordinate := at.y if offsets.x >= 0 else at.x
				var into := fposmod(coordinate, float(section.period() * Tuning.TILE_SIZE)) - section.width() * Tuning.TILE_SIZE
				var m := minf(into, lattice.block() * Tuning.TILE_SIZE - into)
				var key := "NF %s %03d" % [plan.row_id(), roundi(m)]
				found[key] = int(found.get(key, 0)) + 1
			the_day.city.free()
	var keys := found.keys()
	keys.sort()
	for key: String in keys:
		print("%s %d" % [key, found[key]])
	t.check(true, "probe ran")
