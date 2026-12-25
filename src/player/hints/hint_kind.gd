class_name HintKind
extends RefCounted
## **The thought-bubble hints** (`ThoughtBubble`). One enum, so a watcher names its hint and the
## ledger counts it by the same id. Which in-game picture each one holds is `HintPictures`'s.
##
## `WALK_WIDE` is a thing to avoid that she has just seen (`SeenThingWatcher`). `HEAD_HOME` is the walk
## home once the baby sleeps (`HeadHomeWatcher`).
##
## Two pairs of hints share a picture: the wrong way on day 1 and the way to the park both show the
## park tree, the thing she is headed for, and use-the-crosswalk and cross-the-street both show the
## crosswalk glyph's bold stripes between their curbs, the thing that answers each: the pram stands on
## them for using the crosswalk, and cross the street's arrow lies on them in the pram's place.
## *Proposed, not asked for* (cozy-finch's design, candidates C1 and C4, and the glyph,
## brisk-squirrel), open to the player's overturn.

enum Kind {
	BACK_TO_ROUTE,
	USE_ZEBRA,
	TURN_BACK,
	CROSS_STREET,
	WALK_WIDE,
	WAY_TO_PARK,
	CHALK_MARK,
	WALK_THROUGH_HUT,
	TURN_HERE,
	HEAD_HOME,
}

## The hint's id, as the ledger counts it and the run log names it.
static func id_of(kind: Kind) -> StringName:
	match kind:
		Kind.BACK_TO_ROUTE:
			return &"back_to_route"
		Kind.USE_ZEBRA:
			return &"use_zebra"
		Kind.TURN_BACK:
			return &"turn_back"
		Kind.CROSS_STREET:
			return &"cross_street"
		Kind.WALK_WIDE:
			return &"walk_wide"
		Kind.CHALK_MARK:
			return &"chalk_mark"
		Kind.WALK_THROUGH_HUT:
			return &"walk_through_hut"
		Kind.TURN_HERE:
			return &"turn_here"
		Kind.HEAD_HOME:
			return &"head_home"
	return &"way_to_park"
