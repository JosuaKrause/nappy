extends Node2D
## **The seven fronts of a public building (`PublicFront.Look`), each in every state it is seen in**, one state a row:
## whole, late in the run, with the power out, burning, and burnt. The buildings, their pictures and the fire are the
## game's own (`Building`, `FrontDrawer`, `BuildingFire`), stood side by side with no city round them.
##
## Not a suite: a headless run makes no pixels, so it runs as a scene in a window:
##
##     PUBLIC_FRONTS_OUT=<folder> "$GODOT" --path . --resolution 640x360 --disable-vsync \
##         res://tests/probes/public_fronts_in_every_state.tscn -- --no-save
##
## It saves one picture a state in the game's own pixels, named for the state, and quits. `PUBLIC_FRONTS_FLOORS` is
## how many floors they have (3), `PUBLIC_FRONTS_AT` moves them all, which rolls each anew (0).

enum State { WHOLE, LATE, DARK, BURNING, BURNT }

## One of each front, the portico alone under one of its three reliefs.
const LOOKS: Array[PublicFront.Look] = [PublicFront.Look.PORTICO_LION, PublicFront.Look.OX, PublicFront.Look.EAGLE,
		PublicFront.Look.LION, PublicFront.Look.VASE, PublicFront.Look.FRAMED, PublicFront.Look.FACE]
const TILES := Vector2i(10, 9)
const APART := 40.0
const LEFT := 24.0
const OVER := 50.0
const STREET := 40.0
## Late enough for broken and boarded windows.
const LATE_DAY := 13
const PAGES: Array[StringName] = [CityKit.ATLAS_GROUP, &"front_fire", &"events", &"buildings"]

var _library := AtlasLibrary.new()
var _stand: SubViewport

## The fire on one front, as the event draws it (`FireLook`).
class Burning extends Node2D:
	var _fire: BuildingFire
	var _drawer: EventDrawer

	func _init(fire: BuildingFire, drawer: EventDrawer) -> void:
		_fire = fire
		_drawer = drawer

	func _draw() -> void:
		for part in _fire.smoke():
			_drawer.paint_faded(self, part.picture_at(0), part.rect(), part.outline(), part.shares())
		for piece in _fire.pieces():
			_drawer.paint(self, piece.picture_at(0), piece.rect())
		for laid in _fire.standing_out():
			_drawer.lay(self, laid, Vector2.ZERO)

func _ready() -> void:
	var out := OS.get_environment("PUBLIC_FRONTS_OUT")
	if out == "" or DisplayServer.get_name() == "headless":
		push_error("PUBLIC_FRONTS_OUT names no folder, or this run has no window")
		get_tree().quit(1)
		return
	for page in PAGES:
		_library.acquire(page)
	for state: State in State.values():
		await _show(state)
		var name := (State.find_key(state) as String).to_lower()
		_stand.get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("wrote ", name)
		_stand.queue_free()
		await get_tree().process_frame
	get_tree().quit()

func _show(state: State) -> void:
	var floors := _setting("PUBLIC_FRONTS_FLOORS", 3)
	var size := Vector2(TILES) * Building.TILE
	_stand = SubViewport.new()
	_stand.size = Vector2i(roundi(2.0 * LEFT + LOOKS.size() * (size.x + APART) - APART),
			roundi(OVER + size.y + STREET))
	_stand.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stand.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_stand)
	var ground := ColorRect.new()
	ground.color = Color("8a7a62")
	ground.size = Vector2(_stand.size)
	_stand.add_child(ground)
	for i in LOOKS.size():
		var building := Building.new(FrontGrid.new())
		building.stand_on(Rect2i(TILES * i, TILES), size, 3 * i + _setting("PUBLIC_FRONTS_AT", 0),
				GameEnums.BlockPurpose.CIVIC, floors * CityKit.FLOOR)
		building.equip(_library, RoofDrawer.new(_library), FrontDrawer.new(_library))
		building.position = Vector2(LEFT + i * (size.x + APART) + size.x * 0.5, _stand.size.y - STREET)
		_stand.add_child(building)
		building.wear(LOOKS[i])
		building.residence().set_resident(true)
		if state == State.LATE:
			building.show_day(LATE_DAY)
		if state == State.DARK:
			building.switch_power(false)
		if state == State.BURNT:
			building.show_condition(Building.Condition.BURNT)
		if state == State.BURNING:
			var front := building.facade()
			var fire := Burning.new(BuildingFire.new(front), EventDrawer.new(_library))
			fire.position = front.foot()
			_stand.add_child(fire)
	for frame in 4:
		await RenderingServer.frame_post_draw

static func _setting(name: String, otherwise: int) -> int:
	return int(OS.get_environment(name)) if OS.has_environment(name) else otherwise
