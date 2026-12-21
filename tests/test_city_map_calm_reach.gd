extends RefCounted
## `CityMap.reaches_calm_outside()`, whether a sweep reached a calm tile that a rect does not hold:
## the answer asking `reaches()` of each of `calm_tiles()` outside the rect gives, over a hand-drawn
## lattice with parks in it, one of them walled off from the sweep's source.

const WIDTH := 30
const HEIGHT := 14
const NEAR_PARK := Rect2i(4, 3, 3, 3)
const FAR_PARK := Rect2i(22, 3, 3, 3)
const WALLED_PARK := Rect2i(12, 8, 3, 3)

func run(t: TestRunner) -> void:
	_test_it_answers_as_asking_every_calm_tile_does(t)
	_test_a_calm_tile_the_sweep_did_not_reach_is_not_one(t)
	_test_the_rect_left_out_may_hold_all_the_calm_there_is(t)

## Sidewalk along two rows, three parks off them, one of which a wall of buildings shuts off, and
## home at the west end of the upper row.
func _lattice() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(WIDTH, HEIGHT))
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 2, WIDTH, 1), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(0, 6, WIDTH, 1), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(3, 2, 1, 5), GameEnums.TileType.SIDEWALK)
	map.fill_rect(NEAR_PARK, GameEnums.TileType.PARK)
	map.fill_rect(FAR_PARK, GameEnums.TileType.PARK)
	map.fill_rect(WALLED_PARK, GameEnums.TileType.PARK)
	map.lay_home(Rect2i(0, 1, 1, 1))
	return map

func _swept(map: CityMap) -> PackedInt32Array:
	return map.walk_field(map.world_to_tile(map.doorstep_world_position()))

## The loop the method stands in for: each calm tile outside the rect, asked of the sweep.
func _by_asking_each(map: CityMap, field: PackedInt32Array, besides: Rect2i) -> bool:
	for tile in map.calm_tiles():
		if not besides.has_point(tile) and map.reaches(field, tile):
			return true
	return false

func _test_it_answers_as_asking_every_calm_tile_does(t: TestRunner) -> void:
	var map := _lattice()
	var field := _swept(map)
	var rects: Array[Rect2i] = [Rect2i(), NEAR_PARK, FAR_PARK, WALLED_PARK,
			Rect2i(0, 0, WIDTH, HEIGHT), Rect2i(5, 2, 20, 2), NEAR_PARK.merge(FAR_PARK)]
	var yes := 0
	var no := 0
	for besides in rects:
		var asked := map.reaches_calm_outside(field, besides)
		t.check(asked == _by_asking_each(map, field, besides),
				"outside %s the scan answers as asking each calm tile does (%s)" % [besides, asked])
		yes += int(asked)
		no += int(not asked)
	t.check(yes > 0 and no > 0, "some of the rects leave calm reached and some leave none")

func _test_a_calm_tile_the_sweep_did_not_reach_is_not_one(t: TestRunner) -> void:
	var map := _lattice()
	var field := _swept(map)
	t.check(not map.reaches(field, WALLED_PARK.position), "the walled park is not reached")
	t.check(not map.reaches_calm_outside(field, NEAR_PARK.merge(FAR_PARK)),
			"with the two parks the sweep reaches left out, none is")

func _test_the_rect_left_out_may_hold_all_the_calm_there_is(t: TestRunner) -> void:
	var map := _lattice()
	var field := _swept(map)
	t.check(map.reaches_calm_outside(field, NEAR_PARK), "the far park is one outside the near one")
	t.check(not map.reaches_calm_outside(field, Rect2i(0, 0, WIDTH, HEIGHT)),
			"and a rect holding the whole map leaves none outside")
