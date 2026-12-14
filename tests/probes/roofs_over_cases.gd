extends Node
## Evidence rig for fluffy-elk, buildings over the people and shadows beside and behind them: what
## stands beside, behind and in front of a building, photographed in the real game on a real city.
## It runs on any checkout (the buildings under every entity, the roof alone among them, the whole
## building among them) and takes the same pictures from each, so a set is the same scene.
##
## A scene, not a suite: it runs the real `main.tscn` windowed, with the streets empty, stands her
## and the rig's figures at chosen feet, and crops the viewport round them. The figures are the
## pictures the game draws, each in the city's own entity layer with its shadow from the shadow page:
## a person (`events/neighbor_side`) and a lorry (`events/army_truck`, 60x38). Hers is the real one.
## The day's own events, the crowd, the HUD and the thought over her are hidden in the stills.
##
##   ROOFS_OUT=<dir> godot --path . res://tests/probes/roofs_over_cases.tscn -- \
##       --no-save --no-title --seed 4242 --day 1 --invincible --steady-camera --no-telemetry
##
## `ROOFS_MODE` picks what it does, the stills when it is not set:
## - the stills: per case `<case>.png`, the case's own crop enlarged `ENLARGE` times with no
##   smoothing, and `cases.txt`, one line per case with how many pixels of each figure's picture lie
##   over a lot while its feet are north of that lot's south edge, which is what the building takes.
## - `cost`: the draw calls and the frame time of the street the run starts her in (`cost-*.txt`).
## - `walk`: her walking up the side of a block with the street's own people about, numbered PNGs,
##   twenty to the second when run with `--fixed-fps 60`.
## - `census`: **everything the city and the day stand on the ground, asked what a building takes of
##   it**: she is moved over the whole map so that each part of it streams in, and for every kind
##   of thing met the widest reach of its picture into a lot it stands beside or behind is kept, as
##   is whether its own feet were ever inside a lot (`census.txt`). What nobody can say is said: a kind
##   that was met and drew nothing is `not measured`, and the rows and props no spot had any of are
##   `never met`. Nothing is photographed, so it
##   runs headless, with the events and the crowd on. `ROOFS_CATCH=<part of a kind>` has it stop at
##   the first thing of that kind a building takes `CATCH_FROM` px or more of in her view, and save
##   the street round it as it stands (`caught-*.png`); that one needs a window.
## - `rows`: for every row of the catalogue, how wide its picture is and the most of it a building can
##   take, `danger` beside those that can end the day or drive into her (`rows.txt`): placed, its feet stand at a tile's centre, 16px from a lot;
##   moving, they come as near a wall as its body reaches, and no nearer.

const CHASERS: Array[String] = ["door_guard", "robber_giving_chase", "van_guard_giving_chase",
	"policeman_giving_chase", "guardsman_giving_chase", "masked_pursuer"]
const GROUPS: Array[StringName] = [&"crowd", &"events"]
const PERSON := &"events/neighbor_side"
const LORRY := &"events/army_truck"
## Frames to let the city draw after a case is set up.
const SETTLE_FRAMES := 45
## Frames before the first case, for the day to begin.
const BOOT_FRAMES := 240
## How many PNG pixels one screen pixel becomes; a world pixel is two screen pixels at the play zoom.
const ENLARGE := 2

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

## One picture to take: the world rectangle it frames, where she stands (`INF` keeps her out of the
## picture) and which way she faces, and the figures beside her.
class Case extends RefCounted:
	var name := ""
	var frame := Rect2()
	var her := Vector2.INF
	var facing := Vector2.DOWN
	var figures: Array[RigFigure] = []
	## A row of the catalogue stood in the picture, or "", and where its feet are.
	var row := ""
	var row_at := Vector2.ZERO

	func _init(called: String, middle: Vector2, size := Vector2(120.0, 112.0)) -> void:
		name = called
		frame = Rect2(middle - size * 0.5, size)

	func with_her(at: Vector2, look: Vector2) -> Case:
		her = at
		facing = look
		return self

	func with_the_event(id: String, at: Vector2) -> Case:
		row = id
		row_at = at
		return self

	func with_a(key: StringName, feet: Vector2, shadow: float, atlas: AtlasLibrary,
			tint := Color.WHITE) -> Case:
		var figure := RigFigure.new()
		figure.atlas = atlas
		figure.key = key
		figure.position = feet
		figure.shadow_width = shadow
		figure.tint = tint
		figures.append(figure)
		return self

