class_name FrontDrawer
extends RefCounted
## What a building paints its front through: one call per picture on its front, told which canvas,
## which picture and where. `paint()` lays a picture of the front's grid (a wall cell, a window, a
## wall or roof edge, a ground-floor shop, a roof cell, the power station's cladding and clerestory
## band) with its top-left corner at a spot; `stand()` stands an overlay (a door, the civic portico,
## a fire-escape balcony, the power station's door, and its yard, which `Building` stands on a layer
## of its own under the stacks) on its foot; `hang()` hangs a poster's sheet. The city builds one over its atlas
## and hands it to every building it builds (`City._spawn_buildings()`); a building nobody handed
## one (a suite's, a developer's preview rig) makes its own over its own atlas when it first enters
## the tree.
##
## The building decides which picture its front shows where (a burnt parapet, a lit clerestory, a
## shuttered shop); this decides what a picture looks like on the canvas. Kept apart so each is
## tested apart: a test hands a building a drawer that records what it is told to paint instead of
## painting it, and checks the pictures the front was drawn with, without reading what the
## building holds. A sheet's picture is made by `PosterArt` and handed in whole, so this knows where
## a sheet hangs and nothing of what is on it.

var _atlas: AtlasLibrary

func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Paints `picture`, a region of the `buildings` atlas group, on `canvas` with its top-left corner
## at `at`, in `canvas`'s own space, tinted by `colour` (white for a picture drawn in its own
## colours).
func paint(canvas: CanvasItem, picture: StringName, at: Vector2, colour := Color.WHITE) -> void:
	canvas.draw_texture(_atlas.region(picture), at, colour)

## Paints the piece `source` of `picture`, in the picture's own px, as `paint()` paints all of it: a stretch of a
## pattern that is repeated, as a house's bricks and a roof's covering are.
func paint_part(canvas: CanvasItem, picture: StringName, source: Rect2, at: Vector2,
		colour := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(_atlas.region(picture), Rect2(at, source.size), source, colour)

## Hangs `sheet`, a poster as `PosterArt.texture_for()` makes it, on `canvas` with its top-left
## corner at `at`, in `canvas`'s own space and the sheet's own colours.
func hang(canvas: CanvasItem, sheet: Texture2D, at: Vector2) -> void:
	canvas.draw_texture(sheet, at)

## Stands `picture` on `canvas` with the middle of its bottom edge at `foot`, in `canvas`'s own
## space, mirrored about that foot when `mirrored` (`Sprites.draw_standing()`, the one place that
## mirrors).
func stand(canvas: CanvasItem, picture: StringName, foot: Vector2, mirrored := false) -> void:
	Sprites.draw_standing(canvas, _atlas.region(picture), foot, Vector2.ZERO, mirrored)
