class_name FixtureSprite
extends ScenerySprite
## **One of the city's street fixtures, drawn**: the picture of its kind turned the way it faces, laid by its
## foot, and the long shadow of its own shape. Which picture and where its foot lies on it are its kind's
## row (`FixtureKinds`), and where it stands and which way it faces are the `Fixture`'s, so this decides
## neither.
##
## **A drawing and nothing more.** It has no body, so she and the walkers pass through it as through a
## street tree or a traffic light, and no process: it is drawn when it comes near the view
## (`ScenerySprite.residence()`) and again only when it is lit or put out (`light()`).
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
## Whether it is drawn lit (`light()`).
var _lit := false

## Stands `fixture`, a kind that has a row (`FixtureKinds.of()`), drawing its picture from `atlas` through
## `drawer`: the one the city hands all its scenery.
func _init(fixture: Fixture, atlas: AtlasLibrary, drawer: SceneryDrawer) -> void:
	_fixture = fixture
	_row = FixtureKinds.of(fixture.kind())
	_atlas = atlas
	_drawer = drawer
	position = fixture.place()
	_covered = _picture_rect().merge(Rect2(-_row.foot_on_shadow(),
			AtlasTable.baked().native_size(_row.shadow(fixture.faces()))))

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(_row.shadow(_fixture.faces()), -_row.foot_on_shadow())

## Lights it or puts it out: its lit picture or its dark one, a redraw on a change and nothing otherwise.
## The foot, the bounds and the shadow are one for both.
func light(on: bool) -> void:
	if _lit == on:
		return
	_lit = on
	queue_redraw()

func _enter_tree() -> void:
	_atlas.acquire(GROUP)

func _exit_tree() -> void:
	_atlas.release(GROUP)

## The picture's rectangle in its own frame, its foot at the origin.
func _picture_rect() -> Rect2:
	var picture := _row.picture(_fixture.faces())
	return Rect2(-_row.foot_on_picture(_fixture.faces()), AtlasTable.baked().native_size(picture))

## Overrides ScenerySprite._scenery_bounds.
##
## Its picture and its long shadow.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position + _covered.position, _covered.size)

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		for oval in GroundShape.point(SHADOW_RADIUS).shadow_ovals(Vector2.ZERO):
			draw_colored_polygon(GroundShape.oval_outline(oval), Palette.SHADOW)
	_drawer.draw(self, _atlas.region(_row.picture(_fixture.faces(), _lit)), _picture_rect(), Rect2())
