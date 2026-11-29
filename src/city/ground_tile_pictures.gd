class_name GroundTilePictures
extends RefCounted
## **A ground tile as the street's tile map draws it**, for a picture that names a piece of ground
## (the crosswalk, the alley's floor) rather than a thing standing on it (`HintPictures`). A crosswalk
## or an alley tile is not a baked region of its own: it exists only as a tile of the set the street's
## `TileMapLayer`s draw (`SceneryGround.tile_set()`, composed at runtime by
## `GroundLayers.build_tile_set()`), so this answers from that set's own sheet and never puts the
## tile's layers together a second time.
##
## **One answer per source of the set it came from**: a day's repaint composes a new set, and the
## pictures of the one before it are dropped the next time a tile is asked for. With no ground behind
## it (a world with no city) every answer is null.

var _ground: SceneryGround
var _tile_set: TileSet = null
var _pictures: Dictionary = {}

func _init(ground: SceneryGround = null) -> void:
	_ground = ground

## The picture of the tile of ground `source_id` (`GroundTiles`): a region of its source's sheet, at
## the tile's own size, the first tile of the source. Null for a source the set does not have.
func tile(source_id: int) -> Texture2D:
	if _ground == null:
		return null
	var tile_set := _ground.tile_set()
	if tile_set != _tile_set:
		_tile_set = tile_set
		_pictures.clear()
	if tile_set == null or not tile_set.has_source(source_id):
		return null
	if _pictures.has(source_id):
		var kept: Texture2D = _pictures[source_id]
		return kept
	var source := tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null or not source.has_tile(Vector2i.ZERO):
		return null
	var picture := AtlasTexture.new()
	picture.atlas = source.texture
	picture.region = Rect2(source.get_tile_texture_region(Vector2i.ZERO))
	# So a neighbour tile's pixel on the sheet is never sampled across this tile's edge: the bubble
	# filters linearly, and four of these laid side by side would show a seam (as `AtlasLibrary.region()`).
	picture.filter_clip = true
	_pictures[source_id] = picture
	return picture
