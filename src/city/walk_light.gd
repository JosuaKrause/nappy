class_name WalkLight
extends CrossingLight
## **A light for people on foot at a crossing of the main road**: its figure is green while the walk over the main road
## is open and red otherwise, and out with the power. It stands at the end of a walk, turned toward whoever comes over
## the main road to it, so she reads the one across the road.
##
## **When the walk is open is the signals' answer (`TrafficSignals.walk_is_open()`) and never worked out here**, so it
## cannot say anything else than the lights the cars stop at. It turns red with the side street's green, while the
## cars of the main road still stand for the whole amber: red means *do not set out*, and whoever set out on the green
## has the amber to get over. **It speaks to her, and the main road's cars and some of the crowd keep to it**
## (`WaitAtTheCurb`): the others of the crowd go over on red, in a gap between the cars.
##
## **The lit lamp glows**: its lens, which stands out under a short hood so that it is seen from the side, is bright, with
## a soft light of its own color a px or two round it, over the housing and the air beside it (`LampShine`, which the
## day's light does not dim, as a street lamp's glass). Nothing of it falls on the ground or on anybody: the light is a
## picture on the post and lights nothing.
##
## **The two figures are told apart by place as well as by color**, the red one above the green. Neither is a mark of
## danger: it is a few px of light on a post, with no caret and no badge, small and still beside one.
##
## Where it stands and which way it is turned are the map's fixture's (`Fixture.Kind.WALK_LIGHT`), which the city hands
## it, and no reader asks this node.

## The light turned each way in each of its states, `walk_<way>_<state>` of `art/illustrated/street-fixtures/`, 54 px
## high; the long shadow of its shape, one for every state.
const PICTURES := "illustrated/street-fixtures/walk_%s_%s"
const SHADOWS := "illustrated/long-shadows/walk_%s"
## The lit glass of each figure with the light round it, `walk_<way>_<figure>_glow` of the same folder, on the canvas of
## its light and laid over it on the same foot.
const GLOWS := "illustrated/street-fixtures/walk_%s_%s_glow"
## Where the foot of each picture lies on it, in px from its top left corner: the middle of the post's base. A light
## over the main road faces across the screen, so these two ways are all there are.
const FEET: Dictionary[Vector2i, Vector2] = {
	Vector2i.RIGHT: Vector2(7.0, 60.0),
	Vector2i.LEFT: Vector2(11.0, 60.0),
}
## Where the foot lies on a shadow's picture, the same for both.
const SHADOW_FOOT := Vector2(43.0, 4.0)
## The word of each figure in a picture's name, by `_lamp()`'s answer.
const FIGURE_WORDS: Array[String] = ["stop", "walk"]

## Which way it is turned, a key of `FEET`.
var _faces := Vector2i.RIGHT
## What its glows are laid through (`shines_through()`); a light nobody handed one (a suite's) makes its own.
var _shine_drawer: SceneryDrawer = null
## The glow of each figure, by `_lamp()`'s answer, the lit one alone shown.
var _glows: Array[LampShine] = []

## Turns it toward `way`, `Vector2i.LEFT` or `Vector2i.RIGHT`, before the city adds it.
func faces(way: Vector2i) -> void:
	assert(FEET.has(way), "a light for people on foot faces along the walk over the main road")
	_faces = way

## Lays its glows through `scenery`, the drawer the city hands all its scenery, before the city adds it.
func shines_through(scenery: SceneryDrawer) -> void:
	_shine_drawer = scenery

## Overrides CrossingLight._ready.
func _ready() -> void:
	super()
	if _shine_drawer == null:
		_shine_drawer = SceneryDrawer.new()
	for figure in FIGURE_WORDS:
		var picture := StringName(GLOWS % [FixtureKinds.WORDS[_faces], figure])
		var glow := LampShine.new(_atlas, _shine_drawer, picture,
				Rect2(-_foot(), AtlasTable.baked().native_size(picture)), false)
		glow.name = "Glow%s" % figure.capitalize()
		add_child(glow)
		glow.draw_near(residence().is_resident())
		_glows.append(glow)

## Overrides CrossingLight._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	for glow in _glows:
		glow.draw_near(resident)

## Overrides CrossingLight._draw.
##
## The post as every light's, and the glow of the figure that is lit, none with the power out. A glow is drawn once
## while its light is near the view and only shown or hidden from then on.
func _draw() -> void:
	super()
	var lamp := _lamp()
	for figure in _glows.size():
		_glows[figure].visible = figure == lamp

## 0 the red figure, 1 the green one, or `DARK` with the power out.
##
## Overrides CrossingLight._lamp.
func _lamp() -> int:
	if not signals:
		return 0
	if not signals.is_powered():
		return DARK
	return 1 if signals.walk_is_open(junction) else 0

## Overrides CrossingLight._picture.
func _picture() -> StringName:
	var lamp := _lamp()
	return StringName(PICTURES % [FixtureKinds.WORDS[_faces], "dark" if lamp == DARK else FIGURE_WORDS[lamp]])

## Overrides CrossingLight._foot.
func _foot() -> Vector2:
	return FEET[_faces]

## Overrides CrossingLight._shadow_picture.
func _shadow_picture() -> StringName:
	return StringName(SHADOWS % FixtureKinds.WORDS[_faces])

## Overrides CrossingLight._foot_on_shadow.
func _foot_on_shadow() -> Vector2:
	return SHADOW_FOOT

## The ground its picture, its glow and its long shadow cover: 60 px above the foot, 11 to its sides, and the shadow
## 43 px to the west and 40 to the south of it.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position - Vector2(46, 64), Vector2(60, 108))
