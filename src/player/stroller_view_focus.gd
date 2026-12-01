class_name StrollerViewFocus
extends ViewFocus
## The game's view focus (`ViewFocus`): the place her camera held on the tick, and the margin the drawn
## camera can stand off it, which `Stroller` keeps (`Stroller.view_place_of_the_tick()`,
## `Stroller.view_margin_of_the_tick()`). Not the drawn camera's place, which every drawn frame
## overwrites with a value between two ticks by the frame's wall-clock timing.

var _player: Stroller

func _init(player: Stroller) -> void:
	_player = player

## Overrides ViewFocus.where.
func where() -> Vector2:
	return _player.view_place_of_the_tick()

## Overrides ViewFocus.margin.
func margin() -> float:
	return _player.view_margin_of_the_tick()