## `ROOFS_MODE=cost`: `COST_WARMUP` frames, then `COST_FRAMES` of samples.
const COST_WARMUP := 300
const COST_FRAMES := 600
## `ROOFS_MODE=walk`: a frame every `WALK_EVERY` process frames.
const WALK_EVERY := 3
## Frames before she sets off: at a fixed frame rate they pass faster than the day takes to begin.
const WALK_BOOT_FRAMES := 900
const WALK_CROP := Vector2i(400, 300)
## `ROOFS_MODE=census`: how far apart the spots she is moved over stand, and the frames she stays at
## each, the things that move included.
const CENSUS_STEP := 420.0
const CENSUS_FRAMES := 24
## `ROOFS_CATCH`: the fewest px across a building takes of what is photographed.
const CATCH_FROM := 8.0

var _main: Node
var _mode := ""
var _out := ""
var _atlas := AtlasLibrary.new()
var _frames := 0
var _stage := 0
var _building: Building
var _cases: Array[Case] = []
var _case_index := 0
var _staged: EventInstance = null
var _report: PackedStringArray = []
var _walk_frames := 0
var _walk_end := 0.0
var _draw_calls: Array[float] = []
var _frame_ms: Array[float] = []
var _spots: Array[Vector2] = []
var _lots: Array[Rect2] = []
## By kind of thing: the most of its picture a building took, `[px wide, px tall, share, where]`.
var _taken := {}
## By kind of thing, where its feet were met inside a lot, the deepest.
var _inside := {}
var _inside_at := {}
var _catch := OS.get_environment("ROOFS_CATCH")
var _caught: Array = []
var _met := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mode = OS.get_environment("ROOFS_MODE")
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
	match _mode:
		"cost":
			_sample_the_street(delta)
		"walk":
			_walk_up_the_side(city, player)
		"rows":
			_list_the_rows()
			get_tree().quit(0)
		"census":
			_take_the_census(city, player)
		_:
			_take_the_stills(city, player)

func _write(name: String, lines: PackedStringArray) -> void:
	var file := FileAccess.open(_out.path_join(name), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()

# ----------------------------------------------------------------- stills ---

func _take_the_stills(city: City, player: Stroller) -> void:
	if _stage > 0 and _case_index < _cases.size():
		_clear_the_street(city, player)
	if _stage == 0 and _frames >= BOOT_FRAMES:
		_lots = _lots_of(city)
		_plan(city)
		_stage = 1
		_frames = 0
		_set_up(city, player)
	elif _stage == 1 and _frames == SETTLE_FRAMES:
		_stage = 2
		await _photograph(player)
		for figure in _cases[_case_index].figures:
			figure.free()
		_case_index += 1
		if _case_index == _cases.size():
			_write("cases.txt", _report)
			get_tree().quit(0)
			return
		_set_up(city, player)
		_stage = 1
		_frames = 0

func _set_up(city: City, player: Stroller) -> void:
	var case := _cases[_case_index]
	if case.her != Vector2.INF:
		player.reset_at(case.her, case.facing)
	else:
		# Facing the picture, so that the camera's lead brings it into the view and not out of it.
		var aside := _out_of(case.frame, city)
		player.reset_at(aside, (case.frame.get_center() - aside).normalized())
	for figure in case.figures:
		city.add_entity(figure)
	_staged = null
	if not case.row.is_empty():
		var simulation: WorldSimulation = _main.get("_city_simulation")
		_staged = simulation.events().spawn_extra(Shipped.rows().by_id(case.row), case.row_at)

## Hides everything in the street that is not the case's: the day's events, the crowd, the thought over
## her and the screen's own layers.
func _clear_the_street(city: City, player: Stroller) -> void:
	for child in city.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		if child != _staged and (child is EventInstance or child is CrowdAgent
				or child is SpreadLook.Slice):
			# Clear rather than hidden: an event that is drawn shows itself again every frame.
			(child as Node2D).modulate.a = 0.0
	player.modulate.a = 1.0 if _cases[_case_index].her != Vector2.INF else 0.0
	for child in player.get_children():
		if child is ThoughtBubble:
			(child as ThoughtBubble).hide()
	_hide_the_screens_layers()

func _hide_the_screens_layers() -> void:
	for child in _main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).hide()

