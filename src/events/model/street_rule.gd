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

var _announced: Array[EventPlan] = []
var _announced_size := -1

## **Told the list the asks that follow are made among** (`around`, as `allows()` is handed it), so a
## rule that reads every plan of it can read them once a list rather than once a candidate. The
## caller keeps the list, and the places of the plans it holds, as they are until it announces
## another; a rule handed any other list reads that one where it stands. The list and its size are
## kept here (`is_announced()`), once for every rule, and a rule drops what it read of the last one
## in `_read_afresh()`.
func reads_among(around: Array[EventPlan]) -> void:
	_announced = around
	_announced_size = around.size()
	_read_afresh()

## **Whether `around` is the list announced last and still the size it was**: what a rule that kept
## what it read of the announced list may answer from. The one assumption it rests on is the one
## `reads_among()` states: the caller changes no plan of the list without announcing it again, so
## a list that has grown or shrunk is already another.
func is_announced(around: Array[EventPlan]) -> bool:
	return is_same(around, _announced) and around.size() == _announced_size

## **Does now the work the first ask would do later**, the facts a rule keeps of the day's ground
## (`RouteLineRule`'s pieces), at a moment the caller picks instead of on the tick of the first ask.
## What it answers afterwards is what it would have answered asked cold. Nothing by default.
func prepare() -> void:
	pass

## **Reads now what a rule keeps of each plan it is asked among** (`plans`, as `allows()` is handed
## them), at a moment the caller picks instead of on the tick of the first ask that meets them. What it
## answers afterwards is what it would have answered asked cold: a reading is kept by the plan's
## version and made again once the plan has changed. Nothing by default.
func read_ahead(_plans: Array[EventPlan]) -> void:
	pass

## What a rule drops when a list is announced: everything it kept of the last one. Nothing by default.
func _read_afresh() -> void:
	pass

## **Whether `allows()` reads the plans it is handed**: false for a rule about the candidate and the
## ground alone (the calm ground, the doors, the quiet ground), whose refusal no plan placed beside it changes, so a
## row it refuses at every tile of a location is refused there among any plans
## (`RoomAsk.was_refused_by_the_ground_alone()`). True by default.
func reads_the_plans() -> bool:
	return true

## **The rule's answer for `candidate` as an ask to take the steps of**, for a rule whose answer is
## many questions (`RouteLineRule`'s, a piece at a time); null for a rule that answers whole through
## `allows()`, which is every rule by default. What it answers, finished, is what `allows()` answers:
## a rule that begins an ask writes `allows()` as that ask finished. Making the ask does no judging.
func begin_ask(_candidate: EventPlan, _tile: Vector2i, _placed: Array[EventPlan],
		_around: Array[EventPlan]) -> RuleAsk:
	return null

## Whether `candidate`, built at `tile`, may stand: `placed` is what the walk has placed so far, and
## `around` that with what stands for the day besides (the seals, the region wall's own bodies),
## which a rule about reaching across ground asks as well. True here: a rule that refuses says so.
func allows(_candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	return true
