extends RefCounted
## `CalmEdge`: the cells outside a calm area that touch it, on a hand-drawn map of streets with one
## block painted park (`StreetMap`). Pure geometry over the map's tiles, so no city and no grid: what
## it holds is which ground touches a one-block park (the sidewalk along its four sides and nothing
## of the junction boxes at its corners), where its ways in are, and where a route to it ends at a
## junction, for an open park, a court and parks that are shut along their sides but for a few gaps.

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
	_test_an_open_park_has_one_way_in_its_whole_edge(t)
	_test_a_court_is_entered_at_its_archway(t)
	_test_a_court_of_four_blocks_ends_no_route_at_the_junction_it_took_in(t)
	_test_a_court_opening_into_a_junction_box_ends_a_route_there_if_it_has_a_street(t)
	_test_a_park_with_two_ways_in(t)
	_test_a_park_with_four_ways_in(t)
	_test_a_long_park_with_a_way_in_where_a_street_ends_against_it(t)
	_test_the_edge_is_the_same_whatever_the_block_is_today(t)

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

# ------------------------------------------------------------------ the ways in ---
# What stands along a park's sides here is the footing of a statue, the one solid thing the game stands
# on calm ground (`CityMap.index_posts()`), laid in a ring on the park's outermost tiles.

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## The one-tile strip of `rect` along the side `out` faces.
static func _side(rect: Rect2i, out: Vector2i) -> Rect2i:
	var from := rect.position
	if out == Vector2i.RIGHT:
		from.x = rect.end.x - 1
	elif out == Vector2i.DOWN:
		from.y = rect.end.y - 1
	return Rect2i(from, Vector2i(rect.size.x, 1) if out.y != 0 else Vector2i(1, rect.size.y))

## The tiles of `rect`'s side `out` across from the sidewalk cell that holds its middle: a gap one
## cell wide.
static func _middle_of(map: CityMap, rect: Rect2i, out: Vector2i) -> Rect2i:
	var side := _side(rect, out)
	var cell := map.route_cells().rect_of(map.route_cells().cell_of(side.get_center() + out))
	if out.y != 0:
		return Rect2i(cell.position.x, side.position.y, cell.size.x, 1)
	return Rect2i(side.position.x, cell.position.y, 1, cell.size.y)

## Shuts `rect`'s sides on `map` but for a gap in the middle of each side in `gaps`.
static func _shut_the_sides(map: CityMap, rect: Rect2i, gaps: Array[Vector2i]) -> void:
	var solid: Array[Rect2i] = []
	for out in SIDES:
		var side := _side(rect, out)
		if not gaps.has(out):
			solid.append(side)
			continue
		var gap := _middle_of(map, rect, out)
		if out.y != 0:
			solid.append(Rect2i(side.position, Vector2i(gap.position.x - side.position.x, 1)))
			solid.append(Rect2i(gap.end.x, side.position.y, side.end.x - gap.end.x, 1))
		else:
			solid.append(Rect2i(side.position, Vector2i(1, gap.position.y - side.position.y)))
			solid.append(Rect2i(side.position.x, gap.end.y, 1, side.end.y - gap.end.y))
	for i in solid.size():
		var layout := BlockLayout.new()
		layout.carve_monument(solid[i], BlockLayout.Monument.STATUE)
		map.carve_block(Vector2i(i, 0), layout)
	map.index_posts()

static func _openings(edge: CalmEdge) -> Array[CalmEdge.Opening]:
	var found: Array[CalmEdge.Opening] = []
	for way in edge.ways_in():
		for out in SIDES:
			found.append_array(way.openings_on(out))
	return found

## The cell in front of `gap`, a gap in the side `out` faces.
static func _threshold(map: CityMap, gap: Rect2i, out: Vector2i) -> Vector2i:
	return map.route_cells().cell_of(gap.position + out)