## Walkable ground near `frame` and outside it, where she waits out a picture she is not in.
func _out_of(frame: Rect2, city: City) -> Vector2:
	var map := city.map()
	var clear := frame.grow(52.0)
	for away in range(1, 12):
		for step: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP,
				Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var at := map.tile_to_world(map.world_to_tile(
					frame.get_center() + step * away * float(Tuning.TILE_SIZE)))
			if not clear.has_point(at) and map.is_walkable(map.world_to_tile(at)):
				return at
	return frame.get_center()

func _photograph(player: Stroller) -> void:
	var case := _cases[_case_index]
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var to_screen := get_viewport().get_canvas_transform()
	var from := (to_screen * case.frame.position).round()
	var size := (case.frame.size * to_screen.get_scale()).round()
	if not Rect2(Vector2.ZERO, image.get_size()).encloses(Rect2(from, size)):
		push_error("%s is not whole in the view" % case.name)
	var piece := image.get_region(Rect2i(Vector2i(from), Vector2i(size)))
	piece.resize(piece.get_width() * ENLARGE, piece.get_height() * ENLARGE,
			Image.INTERPOLATE_NEAREST)
	piece.save_png(_out.path_join(case.name + ".png"))
	var line := case.name
	if case.her != Vector2.INF:
		line += " | she stands at %s" % player.global_position
	for figure in case.figures:
		var most := _taken_of(figure.picture_rect(), figure.global_position.y)
		line += " | %s %dx%d of %dx%d px" % [String(figure.key).get_file(), int(most.size.x),
				int(most.size.y), int(figure.picture_rect().size.x),
				int(figure.picture_rect().size.y)]
	_report.append(line)
	print("ROOFS_CASE ", line)

## The widest piece of `picture` that lies over one lot whose south edge is south of `feet`.
func _taken_of(picture: Rect2, feet: float) -> Rect2:
	var most := Rect2()
	for lot in _lots:
		if feet < lot.end.y and lot.intersects(picture):
			var over := lot.intersection(picture)
			if over.get_area() > most.get_area():
				most = over
	return most

func _lots_of(city: City) -> Array[Rect2]:
	var lots: Array[Rect2] = []
	for building in city.buildings():
		lots.append(_lot_of(building))
	return lots

func _lot_of(building: Building) -> Rect2:
	var size := Vector2(building.columns(), building.wall_tiles() + building.roof_tiles()) \
			* Building.TILE
	return Rect2(building.position - Vector2(size.x * 0.5, size.y), size)

## How far from the north edge of the map a pictured building starts, so that its picture is all city.
const MAP_EDGE_CLEARANCE := 96.0

## The first building `wall_rows` of wall or more high (that many exactly when `exactly`) with
## walkable ground along its east side, its front and its north edge.
func _pick(city: City, wall_rows: int, exactly: bool) -> Building:
	var map := city.map()
	for building in city.buildings():
		if building.wall_tiles() < wall_rows or exactly and building.wall_tiles() != wall_rows \
				or building.columns() < 4 or building.is_power_station():
			continue
		var lot := _lot_of(building)
		var ok := lot.position.y > MAP_EDGE_CLEARANCE
		for at: Vector2 in [Vector2(lot.end.x + 16.0, lot.end.y - 8.0),
				Vector2(lot.end.x + 16.0, lot.position.y + 8.0),
				Vector2(lot.get_center().x, lot.end.y + 16.0),
				Vector2(lot.end.x + 16.0, lot.end.y + 16.0),
				Vector2(lot.get_center().x, lot.position.y - 16.0)]:
			ok = ok and map.is_walkable(map.world_to_tile(at))
		if ok:
			return building
	return null

