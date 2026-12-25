class_name MarkNode
extends Node2D
## **The caret over a thing, on a node of its own**, a child at the thing's origin, for where the thing's own
## canvas cannot hold it: over a figure drawn in parts (`FigureLook`), and over what of the world's frame stands
## over the thing (`Overhangs`), on the warning layer (`lift()`). What draws the caret hands it `draws`, called
## with this node to draw on; once its owner is freed it draws nothing.

var _draws: Callable

func _init(draws: Callable) -> void:
	_draws = draws
	name = "Mark"

## Draws it over everything on the warning layer while `over`, and as a part of its parent otherwise.
func lift(over: bool) -> void:
	if over:
		DrawLayer.draw_on(self, DrawLayer.Layer.WARNING)
	else:
		DrawLayer.draw_with_parent(self)

func _draw() -> void:
	if _draws.is_valid():
		_draws.call(self)
