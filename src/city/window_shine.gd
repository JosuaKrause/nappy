class_name WindowShine
extends Node2D
## **The lit glass of some windows, laid so that the day's light does not dim it**, as `LampShine` lays a lamp's glass:
## a child of what draws the windows themselves, a building's front or one window something moves behind, unshaded, so the
## city's one light of the day leaves its color as the picture has it, and as strong as `WindowGlass.strength()`. It
## lays no light on the ground. What it shows is handed to it (`lay()`) by whoever draws what lies under it.

var _panes: Array[WindowGlass.Pane] = []
var _from := Vector2.ZERO

func _init(strength: float) -> void:
	name = "WindowShine"
	material = LampShine.laid_material()
	modulate = Color(1.0, 1.0, 1.0, strength)

## Shows `panes`, measured from `origin` in the parent's own space, in place of what it showed before.
func lay(panes: Array[WindowGlass.Pane], origin := Vector2.ZERO) -> void:
	if panes.is_empty() and _panes.is_empty():
		return
	_panes = panes
	_from = origin
	queue_redraw()

func _draw() -> void:
	for pane in _panes:
		draw_texture(pane.picture(), _from + pane.corner())
