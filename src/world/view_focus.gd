class_name ViewFocus
extends RefCounted
## Where the decisions about what she can see look from: the one question the day's events ask about
## the centre of her view (`EventManager._look_through_the_camera()`, which tells `VisibleView`), so
## that the decisions follow the source the implementation names and the events know nothing of her
## camera. The game's answer is the place her camera held right after its own physics step, with the
## margin the drawn camera can stand off it (`StrollerViewFocus`); a check hands one that answers a
## place and a margin it sets (`tests/fake_view_focus.gd`).
##
## **Asked once a tick**, at the top of the events' tick. This base answers the map's corner and an
## exact view: an implementation overrides `where()` and, where a picture is drawn off the place it
## answers, `margin()`. Handed in by `EventManager.use_view_focus()`.

## Where the view is centred now, in world pixels.
func where() -> Vector2:
	return Vector2.ZERO

## How far the picture can be drawn from `where()`, per side, in world pixels (`VisibleView.margin_after()`):
## what a thing is placed out of sight beyond. Nothing for a view that is the picture's own.
func margin() -> float:
	return 0.0
