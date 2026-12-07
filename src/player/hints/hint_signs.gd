class_name HintSigns
extends RefCounted
## **The one place that says which sign each hint carries**, as `HintPictures` says which picture
## each hint shows. A bubble is its cloud, the picture of the thing and at most one sign, and the
## sign is the verb: the picture says what, the sign says what about it (**cues**). A hint with no
## sign is a picture alone.
##
## **An arrow is true or it is not there**: a hint that carries one is given the screen direction its
## watcher found, and with no direction (zero) it carries none; the watchers of those hints do not
## ask without one, so a bubble never stands with an arrow that points nowhere.
##
## *Proposed, not asked for*, open to the player's overturn: the question mark beside the chalk mark
## is the player's own example of an invitation, and the U-turn arrow back from a barrier is the
## player's own words, and so is the same U-turn arrow back to the route when she goes the wrong way
## on day 1, beside the park tree (inbox #1951 in mossy-hare); the sound lines beside a thing seen
## that is to be avoided and the rule that a how-to (the crosswalk, the hut) has nothing beside its
## picture are the design's picks. The way to the park carries no arrow (the park tree stays as it
## is). Cross the street carries the slim blue arrow laid on the crosswalk, from her sidewalk to the
## far one (the player's first option, an arrow drawn on top of the street, inbox #1830 in
## jolly-llama; the alternative is a symbol for switching sides); using the crosswalk claims no
## direction and carries none.

## The sign hint `kind` carries, pointing `direction` where it is an arrow; a sign of none for a
## hint that has none.
func of(kind: HintKind.Kind, direction := Vector2i.ZERO) -> HintSign:
	match kind:
		HintKind.Kind.CHALK_MARK:
			return HintSign.new(HintSign.QUESTION)
		HintKind.Kind.WALK_WIDE:
			return HintSign.new(HintSign.NOISE)
		HintKind.Kind.TURN_BACK:
			return _arrow(HintSign.TURN, direction)
		HintKind.Kind.BACK_TO_ROUTE:
			return _arrow(HintSign.TURN, direction)
		HintKind.Kind.CROSS_STREET:
			return _arrow(HintSign.MOVE, direction)
	return HintSign.new()

func _arrow(region: StringName, direction: Vector2i) -> HintSign:
	if direction == Vector2i.ZERO:
		return HintSign.new()
	return HintSign.new(region, direction)
