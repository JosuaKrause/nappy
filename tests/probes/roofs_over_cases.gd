extends Node
## Evidence rig for fluffy-elk, roofs over people and shadows: the three cases of what stands beside,
## behind and in front of a building, photographed in the real game on a real city's lowest building
## (one row of wall, 32px, under one of roof). It runs on any checkout, before the roof moved among the
## entities and after, and writes the same pictures from both, so a pair is the same scene.
##
## A scene, not a suite: it runs the real `main.tscn` windowed, teleports her next to the building,
## stands figures there, takes the viewport at the game's size and enlarged three times, and prints
## the overlaps. The figures are the pictures the game draws, each standing at its feet in the city's
## own entity layer with its shadow from the shadow page: a person (`crowd/walker_side_body`), a
## lorry (`events/army_truck`, 60x38) and a car (`crowd/car_side_body`). Hers is the real one.
##
##   ROOFS_OUT=<dir> godot --path . res://tests/probes/roofs_over_cases.tscn -- \
##       --no-save --no-title --seed 4242 --day 1 --invincible --steady-camera --no-telemetry
##
## Output goes to `$ROOFS_OUT`: per case `<case>.png` (the viewport), `<case>-x3.png` (the middle
## 240x160 world pixels enlarged three times), and `cases.txt`, one line per case with the draw calls
## the frame took and, for each figure, how many pixels of its picture lie over the roof's rectangle
## (what the roof covers after, and what the figure draws over the roof before).

const GROUPS: Array[StringName] = [&"crowd", &"events"]
const WALKER := &"crowd/walker_side_body"
const LORRY := &"events/army_truck"
const CAR := &"crowd/car_side_body"
## Frames to let the city draw after a case is set up.
const SETTLE_FRAMES := 45
## The camera's play zoom: screen pixels per world pixel.
const ZOOM := 2.0

## A figure of the game's pictures, standing at its feet in the city's entity layer.
class RigFigure extends Node2D:
	var atlas: AtlasLibrary
	var key: StringName
	var mirrored := false
	var tint := Color.WHITE
	var shadow_width := 14.0

	func _ready() -> void:
		var shadow := GroundShadow.new(atlas)
		add_child(shadow)
		var ovals: Array[Rect2] = [Rect2(-shadow_width * 0.5, -3.0, shadow_width, 6.0)]
		shadow.cast(ovals)

	func _draw() -> void:
		Sprites.draw_standing(self, atlas.region(key), Vector2.ZERO, Vector2.ZERO, mirrored, tint)

	## The rectangle the picture covers, in world space.
	func picture_rect() -> Rect2:
		var size := atlas.region(key).get_size()
		return Rect2(global_position + Vector2(-size.x * 0.5, -size.y), size)

## `ROOFS_MODE=cost` measures the draw calls and the frame time of the street the run starts her
## in instead of photographing the cases: `COST_WARMUP` frames, then `COST_FRAMES` of samples.
const COST_WARMUP := 300
const COST_FRAMES := 600

## `ROOFS_MODE=walk` walks her up the east side of a block with the street's own people about and
## saves the frames beside her, every `WALK_EVERY` process frames, as numbered PNGs.
const WALK_EVERY := 3
const WALK_CROP := Vector2i(640, 400)

var _main: Node
var _walk := false
var _walk_frames := 0
var _walk_end := 0.0
var _cost := false
var _draw_calls: Array[float] = []
var _frame_ms: Array[float] = []
var _atlas := AtlasLibrary.new()
var _out := ""
var _frames := 0
var _stage := 0
var _building: Building
var _cases: Array[Dictionary] = []
var _figures: Array[RigFigure] = []
var _report: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cost = OS.get_environment("ROOFS_MODE") == "cost"
	_walk = OS.get_environment("ROOFS_MODE") == "walk"
	_out = OS.get_environment("ROOFS_OUT")
	if _out.is_empty():
		_out = "user://roofs-over"
	DirAccess.make_dir_recursive_absolute(_out)
	for group in GROUPS:
		_atlas.acquire(group)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	add_child(_main)

