extends RefCounted
## Scratch probe of the design azure-elk, round 2 (the Opus planner): nothing asserts.
## 1. Where the six masts stand on blocks of 10: in a junction box, on a street, off the streets.
## 2. Whether any noisy row of a dawn has a long body lying off an axis of the screen.

func run(t: TestRunner) -> void:
	for named: Array in [["8, 6 and 6", Lattices.game()], ["10, up 7 across 6", Lattices.seven_up_six_across(10, 2)]]:
		var l: StreetLattice = named[1]
		var boxed := 0
		var street := 0
		var off := 0
		for i in 24:
			var map := CityGenerator.generate(90210 + i * 31, l)
			for site in MastSites.compute(Shipped.rows(), map):
				var tile := map.world_to_tile(site.foot())
				var o := l.offsets_at(tile)
				if o.x >= 0 and o.y >= 0:
					boxed += 1
				elif o.x >= 0 or o.y >= 0:
					street += 1
				else:
					off += 1
		print("STAND blocks of %s, 24 cities: in a box %d, on a street %d, off the streets %d" % [named[0], boxed, street, off])
	var long := {}
	for def in Shipped.rows().all():
		if def.peak() > 0.0 and def.datum() != null and def.datum().is_segment():
			long[def.id()] = "drives %s, holds still %s, moves %s" % [def.drives(), def.holds_still(), def.moves()]
	print("LONG rows with a noise priced from a long body: %s" % [long])
	var seen := 0
	var askew := 0
	for day: int in [4, 6, 9, 11, 13]:
		for i in 3:
			var d := PlacementProbeDay.prepared(day, i, "zz_r2", t)
			for plan in d.placements():
				if not plan.is_placed() or not long.has(plan.row_id()):
					continue
				var along := BodyStance.of_plan(d.map, plan).spine_along(plan.faces())
				seen += 1
				if absf(along.x) > 0.001 and absf(along.y) > 0.001:
					askew += 1
			d.city.free()
	print("AXIS long noisy bodies at dawn %d, off an axis %d" % [seen, askew])
	t.check(true, "probe ran")
