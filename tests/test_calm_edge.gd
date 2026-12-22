extends RefCounted
## `CalmEdge`: the cells outside a calm area that touch it, on a hand-drawn map of streets with one
## block painted park (`StreetMap`). Pure geometry over the map's tiles, so no city and no grid: what
## it holds is which ground touches a one-block park (the sidewalk along its four sides and nothing
## of the junction boxes at its corners), and where a route to it steps off at a corner.

## The park's block, and the junctions at its four corners.
const BLOCK := Vector2i(3, 3)

## How many sidewalk cells run along the side of a block between two of `streets`: one for each band of
## `RouteCells.ACROSS_A_BLOCK` tiles of its length.
static func _cells_a_side(streets: StreetSection) -> int:
	return streets.block() / RouteCells.ACROSS_A_BLOCK

## How many cells the edge of a one-block park holds: those along its four sides.
static func _edge_cells() -> int:
	return 2 * (_cells_a_side(Lattices.up()) + _cells_a_side(Lattices.across()))

static func _corners() -> Array[Vector2i]:
	return [BLOCK, BLOCK + Vector2i.RIGHT, BLOCK + Vector2i.DOWN, BLOCK + Vector2i.ONE]

func run(t: TestRunner) -> void:
	_test_the_edge_of_a_block_park_is_the_sidewalk_along_its_four_sides(t)
	_test_an_end_cell_is_beside_a_corner_box_on_each_of_its_two_streets(t)
	_test_ground_nobody_can_walk_is_no_edge(t)
	_test_the_streets_and_junctions_of_a_block_park(t)

func _park_map() -> CityMap:
	var map := StreetMap.full()
	map.fill_rect(Lattices.game().block_rect(BLOCK), GameEnums.TileType.PARK)
	return map

## Every tile of the lattice around the park, which of them touch it.
func _touching_tiles(map: CityMap, edge: CalmEdge) -> Array[Vector2i]:
	var around := Lattices.game().with_the_streets_round(Lattices.game().block_rect(BLOCK)).grow(2)
	var found: Array[Vector2i] = []
	for tile in map.rect_tiles(around):
		if edge.touches(tile):
			found.append(tile)
	return found

## **The edge of a one-block park is the sidewalk cells along its four sides** (`_edge_cells()`): both
## lanes of the sidewalk next to the grass, `_cells_a_side()` cells a street, and nothing else. No tile of a junction box is
## in it, since a box meets the block at its corner only diagonally, and neither is the far
## sidewalk, a carriageway or a building.
func _test_the_edge_of_a_block_park_is_the_sidewalk_along_its_four_sides(t: TestRunner) -> void:
	var map := _park_map()
	var rect := Lattices.game().block_rect(BLOCK)
	var edge := CalmEdge.of(map, rect)
	var cells := {}
	var in_a_box := false
	var off_the_sidewalk := false
	for tile in _touching_tiles(map, edge):
		cells[map.route_cells().cell_of(tile)] = true
		in_a_box = in_a_box or Lattices.game().junction_at(tile) != Vector2i(-1, -1)
		off_the_sidewalk = off_the_sidewalk or map.tile_at(tile) != GameEnums.TileType.SIDEWALK
	t.check(cells.size() == _edge_cells(), "the park's edge is %d cells (%d)" % [_edge_cells(), cells.size()])
	t.check(not in_a_box, "no tile of a junction box touches the park")
	t.check(not off_the_sidewalk, "only sidewalk touches it")
	var west := rect.position.x - 1
	t.check(edge.touches(Vector2i(west, rect.position.y + 3))
			and edge.touches(Vector2i(west - 1, rect.position.y + 3)),
			"both lanes of the sidewalk beside the grass touch it, the outer lane through its cell")
	t.check(not edge.touches(Vector2i(west - 4, rect.position.y + 3)),
			"the far sidewalk of that street does not")
	t.check(not edge.touches(Vector2i(west - 2, rect.position.y + 3)),
			"nor does its carriageway")
	t.check(not edge.touches(rect.position + Vector2i(3, 3)),
			"and the park's own ground is not the edge")

## **A corner's end cells are the two sidewalk cells beside its box that touch the park**, one on each
## of the two streets that meet there along the park; a junction away from the park has none.
func _test_an_end_cell_is_beside_a_corner_box_on_each_of_its_two_streets(t: TestRunner) -> void:
	var map := _park_map()
	var edge := CalmEdge.of(map, Lattices.game().block_rect(BLOCK))
	for corner in _corners():
		var cells := edge.end_cells_at(corner)
		t.check(cells.size() == 2, "the corner %s has two end cells (%d)" % [corner, cells.size()])
		var box := Lattices.game().box_rect(corner)
		for cell in cells:
			var rect := map.route_cells().rect_of(cell)
			t.check(not rect.intersects(box) and rect.grow(1).intersects(box),
					"the end cell %s at %s lies beside its box, outside it" % [rect, corner])
			t.check(edge.touches(rect.position), "and touches the park")
	t.check(edge.end_cells_at(BLOCK + Vector2i(-1, -1)).is_empty(),
			"a junction away from the park has no end cell")

## **The streets of a one-block park are the four round it, and its junctions their ends**: the four
## corners, each once, and no junction away from the park; the cells are the edge's (`_edge_cells()`).
func _test_the_streets_and_junctions_of_a_block_park(t: TestRunner) -> void:
	var map := _park_map()
	var edge := CalmEdge.of(map, Lattices.game().block_rect(BLOCK))
	var network := map.street_network()
	var expected := {}
	for side: int in [StreetNetwork.Side.NORTH, StreetNetwork.Side.SOUTH, StreetNetwork.Side.WEST,
			StreetNetwork.Side.EAST]:
		expected[network.beside_block(BLOCK, side).key()] = true
	t.check(edge.streets().size() == 4, "the park has four streets (%d)" % edge.streets().size())
	for key in edge.streets():
		t.check(expected.has(key), "the street %s runs along the park" % [key])
	var corners := {}
	for junction in edge.junctions():
		corners[junction] = true
	t.check(edge.junctions().size() == 4 and corners.size() == 4,
			"the park has four junctions, each once (%s)" % [edge.junctions()])
	for corner in _corners():
		t.check(corners.has(corner), "the corner %s is one of the park's junctions" % corner)
	t.check(edge.cells().size() == _edge_cells(), "the edge holds %d cells (%d)" % [_edge_cells(), edge.cells().size()])

## A cell whose touching tiles nobody can walk on is no part of the edge: a route cannot start there, and
## the tiles that touch the park are both lanes of all four sides but that cell's four.
func _test_ground_nobody_can_walk_is_no_edge(t: TestRunner) -> void:
	var map := _park_map()
	var rect := Lattices.game().block_rect(BLOCK)
	var cell_tiles := Rect2i(Vector2i(rect.position.x - 2, rect.position.y + 2), Vector2i(2, 2))
	map.fill_rect(cell_tiles, GameEnums.TileType.BUILDING)
	var edge := CalmEdge.of(map, rect)
	var touching := 2 * (Lattices.up().block() + Lattices.across().block()) * 2 - cell_tiles.get_area()
	t.check(not edge.touches(cell_tiles.position) and _touching_tiles(map, edge).size() == touching,
			"a cell with no walkable tile beside the grass is not in the edge")
