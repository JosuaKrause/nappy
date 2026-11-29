class_name HintKind
extends RefCounted
## **The thought-bubble hints and the picture each one holds** (`ThoughtBubble`). One enum, so a
## watcher names its hint and the ledger counts it by the same id.
##
## Two pairs of hints share a picture: leaving the route and the way to the park both show the park
## tree, the thing she is headed for, and use-the-crosswalk and cross-the-street both show the
## crosswalk, the thing that answers each. *Proposed, not asked for* (cozy-finch's design,
## candidates C1 and C4), open to the player's overturn.

enum Kind {
	BACK_TO_ROUTE,
	USE_ZEBRA,
	TURN_BACK,
	CROSS_STREET,
	WALK_WIDE,
	WAY_TO_PARK,
	CHALK_MARK,
	WALK_THROUGH_HUT,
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
	return &"way_to_park"

## The baked region the hint's icon is drawn from (`art/ui/hint_<name>_simple.svg`).
static func region_of(kind: Kind) -> StringName:
	match kind:
		Kind.USE_ZEBRA, Kind.CROSS_STREET:
			return &"ui/hint_crosswalk_simple"
		Kind.TURN_BACK:
			return &"ui/hint_turn_back_simple"
		Kind.WALK_WIDE:
			return &"ui/hint_noise_simple"
		Kind.CHALK_MARK:
			return &"ui/hint_chalk_simple"
		Kind.WALK_THROUGH_HUT:
			return &"ui/hint_hut_simple"
	return &"ui/hint_park_simple"
