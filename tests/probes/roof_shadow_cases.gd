extends Node
## Evidence rig for striped-raven, the shadows on the roofs and over their edge: each case of the item
## found on a real city and photographed in the real game, with the streets empty. A scene, not a
## suite. It reads the roofs' layouts off the buildings and asks nothing of the shadows, so it runs on
## a checkout from before them too and takes the same pictures there.
##
##   SHADOWS_OUT=<dir> godot --path . res://tests/probes/roof_shadow_cases.tscn -- \
##       --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1 --steady-camera
##
## `SHADOWS_MODE` picks what it does, the stills when it is not set:
## - the stills: per case `<case>.png`, the case's crop as the screen shows it, two screen pixels to a
##   world pixel, and `cases.txt`, where each was found.
## - `cost`: the draw calls and the time of the frames of the place the run starts her in, or of the
##   view with the most roofs when `SHADOWS_AT=roofs`, over `COST_FRAMES` frames (`cost.txt`).
## With `SHADOWS_MARK=1` each still is taken a second time as `<case>-marked.png`, with what falls onto
## the street tinted over everything (`roof_shadow_marks.gd`, only on a checkout that has the shadows).

## Frames before the first case, for the day to begin, and after each is set up, for the city to draw.
const BOOT_FRAMES := 240
const SETTLE_FRAMES := 40
const COST_WARMUP := 300
const COST_FRAMES := 600
const TILE := Building.TILE

class Case extends RefCounted:
	var name := ""
	var frame := Rect2()
	var found := ""

	func _init(called: String, middle: Vector2, size: Vector2, where: String) -> void:
		name = called
		frame = Rect2((middle - size * 0.5).round(), size)
		found = where

## A thing on a roof: its picture, its foot in the world and the building it stands on.
class Unit extends RefCounted:
	var picture: StringName
	var foot: Vector2
	var cell: Vector2i
	var building: Building

var _main: Node
var _out := ""
var _mode := ""
var _frames := 0
var _cases: Array[Case] = []
var _busy := false
var _planned := false
var _report: PackedStringArray = []
var _draw_calls: Array[float] = []
var _frame_ms: Array[float] = []
var _draw_ms: Array[float] = []
var _stand_at := Vector2.INF

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mode = OS.get_environment("SHADOWS_MODE")
	_out = OS.get_environment("SHADOWS_OUT")
	DirAccess.make_dir_recursive_absolute(_out)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	add_child(_main)

func _process(delta: float) -> void:
	_frames += 1
	var player: Stroller = _main.get("_player")
	var city: City = _main.get("_city")
	if player == null or city == null:
		return
	match _mode:
		"cost":
			_sample(delta, city, player)
		_:
			_take_the_stills(city, player)

func _write(name: String) -> void:
	var file := FileAccess.open(_out.path_join(name), FileAccess.WRITE)
	file.store_string("\n".join(_report) + "\n")
	file.close()

# ----------------------------------------------------------------- stills ---

func _take_the_stills(city: City, player: Stroller) -> void:
	if _busy:
		# A building pushes her out of itself, and the camera goes with her.
		player.reset_at(_cases[0].frame.get_center() + Vector2(0.0, 1.0), Vector2.DOWN)
		return
	if _frames < BOOT_FRAMES:
		return
	if not _planned:
		_planned = true
		_plan(city)
		_frames = BOOT_FRAMES
	if _cases.is_empty():
		_write("cases.txt")
		get_tree().quit(0)
		return
	var case := _cases[0]
	_clear_the_street(city, player)
	# Unseen, in the middle of the picture, so that the camera is.
	player.reset_at(case.frame.get_center() + Vector2(0.0, 1.0), Vector2.DOWN)
	if _frames < BOOT_FRAMES + SETTLE_FRAMES:
		return
	_busy = true
	await RenderingServer.frame_post_draw
	_photograph(case)
	if OS.get_environment("SHADOWS_MARK") == "1":
		var marks: Node2D = (load("res://tests/probes/roof_shadow_marks.gd") as GDScript).new(city)
		city.add_child(marks)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_photograph(case, "-marked")
		marks.free()
	_cases.pop_front()
	_frames = BOOT_FRAMES
	_busy = false

