class_name LampShine
extends Node2D
## **One picture of a lit lamp that the day's light does not dim**: a street lamp's glass under its head, the light
## it lays on the ground, or the glass of a light for people on foot with the soft light round it. A child of the
## lamp's node (`FixtureSprite`, `WalkLight`), which shows it while that lamp is lit, so it goes and is culled with
## the lamp; unshaded, so the city's one light of the day (a `CanvasModulate`) leaves its color as the picture has
## it. It is drawn while the lamp stands near the view, again as it is shown and not while it stays: how strong a
## street lamp's is, is its `modulate`, which costs no redraw.
##
## **Every lamp shares the two materials**, one for a picture laid over what is under it and one for a picture
## added to it, since neither holds anything of a lamp. The boot draws both once (`warm_materials()`), so the
## renderer does not build their shaders in the frame the first lamp comes on. The one a picture is laid with is
## also what a vehicle's lamps that shine are drawn with (`EventVehicleLook.Shine`, `laid_material()`).

static var _laid: CanvasItemMaterial
static var _added: CanvasItemMaterial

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
	material = _added_material() if added else laid_material()
	visible = false

## Both materials, for the boot's warm pass to draw once (`main.gd`).
static func warm_materials() -> Array[CanvasItemMaterial]:
	return [laid_material(), _added_material()]

## The material that lays a picture over what is under it in the picture's own color, whatever the day's light.
static func laid_material() -> CanvasItemMaterial:
	if _laid == null:
		_laid = _unshaded(CanvasItemMaterial.BLEND_MODE_MIX)
	return _laid

static func _added_material() -> CanvasItemMaterial:
	if _added == null:
		_added = _unshaded(CanvasItemMaterial.BLEND_MODE_ADD)
	return _added

static func _unshaded(blend: CanvasItemMaterial.BlendMode) -> CanvasItemMaterial:
	var made := CanvasItemMaterial.new()
	made.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	made.blend_mode = blend
	return made

## Draws it while the lamp is near the view, and lets its drawing go while it is not.
func draw_near(near: bool) -> void:
	_near = near
	if not near:
		RenderingServer.canvas_item_clear(get_canvas_item())
	queue_redraw()

func _draw() -> void:
	if _near:
		_drawer.draw(self, _atlas.region(_picture), _rect, Rect2())
