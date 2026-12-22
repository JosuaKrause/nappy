class_name WalkThroughHutWatcher
extends HintWatcher
## **Walk through the hut**: when she comes to a checkpoint hut she may walk through, the bubble hints that she can
## (curly-moose #819, "it will become useful eg to also show that guard huts can be walked through"). Which bodies those are is
## the events' answer (`EventManager.doors_in_sight()`), and **the door is held to what every thought about a thing is** (inbox
## #2587 in tiny-pelican): she sees the whole of it, ahead of her, on her way
## (`SeenThings.is_a_door_on_her_way()`). The thought is obsolete once nothing of its door is in her view or the door has held her,
## and comes back from under the exclamation mark only for a door still ahead. A door's bodies in view when the bubble goes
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

## What she calls the door the bubble is about, `HUT` or `POST`.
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

## The door on her way the bubble is about, or null: an unmet one with a picture that has not held her, a hut (`HUT`,
## as its row calls it) before a post, and no post while any hut is in sight, met or not: each post in sight then
## counts as met.
func _door_to_show(frame: HintFrame) -> EventInstance:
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
		if _met.has(door.get_instance_id()) or door.has_chatted() \
				or not _things.is_a_door_on_her_way(door, frame):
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
	_standing = _candidate
	for door in _events.doors_in_sight():
		_met[door.get_instance_id()] = true
