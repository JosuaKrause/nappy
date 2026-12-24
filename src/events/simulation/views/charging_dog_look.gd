class_name ChargingDogLook
extends DogLook
## The dog that comes at her, drawn from its model: larger than the dogs of the street, black, with ears that stand
## and no collar.
##
## **What it is about to do is its stance.** It sits while it waits for her. Once it notices her it stands up and
## warns: head low, teeth, the hair on its shoulders up, barking. Then it comes, flat out. When it lets go of her it
## turns away and leaves at an easy trot, and where something shut keeps it from her it stands and stares at her.

## How often it barks while it warns, twice each time, and how long its mouth is open, in seconds.
const BARKS_EVERY := 0.9
const A_BARK := 0.1
const SECOND_BARK := 0.35
## How long it has to cover no ground before it is drawn standing, in seconds, so that a run in which it holds back
## for a tick is a run.
const STANDS_AFTER := 0.15

## How far its long shadow is drawn in under it as it is put down, and over how much ground it comes out, in px
## (`shadow_is_drawn_in()`).
const DRAWN_IN := 8.0
const COMES_OUT_OVER := 24.0

var _dog := ModelledFigure.charging_dog()

## When on the event's clock it was last seen sitting, and when it last covered ground.
var _sat_at := -INF
var _ran_at := -INF

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	var pose := _pose()
	var into := _into(pose)
	_cast_modelled(canvas, _dog, ModelledFigure.Pose.ALERT if pose == ModelledFigure.Pose.ALERT_BARKING else pose,
			_view_sector, into, shadow_is_drawn_in())
	_draw_modelled(canvas, _dog, pose, _view_sector, into)

## **How far from its place its long shadow is laid**, toward the light, up and to the right of it: `DRAWN_IN` for a dog
## put down just out of her sight, less and less as it runs, and nothing for one that waits where the day put it. So
## no tip of a shadow stands in her view in the frame it is made (`EventPictures.CHARGING_DOG_ARRIVES_AS`).
func shadow_is_drawn_in() -> Vector2:
	if event.row().waits_for_her():
		return Vector2.ZERO
	return Vector2(1.0, -1.0) * DRAWN_IN * maxf(1.0 - event.path_travelled() / COMES_OUT_OVER, 0.0)

## Its picture and its shadow wherever it is drawn: its row's footprint is what it arrives as.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var shadow := _dog.shadow_box()
	shadow.position += shadow_is_drawn_in()
	return _dog.box().merge(shadow)

## What it does now. Asked in every frame it is in view, which is what keeps when it sat and when it ran.
func _pose() -> ModelledFigure.Pose:
	var now := event.clock()
	if event.gait_is_moving():
		_ran_at = now
	if event.is_waiting():
		_sat_at = now
		return ModelledFigure.Pose.SITTING
	if event.is_standing_for_its_notice() and now - _sat_at < ModelledFigure.DOG_STANDS_UP:
		return ModelledFigure.Pose.RISING
	if event.is_standing_for_its_notice() or event.is_facing_her_shut_off() or now - _ran_at > STANDS_AFTER:
		return ModelledFigure.Pose.ALERT_BARKING if _barks() else ModelledFigure.Pose.ALERT
	return ModelledFigure.Pose.JOGGING if event.is_on_its_way_out() else ModelledFigure.Pose.RUNNING

## How far into `pose` it is: the ground covered for a run, and the seconds for what it does on the spot.
func _into(pose: ModelledFigure.Pose) -> float:
	match pose:
		ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.JOGGING:
			return event.path_travelled()
		ModelledFigure.Pose.RISING:
			# Short of the whole of it, whose picture is the first one again.
			return minf(event.clock() - _sat_at, ModelledFigure.DOG_STANDS_UP * 0.9)
	return event.clock()

## Its field has no beat, so it barks by the clock while it warns.
##
## Overrides DogLook._barks.
func _barks() -> bool:
	var since := event.clock() - (_sat_at + ModelledFigure.DOG_STANDS_UP if _sat_at > -INF else 0.0)
	var into := fposmod(since, BARKS_EVERY)
	return into < A_BARK or (into >= SECOND_BARK and into < SECOND_BARK + A_BARK)

## Its picture, drawn again when that is another one and not in every frame.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	var pose := _pose()
	return _dog.picture(pose, EightDirection.update(_view_sector, _drawn_heading()), _into(pose)).hash() & 0x7fffffff

## Overrides DogLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return false
