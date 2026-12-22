extends RefCounted
## How a region of the ground draws its tiles into the rectangles a grid gives them (`SceneryRegion`, with the
## cut of a repeating picture, `RectCut`, and the kind each source is laid as, `GroundPieces`): on a grid whose
## tiles are not 32 px, the way a street's will be, every picture is drawn unscaled, the pieces of a region
## leave no gap and lay no floor twice, a floor runs on over a tile's line from the world's own 32 px, an edge
## lies flush on the side its band's line is on and runs on along it from tile to tile, a road's whole center line
## lies down its tile's middle, and a mark lies on its tile's middle. That each source is laid as the kind and on
## the side its picture asks for is `tests/test_ground_pieces.gd`'s.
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
	await _test_a_line_runs_on_from_tile_to_tile(t)
	await _test_a_whole_center_line_lies_down_the_middle(t)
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
	for source: int in [GroundTiles.SIDEWALK, GroundTiles.ROAD, GroundTiles.ROAD_MAIN, GroundTiles.GRASS,
			GroundTiles.SIDEWALK_KERB_E, GroundTiles.SIDEWALK_KERB_N, GroundTiles.SIDEWALK_KERB_W,
			GroundTiles.SIDEWALK_KERB_S, GroundTiles.ROAD_LINE_W, GroundTiles.ROAD_LINE_E,
			GroundTiles.ROAD_LINE_N, GroundTiles.ROAD_LINE_S,
			GroundTiles.CROSSING_MAIN_S, GroundTiles.CROSSING_MAIN_W, GroundTiles.SIDEWALK_CRACKED_BROKEN_A,
			GroundTiles.ROAD_CRACKED_BROKEN_A]:
		sources.append(source)
	return _sheet(sources)

## Every tile of the grid's first eight columns and seven rows, each a different kind of ground in turn.
func _a_street_of_every_kind() -> Dictionary:
	var kinds: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_E, GroundTiles.ROAD,
			GroundTiles.ROAD_LINE_W, GroundTiles.GRASS, GroundTiles.SIDEWALK_KERB_N,
			GroundTiles.CROSSING_MAIN_S, GroundTiles.SIDEWALK_CRACKED_BROKEN_A, GroundTiles.ROAD_MIDDLE_UP,
			GroundTiles.CROSSING_MAIN_W, GroundTiles.ROAD_MIDDLE_ACROSS]
	var laid := {}
	for y in ROWS.size():
		for x in COLUMNS.size():
			laid[Vector2i(x, y)] = kinds[(x + 3 * y) % kinds.size()]
	return laid

func _test_a_tile_of_a_blocks_size_is_its_picture(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var even := TileGrid.even()
	var kinds: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_E, GroundTiles.SIDEWALK_CRACKED_BROKEN_A]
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
		if GroundPieces.kind_of(source) == GroundPieces.Kind.MARK:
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
	# Column 0 is 40 px wide and row 2 is 48 px deep.
	var laid := {Vector2i(0, 4): GroundTiles.SIDEWALK_KERB_E, Vector2i(1, 4): GroundTiles.SIDEWALK_KERB_W,
			Vector2i(2, 2): GroundTiles.SIDEWALK_KERB_N, Vector2i(2, 3): GroundTiles.SIDEWALK_KERB_S}
	var region := _region_with(t, laid, grid, drawer)
	await t.get_tree().process_frame
	for tile: Vector2i in laid:
		var source: int = laid[tile]
		var side := GroundPieces.line_side(source)
		var rect := grid.rect_of(Rect2i(tile, Vector2i.ONE))
		# The 32 px of the rectangle against the side the kerb's road is on.
		var band := rect
		if side.x != 0:
			band = Rect2(rect.end.x - PICTURE if side.x > 0 else rect.position.x, rect.position.y, PICTURE, rect.size.y)
		else:
			band = Rect2(rect.position.x, rect.end.y - PICTURE if side.y > 0 else rect.position.y, rect.size.x, PICTURE)
		var area := 0.0
		var flush := true
		for draw in _pieces_of(drawer, region, source):
			var piece: Rect2 = draw.rect
			area += piece.size.x * piece.size.y
			var from := _laid_from(draw)
			flush = flush and band.encloses(piece) \
					and (from.x == band.position.x if side.x != 0 else from.y == band.position.y)
		t.check(area == band.size.x * band.size.y and flush,
				"the kerb with its road on side %s fills the 32 px against that side of its tile, whole across" % side)
	region.free()

