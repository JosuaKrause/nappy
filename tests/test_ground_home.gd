extends RefCounted
## `GroundHome`: the ground the walk home is swept over, laid out from what the day shuts and kept up with it. Alone,
## with no sweep.
##
## **It is laid over the map's own tile grid**, so the ground is a real `CityMap` of streets (`StreetMap.full()`), and
## what shuts its streets is the map's own record through the real `ShutStreets`, since that the two agree about a
## street as bodies come and go is what is asked here. The day's reach is a fake that answers the tiles the case shuts.

const JUNCTION := Vector2i(3, 2)

## A reach that leaves no room on the tiles set on it, in order.
class _Reach extends DayReach:
	var _taken: Array[Vector2i] = []

	func take(tiles: Array[Vector2i]) -> void:
		_taken.append_array(tiles)

	## Overrides DayReach.leaves_room.
	func leaves_room(tile: Vector2i) -> bool:
		return not _taken.has(tile)

	## Overrides DayReach.tight_count.
	func tight_count() -> int:
		return _taken.size()

	## Overrides DayReach.tight_after.
	func tight_after(count: int, most: int) -> Array[Vector2i]:
		var after: Array[Vector2i] = []
		after.assign(_taken.slice(count, count + most))
		return after

func run(t: TestRunner) -> void:
	_test_the_road_is_shut_but_for_its_crosswalks(t)
	_test_a_barrier_shuts_its_row_and_goes_again(t)
	_test_what_is_shut_later_is_laid_in_shares(t)

func _street() -> Rect2i:
	return Lattices.game().street_rect(JUNCTION, true)

## The tiles of the row `along` tiles into sidewalk `which` of the street.
func _row(which: int, along: int) -> Array[Vector2i]:
	var band := Lattices.game().sidewalk_bands(_street(), true)[which]
	var tiles: Array[Vector2i] = []
	for across in band.size.y:
		tiles.append(band.position + Vector2i(along, across))
	return tiles

func _is_blocked(ground: GroundHome, map: CityMap, tile: Vector2i) -> bool:
	return ground.laid_out()[tile.y * map.size_in_tiles().x + tile.x] == WalkField.BLOCKED

func _is_open(ground: GroundHome, tile: Vector2i) -> bool:
	return ground.is_open([tile] as Array[Vector2i])

func _caught_up(ground: GroundHome) -> int:
	var shares := 0
	while ground.is_behind() and shares < 10000:
		ground.catch_up()
		shares += 1
	return shares

## With nothing standing anywhere, a street's road and the middle of a junction are shut, and its sidewalks, the corners
## and the crosswalks are open.
func _test_the_road_is_shut_but_for_its_crosswalks(t: TestRunner) -> void:
	var map := StreetMap.full()
	var ground := GroundHome.new(map, ShutStreets.new(map))
	ground.begin(_Reach.new())
	_caught_up(ground)
	var wrong := 0
	var kinds := {}
	for tile in map.rect_tiles(_street()) + map.rect_tiles(Lattices.game().box_rect(JUNCTION)):
		var is_road := map.tile_at(tile) == GameEnums.TileType.ROAD
		kinds[map.tile_at(tile)] = true
		wrong += 1 if _is_blocked(ground, map, tile) != is_road or _is_open(ground, tile) == is_road else 0
	t.check(wrong == 0 and kinds.size() == 3, "the road alone is shut (%d tiles are not so)" % wrong)

## A seal on one sidewalk leaves the street open; a body the reach does not know of that comes to stand on the other shuts
## it, and that sidewalk is not open in the seal's row from that moment on. Laid, the seal's row is shut on both
## and the other body's is not. When the body goes the row is open again.
func _test_a_barrier_shuts_its_row_and_goes_again(t: TestRunner) -> void:
	var map := StreetMap.full()
	for tile in _row(0, 3):
		map.seal_soft_tile(tile)
	var reach := _Reach.new()
	reach.take(_row(0, 3))
	var ground := GroundHome.new(map, ShutStreets.new(map))
	ground.begin(reach)
	_caught_up(ground)
	var across := _row(1, 3)[0]
	t.check(_is_open(ground, across) and not _is_blocked(ground, map, across), "across from a seal the other sidewalk is open")
	t.check(not _is_open(ground, _row(0, 3)[0]) and _is_blocked(ground, map, _row(0, 3)[0]), "and the seal's own tiles are shut")
	map.obstruct_tiles(7, _row(1, 6))
	t.check(not _is_open(ground, across), "a body on it shuts it across from the seal")
	t.check(ground.is_behind(), "and the street is to be laid")
	_caught_up(ground)
	t.check(_is_blocked(ground, map, across) and not _is_blocked(ground, map, _row(1, 6)[0]), "laid, the seal's row is shut and the body's is not")
	t.check(not ground.look_again(), "nothing has opened while the body stands")
	map.release_obstruction(7)
	var has_opened := false
	for i in 50:
		has_opened = ground.look_again() or has_opened
	t.check(has_opened and not _is_blocked(ground, map, across) and _is_open(ground, across), "the body gone, the row is open again")
	t.check(_is_blocked(ground, map, _row(0, 3)[0]) and _is_blocked(ground, map, _street().position + Vector2i(3, _street().size.y / 2)),
			"but for the seal and the road")

func _test_what_is_shut_later_is_laid_in_shares(t: TestRunner) -> void:
	var map := StreetMap.full()
	var reach := _Reach.new()
	var ground := GroundHome.new(map, ShutStreets.new(map))
	ground.begin(reach)
	_caught_up(ground)
	var body := map.rect_tiles(Lattices.game().sidewalk_bands(Lattices.game().street_rect(Vector2i(6, 6), true), true)[0]) \
			+ map.rect_tiles(Lattices.game().sidewalk_bands(Lattices.game().street_rect(Vector2i(7, 6), true), true)[0]) \
			+ map.rect_tiles(Lattices.game().sidewalk_bands(Lattices.game().street_rect(Vector2i(5, 6), true), true)[0])
	t.check(_is_open(ground, body[0]), "open to begin with")
	reach.take(body)
	t.check(ground.is_behind() and not _is_open(ground, body[0]), "shut before it is laid, a tile of it is open to no walk")
	var shares := _caught_up(ground)
	var laid := 0
	for tile in body:
		laid += 1 if _is_blocked(ground, map, tile) else 0
	t.check(shares > 1 and laid == body.size(), "and all of it is laid after some shares (%d, %d of %d)" % [shares, laid, body.size()])
