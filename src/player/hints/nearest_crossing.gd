class_name NearestCrossing
extends RefCounted
## **Whether a zebra crossing lies near a tile**, searched over the square of `SEARCH_TILES` around
## it: the one answer the two hints about a crossing share (`UseZebraWatcher`,
## `CrossStreetWatcher`). The last answer is kept for its tile, so a bubble up while she stands
## still searches once.

## How far, in tiles, a crossing is looked for.
const SEARCH_TILES := 10

## A tile no search is ever asked from, so the first ask always searches.
const NOWHERE := Vector2i(-1000000, -1000000)
var _map: WorldMap
var _asked_from := NOWHERE
var _answer := false

func _init(map: WorldMap) -> void:
	_map = map

## Whether `tile` lies within `SEARCH_TILES` of `from`, the reach a crossing is looked for in.
static func reaches(from: Vector2i, tile: Vector2i) -> bool:
	return absi(tile.x - from.x) <= SEARCH_TILES and absi(tile.y - from.y) <= SEARCH_TILES

## Whether a crossing tile lies within `SEARCH_TILES` of `tile`.
func is_near(tile: Vector2i) -> bool:
	if tile == _asked_from:
		return _answer
	_asked_from = tile
	_answer = _search(tile)
	return _answer

func _search(tile: Vector2i) -> bool:
	for x in range(-SEARCH_TILES, SEARCH_TILES + 1):
		for y in range(-SEARCH_TILES, SEARCH_TILES + 1):
			if _map.is_crossing(tile + Vector2i(x, y)):
				return true
	return false
