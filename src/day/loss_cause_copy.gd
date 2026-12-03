class_name LossCauseCopy
extends CanvasLayer
## **The cause's own picture, drawn in colour over the grey world** (`LossHold`): the owner's body
## redrawn through its halo (`EntityHalo.draw_owner_on()`, the drawing the rim is traced from) at
## the cause's place, on a layer that follows the camera and stands over the drain
## (`LossDrain`) and under the HUD, so the cause is the one thing on screen that keeps its colour.
## It is the thing itself, never a ring, disc or tint around it.

var _picture := Node2D.new()

func _init(halo: EntityHalo, at: Vector2) -> void:
	name = "LossCauseCopy"
	# The same layer as the drain, after it in the tree, so it draws over it and under the HUD.
	layer = 0
	follow_viewport_enabled = true
	_picture.name = "Picture"
	_picture.position = at
	_picture.draw.connect(func() -> void: halo.draw_owner_on(_picture))
	add_child(_picture)
	_picture.queue_redraw()
