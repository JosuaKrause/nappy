extends RefCounted
## How a region of the ground draws its tiles into the rectangles a grid gives them (`SceneryRegion`, with the
## cut of a repeating picture, `RectCut`, and the kind each source is laid as, `GroundPieces`): on a grid whose
## tiles are not 32 px, as a street's are not, every picture is drawn unscaled, the pieces of a region
## leave no gap and lay no floor twice, a floor runs on over a tile's line, an edge lies flush on its side, a mark lies on
## its tile's middle, and what lies over a tile is drawn after its floor. Which source has which floor is
## `tests/test_ground_pieces.gd`'s, and where a curb or a crossing lies `tests/test_ground_paving.gd`'s.
##
## Only the region is real. The sheet it draws from is a tile set of one-cell sources over a blank texture, since
## which picture a source is lies in the art, and the drawer is the recording one every owner of drawn pictures
## is tested with, so the check reads the rectangles the region asks to be filled.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

## The widths and heights of the tiles of the grid the region is laid on: a street running up is wider than a
## block's tile across it and a street running across is deeper, so each is a pattern of 32 to 48 px.
const COLUMNS: Array[int] = [40, 40, 44, 40, 44, 40, 40, 32]
const ROWS: Array[int] = [36, 36, 48, 48, 36, 36, 32]
const PICTURE := 32.0

func run(t: TestRunner) -> void:
	await _test_a_tile_of_a_blocks_size_is_its_picture(t)
	await _test_a_region_of_uneven_tiles_has_no_gap_and_lays_nothing_twice(t)
	await _test_the_pieces_are_unscaled_and_a_floor_runs_on_over_a_line(t)
	await _test_an_edge_lies_flush_on_its_line(t)
	await _test_what_lies_over_a_tile_is_drawn_after_its_floor(t)
	await _test_a_mark_lies_on_the_middle_of_its_tile(t)
	_test_a_cut_follows_the_pictures_own_edge(t)

## A sheet over one-cell sources `sources`, each 32 px across and laid side by side on one blank texture.
func _sheet(sources: Array[int]) -> GroundSheet:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(32, 32)
	var texture := ImageTexture.create_from_image(
			Image.create(32 * sources.size(), 32, false, Image.FORMAT_RGBA8))
	for index in sources.size():
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(32, 32)
		source.margins = Vector2i(32 * index, 0)
		source.create_tile(Vector2i.ZERO)
		tiles.add_source(source, sources[index])
	return GroundSheet.new(tiles)

func _grid() -> TileGrid:
	return TileGrid.new(TileAxis.new(COLUMNS), TileAxis.new(ROWS))

## Where in the world's px the picture a piece shows starts, were it laid whole: the piece's own place less how far
## into its picture it is drawn from. Pieces of one run of a line agree on it, a whole picture apart. The sheet's
## pictures lie side by side in x from 0, so a place on it is its picture's number of 32 px and the place in it.
func _laid_from(draw: Dictionary) -> Vector2:
	var rect: Rect2 = draw.rect
	var source: Rect2 = draw.source
	return rect.position - Vector2(fposmod(source.position.x, PICTURE), source.position.y)

## The pieces `region` shows that come from `source`'s picture, found by where `_region_with()`'s sheet has it.
func _pieces_of(drawer: RecordingSceneryDrawer, region: SceneryRegion, source: int) -> Array[Dictionary]:
	var picture := _sheet_of_every_source().picture(source, Vector2i.ZERO)
	return drawer.shown_on(region).filter(func(draw: Dictionary) -> bool:
			return picture.encloses(draw.source as Rect2))

## A region standing in the tree, drawing through `drawer`, with the tiles of `laid` laid on `grid`.
func _region_with(t: TestRunner, laid: Dictionary, grid: TileGrid, drawer: SceneryDrawer
		) -> SceneryRegion:
	var region := SceneryRegion.new()
	region.use_sheet(_sheet_of_every_source(), drawer)
	t.add_child(region)
	for tile: Vector2i in laid:
		region.lay(tile, Rect2(grid.start_of(tile), grid.size_of(tile)), laid[tile], Vector2i.ZERO)
	return region

## The sheet every region here draws from.
func _sheet_of_every_source() -> GroundSheet:
	var sources: Array[int] = []
	for source: int in [GroundTiles.SIDEWALK, GroundTiles.ROAD, GroundTiles.PRECINCT, GroundTiles.GRASS,
			GroundTiles.BULKHEAD, GroundTiles.FENCE]:
		sources.append(source)
	return _sheet(sources)

