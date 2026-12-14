class_name ShadowDrawer
extends RefCounted
## What the shadows the buildings cast are drawn through: one `draw()` call per shadow chunk on the
## street each time the chunk is drawn (`BuildingShadows`), told which canvas and which tiles it
## shades, and one `shade()` call per roof with a shadow on it each time its building is drawn
## (`Building`). The city builds one and hands it to both before it builds.
##
## The shadows decide what is shaded, from the buildings' footprints and from what stands on their
## roofs; this decides what shade looks like on the canvas: a whole tile, its corner triangle or a
## patch of any shape (`ShadeArea`), all in the one flat dark. Kept apart so each is tested apart: a
## test hands the shadows a drawer that records what it is told to draw instead of drawing it, and
## checks it against the footprints, without reading what the shadows hold.

const TILE := BuildingShadows.TILE

## Draws `tiles` on `canvas`, in world coordinates (every chunk sits at the origin): each full tile
## whole, each corner triangle as the half of its tile on the building's side of the cut from
## its north-east corner to its south-west corner, and what falls from the roofs.
func draw(canvas: CanvasItem, tiles: BuildingShadows.Tiles) -> void:
	for tile in tiles.full:
		canvas.draw_rect(Rect2(Vector2(tile) * TILE, Vector2.ONE * TILE), _dark())
	for tile in tiles.triangles:
		canvas.draw_colored_polygon(corner_of_tile(tile), _dark())
	shade(canvas, tiles.fallen)

## Fills `area` on `canvas`, in `canvas`'s own space, in one command.
func shade(canvas: CanvasItem, area: ShadeArea) -> void:
	var points := area.triangles()
	if points.is_empty():
		return
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size():
		order[i] = i
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points,
			PackedColorArray([_dark()]))

## The whole of `tile`, as a polygon in world coordinates.
static func full_tile(tile: Vector2i) -> PackedVector2Array:
	return ShadeArea.corners(Rect2(Vector2(tile) * TILE, Vector2.ONE * TILE))

## The shaded half of a corner `tile`, as a polygon in world coordinates.
static func corner_of_tile(tile: Vector2i) -> PackedVector2Array:
	var origin := Vector2(tile) * TILE
	# North-west, north-east, south-west: the half of the tile on the building's own side of
	# the north-east-to-south-west cut, which is why the whole top edge — the edge shared with
	# the building to the north — is one side of this triangle rather than split by it.
	return PackedVector2Array([origin, origin + Vector2(TILE, 0.0), origin + Vector2(0.0, TILE)])

static func _dark() -> Color:
	return Color(Palette.SHADOW.r, Palette.SHADOW.g, Palette.SHADOW.b,
			BuildingShadows.BUILDING_SHADOW_ALPHA)
