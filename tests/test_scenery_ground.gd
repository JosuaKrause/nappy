extends RefCounted
## `SceneryGround`, which lays the regions of the ground: every tile of a region is laid into the rectangle the
## map's grid gives it, and the regions a view covers are the ones its tiles are in. It stands on the uneven grid of
## `tests/uneven_map.gd` (columns of 32 to 44 px, rows of 32 to 48 px), since on tiles of 32 px a ground that laid its
## tiles without asking the grid would look the same.
##
## What is read is what its regions tell the drawer it was handed (`draw_through()`). How a region cuts a picture into
## a rectangle is `tests/test_scenery_region.gd`'s, and which regions stand as she walks is
## `tests/test_scenery_residency.gd`'s.

const UnevenMap := preload("res://tests/uneven_map.gd")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	for mode: SceneryGround.Mode in [SceneryGround.Mode.ONE, SceneryGround.Mode.STEPPED]:
		await _test_every_tile_fills_the_rectangle_the_grid_gives_it(t, mode)
	_test_a_view_ending_on_a_tiles_line_asks_for_nothing_past_it(t)
	await _test_a_crosswalks_stripes_begin_where_its_road_begins(t)
	await _test_a_sidewalks_slabs_are_one_pattern(t)

## Two floors and no other source, in turn, so that each tile's pieces come from another picture than those of the
## tiles beside it.
func _source_at(tile: Vector2i) -> int:
	return GroundTiles.SIDEWALK if posmod(tile.x + tile.y, 2) == 0 else GroundTiles.ROAD

## A ground over `map`, standing in the tree and drawing through `drawer`, from a sheet that has `floors` side by
## side, 32 px each, and whose source on a tile is `source_at`'s.
func _ground(t: TestRunner, map: CityMap, drawer: SceneryDrawer, source_at := _source_at,
		floors: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.ROAD]) -> SceneryGround:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(32, 32)
	var texture := ImageTexture.create_from_image(Image.create(32 * floors.size(), 32, false, Image.FORMAT_RGBA8))
	for index in floors.size():
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(32, 32)
		source.margins = Vector2i(32 * index, 0)
		source.create_tile(Vector2i.ZERO)
		tiles.add_source(source, floors[index])
	var ground := SceneryGround.new()
	ground.draw_through(drawer)
	t.add_child(ground)
	ground.configure(map, source_at, tiles)
	return ground

func _test_every_tile_fills_the_rectangle_the_grid_gives_it(t: TestRunner, mode: SceneryGround.Mode) -> void:
	var map: CityMap = UnevenMap.new(Lattices.game(), Vector2i(24, 24))
	var grid := map.grid()
	var drawer := RecordingSceneryDrawer.new()
	var ground := _ground(t, map, drawer)
	ground.use_mode(mode)
	var keys: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 2), Vector2i(-1, -1)]
	for key in keys:
		ground.prepare(key)
	await t.get_tree().process_frame
	# How many px of each tile its own floor's pieces cover, each piece counted for the tile its middle is in.
	var covered := {}
	var astray := 0
	for draw in drawer.shown():
		var piece: Rect2 = draw.rect
		var tile := grid.tile_at(piece.get_center())
		var floor_drawn := GroundTiles.SIDEWALK if (draw.source as Rect2).position.x < 32.0 else GroundTiles.ROAD
		if not grid.rect_of(Rect2i(tile, Vector2i.ONE)).encloses(piece) or floor_drawn != _source_at(tile):
			astray += 1
		covered[tile] = float(covered.get(tile, 0.0)) + piece.size.x * piece.size.y
	var filled := 0
	for key in keys:
		var tiles := Rect2i(key * SceneryGround.CHUNK_TILES, Vector2i(SceneryGround.CHUNK_TILES, SceneryGround.CHUNK_TILES))
		for y in range(tiles.position.y, tiles.end.y):
			for x in range(tiles.position.x, tiles.end.x):
				var size := grid.size_of(Vector2i(x, y))
				filled += int(covered.get(Vector2i(x, y), 0.0) == size.x * size.y)
	var asked := keys.size() * SceneryGround.CHUNK_TILES * SceneryGround.CHUNK_TILES
	t.check(astray == 0, "in mode %d every piece lies in its own tile's rectangle (%d do not)" % [mode, astray])
	t.check(filled == asked and covered.size() == asked,
			"in mode %d every tile's floor fills its rectangle (%d of %d)" % [mode, filled, asked])
	ground.free()

