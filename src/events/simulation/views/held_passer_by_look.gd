class_name HeldPasserByLook
extends RefCounted
## **The passer-by a man holds, drawn beside him** while he walks them back to the van's door
## (`EventInstance.is_holding_someone()`): the walker the crowd gave up, in the coat it wore
## (`EventInstance.held_coat()`), standing where `EventPictures.HELD_AT_BY_VIEW` says in the view the man
## is drawn in, in the frame of its stride his own is in, and either under him or over him
## (`is_under_the_man()`). It draws the passer-by and nothing of the man: his gripping pictures are his
## own look's (`PursuerLook`), which asks this one when to draw the pair and in what order.
##
## Handed the event it belongs to and the drawer it paints through, and holding nothing of its own: every
## answer is read off the event on the frame it is asked, so there is no state for the redraw key to miss
## beyond what `EventLook._picture_key()` already names (the view, the stride, whether he holds anyone).
## The figure is a picture of the passer-by in the one place it is ever seen, so it has no behaviour of
## its own: the crowd gave the walker up (`PassersBy`) and nothing here moves it.

## The event whose man holds the passer-by, asked who is held and in what coat.
var _event: EventInstance

## What the pictures are painted through.
var _drawer: EventDrawer

func _init(owner: EventInstance, drawer: EventDrawer) -> void:
	_event = owner
	_drawer = drawer

## Whether the passer-by is drawn before the man, so that he stands over them: in every view but the two
## where they are nearer the viewer (`EventPictures.HELD_OVER_THE_MAN`).
func is_under_the_man(view: String) -> bool:
	return not EventPictures.HELD_OVER_THE_MAN.has(view)

## Where their feet stand from the man's in `view` drawn `mirrored`.
func feet_in(view: String, mirrored: bool) -> Vector2:
	return EventPictures.held_feet(view, mirrored)

## Draws the passer-by on `canvas` in `view`, mirrored when the man is, in the frame of the stride
## `stepping` says: the coat layer tinted by the coat they wore, the trim above it as it is.
func draw(canvas: CanvasItem, view: String, mirrored: bool, stepping: bool) -> void:
	var at := feet_in(view, mirrored)
	var body: Dictionary = EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B if stepping \
			else EventPictures.HELD_PASSER_BY_BODY_BY_VIEW
	var trim: Dictionary = EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B if stepping \
			else EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW
	_drawer.stand(canvas, str(body[view]), at, Vector2.ZERO, mirrored, _event.held_coat())
	_drawer.stand(canvas, str(trim[view]), at, Vector2.ZERO, mirrored)
