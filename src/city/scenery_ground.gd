class_name SceneryGround
extends Node2D
## Freeable regions of the ground, each the pictures of its tiles drawn into the rectangles the map's grid
## gives them (`SceneryRegion`), from the one composed sheet of a loading-time TileSet. Queries expose resident
## cells; the CityMap remains the complete source of ground and gameplay facts.

## A region is this many tiles a side, whatever their size in px: its bounds are the grid's (`bounds()`).
const CHUNK_TILES := 8
## The tiles a side that one step of STEPPED lays, so a step prepares a quarter of the region's pieces and
## never lays an earlier one again. The drawing is not spread out: a region is one retained drawing, so the
## frame of each step draws every piece laid so far.
const STEP_TILES := 4
## How SceneryResidency schedules a needed region's preparation; laziness, nearby-only and the
## load/unload boundaries are the same in all three. ALL prepares every needed region whole in
## the frame that needs it, as many as the residency's soft budget allows, the rest in the
## following frames, each under its own budget; ONE prepares at most one whole region a frame, the rest waiting for
## following frames; STEPPED lays one region over frames, a quadrant (`STEP_TILES`) a frame. The
## values are the `--ground-mode` numbers (docs/playtests/2026-10-03-tawny-stork.md).
enum Mode { ALL = 1, ONE = 2, STEPPED = 3 }
## Handed in by the city before it builds (`--ground-mode`, `use_mode()`); a test hands it to an
## empty ground.
var _mode: Mode = Mode.ONE
## The tile set the regions are laid from: the scene's own until `configure()` hands in the one
## composed for the run (`tile_set()`).
@export var _tile_set: TileSet
## Where each picture lies on the composed sheet, made by `configure()` from the tile set.
var _sheet := GroundSheet.new(null)
## What every region's pictures and the splash's strips are laid through; the city hands in its own (`draw_through()`).
var _drawer := SceneryDrawer.new()
## The whole regions laid now, each a `SceneryRegion` keyed by its region (`key_for()`).
var _chunks: Dictionary = {}
## Each pending key owns exactly one unfinished region, standing in the tree where it will be drawn.
## Only `_chunks` owns complete regions.
var _pending: Dictionary = {}
var _map: CityMap
## Where every tile of the map lies, handed out by the map at `configure()`: the rectangle each tile is drawn
## into and the tiles a region and a view cover.
var _grid: TileGrid
## Which source each tile is painted from, asked of the city that owns the answer
## (`City.scenery_ground_source()`), handed in by `configure()`.
var _source_of := Callable()
## Whole-region prepare() time: every preparation in ALL and ONE, the guard's alone in STEPPED,
## whose ordinary quadrant steps use worst_step_usec.
var worst_prepare_usec := 0
var worst_step_usec := 0
## One pausable city clock, which the south water's tile and the buildings' vents follow
## (`elapsed()`).
var _elapsed := 0.0
## The south water's one live tile, which every water surface a chunk stands up draws from: made
## with the first surface (`_water_tile()`), kept drawing while any surface stands.
var _tile: SouthWaterTile = null

func _process(delta: float) -> void:
	_elapsed += delta
	if _tile == null:
		return
	_tile.set_clock(_elapsed)
	_tile.keep_drawing(_water_stands())

## Whether a laid or half-laid region stands a water surface now.
func _water_stands() -> bool:
	for layer: SceneryRegion in _chunks.values() + _pending_layers():
		for child: Node in layer.get_children():
			if child is SceneryWater or child is SeaWallSplash:
				return true
	return false

## The south water's tile, made and added on first use, on the city clock.
func _water_tile() -> SouthWaterTile:
	if _tile == null:
		_tile = SouthWaterTile.new()
		_tile.set_clock(_elapsed)
		add_child(_tile)
	return _tile

func configure(map: CityMap, source_of: Callable, composed: TileSet) -> void:
	clear()
	_map = map
	_grid = map.grid()
	_source_of = source_of
	_tile_set = composed
	_sheet = GroundSheet.new(composed)

## Hands the ground what every region's pictures are laid through, before it lays anything.
func draw_through(through: SceneryDrawer) -> void:
	_drawer = through

## The tile set the regions are laid from.
func tile_set() -> TileSet:
	return _tile_set

## The city's clock in seconds, which the south water's outlines and the buildings' vents follow.
func elapsed() -> float:
	return _elapsed

## How a needed region's preparation is scheduled (`Mode`).
func mode() -> Mode:
	return _mode

