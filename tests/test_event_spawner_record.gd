extends RefCounted
## **What the spawner hands the map for a body it records** (`EventSpawner.record_the_body()`, the call a day's plan and
## its streaming make): the tiles under it and the sidewalk lanes it shuts to the crowd's walkers
## (`EventSpawner.lanes_shut_by()`), read back from the map (`CityMap.is_obstructed()`, `Mover.WALKER_GROUND`).
##
## The spawner is built as the game builds it, over an `EventWorld` holding the map and a `WarningBoard`, which the
## record never asks. The map is the game's streets and nothing else (`SpanningStreets.map_of()`), so no city is
## generated. Each street is the one leaving the junction (1, 1), a body is put on the fourth tile along it, and every
## tile is written as an offset from the street's first tile: along it, then across it.

const _ALONG := 3

func run(t: TestRunner) -> void:
	_test_a_van_on_a_street_across_hands_the_map_the_lane_behind_it(t)
	_test_a_van_on_a_street_up_hands_the_map_only_its_own_tiles(t)
	_test_a_man_with_a_leaf_blower_hands_the_map_both_lanes_he_stands_between(t)

static func _spawner_on(map: CityMap) -> EventSpawner:
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows()).on(map))
	return EventSpawner.new(world, WarningBoard.new(world))

## The tile `offset` tiles across the street `segment` and `along` tiles along it.
static func _tile(segment: StreetNetwork.Segment, along: int, offset: int) -> Vector2i:
	var first := segment.tile_rect().position
	return first + (Vector2i(along, offset) if segment.horizontal else Vector2i(offset, along))

## Records `id` put on the tile `offset` across the street running across or up, and answers the map.
static func _recorded(id: String, horizontal: bool, offset: int) -> CityMap:
	var map := SpanningStreets.map_of(Lattices.game())
	var segment := SpanningStreets.street_of(Lattices.game(), horizontal)
	_spawner_on(map).record_the_body(1, Shipped.rows().by_id(id), map.tile_to_world(_tile(segment, _ALONG, offset)),
			Vector2.RIGHT if horizontal else Vector2.DOWN)
	return map

## A delivery van on the north sidewalk of a street running across stands 27 to 71px into it, over the curb lane's tile
## (its middle 54px in) and leaving 27px along the houses, where the houses' tile has its middle (18px in): the map holds the
## curb tile as the van's and the houses' tile as kept off by the crowd's walkers only, in the van's own column.
func _test_a_van_on_a_street_across_hands_the_map_the_lane_behind_it(t: TestRunner) -> void:
	var map := _recorded("delivery_van", true, 1)
	var segment := SpanningStreets.street_of(Lattices.game(), true)
	var walker := Mover.of(Mover.WALKER_GROUND)
	t.check(map.is_obstructed(_tile(segment, _ALONG, 1)), "the curb lane's tile is the van's")
	t.check(not map.is_obstructed(_tile(segment, _ALONG, 0)) and not map.passable(_tile(segment, _ALONG, 0), walker),
			"the houses' lane beside it is no body's tile and is kept off by the crowd's walkers")
	t.check(map.passable(_tile(segment, _ALONG - 1, 0), walker) and map.passable(_tile(segment, _ALONG + 1, 0), walker),
			"in the van's own column and no other")

## A delivery van on a street running up stands on the middle of its sidewalk and covers both lanes' lines: both tiles
## are its own, and it shuts no lane beside it.
func _test_a_van_on_a_street_up_hands_the_map_only_its_own_tiles(t: TestRunner) -> void:
	var map := _recorded("delivery_van", false, 1)
	var segment := SpanningStreets.street_of(Lattices.game(), false)
	var walker := Mover.of(Mover.WALKER_GROUND)
	t.check(map.is_obstructed(_tile(segment, _ALONG, 0)) and map.is_obstructed(_tile(segment, _ALONG, 1)),
			"both lanes' tiles are the van's")
	for along: int in [_ALONG - 1, _ALONG + 1]:
		for offset: int in [0, 1]:
			t.check(map.passable(_tile(segment, along, offset), walker),
					"and no tile beside it is kept off: %d along, %d across" % [along, offset])

## The man with a leaf blower stands on the middle of a sidewalk of 72 and is 22px wide: he leaves 25px either side,
## both lanes' lines in them. His middle is on the line between the two tiles, 36px in, and a body always stands on the
## tile its middle is in, the curb lane's: the map holds that tile as his and the houses' lane's tile, in his row, as
## kept off by the crowd's walkers only.
func _test_a_man_with_a_leaf_blower_hands_the_map_both_lanes_he_stands_between(t: TestRunner) -> void:
	var map := _recorded("leaf_blower", true, 1)
	var segment := SpanningStreets.street_of(Lattices.game(), true)
	var walker := Mover.of(Mover.WALKER_GROUND)
	t.check(map.is_obstructed(_tile(segment, _ALONG, 1)), "the curb lane's tile is his")
	t.check(not map.is_obstructed(_tile(segment, _ALONG, 0)) and not map.passable(_tile(segment, _ALONG, 0), walker),
			"the houses' lane is no body's tile and is kept off by the crowd's walkers")
