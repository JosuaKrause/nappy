extends RefCounted
## `PendingWarning.down_her_line()`: the place a row that comes down her own line is created at, on a map with a
## strip of sidewalk and nothing else to stand on, a body put in his way where a case needs one; and the route he
## is created on from there (`route_down_her_line()`).

func run(t: TestRunner) -> void:
	_test_it_is_moved_to_the_far_lane_of_the_widest_street(t)
	_test_it_is_moved_down_her_line_tile_by_tile(t)
	_test_it_is_not_just_behind_a_body(t)
	_test_it_is_not_on_a_line_beside_her_view(t)
	_test_the_route_runs_past_her_at_the_side_of_the_map(t)

## **The place is moved sideways tile by tile, as far as the widest street is wide**, so from the lane against the
## buildings on one side it reaches the one on the other: with that column alone to stand on, the second street up of
## each lattice. She walks down the middle of its first tile, and the place is the middle of its last: from 464 px to
## 624 on square tiles of 32 px, and from 628 to 876 on the game's streets, whose first tile is at 608 and 40 px wide
## and last one at 856.
func _test_it_is_moved_to_the_far_lane_of_the_widest_street(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("cyclist")
	for pair: Array in [[Lattices.square_tiles(), 464.0, 624.0], [Lattices.game(), 628.0, 876.0]]:
		var lattice: StreetLattice = pair[0]
		var map := _map_with(lattice, Rect2i(lattice.up().end_of(1) - 1, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
		var her := Vector2(float(pair[1]), 400.0)
		var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
		t.check(place.x == float(pair[2]) and place.y > her.y,
				"from %s the cyclist is created in the far lane, at %.0f px (%s)" % [her, float(pair[2]), place])

## **The place is moved down her line tile by tile too, however deep each of them is**: on the game's streets,
## with one tile of sidewalk to stand on and road from there to her, the first row of road of the second street across, a place just out of her sight
## in the middle of the last row of the block before it (528 to 560 px) is moved three rows on to the middle of that
## one, 656 px, over two rows of 36 and into one of 48.
func _test_it_is_moved_down_her_line_tile_by_tile(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var her := Vector2(628.0, 100.0)
	var lone := _map_with(lattice, Rect2i(column, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
	her.y += 544.0 - PendingWarning.down_her_line(lone, row, her, Vector2.DOWN).y
	var map := _map_with(lattice, Rect2i(column, lattice.across().start_of(1) + 2, 1, 1))
	map.fill_rect(Rect2i(column, 0, 1, lattice.across().start_of(1) + 2), GameEnums.TileType.ROAD)
	var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(place == Vector2(628.0, 656.0), "the cyclist is created in the middle of that tile, at 628, 656 (%s)" % place)

## **The place is never one he cannot ride into her view from** (minty-dolphin #852): with a body on the tile between
## the place in her lane and the edge of her view, he is created level with it in the lane beside; with a body in
## both lanes there is none, however far down her line there is sidewalk behind them. She walks down the first
## of two lanes of sidewalk.
func _test_it_is_not_just_behind_a_body(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var map := _map_with(lattice, Rect2i(column, 0, 2, lattice.box_rect(Vector2i(2, 2)).end.y))
	var her := Vector2(map.tile_to_world(Vector2i(column, 0)).x, 100.0)
	var plain := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	var before := map.world_to_tile(plain) + Vector2i.UP
	map.obstruct_tiles(1, [before])
	var moved := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
	t.check(plain.x == her.x and moved == Vector2(map.tile_to_world(before + Vector2i.RIGHT).x, plain.y),
			"with a body in his way the cyclist is created in the lane beside (%s, not %s)" % [moved, plain])
	map.obstruct_tiles(2, [before + Vector2i.RIGHT])
	t.check(PendingWarning.down_her_line(map, row, her, Vector2.DOWN) == Vector2.INF,
			"and with one in each lane there is no place for him")

## **Nor one on a line that passes her view by**: walking across, with the one strip of sidewalk seven tiles above
## her, further than her view reaches up, he would ride past where she cannot see him; three tiles above, he is
## created on it.
func _test_it_is_not_on_a_line_beside_her_view(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var row := Shipped.rows().by_id("cyclist")
	for above: int in [3, 7]:
		var map := _map_with(lattice, Rect2i(0, 2, lattice.box_rect(Vector2i(2, 2)).end.x, 1))
		var her := map.tile_to_world(Vector2i(2, 2 + above))
		var place := PendingWarning.down_her_line(map, row, her, Vector2.RIGHT)
		t.check((place != Vector2.INF) == (above == 3),
				"with the sidewalk %d tiles above her he has %s" % [above, place])

## **The route runs on past her in the outermost tile of the map too**, nearer its side than the half tile a route's
## far end keeps from it.
func _test_the_route_runs_past_her_at_the_side_of_the_map(t: TestRunner) -> void:
	var map := _map_with(Lattices.game(), Rect2i(0, 0, 1, 1))
	for x: float in [8.0, map.world_size().x - 8.0]:
		var her := Vector2(x, 400.0)
		var route := PendingWarning.route_down_her_line(map, her + Vector2.DOWN * 200.0, her, Vector2.DOWN)
		t.check(route[1].is_equal_approx(her + Vector2.UP * 200.0),
				"from the side of the map at %.0f px it ends as far past her (%s)" % [x, route[1]])

## A map of `lattice` whose one ground is the sidewalk `ground`.
static func _map_with(lattice: StreetLattice, ground: Rect2i) -> CityMap:
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	map.fill_rect(ground, GameEnums.TileType.SIDEWALK)
	return map
