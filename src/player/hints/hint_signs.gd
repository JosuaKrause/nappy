class_name HintSigns
extends RefCounted
## **The one place that says which sign each hint carries**, as `HintPictures` says which picture
## each hint shows. A bubble is its cloud, the picture of the thing and at most one sign, and the
## sign is the verb: the picture says what, the sign says what about it (**cues**). A hint with no
## sign is a picture alone.
##
## **The sign follows from the way** the thought names (`ThoughtWay`, which its watcher states once): a way
## she walks on gives the slim arrow, a way back the U-turn arrow, and a thought that names no way carries the
## sign its hint stands with (the question mark, the sound lines, or none). An arrow is true or it is not
## there: the watchers of the hints whose message is their arrow do not ask without a way, so a bubble never
## stands with an arrow that points nowhere.
##
## *Proposed, not asked for*, open to the player's overturn: the question mark beside the chalk mark
## is the player's own example of an invitation, and the U-turn arrow back from a barrier is the
## player's own words, and so is the same U-turn arrow back to the route when she goes the wrong way
## on day 1, beside the park tree (inbox #1951 in mossy-hare); the sound lines beside a thing seen
## that is to be kept away from or is not on her way, the arrow in their place beside a thing to cross
## for (its way is the street's own, `SeenThingWatcher.way()`: inbox #2393 in jolly-otter) and the rule that
## a how-to (the crosswalk, the hut) has nothing beside its picture are the design's picks. The way to the park carries the slim arrow beside the park tree on day 1, the route's next step (`TutorialRoute.way_to_park()`), and none on day 2 (inbox #2417 in golden-raven: `WayToParkWatcher.way()`). Cross the street carries the slim blue arrow laid on the crosswalk, from her sidewalk to the
## far one (the player's first option, an arrow drawn on top of the street, inbox #1830 in
## jolly-llama; the alternative is a symbol for switching sides); using the crosswalk claims no
## direction and carries none.

## The sign hint `kind` carries when its thought names `way`: the arrow of the way's manner, laid on the
## picture for the crosswalk's thought and beside it for any other; with no way, the sign the hint stands
## with, a sign of none for a hint that has none.
func of(kind: HintKind.Kind, way: ThoughtWay) -> HintSign:
	if not way.is_none():
		return _arrow(way, kind == HintKind.Kind.CROSS_STREET)
	match kind:
		HintKind.Kind.CHALK_MARK:
			return HintSign.new(HintSign.QUESTION)
		HintKind.Kind.WALK_WIDE:
			return HintSign.new(HintSign.NOISE)
	return HintSign.new()

## The arrow `way` says: the slim one for a way she walks on, the U-turn one for a way back.
func _arrow(way: ThoughtWay, on_picture: bool) -> HintSign:
	var region := HintSign.MOVE if way.manner() == ThoughtWay.Manner.WALK else HintSign.TURN
	return HintSign.new(region, way.direction(), on_picture)
