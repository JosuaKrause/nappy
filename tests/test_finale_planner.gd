extends RefCounted
## `FinalePlanner.exit_tile()`, the last walkable tile of the spine at either end of the map: asked of a map of nothing but its
## streets (`tests/fixtures/street_map.gd`) whose streets up the screen are six tiles wide and whose streets across are seven
## (blocks of eight, sidewalks of two), the spine the street at corridor 5, so the tile is the one its own street and the
## street across it put it on and not one the other direction's widths would.

const StreetMap := preload("res://tests/fixtures/street_map.gd")

func run(t: TestRunner) -> void:
	_test_the_exit_tile_is_the_first_walkable_one_inward_in_the_spines_road(t)

## The map is 160 tiles across and 172 down, the spine's columns x = 70 to 75 with its road at 72 and 73, so the tile's
## column is 72. The spine's first six rows at each end are laid as building, the width of the street across it less one, so
## the first walkable tile inward is the seventh: y = 6 from the tunnel and y = 165 from the bridge.
func _test_the_exit_tile_is_the_first_walkable_one_inward_in_the_spines_road(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], StreetLattice.new(8, 2, 3, 2))
	t.check(map.size_in_tiles() == Vector2i(160, 172), "the map is %s tiles" % [map.size_in_tiles()])
	map.fill_rect(Rect2i(72, 0, 1, 6), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(72, 166, 1, 6), GameEnums.TileType.BUILDING)
	t.check(FinalePlanner.exit_tile(map, CityExit.Kind.TUNNEL) == Vector2i(72, 6),
			"the tunnel's exit tile is the spine's road at y = 6 (%s)" % [FinalePlanner.exit_tile(map, CityExit.Kind.TUNNEL)])
	t.check(FinalePlanner.exit_tile(map, CityExit.Kind.BRIDGE) == Vector2i(72, 165),
			"and the bridge's is at y = 165 (%s)" % [FinalePlanner.exit_tile(map, CityExit.Kind.BRIDGE)])
