class_name SeenThing
extends RefCounted
## **One thing in sight and what it is**: the live event, its case (`SeenCase`), whether it stands on her
## own sidewalk, how far from her it stands, and the direction her way ran at its nearest point when it
## was sorted. A value made by `SeenThings` once a look and read by the watchers that name it.

var _event: EventInstance
var _case := SeenCase.Kind.NONE
var _on_her_sidewalk := false
var _distance := 0.0
var _way := Vector2.DOWN

func _init(event: EventInstance, case: SeenCase.Kind, on_her_sidewalk: bool, distance: float,
		way: Vector2) -> void:
	_event = event
	_case = case
	_on_her_sidewalk = on_her_sidewalk
	_distance = distance
	_way = way

## The live event.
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

## Whether its event is still in the world.
func is_standing() -> bool:
	return is_instance_valid(_event) and not _event.is_gone()
