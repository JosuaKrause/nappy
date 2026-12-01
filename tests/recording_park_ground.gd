class_name RecordingParkGround
extends ParkCordonGround
## A `ParkCordonGround` that writes down each ask made of it, for the suites that hold what asks it
## and with what: the rect of the park and the obstruction, in the order they came.

## The park rects asked, one per ask.
var rects: Array[Rect2i] = []
## The obstructions asked under, one per ask.
var obstructions: Array[Dictionary] = []

## Overrides ParkCordonGround.outside.
func outside(rect: Rect2i, blocked: Dictionary) -> PackedInt32Array:
	rects.append(rect)
	obstructions.append(blocked.duplicate())
	return super.outside(rect, blocked)
