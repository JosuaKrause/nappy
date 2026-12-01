class_name SteppedWork
extends RefCounted
## **Work a caller takes a step of, asks whether it is over, and finishes**: one unit's draw
## (`MarbleDrawJob`) and an offer of a row at a location (`LocationOffer`) are two. A step is the
## least work the implementation can stop after, and **the whole is the stepped work finished in one
## call** (`finish()`), so there is one implementation of each piece of work and "whole" is a way of
## running it: that stepping returns to the caller between two steps and changes nothing is the claim
## its suites hold. Making one does no judging. Model: no node. Every method but `finish()` is to be
## overridden.

## Does the least work it can stop after. Nothing on work that is done.
func advance() -> void:
	assert(false, "SteppedWork.advance() is overridden by every implementation")

## Whether the work is over.
func is_done() -> bool:
	assert(false, "SteppedWork.is_done() is overridden by every implementation")
	return true

## **Takes every step that is left**: `advance()` until `is_done()`, written once, here.
func finish() -> void:
	while not is_done():
		advance()
