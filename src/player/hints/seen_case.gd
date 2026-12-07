class_name SeenCase
extends RefCounted
## **The cases a thing in sight is sorted into**, as `HintKind` is the list of hints: four to avoid
## (a thing whose noise reaches her way) and three harmless (a thing that does not), and `NONE` for a
## thing that is named by no case (a quiet thing off her sidewalk, a body that leaves her no room, which
## cross the street answers). `SeenThings` is the one place that decides a thing's case; `HintWords`
## says what each case says, and `HintWatch` reports a case by its id (`EventBus.thought_put_up`).
##
## *Proposed, not asked for*, open to the player's overturn: every case and its words are the
## planners' picks for inbox #2045 in teal-gecko, which asked for a thought at sight that tells which
## obstacles to avoid and which are harmless (the plan's section 3.3).

enum Kind {
	## Loud, reaches her way, the far sidewalk is past its reach and open, a crosswalk is near.
	CROSS,
	## Loud, reaches her way and the far sidewalk too, its field beats, and she meets it.
	BETWEEN,
	## Loud, reaches her way, and none of the above.
	KEEP_AWAY,
	## Loud, stands on the street straight ahead, and her way turns off before its noise reaches her.
	NOT_THAT_WAY,
	## Loud, stands on the street she walks, and does not reach her way.
	FINE_FAR,
	## Loud, stands on her own sidewalk, leaves her room, and does not reach her way.
	FINE_ROOM,
	## No field, stands on her own sidewalk and leaves her room.
	FINE_QUIET,
	## Named by no case.
	NONE,
}

## The case's id, as the run log names it and `EventBus.thought_put_up` carries it; empty for none.
static func id_of(kind: Kind) -> StringName:
	match kind:
		Kind.CROSS:
			return &"cross"
		Kind.BETWEEN:
			return &"between"
		Kind.KEEP_AWAY:
			return &"keep_away"
		Kind.NOT_THAT_WAY:
			return &"not_that_way"
		Kind.FINE_FAR:
			return &"fine_far"
		Kind.FINE_ROOM:
			return &"fine_room"
		Kind.FINE_QUIET:
			return &"fine_quiet"
	return &""

## The case whose id is `id` (`NONE` for an id no case has), as `EventBus.thought_put_up` carries it.
static func kind_of(id: StringName) -> Kind:
	for kind: Kind in Kind.values():
		if kind != Kind.NONE and id_of(kind) == id:
			return kind
	return Kind.NONE

## The cases whose thing is one to avoid: its thought carries the sound lines.
static func to_avoid() -> Array[Kind]:
	return [Kind.CROSS, Kind.BETWEEN, Kind.KEEP_AWAY, Kind.NOT_THAT_WAY]

## The cases whose thing is harmless: its thought is the picture alone.
static func harmless() -> Array[Kind]:
	return [Kind.FINE_FAR, Kind.FINE_ROOM, Kind.FINE_QUIET]

## Whether the thought comes down early once the thing is behind her: the three whose thing is
## passed on her way. *Not that way* and the harmless ones stand their time.
static func ends_behind_her(kind: Kind) -> bool:
	return kind == Kind.CROSS or kind == Kind.BETWEEN or kind == Kind.KEEP_AWAY