func _process(delta: float) -> void:
	_frames += 1
	var player: Stroller = _main.get("_player")
	var city: City = _main.get("_city")
	if player == null or city == null:
		return
	if _cost:
		_sample_the_street(delta)
		return
	if _walk:
		_walk_up_the_side(city, player)
		return
	if _stage == 0:
		if _frames < 240:
			return
		_building = _pick_building(city)
		if _building == null:
			push_error("no lowest building with a street beside and in front of it")
			get_tree().quit(1)
			return
		_cases = _plan(_building)
		_stage = 1
		_frames = 0
		return
	if _stage == 1:
		var index := 0
		_run_case(city, player, index)
		_stage = 2
		_frames = 0
		return
	if _stage == 2 and _frames == SETTLE_FRAMES:
		_stage = 3
		await _capture_current(city, player)
		_stage = 2

var _case_index := 0

## Walks her north up the east side of the first block with a roof of two rows or more and a
## walkable side, holding the walk key, and saves what is beside her.
func _walk_up_the_side(city: City, player: Stroller) -> void:
	if _stage == 0:
		if _frames < 240:
			return
		var map := city.map()
		for building in city.buildings():
			if building.roof_tiles() < 2 or building.columns() < 4:
				continue
			var east := building.position.x + building.columns() * Building.TILE * 0.5 + 24.0
			var ok := true
			var y := building.position.y + 40.0
			while y > building.position.y - (building.wall_tiles() + building.roof_tiles()) * Building.TILE - 60.0:
				if not map.is_walkable(map.world_to_tile(Vector2(east, y))):
					ok = false
					break
				y -= 16.0
			if ok:
				_building = building
				break
		if _building == null:
			push_error("no block with a walkable side")
			get_tree().quit(1)
			return
		var start := Vector2(_building.position.x + _building.columns() * Building.TILE * 0.5 + 24.0,
				_building.position.y + 40.0)
		player.reset_at(start, Vector2.UP)
		Input.action_press("move_up")
		_stage = 1
		_frames = 0
		_walk_end = _building.position.y - (_building.wall_tiles() + _building.roof_tiles()) * Building.TILE - 56.0
		return
	if _frames % WALK_EVERY == 0:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var centre := Vector2i(image.get_size() / 2)
		var crop := image.get_region(Rect2i(centre - WALK_CROP / 2, WALK_CROP))
		crop.save_png(_out.path_join("walk-%03d.png" % _walk_frames))
		_walk_frames += 1
	if player.global_position.y < _walk_end or _frames > 900:
		Input.action_release("move_up")
		print("ROOFS_WALK frames=%d" % _walk_frames)
		get_tree().quit(0)