## Hands in how a needed region's preparation is scheduled, before the ground lays anything.
func use_mode(scheduled: Mode) -> void:
	_mode = scheduled

## The whole regions laid now: a `SceneryRegion` for each, keyed by its region (`key_for()`).
func chunks() -> Dictionary:
	return _chunks

## The regions STEPPED is still laying, keyed by region: each a job holding its unfinished region
## (`"region"`) and the next quadrant step (`"step"`).
func pending() -> Dictionary:
	return _pending

static func key_for(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / CHUNK_TILES),
			floori(float(tile.y) / CHUNK_TILES))

## The ground region `key` covers on `grid`: the rectangle of its tiles.
static func bounds(key: Vector2i, grid: TileGrid) -> Rect2:
	return grid.rect_of(Rect2i(key * CHUNK_TILES, Vector2i(CHUNK_TILES, CHUNK_TILES)))

func keys_in(view: Rect2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	# Ground residency follows whatever view asks, including the player's own camera, which has
	# no limits and so shows the landscape past the city's edge. Keeping it view-driven avoids a
	# permanently allocated world-sized backdrop.
	if not view.has_area():
		return result
	var lo := key_for(_grid.tile_at(view.position))
	var last := _grid.tile_at(view.end)
	# A view that ends exactly on a tile's line does not reach into the tile beyond it.
	var begins := _grid.start_of(last)
	if begins.x >= view.end.x:
		last.x -= 1
	if begins.y >= view.end.y:
		last.y -= 1
	var hi := key_for(last)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			result.append(Vector2i(x, y))
	return result

## The whole region in one call. STEPPED drains the quadrant steps, so its layout is the same
## whichever way a region is reached; ALL and ONE build it as one region with one water surface, its
## pictures drawn at the frame's end.
func prepare(key: Vector2i) -> void:
	if _chunks.has(key):
		return
	var started := Time.get_ticks_usec()
	if _mode == Mode.STEPPED:
		while not prepare_step(key):
			pass
	else:
		_prepare_whole(key)
	worst_prepare_usec = maxi(worst_prepare_usec, Time.get_ticks_usec() - started)

func _prepare_whole(key: Vector2i) -> void:
	var region := _new_region(key)
	_chunks[key] = region
	var water_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []
	_lay_tiles(region, key * CHUNK_TILES, CHUNK_TILES, water_cells, wall_cells)
	_stand_water(region, water_cells)
	_stand_splash(region, wall_cells)

## An empty region for `key`, in the tree.
func _new_region(key: Vector2i) -> SceneryRegion:
	var region := SceneryRegion.new()
	region.use_sheet(_sheet, _drawer)
	region.name = "Chunk%d_%d" % [key.x, key.y]
	add_child(region)
	return region

## One bounded quadrant, for STEPPED alone. The residency owner advances each region once per
## process frame; prepare() drains it for the safety guard.
func prepare_step(key: Vector2i) -> bool:
	if _chunks.has(key):
		return true
	var started := Time.get_ticks_usec()
	if not _pending.has(key):
		_pending[key] = {"region": _new_region(key), "step": 0}
	var job: Dictionary = _pending[key]
	var region: SceneryRegion = job.region
	var side := CHUNK_TILES / STEP_TILES
	var step: int = job.step
	var origin := key * CHUNK_TILES + Vector2i(step % side, step / side) * STEP_TILES
	var water_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []
	_lay_tiles(region, origin, STEP_TILES, water_cells, wall_cells)
	_stand_water(region, water_cells)
	_stand_splash(region, wall_cells)
	job.step = step + 1
	var complete: bool = job.step == side * side
	if complete:
		_chunks[key] = region
		_pending.erase(key)
	worst_step_usec = maxi(worst_step_usec, Time.get_ticks_usec() - started)
	return complete

## Lays the square of `count` tiles a side from `first` on `region`, each into the rectangle the grid gives it:
## where each column and row starts and how big it is is asked of the grid once, not for every tile.
func _lay_tiles(region: SceneryRegion, first: Vector2i, count: int, water_cells: Array[Vector2i],
		wall_cells: Array[Vector2i]) -> void:
	var columns := PackedVector2Array()
	for x in range(first.x, first.x + count):
		columns.append(Vector2(_grid.columns().start_of(x), _grid.columns().size_of(x)))
	for y in range(first.y, first.y + count):
		var top := _grid.rows().start_of(y)
		var height := _grid.rows().size_of(y)
		for x in count:
			_lay(region, Vector2i(first.x + x, y), Rect2(columns[x].x, top, columns[x].y, height),
					water_cells, wall_cells)

## Lays one cell: its source into `rect`, the rectangle the grid gives the tile, on `region`, or, for a cell of
## open water, the cell in `water_cells`, which the south water's surface draws and the region does not. A
## sea-wall cell with open water directly south of it is laid and also kept in `wall_cells`, which the splash
## stands over.
func _lay(region: SceneryRegion, tile: Vector2i, rect: Rect2, water_cells: Array[Vector2i],
		wall_cells: Array[Vector2i]) -> void:
	var source: int = _source_of.call(tile)
	if source == GroundTiles.WATER:
		water_cells.append(tile)
		return
	if source == GroundTiles.BULKHEAD \
			and _source_of.call(tile + Vector2i.DOWN) == GroundTiles.WATER:
		wall_cells.append(tile)
	if source >= 0:
		region.lay(tile, rect, source, GroundLayers.atlas_coords_for(source, _map.city_seed(), tile, _tile_set),
				_floor_from(tile, source))

## Where the repeats of `source`'s floor start on `tile`: the world's corner, or for a crossing the edge of the road
## it crosses (`GroundPieces.repeats_from_its_road()`), as the street's section has it, and for paving laid in slabs
## (`GroundPieces.is_laid_in_slabs()`) the edge its row is laid from: the road's in a street running across, the
## block's in a block. Along x a street's bands are whole slabs, so the world's corner serves.
func _floor_from(tile: Vector2i, source: int) -> Vector2:
	var along := GroundPieces.repeats_from_its_road(source)
	if along == Vector2i.ZERO:
		if not GroundPieces.is_laid_in_slabs(source):
			return Vector2.ZERO
		var across := _map.lattice().across()
		var street := across.index_at(tile.y)
		var from_road := across.start_px(street) + across.px_of(across.road_start())
		return Vector2(0.0, from_road if across.offset_at(tile.y) >= 0 else across.end_px(street))
	var section := _map.lattice().up() if along.x != 0 else _map.lattice().across()
	var coordinate := tile.x if along.x != 0 else tile.y
	var edge := section.start_px(section.index_at(coordinate)) + section.px_of(section.road_start())
	return Vector2(edge, 0.0) if along.x != 0 else Vector2(0.0, edge)

## Stands a water surface for `water_cells` on `region`, if there are any, drawn from the south
## water's tile, which starts drawing in the same frame so the surface never shows it empty.
func _stand_water(region: SceneryRegion, water_cells: Array[Vector2i]) -> void:
	if water_cells.is_empty():
		return
	var water := SceneryWater.new()
	water.use_tile(_water_tile())
	region.add_child(water)
	water.configure(water_cells, _grid)
	_tile.keep_drawing(true)

## Stands the sea wall's splash for `wall_cells` on `region`, the region that lays the wall, so it
## draws over the wall's picture; it reads the south water's tile, kept drawing while it stands. A
## splash is over the cells of one row, whose foot is where its strip ends, so each row has its own.
func _stand_splash(region: SceneryRegion, wall_cells: Array[Vector2i]) -> void:
	if wall_cells.is_empty():
		return
	var rows: Dictionary = {}
	for tile in wall_cells:
		if not rows.has(tile.y):
			rows[tile.y] = [] as Array[Vector2i]
		(rows[tile.y] as Array[Vector2i]).append(tile)
	for row: Array[Vector2i] in rows.values():
		var splash := SeaWallSplash.new()
		splash.use_tile(_water_tile())
		splash.draw_through(_drawer)
		region.add_child(splash)
		splash.configure(row, _grid)
	_tile.keep_drawing(true)

func _pending_layers() -> Array:
	return _pending.values().map(func(job: Dictionary) -> SceneryRegion: return job.region)

func cancel(key: Vector2i) -> void:
	if _pending.has(key):
		(_pending[key].region as SceneryRegion).free()
		_pending.erase(key)

func release(key: Vector2i) -> void:
	(_chunks[key] as SceneryRegion).free()
	_chunks.erase(key)

func clear() -> void:
	for key: Vector2i in _pending.keys():
		cancel(key)
	for key: Vector2i in _chunks.keys():
		release(key)

func repaint() -> void:
	var keys := _chunks.keys()
	clear()
	for key: Vector2i in keys:
		prepare(key)