## A region covers eight tiles a side, so the view that ends exactly where the ninth column or row starts needs the
## first region alone, and one a px longer needs the next one too.
func _test_a_view_ending_on_a_tiles_line_asks_for_nothing_past_it(t: TestRunner) -> void:
	var map: CityMap = UnevenMap.new(Lattices.game(), Vector2i(24, 24))
	var ground := _ground(t, map, SceneryDrawer.new())
	var line := map.grid().start_of(Vector2i(SceneryGround.CHUNK_TILES, SceneryGround.CHUNK_TILES))
	var first: Array[Vector2i] = [Vector2i(0, 0)]
	t.check(ground.keys_in(Rect2(Vector2.ZERO, line)) == first, "a view ending on the region's far lines is in it alone")
	t.check(ground.keys_in(Rect2(Vector2.ZERO, line + Vector2(1.0, 0.0))) == ([Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i]),
			"a px further east it reaches the region to the east")
	t.check(ground.keys_in(Rect2(Vector2.ZERO, line + Vector2(0.0, 1.0))) == ([Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i]),
			"a px further south it reaches the region to the south")
	t.check(ground.keys_in(Rect2(line, Vector2.ONE)) == ([Vector2i(1, 1)] as Array[Vector2i]),
			"and a view starting on the lines is in the region past them")
	ground.free()

## **A sidewalk's slabs are one pattern**: on the game's streets, whose tiles are no whole number of slabs, the
## kerb, a cracked slab and the plain paving of a junction box's corner and of the sidewalk beside a block are
## all cut from the picture at the place their row of the street gives them. Every piece's place in the picture less
## its place in the world is the same down each band, a slab's picture down (32 px), and the same along it but for
## whole slabs (`GroundPieces.slab_width()`). Read of a street running across, whose curb is 72 px down, and of the
## block south of it, whose rows start 240 px down.
func _test_a_sidewalks_slabs_are_one_pattern(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Vector2i(24, 24))
	var across := Lattices.game().across()
	var source_at := func(tile: Vector2i) -> int:
		var offset := across.offset_at(tile.y)
		if across.is_road(offset):
			return GroundTiles.ROAD
		if tile.x % 3 == 0:
			return GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A
		if offset == across.road_start() - 1:
			return GroundTiles.SIDEWALK_KERB_S
		return GroundTiles.SIDEWALK
	var drawer := RecordingSceneryDrawer.new()
	var floors: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A,
			GroundTiles.SIDEWALK_KERB_S, GroundTiles.ROAD]
	var ground := _ground(t, map, drawer, source_at, floors)
	ground.prepare(Vector2i.ZERO)
	ground.prepare(Vector2i(0, 1))
	await t.get_tree().process_frame
	var asked := 0
	var off := 0
	for draw in drawer.shown():
		var piece: Rect2 = draw.rect
		var picture: Rect2 = draw.source
		if picture.position.x >= 96.0:
			continue
		asked += 1
		var from_row := across.start_px(0) + across.px_of(across.road_start()) \
				if across.offset_at(map.world_to_tile(piece.get_center()).y) >= 0 else across.end_px(0)
		var down := fposmod(piece.position.y - from_row - picture.position.y, 32.0)
		var along := fposmod(piece.position.x - picture.position.x, GroundPieces.slab_width(GroundTiles.SIDEWALK))
		off += int(not is_zero_approx(down) or not is_zero_approx(along))
	t.check(asked > 0 and off == 0, "every piece of the paving falls in with the rest (%d of %d do not)" % [off, asked])
	ground.free()

## **A crosswalk's stripes begin where its road begins** (`GroundPieces.repeats_from_its_road()`): over the road of
## the first street running across, on the game's streets, whose road starts 72 px down, a sidewalk's width that is
## not a whole repeat of the picture, every piece of the crossing's floor that starts at the road's edge is cut from
## the picture's top, so the stripes start whole at the curb rather than on the sliver the world's repeat leaves there.
func _test_a_crosswalks_stripes_begin_where_its_road_begins(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Vector2i(24, 24))
	var across := Lattices.game().across()
	var road_from := across.start_px(0) + across.px_of(across.road_start())
	var source_at := func(tile: Vector2i) -> int:
		return GroundTiles.CROSSING_H if across.is_road(across.offset_at(tile.y)) else GroundTiles.SIDEWALK
	var drawer := RecordingSceneryDrawer.new()
	var floors: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.CROSSING_H]
	var ground := _ground(t, map, drawer, source_at, floors)
	ground.prepare(Vector2i.ZERO)
	await t.get_tree().process_frame
	var at_the_curb := 0
	var cut_from_the_top := 0
	for draw in drawer.shown():
		var piece: Rect2 = draw.rect
		var picture: Rect2 = draw.source
		if picture.position.x < 32.0 or not is_equal_approx(piece.position.y, road_from):
			continue
		at_the_curb += 1
		cut_from_the_top += int(is_zero_approx(picture.position.y))
	t.check(fmod(road_from, 32.0) != 0.0, "the road starts off the picture's repeat (%.0f px)" % road_from)
	t.check(at_the_curb > 0 and cut_from_the_top == at_the_curb,
			"every piece of the crossing at the curb is cut from the picture's top (%d of %d)"
			% [cut_from_the_top, at_the_curb])
	ground.free()
