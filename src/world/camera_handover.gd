class_name CameraHandover
extends RefCounted
## **How a camera that holds the view goes**, so the camera the view goes to takes it over whole.
## Every place that frees such a camera (the boot's, day 1's opening shot's, the loss beat's) goes
## through here.
##
## Freeing the viewport's current `Camera2D` makes the engine pick another enabled one and only point
## the viewport at it. A camera that lost the view had stopped processing under physics
## interpolation, and the pick does not start it again, so its picture moves only when something else
## redraws it and stands still while she walks on. `make_current()` on the pick is what starts it.

## Frees `gone` at once and hands the view on to the camera the engine picks for it (hers, wherever
## no developer's camera stands beside it), processing again. A `gone` that did not hold the view is
## freed and the view stays where it is.
static func retire(gone: Camera2D) -> void:
	var viewport := gone.get_viewport()
	gone.free()
	var next: Camera2D = viewport.get_camera_2d() if viewport else null
	if next:
		next.make_current()
