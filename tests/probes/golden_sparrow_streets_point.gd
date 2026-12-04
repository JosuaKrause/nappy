extends RefCounted
## Measurement probe for golden-sparrow's streets that point the way (the park signs go): on the
## city suites' 144 seeds, day 1 as the dawn plans it (the route tree grown with the tutorial route,
## the seals planned off it), whether every side street past the first block carries its seal in
## sight of its junction box, and whether at the bend exactly one arm past the one she came by is
## open (the lesson street she takes on). A seal is in sight when its body stands within a block's
## on the screen: a seal body is in sight when it stands inside the view the camera shows
## (`Tuning.VIEW_HALF_EXTENT`, 640x360 px: about 20 tiles wide and 11 tall, so a street across the
## screen reaches 10 tiles either side and one running up or down only about 5.6), read from three
## camera places: on the junction box's centre, on the box's centre led 46 px toward the street
## (`Stroller.CAMERA_LOOK_AHEAD`, which is where the camera sits once she faces the street), and on
## the far side of the box (a tile behind its centre, away from the street, no lead). A seal counts when all its bodies are in view,
## streets across the screen apart from streets up or down.
##
## Prints the counts; asserts what holds: facing the street, every seal is wholly in view.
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

## Whether `body` (world px) is inside the view of a camera centred on `camera`.
static func _in_view(camera: Vector2, body: Vector2) -> bool:
	var d := (body - camera).abs()
	return d.x <= Tuning.VIEW_HALF_EXTENT.x and d.y <= Tuning.VIEW_HALF_EXTENT.y

## The unit vector from the junction at one end toward the other end of `segment`; `at_a` says the box is the segment's `a` end.
static func _toward_street(segment: StreetNetwork.Segment, at_a: bool) -> Vector2:
	var other := segment.b if at_a else segment.a
	var here := segment.a if at_a else segment.b
	return Vector2(Vector2i((other - here).sign()))

static func _runs_vertically(segment: StreetNetwork.Segment, at_a: bool) -> bool:
	return _toward_street(segment, at_a).y != 0.0

## How many tiles `tile` is from `box` (0 inside it), the larger of the two axes.
static func _gap(box: Rect2i, tile: Vector2i) -> int:
	var dx := maxi(maxi(box.position.x - tile.x, tile.x - (box.end.x - 1)), 0)
	var dy := maxi(maxi(box.position.y - tile.y, tile.y - (box.end.y - 1)), 0)
	return maxi(dx, dy)

func run(t: TestRunner) -> void:
	var counts := {"cities": 0, "no route": 0, "mouths": 0, "mouths sealed": 0,
		"mouths sealed in sight": 0, "bends": 0, "no bend": 0, "bend with one arm open": 0,
		"bend with another count": 0}
	var seen := {}
	for direction: String in ["across", "up or down"]:
		seen[direction] = {"seals": 0, "on the box": 0, "facing the street": 0,
				"from the far sidewalk": 0}
	for seed_value in _seeds():
		var map := CityGenerator.generate(seed_value)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		counts["cities"] += 1
		var route := TutorialRoute.on(map, map.tutorial_ground().first_walk())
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
			var bodies := 0
			var in_view := {"on the box": true, "facing the street": true, "from the far sidewalk": true}
			var axis := "up or down" if _runs_vertically(segment, bool(mouth[1])) else "across"
			var toward := _toward_street(segment, bool(mouth[1]))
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
				var body := plan.body_at()
				var centre := Vector2(box.get_center() ) * float(Tuning.TILE_SIZE)
				var far_side := centre - toward * float(Tuning.TILE_SIZE)
				var lead := Vector2(toward.x, toward.y * Stroller.OBLIQUE_Y) * Stroller.CAMERA_LOOK_AHEAD
				in_view["on the box"] = bool(in_view["on the box"]) and _in_view(centre, body)
				in_view["facing the street"] = bool(in_view["facing the street"]) \
						and _in_view(centre + lead, body)
				in_view["from the far sidewalk"] = bool(in_view["from the far sidewalk"]) \
						and _in_view(far_side, body)
			if bodies > 0:
				seen[axis]["seals"] += 1
				for reading: String in in_view:
					if bool(in_view[reading]):
						seen[axis][reading] += 1
			if bodies > 0 and bool(in_view["facing the street"]):
				counts["mouths sealed in sight"] += 1
			else:
				print("STREETS_POINT seed %d: the seal of %s at %s is not wholly in view facing the street (%d bodies)" % [
						seed_value, segment.key(), junction, bodies])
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
	print("STREETS_POINT seals wholly in view, by street direction: %s" % [seen])
	for axis: String in seen:
		var row: Dictionary = seen[axis]
		t.check(row["seals"] > 0 and row["facing the street"] == row["seals"],
				"facing the street, every seal of a street %s is in view (%d of %d)" % [
				axis, row["facing the street"], row["seals"]])
	print("STREETS_POINT totals: %s" % [counts])
