class_name ClosureDraw
extends RefCounted
## **How many streets a day closes and what closes each, drawn from the project's marble bag**
## (`MarbleBag`) rather than fixed or rolled. *(golden-newt, gentle-owl #1189: "How do you control
## 120? It should be a bag, no?"; the orchestrator's pick on the player's standing instruction to
## build on picks, inbox #1831 in dotted-raven, open to overturn.)* Both draws answer any day in any
## order: a bag is rebuilt from the city's seed and `MarbleBag.skip()`ped to the day, so nothing
## here remembers which day was planned first and a restart draws the same again.
##
## **The count.** The days of an act that plan the same number of streets share a bag of that many
## marbles each, and in a bag of three days or more whose count is two or more one pair of marbles
## trades a street, one fewer and one more. The share the gatehouse days keep
## (`GATEHOUSE_DAY_CLOSURE_SHARE`, from the day the region wall stands, `DaySpec.region_wall_stands()`)
## is taken **before** the bag, so a day's marble is the number of streets it plans: an act closes
## exactly its quota's total, thinned on the gatehouse days, on every city. A day with a count never
## draws none (the pair trades down to one street and not below), so act I is one street a day.
## **A gatehouse day closes fewer than a day of its act before the wall** *(azure-puffin, point 4:
## "fewer of all three")*, so its pair trades up only to one street under the act's quota: act III's
## gatehouse days (a quota of three, two planned) are two each and do not vary, act IV's (a quota of
## four, two planned) are {1, 3, 2} in some order.
##
## **The kinds.** One bag for an act, of `MARBLES_PER_WEIGHT` marbles for each point of a kind's weight in
## `RoadClosure.KINDS` (a whole number each, held by `tests/test_closure_draw.gd`), the kinds the act
## has reached **but those a street offers** (`RoadClosure.offered_by_street()`: the fallen tree and the
## crane), which are no marbles: each is offered only on a street that fits it, at its own odds
## (`ClosurePlanner._pick_kind()`); the act's days draw from it in order, so no kind comes again before the act's marbles of
## it have run out, and it is filled again if the act draws more than it holds. `kinds_for()` is the
## day's own draw, taken after the marbles the act's earlier days drew (their counts). What the
## planner may do with it is its own.

## The share of the act's count a day keeps once the region wall (with its gatehouses) stands, rounded
## to the nearest street, a half up.
const GATEHOUSE_DAY_CLOSURE_SHARE := 0.5
## How many marbles one point of a kind's weight is.
const MARBLES_PER_WEIGHT := 5.0

## The number of streets `day` plans to close in a city built from `city_seed`.
static func count_on(day: int, city_seed: int) -> int:
	var act := Tuning.act_for_day(day)
	var span := Tuning.act_days(act)
	var planned := _planned(day)
	var walled := _walled(day)
	var peers: Array[int] = []
	for other in range(span.x, span.y + 1):
		if _planned(other) == planned and _walled(other) == walled:
			peers.append(other)
	# A gatehouse day closes fewer than the act's quota, so its pair trades up no further than that.
	var ceiling := Tuning.closures_for_day(day) - 1 if walled else planned + 1
	var bag := MarbleBag.new([], _count_marbles(planned, peers.size(), ceiling),
			hash("closure-count:%d:%d:%d:%s" % [city_seed, act, planned, walled]))
	bag.skip(maxi(0, peers.find(day)))
	return int(bag.draw())

## The kinds `day` may close its streets by: its `count_on()` marbles of its act's kind bag, after the
## marbles the act's earlier days took.
static func kinds_for(day: int, city_seed: int) -> Array[int]:
	var act := Tuning.act_for_day(day)
	var span := Tuning.act_days(act)
	var weights := {}
	for kind: int in RoadClosure.kinds_on(span.x):
		if not RoadClosure.offered_by_street(kind):
			weights[kind] = float(RoadClosure.KINDS[kind]["weight"])
	var bag := MarbleBag.new([], MarbleBag.in_proportion(weights, MARBLES_PER_WEIGHT),
			hash("closure-kinds:%d:%d" % [city_seed, act]))
	var before := 0
	for earlier in range(span.x, day):
		before += count_on(earlier, city_seed)
	bag.skip(before)
	var hand: Array[int] = []
	for i in count_on(day, city_seed):
		hand.append(int(bag.draw()))
	return hand

## What the day plans before the bag: the act's quota, thinned on a day the region wall stands.
static func _planned(day: int) -> int:
	var quota := Tuning.closures_for_day(day)
	if _walled(day):
		return roundi(quota * GATEHOUSE_DAY_CLOSURE_SHARE)
	return quota

## Whether the region wall, with its gatehouses, stands on `day`.
static func _walled(day: int) -> bool:
	return DaySpec.for_day(day).region_wall_stands()

## `days` marbles of `planned`, and where there are three or more, `planned` is two or more and the
## street more stays within `ceiling`, one street moved from a marble to another.
static func _count_marbles(planned: int, days: int, ceiling: int) -> Array:
	var marbles := []
	for i in days:
		marbles.append(planned)
	if planned >= 2 and days >= 3 and planned + 1 <= ceiling:
		marbles[0] = planned - 1
		marbles[1] = planned + 1
	return marbles
