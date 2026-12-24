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
	_test_a_van_hands_the_map_the_tiles_it_covers(t, true)
	_test_a_van_hands_the_map_the_tiles_it_covers(t, false)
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

## A delivery van on either kind of street covers the middles of both lanes of its sidewalk, on a street running across
## with the strip hidden behind it: both lanes' tiles are its own as far along as it reaches, and past its ends every
## tile is free for the crowd's walkers. What it covers is asked of its own rectangle (`BodyStance.parked_ground()`).
func _test_a_van_hands_the_map_the_tiles_it_covers(t: TestRunner, horizontal: bool) -> void:
	var map := _recorded("delivery_van", horizontal, 1)
	var segment := SpanningStreets.street_of(Lattices.game(), horizontal)
	var walker := Mover.of(Mover.WALKER_GROUND)
	var ground := BodyStance.of(map, Shipped.rows().by_id("delivery_van"), map.tile_to_world(_tile(segment, _ALONG, 1)),
			Vector2.RIGHT if horizontal else Vector2.DOWN).parked_ground()
	var way := "across" if horizontal else "up"
	var free := 0
	for along in range(maxi(0, _ALONG - 4), _ALONG + 5):
		for offset: int in [0, 1]:
			var tile := _tile(segment, along, offset)
			var its_own := ground.has_point(map.tile_to_world(tile))
			free += 0 if its_own else 1
			t.check(map.is_obstructed(tile) == its_own and map.passable(tile, walker) != its_own,
					"a van on a street running %s: the tile %d along, %d across is %s" % [way, along, offset,
					"the van's" if its_own else "free"])
	t.check(map.is_obstructed(_tile(segment, _ALONG, 0)) and map.is_obstructed(_tile(segment, _ALONG, 1)) and free > 0,
			"a van on a street running %s takes both lanes where it stands, and not the whole street" % way)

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
