class_name DrawnStreetMap
extends RefCounted
## **A full-size map of nothing but its streets, with the ground a case names drawn on it**: the
## street trees on the tiles it lists (the authored-scene tree list, `CityMap.set_recipe_trees()`,
## which `StreetTrees` reads in place of the generator's runs) or the pedestrian precincts it lists
## (`CityMap.add_precinct()`, the records the generator writes). A suite that asks what a seal, a
## closure or a placement does beside one pit or on one precinct draws the ground it needs, and no
## seed has to be found for a city that happens to lay it. The limits of `StreetMap` hold
## (writing-tests, "Which map a test uses"): no home, no calm ground, no block plans.

## The streets of a full-size map with its main road on vertical corridor `main_road`, and a street
## tree on each of `tiles`.
static func with_trees(main_road: int, tiles: Array[Vector2i]) -> CityMap:
	var map := StreetMap.full(main_road)
	map.set_recipe_trees(tiles)
	map.keep_dawn_ground()
	return map

## The streets of a full-size map with its main road on vertical corridor `main_road`, painted as the
## generator paints them round the precincts `spans`, each `(axis, corridor, first block, last block)`
## with axis 0 for a horizontal street and 1 for a vertical one.
static func with_precincts(main_road: int, spans: Array[Vector4i]) -> CityMap:
	var map := CityMap.new()
	map.lay_main_road(main_road)
	for span in spans:
		map.add_precinct(span)
	map.index_posts()
	StreetLayout.lay(map)
	return map
