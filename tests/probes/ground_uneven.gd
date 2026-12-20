extends Node
## A picture of a region of the ground laid on the uneven lattice of the tests (`tests/uneven_map.gd`: columns of 32 to
## 44 px, rows of 32 to 48 px), to look at that the region has no gap and lays nothing twice: the real region over a
## magenta ground, so a bare pixel shows, and the same tiles again with the rectangle of every piece outlined, so a
## piece laid twice shows. Every kind of ground is in it (floors, kerbs on all four sides, centre lines, crossings,
## cracks). Run its scene in a window with --no-save --no-telemetry; GROUND_UNEVEN_OUTPUT is the PNG's path.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
const MapCache := preload("res://tests/city_map_cache.gd")
const COLUMNS: Array[int] = [40, 40, 44, 40, 44, 40, 40, 32]
const ROWS: Array[int] = [36, 36, 48, 48, 36, 36, 32]
const SEED := 4242

## A drawer that outlines the rectangle of every piece, one colour a piece, instead of drawing its picture.
class Outlines extends SceneryDrawer:
	var _count := 0

	## Overrides SceneryDrawer.draw.
	func draw(canvas: CanvasItem, _texture: Texture2D, rect: Rect2, _source: Rect2,
			_tint := Color.WHITE, _quarter_turns := 0) -> void:
		_count += 1
		canvas.draw_rect(rect.grow(-0.5), Color.from_hsv(fmod(_count * 0.17, 1.0), 1.0, 1.0), false, 1.0)

func _ready() -> void:
	if not "--no-save" in OS.get_cmdline_user_args() or OS.get_environment("GROUND_UNEVEN_OUTPUT").is_empty():
		push_error("ground_uneven requires --no-save and GROUND_UNEVEN_OUTPUT")
		get_tree().quit(1)
		return
	call_deferred("_run")

func _run() -> void:
	var map := MapCache.of(SEED)
	var city := RunCity.new_city(CITY)
	add_child(city)
	RunCity.build(city, RunCity.started_run(SEED), map)
	var sheet := GroundSheet.new(city.scenery_ground.tile_set())
	city.free()
	var grid := TileGrid.new(TileAxis.new(COLUMNS), TileAxis.new(ROWS))
	var kinds: Array[int] = [GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_E, GroundTiles.ROAD,
			GroundTiles.ROAD_LINE_W, GroundTiles.GRASS, GroundTiles.SIDEWALK_KERB_N, GroundTiles.SIDEWALK_KERB_W,
			GroundTiles.SIDEWALK_KERB_S, GroundTiles.CROSSING_MAIN_S, GroundTiles.SIDEWALK_CRACKED_BROKEN_A]
	var width := float(COLUMNS.reduce(func(a: int, b: int) -> int: return a + b))
	var height := float(ROWS.reduce(func(a: int, b: int) -> int: return a + b))
	var scene := Node2D.new()
	add_child(scene)
	var background := ColorRect.new()
	background.color = Color.MAGENTA
	background.size = Vector2(width * 2.0 + 24.0, height + 16.0)
	background.position = Vector2(-8.0, -8.0)
	scene.add_child(background)
	var real := SceneryRegion.new()
	real.use_sheet(sheet, SceneryDrawer.new())
	scene.add_child(real)
	var outlined := SceneryRegion.new()
	outlined.use_sheet(sheet, Outlines.new())
	outlined.position = Vector2(width + 8.0, 0.0)
	scene.add_child(outlined)
	for y in ROWS.size():
		for x in COLUMNS.size():
			var tile := Vector2i(x, y)
			var rect := Rect2(grid.start_of(tile), grid.size_of(tile))
			var source := kinds[(x + 3 * y) % kinds.size()]
			real.lay(tile, rect, source, Vector2i.ZERO)
			outlined.lay(tile, rect, source, Vector2i.ZERO)
	var camera := Camera2D.new()
	camera.position = background.position + background.size / 2.0
	var shown := get_viewport().get_visible_rect().size
	camera.zoom = Vector2.ONE * minf(shown.x / background.size.x, shown.y / background.size.y)
	add_child(camera)
	for _frame in 4:
		await DrawnFrame.wait(get_tree())
	get_viewport().get_texture().get_image().save_png(OS.get_environment("GROUND_UNEVEN_OUTPUT"))
	get_tree().quit(0)
