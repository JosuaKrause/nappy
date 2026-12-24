class_name RaidVans
extends RefCounted
## **Where day 10's two riot vans stand across the street from her door** (`stand_on()`), worked out from the map alone:
## what `ResistanceHappenings` puts down once she is out of sight of it. No node.

## The furthest from her door either stands, in tiles, where a street tree or a lamp takes its place: the last of her
## street's own tiles on the side where it is longer.
const RAID_VAN_FURTHEST_TILES := 7

## **Where the two vans of `van`'s row stand across the street from her door on `map`**: `ResistanceHappenings.RAID_VAN_OFFSET_TILES` either
## side of it, or, where a van there would stand over a street tree's pit or a lamp's foot
## (`FixtureGroundRule.stands_over_a_foot()`), on the two open sidewalk tiles that take the pair the fewest tiles from
## there and leave the two clear of each other. One where the sidewalk has room for one alone, none where it has none.
static func stand_on(map: CityMap, van: EventDef) -> PackedVector2Array:
	var door := map.world_to_tile(map.doorstep_world_position())
	var street := map.lattice().across()
	var far_side := door.y - street.offset_at(door.y) + street.road_end()
	var fixtures := FixtureGroundRule.new(map)
	var may: Array[EventPlan] = []
	for along in range(-RAID_VAN_FURTHEST_TILES, RAID_VAN_FURTHEST_TILES + 1):
		var tile := Vector2i(door.x + along, far_side)
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or map.is_closed(tile):
			continue
		var plan := EventPlan.new(van, map.tile_to_world(tile))
		PlanBuilder.park_along(map, plan)
		if not fixtures.stands_over_a_foot(van, plan.placed_at(), plan.faces()):
			may.append(plan)
	var wanted := func(plan: EventPlan, side: int) -> int:
		return absi(map.world_to_tile(plan.placed_at()).x - door.x - side * ResistanceHappenings.RAID_VAN_OFFSET_TILES)
	var least := 0
	var stand := PackedVector2Array()
	for left in may:
		for right in may:
			var steps: int = wanted.call(left, -1) + wanted.call(right, 1)
			if left.placed_at().x < right.placed_at().x and (stand.is_empty() or steps < least) \
					and not left.shares_ground_with(right):
				stand = PackedVector2Array([left.placed_at(), right.placed_at()])
				least = steps
	if stand.is_empty() and not may.is_empty():
		stand.append(may[0].placed_at())
	return stand
