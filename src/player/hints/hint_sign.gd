class_name HintSign
extends RefCounted
## **The one sign a thought bubble holds beside its picture, or none**: the verb of the bubble, where
## the picture is its noun (**cues**, "The thought bubble"). A value, said by `HintSigns` and laid
## by `ThoughtBubble` at its own size in the seat beside the picture, never scaled. A sign is a
## region of the `ui` atlas page and never drawn in code.
##
## **An arrow is one picture turned to the way it points**: a screen direction, one of the four
## (up, down, left, right), read from the world by a watcher (`HintWatcher.way()`) and never
## from the way she faces. The two arrows are drawn at rest pointing one way each (`MOVE` right,
## `TURN` left), and `quarter_turns()` says how far the bubble turns the picture to point the way
## the sign says. An arrow that points left stands to the left of the picture, any other sign to
## the right (`sits_left()`). **A sign the thought lays on its picture** (the crosswalk's move) is not beside
## it: it stands at the picture's middle, turned like the others (`is_on_picture()`); which sign that is
## `HintSigns` says, and the sign holds it.

## A question mark in the cloud's near-black: an invitation to go and look.
const QUESTION := &"ui/hint_sign_question"
## The three amber open arcs of the loudspeaker's sound pulse: a noise to keep off.
const NOISE := &"ui/hint_sign_noise"
## A slim blue arrow, drawn pointing right, laid on the crosswalk from her sidewalk to the far one.
const MOVE := &"ui/hint_sign_move"
## A U-turn blue arrow, drawn with a large head pointing left and a small hook on the right: the way back
## along a street that is shut, or back toward the park when she has gone the wrong way.
const TURN := &"ui/hint_sign_turn"

## The four screen directions in the order a clockwise quarter turn takes one to the next.
const _CLOCKWISE: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var _region: StringName = &""
var _direction := Vector2i.ZERO
var _on_picture := false

## A sign that is `region`, a region of the `ui` page; none when left out. An arrow points
## `direction`, a unit step along one screen axis. A sign laid `on_picture` stands at the picture's middle,
## any other beside it.
func _init(region: StringName = &"", direction := Vector2i.ZERO, on_picture := false) -> void:
	_region = region
	_direction = direction
	_on_picture = on_picture

## Whether there is no sign: the picture stands alone.
func is_none() -> bool:
	return _region == &""

## The atlas region the sign is laid from; empty for none.
func region() -> StringName:
	return _region

## How many clockwise quarter turns the sign's picture is laid turned to point `direction()`.
func quarter_turns() -> int:
	if _direction == Vector2i.ZERO:
		return 0
	var at_rest := Vector2i.LEFT if _region == TURN else Vector2i.RIGHT
	return posmod(_CLOCKWISE.find(_direction) - _CLOCKWISE.find(at_rest), 4)

## Whether the sign stands to the left of the picture: an arrow beside it that points left.
func sits_left() -> bool:
	return not _on_picture and _direction == Vector2i.LEFT

## Whether the sign is laid on the picture, at its middle, and not in a seat beside it.
func is_on_picture() -> bool:
	return _on_picture