func _photograph(case: Case, suffix := "") -> void:
	var image := get_viewport().get_texture().get_image()
	var to_screen := get_viewport().get_canvas_transform()
	var crop := Rect2i(Rect2((to_screen * case.frame.position).round(),
			(case.frame.size * to_screen.get_scale()).round()))
	if not Rect2i(Vector2i.ZERO, image.get_size()).encloses(crop):
		push_error("%s is not whole in the view: %s of %s" % [case.name, crop, image.get_size()])
	image.get_region(crop).save_png(_out.path_join(case.name + suffix + ".png"))
	if suffix != "":
		return
	var line := "%-14s %s" % [case.name, case.found]
	_report.append(line)
	print("SHADOWS_CASE ", line)

## Hides what is not the city's: the day's events, the crowd, her and the screen's own layers.
func _clear_the_street(city: City, player: Stroller) -> void:
	for child in city.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		if child is EventInstance or child is CrowdAgent or child is SpreadLook.Slice:
			# Clear rather than hidden: an event that is drawn shows itself again every frame.
			(child as Node2D).modulate.a = 0.0
	player.modulate.a = 0.0
	for child in player.get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate.a = 0.0
	for child in _main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).hide()

static func _lot_of(building: Building) -> Rect2:
	var lot := building.lot_rect()
	return Rect2(Vector2(lot.position) * TILE, Vector2(lot.size) * TILE)

func _units(city: City) -> Array[Unit]:
	var units: Array[Unit] = []
	for building in city.buildings():
		if building.is_power_station():
			continue
		for entry: Dictionary in building.call("_roof_layout"):
			var unit := Unit.new()
			var span: int = entry.span
			unit.cell = entry.cell
			unit.picture = building.call("_furniture_texture", entry.kind)
			unit.building = building
			unit.foot = building.position + Vector2((unit.cell.x + span * 0.5 - building.columns() * 0.5),
					-(building.wall_tiles() + unit.cell.y)) * TILE
			units.append(unit)
	return units

func _plan(city: City) -> void:
	var map := city.map()
	var open := func(at: Vector2) -> bool: return map.is_walkable(map.world_to_tile(at))
	var size := Vector2(200.0, 170.0)
	var middle: Unit = null
	var west: Unit = null
	var south: Unit = null
	for unit in _units(city):
		var lot := _lot_of(unit.building)
		var roof_south := lot.end.y - unit.building.wall_tiles() * TILE
		var plain := lot.position.y > 160.0 and lot.position.x > 160.0
		if not plain:
			continue
		if middle == null and unit.picture == Building.WATER_TANK and unit.foot.x - lot.position.x > 90.0 and roof_south - unit.foot.y > 60.0:
			middle = unit
		if west == null and unit.picture == Building.WATER_TANK and lot.size.y >= 250.0 \
				and unit.building.lot_rect().position.x > 6 \
				and open.call(Vector2(lot.position.x - 16.0, lot.end.y - 16.0)) \
				and open.call(Vector2(lot.position.x - 16.0, lot.get_center().y)):
			west = unit
		if south == null or _past_the_south(unit) > _past_the_south(south):
			if unit.foot.x - lot.position.x > 90.0 and unit.building.wall_tiles() >= 2 \
					and open.call(Vector2(unit.foot.x, lot.end.y + 16.0)) \
					and open.call(Vector2(unit.foot.x - 40.0, lot.end.y + 16.0)):
				south = unit
	_add("middle", middle, Vector2(-10.0, -10.0), size)
	if west != null:
		_add("west-edge", _stand_a_tank(city, west, west.building, Vector2i(0, 2)), Vector2(0.0, 30.0), size)
	_plan_a_catch(city, west, size)
	_add("south-edge", south, Vector2(-10.0, 40.0), size)
	for building in city.buildings():
		if building.is_power_station():
			# Both chimneys' feet and the ends of both shadows, which lie to the south-west of them.
			var feet := building.stack_feet()
			var middle_of_both := building.position.x + (feet[0].x + feet[1].x) * 0.5
			_cases.append(Case.new("chimneys", Vector2(middle_of_both - 60.0,
					_lot_of(building).get_center().y + 60.0), Vector2(400.0, 350.0), str(building.lot_rect())))
	var home := city.map().home_block_coordinate()
	for building in city.buildings():
		if Lattices.game().block_of(building.lot_rect().position) == home and building.wall_tiles() >= 4:
			var front := _lot_of(building)
			_cases.append(Case.new("home", Vector2(front.get_center().x, front.end.y),
					Vector2(340.0, 240.0), "%s, %d rows of wall" % [building.lot_rect(), building.wall_tiles()]))
	for picture: StringName in [Building.HVAC_A, Building.SERVICE_BULKHEAD, Building.VENT_STACK,
			Building.SKYLIGHT_A, Building.DUCT_RUN, Building.PIPE_MANIFOLD]:
		var seen := false
		for unit in _units(city):
			if unit.picture == picture and not seen and unit.foot.y > 300.0 and unit.foot.x > 300.0 \
					and unit.cell.y > 1:
				seen = true
				_add("kind-" + String(picture).get_file(), unit, Vector2(-10.0, -10.0), size)
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.UP]:
		_plan_a_step(city, side)

