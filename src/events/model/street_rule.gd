class_name StreetRule
extends RefCounted
## **One of the day's placement rules, as the invalidation the design asks for** (inbox #1185 in gentle-owl:
## "which events make which others invalid on the same street -- this is what your current rules
## accomplish. the same applies still"): whether a candidate may stand where it was built, given
## what the walk has placed and what stands round it. A rule that refuses never bends, so a
## refused candidate is not one a location draws. `StreetInvalidation` composes the rules a walk
## asks; each implementation is handed what it reads in its constructor. Model: no node.

## The four steps to a tile's neighbours, which the rules that walk ground tile by tile share.
const NEIGHBOUR_STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

## **Told the list the asks that follow are made among** (`around`, as `allows()` is handed it), so a
## rule that reads every plan of it can read them once a list rather than once a candidate. The
## caller keeps the list, and the places of the plans it holds, as they are until it announces
## another; a rule handed any other list reads that one where it stands. Nothing here by default.
func reads_among(_around: Array[EventPlan]) -> void:
	pass

## **Whether `allows()` reads the plans it is handed**: false for a rule about the candidate and the
## ground alone (the calm ground, the doors), whose refusal no plan placed beside it changes, so a
## row it refuses at every tile of a location is refused there among any plans
## (`StreetInvalidation.last_refusal_reads_no_plan()`). True by default.
func reads_the_plans() -> bool:
	return true

## Whether `candidate`, built at `tile`, may stand: `placed` is what the walk has placed so far, and
## `around` that with what stands for the day besides (the seals, the region wall's own bodies),
## which a rule about reaching across ground asks as well. True here: a rule that refuses says so.
func allows(_candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	return true