## **An open park has one way in, its whole edge**: each side open from corner to corner, and the way in
## going on round all four.
func _test_an_open_park_has_one_way_in_its_whole_edge(t: TestRunner) -> void:
	var rect := Lattices.game().block_rect(BLOCK)
	var edge := CalmEdge.of(_park_map(), rect)
	t.check(edge.ways_in().size() == 1, "an open park has one way in (%d)" % edge.ways_in().size())
	var openings := _openings(edge)
	t.check(openings.size() == 4, "along its four sides (%d)" % openings.size())
	for opening in openings:
		t.check(opening.strip() == _side(rect, opening.outward()) and opening.start_turns_a_corner()
				and opening.end_turns_a_corner(),
				"the side %s is open from corner to corner and goes on round both" % opening.outward())

## **A court is entered at its archway and nowhere else**: one way in as wide as the archway, turning no
## corner; it is on no street, so no junction is an end of a route to it.
func _test_a_court_is_entered_at_its_archway(t: TestRunner) -> void:
	var map := StreetMap.full()
	var block := Lattices.game().block_rect(BLOCK)
	var court := block.grow(-3)
	var archway := Rect2i(court.position.x + 1, court.end.y, 2, block.end.y - court.end.y)
	map.fill_rect(court, GameEnums.TileType.COURTYARD)
	map.fill_rect(archway, GameEnums.TileType.ALLEY)
	var edge := CalmEdge.of(map, court)
	var openings := _openings(edge)
	t.check(edge.ways_in().size() == 1 and openings.size() == 1, "a court has one way in (%d)" % openings.size())
	t.check(openings[0].outward() == Vector2i.DOWN
			and openings[0].strip() == Rect2i(archway.position + Vector2i.UP, Vector2i(2, 1))
			and not openings[0].start_turns_a_corner() and not openings[0].end_turns_a_corner(),
			"where its archway lands (%s)" % openings[0].strip())
	t.check(edge.frontage() == ([archway.position, archway.position + Vector2i.RIGHT] as Array[Vector2i]),
			"the ground that touches it is the archway's (%s)" % [edge.frontage()])
	t.check(edge.streets().is_empty(), "no street runs along it")
	for corner in _corners():
		t.check(edge.end_cells_at(corner).is_empty(), "no route to it ends at the junction %s" % corner)

## A court in a lot of four blocks, whose own streets the lot took in, two tiles in from the lot's north-west
## corner and ending at `court_end`, with its archway two tiles wide going south from `from_x` to the lot's
## edge.
func _court_of_four_blocks(court_end: Vector2i, from_x: int) -> Array:
	var map := StreetMap.full()
	var lot := Lattices.game().blocks_rect(Rect2i(BLOCK, Vector2i(2, 2)))
	map.fill_rect(lot, GameEnums.TileType.BUILDING)
	var network := map.street_network()
	for absorbed: StreetNetwork.Segment in [network.beside_block(BLOCK, StreetNetwork.Side.SOUTH),
			network.beside_block(BLOCK, StreetNetwork.Side.EAST),
			network.beside_block(BLOCK + Vector2i.ONE, StreetNetwork.Side.NORTH),
			network.beside_block(BLOCK + Vector2i.ONE, StreetNetwork.Side.WEST)]:
		map.mark_street_absent(absorbed.key())
	var court := Rect2i(lot.position + Vector2i.ONE * 2, Vector2i.ZERO)
	court.end = court_end
	map.fill_rect(court, GameEnums.TileType.COURTYARD)
	var archway := Rect2i(from_x, court.end.y, 2, lot.end.y - court.end.y)
	map.fill_rect(archway, GameEnums.TileType.ALLEY)
	return [map, CalmEdge.of(map, court), court]

