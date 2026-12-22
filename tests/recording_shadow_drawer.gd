extends ShadowDrawer
## A shadow drawer that records the tiles each shadow chunk is told to draw, and the patch each
## building does, instead of drawing them, handed to the shadows through
## `BuildingShadows.draw_through()` and to a building through `Building.stand_in_the_light()` the way
## the city hands the real one. A check reads which tiles a chunk shades off this, without reading
## what the shadows hold; which tiles are shaded, and which chunk draws each, is the shadows' to
## decide, and what a shaded tile looks like is the real drawer's.

## Every chunk drawn, in order: `{"canvas", "full", "triangles", "fallen"}`, the canvas being the
## chunk's own, the two lists copies of the tiles it was told to draw and `fallen` the patch that fell
## there from the roofs.
var draws: Array[Dictionary] = []
## Every patch a building drew, in order: `{"canvas", "area"}`.
var shades: Array[Dictionary] = []

## Overrides ShadowDrawer.draw.
func draw(canvas: CanvasItem, tiles: BuildingShadows.Tiles, _grid: TileGrid) -> void:
	draws.append({"canvas": canvas, "full": tiles.full.duplicate(),
		"triangles": tiles.triangles.duplicate(), "fallen": tiles.fallen})

## Overrides ShadowDrawer.shade.
func shade(canvas: CanvasItem, area: ShadeArea) -> void:
	shades.append({"canvas": canvas, "area": area})

## What every chunk still standing shades now: the last draw of each canvas its owner has not
## freed, in the order each was first drawn. A chunk is drawn through one call per pass, so its
## last call is what it shows.
func shown() -> Array[Dictionary]:
	var last := {}
	var order: Array[CanvasItem] = []
	for entry in draws:
		if not is_instance_valid(entry.canvas):
			continue
		if not last.has(entry.canvas):
			order.append(entry.canvas)
		last[entry.canvas] = entry
	var all: Array[Dictionary] = []
	for canvas in order:
		all.append(last[canvas])
	return all
