class_name ScratchCanvas
extends RefCounted
## A canvas item that exists for one string: opened, the string drawn into it through a font, and
## freed at once. It is the rendering server's side of `GlyphWarmUp`, so that the warm-up's own
## rule (what is drawn, how often) is held apart from the engine calls and a suite hands the warm-up
## a canvas that writes down what it is asked.
##
## An item drawn into is never attached to a canvas, so nothing it holds is ever rendered; what
## stays is what drawing a string leaves in the font: the glyphs rasterized and their texture
## pages uploaded.

## The engine's own default justification of a string, which a draw with an oversampling has to
## restate since the parameters before it have no way to be skipped.
const _JUSTIFICATION := TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND

## A new canvas item to draw into.
func open() -> RID:
	return RenderingServer.canvas_item_create()

## Draws `text` into `item` through `font` at `font_size`, filled and then, when `outline_size` is
## above 0, outlined that wide: the two draws a label with an outline makes. `oversampling` is the
## factor the label's viewport scales its glyphs by: a bare item belongs to no viewport, so it
## would rasterize the glyphs at 1.0, which a window scaled up from the design size (the
## project stretches its canvas) never draws with.
func write(item: RID, font: Font, text: String, font_size: int, outline_size: int,
		oversampling: float) -> void:
	font.draw_string(item, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size,
			Color.WHITE, _JUSTIFICATION, TextServer.DIRECTION_AUTO,
			TextServer.ORIENTATION_HORIZONTAL, oversampling)
	if outline_size > 0:
		font.draw_string_outline(item, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				font_size, outline_size, Color.WHITE, _JUSTIFICATION, TextServer.DIRECTION_AUTO,
				TextServer.ORIENTATION_HORIZONTAL, oversampling)

## Frees `item` and what was drawn into it.
func close(item: RID) -> void:
	RenderingServer.free_rid(item)
