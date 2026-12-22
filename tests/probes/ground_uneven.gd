extends Node
## A picture of the ground on the streets the player chose (`Lattices.the_players_streets()`: a road running up is 44, 40
## and 44 px, one running across 48 and 48), to look at before the game's own streets have those widths: left, a junction
## of two ordinary streets with the road running up and its zebra crossings, right, the main road's with its dotted ones.
## Each is the ground a `SceneryGround` lays for a generated city there, as the game's sources choose it, over magenta, so
## a bare pixel between two tiles shows; the lots, which the ground leaves to their buildings, are filled dark.
##
## Below each, the same place with the rectangle of every piece outlined in a color of its own. One px of the picture is one
## px of the world, whatever the window's size. Run its scene in a window with --no-save --no-telemetry;
## GROUND_UNEVEN_OUTPUT is the PNG's path.

const CITY: PackedScene = preload("res://scenes/world/city.tscn")
const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4242
const DAY := 1
## How much of the world each panel shows, in px, and the gap between two panels.
const PANEL := Vector2(560.0, 420.0)
const GAP := 12.0

## A drawer that outlines the rectangle of every piece over its picture, one color a piece.
class Outlines extends SceneryDrawer:
	var _count := 0

	## Overrides SceneryDrawer.draw.
	func draw(canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2,
			tint := Color.WHITE, quarter_turns := 0) -> void:
		super(canvas, texture, rect, source, tint, quarter_turns)
		_count += 1
		canvas.draw_rect(rect.grow(-0.5), Color.from_hsv(fmod(_count * 0.17, 1.0), 1.0, 1.0), false, 1.0)

var _map: CityMap

func _ready() -> void:
	if not "--no-save" in OS.get_cmdline_user_args() or OS.get_environment("GROUND_UNEVEN_OUTPUT").is_empty():
		push_error("ground_uneven requires --no-save and GROUND_UNEVEN_OUTPUT")
		get_tree().quit(1)
		return
	call_deferred("_run")

func _run() -> void:
	# The composed sheet is the one a city of the game's own streets makes: it does not depend on the streets.
	var city := RunCity.new_city(CITY)
	add_child(city)
	RunCity.build(city, RunCity.started_run(SEED), MapCache.of(SEED))
	var sheet := city.scenery_ground.tile_set()
	city.free()
	_map = CityGenerator.generate(SEED, Lattices.the_players_streets())
	var ordinary := _junction_with_zebras()
	var main_road := Vector2i(_map.main_road_corridor(), ordinary.y)
	var background := ColorRect.new()
	background.color = Color.MAGENTA
	background.size = PANEL * 2.0 + Vector2.ONE * GAP
	var picture := SubViewport.new()
	picture.size = Vector2i(background.size)
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	picture.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(picture)
	picture.add_child(background)
	for column in 2:
		for row in 2:
			_stand_panel(picture, Vector2(column, row) * (PANEL + Vector2.ONE * GAP), ordinary if column == 0 else main_road,
					SceneryDrawer.new() if row == 0 else Outlines.new(), sheet)
	for _frame in 4:
		await DrawnFrame.wait(get_tree())
	picture.get_texture().get_image().save_png(OS.get_environment("GROUND_UNEVEN_OUTPUT"))
	get_tree().quit(0)

## One panel of `picture` at `at`: the ground round the junction box `junction`, drawn through `drawer` and cut at the panel's edge.
func _stand_panel(picture: SubViewport, at: Vector2, junction: Vector2i, drawer: SceneryDrawer, sheet: TileSet) -> void:
	var grid := _map.grid()
	var box := grid.rect_of(_map.lattice().box_rect(junction))
	var view := Rect2((box.get_center() - PANEL * 0.5).round(), PANEL)
	var panel := Control.new()
	panel.clip_contents = true
	panel.position = at
	panel.size = PANEL
	picture.add_child(panel)
	var world := Node2D.new()
	world.position = -view.position
	panel.add_child(world)
	for lot: Rect2i in _map.building_lots():
		var rect := grid.rect_of(lot)
		if rect.intersects(view):
			var filled := ColorRect.new()
			filled.color = Color(0.12, 0.12, 0.14)
			filled.position = rect.position
			filled.size = rect.size
			world.add_child(filled)
	var ground := SceneryGround.new()
	ground.draw_through(drawer)
	world.add_child(ground)
	ground.configure(_map, func(tile: Vector2i) -> int: return GroundTiles.source_for(_map, tile, DAY), sheet)
	for key in ground.keys_in(view):
		ground.prepare(key)

## The first junction, away from the map's edge, of two ordinary streets with a zebra across every arm.
func _junction_with_zebras() -> Vector2i:
	for y in range(3, Tuning.CITY_BLOCKS.y - 2):
		for x in range(2, Tuning.CITY_BLOCKS.x - 1):
			var box := _map.lattice().box_rect(Vector2i(x, y))
			var crossings := 0
			for tile in _map.rect_tiles(box):
				crossings += int(_map.tile_at(tile) == GameEnums.TileType.CROSSING)
			if crossings == 20 and _map.street_kind_at(true, box.position) != GameEnums.StreetKind.MAIN \
					and _map.street_kind_at(false, box.position) != GameEnums.StreetKind.MAIN:
				return Vector2i(x, y)
	push_error("no ordinary junction with a zebra across every arm")
	return Vector2i(2, 3)
