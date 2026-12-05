class_name SceneryGround
extends Node2D
## Freeable map-cell batches sharing one loading-time TileSet. Queries expose resident cells;
## the CityMap remains the complete source of ground and gameplay facts.

const CHUNK_TILES := 8
const CHUNK_PX := CHUNK_TILES * Tuning.TILE_SIZE
## Match each step to one renderer quadrant so later steps never rebuild earlier cells.
const STEP_TILES := 4
## How SceneryResidency schedules a needed region's preparation; laziness, nearby-only and the
## load/unload boundaries are the same in all three. ALL prepares every needed region whole in
## the frame that needs it, as many as the residency's soft budget allows, the rest in the
## following frames, each under its own budget; ONE prepares at most one whole region a frame, the rest waiting for
## following frames; STEPPED spreads one region over frames, a renderer quadrant a frame. The
## values are the `--ground-mode` numbers (docs/playtests/2026-10-03-tawny-stork.md).
enum Mode { ALL = 1, ONE = 2, STEPPED = 3 }
## Handed in by the city before it builds (`--ground-mode`, `use_mode()`); a test hands it to an
## empty ground.
var _mode: Mode = Mode.ONE
## The tile set the regions are laid from: the scene's own until `configure()` hands in the one
## composed for the run (`tile_set()`).
@export var _tile_set: TileSet
## The whole regions laid now, each a `TileMapLayer` keyed by its region (`key_for()`).
var _chunks: Dictionary = {}
## Visible in-tree at their real off-screen coordinates; hidden TileMaps discard render data.
## Only `_chunks` owns complete regions. Each pending key owns exactly one unfinished layer.
var _pending: Dictionary = {}
var _map: CityMap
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
	for layer: TileMapLayer in _chunks.values() + _pending_layers():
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
	_source_of = source_of
	_tile_set = composed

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

## The whole regions laid now: a `TileMapLayer` for each, keyed by its region (`key_for()`).
func chunks() -> Dictionary:
	return _chunks

## The regions STEPPED is still laying, keyed by region: each a job holding its unfinished layer
## (`"layer"`) and the next quadrant step (`"step"`).
func pending() -> Dictionary:
	return _pending

static func key_for(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / CHUNK_TILES),
			floori(float(tile.y) / CHUNK_TILES))

static func bounds(key: Vector2i) -> Rect2:
	return Rect2(Vector2(key) * CHUNK_PX, Vector2.ONE * CHUNK_PX)

func keys_in(view: Rect2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	# Ground residency follows whatever view asks, including the player's own camera, which has
	# no limits and so shows the landscape past the city's edge. Keeping it view-driven avoids a
	# permanently allocated world-sized backdrop.
	if not view.has_area():
		return result
	var lo := Vector2i((view.position / CHUNK_PX).floor())
	var hi := Vector2i((view.end / CHUNK_PX).ceil())
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			result.append(Vector2i(x, y))
	return result

## The whole region in one call. STEPPED drains the quadrant steps, so its layout is the same
## whichever way a region is reached; ALL and ONE build it as one layer with one renderer
## quadrant and one water surface, its renderer work deferred to the frame's end.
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
	var layer := TileMapLayer.new()
	layer.tile_set = _tile_set
	layer.name = "Chunk%d_%d" % [key.x, key.y]
	_chunks[key] = layer
	add_child(layer)
	var water_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []
	for y in range(key.y * CHUNK_TILES, (key.y + 1) * CHUNK_TILES):
		for x in range(key.x * CHUNK_TILES, (key.x + 1) * CHUNK_TILES):
			_lay(layer, Vector2i(x, y), water_cells, wall_cells)
	_stand_water(layer, water_cells)
	_stand_splash(layer, wall_cells)

## One bounded quadrant, including TileMap renderer command preparation, for STEPPED alone. The
## residency owner advances each region once per process frame; prepare() drains it for the
## safety guard.
func prepare_step(key: Vector2i) -> bool:
	if _chunks.has(key):
		return true
	var started := Time.get_ticks_usec()
	if not _pending.has(key):
		var created := TileMapLayer.new()
		created.tile_set = _tile_set
		created.rendering_quadrant_size = STEP_TILES
		created.name = "Chunk%d_%d" % [key.x, key.y]
		add_child(created)
		_pending[key] = {"layer": created, "step": 0}
	var job: Dictionary = _pending[key]
	var layer: TileMapLayer = job.layer
	var side := CHUNK_TILES / STEP_TILES
	var step: int = job.step
	var origin := key * CHUNK_TILES + Vector2i(step % side, step / side) * STEP_TILES
	var water_cells: Array[Vector2i] = []
	var wall_cells: Array[Vector2i] = []
	for y in range(origin.y, origin.y + STEP_TILES):
		for x in range(origin.x, origin.x + STEP_TILES):
			_lay(layer, Vector2i(x, y), water_cells, wall_cells)
	_stand_water(layer, water_cells)
	_stand_splash(layer, wall_cells)
	# set_cell defers engine work. Flush this quadrant now so the timer includes that work,
	# and the last frame cannot inherit creation of all the preceding quadrants.
	layer.update_internals()
	job.step = step + 1
	var complete: bool = job.step == side * side
	if complete:
		_chunks[key] = layer
		_pending.erase(key)
	worst_step_usec = maxi(worst_step_usec, Time.get_ticks_usec() - started)
	return complete

## Lays one cell: its source on `layer`, or, for a cell of open water, the cell in `water_cells`,
## which the south water's surface draws and the TileMap does not. A sea-wall cell with open water
## directly south of it is laid and also kept in `wall_cells`, which the splash stands over.
func _lay(layer: TileMapLayer, tile: Vector2i, water_cells: Array[Vector2i],
		wall_cells: Array[Vector2i]) -> void:
	var source: int = _source_of.call(tile)
	if source == GroundTiles.WATER:
		water_cells.append(tile)
		return
	if source == GroundTiles.BULKHEAD \
			and _source_of.call(tile + Vector2i.DOWN) == GroundTiles.WATER:
		wall_cells.append(tile)
	if source >= 0:
		layer.set_cell(tile, source,
				GroundLayers.atlas_coords_for(source, _map.city_seed(), tile, _tile_set))

## Stands a water surface for `water_cells` on `layer`, if there are any, drawn from the south
## water's tile, which starts drawing in the same frame so the surface never shows it empty.
func _stand_water(layer: TileMapLayer, water_cells: Array[Vector2i]) -> void:
	if water_cells.is_empty():
		return
	var water := SceneryWater.new()
	water.use_tile(_water_tile())
	layer.add_child(water)
	water.configure(water_cells)
	_tile.keep_drawing(true)

## Stands the sea wall's splash for `wall_cells` on `layer`, the TileMap that lays the wall, so it
## draws over the wall's tile; it reads the south water's tile, kept drawing while it stands.
func _stand_splash(layer: TileMapLayer, wall_cells: Array[Vector2i]) -> void:
	if wall_cells.is_empty():
		return
	var splash := SeaWallSplash.new()
	splash.use_tile(_water_tile())
	layer.add_child(splash)
	splash.configure(wall_cells)
	_tile.keep_drawing(true)

func _pending_layers() -> Array:
	return _pending.values().map(func(job: Dictionary) -> TileMapLayer: return job.layer)

func cancel(key: Vector2i) -> void:
	if _pending.has(key):
		(_pending[key].layer as TileMapLayer).free()
		_pending.erase(key)

func release(key: Vector2i) -> void:
	(_chunks[key] as TileMapLayer).free()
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
