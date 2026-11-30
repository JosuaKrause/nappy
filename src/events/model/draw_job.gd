class_name DrawJob
extends RefCounted
## **One unit's draw that is made over several ticks**, each `step()` doing a fixed number of candidate
## tiles of work, until it is done: what a caller gets of `MarbleDraw.begin()`
## and hands to whatever schedules the work (`UnitDraw`). A job answers what its draw placed once
## it is done, and is exactly what the draw would have answered made in one go. Model: no node.
## Every method is to be overridden.

## **Does the draw's work until `tiles` candidate tiles of the judge's offers have been asked, at
## least one**, or until it is done where that comes first; the pieces of work that ask no tile (a
## question of the bag) cost none, since they cost next to nothing. The count is the budget, never
## the clock, so which work a tick does is the same on every machine. Answers whether it is done.
func step(_tiles: int) -> bool:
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
