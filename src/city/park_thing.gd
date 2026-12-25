class_name ParkThing
extends ScenerySprite
## **One thing that stands in a park, as it is drawn**: a bench nobody sits on, a tree, a fountain, a statue, a bed, a trash
## can, a lamp or a piece of the playground. Its picture stands on its ground
## point, its long shadow lies under it, and what is solid of it is the foot it is drawn with. Where it stands is
## `ParkFurniture`'s, asked by the city that dresses the park (`City._furnish_the_park()`).
##
## **A bench somebody sits on is drawn with them** (`ParkFigure`), since the arm rest nearer the viewer lies over who sits
## there; until they are taken down the bench itself draws nothing and stays solid (`seat_somebody()`). **The swings somebody
## swings on are drawn without that one seat**, which moves with who has it (`ParkSwing`).

## The page a park's things are drawn from, held by the city while it stands.
const PARK_ATLAS := &"park"
## The lamp's name in `ParkThings`, and the light it lays on the ground, a street lamp's own.
const LAMP := &"park_lamp"
## The sandbox, which is drawn in two: the box where its far edge is and its front plank where its near one is, so that whoever
## plays in it is between them.
const SANDBOX := &"sandbox"
## The swings, whose western seat somebody may have.
const SWINGS := &"swing"
const _POOL := &"props/street_lamp_light"
## What stands on a foot as round as it.
const _ROUND: Array[StringName] = [&"fountain", &"statue", &"round_bed"]
## The corners a round foot has.
const _CORNERS := 16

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
## What is drawn, and what shadow lies, while somebody is on it, on the canvases of its own picture and shadow; nothing for a
## bench.
var _taken_picture := &""
var _taken_shadow := &""
## How far from the thing's ground point the place is that it is sorted by among everything that stands.
var _sorts_at := Vector2.ZERO
## Whether the foot is as round as what stands on it, and not a rectangle.
var _is_round := false
## The page its picture is on where that is not the parks' own, taken while it stands.
var _page := &""
## A fountain's water, and a lamp's light, null for everything else.
var _water: FountainWater = null
var _light: LampLight = null

## The bench facing `way`, solid as wide as it stands.
static func bench(atlas: AtlasLibrary, drawer: SceneryDrawer, way: StringName) -> ParkThing:
	var thing := ParkThing.new()
	thing._dress(atlas, drawer, ParkKit.bench(way), -ParkKit.BENCH_GROUND, ParkKit.shadow(way, &""), -ParkKit.SHADOW_GROUND)
	thing._foot = ParkSeat.foot(way)
	return thing

## The thing that stands as `standing` has it: solid as wide as its foot, but for a lamp.
static func of(atlas: AtlasLibrary, drawer: SceneryDrawer, standing: ParkFurniture.Standing) -> ParkThing:
	var thing := ParkThing.new()
	var named := standing.thing()
	if named == ParkFurniture.BIN:
		thing._dress(atlas, drawer, ParkBin.PICTURE, -ParkBin.GROUND, ParkBin.SHADOW, -ParkBin.SHADOW_GROUND)
		thing._page = ParkBin.ATLAS
		thing._foot = ParkBin.FOOT
		return thing
	var picture := ParkThings.picture(named)
	var shadow := ParkThings.shadow(named)
	thing._dress(atlas, drawer, picture, -ParkThings.ground(picture), shadow, -ParkThings.shadow_ground(shadow))
	if named == LAMP:
		thing._page = FixtureSprite.GROUP
		var size := AtlasTable.baked().native_size(_POOL)
		thing._light = LampLight.new(thing, atlas, drawer, ParkThings.picture(&"park_lamp_glass"), ParkThings.drawn(named), _POOL,
				Rect2(-size * 0.5, size))
		return thing
	thing._foot = ParkThings.FEET[named]
	thing._is_round = named in _ROUND
	if named == SWINGS:
		thing._taken_picture = ParkSwing.taken()
		thing._taken_shadow = ParkSwing.taken_shadow()
	if named == SANDBOX:
		thing._sort_at(Vector2(0.0, thing._foot.position.y))
	if named == &"fountain":
		thing._water = FountainWater.new(atlas, drawer, named)
		thing.add_child(thing._water)
	return thing

