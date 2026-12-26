extends RefCounted
## `GroundHome`: the ground the walk home is swept over, laid out from what the day shuts and kept up with it. Alone,
## with no sweep.
##
## **It is laid over the map's own tile grid**, so the ground is a real `CityMap` of streets (`StreetMap.full()`), and
## what shuts its streets is the map's own record through the real `ShutStreets`, since that the two agree about a
## street as bodies come and go is what is asked here. The day's reach is a fake that answers the tiles the case shuts.

const JUNCTION := Vector2i(3, 2)

## A reach that answers the tiles set on it, in order.
class _Reach extends DayReach:
	var _closed: Array[Vector2i] = []

	func shut_tiles(tiles: Array[Vector2i]) -> void:
		_closed.append_array(tiles)

	## Overrides DayReach.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		return _closed.has(tile)

	## Overrides DayReach.shut_count.
	func shut_count() -> int:
		return _closed.size()

	## Overrides DayReach.shut_after.
	func shut_after(count: int, most: int) -> Array[Vector2i]:
		var after: Array[Vector2i] = []
		after.assign(_closed.slice(count, count + most))
		return after

func run(t: TestRunner) -> void:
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

func _is_blocked(ground: PackedInt32Array, map: CityMap, tile: Vector2i) -> bool:
	return ground[tile.y * map.size_in_tiles().x + tile.x] == WalkField.BLOCKED

func _caught_up(ground: GroundHome) -> int:
	var shares := 0
	while ground.is_behind() and shares < 10000:
		ground.catch_up()
		shares += 1
	return shares

## A seal on one sidewalk leaves the street open; a body that comes to stand on the other shuts it, and a walk along the
## road between them is not open from that moment on, to one that keeps out of what is barred. Laid, the seal's row is
## shut across the road and the other body's is not. When the body goes the row is open again.
func _test_a_barrier_shuts_its_row_and_goes_again(t: TestRunner) -> void:
	var map := StreetMap.full()
	for tile in _row(0, 3):
		map.seal_soft_tile(tile)
	var reach := _Reach.new()
	reach.shut_tiles(_row(0, 3))
	var ground := GroundHome.new(map, ShutStreets.new(map))
	ground.begin(reach)
	_caught_up(ground)
	var road := _street().position + Vector2i(3, _street().size.y / 2)
	var walk: Array[Vector2i] = [road + Vector2i.LEFT, road, road + Vector2i.RIGHT]
	t.check(ground.is_open(walk, true) and ground.rows().is_empty() and not _is_blocked(ground.round_the_barriers(), map, road),
			"beside a seal on one sidewalk the road is open")
	t.check(ground.is_shut(_row(0, 3)[0]) and not ground.is_shut(road), "and the seal's own tiles are shut")
	map.obstruct_tiles(7, _row(1, 6))
	t.check(not ground.is_open(walk, true) and ground.is_open(walk, false), "a body on the other shuts the road beside the seal to one that keeps out")
	t.check(ground.is_behind(), "and the street is to be laid")
	_caught_up(ground)
	t.check(_is_blocked(ground.round_the_barriers(), map, road) and not _is_blocked(ground.over_what_is_open(), map, road)
			and not _is_blocked(ground.round_the_barriers(), map, road + Vector2i(3, 0)), "laid, the seal's row is shut and the body's is not")
	t.check(not ground.look_again(), "nothing has opened while the body stands")
	map.release_obstruction(7)
	var has_opened := false
	for i in 50:
		has_opened = ground.look_again() or has_opened
	t.check(has_opened and not _is_blocked(ground.round_the_barriers(), map, road) and ground.is_open(walk, true),
			"the body gone, the row is open again")

func _test_what_is_shut_later_is_laid_in_shares(t: TestRunner) -> void:
	var map := StreetMap.full()
	var reach := _Reach.new()
	var ground := GroundHome.new(map, ShutStreets.new(map))
	ground.begin(reach)
	_caught_up(ground)
	var body := map.rect_tiles(Lattices.game().street_rect(Vector2i(6, 6), true))
	reach.shut_tiles(body)
	t.check(ground.is_behind() and not ground.is_open([body[0]] as Array[Vector2i], false), "shut before it is laid, a tile of it is open to no walk")
	var shares := _caught_up(ground)
	var laid := 0
	for tile in body:
		laid += 1 if ground.is_shut(tile) else 0
	t.check(shares > 1 and laid == body.size(), "and all of it is laid after some shares (%d, %d of %d)" % [shares, laid, body.size()])
