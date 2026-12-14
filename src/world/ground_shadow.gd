class_name GroundShadow
extends Node2D
## **One object's shadow, drawn from its picture on the shadow page** and on the shadow
## draw layer (`DrawLayer.Layer.SHADOWS`): a child of the object it is the shadow of, so it goes
## where the object goes, is culled with its own small rectangle and hides when the object does,
## while it is drawn with every other shadow rather than between the sprites around it.
##
## **A shadow is either a set of level ovals or one rendered picture.** Somebody drawn from a model
## (`WalkerFigure`, `CarLook`, an event's `ModelledVehicle`) casts the long shadow rendered from that model (`cast_picture()`), which
## falls to the west and to the south whichever way they face, as a building's does; it is a picture
## of its own for each of the eight ways (`WAYS`) and is never mirrored, since a mirrored one would
## fall toward the light. Everything else casts ovals (`cast()`).
##
## The ovals are `GroundShape.shadow_ovals()` or `paired_shadow_ovals()`: the
## shape stays the source, and each oval is the one baked circle (`GroundShape.shadow_oval_image()`)
## drawn into the oval's rectangle, tinted `Palette.SHADOW`. So the picture, the polygon the debug
## view traces (`GroundShape.oval_outline()`) and the ground the object stands on are one datum.
## **The object still draws its own shadow**, through this node: one canvas item spanning a whole
## field and drawing every shadow in it would intersect the screen always and draw every shadow
## there is, the culling lost.
##
## It takes its own reference on the shadow page while it is in the tree, the proof every drawing
## node keeps that the page it draws from is there (`AtlasLibrary.acquire()`), and redraws only when
## what it is cast changes: an oval under somebody who walks on is drawn once, and a rendered shadow
## with every frame of the walk.

## The word each of `EightDirection`'s sectors carries in the name of a rendered shadow: the way the
## one who casts it faces.
const WAYS: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north",
		"north-east"]

var _atlas: AtlasLibrary
var _ovals: Array[Rect2] = []
## The ovals `cast_more()` has collected since `begin_cast()`, which `end_cast()` makes the shadow.
var _pending: Array[Rect2] = []
## The rendered shadow this is, by its region name, and where its top left corner lies; no name for a
## shadow of ovals.
var _picture: StringName = &""
var _picture_at := Vector2.ZERO
## Whether a picture was cast since `begin_cast()`, so `end_cast()` leaves it as the shadow.
var _pictured := false

## **The shadow of `owner`, a child of it**, drawn from `atlas`'s shadow page, or null when the
## library draws shadows as polygons (`--polygon-shadows`, `AtlasLibrary.draws_shadows_as_polygons()`)
## and the owner fills its own. The one place an object that is not her, the pram or a crowd agent
## builds its shadow, so the switch reaches all of them the same way.
static func under(owner: Node2D, atlas: AtlasLibrary) -> GroundShadow:
	if atlas == null or atlas.draws_shadows_as_polygons():
		return null
	var shadow := GroundShadow.new(atlas)
	owner.add_child(shadow)
	return shadow

## A shadow drawn from `atlas`'s shadow page, of nothing until it is cast. Named for
## what it is, so it can be told apart from the object's other children in the tree.
func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas
	name = "Shadow"

func _enter_tree() -> void:
	_atlas.acquire(GroundShape.SHADOW_GROUP)
	DrawLayer.draw_on(self, DrawLayer.Layer.SHADOWS)

func _exit_tree() -> void:
	_atlas.release(GroundShape.SHADOW_GROUP)

## The shadow made of `ovals`, in the object's own frame. Redraws only on a change.
func cast(ovals: Array[Rect2]) -> void:
	begin_cast()
	cast_more(ovals)
	end_cast()

## Starts a shadow made of several casts: what `cast_more()` adds until `end_cast()` is the whole
## of it. An object that puts down a shadow in several places in one drawing (an event's body and
## the second body beside it) casts them in its drawing's order and ends the cast when it is done. One
## drawn from a model casts its picture between the two instead (`cast_picture()`).
func begin_cast() -> void:
	_pending = []
	_pictured = false

## Adds `ovals`, in the object's own frame, to the cast begun by `begin_cast()`.
func cast_more(ovals: Array[Rect2]) -> void:
	_pending.append_array(ovals)

## Makes everything cast since `begin_cast()` the shadow, a picture if one was cast. Redraws only on
## a change.
func end_cast() -> void:
	if _pictured:
		return
	if _pending == _ovals and _picture.is_empty():
		return
	_ovals = _pending
	_pending = []
	_picture = &""
	queue_redraw()

## The shadow as one picture of the shadow page, rendered from the object's own model: `picture` at
## the size it is baked, its top left corner at `at` in the object's own frame. It has no way to be
## mirrored, so the caller names the picture of the way the object faces. Redraws only on a change.
func cast_picture(picture: StringName, at: Vector2) -> void:
	_pictured = true
	if picture == _picture and at == _picture_at:
		return
	_ovals = []
	_picture = picture
	_picture_at = at
	queue_redraw()

## The ground the shadow covers with the object at `at`, as polygons, what the debug view traces: its
## ovals, or the box of its picture.
func outlines(at: Vector2) -> Array[PackedVector2Array]:
	var traced: Array[PackedVector2Array] = []
	if not _picture.is_empty():
		var box := Rect2(at + _picture_at, AtlasTable.baked().native_size(_picture))
		traced.append(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
				Vector2(box.position.x, box.end.y)]))
	for oval in _ovals:
		traced.append(GroundShape.oval_outline(Rect2(at + oval.position, oval.size)))
	return traced

func _draw() -> void:
	if not _picture.is_empty():
		draw_texture(_atlas.region(_picture), _picture_at, Palette.SHADOW)
		return
	if _ovals.is_empty():
		return
	var picture := _atlas.region(GroundShape.SHADOW_OVAL_PICTURE)
	for oval in _ovals:
		draw_texture_rect(picture, oval, false, Palette.SHADOW)
