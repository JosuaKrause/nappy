extends EventDrawer
## An event drawer that records what a look tells it to draw instead of painting it, handed to an
## instance through `EventSurroundings.drawing_through()` the way its manager's spawner hands the real one. A check
## reads the pictures an event was drawn with off this, without reading what the look holds; which
## picture an event shows where is the look's to decide, and how a picture looks on a canvas is the
## real drawer's.
##
## The scenery of a partly animated picture (a crash's or a burst main's slices, a café sitter, the
## busker, a poster crew pasting) is built for real, since the look stands it as a node: a drawer
## handed the atlas the scenery is cut from builds it, and one handed none builds a scenery that
## lays nothing (`InertScenery`), which is still recorded. The scenery lays its pictures through the
## real drawer's own, or through `scenery_drawer` when a test hands one.

## Every picture the look asked for, in order: `{"canvas", "kind", "picture", "foot", "size",
## "rect", "mirrored", "colour", "band", "outline", "pass", "frame", "hollow"}`. `kind` is `&"stand"`, `&"paint"`, `&"caret"` (a danger caret: `foot` is its tip, `size` its width twice over, `colour` its colour, `hollow` whether it was drawn hollow, false for every other kind),
## `&"band"`, `&"faded"` or `&"scenery"`; `rect` is where the picture lands in `canvas`'s own space: a standing
## picture's box, its bottom edge centred on `foot` at `size` (its own size when it was asked for at
## zero), a painted one's rectangle, and a band's or a scenery's whole picture; `band` is the part a
## band or a scenery is cut to (no area for the whole), and for a faded picture the box round `outline`, the polygon it is cut to, which is
## empty for every other kind; `pass` counts the times `canvas` was drawn
## before this one, and `frame` is the process frame it was drawn in. A scenery's `canvas` is the
## scenery node itself, which the look stands behind its slice.
var draws: Array[Dictionary] = []

## How many times each canvas the look has drawn on was drawn again after the first, by instance id:
## its `draw` signal, emitted before every `_draw()` but the one it was first seen in, counts them.
var _passes := {}

## What the scenery this builds lays its pictures through, handed to it in
## `EventScenery.draw_through()` in place of the one the real drawer hands; null to keep that one.
var scenery_drawer: SceneryDrawer = null

## The outlines the look filled as shadows instead of casting them to a node (`fill_shadow()`), in
## order.
var filled: Array[PackedVector2Array] = []

## The same outlines by the canvas each was filled on and the time it was then drawn (`filled_on()`).
var _fills: Array[Dictionary] = []

## The shadow nodes this drawer has built, in the order built (`shadow_under()`).
var _shadows: Array[GroundShadow] = []

const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

func _init(atlas: AtlasLibrary = null) -> void:
	super(atlas)

## Overrides EventDrawer.stand.
func stand(canvas: CanvasItem, picture: String, foot: Vector2, size := Vector2.ZERO,
		mirrored := false, colour := Color.WHITE) -> void:
	var extent := size if size != Vector2.ZERO else EventPictures.native_size(picture)
	_record(canvas, &"stand", picture, Rect2(foot - Vector2(extent.x * 0.5, extent.y), extent),
			foot, extent, mirrored, colour)

## A part of a house's front, with its ground point where its foot is.
##
## Overrides EventDrawer.lay.
func lay(canvas: CanvasItem, laid: HouseFront.Laid, foot: Vector2) -> void:
	var at := foot + laid.at()
	_record(canvas, &"lay", String(laid.part().picture()), Rect2(at, Vector2.ZERO), at, Vector2.ZERO, false,
			laid.color())

## Overrides EventDrawer.paint.
func paint(canvas: CanvasItem, picture: String, rect: Rect2, colour := Color.WHITE) -> void:
	_record(canvas, &"paint", picture, rect, rect.position, rect.size, false, colour)

## Overrides EventDrawer.paint_band.
func paint_band(canvas: CanvasItem, picture: String, whole: Rect2, band: Rect2) -> void:
	_record(canvas, &"band", picture, whole, whole.position, whole.size, false, Color.WHITE, band)