func _plan(city: City) -> void:
	var green := Color(0.75, 0.8, 0.7)
	var low := _lot_of(_pick(city, 1, true))
	var tall := _lot_of(_pick(city, 3, false))
	var east := low.end.x
	# Beside, level with the wall: she pushes the pram at it, and a lorry passes along it.
	_cases.append(Case.new("beside-wall-her", Vector2(east, low.end.y - 32.0)) \
			.with_her(Vector2(east + 22.0, low.end.y - 10.0), Vector2.LEFT))
	_cases.append(Case.new("beside-wall-lorry", Vector2(tall.end.x + 4.0, tall.end.y - 40.0), Vector2(120.0, 96.0)) \
			.with_a(LORRY, Vector2(tall.end.x + 16.0, tall.end.y - 30.0), 52.0, _atlas, green))
	# Beside, level with the roof.
	_cases.append(Case.new("beside-roof-her", Vector2(tall.end.x, tall.position.y + 40.0)) \
			.with_her(Vector2(tall.end.x + 22.0, tall.position.y + 62.0), Vector2.LEFT))
	_cases.append(Case.new("beside-roof-lorry", Vector2(tall.end.x + 4.0, tall.position.y + 40.0), Vector2(120.0, 96.0)) \
			.with_a(LORRY, Vector2(tall.end.x + 16.0, tall.position.y + 52.0), 52.0, _atlas, green))
	# Behind, as close to the north edge as her body comes, and a person beside her.
	_cases.append(Case.new("behind", Vector2(low.get_center().x, low.position.y - 28.0)) \
			.with_her(Vector2(low.get_center().x - 20.0, low.position.y - 8.0), Vector2.RIGHT) \
			.with_a(PERSON, Vector2(low.get_center().x + 36.0, low.position.y - 2.0), 14.0, _atlas))
	# In front, hugging the lowest wall there is: both heads reach past it into the roof.
	_cases.append(Case.new("in-front", Vector2(low.get_center().x, low.end.y - 26.0)) \
			.with_her(Vector2(low.get_center().x + 14.0, low.end.y + 9.0), Vector2.UP) \
			.with_a(PERSON, Vector2(low.get_center().x - 26.0, low.end.y + 6.0), 14.0, _atlas))
	# At the corner, her feet just south of the front and the pram north-west of them.
	_cases.append(Case.new("corner", Vector2(east, low.end.y - 24.0)) \
			.with_her(Vector2(east + 18.0, low.end.y + 8.0), Vector2(-1.0, -1.0)))
	_plan_a_fire(city)
	_plan_a_passage(city, "alley-her", Tuning.ALLEY_WIDTH_TILES)
	_plan_a_passage(city, "archway-her", 1)
	_plan_her_home(city)
	_plan_a_street_door(city)
	_plan_the_station(city)

## The fire the game sites along a front: on the frontage lane of a real sidewalk, where it burns the
## whole facade, its flames on the wall line and its feet half a tile south of it. The narrowest front
## that qualifies, so that all of it is in the picture.
func _plan_a_fire(city: City) -> void:
	var map := city.map()
	var front := Rect2()
	for building in city.buildings():
		var lot := _lot_of(building)
		if building.is_power_station() or building.columns() < 4 \
				or lot.position.y < MAP_EDGE_CLEARANCE \
				or front.has_area() and front.size.x <= lot.size.x:
			continue
		var open := true
		for col in building.columns():
			open = open and map.pavement_inward(map.world_to_tile(Vector2(
					building.column_centre_x(col), lot.end.y + 16.0))) == Vector2i.UP
		if open:
			front = lot
	if not front.has_area():
		push_error("no front with a sidewalk along all of it")
		return
	var foot := map.tile_to_world(map.world_to_tile(
			Vector2(front.get_center().x + 1.0, front.end.y + 16.0)))
	_cases.append(Case.new("fire", Vector2(front.get_center().x, front.end.y - 50.0),
			Vector2(front.size.x + 40.0, 180.0)).with_the_event("burning_building", foot))