## The dotted lines of the main road's crossing run along its tiles, which across a road are not 32 px long: three
## tiles side by side in a row for the line running across, and two down a column for the one running up.
func _test_a_line_runs_on_from_tile_to_tile(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	var laid := {Vector2i(2, 0): GroundTiles.CROSSING_MAIN_S, Vector2i(3, 0): GroundTiles.CROSSING_MAIN_S,
			Vector2i(4, 0): GroundTiles.CROSSING_MAIN_S, Vector2i(0, 2): GroundTiles.CROSSING_MAIN_W,
			Vector2i(0, 3): GroundTiles.CROSSING_MAIN_W}
	var region := _region_with(t, laid, grid, drawer)
	await t.get_tree().process_frame
	for source: int in [GroundTiles.CROSSING_MAIN_S, GroundTiles.CROSSING_MAIN_W]:
		var along := 0 if GroundPieces.line_side(source).x == 0 else 1
		var phases := {}
		for draw in _pieces_of(drawer, region, source):
			phases[fposmod(_laid_from(draw)[along], PICTURE)] = true
		t.check(phases.size() == 1, "the dotted line %d is one run over its tiles' joints, not started again at"
				% source + " each (%s)" % [phases.keys()])
	region.free()

## A tile with a road's whole center line: its two halves meet on the tile's middle and nothing of either lies
## past it, on a tile wider than the picture and on one whose halves are narrower than it.
func _test_a_whole_center_line_lies_down_the_middle(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	var up := Vector2i(3, 0)
	var across := Vector2i(0, 2)
	var region := _region_with(t, {up: GroundTiles.ROAD_MIDDLE_UP, across: GroundTiles.ROAD_MIDDLE_ACROSS},
			grid, drawer)
	await t.get_tree().process_frame
	var middle_up := grid.middle_of(up).x
	var middle_across := grid.middle_of(across).y
	var ends := {GroundTiles.ROAD_LINE_E: [0, middle_up - PICTURE], GroundTiles.ROAD_LINE_W: [0, middle_up],
			GroundTiles.ROAD_LINE_S: [1, middle_across - PICTURE], GroundTiles.ROAD_LINE_N: [1, middle_across]}
	for source: int in ends:
		var axis: int = ends[source][0]
		var from: float = ends[source][1]
		var pieces := _pieces_of(drawer, region, source)
		t.check(not pieces.is_empty() and pieces.all(func(draw: Dictionary) -> bool:
				return _laid_from(draw)[axis] == from),
				"the half line %d is flush against the middle of its tile, at %.0f" % [source, from])
		var rect := grid.rect_of(Rect2i(up if axis == 0 else across, Vector2i.ONE))
		t.check(pieces.all(func(draw: Dictionary) -> bool: return rect.encloses(draw.rect as Rect2)),
				"and no part of it leaves the tile")
	region.free()

func _test_a_mark_lies_on_the_middle_of_its_tile(t: TestRunner) -> void:
	var grid := _grid()
	var drawer := RecordingSceneryDrawer.new()
	# 44 by 48 px, so the middle is off the corner on both axes. A crack in asphalt, which is laid in no slabs;
	# where one in a sidewalk's slabs stands is `tests/test_scenery_ground.gd`'s.
	var tile := Vector2i(2, 2)
	var region := _region_with(t, {tile: GroundTiles.ROAD_CRACKED_BROKEN_A}, grid, drawer)
	await t.get_tree().process_frame
	var marks := _pieces_of(drawer, region, GroundTiles.ROAD_CRACKED_BROKEN_A)
	t.check(marks.size() == 1 and marks[0].rect == Rect2(grid.middle_of(tile) - Vector2(16.0, 16.0), Vector2(PICTURE, PICTURE)),
			"a crack is one whole picture on the middle of its tile")
	t.check(drawer.shown_on(region)[-1].rect == marks[0].rect, "and lies over the floor it marks")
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
