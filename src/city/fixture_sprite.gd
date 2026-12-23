class_name FixtureSprite
extends ScenerySprite
## **One of the city's street fixtures, drawn**: the picture of its kind turned the way it faces, laid by its
## foot, and the long shadow of its own shape. Which picture and where its foot lies on it are its kind's
## row (`FixtureKinds`), and where it stands and which way it faces are the `Fixture`'s, so this decides
## neither.
##
## **A drawing and nothing more.** It has no body, so she and the walkers pass through it as through a
## street tree or a traffic light, and no process: it is drawn when it comes near the view
## (`ScenerySprite.residence()`) and again only when it is lit or put out (`shine()`).
##
## **A kind that lights up has two more pictures while it is lit**, each a `LampShine` child the day's light
## does not dim: its glass, over its own picture, and the light on the ground under its head, on the layer
## of its own that lies under every mark, halo, shadow and standing thing (`DrawLayer.Layer.GROUND_LIGHT`).
## A kind that does not (`FixtureKinds.Row.has_a_light()`) has neither, and being told to shine changes
## nothing of it.
##
## Anchored at its foot in the y-sorted layer, so whoever stands north of the foot is drawn behind the shaft
## and whoever stands south of it in front.

## The atlas group its pictures are baked in.
const GROUP := &"street_kit"

## The oval it fills under `--polygon-shadows`, where no shadow picture is drawn: a point of this radius.
const SHADOW_RADIUS := 5.0

var _atlas: AtlasLibrary
var _drawer: SceneryDrawer
var _fixture: Fixture
## Its kind's row.
var _row: FixtureKinds.Row
## What its picture and its long shadow cover, its foot at the origin. Worked out once, since a fixture never
## moves or turns, and the scenery residency asks every fixture of the city for it at each of its updates.
var _covered := Rect2()
## Its shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the library draws
## shadows as polygons (`--polygon-shadows`) and it fills its own.
var _shadow: GroundShadow = null
## Whether it is drawn lit (`shine()`).
var _lit := false
## Its lit glass and the light it lays on the ground, or null for a kind that does not light up.
var _glass: LampShine = null
var _ground_light: LampShine = null

## Stands `fixture` as its kind's `row` says (`FixtureKinds.of()`), drawing its picture from `atlas` through
## `drawer`: the one the city hands all its scenery.
func _init(fixture: Fixture, row: FixtureKinds.Row, atlas: AtlasLibrary, drawer: SceneryDrawer) -> void:
	_fixture = fixture
	_row = row
	_atlas = atlas
	_drawer = drawer
	position = fixture.place()
	_covered = _picture_rect().merge(Rect2(-_row.foot_on_shadow(),
			AtlasTable.baked().native_size(_row.shadow(fixture.faces()))))
	if _row.has_a_light():
		_make_its_light()

## Its lit glass over its picture and the light under its head, each dark until it is lit (`shine()`).
func _make_its_light() -> void:
	_glass = LampShine.new(_atlas, _drawer, _row.glass(_fixture.faces()), _picture_rect(), false)
	_glass.name = "Glass"
	var size := AtlasTable.baked().native_size(_row.ground_light())
	var pool := Rect2(_row.light_on_ground(_fixture.faces()) - size * 0.5, size)
	_ground_light = LampShine.new(_atlas, _drawer, _row.ground_light(), pool, true)
	_ground_light.name = "GroundLight"
	DrawLayer.draw_on(_ground_light, DrawLayer.Layer.GROUND_LIGHT)
	_covered = _covered.merge(pool)
	add_child(_glass)
	add_child(_ground_light)

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(_row.shadow(_fixture.faces()), -_row.foot_on_shadow())
	for shining in _light():
		shining.draw_near(residence().is_resident())

## **Lights it or puts it out**: `strength` is how strong the light on the ground is, 0 for a lamp that is
## out and up to 1 (`StreetLamps.glowing`). Lit or out changes its picture, a redraw on that change alone and only
## near the view, since a lamp far from it is drawn as it comes near (`residence()`); the
## strength changes no drawing. The foot, the bounds and the shadow are one for both. Nothing for a kind that
## does not light up.
func shine(strength: float) -> void:
	if not _row.has_a_light():
		return
	_ground_light.modulate.a = strength
	var lit := strength > 0.0
	if _lit == lit:
		return
	_lit = lit
	_glass.visible = lit
	_ground_light.visible = lit
	if residence().is_resident():
		queue_redraw()

func _enter_tree() -> void:
	_atlas.acquire(GROUP)

func _exit_tree() -> void:
	_atlas.release(GROUP)

## The two pictures it is lit with, or none for a kind that does not light up.
func _light() -> Array[LampShine]:
	var light: Array[LampShine] = []
	if _glass != null:
		light = [_glass, _ground_light]
	return light

## The picture's rectangle in its own frame, its foot at the origin.
func _picture_rect() -> Rect2:
	var picture := _row.picture(_fixture.faces())
	return Rect2(-_row.foot_on_picture(_fixture.faces()), AtlasTable.baked().native_size(picture))

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	for shining in _light():
		shining.draw_near(resident)

## Overrides ScenerySprite._scenery_bounds.
##
## Its picture, its long shadow and its light on the ground.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position + _covered.position, _covered.size)

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		for oval in GroundShape.point(SHADOW_RADIUS).shadow_ovals(Vector2.ZERO):
			draw_colored_polygon(GroundShape.oval_outline(oval), Palette.SHADOW)
	_drawer.draw(self, _atlas.region(_row.picture(_fixture.faces(), _lit)), _picture_rect(), Rect2())
