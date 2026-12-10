class_name CarEntryHold
extends RefCounted
## Whether the crowd's cars are being let back into the city: while held, a car that would be
## recycled (re-entered at the edge of the crowd's box, out of view) is parked instead
## (`Crowd`), so no car arrives from outside the box. One object shared by the crowd and every
## agent it makes, since an agent recycles itself and asks for itself (`LaneMover._recycle()`),
## the way it shares the day's `TrafficIndex`. Not held until the crowd says so.
##
## **A hold is the whole city's or one patch's.** The whole city's (`hold()`) keeps every new car
## out. A patch's (`hold_in()`) keeps the cars out of one rectangle only: a car that is out of
## sight inside it is parked, wherever it came from, and the rest of the city's cars drive on and
## re-enter as they do in play (`Crowd.hold_new_cars_in()`). The whole city's hold covers the patch's.

var _held := false
var _patch := Rect2()

## Holds new cars.
func hold() -> void:
	_held = true
	_patch = Rect2()

## Holds the cars of `patch`, a rectangle in world pixels, and no others.
func hold_in(patch: Rect2) -> void:
	_patch = patch

## Lets cars in again, everywhere.
func release() -> void:
	_held = false
	_patch = Rect2()

## Whether new cars are held in the whole city.
func holds() -> bool:
	return _held

## Whether one patch is held (`hold_in()`) and the whole city is not.
func holds_a_patch() -> bool:
	return not _held and _patch.has_area()

## Whether a car standing at `at` is in the held patch.
func covers(at: Vector2) -> bool:
	return holds_a_patch() and _patch.has_point(at)
