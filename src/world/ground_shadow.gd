class_name GroundShadow
extends Node2D
## **One object's contact shadow, drawn from its picture on the shadow page** and on the shadow
## draw layer (`DrawLayer.Layer.SHADOWS`): a child of the object it is the shadow of, so it goes
## where the object goes, is culled with its own small rectangle and hides when the object does,
## while it is drawn with every other shadow rather than between the sprites around it.
##
## The shadow is a set of level ovals (`GroundShape.shadow_ovals()`, `paired_shadow_ovals()`): the
## shape stays the source, and each oval is the one baked circle (`GroundShape.shadow_oval_image()`)
## drawn into the oval's rectangle, tinted `Palette.SHADOW`. So the picture, the polygon the debug
## view traces (`GroundShape.oval_outline()`) and the ground the object stands on are one datum.
## **The object still draws its own shadow**, through this node: one canvas item spanning a whole
## field and drawing every shadow in it would intersect the screen always and draw every shadow
## there is, the culling lost.
##
## It takes its own reference on the shadow page while it is in the tree, the proof every drawing
## node keeps that the page it draws from is there (`AtlasLibrary.acquire()`), and redraws only when
## the ovals it is handed change: a walker's shadow is drawn once.

var _atlas: AtlasLibrary
var _ovals: Array[Rect2] = []

## A shadow drawn from `atlas`'s shadow page, of nothing until `cast()` hands it ovals. Named for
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
	if ovals == _ovals:
		return
	_ovals = ovals
	queue_redraw()

func _draw() -> void:
	if _ovals.is_empty():
		return
	var picture := _atlas.region(GroundShape.SHADOW_OVAL_PICTURE)
	for oval in _ovals:
		draw_texture_rect(picture, oval, false, Palette.SHADOW)
