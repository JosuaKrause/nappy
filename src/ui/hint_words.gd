class_name HintWords
extends RefCounted
## **Which words her thought has on the HUD**: the one place that says which hint says what, as
## `HintSigns` is the one place for the signs beside a picture and `HintPictures` for the pictures.
## A pure lookup from the hint's id (`HintKind.id_of()`, which `EventBus.thought_put_up` carries),
## the way its arrow points, the case the thought reports where it has one (the wrong way's shut street,
## `BackToRouteWatcher.SHUT_WAY`) and, for a thought about a thing she has seen, the id of its case
## (`SeenCase.id_of()`) and the key of what she calls it (`ThoughtSpec.called_as()`) to the line (`Texts`) the HUD
## shows while the bubble stands. **A case is never read from a direction**: the thing's case is said by what the
## thought reports. **A line about a thing names the thing**: the sentence of its case holds her name for it
## (`Texts.THING_NAMES`) and the sound it makes (`Texts.THING_SOUNDS`), so that no two things
## say a line alike and no line says a case without a thing; a thing she has no name for says nothing.
##
## **A line is true whenever it is said**: no line names a way or a place she could not know, so the wrong way
## on day 1 says only, while its arrow is up, that this is not the way she planned, or on a shut street that
## this does not look right, and once the arrow is off what she is after, whichever way the arrow points.
## An id no hint has says nothing.

## What each hint says, by id, for a hint that has one line whatever its arrow does.
var _plain := {}
## What each case of a thing she has seen says, by the case's id: a sentence with her name for the thing and the
## sound it makes.
var _by_case := {}
## What she says of a door she may walk through, by what she calls it (`WalkThroughHutWatcher.HUT`).
var _doors := {}

func _init() -> void:
	_plain[HintKind.id_of(HintKind.Kind.USE_ZEBRA)] = Texts.THOUGHT_USE_CROSSWALK
	_plain[HintKind.id_of(HintKind.Kind.CROSS_STREET)] = Texts.THOUGHT_CROSS_STREET
	_plain[HintKind.id_of(HintKind.Kind.TURN_HERE)] = Texts.THOUGHT_TURN_HERE
	_plain[HintKind.id_of(HintKind.Kind.WAY_TO_PARK)] = Texts.THOUGHT_PARK
	_plain[HintKind.id_of(HintKind.Kind.CHALK_MARK)] = Texts.THOUGHT_CHALK_MARK
	_plain[HintKind.id_of(HintKind.Kind.HEAD_HOME)] = Texts.THOUGHT_HEAD_HOME
	_doors[WalkThroughHutWatcher.HUT] = Texts.THOUGHT_GUARD_HUT
	_by_case[SeenCase.id_of(SeenCase.Kind.CROSS)] = Texts.THOUGHT_CROSS
	_by_case[SeenCase.id_of(SeenCase.Kind.KEEP_AWAY)] = Texts.THOUGHT_KEEP_AWAY

## The line hint `hint` says while its bubble stands with its arrow pointing `direction` on the screen
## (`Vector2i.ZERO` for no arrow), with the case `about` (a thing's, or the wrong way's shut street; empty for
## none), about a thing that she calls `called` (a key of
## `Texts.THING_NAMES`, or for a door she may walk through, `WalkThroughHutWatcher.HUT`), or "" for an id no hint
## has. A thought about a thing she has seen says its case's line with her name for the thing; with no case or no name it says nothing.
func line_for(hint: StringName, direction: Vector2i, about := &"", called := &"") -> String:
	if hint == HintKind.id_of(HintKind.Kind.WALK_WIDE):
		return _about_a_thing(about, called)
	if hint == HintKind.id_of(HintKind.Kind.TURN_BACK):
		return Texts.THOUGHT_BLOCKED if direction == Vector2i.ZERO else Texts.THOUGHT_BLOCKED_GO_BACK
	if hint == HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE):
		return _off_the_way(direction, about)
	if hint == HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT):
		return _doors.get(called, "")
	return _plain.get(hint, "")

## Every line a thought can say, once each: what the HUD draws ahead of the first show of any. A thing's lines are
## its case's sentences with its name and its sound, for every name she has.
func every_line() -> Array[String]:
	var lines: Array[String] = []
	for door: StringName in _doors.keys():
		lines.append(line_for(HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT), Vector2i.ZERO, &"", door))
	var directions: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i.DOWN]
	for kind: HintKind.Kind in HintKind.Kind.values():
		for direction in directions:
			var line := line_for(HintKind.id_of(kind), direction)
			if line != "" and not lines.has(line):
				lines.append(line)
	lines.append(line_for(HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE), Vector2i.LEFT,
			BackToRouteWatcher.SHUT_WAY))
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	for called: StringName in Texts.THING_NAMES.keys():
		for case_id: StringName in _by_case.keys():
			var line := line_for(avoid, Vector2i.ZERO, case_id, called)
			if line != "" and not lines.has(line):
				lines.append(line)
	return lines

## What the wrong way says: with no arrow what she is after, and with one that this is not the way she
## planned, or on a shut street that it does not look right.
func _off_the_way(direction: Vector2i, about: StringName) -> String:
	if not _is_an_arrow(direction):
		return Texts.THOUGHT_WRONG_WAY_NO_ARROW
	return Texts.THOUGHT_WRONG_WAY if about == BackToRouteWatcher.SHUT_WAY else Texts.THOUGHT_OFF_THE_PLAN

## What a thing of case `about` that she calls `called` says: the case's sentence with the name and the sound, with
## its first letter capital; "" where she has no name or no sound for it, or no sentence for the case.
func _about_a_thing(about: StringName, called: StringName) -> String:
	var sentence: String = _by_case.get(about, "")
	if sentence == "" or not Texts.THING_NAMES.has(called) or not Texts.THING_SOUNDS.has(called):
		return ""
	var line := sentence % [Texts.THING_NAMES[called], Texts.THING_SOUNDS[called]]
	return line.substr(0, 1).to_upper() + line.substr(1)

## Whether `direction` is one of the four ways an arrow points on the screen.
func _is_an_arrow(direction: Vector2i) -> bool:
	return direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
