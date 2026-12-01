class_name FakeViewFocus
extends ViewFocus
## A stand-in for the view's focus source (`ViewFocus`) that answers a point a check sets, handed to
## `EventManager.use_view_focus()` so a check that ticks the manager decides what she can see from
## where the check wants. A helper, not a suite: the runner loads only `test_*.gd`.

var _at: Vector2

func _init(at := Vector2.ZERO) -> void:
	_at = at

## Sets where the view is centred from the next ask on.
func move_to(at: Vector2) -> void:
	_at = at

## Overrides ViewFocus.where.
func where() -> Vector2:
	return _at
