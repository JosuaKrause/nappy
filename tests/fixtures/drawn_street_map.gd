class_name DrawnStreetMap
extends RefCounted
## **A full-size map of nothing but its streets, with the ground a case names drawn on it** (`StreetMap.full()`
## and what a case adds): the street trees on the tiles it lists (the authored-scene tree list,
## `CityMap.set_recipe_trees()`, which `StreetTrees` reads in place of the generator's runs), the
## precincts it lists (`CityMap.add_precinct()`, the records the generator writes) and the block she
## lives on. A suite that asks what a seal, a closure or a placement does beside one pit, on one
## precinct or round one home draws the ground it needs, and no seed has to be found for a city that
## happens to lay it. The limits of `StreetMap` hold (writing-tests, "Which map a test uses"): no calm
## ground and no block plans.

## The streets of a full-size map with its main road on vertical corridor `main_road`, a street tree on
## each of `trees`, a precinct on each of `precincts` (`StreetMap.full()` says how a span reads) and,
## where `home_block` is no negative coordinate, her home on that block with its door notch on the
## block's south side.
static func drawn(main_road: int, trees: Array[Vector2i] = [], precincts: Array[Vector4i] = [],
		home_block := Vector2i(-1, -1)) -> CityMap:
	var map := StreetMap.full(main_road, precincts)
	map.set_recipe_trees(trees)
	map.keep_dawn_ground()
	if home_block.x >= 0:
		var rect := CityMap.block_rect(home_block)
		map.record_home_block(home_block)
		map.lay_home(Rect2i(rect.position.x + rect.size.x / 2 - 1, rect.end.y - 2, 2, 2))
	return map
