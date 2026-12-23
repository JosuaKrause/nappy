extends RefCounted
## `FixtureGroundRule`: no body that stands still stands over the foot of a crossing's lamp, on a hand-drawn
## map of nothing but its streets with its lamps laid (`StreetMap.full()`). Day 10's riot van is refused on the
## tile beside the lamp's that its 44 px reach from and allowed further off; the protest and the firefight,
## people standing in ranks, are allowed over it, and so are a car that drives past and a row with no body. The
## rows are the shipped ones, since which of them the rule asks is what is held. The raid's vans are asked on generated
## cities, since where a tree and a lamp stand across from her door is the generator's.
##
## What a generated city's whole day does is `tests/test_events_placement.gd`'s.

const NONE: Array[EventPlan] = []

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.lay_fixtures()
	var rule := FixtureGroundRule.new(map)
	var lamp := map.fixtures().of_kind(Fixture.Kind.STREET_LAMP)[40]
	var beside := lamp.tile() + Vector2i(1, 0)
	var off := lamp.tile() + Vector2i(3, 0)
	var asked: Array[Array] = [
		["night_raid", beside, false], ["night_raid", off, true],
		["protest", lamp.tile(), true], ["firefight", lamp.tile(), true]]
	for of_it in asked:
		var id: String = of_it[0]
		var tile: Vector2i = of_it[1]
		var plan := EventPlan.new(Shipped.rows().by_id(id), map.tile_to_world(tile))
		t.check(rule.allows(plan, tile, NONE, NONE) == of_it[2],
				"'%s' %s tiles from the lamp's is allowed: %s" % [id, tile - lamp.tile(), of_it[2]])
	var here := map.tile_to_world(lamp.tile())
	var past := EventPlan.new(Shipped.rows().by_id("night_raid"), here,
			PackedVector2Array([here, here + Vector2(320, 0)]))
	t.check(rule.allows(past, lamp.tile(), NONE, NONE), "a body on its way past is allowed")
	var bodiless := Shipped.rows().by_id("pigeon_flock")
	t.check(not bodiless.has_a_body() and rule.allows(EventPlan.new(bodiless, here), lamp.tile(), NONE, NONE),
			"and a row with no body")
	var bare := FixtureGroundRule.new(CityMap.new(Lattices.game()))
	t.check(bare.allows(EventPlan.new(Shipped.rows().by_id("night_raid"), here), lamp.tile(), NONE, NONE),
			"on a map with no lamp the rule refuses nothing")
	_test_the_raids_vans_step_clear_of_what_stands_at_their_places(t)
	t.check(not rule.reads_the_plans(), "the rule is about the ground alone and reads no plan")
	var ranks: Array[String] = []
	for row in CatalogueRows.every():
		if row.stands_in_ranks():
			ranks.append(row.id())
	ranks.sort()
	t.check(ranks == (["firefight", "protest"] as Array[String]), "two rows stand in ranks: %s" % [ranks])

## The raid's two vans (`ResistanceHappenings.raid_vans_on()`) stand over no lamp's foot and in no tree's pit across from
## her door, whichever tile of her street the door is on: one steps along where its own place is taken, and stays clear of
## the other.
func _test_the_raids_vans_step_clear_of_what_stands_at_their_places(t: TestRunner) -> void:
	var van := Shipped.rows().by_id("night_raid")
	var stepped := 0
	for seed_value: int in [730001, 791511, 785360, 816115]:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var rule := FixtureGroundRule.new(map)
		var door := map.world_to_tile(map.doorstep_world_position())
		var stand := ResistanceHappenings.raid_vans_on(map, van)
		t.check(stand.size() == 2, "seed %d: both vans stand (%s)" % [seed_value, stand])
		for at in stand:
			t.check(not rule.stands_over_a_foot(van, at, PlanBuilder.unplanned_heading(map, van, at)),
					"seed %d: the van at %s stands over nothing" % [seed_value, map.world_to_tile(at)])
			if absi(map.world_to_tile(at).x - door.x) != ResistanceHappenings.RAID_VAN_OFFSET_TILES:
				stepped += 1
		t.check(stand.size() < 2 or not EventPlan.new(van, stand[0]).shares_ground_with(EventPlan.new(van, stand[1])),
				"seed %d: and they stand clear of each other" % seed_value)
	t.check(stepped > 0, "and some stepped along to do so (%d)" % stepped)
