extends RefCounted
## Measurement probe for golden-sparrow's streets that point the way (the park signs go): on the
## city suites' 144 seeds, day 1 as the dawn plans it (the route tree grown with the tutorial route,
## the seals planned off it), whether every side street past the first block carries its seal in
## sight of its junction box, and whether at the bend exactly one arm past the one she came by is
## open (the lesson street she takes on). A seal is in sight when its body stands within a block's
## depth of the junction box (`Tuning.BLOCK_SIZE` tiles, a third of the screen's width).
##
## Not a suite: it prints rather than asserts.
## Run by name:
##
##     tools/test.sh probes/golden_sparrow_streets_point.gd   (prints STREETS_POINT lines)

## The city suites' seeds: `tests/test_route_tree.gd`, `tests/routes_closures_rig.gd` and
## `tests/test_seals.gd`, each as its own sweep builds them.
static func _seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	for i in range(1, 121):
		found.append(i)
	return found

## How many tiles `tile` is from `box` (0 inside it), the larger of the two axes.
static func _gap(box: Rect2i, tile: Vector2i) -> int:
	var dx := maxi(maxi(box.position.x - tile.x, tile.x - (box.end.x - 1)), 0)
	var dy := maxi(maxi(box.position.y - tile.y, tile.y - (box.end.y - 1)), 0)
	return maxi(dx, dy)

func run(t: TestRunner) -> void:
	var counts := {"cities": 0, "no route": 0, "mouths": 0, "mouths sealed": 0,
		"mouths sealed in sight": 0, "bends": 0, "no bend": 0, "bend with one arm open": 0,
		"bend with another count": 0}
	var widest := 0
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		counts["cities"] += 1
		var route := TutorialRoute.on(map)
		if route == null:
			counts["no route"] += 1
			continue
		var spec := DaySpec.for_day(1)
		var tree := RouteTree.for_day(map, 1, route)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("seals:%d:%d" % [seed_value, 1])
		var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, {}, null, route)
		var sealed := {}
		for plan in seals:
			var segment := map.street_network().segment_containing(map.world_to_tile(plan.placed_at()))
			if segment:
				sealed[segment.key()] = true
		for mouth in route.side_street_mouths():
			var segment: StreetNetwork.Segment = mouth[0]
			var junction: Vector2i = segment.a if bool(mouth[1]) else segment.b
			var box := Rect2i(junction * CityMap.period(), Vector2i.ONE * Tuning.STREET_WIDTH)
			counts["mouths"] += 1
			if not sealed.has(segment.key()):
				print("STREETS_POINT seed %d: side street %s at %s carries no seal" % [
						seed_value, segment.key(), junction])
				continue
			counts["mouths sealed"] += 1
			var farthest := 0
			var bodies := 0
			for plan in seals:
				var tile := map.world_to_tile(plan.body_at())
				var on := map.street_network().segment_containing(tile)
				if on == null or on.key() != segment.key():
					continue
				var other := segment.b if bool(mouth[1]) else segment.a
				var other_box := Rect2i(other * CityMap.period(), Vector2i.ONE * Tuning.STREET_WIDTH)
				if _gap(box, tile) > _gap(other_box, tile):
					continue
				bodies += 1
				farthest = maxi(farthest, _gap(box, tile))
			widest = maxi(widest, farthest)
			if bodies > 0 and farthest <= Tuning.BLOCK_SIZE:
				counts["mouths sealed in sight"] += 1
			else:
				print("STREETS_POINT seed %d: the seal of %s at %s stands %d tiles from the box (%d bodies)" % [
						seed_value, segment.key(), junction, farthest, bodies])
		var streets := route.lesson_streets()
		var junctions := route.junctions()
		var bend := -1
		for i in range(1, streets.size()):
			if streets[i - 1].horizontal != streets[i].horizontal:
				bend = i
				break
		if bend < 0:
			counts["no bend"] += 1
			continue
		counts["bends"] += 1
		var open: Array[String] = []
		for arm in map.street_network().at_junction(junctions[bend]):
			if arm.key() == streets[bend - 1].key() or not map.has_street(arm.key()):
				continue
			if not sealed.has(arm.key()):
				open.append(str(arm.key()))
		if open.size() == 1 and open[0] == str(streets[bend].key()):
			counts["bend with one arm open"] += 1
		else:
			counts["bend with another count"] += 1
			print("STREETS_POINT seed %d: the bend %s leaves %d arms open: %s" % [
					seed_value, junctions[bend], open.size(), open])
	print("STREETS_POINT widest seal gap from its box: %d tiles" % widest)
	print("STREETS_POINT totals: %s" % [counts])
	t.check(true, "a probe asserts nothing")