## The faded part is kept as its `outline`, and its box in `band`, which is larger wherever the outline leans.
##
## Overrides EventDrawer.paint_faded.
func paint_faded(canvas: CanvasItem, picture: String, whole: Rect2, outline: PackedVector2Array,
		_shares: PackedFloat32Array) -> void:
	var part := Rect2(outline[0], Vector2.ZERO)
	for corner in outline:
		part = part.expand(corner)
	_record(canvas, &"faded", picture, whole, whole.position, whole.size, false, Color.WHITE, part,
			false, outline)

## Overrides EventDrawer.caret.
func caret(canvas: CanvasItem, at: Vector2, width: float, colour: Color, hollow: bool) -> void:
	_record(canvas, &"caret", "", Rect2(at - Vector2(width, width * 0.8), Vector2(width * 2.0, width * 1.3)),
			at, Vector2(width, width), false, colour, Rect2(), hollow)

## Overrides EventDrawer.scenery.
func scenery(picture: String, extent: Vector2, anchor: Vector2, shadow: String,
		band: Rect2, mirrored := false) -> EventScenery:
	var built: EventScenery = super(picture, extent, anchor, shadow, band, mirrored) \
			if _atlas != null else InertScenery.new()
	draws.append({"canvas": built, "kind": &"scenery", "picture": picture, "foot": anchor,
		"size": extent, "rect": Rect2(anchor - Vector2(extent.x * 0.5, extent.y), extent),
		"mirrored": mirrored, "colour": Color.WHITE, "band": band, "outline": PackedVector2Array(), "pass": 0,
		"frame": Engine.get_process_frames(), "hollow": false})
	return built

## A scenery for a drawer handed no atlas: it has nothing to cut its pictures from, so it builds
## no layers and lays nothing.
class InertScenery extends EventScenery:
	## Overrides EventScenery._ready.
	func _ready() -> void:
		pass

## Overrides EventDrawer.fill_shadow.
func fill_shadow(canvas: CanvasItem, outline: PackedVector2Array) -> void:
	filled.append(outline)
	_fills.append({"canvas": canvas.get_instance_id(), "outline": outline, "pass": _pass_of(canvas)})

## Every canvas a shadow was ever filled on that is still there.
func shaded() -> Array[CanvasItem]:
	var canvases: Array[CanvasItem] = []
	for fill in _fills:
		var canvas := instance_from_id(int(fill["canvas"])) as CanvasItem
		if canvas != null and canvas not in canvases:
			canvases.append(canvas)
	return canvases

## The shadows `canvas` shows now: the outlines filled the time it was last drawn, on `shown_on()`'s terms.
func filled_on(canvas: CanvasItem) -> Array[PackedVector2Array]:
	var shown_now: Array[PackedVector2Array] = []
	for fill in _fills:
		if fill["canvas"] == canvas.get_instance_id() and fill["pass"] == _pass_of(canvas):
			shown_now.append(fill["outline"])
	return shown_now

## Builds the owner's shadow as a recording node (`tests/recording_ground_shadow.gd`), on the same
## terms as the real drawer: none for a drawer with no atlas and none where the library draws
## shadows as polygons.
##
## Overrides EventDrawer.shadow_under.
func shadow_under(owner: Node2D) -> GroundShadow:
	if _atlas == null or _atlas.draws_shadows_as_polygons():
		return null
	var shadow: GroundShadow = RecordingGroundShadow.new(_atlas)
	owner.add_child(shadow)
	_shadows.append(shadow)
	return shadow

## The shadow node built for `owner`, or null where it has none.
func shadow_of(owner: Node) -> GroundShadow:
	for shadow in _shadows:
		if is_instance_valid(shadow) and shadow.get_parent() == owner:
			return shadow
	return null

## The scenery's drawer is this one's `scenery_drawer` when a test hands one, handed through the
## same `EventScenery.draw_through()` call the real drawer makes.
##
## Overrides EventDrawer._scenery_drawer.
func _scenery_drawer() -> SceneryDrawer:
	return scenery_drawer if scenery_drawer != null else super()

