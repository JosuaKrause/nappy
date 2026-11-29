class_name OfferJob
extends RefCounted
## **One offer of a row at a location, made a piece at a time**: what `LocationGround.begin_offer()`
## answers, worked at by `advance()` until it is done, so a caller that holds a time budget
## (`MarbleDraw`) asks for no more than one piece before it looks at the clock. The answer is what
## `LocationGround.offer()` answers. Model: no node. Every method is to be overridden.

## **Does one more piece of the offer's work.** Answers whether the offer is done.
func advance() -> bool:
	assert(false, "OfferJob.advance() is overridden by every implementation")
	return true

## **The event the row would be at the location**, null where it fits nowhere there; the offer is
## done before it is asked.
func plan() -> EventPlan:
	assert(false, "OfferJob.plan() is overridden by every implementation")
	return null
