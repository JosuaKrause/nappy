class_name GroundShadow
extends Node2D
## **One object's shadow, drawn from its picture on the shadow page** and on the shadow
## draw layer (`DrawLayer.Layer.SHADOWS`): a child of the object it is the shadow of, so it goes
## where the object goes, is culled with its own small rectangle and hides when the object does,
## while it is drawn with every other shadow rather than between the sprites around it.
##
## **A shadow is made of level ovals and of rendered pictures.** Somebody drawn from a model
## (`WalkerFigure`, `ModelledFigure`, `CarLook`, an event's `ModelledVehicle`) casts the long shadow
## rendered from that model (`cast_picture()`), which falls to the west and to the south whichever way
## they face, as a building's does; it is a picture of its own for each of the eight ways (`WAYS`) and is
## never mirrored, since a mirrored one would fall toward the light. Everything else casts ovals
## (`cast()`). An object that draws one of each side by side casts both (`cast_picture_more()` and
## `cast_more()`).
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
## The rendered shadows in it, by their region names, and where the top left corner of each lies.
var _pictures: Array[StringName] = []
var _pictures_at: Array[Vector2] = []
## Whether a cast is begun and not ended yet.
var _casting := false
## What has been cast since `begin_cast()`, which `end_cast()` makes the shadow.
var _pending: Array[Rect2] = []
var _pending_pictures: Array[StringName] = []
var _pending_pictures_at: Array[Vector2] = []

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

## The shadow made of `ovals`, in the object's own frame: the whole of it, or between `begin_cast()` and
## `end_cast()` one more part of what they collect. Redraws only on a change.
func cast(ovals: Array[Rect2]) -> void:
	if _casting:
		cast_more(ovals)
		return
	begin_cast()
	cast_more(ovals)
	end_cast()

## Starts a shadow made of several casts: what `cast_more()` and `cast_picture_more()` add until
## `end_cast()` is the whole of it. An object that puts down a shadow in several places in one drawing (an
## event's body and the second body beside it) casts them in its drawing's order and ends the cast when it
## is done.
func begin_cast() -> void:
	_casting = true
	_pending = []
	_pending_pictures = []
	_pending_pictures_at = []

## Adds `ovals`, in the object's own frame, to the cast begun by `begin_cast()`.
func cast_more(ovals: Array[Rect2]) -> void:
	_pending.append_array(ovals)

## Adds `picture`, a rendered shadow with its top left corner at `at` in the object's own frame, to the
## cast begun by `begin_cast()`.
func cast_picture_more(picture: StringName, at: Vector2) -> void:
	_pending_pictures.append(picture)
	_pending_pictures_at.append(at)

## Makes everything cast since `begin_cast()` the shadow. Redraws only on a change.
func end_cast() -> void:
	_casting = false
	if _pending == _ovals and _pending_pictures == _pictures \
			and _pending_pictures_at == _pictures_at:
		return
	_ovals = _pending
	_pictures = _pending_pictures
	_pictures_at = _pending_pictures_at
	_pending = []
	_pending_pictures = []
	_pending_pictures_at = []
	queue_redraw()

## The shadow as one picture of the shadow page, rendered from the object's own model: `picture` at
## the size it is baked, its top left corner at `at` in the object's own frame. It has no way to be
## mirrored, so the caller names the picture of the way the object faces. **Between `begin_cast()` and
## `end_cast()` it is one more part of what they collect** (`cast_picture_more()`), so it is never lost to
## the end of the cast. Redraws only on a change.
func cast_picture(picture: StringName, at: Vector2) -> void:
	if _casting:
		cast_picture_more(picture, at)
		return
	if _ovals.is_empty() and _pictures.size() == 1 and _pictures[0] == picture \
			and _pictures_at[0] == at:
		return
	_ovals = []
	_pictures = [picture]
	_pictures_at = [at]
	queue_redraw()

## The ground the shadow covers with the object at `at`, as polygons, what the debug view traces: its
## ovals, and the box of each of its pictures.
func outlines(at: Vector2) -> Array[PackedVector2Array]:
	var traced: Array[PackedVector2Array] = []
	for i in _pictures.size():
		var box := Rect2(at + _pictures_at[i], AtlasTable.baked().native_size(_pictures[i]))
		traced.append(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
				Vector2(box.position.x, box.end.y)]))
	for oval in _ovals:
		traced.append(GroundShape.oval_outline(Rect2(at + oval.position, oval.size)))
	return traced

func _draw() -> void:
	for i in _pictures.size():
		draw_texture(_atlas.region(_pictures[i]), _pictures_at[i], Palette.SHADOW)
	if _ovals.is_empty():
		return
	var picture := _atlas.region(GroundShape.SHADOW_OVAL_PICTURE)
	for oval in _ovals:
		draw_texture_rect(picture, oval, false, Palette.SHADOW)