## Her in a passage `tiles` wide between two lots, the pram turned at its west wall: an alley is
## `Tuning.ALLEY_WIDTH_TILES`, the archway out of a courtyard is one.
func _plan_a_passage(city: City, name_of_it: String, tiles: int) -> void:
	var map := city.map()
	for a in city.buildings():
		for b in city.buildings():
			var west := _lot_of(a)
			var east := _lot_of(b)
			if not is_equal_approx(west.end.y, east.end.y) \
					or not is_equal_approx(east.position.x - west.end.x, tiles * Building.TILE):
				continue
			var tall := minf(west.size.y, east.size.y)
			var mouth := Vector2(west.end.x + Building.TILE * 0.5, west.end.y)
			if tall < 64.0 or not map.is_walkable(map.world_to_tile(mouth + Vector2.UP * 16.0)) \
					or not map.is_walkable(map.world_to_tile(mouth + Vector2.UP * 112.0)):
				continue
			var from_the_wall := minf(22.0, tiles * Building.TILE * 0.5)
			_cases.append(Case.new(name_of_it, Vector2(west.end.x + tiles * Building.TILE * 0.5,
					mouth.y - 56.0), Vector2(150.0, 120.0)) \
					.with_her(Vector2(west.end.x + from_the_wall, mouth.y - 44.0), Vector2.LEFT))
			return
	push_error("no passage %d tiles wide" % tiles)

## Her in the notch her street door stands in: as she steps out, and turned at its side wall.
func _plan_her_home(city: City) -> void:
	var door := city.home_door().position
	var middle := door + Vector2(0.0, 10.0)
	_cases.append(Case.new("home-notch-out", middle, Vector2(150.0, 120.0)) \
			.with_her(door + Vector2(0.0, 14.0), Vector2.DOWN))
	_cases.append(Case.new("home-notch-side", middle, Vector2(150.0, 120.0)) \
			.with_her(door + Vector2(-12.0, 26.0), Vector2.LEFT))

## Her at the street door of the first building with one.
func _plan_a_street_door(city: City) -> void:
	var map := city.map()
	for building in city.buildings():
		var col: int = building.call("_entrance_door_col")
		if col < 0:
			continue
		var at := Vector2(building.column_centre_x(col), building.position.y)
		if not map.is_walkable(map.world_to_tile(at + Vector2.DOWN * 16.0)):
			continue
		_cases.append(Case.new("street-door", at + Vector2(0.0, -24.0)) \
				.with_her(at + Vector2(0.0, 9.0), Vector2.UP))
		return

## Her beside the power station's yard, and a person at its hall's door.
func _plan_the_station(city: City) -> void:
	var map := city.map()
	if not map.has_power_station():
		return
	for building in city.buildings():
		if not building.is_power_station():
			continue
		var lot := _lot_of(building)
		var hall := building.hall_cols()
		var yard_is_east := hall.x == 0
		var edge := lot.end.x if yard_is_east else lot.position.x
		var out := 1.0 if yard_is_east else -1.0
		_cases.append(Case.new("station-yard", Vector2(edge, lot.end.y - 70.0)) \
				.with_her(Vector2(edge + out * 22.0, lot.end.y - 48.0), Vector2(-out, 0.0)))
		var door := map.power_station_door_position()
		_cases.append(Case.new("station-door", Vector2(door.x, lot.end.y - 20.0)) \
				.with_a(PERSON, Vector2(door.x, lot.end.y), 14.0, _atlas))

# ----------------------------------------------------------------- census ---

func _take_the_census(city: City, player: Stroller) -> void:
	if _stage == 0:
		if _frames < BOOT_FRAMES:
			return
		_lots = _lots_of(city)
		var map := city.map()
		var y := CENSUS_STEP * 0.5
		while y < map.world_size().y:
			var x := CENSUS_STEP * 0.5
			while x < map.world_size().x:
				_spots.append(Vector2(x, y))
				x += CENSUS_STEP
			y += CENSUS_STEP
		_stage = 1
		_frames = 0
		player.reset_at(_walkable_near(_spots[0], city))
		return
	if _stage == 2:
		return
	if _frames % 6 == 0:
		_count_what_stands(city)
		if not _caught.is_empty():
			_stage = 2
			_photograph_the_caught()
			return
	if _frames < CENSUS_FRAMES:
		return
	_frames = 0
	_spots.pop_front()
	if _spots.is_empty():
		_report_the_census()
		get_tree().quit(0)
		return
	player.reset_at(_walkable_near(_spots[0], city))

func _is_in_view(rect: Rect2) -> bool:
	return get_viewport().get_visible_rect().encloses(get_viewport().get_canvas_transform() * rect)

