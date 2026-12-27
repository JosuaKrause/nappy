extends RefCounted
## **Hears what the old looks of people and animals draw**, for `people.gd` beside it. The pictures go through the
## drawer every look is handed, so a drawer hears them; the shadows go to the shadow node the drawer makes, so a
## shadow node hears them; the carets, the leads and the muzzle flashes are the engine's own calls, so the three scripts
## that make them are given their own source again, in memory alone, with each call sent here first, as
## `steps/heard/canvas.gd` does. Every line is what the engine would lay: the lift of the canvas it is drawn on added.

const Sinks := preload("res://game/recordings/street-things/sinks.gd")
const PLACE := "res://game/recordings/event-looks/people_heard.gd"
const DRAWS_ITSELF := ["res://src/sprites.gd", "res://src/events/simulation/views/leash.gd",
		"res://src/events/simulation/views/rank_look.gd"]

## The calls of each canvas since it was last asked, by its instance id.
static var calls: Dictionary[int, Array] = {}


static func listen() -> bool:
	for path: String in DRAWS_ITSELF:
		var source := FileAccess.get_file_as_string(path)
		var told := source
		for call_name: String in ["colored_polygon", "polyline", "circle"]:
			told = told.replace("canvas.draw_%s(" % call_name, "_HEARD_HERE.%s(canvas, " % call_name)
		if told == source:
			push_error("people_heard: nothing to hear in %s" % path)
			return false
		var script := load(path) as GDScript
		script.source_code = told + "\nconst _HEARD_HERE := preload(\"%s\")\n" % PLACE
		if script.reload(true) != OK:
			return false
	return true


static func forget() -> void:
	calls.clear()


static func add(canvas: Object, line: Array) -> void:
	var of: Array = calls.get_or_add(canvas.get_instance_id(), [])
	of.append(line)


static func _lifted(canvas: CanvasItem, points: PackedVector2Array) -> PackedVector2Array:
	var lift: Vector2 = Sprites.base_transform_of(canvas).origin
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + lift)
	return moved


static func colored_polygon(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	add(canvas, ["outline", _lifted(canvas, points), color])


static func polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	add(canvas, ["line", _lifted(canvas, points), color, width])


static func circle(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	add(canvas, ["circle", _lifted(canvas, PackedVector2Array([at])), color, radius])


## The drawer every look is handed.
class Drawer extends EventDrawer:
	var shadows: Dictionary[int, Node] = {}
	var scenery_sink: Sinks.Scenery
	var _library: AtlasLibrary

	func _init(library: AtlasLibrary) -> void:
		super(library)
		_library = library

	## Overrides EventDrawer.stand.
	func stand(canvas: CanvasItem, picture: String, foot: Vector2, size := Vector2.ZERO,
			mirrored := false, colour := Color.WHITE) -> void:
		var extent: Vector2 = size if size != Vector2.ZERO else Vector2(AtlasTable.baked().native_size(StringName(picture)))
		var box := Sprites.standing_rect(foot, extent)
		box.position += Sprites.base_transform_of(canvas).origin
		add_line(canvas, ["picture", picture, box, mirrored, colour])

	## Overrides EventDrawer.paint.
	func paint(canvas: CanvasItem, picture: String, rect: Rect2, colour := Color.WHITE) -> void:
		var box := rect
		box.position += Sprites.base_transform_of(canvas).origin
		add_line(canvas, ["picture", picture, box, false, colour])

	## Overrides EventDrawer.paint_band.
	func paint_band(canvas: CanvasItem, picture: String, whole: Rect2, band: Rect2) -> void:
		var texels := Vector2(AtlasTable.baked().native_size(StringName(picture))) / whole.size
		var part := Rect2((band.position - whole.position) * texels, band.size * texels)
		var box := band
		box.position += Sprites.base_transform_of(canvas).origin
		add_line(canvas, ["part", picture, part, box, Color.WHITE])

	## Overrides EventDrawer.fill_shadow.
	func fill_shadow(canvas: CanvasItem, outline: PackedVector2Array) -> void:
		var lift: Vector2 = Sprites.base_transform_of(canvas).origin
		var moved := PackedVector2Array()
		for point in outline:
			moved.append(point + lift)
		add_line(canvas, ["outline", moved, Palette.SHADOW])

	## Overrides EventDrawer.shadow_under.
	func shadow_under(owner: Node2D) -> GroundShadow:
		var shadow := Shadow.new(_library)
		owner.add_child(shadow)
		return shadow

	## Overrides EventDrawer._scenery_drawer.
	func _scenery_drawer() -> SceneryDrawer:
		return Laid.new()

	func add_line(canvas: Object, line: Array) -> void:
		var of: Array = (load(PLACE).get("calls") as Dictionary).get_or_add(canvas.get_instance_id(), [])
		of.append(line)


## The layers of a partly animated picture, each laid on its own node, turned over about the figure's feet or not.
class Laid extends SceneryDrawer:
	## Overrides SceneryDrawer.draw.
	func draw(canvas: CanvasItem, texture: Texture2D, rect: Rect2, _source: Rect2, tint := Color.WHITE,
			_quarter_turns := 0) -> void:
		var mirrored := (canvas as Node2D).scale.x < 0.0
		var box := rect
		if mirrored:
			box.position.x = -box.end.x
		var of: Array = (load(PLACE).get("calls") as Dictionary).get_or_add(canvas.get_instance_id(), [])
		of.clear()
		of.append(["picture", String(texture.get_meta(&"named")), box, mirrored, tint])


## The shadow node: what it was last told to show, the rendered pictures and the ovals.
class Shadow extends GroundShadow:
	var heard_ovals: Array[Rect2] = []
	var heard_pictures: Array[Array] = []

	func _init(library: AtlasLibrary) -> void:
		super(library)

	## Overrides GroundShadow.begin_cast.
	func begin_cast() -> void:
		heard_ovals = []
		heard_pictures = []
		super()

	## Overrides GroundShadow.cast_more.
	func cast_more(ovals: Array[Rect2]) -> void:
		heard_ovals.append_array(ovals)
		super(ovals)

	## Overrides GroundShadow.cast_picture_more.
	func cast_picture_more(picture: StringName, at: Vector2) -> void:
		heard_pictures.append([picture, at])
		super(picture, at)