## How far past its roof's south edge a thing's shadow reaches, in px: its picture's height times how
## far the light throws a point, which the checkout from before has no constant for.
static func _past_the_south(unit: Unit) -> float:
	return unit.foot.y + _size_of(unit).y * 0.65 \
			- (_lot_of(unit.building).end.y - unit.building.wall_tiles() * TILE)

static func _size_of(unit: Unit) -> Vector2:
	if unit.picture == Building.DUCT_RUN:
		return Vector2(24.0, 14.0)
	var scale: float = unit.building.call("_roof_equipment_scale", unit.picture)
	return AtlasTable.baked().native_size(unit.picture) * scale

## A taller building with a lower roof against its west side, and a tank on it whose fall lands there.
func _plan_a_catch(city: City, tank: Unit, size: Vector2) -> void:
	for tall in city.buildings():
		for low in city.buildings():
			var a := tall.lot_rect()
			var b := low.lot_rect()
			var down := tall.wall_tiles() - low.wall_tiles()
			if tank == null or down < 1 or b.end.x != a.position.x or low.is_power_station():
				continue
			# The floor line whose fall is the low roof's far edge: the shadow lies south of it.
			var row := a.end.y - tall.wall_tiles() - (b.position.y - down)
			if row < 1 or row > tall.roof_tiles() - 2:
				continue
			_add("neighbor", _stand_a_tank(city, tank, tall, Vector2i(0, row)),
					Vector2(-20.0, down * TILE * 0.5 + 10.0), Vector2(size.x, size.y + down * TILE))
			return
	push_error("no lower roof to the west of a taller building in this city")

## Furnishes `building`'s roof with one tank at `cell`, where the game itself stands nothing: it keeps
## the outermost column of every roof free. `like` is a tank of this city to copy.
func _stand_a_tank(city: City, like: Unit, building: Building, cell: Vector2i) -> Unit:
	var entries: Array[Dictionary] = []
	for entry: Dictionary in like.building.call("_roof_layout"):
		if entries.is_empty() and building.call("_furniture_texture", entry.kind) == like.picture:
			var tank := entry.duplicate()
			tank.cell = cell
			entries.append(tank)
	building.set("_recipe_roof_furniture", entries)
	building.call("_rebuild")
	var shadows: RefCounted = city.get("_roof_shadows")
	if shadows != null:
		shadows.call("forget")
		for other in city.buildings():
			other.call("relight")
		(city.get("_building_shadows") as Node).call("prepare_again")
	var unit := Unit.new()
	unit.picture = like.picture
	unit.cell = cell
	unit.building = building
	unit.foot = building.position + Vector2(cell.x + 1.0 - building.columns() * 0.5,
			-(building.wall_tiles() + cell.y)) * TILE
	return unit

