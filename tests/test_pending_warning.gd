extends RefCounted
## `PendingWarning.down_her_line()`: the place a row that comes down her own line is created at, on a map with one
## column of sidewalk and nothing else to stand on.

func run(t: TestRunner) -> void:
	_test_it_is_moved_to_the_far_lane_of_the_widest_street(t)
	_test_it_is_moved_down_her_line_tile_by_tile(t)

## **The place is moved sideways tile by tile, as far as the widest street is wide**, so from the lane against the
## buildings on one side it reaches the one on the other: with that column alone to stand on, the second street up of
## each lattice. She walks down the middle of its first tile, and the place is the middle of its last: from 464 px to
## 624 on the game's streets, whose tiles are 32 px, and from 628 to 876 on the widths the player chose, whose first tile
## is at 608 and 40 px wide and last one at 856.
func _test_it_is_moved_to_the_far_lane_of_the_widest_street(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("cyclist")
	for pair: Array in [[Lattices.game(), 464.0, 624.0], [Lattices.the_players_streets(), 628.0, 876.0]]:
		var lattice: StreetLattice = pair[0]
		var map := _map_with(lattice, Rect2i(lattice.up().end_of(1) - 1, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
		var her := Vector2(float(pair[1]), 400.0)
		var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
		t.check(place.x == float(pair[2]) and place.y > her.y,
				"from %s the cyclist is created in the far lane, at %.0f px (%s)" % [her, float(pair[2]), place])

## **The place is moved down her line tile by tile too, however deep each of them is**: on the widths the player chose,
## with one tile of sidewalk to stand on, the first row of road of the second street across, a place just out of her sight
## in the middle of the last row of the block before it (528 to 560 px) is moved three rows on to the middle of that
## one, 656 px, over two rows of 36 and into one of 48.
func _test_it_is_moved_down_her_line_tile_by_tile(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var row := Shipped.rows().by_id("cyclist")
	var column := lattice.up().start_of(1)
	var her := Vector2(628.0, 100.0)
	var lone := _map_with(lattice, Rect2i(column, 0, 1, lattice.box_rect(Vector2i(2, 2)).end.y))
	her.y += 544.0 - PendingWarning.down_her_line(lone, row, her, Vector2.DOWN).y
	var place := PendingWarning.down_her_line(_map_with(lattice, Rect2i(column, lattice.across().start_of(1) + 2, 1, 1)),
			row, her, Vector2.DOWN)
	t.check(place == Vector2(628.0, 656.0), "the cyclist is created in the middle of that tile, at 628, 656 (%s)" % place)

## A map of `lattice` whose one ground is the sidewalk `ground`.
static func _map_with(lattice: StreetLattice, ground: Rect2i) -> CityMap:
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	map.fill_rect(ground, GameEnums.TileType.SIDEWALK)
	return map
