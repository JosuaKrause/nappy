class_name WalkThroughHutWatcher
extends HintWatcher
## **Walk through the hut**: when a checkpoint hut she may walk through first comes into her view,
## the bubble hints that she can (curly-moose #819, "it will become useful eg to also show that
## guard huts can be walked through"). Which bodies those are and whether she can see one are the
## events' answer (`EventManager.doors_in_sight()`). A door's bodies in view when the bubble goes
## up are all met; the next door she sees asks again, within the lesson's few shows.

## What she calls a district door (`called()`): a checkpoint hut, which she walks through, and an alley's post, a guard
## alone, who lets her pass. The door's row says which it is (`ThoughtSpec.called()` on its `checkpoint_hut` and
## `checkpoint_post`; `EventDef.validate()` refuses a door that does not), and `HintWords` says each its own line.
const HUT := &"hut"
const POST := &"post"

var _events: EventManager
## The instance ids of the doors' bodies met this walk.
var _met := {}
## The pictures of the door the bubble is about.
var _subject: Array[StringName] = []
## What she calls the door the bubble is about.
var _called := &""

func _init(events: EventManager) -> void:
	_events = events

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WALK_THROUGH_HUT

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_met.clear()
	_subject = []
	_called = &""

## The door in sight she has not met, as it is shown small.
##
## Overrides HintWatcher.subject.
func subject() -> Array[StringName]:
	return _subject

## What she calls the door the bubble is about, `HUT` or `POST`.
##
## Overrides HintWatcher.called.
func called() -> StringName:
	return _called

## Overrides HintWatcher.asks.
func asks(_frame: HintFrame) -> bool:
	for door in _events.doors_in_sight():
		if not _met.has(door.get_instance_id()) and not door.silhouette().is_empty():
			_subject = door.silhouette()
			_called = door.thought().called_as()
			return true
	return false

## Overrides HintWatcher.shown.
func shown() -> void:
	for door in _events.doors_in_sight():
		_met[door.get_instance_id()] = true
