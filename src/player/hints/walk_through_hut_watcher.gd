class_name WalkThroughHutWatcher
extends HintWatcher
## **Walk through the hut**: when she comes to a checkpoint hut she may walk through, the bubble hints that she can
## (curly-moose #819, "it will become useful eg to also show that guard huts can be walked through"). Which bodies those are is
## the events' answer (`EventManager.doors_in_sight()`), and **the door is held to what every thought about a thing is** (inbox
## #2587 in tiny-pelican): she sees the whole of it, ahead of her, on her way
## (`SeenThings.is_a_door_on_her_way()`). The thought is obsolete once nothing of its door is in her view or the door has held her,
## and comes back from under the exclamation mark only for a door still ahead. A door's bodies in view when the bubble goes
## up are all met; the next door she sees asks again, within the lesson's few shows. A door that has held her
## (`EventInstance.has_chatted()`) asks nothing, since she has already walked through it.

## What she calls a district door (`called()`): a checkpoint hut, which she walks through. The door's row says so
## (`ThoughtSpec.called()` on `checkpoint_hut`; `EventDef.validate()` refuses a door that does not), and `HintWords`
## says its line.
const HUT := &"hut"

var _events: EventManager
## What answers whether a door is on her way.
var _things: SeenThings
## The instance ids of the doors' bodies met this walk.
var _met := {}
## The pictures of the door the bubble is about.
var _subject := ThoughtPicture.new()
## What she calls the door the bubble is about.
var _called := &""
## The door the bubble would be about, and the one the bubble that stands is about; null for none.
var _candidate: EventInstance = null
var _standing: EventInstance = null

func _init(events: EventManager, things: SeenThings) -> void:
	_events = events
	_things = things

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WALK_THROUGH_HUT

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_things.begin_walk(route)
	_met.clear()
	_candidate = null
	_standing = null
	_subject = ThoughtPicture.new()
	_called = &""

## The door in sight she has not met, as it is shown small.
##
## Overrides HintWatcher.subject.
func subject() -> ThoughtPicture:
	return _subject

## What she calls the door the bubble is about, `HUT`.
##
## Overrides HintWatcher.called.
func called() -> StringName:
	return _called

## Overrides HintWatcher.thing.
func thing() -> int:
	return _standing.get_instance_id() if is_instance_valid(_standing) else 0

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var door := _door_to_show(frame)
	_candidate = door
	if door == null:
		return false
	_subject = EventPictures.overlaid(door.silhouette())
	_called = door.thought().called_as()
	return true

## Whether nothing of the door is in her view any more, or she has walked through it.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(_frame: HintFrame) -> bool:
	return not is_instance_valid(_standing) or _standing.has_chatted() or not _events.rows_in_sight().has(_standing)

## Whether the door is still one she is walking to, as it had to be for the thought to go up.
##
## Overrides HintWatcher.comes_back.
func comes_back(frame: HintFrame) -> bool:
	return not is_obsolete(frame) and _things.is_a_door_on_her_way(_standing, frame)

## The door on her way the bubble is about, or null: an unmet one with a picture that has not held her.
func _door_to_show(frame: HintFrame) -> EventInstance:
	for door in _events.doors_in_sight():
		if door.silhouette().is_empty() or _met.has(door.get_instance_id()) or door.has_chatted() \
				or not _things.is_a_door_on_her_way(door, frame):
			continue
		return door
	return null

## Overrides HintWatcher.shown.
func shown() -> void:
	_standing = _candidate
	for door in _events.doors_in_sight():
		_met[door.get_instance_id()] = true