## Saves the street round what `ROOFS_CATCH` waited for, on the frame it was met.
func _photograph_the_caught() -> void:
	var kind: String = _caught[0]
	var picture: Rect2 = _caught[1]
	await RenderingServer.frame_post_draw
	var to_screen := get_viewport().get_canvas_transform()
	var frame := Rect2(picture.get_center() - Vector2(90.0, 70.0), Vector2(180.0, 140.0))
	var image := get_viewport().get_texture().get_image()
	var piece := image.get_region(Rect2i(to_screen * frame).intersection(
			Rect2i(Vector2i.ZERO, image.get_size())))
	piece.resize(piece.get_width() * ENLARGE, piece.get_height() * ENLARGE,
			Image.INTERPOLATE_NEAREST)
	piece.save_png(_out.path_join("caught-%s.png" % kind.replace(" ", "-")))
	print("ROOFS_CAUGHT %s at %s" % [kind, picture])
	get_tree().quit(0)

func _walkable_near(at: Vector2, city: City) -> Vector2:
	var map := city.map()
	var tile := map.world_to_tile(at)
	for away in 12:
		for dy in range(-away, away + 1):
			for dx in range(-away, away + 1):
				if map.is_walkable(tile + Vector2i(dx, dy)):
					return map.tile_to_world(tile + Vector2i(dx, dy))
	return at

func _count_what_stands(city: City) -> void:
	for child in city.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		var node := child as Node2D
		if node == null or not node.visible or node is Building or node is Stroller:
			continue
		var kind := ""
		var picture := Rect2()
		if node is EventInstance:
			var event := node as EventInstance
			if event.is_gone():
				continue
			kind = "event " + event.row_id() + (" waiting" if event.is_waiting() else "")
			picture = event.drawn_rect()
		elif node is CrowdAgent:
			# What nobody can see is moved about as the crowd likes, across a lot's corner included.
			if (node as CrowdAgent).is_out_of_sight():
				continue
			kind = "crowd " + ("car" if (node as CrowdAgent).picture_box().size.x > 30.0 else "walker")
			picture = (node as CrowdAgent).picture_box()
		elif node is SpreadLook.Slice:
			kind = "event %s, one slice of it" % _row_of_a_slice(node)
			picture = _drawn_by(node)
		elif node is Prop:
			var prop := node as Prop
			kind = "city prop " + (Prop.Kind.keys()[prop.kind()] as String).to_lower()
			picture = _drawn_by(node)
		else:
			var script: Script = node.get_script()
			kind = "city " + (String(script.get_global_name()) if script != null \
					and script.get_global_name() != &"" else node.get_class())
			if node == city.home_door():
				kind = "city her street door"
			picture = _drawn_by(node)
			if node is ClosureMarker:
				kind += " " + (ClosureMarker.Piece.keys()[int(node.get("_piece"))] as String).to_lower()
		if not _met.has(kind):
			_met[kind] = false
		# Nothing can be taken of what has not drawn yet, and such a thing was not measured.
		if not picture.has_area():
			continue
		_met[kind] = true
		var feet := node.global_position
		var most := _taken_of(picture, feet.y)
		if not _catch.is_empty() and kind.contains(_catch) and most.size.x >= CATCH_FROM \
				and _is_in_view(picture.grow(40.0)):
			_caught = [kind, picture]
			return
		if most.size.x >= 0.5:
			var share := most.get_area() / picture.get_area()
			var known: Array = _taken.get(kind, [0, 0, 0.0, Vector2.ZERO])
			if share > float(known[2]):
				_taken[kind] = [int(most.size.x), int(most.size.y), share, feet, picture.size]
		for lot in _lots:
			# Feet on an edge stand outside: at the north one the picture rises away from the lot.
			if lot.grow(-0.01).has_point(feet):
				var deep := lot.end.y - feet.y
				if deep > float(_inside.get(kind, -1.0)):
					_inside[kind] = deep
					_inside_at[kind] = feet

func _report_the_census() -> void:
	var kinds: Array = _met.keys()
	kinds.sort()
	for kind: String in kinds:
		var line := "%-34s" % kind
		if _taken.has(kind):
			var most: Array = _taken[kind]
			line += " at most %dx%d px of %s (%d%%) at %s" % [most[0], most[1], most[4],
					roundi(float(most[2]) * 100.0), most[3]]
		else:
			line += " nothing" if _met[kind] else " not measured: it drew nothing while it was near"
		if _inside.has(kind):
			line += "; feet inside a lot, %.1fpx north of its south edge, at %s" % [
					float(_inside[kind]), _inside_at[kind]]
		_report.append(line)
		print("ROOFS_CENSUS ", line)
	for id in _never_met():
		_report.append("%-34s never met" % id)
	_write("census.txt", _report)

