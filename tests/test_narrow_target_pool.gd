extends RefCounted
## `NarrowTargetPool`, the tiles a day's narrow task may put its contact on: on the day of the door,
## the middle of each of today's region-wall doors **less a door on a street along the home block**,
## which the day's planning and the director both leave out (`CityMap.is_held_at()` and
## `is_on_home_block()` keep the home block clear of anything placed on it).
##
## A bare `CityMap` with its home block recorded and a region plan with two doors handed in, one on
## the street along the home block's north side and one far from it: the pool is the far door's middle.

const HOME_BLOCK := Vector2i(2, 2)
const FAR_STREET := Vector3i(6, 6, 0)

func run(t: TestRunner) -> void:
	_test_a_door_on_a_street_along_the_home_block_is_not_in_the_pool(t)
	_test_no_region_plan_has_no_door_to_stand_at(t)

func _map() -> CityMap:
	var map := CityMap.new(Lattices.game())
	map.record_home_block(HOME_BLOCK)
	return map

func _test_a_door_on_a_street_along_the_home_block_is_not_in_the_pool(t: TestRunner) -> void:
	var map := _map()
	var network := map.street_network()
	var beside_home := network.by_key(Vector3i(HOME_BLOCK.x, HOME_BLOCK.y, 0))
	var far := network.by_key(FAR_STREET)
	var plan := RegionPlan.new()
	plan.add_door(beside_home)
	plan.add_door(far)
	var tiles := NarrowTargetPool.tiles(ResistanceSteps.narrow_target_on(9), map, plan)
	var middle := far.tile_rect().position + far.tile_rect().size / 2
	var expected: Array[Vector2i] = [middle]
	t.check(tiles == expected,
			"the pool is the far door's middle tile and not the home block's door's (%s)" % [tiles])

func _test_no_region_plan_has_no_door_to_stand_at(t: TestRunner) -> void:
	t.check(NarrowTargetPool.tiles(ResistanceSteps.narrow_target_on(9), _map(), null).is_empty(),
			"a day with no region plan has no door tile")
