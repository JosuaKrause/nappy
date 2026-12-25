class_name FrontDrawer
extends RefCounted
## What a building paints its front through: one call per picture on its front, told which canvas,
## which picture and where. `paint()` lays a picture of the front's grid (a wall cell, a window, a
## wall or roof edge, a ground-floor shop, a roof cell, the power station's cladding and clerestory
## band) with its top-left corner at a spot, `paint_top()` its top alone and `paint_across()` part of its
## width; `stand()` stands an overlay (a door, the civic portico, a fire-escape balcony, the power station's
## door, and its yard, which `Building` stands on a layer of its own under the stacks) on its foot; `hang()` hangs a poster's sheet. The city builds one over its atlas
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

## Paints the top `height` px of `picture` on `canvas` as `paint()` paints all of it: a roof cell that is
## there only in part, as where a roof reaches a little over the sidewalk behind its building.
func paint_top(canvas: CanvasItem, picture: StringName, at: Vector2, height: float,
		colour := Color.WHITE) -> void:
	var region := _atlas.region(picture)
	var size := Vector2(region.get_width(), minf(height, region.get_height()))
	canvas.draw_texture_rect_region(region, Rect2(at, size), Rect2(Vector2.ZERO, size), colour)

## Paints what lies from `across.x` to `across.y` px of `picture`'s width on `canvas`, where `paint()` would lay
## it with the whole picture's corner at `at`: a lip along the part of a cell that is an edge.
func paint_across(canvas: CanvasItem, picture: StringName, at: Vector2, across: Vector2,
		colour := Color.WHITE) -> void:
	var region := _atlas.region(picture)
	var part := Rect2(across.x, 0.0, across.y - across.x, region.get_height())
	canvas.draw_texture_rect_region(region, Rect2(at + part.position, part.size), part, colour)

## Stands `picture` on `canvas` with the middle of its bottom edge at `foot`, in `canvas`'s own
## space, mirrored about that foot when `mirrored` (`Sprites.draw_standing()`, the one place that
## mirrors).
func stand(canvas: CanvasItem, picture: StringName, foot: Vector2, mirrored := false) -> void:
	Sprites.draw_standing(canvas, _atlas.region(picture), foot, Vector2.ZERO, mirrored)

## Lays one part of a house's front (`HouseFront.laid()`) on `canvas`, the front's foot at `foot` in
## `canvas`'s own space: the piece of its picture that shows, in its color.
func lay(canvas: CanvasItem, laid: HouseFront.Laid, foot: Vector2) -> void:
	var region := _atlas.region(laid.part().picture())
	var piece := laid.piece(region.get_size())
	if piece.has_area():
		var corner := foot + laid.at() - laid.part().ground_point() + piece.position
		canvas.draw_texture_rect_region(region, Rect2(corner, piece.size), piece, laid.color())

## Lays `piece` of what moves behind a window on `canvas`, over the window whose picture has its top left corner at
## `corner` in `canvas`'s own space.
func lay_in_a_window(canvas: CanvasItem, piece: RoomMoves.Piece, corner: Vector2) -> void:
	var region := _atlas.region(piece.picture())
	var part := piece.part() if piece.part().has_area() else Rect2(Vector2.ZERO, region.get_size())
	canvas.draw_texture_rect_region(region, Rect2(corner + piece.corner(), part.size), part)
