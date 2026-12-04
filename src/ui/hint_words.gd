class_name HintWords
extends RefCounted
## **Which words her thought has on the HUD**: the one place that says which hint says what, as
## `HintSigns` is the one place for the signs beside a picture and `HintPictures` for the pictures.
## A pure lookup from the hint's id (`HintKind.id_of()`, which `EventBus.thought_put_up` carries)
## and the way its arrow points to the line (`Texts`) the HUD shows while the bubble stands.
##
## **A line is true whenever it is said, as the arrow is**: the one hint whose line names a way, the
## wrong way on day 1, names it only when handed one, and names the way as the player sees it on the
## screen (the caller turns a world direction for a rotated presentation,
## `ScreenOrientation.to_presented_direction()`). A hint with no arrow says its line with no direction.
## An id no hint has says nothing.

## What each hint says, by id, for a hint that has one line whatever its arrow does.
var _plain := {}

func _init() -> void:
	_plain[HintKind.id_of(HintKind.Kind.USE_ZEBRA)] = Texts.THOUGHT_USE_CROSSWALK
	_plain[HintKind.id_of(HintKind.Kind.CROSS_STREET)] = Texts.THOUGHT_CROSS_STREET
	_plain[HintKind.id_of(HintKind.Kind.WALK_WIDE)] = Texts.THOUGHT_LOUD
	_plain[HintKind.id_of(HintKind.Kind.WAY_TO_PARK)] = Texts.THOUGHT_PARK
	_plain[HintKind.id_of(HintKind.Kind.CHALK_MARK)] = Texts.THOUGHT_CHALK_MARK
	_plain[HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT)] = Texts.THOUGHT_GUARD_HUT

## The line hint `hint` says while its bubble stands with its arrow pointing `direction` on the screen
## (`Vector2i.ZERO` for no arrow), or "" for an id no hint has.
func line_for(hint: StringName, direction: Vector2i) -> String:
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
