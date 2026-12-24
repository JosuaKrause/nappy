extends RefCounted
## `GroundAheadRule`, and the way `PlanBuilder` faces the row it asks about: the leaves of the man with the leaf blower lie
## on the sidewalk he stands on and in nobody's place, on a hand-drawn map of nothing but its streets with its fixtures laid
## (`StreetMap.full()`).

const NONE: Array[EventPlan] = []

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.lay_fixtures()
	var corner := Lattices.game().box_origin(Vector2i.ONE * 2)
	var box := Lattices.game().box_size()
	_test_his_leaves_lie_on_the_sidewalk_he_stands_on(t, map, corner, box)
	_test_nobody_has_his_place_in_them(t, map, corner + Vector2i(0, box.y + 4))
	_test_what_has_nothing_ahead_of_it_is_not_asked(t, map, corner)

func _blower(map: CityMap, tile: Vector2i) -> EventPlan:
	return GamePlanBuilder.over(map).build(Shipped.rows().by_id("leaf_blower"), tile, RandomNumberGenerator.new())

## From either tile of each of the four sidewalks a street has, and from a corner, the leaves lie along his street, from the
## middle of the sidewalk, and neither on the road nor in a wall.
func _test_his_leaves_lie_on_the_sidewalk_he_stands_on(t: TestRunner, map: CityMap, corner: Vector2i, box: Vector2i) -> void:
	var rule := GroundAheadRule.new(map)
	var stands: Array[Array] = [
			["west", Vector2i(0, box.y + 4), Vector2i(1, box.y + 4)],
			["east", Vector2i(box.x - 1, box.y + 4), Vector2i(box.x - 2, box.y + 4)],
			["north", Vector2i(box.x + 4, 0), Vector2i(box.x + 4, 1)],
			["south", Vector2i(box.x + 4, box.y - 1), Vector2i(box.x + 4, box.y - 2)],
			["corner's", Vector2i(0, 0), Vector2i(box.x - 1, box.y - 1)]]
	for on in stands:
		for at: Vector2i in [on[1], on[2]]:
			var tile := corner + at
			var plan := _blower(map, tile)
			if not rule.allows(plan, tile, NONE, NONE):
				t.check(false, "the %s sidewalk at %s has ground for his leaves" % [on[0], at])
				continue
			var ground := BodyStance.of_plan(map, plan).ground_ahead()
			var off := 0
			for x in range(floori(ground.position.x), ceili(ground.end.x), 3):
				for y in range(floori(ground.position.y), ceili(ground.end.y), 3):
					off += 1 if map.tile_at(map.world_to_tile(Vector2(x, y))) != GameEnums.TileType.SIDEWALK else 0
			t.check(off == 0, "on the %s sidewalk at %s they lie on it alone, facing %s (%d places off it)"
					% [on[0], at, plan.faces(), off])

## What stands still with its place in his leaves is refused, and he is where somebody already stands there; who walks
## through them is not, nor who stands behind him.
func _test_nobody_has_his_place_in_them(t: TestRunner, map: CityMap, tile: Vector2i) -> void:
	var rule := GroundAheadRule.new(map)
	var his := _blower(map, tile)
	var ahead := map.world_to_tile(his.body_at() + his.faces() * 40.0)
	var behind := map.world_to_tile(his.body_at() - his.faces() * 80.0)
	var busker := Shipped.rows().by_id("busker")
	var in_them := EventPlan.new(busker, map.tile_to_world(ahead))
	var clear := EventPlan.new(busker, map.tile_to_world(behind))
	var past := EventPlan.new(Shipped.rows().by_id("homeless_yeller"), map.tile_to_world(ahead),
			PackedVector2Array([map.tile_to_world(ahead), map.tile_to_world(behind)]))
	for announced: bool in [false, true]:
		var about_him: Array[EventPlan] = [his]
		if announced:
			rule.reads_among(about_him)
		t.check(not rule.allows(in_them, ahead, about_him, about_him), "nobody is stood in his leaves")
		t.check(rule.allows(clear, behind, about_him, about_him), "somebody is behind him")
		t.check(rule.allows(past, ahead, about_him, about_him), "and somebody walks through them")
	t.check(not rule.allows(his, tile, [in_them] as Array[EventPlan], [in_them] as Array[EventPlan]),
			"he is not stood where somebody has his place in them")
	t.check(rule.allows(his, tile, [clear] as Array[EventPlan], [clear] as Array[EventPlan]), "and is beside somebody behind him")

func _test_what_has_nothing_ahead_of_it_is_not_asked(t: TestRunner, map: CityMap, corner: Vector2i) -> void:
	var in_the_road := EventPlan.new(Shipped.rows().by_id("busker"), map.tile_to_world(corner + Vector2i(2, 2)))
	t.check(GroundAheadRule.new(map).allows(in_the_road, corner + Vector2i(2, 2), NONE, NONE), "a row with nothing ahead of it is allowed anywhere")