## The front plank of the sandbox, over whoever plays in it, with no shadow and nothing solid of its own.
static func front_of_the_sandbox(atlas: AtlasLibrary, drawer: SceneryDrawer) -> ParkThing:
	var thing := ParkThing.new()
	var picture := ParkThings.picture(&"sandbox_front")
	thing._dress(atlas, drawer, picture, -ParkThings.ground(picture), &"", Vector2.ZERO)
	thing._sort_at(Vector2(0.0, ParkThings.FEET[SANDBOX].end.y))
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

## Where it is put, from the ground point of what stands there: that point itself, but for what is sorted by another one.
func sorts_at() -> Vector2:
	return _sorts_at

## Sorts it by `from` its ground point, with its pictures and its foot where they were.
func _sort_at(from: Vector2) -> void:
	_sorts_at = from
	_picture_at -= from
	_shadow_at -= from
	_foot.position -= from

## Whether somebody sits here, whose own figure draws the bench, or the seat of the swings, under them.
func seat_somebody(is_taken: bool) -> void:
	_is_taken = is_taken
	_cast()
	queue_redraw()

## Lights a lamp or puts it out, as `StreetLamps.glowing` says; nothing for anything else.
func shine(strength: float) -> void:
	if _light != null and _light.shine(strength):
		queue_redraw()

func _enter_tree() -> void:
	if _page != &"":
		_atlas.acquire(_page)

func _exit_tree() -> void:
	if _page != &"":
		_atlas.release(_page)

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	if _light != null:
		_light.draw_near(resident)
	if _water != null:
		_water.run_near(resident)

func _ready() -> void:
	if _light != null:
		_light.draw_near(residence().is_resident())
	_shadow = GroundShadow.under(self, _atlas)
	_cast()
	if not _foot.has_area():
		return
	var collision := CollisionShape2D.new()
	collision.shape = _shape_of_the_foot()
	collision.position = _foot.get_center()
	var body := StaticBody2D.new()
	body.name = "Foot"
	body.add_child(collision)
	add_child(body)

func _shape_of_the_foot() -> Shape2D:
	if not _is_round:
		var square := RectangleShape2D.new()
		square.size = _foot.size
		return square
	var corners := PackedVector2Array()
	for corner in _CORNERS:
		corners.append(Vector2.from_angle(TAU * corner / _CORNERS) * _foot.size * 0.5)
	var round_one := ConvexPolygonShape2D.new()
	round_one.points = corners
	return round_one

func _cast() -> void:
	if _shadow == null:
		return
	var lies := _taken_shadow if _is_taken else _shadow_picture
	if lies == &"":
		var none: Array[Rect2] = []
		_shadow.cast(none)
	else:
		_shadow.cast_picture(lies, _shadow_at)

func _draw() -> void:
	var stands := _taken_picture if _is_taken else _picture
	if stands == &"" or not residence().is_resident():
		return
	var picture := _atlas.region(ParkThings.picture(&"park_lamp_lit") if _light != null and _light.is_lit() else stands)
	_drawer.draw(self, picture, Rect2(_picture_at, picture.get_size()), Rect2(), Color.WHITE)

## Everything its picture and its shadow cover.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	var table := AtlasTable.baked()
	var covered := Rect2(global_position + _picture_at, table.native_size(_picture))
	if _shadow_picture != &"":
		covered = covered.merge(Rect2(global_position + _shadow_at, table.native_size(_shadow_picture)))
	if _light != null:
		var pool := table.native_size(_POOL)
		covered = covered.merge(Rect2(global_position - pool * 0.5, pool))
	return covered
