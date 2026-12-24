extends RefCounted
## Measurement probe: **which bodies of a day stand inside another**, on `CITIES` cities of `PlacementProbeDay` and the
## days of `DAYS`. Two bodies are compared as they stand on the map (`BodyStance.of_plan()`), a vehicle by the footprint of
## its model without the strip hidden behind it, and each taken `SPARE` px smaller. Prints:
##
## - `ZO day city row at tile IN row at tile, px between the middles` for a pair one of which is a parked vehicle, and
##   whether either is a fixed part of the city (a seal, a wall, a door, a mast);
## - `ZW` for a walk that sets out or turns inside a parked vehicle;
## - `ZP` for a vehicle that stands in a tree's pit or on a fixture's foot;
## - `ZR day row count`: how many of each row stand;
## - `ZS`: the sums, pairs of vehicles first.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/golden_pelican_bodies_in_bodies.gd

const CITIES := 16
const DAYS: Array[int] = [2, 5, 9, 13]
const SPARE := 1.0

func run(t: TestRunner) -> void:
	var vehicles := 0
	var others := 0
	var walks := 0
	var fixtures := 0
	var days_with_two := 0
	for day in DAYS:
		var rows := {}
		for i in CITIES:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, day < 3)
			var map := the_day.map
			var plans := the_day.placements()
			for standing in the_day.standing():
				if not plans.has(standing):
					plans.append(standing)
			var had := vehicles
			for a in plans.size():
				var one := plans[a]
				if not one.is_placed():
					continue
				rows[one.row_id()] = int(rows.get(one.row_id(), 0)) + 1
				if not one.stands_on_its_ground():
					continue
				var ground := _footprint(map, one).grow(-SPARE)
				if map.fixtures().has_a_pit_under(BodyStance.of_plan(map, one).parked_ground()) or map.fixtures().has_a_foot_under(
						BodyStance.of_plan(map, one).pieces()):
					fixtures += 1
					print("ZP %d %d %s at %s" % [day, i, one.row_id(), map.world_to_tile(one.placed_at())])
				for b in plans.size():
					var other := plans[b]
					if a == b or not other.is_placed() or (other.stands_on_its_ground() and b < a):
						continue
					if not other.stands_still():
						for point in other.walks():
							if ground.has_point(point):
								walks += 1
								print("ZW %d %d %s at %s in %s at %s" % [day, i, other.row_id(), map.world_to_tile(point),
										one.row_id(), map.world_to_tile(one.placed_at())])
								break
						continue
					if not _stands_in(map, ground, other):
						continue
					if other.stands_on_its_ground():
						vehicles += 1
					else:
						others += 1
					print("ZO %d %d %s at %s IN %s at %s, %d px%s" % [day, i, one.row_id(), map.world_to_tile(one.placed_at()),
							other.row_id(), map.world_to_tile(other.placed_at()),
							roundi(one.placed_at().distance_to(other.placed_at())),
							" (%s, %s)" % ["fixed" if one.is_a_fixed_part() else "drawn",
							"fixed" if other.is_a_fixed_part() else "drawn"]])
			if vehicles > had:
				days_with_two += 1
			the_day.city.free()
		var keys := rows.keys()
		keys.sort()
		for key: String in keys:
			print("ZR %d %s %d" % [day, key, rows[key]])
	print("ZS vehicle in vehicle %d on %d days, vehicle in another body %d, walks %d, fixtures %d" % [vehicles, days_with_two,
			others, walks, fixtures])
	t.check(true, "ran")

## The ground a parked vehicle covers, without the strip hidden behind it.
func _footprint(map: CityMap, van: EventPlan) -> Rect2:
	var runs_up := map.corridor_offsets(map.world_to_tile(van.placed_at())).x >= 0
	var half := VehicleFootprint.of(van.row().body().vehicles()[0]).shape(runs_up).rect_half_extents()
	if runs_up:
		half = Vector2(half.y, half.x)
	return Rect2(BodyStance.of_plan(map, van).center() - half, half * 2.0)

## Whether a piece of `other` reaches into `ground`.
func _stands_in(map: CityMap, ground: Rect2, other: EventPlan) -> bool:
	if other.stands_on_its_ground():
		return _footprint(map, other).grow(-SPARE).intersects(ground)
	for piece in BodyStance.of_plan(map, other).pieces():
		var shape := piece.ground_shape()
		if shape.is_rect():
			var half := shape.rect_half_extents()
			if absf(piece.axis().y) > absf(piece.axis().x):
				half = Vector2(half.y, half.x)
			if Rect2(piece.center() - half, half * 2.0).grow(-SPARE).intersects(ground):
				return true
			continue
		var steps := ceili(shape.spine_half_length()) + 1
		for i in range(-steps, steps + 1):
			var at := piece.center() + piece.axis() * shape.spine_half_length() * i / float(steps)
			if at.distance_to(at.clamp(ground.position, ground.end)) < shape.rounding_radius() - SPARE:
				return true
	return false
