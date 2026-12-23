extends RefCounted
## A recipe whose city moves one street tree to the opposite curb, for the suites that ask what the move does
## (`tests/test_recipe_city_builder.gd`, `tests/test_recipe_city_drawing.gd`). Which trees stand is the city's own
## draw, so the tree is read off the recipe's city and no tile is written down.

## `recipe` with the first street tree its city may move listed in `city.tree_moves`, the move the builder accepts
## (`RecipeCityBuilder._move_street_trees()`); unchanged where no tree of the city may be moved.
static func with_a_tree_moved(recipe: Dictionary) -> Dictionary:
	var map: CityMap = RecipeCityBuilder.build(Shipped.rows(), recipe).map
	for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
		var horizontal := map.street_network().by_key(tree.street()).horizontal
		var street := map.lattice().streets(not horizontal)
		var curbs := street.curb_lanes()
		var from := tree.tile()
		var over := curbs[1] - curbs[0] if street.offset_at(from.y if horizontal else from.x) == curbs[0] \
				else curbs[0] - curbs[1]
		var to := from + (Vector2i(0, over) if horizontal else Vector2i(over, 0))
		var moved := recipe.duplicate(true)
		moved.city["tree_moves"] = [{"from": [from.x, from.y], "to": [to.x, to.y]}]
		var errors: Array[String] = RecipeCityBuilder.build(Shipped.rows(), moved).errors
		if errors.is_empty():
			return moved
	return recipe
