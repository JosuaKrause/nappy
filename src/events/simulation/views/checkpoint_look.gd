class_name CheckpointLook
extends EventLook
## The checkpoint kit at a region door: the hut with its guard, the boom gate and the alley post.
## `docs/GRAPHICS.md` binds each row to the file it draws; `RegionPlanner` says where the bodies
## stand and `CheckpointController` holds her at them.

## The disc under the hut's guard where his long shadow cannot be drawn (`--polygon-shadows`).
const GUARD_SHADOW_RADIUS := 8.0

## The guard who stands at a hut or a post, drawn from his model.
var _guard := ModelledFigure.guard()

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	match _look.picture():
		EventDef.Look.CHECKPOINT_HUT:
			_draw_checkpoint_hut(canvas)
		EventDef.Look.CHECKPOINT_GATE:
			_draw_checkpoint_gate(canvas)
		EventDef.Look.CHECKPOINT_POST:
			_draw_its_guard(canvas, Vector2.ZERO)

## The guard of a hut or a post with his feet at `at`, over his long shadow: standing, and with his hand
## raised while he warns her of a crossing of his door (`EventInstance.is_its_guard_warning()`). He never
## turns, since neither row ever moves: he faces the viewer. `radius` is his disc's where the long shadow
## cannot be drawn, 0 for the body's own shape.
func _draw_its_guard(canvas: CanvasItem, at: Vector2, radius := 0.0) -> void:
	var pose := ModelledFigure.Pose.ALERT if event.is_its_guard_warning() else ModelledFigure.Pose.STANDING
	var toward_the_viewer := EightDirection.nearest(Vector2.DOWN)
	_cast_modelled(canvas, _guard, pose, toward_the_viewer, 0.0, at, radius)
	_draw_modelled(canvas, _guard, pose, toward_the_viewer, 0.0, at)

## **A raised arm casts the 32px oval it has always cast, not the band its lowered body casts.** The
## lowered arm's shadow is its body's own capsule laid along the arm, across the carriageway; raised, the
## arm stands up beside its post and a band across the road under the empty carriageway would be a
## shadow of nothing. The oval is half the road its picture is drawn over
## (`EventPictures.BOOM_DRAWN_OVER_ROAD`) in radius on every road, and lies on the road beside the post the
## arm stands up at (`_ground_of_the_raised_arm()`); the debug shadow layer (`shadow_outlines()`) agrees
## with what is drawn.
func _is_a_raised_boom() -> bool:
	return _look.picture() == EventDef.Look.CHECKPOINT_GATE and event.is_raised()

## The ground a raised arm's shadow covers, round its own middle.
func _raised_arm_shape() -> GroundShape:
	return GroundShape.point(EventPictures.BOOM_DRAWN_OVER_ROAD * 0.5)

## Where the middle of a raised arm's shadow lies from the gate's own point, which is the road's middle: at the
## curb by the post the arm turns on, the pictures' near one.
func _ground_of_the_raised_arm() -> Vector2:
	var out := _body.obstructs_within() - EventPictures.BOOM_DRAWN_OVER_ROAD * 0.5
	return Vector2(out, 0.0) if EventPictures.gate_runs_north_south(event.facing_now()) else Vector2(0.0, out)

## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if not _is_a_raised_boom() or not _look.casts_a_shadow():
		return super(origin)
	var outlines: Array[PackedVector2Array] = [_raised_arm_shape().shadow_outline(
			origin + _ground_of_the_raised_arm())]
	return outlines

## Overrides EventLook.shadow_ovals.
func shadow_ovals(origin := Vector2.ZERO) -> Array[Rect2]:
	if not _is_a_raised_boom() or not _look.casts_a_shadow():
		return super(origin)
	return _raised_arm_shape().shadow_ovals(origin + _ground_of_the_raised_arm())

## Overrides EventLook.shadow_polygons.
func shadow_polygons(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if not _is_a_raised_boom():
		return super(origin)
	var none: Array[PackedVector2Array] = []
	return none

## The hut's own doorway direction (`EventFootprints.hut_doorway()`), facing the carriageway.
func _hut_doorway() -> Vector2i:
	return EventFootprints.hut_doorway(event.world_map(), event.global_position)

func _hut_texture(doorway: Vector2i) -> String:
	if doorway == Vector2i.UP:
		return EventPictures.HUT_NORTH
	if doorway == Vector2i.LEFT:
		return EventPictures.HUT_WEST
	if doorway == Vector2i.RIGHT:
		return EventPictures.HUT_EAST
	return EventPictures.HUT_SOUTH

## The hut, doorway facing the carriageway, with a guard posted beside it on the pavement rather
## than in the doorway itself, where `EventInstance.its_guards_feet()` says he stands
## (`EventFootprints.hut_guard_beside()`), so the two never overlap whichever of the four the
## doorway turns out to be.
##
## **The guard is the only part of it that goes inside for a hold.** The hut is a building: it
## stays exactly where it is, casting the same shadow, so the two seconds read as her having gone
## in rather than as the checkpoint having vanished.
func _draw_checkpoint_hut(canvas: CanvasItem) -> void:
	var doorway := _hut_doorway()
	_draw_body_shadow(canvas)
	_draw_at_anchor(canvas, _hut_texture(doorway), EventPictures.HUT_ANCHOR)
	if event.is_its_guard_inside():
		return
	_draw_its_guard(canvas, event.its_guards_feet() - event.global_position, GUARD_SHADOW_RADIUS)

## The boom, raised or lowered (`is_raised()`, which reads as lowered before `Crowd` has ever touched
## it, the safe default), over whichever axis of road `facing_now()` says this door's street
## runs — `EventInstance.facing_now()` is the street's own along-axis here, not a direction this
## stationary body ever turns to face, see `facing_now()`'s own doc.
##
## **Fitted to its road**: the picture is drawn over a road of `EventPictures.BOOM_DRAWN_OVER_ROAD`,
## and on a road of another width it is as much longer or shorter along its arm, its own size the
## other way, so its posts land just outside the curbs and the arm crosses every lane of any road.
## The road is the one its body spans (`BodySpec.Span.ROAD`: half the road either way).
func _draw_checkpoint_gate(canvas: CanvasItem) -> void:
	var raised := event.is_raised()
	var runs_north_south := EventPictures.gate_runs_north_south(event.facing_now())
	var picture: String
	var anchor: Vector2
	if runs_north_south:
		picture = EventPictures.BOOM_GATE_NS_RAISED if raised \
				else EventPictures.BOOM_GATE_NS_LOWERED
		anchor = EventPictures.BOOM_NS_ANCHOR
	else:
		picture = EventPictures.BOOM_GATE_EW_RAISED if raised \
				else EventPictures.BOOM_GATE_EW_LOWERED
		anchor = EventPictures.BOOM_EW_ANCHOR
	_draw_body_shadow(canvas)
	var stretch := 2.0 * _body.obstructs_within() / EventPictures.BOOM_DRAWN_OVER_ROAD
	var scale := Vector2(stretch, 1.0) if runs_north_south else Vector2(1.0, stretch)
	_drawer.paint(canvas, picture, Rect2(-anchor * scale, EventPictures.native_size(picture) * scale))
