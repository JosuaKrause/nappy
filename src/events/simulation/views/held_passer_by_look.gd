class_name HeldPasserByLook
extends RefCounted
## **The passer-by a man holds, drawn beside him** while he walks them back to the van's door
## (`EventInstance.is_holding_someone()`): the walker the crowd gave up, in the coat it wore
## (`EventInstance.held_coat()`), in the frame of its stride his own is in, either under him or over him
## (`is_under_the_man()`). It draws the passer-by and nothing of the man: his gripping pictures are his
## own look's (`PursuerLook`), which asks this one where they stand and in what order to draw the pair.
##
## **Where they stand is walked to, never jumped to.** On the frame the crowd gives the walker up they are
## drawn where the walker stood (`EventInstance.where_the_held_stood()`), so nothing moves on that frame
## but the man, and from there the offset comes to the place the view the man is drawn in says
## (`EventPictures.HELD_AT_BY_VIEW`) by the ground he covers, `EASE_PER_PX` of a pixel for every pixel he
## walks, which is also what carries it from one view's place to the next's where he turns. No clock: a
## man who stands still leaves it where it is. The offset is drawn in whole pixels, which is also what
## `follow()` answers and the redraw key names (`EventLook._picture_key()`), so a frame that draws it
## somewhere else asks for a draw.
##
## Handed the event it belongs to and the drawer it paints through. The one thing it keeps is the offset it
## has come to and where the man stood when it last moved, since the offset is the history of the walk.

## How far the offset moves toward its place for each pixel the man covers: less than the man's own step, so
## that the passer-by never moves more than the man does and a pixel, whichever way it is easing.
const EASE_PER_PX := 0.3

## The event whose man holds the passer-by, asked who is held, in what coat and where the walker stood.
var _event: EventInstance

## What the pictures are painted through.
var _drawer: EventDrawer

## Where their feet stand from the man's now, before it is rounded to whole pixels.
var _at := Vector2.ZERO

## Where the man stood when `_at` last moved, and whether he has held anyone since it was set.
var _man_was := Vector2.ZERO
var _holds := false

func _init(owner: EventInstance, drawer: EventDrawer) -> void:
	_event = owner
	_drawer = drawer

## Whether the passer-by is drawn before the man, so that he stands over them: unless their feet stand
## lower on the screen than his, where they are the nearer to the viewer. It reads where they are drawn now
## (`at`, from `follow()`), not the view's place they are walking to, so the order is true of every frame
## of the walk. Level with him (`at.y` zero) he is on top, which is also the side view's place.
func is_under_the_man(at: Vector2) -> bool:
	return at.y <= 0.0

## **Where their feet stand from the man's now**, in whole pixels, in `view` drawn `mirrored`: where the walker
## stood on the frame he took hold, and from then on that offset walked toward the view's place by the ground
## he has covered since this was last asked (a man who has not moved moves nothing, so asking twice in one
## frame agrees). Zero while he holds nobody, and the offset starts again the next time he holds one.
func follow(view: String, mirrored: bool) -> Vector2:
	if not _event.is_holding_someone():
		_holds = false
		return Vector2.ZERO
	var man := _event.global_position
	if not _holds:
		_holds = true
		_at = _event.where_the_held_stood()
	else:
		_at = _at.move_toward(EventPictures.held_feet(view, mirrored),
				man.distance_to(_man_was) * EASE_PER_PX)
	_man_was = man
	return _at.round()

## Draws the passer-by on `canvas` with their feet at `at` (`follow()`) in `view`, mirrored when the man is,
## in the frame of the stride `stepping` says: the coat layer tinted by the coat they wore, the trim above it
## as it is.
func draw(canvas: CanvasItem, at: Vector2, view: String, mirrored: bool, stepping: bool) -> void:
	var body: Dictionary = EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B if stepping \
			else EventPictures.HELD_PASSER_BY_BODY_BY_VIEW
	var trim: Dictionary = EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B if stepping \
			else EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW
	_drawer.stand(canvas, str(body[view]), at, Vector2.ZERO, mirrored, _event.held_coat())
	_drawer.stand(canvas, str(trim[view]), at, Vector2.ZERO, mirrored)
