class_name ChalkMarks
extends RefCounted
## **Where a chalk mark of the resistance may stand in the city**, worked out from the map alone: one tile into its alley
## from each mouth. *(2026-10-03, quiet-yak, inbox #486, the player, asked whether a mark may sit in the middle of its
## alley: "Mouth only".)* The day's mark is placed on one of these tiles and moved to another of them
## (`ResistanceDirector`), and nothing the city puts down for looks hides one (`TakenGround`).
##
## **A through-alley's mouths** are its end tiles along its long axis, both of them across its two-tile width
## (`CityMap.alley_lots()`), so four to an alley; **a courtyard passage's** is its tile that opens onto ground that is
## neither alley nor courtyard, the street end.
##
## **The map makes it and hands it out** (`CityMap.chalk_marks()`), the same object until its tiles change. It keeps the
## map's grid and not the map, which holds it. Model: no node.

## Half a mark's own picture, round its middle: the chalk mark is 32 px square in the world and drawn round the middle of
## its tile (`ContactPoint`).
const HALF_EXTENT := Vector2(16.0, 16.0)

const _WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## The tile of each mouth, in the order of the map's alley tiles (`CityMap.tiles_of_type()`), so that a seeded draw over
## them is the same every time.
var _tiles: Array[Vector2i] = []
## Mouth -> the tile its mark stands on.
var _by_mouth: Dictionary[Vector2i, Vector2i] = {}
## Every tile of `_tiles`, as a set.
var _set: Dictionary[Vector2i, bool] = {}
## The ground each one's picture lies on.
var _pictures: Array[Rect2] = []
var _pictures_near: RectBuckets

func _init(map: CityMap) -> void:
	for mouth in map.tiles_of_type(GameEnums.TileType.ALLEY):
		if not _is_a_mouth(map, mouth):
			continue
		var tile := _one_step_in(map, mouth)
		_tiles.append(tile)
		_by_mouth[mouth] = tile
		if not _set.has(tile):
			_set[tile] = true
			_pictures.append(Rect2(map.tile_to_world(tile) - HALF_EXTENT, HALF_EXTENT * 2.0))
	_pictures_near = RectBuckets.new(_pictures)

## **The tiles a mark may stand on**, one for each mouth, so touching it within `ContactPoint.REACH` (36px) of its
## centre, 48px in from the street's edge, takes her at least 12px inside the alley. *(2026-10-10, azure-puffin, inbox
## #664, the player: "let's move the chalk mark one tile into the alley so I actually have to enter the alley to
## activate it".)*
func tiles() -> Array[Vector2i]:
	return _tiles

## Whether a mark may stand on `tile`.
func may_stand_on(tile: Vector2i) -> bool:
	return _set.has(tile)

## Whether `mouth` is an alley's mouth whose mark stands on `tile`.
func belongs_to(tile: Vector2i, mouth: Vector2i) -> bool:
	return _by_mouth.has(mouth) and _by_mouth[mouth] == tile

## Whether `picture`, a world rect, lies over any part of a mark that may stand somewhere under it.
func is_hidden_by(picture: Rect2) -> bool:
	for index in _pictures_near.near(picture):
		if _pictures[index].intersects(picture):
			return true
	return false

static func _is_a_mouth(map: CityMap, tile: Vector2i) -> bool:
	for rect in map.alley_lots():
		if not rect.has_point(tile):
			continue
		if rect.size.y >= rect.size.x:
			return tile.y == rect.position.y or tile.y == rect.end.y - 1
		return tile.x == rect.position.x or tile.x == rect.end.x - 1
	for step in _WAYS:
		var next := tile + step
		var type := map.tile_at(next)
		if type != GameEnums.TileType.ALLEY and type != GameEnums.TileType.COURTYARD \
				and map.is_walkable(next):
			return true
	return false

## One step in from `mouth` along the alley's long axis for a through-alley, and for a courtyard's passage the next tile
## toward the courtyard, which is courtyard ground where the passage is one tile long. `mouth` itself when no tile lies
## in from it.
static func _one_step_in(map: CityMap, mouth: Vector2i) -> Vector2i:
	for rect in map.alley_lots():
		if not rect.has_point(mouth):
			continue
		var step := Vector2i.ZERO
		if rect.size.y >= rect.size.x:
			step = Vector2i.DOWN if mouth.y == rect.position.y else Vector2i.UP
		else:
			step = Vector2i.RIGHT if mouth.x == rect.position.x else Vector2i.LEFT
		var inner := mouth + step
		return inner if rect.has_point(inner) else mouth
	for step in _WAYS:
		var inner := mouth + step
		var type := map.tile_at(inner)
		if (type == GameEnums.TileType.ALLEY or type == GameEnums.TileType.COURTYARD) \
				and map.is_walkable(inner):
			return inner
	return mouth
