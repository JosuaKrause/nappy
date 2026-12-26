extends RefCounted
## Scratch probe of the design azure-elk, round 2 (the Opus planner): nothing asserts.
## 1. How many masts find a place on blocks of 10, with a reach in field px at a share of 0.8.
## 2. Where today's grown rect and a box round the thing disagree at the edge, at a share of 1.

const SHARE := 0.8
const SEEDS := 12

static func n_of(v: float, street: StreetSection) -> float:
	var t := float(Tuning.TILE_SIZE)
	var period := street.period() * t
	var width := street.width() * t
	var k := floorf(v / period)
	var o := v - k * period
	var block := period - width
	return v - (1.0 - SHARE) * (k * block + maxf(o - width, 0.0))

static func between(a: Vector2, b: Vector2, l: StreetLattice) -> Vector2:
	return Vector2(n_of(b.x, l.up()) - n_of(a.x, l.up()), n_of(b.y, l.across()) - n_of(a.y, l.across()))

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	for named: Array in [["8, streets 6 and 6", Lattices.game()], ["10, streets 6 and 6", StreetLattice.new(10, 2, 2, 2)],
			["10, up 7 across 6", Lattices.seven_up_six_across(10, 2)]]:
		var l: StreetLattice = named[1]
		for i in SEEDS:
			var began := Time.get_ticks_msec()
			var map := CityGenerator.generate(90210 + i * 31, l)
			var counts := _masts(rows, map, l)
			print("MAST blocks of %s seed %d: eligible plain %d, field px with the gap added %d, gap kept in px %d, a px radius of the furthest %d; chosen today %d (%d ms)"
					% [named[0], 90210 + i * 31, counts[0], counts[1], counts[2], counts[3],
					MastSites.compute(rows, map).size(), Time.get_ticks_msec() - began])
	_edges()
	t.check(true, "probe ran")

static func _masts(rows: EventCatalogue, map: CityMap, l: StreetLattice) -> Array[int]:
	var found: Array[int] = [0, 0, 0, 0]
	var seen := {}
	var doors := MastSites.possible_door_points(map)
	var sites: Array[Vector2] = []
	sites.append_array(MastSites._junction_sites(map))
	sites.append_array(MastSites._square_sites(map))
	sites.append_array(MastSites._main_road_sites(map))
	var reach := rows.mast().heard_within()
	var gap := Tuning.CHECKPOINT_EVENT_GAP
	var interiors: Array[Rect2] = []
	for block in map.calm_blocks_now():
		interiors.append(map.tile_rect_to_world(map.lot_rect(block)).grow(-MastSites.MAST_CALM_INTERIOR_MARGIN))
	for at in sites:
		if seen.has(at):
			continue
		seen[at] = true
		if MastSites._too_close_to_home(at, map):
			continue
		if MastSites.is_eligible(rows, at, map, doors):
			found[0] += 1
		var calm := false
		var far_calm := false
		for r in interiors:
			var near := at.clamp(r.position, r.end)
			calm = calm or between(at, near, l).length() <= reach
			far_calm = far_calm or at.distance_to(near) <= reach / SHARE
		var by_sum := calm
		var by_gap := calm
		var by_radius := far_calm
		for d in doors:
			by_sum = by_sum or between(at, d, l).length() < gap + reach
			by_gap = by_gap or between(at, d.move_toward(at, gap), l).length() < reach
			by_radius = by_radius or at.distance_to(d) < gap + reach / SHARE
		found[1] += 0 if by_sum else 1
		found[2] += 0 if by_gap else 1
		found[3] += 0 if by_radius else 1
	return found

static func _edges() -> void:
	var map := CityGenerator.generate(90210, Lattices.game())
	var grounds: Array[Rect2] = []
	for block in map.calm_blocks_now():
		grounds.append(map.tile_rect_to_world(map.lot_rect(block)))
	for id: String in ["ice_cream_van", "leaf_blower", "busker", "protest", "reversing_lorry", "loudspeaker", "night_raid", "cafe_tables", "poster_crew", "car_accident", "food_cart"]:
		var r := Shipped.rows().by_id(id).field_reach()
		var strict := 0
		var loose := 0
		var inside := 0
		for y in map.size_in_tiles().y:
			for x in map.size_in_tiles().x:
				var at := map.tile_to_world(Vector2i(x, y))
				for half: Vector2 in [Vector2.ZERO, Vector2(16, 0), Vector2(0, 16)]:
					var p := at + half
					var a := false
					var b := false
					var c := false
					for g in grounds:
						a = a or g.grow(r).has_point(p)
						var box := Rect2(p - Vector2.ONE * r, Vector2.ONE * 2.0 * r)
						b = b or box.intersects(g)
						c = c or box.intersects(g, true)
					inside += 1 if a else 0
					strict += 1 if a != b else 0
					loose += 1 if a != c else 0
		print("EDGE %s reach %.1f: places in reach %d; another answer from a strict box %d, from an inclusive one %d" % [id, r, inside, strict, loose])
