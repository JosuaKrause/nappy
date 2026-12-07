class_name HintWords
extends RefCounted
## **Which words her thought has on the HUD**: the one place that says which hint says what, as
## `HintSigns` is the one place for the signs beside a picture and `HintPictures` for the pictures.
## A pure lookup from the hint's id (`HintKind.id_of()`, which `EventBus.thought_put_up` carries),
## the way its arrow points and, for a thought about a thing she has seen, the id of its case
## (`SeenCase.id_of()`) to the line (`Texts`) the HUD shows while the bubble stands. **A case is never
## read from a direction**: the thing's case is said by what the thought reports.
##
## **A line is true whenever it is said, as the arrow is**: the one hint whose line names a way, the
## wrong way on day 1, names it only when handed one, and names the arrow's own way, which is the
## way the player sees it on every presentation, since the HUD turns with the world. A hint with no
## arrow says its line with no direction.
## An id no hint has says nothing.

## What each hint says, by id, for a hint that has one line whatever its arrow does.
var _plain := {}
## What each case of a thing she has seen says, by the case's id.
var _by_case := {}

func _init() -> void:
	_plain[HintKind.id_of(HintKind.Kind.USE_ZEBRA)] = Texts.THOUGHT_USE_CROSSWALK
	_plain[HintKind.id_of(HintKind.Kind.CROSS_STREET)] = Texts.THOUGHT_CROSS_STREET
	_plain[HintKind.id_of(HintKind.Kind.WAY_TO_PARK)] = Texts.THOUGHT_PARK
	_plain[HintKind.id_of(HintKind.Kind.CHALK_MARK)] = Texts.THOUGHT_CHALK_MARK
	_plain[HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT)] = Texts.THOUGHT_GUARD_HUT
	_by_case[SeenCase.id_of(SeenCase.Kind.CROSS)] = Texts.THOUGHT_CROSS_AT_THE_CROSSWALK
	_by_case[SeenCase.id_of(SeenCase.Kind.BETWEEN)] = Texts.THOUGHT_BETWEEN
	_by_case[SeenCase.id_of(SeenCase.Kind.KEEP_AWAY)] = Texts.THOUGHT_LOUD
	_by_case[SeenCase.id_of(SeenCase.Kind.NOT_THAT_WAY)] = Texts.THOUGHT_NOT_THAT_WAY
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_FAR)] = Texts.THOUGHT_FINE_FAR
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_ROOM)] = Texts.THOUGHT_FINE_ROOM
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_QUIET)] = Texts.THOUGHT_FINE_QUIET

## The line hint `hint` says while its bubble stands with its arrow pointing `direction` on the screen
## (`Vector2i.ZERO` for no arrow), about a thing of case `about` (empty for none), or "" for an id no
## hint has. A thought about a thing she has seen (to avoid or harmless) says its case's line; with no
## case a thing to avoid says the one to keep her distance.
func line_for(hint: StringName, direction: Vector2i, about := &"") -> String:
	if hint == HintKind.id_of(HintKind.Kind.WALK_WIDE):
		return _by_case.get(about, Texts.THOUGHT_LOUD)
	if hint == HintKind.id_of(HintKind.Kind.WALK_PAST):
		return _by_case.get(about, "")
	if hint == HintKind.id_of(HintKind.Kind.TURN_BACK):
		return Texts.THOUGHT_BLOCKED if direction == Vector2i.ZERO else Texts.THOUGHT_BLOCKED_GO_BACK
	if hint == HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE):
		var way := _way(direction)
		return Texts.THOUGHT_WRONG_WAY_NO_ARROW if way == "" else Texts.THOUGHT_WRONG_WAY % way
	return _plain.get(hint, "")

## Every line a thought can say, once each: what the HUD draws ahead of the first show of any.
func every_line() -> Array[String]:
	var lines: Array[String] = []
	var directions: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i.DOWN]
	for kind: HintKind.Kind in HintKind.Kind.values():
		for direction in directions:
			var line := line_for(HintKind.id_of(kind), direction)
			if line != "" and not lines.has(line):
				lines.append(line)
	for case_line: String in _by_case.values():
		if not lines.has(case_line):
			lines.append(case_line)
	return lines

## How the wrong-way line says `direction`, "" for none or for a direction that is not one of the four.
func _way(direction: Vector2i) -> String:
	match direction:
		Vector2i.LEFT:
			return Texts.THOUGHT_LEFT
		Vector2i.RIGHT:
			return Texts.THOUGHT_RIGHT
		Vector2i.UP:
			return Texts.THOUGHT_UP
		Vector2i.DOWN:
			return Texts.THOUGHT_DOWN
	return ""
