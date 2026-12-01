class_name LocationOffer
extends SteppedWork
## **An offer of a row at a location, under way or answered** (`LocationGround.begin_offer()`): the
## event the row would be there, or none where it fits nowhere or the day's rules leave it invalid
## (`plan()`, once `is_done()`). It is the one question a draw puts to the judge, so it is where a
## draw can stop between two questions (`MarbleDrawJob`); `LocationGround.offer()` is one finished
## in a call.
##
## Two ways to have one, both configurations of this class: **answered already**
## (`answered()`: a stand-in ground's, and the judge's own quick answers), and **answered in one step**
## (`in_one_step()`: the work is done by the first `advance()`, which is what the day's own judge
## does). Model: no node.

var _plan: EventPlan = null
## What answers the offer in its one step; invalid where the offer is answered already.
var _work := Callable()
var _done := true

## An offer whose answer is `plan` (null for none) already.
static func answered(plan: EventPlan) -> LocationOffer:
	var offer := LocationOffer.new()
	offer._plan = plan
	return offer

## An offer answered by `work`, `() -> EventPlan`, called once, by the first `advance()`.
static func in_one_step(work: Callable) -> LocationOffer:
	var offer := LocationOffer.new()
	offer._work = work
	offer._done = false
	return offer

## Overrides SteppedWork.advance.
func advance() -> void:
	if _done:
		return
	_plan = _work.call()
	_work = Callable()
	_done = true

## Overrides SteppedWork.is_done.
func is_done() -> bool:
	return _done

## The event the row would be at the location, null for none. Only once the offer is done.
func plan() -> EventPlan:
	assert(_done, "LocationOffer.plan(): the offer is not done")
	return _plan
