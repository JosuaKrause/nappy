class_name SeenThing
extends RefCounted
## **One thing in sight and what it is**: the live event, its case (`SeenCase`), whether it stands on her
## own sidewalk, how far from her it stands, the direction her way ran at its nearest point when it
## was sorted, the street across her way there and whether it stood on her side of that street. A value made by `SeenThings` once a look and read by the watchers that name it.

var _event: EventInstance
var _id := 0
var _row := ""
var _called := &""
var _picture: ThoughtPicture = null
var _case := SeenCase.Kind.NONE
var _on_her_sidewalk := false
var _distance := 0.0
var _way := Vector2.DOWN
var _place: HerPlace
var _stood_on_her_side := false

func _init(event: EventInstance, case: SeenCase.Kind, on_her_sidewalk: bool, distance: float,
		way: Vector2, place: HerPlace) -> void:
	_event = event
	_id = event.get_instance_id()
	_row = event.row_id()
	_called = event.thought().called_as()
	_picture = event.thought_picture()
	_case = case
	_on_her_sidewalk = on_her_sidewalk
	_distance = distance
	_way = way
	_place = place
	_stood_on_her_side = place.street().is_on_her_side(event.body_position())

## The id of its event, taken when it was sorted: what it is told apart by after it is gone.
func id() -> int:
	return _id

## The id of its event's row, taken when it was sorted.
func row() -> String:
	return _row

## The key of what she calls it (`ThoughtSpec.called_as()`), taken when it was sorted.
func called() -> StringName:
	return _called

## The picture a thought about it shows (`EventInstance.thought_picture()`), taken when it was sorted.
func picture() -> ThoughtPicture:
	return _picture

## The live event: only while `is_standing()`.
func event() -> EventInstance:
	return _event

## Its case.
func case() -> SeenCase.Kind:
	return _case

## Whether it stands on her own sidewalk.
func is_on_her_sidewalk() -> bool:
	return _on_her_sidewalk

## How far from her it stood when it was sorted, in pixels.
func distance() -> float:
	return _distance

## The direction her way ran, a unit vector, at the point nearest it.
func way() -> Vector2:
	return _way

## Where she stands relative to the street across her way at the point nearest it, as it was when the thing was
## sorted, derived once a frame (`HerPlace`).
func place() -> HerPlace:
	return _place

## Whether it stood on her side of its street when it was sorted: on her own sidewalk or the carriageway, and not on
## the far sidewalk or off the street (an alley, a side street's tiles), as `FarSidewalk.is_on_her_side()` reads it.
func stood_on_her_side() -> bool:
	return _stood_on_her_side

## Whether its event is still in the world.
func is_standing() -> bool:
	return is_instance_valid(_event) and not _event.is_gone()
