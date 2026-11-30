extends RefCounted
## `GroundTilePictures`: a ground tile's picture as the street's tile set holds it, over a small
## tile set built here (one source with one tile) behind a bare `SceneryGround`. The real composed
## set is the ground compositor's own suite's; what is held here is that a tile is the first tile of
## its source's sheet at the tile's own size, that a source the set does not have answers null, and
## that a set composed afresh (a day's repaint) is answered from, not the one before it.

const TILE := 32
const SOURCE := 5

func run(t: TestRunner) -> void:
	_test_a_tile_is_its_sources_first_tile(t)
	_test_a_source_the_set_does_not_have_answers_null(t)
	_test_a_new_set_replaces_the_old_ones_pictures(t)
	_test_no_ground_answers_null(t)

## A tile set with one source, `SOURCE`, a sheet `width` wide, one tile at (0, 0).
func _tile_set(width: int) -> TileSet:
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(width, TILE, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(TILE, TILE)
	source.create_tile(Vector2i.ZERO)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, SOURCE)
	return tile_set

func _ground(tile_set: TileSet) -> SceneryGround:
	var ground := SceneryGround.new()
	ground.configure(null, Callable(), tile_set)
	return ground

func _test_a_tile_is_its_sources_first_tile(t: TestRunner) -> void:
	var tile_set := _tile_set(TILE * 2)
	var ground := _ground(tile_set)
	var pictures := GroundTilePictures.new(ground)
	var picture := pictures.tile(SOURCE)
	var source := tile_set.get_source(SOURCE) as TileSetAtlasSource
	t.check(picture != null and picture.get_size() == Vector2(TILE, TILE),
			"the tile is a picture of the tile's own size")
	var region := picture as AtlasTexture
	t.check(region != null and region.atlas == source.texture
			and region.region == Rect2(0.0, 0.0, TILE, TILE),
			"a region of its source's sheet, the first tile")
	t.check(region != null and region.filter_clip,
			"clipped to its region, so a neighbour tile's pixel is not sampled across its edge")
	t.check(pictures.tile(SOURCE) == picture, "asked again, it is the same picture")
	ground.free()

func _test_a_source_the_set_does_not_have_answers_null(t: TestRunner) -> void:
	var ground := _ground(_tile_set(TILE))
	t.check(GroundTilePictures.new(ground).tile(SOURCE + 1) == null, "a source the set lacks has no picture")
	ground.free()

func _test_a_new_set_replaces_the_old_ones_pictures(t: TestRunner) -> void:
	var ground := _ground(_tile_set(TILE))
	var pictures := GroundTilePictures.new(ground)
	var before := pictures.tile(SOURCE)
	var composed := _tile_set(TILE * 3)
	ground.configure(null, Callable(), composed)
	var after := pictures.tile(SOURCE)
	var source := composed.get_source(SOURCE) as TileSetAtlasSource
	t.check(after != before and (after as AtlasTexture).atlas == source.texture,
			"a day's repaint composes a new set, and the picture is the new set's")
	ground.free()

func _test_no_ground_answers_null(t: TestRunner) -> void:
	t.check(GroundTilePictures.new().tile(SOURCE) == null, "a world with no ground has no tile pictures")
