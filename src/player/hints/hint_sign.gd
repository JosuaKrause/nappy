class_name HintSign
extends RefCounted
## **The one sign a thought bubble holds beside its picture, or none**: the verb of the bubble, where
## the picture is its noun (**cues**, "The thought bubble"). A value, said by `HintSigns` and laid
## by `ThoughtBubble` at its own size in the seat beside the picture, never scaled. A sign is a
## region of the `ui` atlas page and never drawn in code.

## A question mark in the cloud's near-black: an invitation to go and look.
const QUESTION := &"ui/hint_sign_question"
## The three amber open arcs of the loudspeaker's sound pulse: a noise to keep off.
const NOISE := &"ui/hint_sign_noise"

var _region: StringName = &""

## A sign that is `region`, a region of the `ui` page; none when left out.
func _init(region: StringName = &"") -> void:
	_region = region

## Whether there is no sign: the picture stands alone.
func is_none() -> bool:
	return _region == &""

## The atlas region the sign is laid from; empty for none.
func region() -> StringName:
	return _region