## **The junction in the middle of a court's lot is one the city does not have**, since the lot took in its four
## streets, so no route ends there: neither where the archway starts in its box, so that it is one of the
## court's junctions, nor where the archway starts far along the same side, away from the box.
func _test_a_court_of_four_blocks_ends_no_route_at_the_junction_it_took_in(t: TestRunner) -> void:
	var middle := BLOCK + Vector2i.ONE
	var box := Lattices.game().box_rect(middle)
	var far := Lattices.game().block_rect(BLOCK).position.x + 2
	for from_x: int in [box.position.x, far]:
		var drawn := _court_of_four_blocks(box.get_center(), from_x)
		var map: CityMap = drawn[0]
		var edge: CalmEdge = drawn[1]
		var in_the_box := from_x == box.position.x
		t.check(not edge.frontage().is_empty() and edge.streets().is_empty()
				and edge.junctions().has(middle) == in_the_box,
				"a court on no street, its archway %s the middle junction's box"
				% ("in" if in_the_box else "away from"))
		for junction: Vector2i in [middle, BLOCK, BLOCK + Vector2i(2, 2)]:
			t.check(edge.end_cells_at(junction).is_empty(), "no route to it ends at the junction %s (%s)"
					% [junction, edge.end_cells_at(junction)])
		t.check(map.street_network().at_junction(middle).all(func(street: StreetNetwork.Segment) -> bool:
			return not map.has_street(street.key())), "the city has no street at %s" % middle)

## **An archway that opens straight into the box of a junction on the lot's rim** touches no cell of the box and
## runs along no street, so the junction is none of the court's; a route that comes to it still ends on the
## archway's cell, and not where the junction has no street.
func _test_a_court_opening_into_a_junction_box_ends_a_route_there_if_it_has_a_street(t: TestRunner) -> void:
	var junction := BLOCK + Vector2i(1, 2)
	var box := Lattices.game().box_rect(junction)
	var court_end := Lattices.game().blocks_rect(Rect2i(BLOCK, Vector2i(2, 2))).end - Vector2i.ONE * 2
	var drawn := _court_of_four_blocks(court_end, box.position.x)
	var map: CityMap = drawn[0]
	var edge: CalmEdge = drawn[1]
	var archway_cell := map.route_cells().cell_of(Vector2i(box.position.x, court_end.y))
	t.check(edge.streets().is_empty() and not edge.junctions().has(junction)
			and map.route_cells().rect_of(archway_cell).grow(1).intersects(box),
			"a court on no street, its archway beside the box of a junction that is none of its own")
	t.check(edge.end_cells_at(junction) == ([archway_cell] as Array[Vector2i]),
			"a route that comes to %s ends at the archway (%s)" % [junction, edge.end_cells_at(junction)])
	for street in map.street_network().at_junction(junction):
		map.mark_street_absent(street.key())
	var cut_off := CalmEdge.of(map, drawn[2] as Rect2i)
	t.check(cut_off.end_cells_at(junction).is_empty(), "and with no street there, no route ends at it (%s)"
			% [cut_off.end_cells_at(junction)])

## **A park with a way in on two sides that meet.** Its edge is what an open park's is, so every other route
## keeps off the same streets. A route ends in front of a way in: at the corner between them either one, at the
## corner at the far end of one of those sides that one, and at the corner across the park none.
func _test_a_park_with_two_ways_in(t: TestRunner) -> void:
	var map := _park_map()
	var rect := Lattices.game().block_rect(BLOCK)
	_shut_the_sides(map, rect, [Vector2i.UP, Vector2i.LEFT])
	var edge := CalmEdge.of(map, rect)
	var open := CalmEdge.of(_park_map(), rect)
	t.check(edge.cells() == open.cells() and edge.streets() == open.streets()
			and edge.junctions() == open.junctions(), "its edge is an open park's")
	t.check(edge.ways_in().size() == 2, "it has two ways in (%d)" % edge.ways_in().size())
	var gaps := {Vector2i.UP: _middle_of(map, rect, Vector2i.UP), Vector2i.LEFT: _middle_of(map, rect, Vector2i.LEFT)}
	for opening in _openings(edge):
		t.check(opening.strip() == gaps.get(opening.outward()) and not opening.start_turns_a_corner()
				and not opening.end_turns_a_corner(), "one is the gap in the side %s (%s)"
				% [opening.outward(), opening.strip()])
	var north := _threshold(map, gaps[Vector2i.UP] as Rect2i, Vector2i.UP)
	var west := _threshold(map, gaps[Vector2i.LEFT] as Rect2i, Vector2i.LEFT)
	t.check(edge.end_cells_at(BLOCK) == ([north, west] as Array[Vector2i]),
			"at the corner between them a route ends at either (%s)" % [edge.end_cells_at(BLOCK)])
	t.check(edge.end_cells_at(BLOCK + Vector2i.RIGHT) == ([north] as Array[Vector2i]),
			"at the north side's other corner at the north one")
	t.check(edge.end_cells_at(BLOCK + Vector2i.DOWN) == ([west] as Array[Vector2i]),
			"at the west side's other corner at the west one")
	t.check(edge.end_cells_at(BLOCK + Vector2i.ONE).is_empty(), "and at the corner across the park nowhere")

