class_name LossReason
extends CanvasLayer
## The loss's sentence, on screen while the beat runs (`LossHold`), so a scene the picture does not
## explain still is. **It stands exactly where the day-over screen puts the same sentence, in its
## size, colour and line breaks** (`DaySummary.echo_the_title()` builds it from the screen's own
## layout), so that when the screen comes up the words do not move. It keeps its colour like the HUD
## and carries a dark outline, which the screen's dark backdrop makes unnecessary there, so the
## white reads over any ground. Hidden until `LossHold` shows it after the flash.

## The outline that keeps the words readable over any ground, in px.
const OUTLINE := 8

var _bottom := 0.0

## A layer that says `sentence` in `rect` (the screen's own place for it), at `font_size` and `colour`.
func _init(sentence: String = "", rect := Rect2(), font_size := 40, colour := Color.WHITE) -> void:
	name = "LossReason"
	_bottom = rect.end.y
	# Over the HUD (1), under the flash (20): the day summary (10) comes up only after this is gone.
	layer = 2
	visible = false
	var label := Label.new()
	label.name = "Sentence"
	label.text = sentence
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# As the screen's title label wraps a line longer than its column.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", OUTLINE)
	label.position = rect.position
	label.size = rect.size
	add_child(label)

## The row of the 1280x720 design box the sentence ends at, in px: what the beat keeps her clear of
## when no one thing is framed (`LossHold.hold_on_her()`).
func bottom() -> float:
	return _bottom
