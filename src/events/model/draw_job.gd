class_name DrawJob
extends RefCounted
## **One unit's draw that is made over several ticks**, each `step()` spending at most a time budget
## (plus the one piece of work in hand), until it is done: what a caller gets of `MarbleDraw.begin()`
## and hands to whatever schedules the work (`UnitDraw`). A job answers what its draw placed once
## it is done, and is exactly what the draw would have answered made in one go. Model: no node.
## Every method is to be overridden.

## **Works on the draw until it is done or `budget_usec` microseconds have passed**, whichever
## comes first, at least one piece of work either way. Answers whether it is done.
func step(_budget_usec: int) -> bool:
	assert(false, "DrawJob.step() is overridden by every implementation")
	return true

## **Works on the draw until it is done.** Answers what it placed, in the order drawn.
func finish() -> Array[EventPlan]:
	assert(false, "DrawJob.finish() is overridden by every implementation")
	var none: Array[EventPlan] = []
	return none

## What the draw placed, in the order drawn; empty until it is done.
func placed() -> Array[EventPlan]:
	assert(false, "DrawJob.placed() is overridden by every implementation")
	var none: Array[EventPlan] = []
	return none
