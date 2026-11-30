extends RefCounted
## `StraightWalk`: the way, up, down, left or right, of the shortest straight walk from a tile to the
## tiles a place owns, over ground she may walk. The map is a stand-in that answers the tile types
## laid on it and the tiles shut on it (`is_walkable()`, `is_carriageway()` and `is_crossing()` are
## the real map's own answers over them), and the place a plain callable over the tile.

## A map whose tiles are the ones laid on it, with a building everywhere else.
class _Ground extends CityMap:
	var _ground := {}
	var _shut := {}

	func lay(tile: Vector2i, type: GameEnums.TileType) -> void:
		_ground[tile] = type

	func shut(tile: Vector2i) -> void:
		_shut[tile] = true

	## Overrides CityMap.tile_at.
	func tile_at(tile: Vector2i) -> GameEnums.TileType:
		return _ground.get(tile, GameEnums.TileType.BUILDING)

	## Overrides CityMap.is_open.
	func is_open(tile: Vector2i) -> bool:
		return not _shut.has(tile) and is_walkable(tile)

## Open sidewalk over the square from (0, 0) to (30, 30).
func _plaza() -> _Ground:
	var map := _Ground.new()
	for x in 31:
		for y in 31:
			map.lay(Vector2i(x, y), GameEnums.TileType.SIDEWALK)
	return map

func run(t: TestRunner) -> void:
	_test_the_shortest_way_wins(t)
	_test_a_distance_a_wall_and_a_carriageway_each_stop_a_walk(t)
	_test_the_stripes_of_a_crosswalk_do_not(t)
	_test_a_tie_goes_against_her_heading(t)
	_test_no_walk_from_a_carriageway_or_from_the_place_itself(t)

func _place_at(x: int) -> Callable:
	return func(tile: Vector2i) -> bool: return tile.x == x

func _test_the_shortest_way_wins(t: TestRunner) -> void:
	var walk := StraightWalk.new(_plaza())
	var place := func(tile: Vector2i) -> bool: return tile == Vector2i(12, 10) or tile == Vector2i(10, 14)
	t.check(walk.toward(Vector2i(10, 10), place, Vector2.RIGHT) == Vector2i.RIGHT,
			"two tiles to the east beat four to the south")
	t.check(walk.toward(Vector2i(10, 12), place, Vector2.RIGHT) == Vector2i.DOWN,
			"and from two tiles above the second, the way south")

func _test_a_distance_a_wall_and_a_carriageway_each_stop_a_walk(t: TestRunner) -> void:
	var map := _plaza()
	var walk := StraightWalk.new(map)
	t.check(walk.toward(Vector2i(10, 10), _place_at(15), Vector2.RIGHT) == Vector2i.RIGHT,
			"five tiles is a straight walk")
	t.check(walk.toward(Vector2i(10, 10), _place_at(16), Vector2.RIGHT) == Vector2i.ZERO,
			"six tiles is not")
	map.lay(Vector2i(12, 10), GameEnums.TileType.BUILDING)
	t.check(walk.toward(Vector2i(10, 10), _place_at(14), Vector2.UP) == Vector2i.ZERO,
			"a wall in the way stops it")
	map.lay(Vector2i(12, 10), GameEnums.TileType.SIDEWALK)
	map.shut(Vector2i(12, 10))
	t.check(walk.toward(Vector2i(10, 10), _place_at(14), Vector2.UP) == Vector2i.ZERO,
			"so does ground that is shut today")
	map.lay(Vector2i(12, 10), GameEnums.TileType.ROAD)
	t.check(walk.toward(Vector2i(10, 10), _place_at(14), Vector2.UP) == Vector2i.ZERO,
			"and a carriageway: an arrow never walks her down a road")

func _test_the_stripes_of_a_crosswalk_do_not(t: TestRunner) -> void:
	var map := _plaza()
	for x in range(11, 14):
		map.lay(Vector2i(x, 10), GameEnums.TileType.CROSSING)
	var walk := StraightWalk.new(map)
	t.check(walk.toward(Vector2i(10, 10), _place_at(14), Vector2.UP) == Vector2i.RIGHT,
			"a walk across a crosswalk's stripes is a walk")

## Two ways equally short: the one more against the way she faces, since she is walking away from it.
func _test_a_tie_goes_against_her_heading(t: TestRunner) -> void:
	var walk := StraightWalk.new(_plaza())
	var place := func(tile: Vector2i) -> bool: return tile == Vector2i(12, 10) or tile == Vector2i(8, 10)
	t.check(walk.toward(Vector2i(10, 10), place, Vector2.RIGHT) == Vector2i.LEFT,
			"facing east, the way back is west")
	t.check(walk.toward(Vector2i(10, 10), place, Vector2.LEFT) == Vector2i.RIGHT,
			"facing west, it is east")

func _test_no_walk_from_a_carriageway_or_from_the_place_itself(t: TestRunner) -> void:
	var map := _plaza()
	map.lay(Vector2i(10, 10), GameEnums.TileType.ROAD)
	var walk := StraightWalk.new(map)
	t.check(walk.toward(Vector2i(10, 10), _place_at(12), Vector2.RIGHT) == Vector2i.ZERO,
			"standing on a carriageway off the stripes there is no arrow")
	t.check(walk.toward(Vector2i(12, 10), _place_at(12), Vector2.RIGHT) == Vector2i.ZERO,
			"standing on the place there is nowhere to walk")
	t.check(walk.toward(Vector2i(10, 20), _place_at(99), Vector2.RIGHT) == Vector2i.ZERO,
			"and a place out of reach on every side answers zero")
