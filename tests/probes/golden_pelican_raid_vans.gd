extends RefCounted
## Measurement probe: **where the raid's two vans may stand across from her door** (`ResistanceHappenings.raid_vans_on()`)
## in `CITIES` cities. Prints, for each city, the tiles the two stand on counted from her door, and under them a line of
## the far sidewalk: `.` a tile the van can stand on, `x` one where it would stand in a tree's pit or on a lamp's foot, `-`
## one that is no open sidewalk. Not a suite: it runs by name:
##
##     tools/test.sh probes/golden_pelican_raid_vans.gd

const CITIES := 40
const BASE := 730001
const STEP := 6151

func run(t: TestRunner) -> void:
	var van := Shipped.rows().by_id("night_raid")
	var stand_in_all := 0
	for i in CITIES:
		var map := CityGenerator.generate(BASE + i * STEP, Lattices.game())
		var rule := FixtureGroundRule.new(map)
		var door := map.world_to_tile(map.doorstep_world_position())
		var street := map.lattice().across()
		var far_side := door.y - street.offset_at(door.y) + street.road_end()
		var stands: Array[int] = []
		for at in ResistanceHappenings.raid_vans_on(map, van):
			stands.append(map.world_to_tile(at).x - door.x)
		stand_in_all += stands.size()
		var line := ""
		for x in range(-9, 10):
			var tile := Vector2i(door.x + x, far_side)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or map.is_closed(tile):
				line += "-"
			else:
				line += "x" if rule.stands_over_a_foot(van, map.tile_to_world(tile), Vector2.RIGHT) else "."
		print("ZV %d %s %s %s" % [BASE + i * STEP, "" if stands.size() == 2 else "ONE", stands, line])
	print("ZV vans %d of %d" % [stand_in_all, 2 * CITIES])
	t.check(true, "ran")
