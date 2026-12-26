class_name CheckpointLook
extends EventLook
## The booth of a region door with its guard (`BarrierKit.booth()`): its picture for the sidewalk it stands on, the door
## open while a guard comes out of it and its lamps out where the city has no power. `RegionPlanner` says where it stands and `CheckpointController` holds her at it. The
## boom between two of them is `BoomLook`'s.

## The disc under its guard where his long shadow cannot be drawn (`--polygon-shadows`).
const GUARD_SHADOW_RADIUS := 8.0

## The guard who stands at it, drawn from his model.
var _guard := ModelledFigure.guard()

## What he does while he stands, made once the event is on its street (`_stands()`).
var _motion: StandingMotion

## Which way he faces: he never turns, since his booth never moves.
static func _toward_the_viewer() -> int:
	return EightDirection.nearest(Vector2.DOWN)

## The guard with his feet at `at`, over his long shadow: standing with a small motion (`StandingMotion`), and with his hand
## raised while he warns her of a crossing of his door (`EventInstance.is_its_guard_warning()`), from whatever he was at. He
## faces the viewer.
func _draw_its_guard(canvas: CanvasItem, at: Vector2) -> void:
	var pose := ModelledFigure.Pose.ALERT if event.is_its_guard_warning() else ModelledFigure.Pose.STANDING
	_cast_modelled(canvas, _guard, pose, _toward_the_viewer(), 0.0, at, GUARD_SHADOW_RADIUS)
	_draw_modelled(canvas, _guard, pose, _toward_the_viewer(), 0.0, at, _motion)

func _picture_now() -> BarrierKit.Picture:
	var doorway := EventFootprints.hut_doorway(event.world_map(), event.global_position)
	return BarrierKit.booth(EventFootprints.hut_place(doorway), event.is_its_door_open(), event.has_power())

## The booth and the guard posted at it, where `EventInstance.its_guards_feet()` says he stands
## (`EventFootprints.hut_guard_beside()`).
##
## **The guard is the only part of it that goes inside for a hold.** The booth is a building: it
## stays exactly where it is, casting the same shadow, so the two seconds read as her having gone
## in rather than as the checkpoint having vanished.
##
## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var here := _picture_now()
	if _shadow == null:
		_draw_body_shadow(canvas)
	elif _stands_on(canvas):
		_shadow.cast_picture_more(here.shadow(), -here.middle_of_the_shadow())
	_drawer.paint(canvas, here.picture(), Rect2(-here.middle(), EventPictures.native_size(here.picture())))
	if event.is_its_guard_inside():
		return
	_draw_its_guard(canvas, event.its_guards_feet() - event.global_position)

## Its door open or shut, its lamps lit or out, and what its guard has come to while he stands.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	var here := (2 if event.is_its_door_open() else 0) + (1 if event.has_power() else 0)
	if _motion == null:
		_motion = _motion_of(0)
	var stands := not event.is_its_guard_warning() and not event.is_its_guard_inside()
	_motion.follow(stands, event.clock())
	return here + (4 * _guard.standing_step(_toward_the_viewer(), _motion) if stands else 0)

## What it shows above its ground, from its feet.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var here := _picture_now()
	return Rect2(-here.middle(), EventPictures.native_size(here.picture()))
