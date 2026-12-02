class_name GlyphWarmUp
extends RefCounted
## Draws a string once, ahead of the label that will show it, so the label's first draw finds
## its glyphs in the font's cache.
##
## A font rasterizes a glyph, and uploads the page it lands on, the first time a size and an outline
## ask for it, in whichever draw that is. When that draw is a physics step's flush it is a hitch in
## the middle of play: a mark's touch puts its long message on the screen at size 38 and the task's
## line at size 12, and a window spends 6 to 10 ms rasterizing them. Drawn here at the dawn, the same
## string costs the same once, before the clock runs, and the touch's draw is a lookup.
##
## **The cache is keyed on font, size, outline and oversampling, so a caller hands what its label
## draws with**, read off the label's theme and viewport; a string drawn at another size warms
## nothing for it. The warm-up
## fetches no font and no size itself. A string is drawn once per key: a retried day, or two marks
## with one line, cost nothing the second time.

var _canvas: ScratchCanvas
## The (font, size, outline, oversampling, text) of every draw already made.
var _drawn := {}

func _init(canvas: ScratchCanvas) -> void:
	_canvas = canvas

## Draws `text` through `font` at `font_size` with an outline `outline_size` wide (0 for none), at
## `oversampling`, unless that very draw has been made, or `text` is empty.
func draw_once(font: Font, text: String, font_size: int, outline_size: int,
		oversampling: float) -> void:
	if text == "" or font == null:
		return
	var key := [font.get_instance_id(), font_size, outline_size, oversampling, text]
	if _drawn.has(key):
		return
	_drawn[key] = true
	var item := _canvas.open()
	_canvas.write(item, font, text, font_size, outline_size, oversampling)
	_canvas.close(item)
