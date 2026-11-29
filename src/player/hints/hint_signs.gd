class_name HintSigns
extends RefCounted
## **The one place that says which sign each hint carries**, as `HintPictures` says which picture
## each hint shows. A bubble is its cloud, the picture of the thing and at most one sign, and the
## sign is the verb: the picture says what, the sign says what about it (**cues**). A hint with no
## sign is a picture alone.
##
## *Proposed, not asked for*, open to the player's overturn: the question mark beside the chalk mark
## is the player's own example of an invitation; the sound lines beside the thing under the amber
## caret and the rule that a how-to (the crosswalk, the hut) has nothing beside its picture are the
## design's picks.

## The sign hint `kind` carries; a sign of none for a hint that has none.
func of(kind: HintKind.Kind) -> HintSign:
	match kind:
		HintKind.Kind.CHALK_MARK:
			return HintSign.new(HintSign.QUESTION)
		HintKind.Kind.WALK_WIDE:
			return HintSign.new(HintSign.NOISE)
	return HintSign.new()
