class_name GroundSheet
extends RefCounted
## **Where each of the ground's pictures lies on the one composed sheet** (`GroundLayers.build_tile_set()`):
## the sheet's texture, and for a source of the tile set and a cell of its picture the rectangle of the sheet
## it is, in texels. The ground draws each picture from the sheet into the rectangle a tile has; the tile set
## is only where the sheet and its sources are kept, and nothing is laid through it.

var _tile_set: TileSet
var _texture: Texture2D = null
## Each answered picture, keyed by source and cell.
var _pictures: Dictionary = {}

## A sheet over `tile_set`, the one `GroundLayers.build_tile_set()` composed; a null tile set has no pictures.
func _init(tile_set: TileSet) -> void:
	_tile_set = tile_set
	if tile_set == null:
		return
	for index in tile_set.get_source_count():
		var source := tile_set.get_source(tile_set.get_source_id(index)) as TileSetAtlasSource
		if source != null and source.texture != null:
			_texture = source.texture
			break

## The sheet every picture is drawn from, or null where the tile set composed none.
func texture() -> Texture2D:
	return _texture

## The rectangle of the sheet that cell `coords` of source `source_id` is, or an empty rectangle where the tile
## set has no such picture.
func picture(source_id: int, coords: Vector2i) -> Rect2:
	var key := (source_id << 12) | (coords.y << 6) | coords.x
	if _pictures.has(key):
		return _pictures[key]
	var found := Rect2()
	if _tile_set != null and _tile_set.has_source(source_id):
		var source := _tile_set.get_source(source_id) as TileSetAtlasSource
		if source != null and source.texture != null and source.has_tile(coords):
			found = Rect2(source.get_tile_texture_region(coords))
	_pictures[key] = found
	return found