func _record(canvas: CanvasItem, kind: StringName, picture: String, rect: Rect2, foot: Vector2,
		size: Vector2, mirrored: bool, colour: Color, band := Rect2(), hollow := false,
		outline := PackedVector2Array()) -> void:
	draws.append({"canvas": canvas, "kind": kind, "picture": picture, "foot": foot, "size": size,
		"rect": rect, "mirrored": mirrored, "colour": colour, "band": band, "outline": outline,
		"pass": _pass_of(canvas), "frame": Engine.get_process_frames(), "hollow": hollow})

## Which time `canvas` is being drawn now, 0 for the first, counting from its `draw` signal.
func _pass_of(canvas: CanvasItem) -> int:
	var id := canvas.get_instance_id()
	if not _passes.has(id):
		_passes[id] = 0
		canvas.draw.connect(func() -> void: _passes[id] += 1)
	return _passes[id]

## What `canvas` shows now: the draws of the time it was last drawn, in order, since a retained
## `_draw()` paints the whole of its part again each time it runs. Keyed on the canvas's own count
## of draws (`_pass_of()`), so a canvas drawn again with nothing on it shows nothing, rather than
## what an earlier draw left. Empty before its first draw, and empty for a canvas that draws inside its own
## `draw` signal (`EntityHalo`), whose count moves on once it has drawn: a check of one reads `draws` and
## `shaded()`.
func shown_on(canvas: CanvasItem) -> Array[Dictionary]:
	var last: Array[Dictionary] = []
	var id := canvas.get_instance_id()
	if not _passes.has(id):
		return last
	var current: int = _passes[id]
	for entry in draws:
		if entry.canvas == canvas and entry.pass == current:
			last.append(entry)
	return last

## Every canvas the look has drawn on, in the order each was first drawn.
func canvases() -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	for entry in draws:
		if entry.canvas != null and not found.has(entry.canvas):
			found.append(entry.canvas)
	return found

## The slices a long picture was drawn in (`SpreadLook.Slice`, the nodes a look stands beside its
## event): each one drawn on, and each one a scenery was drawn behind (a crash's slice paints
## nothing of its own), in their order in the tree. A slice is drawn the frame after it is put in,
## so a check asks after that frame.
func slices() -> Array[SpreadLook.Slice]:
	var found: Array[SpreadLook.Slice] = []
	for canvas in canvases():
		var slice := canvas as SpreadLook.Slice
		if slice == null and canvas is EventScenery:
			slice = canvas.get_parent() as SpreadLook.Slice
		if slice != null and is_instance_valid(slice) and not found.has(slice):
			found.append(slice)
	found.sort_custom(func(first: SpreadLook.Slice, second: SpreadLook.Slice) -> bool:
		return first.get_index() < second.get_index())
	return found

## What every canvas shows now (`shown_on()`), the canvases in the order `canvases()` gives.
func shown() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for canvas in canvases():
		all.append_array(shown_on(canvas))
	return all

## `entry`'s rectangle in `instance`'s own space: where the picture lands about the event's origin,
## whichever canvas it was drawn on (the instance, one of its slices, its band).
static func rect_about(entry: Dictionary, instance: EventInstance) -> Rect2:
	var rect: Rect2 = entry.rect
	var canvas := entry.canvas as Node2D
	if canvas != null and canvas != instance:
		rect.position += canvas.global_position - instance.global_position
	return rect

## The outline a faded picture is cut to, in `instance`'s own space (`rect_about()`).
static func outline_about(entry: Dictionary, instance: EventInstance) -> PackedVector2Array:
	var from: Vector2 = rect_about(entry, instance).position - (entry.rect as Rect2).position
	return Transform2D(0.0, from) * (entry.outline as PackedVector2Array)

## `entry`'s foot in `instance`'s own space (`rect_about()`).
static func foot_about(entry: Dictionary, instance: EventInstance) -> Vector2:
	var foot: Vector2 = entry.foot
	var canvas := entry.canvas as Node2D
	if canvas != null and canvas != instance:
		foot += canvas.global_position - instance.global_position
	return foot
