class_name ChargingDogLook
extends DogLook
## The dog that comes at her, drawn from its model: larger than the dogs of the street, black, with ears that stand
## and no collar.
##
## **What it is about to do is its stance.** It sits while it waits for her. Once it notices her it stands up and
## warns: head low, teeth, the hair on its shoulders up, barking; where it sat turned another way it comes round to her
## as it stands up. Then it comes, flat out. When it lets go of her it
## turns away and leaves at an easy trot, and where something shut keeps it from her it stands and stares at her.

## How often it barks while it warns, twice each time, and how long its mouth is open, in seconds.
const BARKS_EVERY := 0.9
const A_BARK := 0.1
const SECOND_BARK := 0.35
## **How long it may make no ground and still be drawn running**, in seconds: the one tick in which it holds back at her or
## turns away from her. From the next one it stands, since most of a bound is in the air and a dog that hangs there is flying.
const HOLDS_BACK_FOR := 0.05

## How far its long shadow is drawn in under it as it is put down, and over how much ground it comes out, in px
## (`_shadow_is_drawn_in()`).
const DRAWN_IN := 10.0
const COMES_OUT_OVER := 24.0
## How far behind its place it is drawn itself as it is put down, in px, over the same ground (`_held_back()`).
const HELD_BACK := 3.0

var _dog := ModelledFigure.charging_dog()
var _legs := ModelledFigure.Legs.new()

## When on the event's clock it was last seen sitting, which way it sat, and when it last made ground (`_makes_ground()`).
var _sat_at := -INF
var _sat_facing := 0
var _ran_at := -INF
## The event's clock and the ground it had covered on the last tick it was asked, and how fast it was up to there, in px/s.
var _asked_at := -INF
var _covered_then := 0.0
var _pace := INF

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var pose := _pose()
	var into := _into(pose)
	var sector := _faces(pose)
	select_view(event.facing_now())
	_cast_modelled(canvas, _dog, _shadows(pose), sector, into, _held_back() + _shadow_is_drawn_in())
	_draw_modelled(canvas, _dog, pose, sector, into, _held_back())

## The sector it is drawn facing in `pose`: the way it faces, and while it stands up on its way there from the way it sat.
func _faces(pose: ModelledFigure.Pose) -> int:
	var toward := EightDirection.update(_view_sector, _drawn_heading())
	if pose == ModelledFigure.Pose.SITTING:
		_sat_facing = toward
	if pose != ModelledFigure.Pose.RISING:
		return toward
	var turns := wrapi(toward - _sat_facing, -4, 4)
	return posmod(_sat_facing + roundi(turns * _into(pose) / ModelledFigure.DOG_STANDS_UP), 8)

## **How far from its place it is drawn**: `HELD_BACK` behind it for a dog put down just out of her sight, less and less as it
## runs, so that its nose, which reaches further than what it is put down by, is not in her view on its first step
## (`EventPictures.CHARGING_DOG_ARRIVES_AS`).
func _held_back() -> Vector2:
	return -event.facing_now() * HELD_BACK * _still_arrives()

## How much of its arrival is left, from 1 where it is put down to 0 once it has run `COMES_OUT_OVER`; 0 for one that waits.
func _still_arrives() -> float:
	return 0.0 if event.row().waits_for_her() else maxf(1.0 - event.path_travelled() / COMES_OUT_OVER, 0.0)

## **How far from its place its long shadow is laid**, toward the light, up and to the right of it: `DRAWN_IN` for a dog
## put down just out of her sight, less and less as it runs, and nothing for one that waits where the day put it. So
## no tip of a shadow stands in her view in the frame it is made (`EventPictures.CHARGING_DOG_ARRIVES_AS`).
func _shadow_is_drawn_in() -> Vector2:
	return Vector2(1.0, -1.0) * DRAWN_IN * _still_arrives()

## What its picture fills now, and not all its pictures could: it is put down no further off than it needs.
##
## Overrides EventLook._modelled_box.
func _modelled_box(_trail: float) -> Rect2:
	var pose := _pose()
	var its := _dog.filled(pose, _faces(pose), _into(pose))
	its.position += _held_back()
	return its

## The same of its shadow, where it is laid.
##
## Overrides EventLook._long_shadow_box.
func _long_shadow_box(_trail: float) -> Rect2:
	var pose := _pose()
	var its := _dog.shadow_filled(_shadows(pose), _faces(pose), _into(pose))
	its.position += _held_back() + _shadow_is_drawn_in()
	return its

## The pose whose shadow it casts in `pose`: a bark has none of its own.
func _shadows(pose: ModelledFigure.Pose) -> ModelledFigure.Pose:
	return ModelledFigure.Pose.ALERT if pose == ModelledFigure.Pose.ALERT_BARKING else pose

## Whether it gets anywhere: as fast at least as a chase that something holds is told by (`EventPursuit.MAKES_GROUND`), so a
## dog pushed slowly along a wall it is kept from passing is a dog that stands. One that is sent at her runs from the
## frame it is put down, before its first step.
func _makes_ground() -> bool:
	var now := event.clock()
	if now > _asked_at:
		if _asked_at > -INF:
			_pace = (event.path_travelled() - _covered_then) / (now - _asked_at)
		_asked_at = now
		_covered_then = event.path_travelled()
	return _pace >= EventPursuit.MAKES_GROUND * event.row().chase_speed()

## What it does now. Asked in every frame it is in view, which is what keeps when it sat and when it ran.
func _pose() -> ModelledFigure.Pose:
	var now := event.clock()
	if _makes_ground():
		_ran_at = now
	if event.is_waiting():
		_sat_at = now
		return ModelledFigure.Pose.SITTING
	if event.is_standing_for_its_notice() and now - _sat_at < ModelledFigure.DOG_STANDS_UP:
		return ModelledFigure.Pose.RISING
	if event.is_standing_for_its_notice() or event.is_facing_her_shut_off() or now - _ran_at > HOLDS_BACK_FOR:
		return ModelledFigure.Pose.ALERT_BARKING if _barks() else ModelledFigure.Pose.ALERT
	return ModelledFigure.Pose.JOGGING if event.is_on_its_way_out() else ModelledFigure.Pose.RUNNING

## How far into `pose` it is: the ground covered for a run, and the seconds for what it does on the spot.
func _into(pose: ModelledFigure.Pose) -> float:
	match pose:
		ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.JOGGING:
			return _legs.ground(event.path_travelled(), _faces(pose))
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
	return _dog.picture(pose, _faces(pose), _into(pose)).hash() & 0x7fffffff

## Overrides DogLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return false
