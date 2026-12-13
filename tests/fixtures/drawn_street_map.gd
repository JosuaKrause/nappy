class_name DrawnStreetMap
extends RefCounted
## **A full-size map of nothing but its streets, with the ground a case names drawn on it** (`StreetMap.full()`
## and what a case adds): the street trees on the tiles it lists (the authored-scene tree list,
## `CityMap.set_recipe_trees()`, which `StreetTrees` reads in place of the generator's runs), the
## precincts it lists (`CityMap.add_precinct()`, the records the generator writes), the parks it lists
## (a block of calm ground each, planned and carved as the generator's park is) and the block she
## lives on. A suite that asks what a seal, a closure or a placement does beside one pit, on one
## precinct, round one home or between two parks draws the ground it needs, and no seed has to be
## found for a city that happens to lay it. The limits of `StreetMap` hold (writing-tests, "Which
## map a test uses"): no block plans but the parks', no buildings and no alleys, so no day's
## contacts or fronts.

## The streets of a full-size map with its main road on vertical corridor `main_road`, a street tree on
## each of `trees`, a precinct on each of `precincts` (`StreetMap.full()` says how a span reads), a
## park filling each block of `parks` (calm ground: the block's whole lot is open ground, as the
## generator carves a park's) and, where `home_block` is no negative coordinate, her home on that
## block with its door notch on the block's south side.
static func drawn(main_road: int, trees: Array[Vector2i] = [], precincts: Array[Vector4i] = [],
		home_block := Vector2i(-1, -1), parks: Array[Vector2i] = []) -> CityMap:
	var map := StreetMap.full(main_road, precincts)
	map.set_recipe_trees(trees)
	for block in parks:
		var layout := BlockLayout.new()
		layout.carve_open_ground(CityMap.block_rect(block))
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.PARK))
		map.carve_block(block, layout)
		map.fill_rect(CityMap.block_rect(block), GameEnums.TileType.PARK)
	map.keep_dawn_ground()
	if not parks.is_empty():
		# Which blocks are calm is read off the plans by the day's state, as a day's dawn reads it.
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
	if home_block.x >= 0:
		var rect := CityMap.block_rect(home_block)
		map.record_home_block(home_block)
		map.lay_home(Rect2i(rect.position.x + rect.size.x / 2 - 1, rect.end.y - 2, 2, 2))
	return map
