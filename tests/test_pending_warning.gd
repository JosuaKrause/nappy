extends RefCounted
## `PendingWarning.down_her_line()`: the place a row that comes down her own line is created at, on a map with one
## column of sidewalk and nothing else to stand on.

func run(t: TestRunner) -> void:
	_test_it_is_moved_to_the_far_lane_of_the_widest_street(t)

## **The place is moved sideways tile by tile, as far as the widest street is wide**, so from the lane against the
## buildings on one side it reaches the one on the other: with that column alone to stand on, the second street up of
## each lattice. She walks down the middle of its first tile, and the place is the middle of its last: from 464 px to
## 624 on the game's streets, whose tiles are 32 px, and from 628 to 876 on the widths the player chose, whose first tile
## is at 608 and 40 px wide and last one at 856.
func _test_it_is_moved_to_the_far_lane_of_the_widest_street(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("cyclist")
	for pair: Array in [[Lattices.game(), 464.0, 624.0], [Lattices.the_players_streets(), 628.0, 876.0]]:
		var lattice: StreetLattice = pair[0]
		var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
		map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
		map.fill_rect(Rect2i(lattice.up().end_of(1) - 1, 0, 1, map.size_in_tiles().y), GameEnums.TileType.SIDEWALK)
		var her := Vector2(float(pair[1]), 400.0)
		var place := PendingWarning.down_her_line(map, row, her, Vector2.DOWN)
		t.check(place.x == float(pair[2]) and place.y > her.y,
				"from %s the cyclist is created in the far lane, at %.0f px (%s)" % [her, float(pair[2]), place])
