class_name LocationOffer
extends SteppedWork
## **An offer of a row at a location, under way or answered** (`LocationGround.begin_offer()`): the
## event the row would be there, or none where it fits nowhere or the day's rules leave it invalid
## (`plan()`, once `is_done()`). It is the one question a draw puts to the judge, so it is where a
## draw can stop between two questions (`MarbleDrawJob`); `LocationGround.offer()` is one finished
## in a call.
##
## This class is an offer **answered already** (`answered()`): a stand-in ground's, and the judge's
## own quick answers, with no step to take. An offer that takes steps extends it and overrides
## `advance()` and `is_done()` (the day's judge's, `RuledLocationGround`: one tile's judging a
## step). Model: no node.

var _plan: EventPlan = null

## An offer whose answer is `plan` (null for none) already.
static func answered(plan: EventPlan) -> LocationOffer:
	var offer := LocationOffer.new()
	offer._plan = plan
	return offer

## Overrides SteppedWork.advance.
func advance() -> void:
	pass

## Overrides SteppedWork.is_done.
func is_done() -> bool:
	return true

## The event the row would be at the location, null for none. Only once the offer is done.
func plan() -> EventPlan:
	assert(is_done(), "LocationOffer.plan(): the offer is not done")
	return _plan
