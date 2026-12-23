class_name CrossingLight
extends ScenerySprite
## **A light on a post at a crossing of the main road, drawn as the picture that shows what the signals say now**:
## a head for the traffic (`TrafficLight`) or a light for people on foot (`WalkLight`). Which lamp is lit, which
## picture that is and which shadow the post casts are the kind's to say; this stands the picture on its foot, casts
## the long shadow of its shape and redraws on the frames its lamp changes, never while it stands as it was.
##
## Feet-anchored in the y-sorted layer, with no body: she and the walkers pass through it as through a street lamp.

## The atlas group its pictures are baked in.
const GROUP := &"street_kit"

## `_lamp()`'s answer while the power is out: no lamp at all, which is what a dead light looks like
## and the whole of how the blackout reaches a light.
const DARK := -2

## The oval it fills under `--polygon-shadows`, where no shadow picture is drawn: a point of this
## radius, small enough to be one oval.
const SHADOW_RADIUS := 5.0

## The junction it belongs to.
var junction := Vector2i.ZERO
## What it asks which lamp to show, or null for a red one that never changes.
var signals: TrafficSignals
## The baked atlas pages it draws from (`AtlasLibrary`), handed by the city before it is
## added; a light nobody handed one (a suite's) makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null
## What it is drawn through (`TrafficLightDrawer`), handed by the city before it is added, the same one to
## every light it stands; a light nobody handed one makes its own over its `_atlas` when it first enters the tree.
var drawer: TrafficLightDrawer = null
## Its shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and it fills its own.
var _shadow: GroundShadow = null
## The lamp it was drawn with last: it is drawn again on the two or three frames a minute its lamp changes
## rather than on every frame of the day.
var _lit := -1

## Mounts it at `at_junction`, drawing from `library` through `heads` and showing what `lights`
## says, before the city adds it. See `_atlas`, `drawer`, `junction` and `signals`.
func mount(library: AtlasLibrary, heads: TrafficLightDrawer, at_junction: Vector2i,
		lights: TrafficSignals) -> void:
	_atlas = library
	drawer = heads
	junction = at_junction
	signals = lights

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(_shadow_picture(), -_foot_on_shadow())

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if drawer == null:
		drawer = TrafficLightDrawer.new(_atlas)
	_atlas.acquire(GROUP)

func _exit_tree() -> void:
	_atlas.release(GROUP)

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super._apply_residence(resident)
	set_process(resident and _shows_its_lamp())

func _process(_delta: float) -> void:
	if not _shows_its_lamp():
		return
	var lit := _lamp()
	if lit != _lit:
		_lit = lit
		queue_redraw()

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		for oval in GroundShape.point(SHADOW_RADIUS).shadow_ovals(Vector2.ZERO):
			draw_colored_polygon(GroundShape.oval_outline(oval), Palette.SHADOW)
	drawer.draw_head(self, _picture(), _foot())

## Whether its lamps can be seen from the camera, so that it changes with the signals.
func _shows_its_lamp() -> bool:
	return true

## The lamp the signals give it now, as a number of the kind's own, or `DARK` with the power out.
func _lamp() -> int:
	return DARK

## The region it is drawn with now.
func _picture() -> StringName:
	return &""

## Where the middle of its post's base lies on that picture, in px from the top left corner.
func _foot() -> Vector2:
	return Vector2.ZERO

## The region of the long shadow it casts, one for every lamp.
func _shadow_picture() -> StringName:
	return &""

## Where the post's base lies on the shadow's picture, in px from the top left corner.
func _foot_on_shadow() -> Vector2:
	return Vector2.ZERO
