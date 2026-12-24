class_name ParkThing
extends ScenerySprite
## **One thing that stands in a park, as it is drawn**: a bench nobody sits on, or a tree. Its picture stands on its ground
## point, its long shadow lies under it, and what is solid of it is the foot it is drawn with. Where it stands is
## `ParkFurniture`'s, asked by the city that dresses the park (`City._furnish_the_park()`).
##
## **A bench somebody sits on is drawn with them** (`ParkFigure`), since the arm rest nearer the viewer lies over who sits
## there; until they are taken down the bench itself draws nothing and stays solid (`seat_somebody()`).

## The page a park's things are drawn from, held by the city while it stands.
const PARK_ATLAS := &"park"

var _atlas: AtlasLibrary
var _drawer: SceneryDrawer
var _picture: StringName
var _picture_at: Vector2
var _shadow_picture: StringName
var _shadow_at: Vector2
## The ground that stops her, from the thing's own place; empty for what she walks through.
var _foot := Rect2()
var _shadow: GroundShadow = null
var _is_taken := false

## The bench facing `way`, solid as wide as it stands.
static func bench(atlas: AtlasLibrary, drawer: SceneryDrawer, way: StringName) -> ParkThing:
	var thing := ParkThing.new()
	thing._dress(atlas, drawer, ParkKit.bench(way), -ParkKit.BENCH_GROUND, ParkKit.shadow(way, &""), -ParkKit.SHADOW_GROUND)
	thing._foot = ParkSeat.foot(way)
	return thing

## The tree `kind` of `ParkThings.TREES`, which stops nobody.
static func tree(atlas: AtlasLibrary, drawer: SceneryDrawer, kind: StringName) -> ParkThing:
	var picture := ParkThings.picture(kind)
	var shadow := ParkThings.shadow(kind)
	var thing := ParkThing.new()
	thing._dress(atlas, drawer, picture, -ParkThings.ground(picture), shadow, -ParkThings.shadow_ground(shadow))
	return thing

func _dress(atlas: AtlasLibrary, drawer: SceneryDrawer, picture: StringName, picture_at: Vector2, shadow: StringName,
		shadow_at: Vector2) -> void:
	_atlas = atlas
	_drawer = drawer
	_picture = picture
	_picture_at = picture_at
	_shadow_picture = shadow
	_shadow_at = shadow_at

## Whether somebody sits here, whose own figure draws the bench under them.
func seat_somebody(is_taken: bool) -> void:
	_is_taken = is_taken
	_cast()
	queue_redraw()

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	_cast()
	if not _foot.has_area():
		return
	var shape := RectangleShape2D.new()
	shape.size = _foot.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = _foot.get_center()
	var body := StaticBody2D.new()
	body.name = "Foot"
	body.add_child(collision)
	add_child(body)

func _cast() -> void:
	if _shadow == null:
		return
	if _is_taken:
		var none: Array[Rect2] = []
		_shadow.cast(none)
	else:
		_shadow.cast_picture(_shadow_picture, _shadow_at)

func _draw() -> void:
	if _is_taken or not residence().is_resident():
		return
	var picture := _atlas.region(_picture)
	_drawer.draw(self, picture, Rect2(_picture_at, picture.get_size()), Rect2(), Color.WHITE)

## Everything its picture and its shadow cover.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	var table := AtlasTable.baked()
	return Rect2(global_position + _picture_at, table.native_size(_picture)).merge(
			Rect2(global_position + _shadow_at, table.native_size(_shadow_picture)))