## One frame of the street as it stands: the draw calls the frame took and how long it was.
func _sample_the_street(delta: float) -> void:
	if _frames < COST_WARMUP:
		return
	_draw_calls.append(float(RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	_frame_ms.append(delta * 1000.0)
	if _frames < COST_WARMUP + COST_FRAMES:
		return
	_draw_calls.sort()
	_frame_ms.sort()
	var line := "cost draw_calls median=%d p90=%d max=%d frame_ms median=%.2f p90=%.2f (%d frames)" % [
			int(_draw_calls[_draw_calls.size() / 2]), int(_draw_calls[_draw_calls.size() * 9 / 10]),
			int(_draw_calls[-1]), _frame_ms[_frame_ms.size() / 2],
			_frame_ms[_frame_ms.size() * 9 / 10], _draw_calls.size()]
	print("ROOFS_COST ", line)
	var file := FileAccess.open(_out.path_join("cost-%d.txt" % Time.get_ticks_msec()), FileAccess.WRITE)
	file.store_string(line + "\n")
	file.close()
	get_tree().quit(0)

func _run_case(city: City, player: Stroller, _index: int) -> void:
	_clear_figures()
	var case: Dictionary = _cases[_case_index]
	var where: Vector2 = case["centre"]
	player.reset_at(case["her"], case["facing"])
	for spec: Dictionary in case["figures"]:
		var figure := RigFigure.new()
		figure.atlas = _atlas
		figure.key = spec["key"]
		figure.mirrored = spec.get("mirrored", false)
		figure.tint = spec.get("tint", Color.WHITE)
		figure.shadow_width = spec.get("shadow", 14.0)
		figure.position = spec["feet"]
		figure.name = spec["name"]
		city.add_entity(figure)
		_figures.append(figure)
	_look_at = where

var _look_at := Vector2.ZERO

func _capture_current(city: City, player: Stroller) -> void:
	var case: Dictionary = _cases[_case_index]
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var name: String = case["name"]
	image.save_png(_out.path_join(name + ".png"))
	var centre := image.get_size() / 2
	var crop := Rect2i(centre - Vector2i(int(120 * ZOOM), int(80 * ZOOM)) / 2 * 1, Vector2i(int(120 * ZOOM), int(80 * ZOOM)))
	var piece := image.get_region(crop)
	piece.resize(piece.get_width() * 3, piece.get_height() * 3, Image.INTERPOLATE_NEAREST)
	piece.save_png(_out.path_join(name + "-x3.png"))
	var line := "%s draw_calls=%d" % [name, calls]
	var roof := _roof_rect(_building)
	if name == "alley":
		roof = Rect2()
	line += " roof=%s" % [roof]
	for figure in _figures:
		var over := figure.picture_rect().intersection(roof)
		line += " | %s picture %s over_roof_px=%dx%d" % [figure.name, figure.picture_rect(),
				int(over.size.x), int(over.size.y)]
	var building_north := _building.position + Vector2(0.0, -(_building.wall_tiles() + _building.roof_tiles()) * Building.TILE)
	line += " | her feet %s from the lot's north edge centre line" % [player.global_position - building_north]
	var her := Rect2(player.global_position + Vector2(-9.0, -46.0), Vector2(18.0, 46.0))
	var her_over := her.intersection(roof)
	line += " | her body %dx%d over the roof" % [int(her_over.size.x), int(her_over.size.y)]
	_report.append(line)
	print("ROOFS_CASE ", line)
	_case_index += 1
	if _case_index >= _cases.size():
		var file := FileAccess.open(_out.path_join("cases.txt"), FileAccess.WRITE)
		file.store_string("\n".join(_report) + "\n")
		file.close()
		get_tree().quit(0)
		return
	_run_case(city, player, 0)
	_frames = 0

func _clear_figures() -> void:
	for figure in _figures:
		figure.free()
	_figures.clear()

## The roof's rectangle in world space: the lot's north rows above the wall.
func _roof_rect(building: Building) -> Rect2:
	var width := building.columns() * Building.TILE
	var depth := (building.wall_tiles() + building.roof_tiles()) * Building.TILE
	var wall := building.wall_tiles() * Building.TILE
	return Rect2(building.position + Vector2(-width * 0.5, -depth), Vector2(width, depth - wall))

## The first lowest building (one row of wall) with walkable ground along its east side, its
## front and north edge, so every case has a street to stand in.
func _pick_building(city: City) -> Building:
	var map := city.map()
	for building in city.buildings():
		if building.wall_tiles() != 1 or building.columns() < 4 or building.roof_tiles() < 1:
			continue
		var width := building.columns() * Building.TILE
		var depth := (building.wall_tiles() + building.roof_tiles()) * Building.TILE
		var east := building.position + Vector2(width * 0.5 + 16.0, -depth * 0.5)
		var west := building.position + Vector2(-width * 0.5 - 16.0, -depth * 0.5)
		var front := building.position + Vector2(0.0, 16.0)
		var north := building.position + Vector2(0.0, -depth - 16.0)
		if map.is_walkable(map.world_to_tile(east)) and map.is_walkable(map.world_to_tile(front)) \
				and map.is_walkable(map.world_to_tile(north)) \
				and map.is_walkable(map.world_to_tile(west)):
			return building
	return null

func _plan(building: Building) -> Array[Dictionary]:
	var width := building.columns() * Building.TILE
	var depth := (building.wall_tiles() + building.roof_tiles()) * Building.TILE
	var origin := building.position
	var east_edge := origin.x + width * 0.5
	var south := origin.y
	var north := origin.y - depth
	var cases: Array[Dictionary] = []
	# Beside: east of the building, level with its roof (a person, her facing the wall with her
	# pram, the lorry and a car one after another), and level with its wall.
	cases.append({"name": "beside-roof", "centre": Vector2(east_edge, south - depth * 0.75),
		"her": Vector2(east_edge + 22.0, south - depth * 0.75), "facing": Vector2.LEFT,
		"figures": [
			{"name": "person", "key": WALKER, "feet": Vector2(east_edge + 16.0, south - depth * 0.75 - 40.0), "shadow": 14.0},
			{"name": "lorry", "key": LORRY, "feet": Vector2(east_edge + 16.0, south - depth * 0.75 + 44.0), "shadow": 52.0,
				"tint": Color(0.75, 0.8, 0.7)},
			{"name": "car", "key": CAR, "feet": Vector2(east_edge + 40.0, south - depth * 0.75 - 80.0), "shadow": 40.0,
				"tint": Color(0.8, 0.35, 0.3)}]})
	cases.append({"name": "beside-wall", "centre": Vector2(east_edge, south - 20.0),
		"her": Vector2(east_edge + 22.0, south - 14.0), "facing": Vector2.LEFT,
		"figures": [
			{"name": "person", "key": WALKER, "feet": Vector2(east_edge + 16.0, south - 12.0), "shadow": 14.0},
			{"name": "lorry", "key": LORRY, "feet": Vector2(east_edge + 16.0, south + 44.0), "shadow": 52.0,
				"tint": Color(0.75, 0.8, 0.7)}]})
	# Behind: her feet 6px inside the lot's north edge, a person beside her, the lorry north.
	cases.append({"name": "behind", "centre": Vector2(origin.x, north),
		"her": Vector2(origin.x, north + Building.NORTH_EDGE_INSET), "facing": Vector2.UP,
		"figures": [
			{"name": "person", "key": WALKER, "feet": Vector2(origin.x - 40.0, north + Building.NORTH_EDGE_INSET), "shadow": 14.0},
			{"name": "lorry", "key": LORRY, "feet": Vector2(origin.x + 60.0, north - 8.0), "shadow": 52.0,
				"tint": Color(0.75, 0.8, 0.7)}]})
	# In front: at the wall, heads reaching past the one row of wall into the roof.
	cases.append({"name": "in-front", "centre": Vector2(origin.x, south),
		"her": Vector2(origin.x, south + 8.0), "facing": Vector2.UP,
		"figures": [
			{"name": "person", "key": WALKER, "feet": Vector2(origin.x - 40.0, south + 6.0), "shadow": 14.0},
			{"name": "lorry", "key": LORRY, "feet": Vector2(origin.x + 56.0, south + 22.0), "shadow": 52.0,
				"tint": Color(0.75, 0.8, 0.7)},
			{"name": "car", "key": CAR, "feet": Vector2(origin.x - 80.0, south + 30.0), "shadow": 40.0,
				"tint": Color(0.8, 0.35, 0.3)}]})
	var alley := _alley(_main.get("_city"))
	if not alley.is_empty():
		cases.append(alley)
	return cases

## An alley, one tile between two lots that share a south edge: a person, the lorry and her in it.
func _alley(city: City) -> Dictionary:
	var map := city.map()
	for a in city.buildings():
		for b in city.buildings():
			var gap := (b.position.x - b.columns() * Building.TILE * 0.5) \
					- (a.position.x + a.columns() * Building.TILE * 0.5)
			if not is_equal_approx(a.position.y, b.position.y) or not is_equal_approx(gap, Building.TILE):
				continue
			var middle := Vector2(a.position.x + a.columns() * Building.TILE * 0.5 + gap * 0.5, a.position.y)
			var depth := mini((a.wall_tiles() + a.roof_tiles()), (b.wall_tiles() + b.roof_tiles())) * Building.TILE
			if not map.is_walkable(map.world_to_tile(middle + Vector2(0.0, -16.0))) \
					or not map.is_walkable(map.world_to_tile(middle + Vector2(0.0, -depth + 16.0))):
				continue
			return {"name": "alley", "centre": middle + Vector2(0.0, -depth * 0.5),
				"her": middle + Vector2(0.0, -depth * 0.4), "facing": Vector2.UP,
				"figures": [
					{"name": "person", "key": WALKER, "feet": middle + Vector2(0.0, -depth * 0.8), "shadow": 14.0},
					{"name": "lorry", "key": LORRY, "feet": middle + Vector2(0.0, -depth * 0.15), "shadow": 52.0,
						"tint": Color(0.75, 0.8, 0.7)}]}
	return {}
