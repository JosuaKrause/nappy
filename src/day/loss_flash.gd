class_name LossFlash
extends CanvasLayer
## The one flash a lost day opens with (`LossHold`), the "oh no": a white rectangle over the whole
## screen, the HUD included, that fades out. A plain `ColorRect` with an alpha and no shader, so
## every renderer draws it the same, the Web build's included. It is shown once and never repeats,
## so it is no strobe.

func _init() -> void:
	name = "LossFlash"
	# Over the HUD (1) and the day summary (10), under the pause screen (90).
	layer = 20
	var cover := ColorRect.new()
	cover.name = "Cover"
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.color = Color(1.0, 1.0, 1.0, 0.0)
	add_child(cover)

## The flash's opacity, 0 for none.
func show_at(opacity: float) -> void:
	var cover := get_child(0) as ColorRect
	cover.color.a = clampf(opacity, 0.0, 1.0)