## **A park with a way in on every side**: a route ends at one of two at each of its corners.
func _test_a_park_with_four_ways_in(t: TestRunner) -> void:
	var map := _park_map()
	_shut_the_sides(map, Lattices.game().block_rect(BLOCK), SIDES)
	var edge := CalmEdge.of(map, Lattices.game().block_rect(BLOCK))
	t.check(edge.ways_in().size() == 4, "it has four ways in (%d)" % edge.ways_in().size())
	for corner in _corners():
		t.check(edge.end_cells_at(corner).size() == 2, "a route ends at one of two at the corner %s" % corner)

## **A park of two blocks with a way in where the street between them ends against it**, on its south side: a
## route down that street ends in the junction it comes to, and one that comes to a corner of that side
## ends at the same way in.
func _test_a_long_park_with_a_way_in_where_a_street_ends_against_it(t: TestRunner) -> void:
	var map := StreetMap.full()
	var rect := Lattices.game().blocks_rect(Rect2i(BLOCK, Vector2i(2, 1)))
	map.fill_rect(rect, GameEnums.TileType.PARK)
	map.mark_street_absent(Vector3i(BLOCK.x + 1, BLOCK.y, 1))
	_shut_the_sides(map, rect, [Vector2i.DOWN])
	var edge := CalmEdge.of(map, rect)
	t.check(edge.ways_in().size() == 1, "it has one way in (%d)" % edge.ways_in().size())
	var threshold := _threshold(map, _middle_of(map, rect, Vector2i.DOWN), Vector2i.DOWN)
	var against_it := BLOCK + Vector2i.ONE
	t.check(Lattices.game().box_rect(against_it).intersects(map.route_cells().rect_of(threshold)),
			"the way in is in front of the junction where the street ends")
	for junction: Vector2i in [against_it, BLOCK + Vector2i.DOWN, BLOCK + Vector2i(2, 1)]:
		t.check(edge.end_cells_at(junction) == ([threshold] as Array[Vector2i]),
				"a route that comes to %s ends at it (%s)" % [junction, edge.end_cells_at(junction)])
	t.check(edge.end_cells_at(BLOCK).is_empty(), "and one that comes to the north side ends nowhere")

## **The edge is the same whatever the block is that day**: the regime's ground in place of the park's changes no way in
## and no cell, so the map hands one edge out for the whole run.
func _test_the_edge_is_the_same_whatever_the_block_is_today(t: TestRunner) -> void:
	var map := _park_map()
	var rect := Lattices.game().block_rect(BLOCK)
	_shut_the_sides(map, rect, [Vector2i.UP, Vector2i.LEFT])
	var calm := CalmEdge.of(map, rect)
	map.fill_rect(rect, CityMap.open_tile_for(GameEnums.BlockPurpose.REQUISITIONED))
	var taken := CalmEdge.of(map, rect)
	t.check(taken.cells() == calm.cells() and taken.frontage() == calm.frontage()
			and taken.junctions() == calm.junctions(), "a taken park's edge is the park's")
	var strips := func(edge: CalmEdge) -> Array:
		return _openings(edge).map(func(opening: CalmEdge.Opening) -> Rect2i: return opening.strip())
	t.check(strips.call(taken) == strips.call(calm) and taken.ways_in().size() == 2,
			"and so are its ways in")
