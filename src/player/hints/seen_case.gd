class_name SeenCase
extends RefCounted
## **The cases a thing in sight is sorted into**, as `HintKind` is the list of hints: the two of a thing to avoid,
## whose noise reaches her way, and `NONE` for a thing that is named by no case: **whatever stands off her own
## sidewalk**, which asks nothing of her (inbox #2578), a body that leaves her no room, which cross the street
## answers, and **whatever is harmless**: no thought says that a thing is harmless, the opposite of what the thoughts
## teach (the player's answer recorded in grassy-kestrel). `SeenThings` is the one place that decides a thing's case; `HintWords`
## says what each case says, and `HintWatch` reports a case by its id (`EventBus.thought_put_up`).
##
## *Proposed, not asked for*, open to the player's overturn: the two cases and their words are the
## planners' picks for inbox #2045 in teal-gecko, which asked for a thought at sight that tells which
## obstacles to avoid (the plan's section 3.3).

enum Kind {
	## Loud, reaches her way, a walk past it on the far sidewalk leaves her no higher than she began, that sidewalk is open
	## and a crosswalk is near.
	CROSS,
	## Loud, reaches her way, and none of the above.
	KEEP_AWAY,
	## Named by no case.
	NONE,
}

## The case's id, as the run log names it and `EventBus.thought_put_up` carries it; empty for none.
static func id_of(kind: Kind) -> StringName:
	match kind:
		Kind.CROSS:
			return &"cross"
		Kind.KEEP_AWAY:
			return &"keep_away"
	return &""