## Every tile of the grid's first eight columns and seven rows, each a different kind of ground in turn.
func _a_street_of_every_kind() -> Dictionary:
	var kinds: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_E, GroundTiles.ROAD, GroundTiles.BULKHEAD,
			GroundTiles.GRASS, GroundTiles.ROAD_CRACKED_BROKEN_A, GroundTiles.FENCE]
	var laid := {}
	for y in ROWS.size():
		for x in COLUMNS.size():
			laid[Vector2i(x, y)] = kinds[(x + 3 * y) % kinds.size()]
	return laid

func _test_a_tile_of_a_blocks_size_is_its_picture(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var even := TileGrid.even()
	var kinds: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.BULKHEAD, GroundTiles.GRASS]
	var laid := {Vector2i(2, 3): kinds[0], Vector2i(3, 3): kinds[1], Vector2i(4, 3): kinds[2]}
	var region := _region_with(t, laid, even, drawer)
	await t.get_tree().process_frame
	var pieces := drawer.shown_on(region)
	t.check(pieces.size() == laid.size(),
			"a tile that is its picture's own size is one piece, whatever its kind (%d for %d)"
			% [pieces.size(), laid.size()])
	var all_whole := true
	for tile: Vector2i in laid:
		all_whole = all_whole and pieces.any(func(piece: Dictionary) -> bool:
				return piece.rect == Rect2(even.start_of(tile), even.size_of(tile)))
	t.check(all_whole, "and the piece is the tile's own rectangle")
	region.free()

