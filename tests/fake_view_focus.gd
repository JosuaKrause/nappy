class_name FakeViewFocus
extends ViewFocus
## A stand-in for the view's focus source (`ViewFocus`) that answers a place and a margin a check
## sets, handed to `EventManager.use_view_focus()` so a check that ticks the manager decides what she
## can see from where the check wants. A helper, not a suite: the runner loads only `test_*.gd`.

var _at: Vector2
var _margin := 0.0

func _init(at := Vector2.ZERO, margin := 0.0) -> void:
	_at = at
	_margin = margin

## Sets where the view is centred, and how far the picture can stand off it, from the next ask on.
func move_to(at: Vector2, margin := 0.0) -> void:
	_at = at
	_margin = margin

## Overrides ViewFocus.where.
func where() -> Vector2:
	return _at

## Overrides ViewFocus.margin.
func margin() -> float:
	return _margin
