class_name WalkThroughHutWatcher
extends HintWatcher
## **Walk through the hut**: when a checkpoint hut she may walk through first comes into her view,
## the bubble hints that she can (curly-moose #819, "it will become useful eg to also show that
## guard huts can be walked through"). Which bodies those are and whether she can see one are the
## events' answer (`EventManager.doors_in_sight()`). A door's bodies in view when the bubble goes
## up are all met; the next door she sees asks again, within the lesson's few shows.
##
## **The picture is the hut where the door has one, and the guard alone only at an alley's post**: an
## unmet hut in sight is the door the bubble is about before any post, and while a hut is in sight no
## post is, so the guard who stands at a post is never the picture of a door that has a hut she walks
## through (inbox #2066 in velvet-kestrel: a bubble's picture is altered until it teaches its lesson). A post seen
## while a hut is in sight is met, as the hut speaks for it, so its thought does not go up later for a door she
## has already passed; and a door that has held her (`EventInstance.has_chatted()`) asks nothing, since she has
## already walked through it.

## What she calls a district door (`called()`): a checkpoint hut, which she walks through, and an alley's post, a guard
## alone, who lets her pass. The door's row says which it is (`ThoughtSpec.called()` on its `checkpoint_hut` and
## `checkpoint_post`; `EventDef.validate()` refuses a door that does not), and `HintWords` says each its own line.
const HUT := &"hut"
const POST := &"post"

var _events: EventManager
## The instance ids of the doors' bodies met this walk.
var _met := {}
## The pictures of the door the bubble is about.
var _subject := ThoughtPicture.new()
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
	_subject = ThoughtPicture.new()
	_called = &""

## The door in sight she has not met, as it is shown small.
##
## Overrides HintWatcher.subject.
func subject() -> ThoughtPicture:
	return _subject

## What she calls the door the bubble is about, `HUT` or `POST`.
##
## Overrides HintWatcher.called.
func called() -> StringName:
	return _called

## Overrides HintWatcher.asks.
func asks(_frame: HintFrame) -> bool:
	var door := _door_to_show()
	if door == null:
		return false
	_subject = EventPictures.overlaid(door.silhouette())
	_called = door.thought().called_as()
	return true

## The door in sight the bubble is about, or null: an unmet one with a picture that has not held her, a hut (`HUT`,
## as its row calls it) before a post, and no post while any hut is in sight, met or not: each post in sight then
## counts as met.
func _door_to_show() -> EventInstance:
	var doors: Array[EventInstance] = []
	var a_hut_in_sight := false
	for door in _events.doors_in_sight():
		if not door.silhouette().is_empty():
			doors.append(door)
			a_hut_in_sight = a_hut_in_sight or _is_a_hut(door)
	var post: EventInstance = null
	for door in doors:
		if a_hut_in_sight and not _is_a_hut(door):
			_met[door.get_instance_id()] = true
		if _met.has(door.get_instance_id()) or door.has_chatted():
			continue
		if _is_a_hut(door):
			return door
		if post == null:
			post = door
	return post

func _is_a_hut(door: EventInstance) -> bool:
	return door.thought().called_as() == HUT

## Overrides HintWatcher.shown.
func shown() -> void:
	for door in _events.doors_in_sight():
		_met[door.get_instance_id()] = true