## The rows of the catalogue, the men who step out of something, and the kinds of prop no spot of this
## run had any of.
func _never_met() -> PackedStringArray:
	var missing := PackedStringArray()
	var ids: Array[String] = CHASERS.duplicate()
	for row in CatalogueRows.every():
		if not ids.has(row.id()):
			ids.append(row.id())
	ids.sort()
	for id in ids:
		if not _met.has("event " + id) and not _met.has("event " + id + " waiting"):
			missing.append("event " + id)
	for kind: String in Prop.Kind.keys():
		if not _met.has("city prop " + kind.to_lower()):
			missing.append("city prop " + kind.to_lower())
	return missing

## What `node` drew itself, as the renderer has it, in the world: its picture, and its shadow where it
## draws that with the picture. Empty for what has drawn nothing yet.
func _drawn_by(node: Node2D) -> Rect2:
	return node.global_transform * RenderingServer.debug_canvas_item_get_rect(node.get_canvas_item())

func _row_of_a_slice(slice: Node2D) -> String:
	var held: WeakRef = slice.get("_look")
	var look := held.get_ref() as SpreadLook
	return look.event.row_id() if look != null else "gone"

# ------------------------------------------------------------------- rows ---

func _list_the_rows() -> void:
	var rows := CatalogueRows.every()
	# The men who step out of something and come for her are no day's own rows.
	for id: String in CHASERS:
		rows.append(Shipped.rows().by_id(id))
	for row in rows:
		var line := "%-22s %-6s" % [row.id(), "danger" if row.ends_the_day() or row.drives() else ""]
		for vertical: bool in [false, true]:
			var box := EventFootprints.drawn_box_of(row, vertical)
			if not box.has_area():
				continue
			var placed := maxf(0.0, box.end.x - Tuning.TILE_SIZE * 0.5)
			line += " | %s %dpx wide: placed %dpx (%d%%)" % ["down the screen" if vertical
					else "across it", int(box.size.x), int(placed),
					roundi(placed / box.size.x * 100.0)]
			if row.moves() or row.pursues():
				var near := maxf(0.0, box.end.x - EventInstance.mover_for(row).body_reach())
				line += ", at a wall %dpx (%d%%)" % [int(near), roundi(near / box.size.x * 100.0)]
		_report.append(line)
		print("ROOFS_ROWS ", line)
	_write("rows.txt", _report)

# ------------------------------------------------------------------- walk ---

## Walks her north up the east side of the first block with a roof of two rows or more and a
## walkable side, holding the keys for north and west, so that she slides along the wall with the
## pram pushed at it, and saves what is beside her.
func _walk_up_the_side(city: City, player: Stroller) -> void:
	if _stage == 0:
		if _frames < WALK_BOOT_FRAMES:
			return
		var map := city.map()
		for building in city.buildings():
			if building.roof_tiles() < 2 or building.columns() < 4:
				continue
			var lot := _lot_of(building)
			var ok := true
			var y := lot.end.y + 40.0
			while y > lot.position.y - 60.0:
				ok = ok and map.is_walkable(map.world_to_tile(Vector2(lot.end.x + 24.0, y)))
				y -= 16.0
			if ok:
				_building = building
				break
		if _building == null:
			push_error("no block with a walkable side")
			get_tree().quit(1)
			return
		var side := _lot_of(_building)
		player.reset_at(Vector2(side.end.x + 24.0, side.end.y - 2.0), Vector2.UP)
		Input.action_press("move_up")
		Input.action_press("move_left")
		_walk_end = side.position.y - 56.0
		_stage = 1
		_frames = 0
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
		Input.action_release("move_left")
		print("ROOFS_WALK frames=%d" % _walk_frames)
		get_tree().quit(0)

# ------------------------------------------------------------------- cost ---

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
	_write("cost-%d.txt" % Time.get_ticks_msec(), PackedStringArray([line]))
	get_tree().quit(0)
