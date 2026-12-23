class_name LampShine
extends Node2D
## **One picture of a lit lamp that the day's light does not dim**: the glass under its head, or the light it
## lays on the ground. A child of the lamp's sprite (`FixtureSprite`), which shows it while the lamp is lit,
## so it goes and is culled with the lamp; unshaded, so the city's one light of the day (a `CanvasModulate`)
## leaves its color as the picture has it. Drawn once while the lamp stands near the view and not again: how
## strong it is, is its `modulate`, which costs no redraw.

var _atlas: AtlasLibrary
var _drawer: SceneryDrawer
var _picture: StringName
var _rect: Rect2
## Whether the lamp is near the view (`draw_near()`): far from it, it lays nothing.
var _near := false

## Draws the region `picture` of `atlas` over `rect`, in the lamp's own frame, through `drawer`. With `added`
## its color is added to what lies under it, as light is; without, it is laid over it as any picture.
func _init(atlas: AtlasLibrary, drawer: SceneryDrawer, picture: StringName, rect: Rect2,
		added: bool) -> void:
	_atlas = atlas
	_drawer = drawer
	_picture = picture
	_rect = rect
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if added:
		unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = unshaded
	visible = false

## Draws it while the lamp is near the view, and lets its drawing go while it is not.
func draw_near(near: bool) -> void:
	_near = near
	if not near:
		RenderingServer.canvas_item_clear(get_canvas_item())
	queue_redraw()

func _draw() -> void:
	if _near:
		_drawer.draw(self, _atlas.region(_picture), _rect, Rect2())