func _add(name: String, unit: Unit, aside: Vector2, size: Vector2) -> void:
	if unit == null:
		push_error("no %s case in this city" % name)
		return
	_cases.append(Case.new(name, unit.foot + aside, size, "%s at cell %s of the lot %s, %d rows of wall"
			% [String(unit.picture).get_file(), unit.cell, unit.building.lot_rect(),
			unit.building.wall_tiles()]))

## A low roof with a building at least two rows taller against its east side or its north.
func _plan_a_step(city: City, side: Vector2i) -> void:
	for low in city.buildings():
		for tall in city.buildings():
			if tall.wall_tiles() < low.wall_tiles() + 1 or low.is_power_station() \
					or tall.is_power_station():
				continue
			var a := low.lot_rect()
			var b := tall.lot_rect()
			var touches := b.position.x == a.end.x and b.position.y < a.end.y - low.wall_tiles() - 1 \
					and a.position.y < b.end.y - 2 if side == Vector2i.RIGHT \
					else b.end.y == a.position.y and b.position.x < a.end.x and a.position.x < b.end.x
			if not touches or a.position.y < 6:
				continue
			var edge := Vector2(_lot_of(low).end.x, _lot_of(low).get_center().y) \
					if side == Vector2i.RIGHT else Vector2(_lot_of(low).get_center().x,
					_lot_of(low).position.y)
			_cases.append(Case.new("step-" + ("east" if side == Vector2i.RIGHT else "north"), edge,
					Vector2(240.0, 200.0), "the lot %s, %d rows of wall, beside %s, %d" % [a,
					low.wall_tiles(), b, tall.wall_tiles()]))
			return
	push_error("no step to the %s in this city" % side)

# ------------------------------------------------------------------- cost ---

func _sample(delta: float, city: City, player: Stroller) -> void:
	if _frames < COST_WARMUP:
		return
	if OS.get_environment("SHADOWS_AT") == "roofs":
		if _stand_at == Vector2.INF:
			_stand_at = _most_roofs(city)
			_frames = COST_WARMUP - 120
		player.reset_at(_stand_at, Vector2.DOWN)
		if _frames < COST_WARMUP:
			return
	_draw_calls.append(float(RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	_frame_ms.append(delta * 1000.0)
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	_draw_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			+ RenderingServer.get_frame_setup_time_cpu())
	if _frames < COST_WARMUP + COST_FRAMES:
		return
	_report.append("draw calls %s | frame ms %s | render cpu ms %s | at %s" % [_spread(_draw_calls),
			_spread(_frame_ms), _spread(_draw_ms), player.global_position])
	print("SHADOWS_COST ", _report[0])
	_write("cost.txt")
	get_tree().quit(0)

static func _spread(samples: Array[float]) -> String:
	samples.sort()
	return "median %.2f, p90 %.2f" % [samples[samples.size() / 2], samples[samples.size() * 9 / 10]]

## The walkable spot whose view holds the most things standing on roofs.
func _most_roofs(city: City) -> Vector2:
	var units := _units(city)
	var map := city.map()
	var best := Vector2.ZERO
	var most := -1
	for y in range(4, map.size_in_tiles().y - 4, 3):
		for x in range(4, map.size_in_tiles().x - 4, 3):
			if not map.is_walkable(Vector2i(x, y)):
				continue
			var at := map.tile_to_world(Vector2i(x, y))
			var view := Rect2(at - Vector2(320.0, 180.0), Vector2(640.0, 360.0))
			var held := 0
			for unit in units:
				held += int(view.has_point(unit.foot))
			if held > most:
				most = held
				best = at
	print("SHADOWS_ROOFS %d things on the roofs in view at %s" % [most, best])
	return best