func _test_a_region_of_uneven_tiles_has_no_gap_and_lays_nothing_twice(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	var laid := _a_street_of_every_kind()
	var region := _region_with(t, laid, grid, drawer)
	await t.get_tree().process_frame
	var bounds := grid.rect_of(Rect2i(0, 0, COLUMNS.size(), ROWS.size()))
	var covered := PackedInt32Array()
	covered.resize(int(bounds.size.x * bounds.size.y))
	var outside := 0
	for draw in drawer.shown_on(region):
		var rect: Rect2 = draw.rect
		if not bounds.encloses(rect):
			outside += 1
		for y in range(int(rect.position.y), int(rect.end.y)):
			for x in range(int(rect.position.x), int(rect.end.x)):
				covered[y * int(bounds.size.x) + x] += 1
	var gaps := 0
	var twice := 0
	var marks: Array[Rect2] = []
	for tile: Vector2i in laid:
		var source: int = laid[tile]
		if GroundPieces.kind_of(source) in [GroundPieces.Kind.MARK, GroundPieces.Kind.OPEN_EDGE]:
			marks.append(grid.rect_of(Rect2i(tile, Vector2i.ONE)))
	for y in int(bounds.size.y):
		for x in int(bounds.size.x):
			var count := covered[y * int(bounds.size.x) + x]
			gaps += int(count == 0)
			# A crack or a tile of grass lies over its floor, so under one a pixel is covered twice, and nowhere else.
			var under_a_mark := marks.any(func(mark: Rect2) -> bool: return mark.has_point(Vector2(x, y)))
			twice += int(count > (2 if under_a_mark else 1))
	t.check(drawer.shown_on(region).size() > laid.size() and marks.size() > 1,
			"the street has tiles cut in parts and marks, so the check is not vacuous")
	t.check(outside == 0, "no piece reaches outside the region's tiles")
	t.check(gaps == 0, "the pieces leave no gap in the region (%d px bare)" % gaps)
	t.check(twice == 0, "no floor is laid twice (%d px)" % twice)
	region.free()

func _test_the_pieces_are_unscaled_and_a_floor_runs_on_over_a_line(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	var laid := {}
	for x in COLUMNS.size():
		laid[Vector2i(x, 2)] = GroundTiles.SIDEWALK
	var region := _region_with(t, laid, grid, drawer)
	await t.get_tree().process_frame
	var unscaled := true
	var on_the_worlds_grid := true
	var pictures_edge := true
	for draw in drawer.shown_on(region):
		var rect: Rect2 = draw.rect
		var source: Rect2 = draw.source
		unscaled = unscaled and source.size == rect.size
		# The sheet's one picture is at x 0 to 32: a part is drawn from where the world's own 32 px repeat
		# would have it, and never from past the picture's edge.
		on_the_worlds_grid = on_the_worlds_grid and is_equal_approx(source.position.x, fposmod(rect.position.x, PICTURE))
		pictures_edge = pictures_edge and Rect2(0.0, 0.0, PICTURE, PICTURE).encloses(source)
	t.check(not drawer.shown_on(region).is_empty() and unscaled,
			"every piece is drawn at the picture's own size, none stretched")
	t.check(on_the_worlds_grid, "a floor's picture lies on the world's own 32 px, so it runs on over a tile's line")
	t.check(pictures_edge, "no piece is drawn from beyond its picture")
	region.free()

func _test_an_edge_lies_flush_on_its_line(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	# 44 px wide and 48 deep, so both edges have room beside them.
	var wall := Vector2i(2, 2)
	var fence := Vector2i(4, 3)
	var region := _region_with(t, {wall: GroundTiles.BULKHEAD, fence: GroundTiles.FENCE}, grid, drawer)
	await t.get_tree().process_frame
	for piece in _pieces_of(drawer, region, GroundTiles.BULKHEAD):
		t.check(is_equal_approx((piece.rect as Rect2).end.y, grid.rect_of(Rect2i(wall, Vector2i.ONE)).end.y),
				"the sea wall stands on the south side of its tile")
	for piece in _pieces_of(drawer, region, GroundTiles.FENCE):
		t.check(is_equal_approx((piece.rect as Rect2).position.x, grid.rect_of(Rect2i(fence, Vector2i.ONE)).position.x),
				"the fence stands on the west side of its tile")
	t.check(_pieces_of(drawer, region, GroundTiles.PRECINCT).size() > 0 and _pieces_of(drawer, region, GroundTiles.GRASS).size() > 0,
			"and what is left of each tile is the floor beside it")
	region.free()

## What `GroundPaving` lays over a tile is drawn over the tile's floor, cut where it is told to and from its own place in its
## picture.
func _test_what_lies_over_a_tile_is_drawn_after_its_floor(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var region := _region_with(t, {Vector2i(1, 1): GroundTiles.SIDEWALK}, _grid(), drawer)
	region.put(GroundTiles.ROAD, Rect2(50.0, 40.0, 10.0, 8.0), Vector2(44.0, 40.0))
	await t.get_tree().process_frame
	var last: Dictionary = drawer.shown_on(region)[-1]
	var at := (last.source as Rect2).position - _sheet_of_every_source().picture(GroundTiles.ROAD, Vector2i.ZERO).position
	t.check(last.rect == Rect2(50.0, 40.0, 10.0, 8.0) and at == Vector2(6.0, 0.0),
			"a thing's part is drawn last, from as far into its picture as it is from where the picture starts")
	region.free()

func _test_a_mark_lies_on_the_middle_of_its_tile(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	# 44 by 48 px, so the middle is off the corner on both axes.
	var tile := Vector2i(2, 2)
	var region := _region_with(t, {tile: GroundTiles.GRASS}, grid, drawer)
	await t.get_tree().process_frame
	var marks := _pieces_of(drawer, region, GroundTiles.GRASS)
	t.check(marks[-1].rect == Rect2(grid.middle_of(tile) - Vector2(16.0, 16.0), Vector2(PICTURE, PICTURE)),
			"a tile of grass is one whole picture on the middle of its tile, over the plain grass")
	region.free()

func _test_a_cut_follows_the_pictures_own_edge(t: TestRunner) -> void:
	var period := Vector2(PICTURE, PICTURE)
	t.check(RectCut.parts(Rect2(64.0, 32.0, 32.0, 32.0), period).size() == 1,
			"a rectangle that is one repeat of the picture is one part")
	t.check(RectCut.parts(Rect2(72.0, 32.0, 40.0, 32.0), period).size() == 2,
			"a rectangle across the picture's edge on one axis is two parts")
	var four := RectCut.parts(Rect2(72.0, 70.0, 40.0, 36.0), period)
	var area := 0.0
	for part in four:
		area += part.size.x * part.size.y
	t.check(four.size() == 4 and is_equal_approx(area, 40.0 * 36.0),
			"across it on both axes it is four parts that fill the rectangle")
	t.check(RectCut.offset_of(Vector2(72.0, 70.0), period) == Vector2(8.0, 6.0),
			"a part begins where the repeat has got to")
	t.check(RectCut.offset_of(Vector2(-8.0, -1.0), period) == Vector2(24.0, 31.0),
			"and a place before the origin counts from the repeat before it")
