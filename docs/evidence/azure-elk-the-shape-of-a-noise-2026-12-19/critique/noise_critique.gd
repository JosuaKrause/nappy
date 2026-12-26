extends RefCounted
## Scratch probe of a critique (azure-elk). Prints, asserts nothing.

const STRETCH := 1.2

func run(t: TestRunner) -> void:
	for def: EventDef in Shipped.rows().all():
		if def.pursues() or def.is_ambient():
			continue
		var band := Tuning.required_telegraph_time(def.core_within(), def.heard_within(),
				def.ends_the_day(), def.route().speed() if def.route() != null else 0.0)
		var held := is_equal_approx(def.minimum_telegraph(), band) and def.heard_within() > 0.0 \
				and not (def.comes_down_her_line() and not def.telegraphs_its_coming())
		print("NR %s|%.1f|%.0f|%.0f|%.3f|%.3f|%.3f|%s|%.1f|%.1f|%.1f|%.1f" % [def.id(), def.peak(), def.core_within(),
				def.heard_within(), def.warning_time(), def.minimum_telegraph(), def.minimum_telegraph() * STRETCH,
				"held" if held else "free", def.line_reach(), def.loud_within(), def.obstructs_within(), def.field_reach()])
	var counts := {}
	for i in 40:
		var map := CityGenerator.generate(PlacementProbeDay.BASE + i * PlacementProbeDay.STEP, Lattices.game())
		for site in MastSites.compute(Shipped.rows(), map):
			_add(counts, "NM mast " + _where(map, site.foot()))
	for key: String in counts:
		print("%s %d" % [key, counts[key]])
	var rows := {}
	for day: int in [3, 6, 9, 11, 13]:
		for i in 6:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t)
			for plan in the_day.placements():
				if not plan.is_placed() or plan.row().peak() <= 0.0 or plan.row().pursues():
					continue
				_add(rows, "NP %s %s" % [plan.row_id(), _where(the_day.map, plan.placed_at())])
				var path := plan.walks()
				for leg in range(path.size() - 1):
					var steps := maxi(int(path[leg].distance_to(path[leg + 1]) / 8.0), 1)
					for s in steps:
						_add(rows, "NW %s %s" % [plan.row_id(), _where(the_day.map, path[leg].lerp(path[leg + 1], float(s) / steps))])
			the_day.city.free()
	var keys := rows.keys()
	keys.sort()
	for key: String in keys:
		print("%s %d" % [key, rows[key]])
	t.check(true, "probe ran")

static func _add(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1

## Where a point lies by the design's section 1: box, fade (the last tile of a street before a box),
## whole (the rest of a street), absorbed (a street's ground a calm area took), or off the streets.
static func _where(map: CityMap, at: Vector2) -> String:
	var lattice := map.lattice()
	var tile := map.world_to_tile(at)
	var offsets := lattice.offsets_at(tile)
	if offsets.x >= 0 and offsets.y >= 0:
		return "box"
	if offsets.x < 0 and offsets.y < 0:
		return "off"
	if map.street_network().segment_containing(tile) == null:
		return "absorbed"
	var section := lattice.cross_streets(offsets.x >= 0)
	var coordinate := at.y if offsets.x >= 0 else at.x
	var into := fposmod(coordinate, float(section.period() * Tuning.TILE_SIZE)) - section.width() * Tuning.TILE_SIZE
	var m := minf(into, lattice.block() * Tuning.TILE_SIZE - into)
	return "fade" if m < Tuning.TILE_SIZE else "whole"
