class_name SceneryDrawer
extends RefCounted
## What a retained batch of scenery pictures (`SceneryLayer`) and the street's flat decals
## (`CityDecals`) lay their pictures through: one `draw()` call per picture, told which canvas,
## which texture, the rectangle it fills and the part of the texture drawn into it. The city builds
## one and hands it to its decals (`CityDecals.drawer`), to every closure piece
## (`ClosureMarker.draw_through()`), to each of the park's people (`ParkFigure.dress()`), and through
## its roof drawer (`RoofDrawer`) to every vent's turning rotor; an event's drawer (`EventDrawer`) holds one of its
## own and hands it to the scenery of every crash and burst main it builds (`EventScenery.draw_through()`).
## Each owner hands it on to the layers it makes (`SceneryLayer.drawer`).
##
## The splash at the sea wall's foot is filled through it as well (`SeaWallSplash`, `fill()`).
##
## The layer decides which texture stands where and when (the alternate frame of a rotor or a
## splash, a slice's part of a wide scene, a chunk's litter and tree beds); this decides how a
## texture is laid on the canvas. Kept apart so each is tested apart: a test hands an owner a drawer
## that records what it is told to lay instead of laying it, and checks the textures a layer stood,
## without reading what the layer holds. It holds nothing, so one serves every layer, and a draw
## makes no allocation of its own.

## Lays `texture` on `canvas` into `rect`, in `canvas`'s own space. `source`, when it has an area,
## is the part of the texture drawn into `rect`, in the texture's own pixels; an empty rect draws the
## whole texture. `tint` multiplies the texture's colours (white leaves them), for a picture the
## street draws in a colour of its own (a crowd body's coat or paint).
##
## `quarter_turns` turns the picture clockwise by that many quarter turns about the middle of
## `rect`, which is the rectangle the turned picture fills on the canvas (an odd turn lays the
## texture with its width and height swapped, into the same rectangle). Only the thought bubble's
## arrows are turned, so that the four ways an arrow points are one picture. **A turned draw leaves the
## canvas transform at identity**, not at whatever the caller had set (`draw_set_transform` replaces
## it), so a caller with a transform of its own sets it again after a turned picture.
func draw(canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2,
		tint := Color.WHITE, quarter_turns := 0) -> void:
	var turns := posmod(quarter_turns, 4)
	if turns == 0:
		_lay(canvas, texture, rect, source, tint)
		return
	var size := rect.size if turns % 2 == 0 else Vector2(rect.size.y, rect.size.x)
	canvas.draw_set_transform(rect.get_center(), turns * PI * 0.5, Vector2.ONE)
	_lay(canvas, texture, Rect2(-size * 0.5, size), source, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Fills `rect` of `canvas`, in `canvas`'s own space, with `color`: a strip whose picture is the canvas's own
## shader's.
func fill(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	canvas.draw_rect(rect, color)

func _lay(canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2, tint: Color) -> void:
	if source.has_area():
		canvas.draw_texture_rect_region(texture, rect, source, tint)
	else:
		canvas.draw_texture_rect(texture, rect, false, tint)
