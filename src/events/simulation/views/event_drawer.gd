class_name EventDrawer
extends RefCounted
## What an event's look paints its pictures through: one call per picture, told which canvas, which
## picture and where. The pictures are the `events` atlas group's, and the `buildings` group's where a
## fire burns behind what stands out from a wall (a fire escape, a portico). `stand()` stands a picture on its foot (a
## figure, a vehicle, a segment or an end post of a spread, a café table, a flame);
## `paint()` lays one into a rectangle (a wide scene's contact shadow, a checkpoint's gate and hut);
## `paint_band()` lays the part of a wide scene that falls in one slice's band; `paint_faded()` lays a
## part of one that fades toward an edge (the smoke of a burning building); and `scenery()`
## builds the retained layers of a partly animated picture: the scenery that stands behind one slice
## of a crash, or a figure whose idle frame moves part of it. The events'
## surroundings make one over their atlas (`EventSurroundings.drawer()`) and every instance the
## manager makes is handed it (`EventSpawner.create()`; a suite's recording drawer comes through
## `EventSurroundings.drawing_through()`); an instance nobody handed one (a suite's, a
## developer's rig) draws through one of its own over its own atlas.
##
## The look decides which picture the event shows where (a café sitter turned to her table, an end
## post inset to the barrier's end, a protest pointing at its objective); this decides what a
## picture looks like on the canvas. Kept apart so each is tested apart: a test hands an instance a
## drawer that records what it is told to paint instead of painting it, and checks the pictures the
## event was drawn with, without reading what the look holds. What is not an atlas picture is drawn
## by the look itself: a ground shadow, a dog's lead, a muzzle flash. The danger caret goes
## through `caret()`, so a recording drawer holds its colour, its width and its form.

const _HALF_A_PIXEL := Vector2(0.5, 0.5)

var _atlas: AtlasLibrary
## What the scenery this builds lays its pictures through (`SceneryDrawer`, handed in
## `EventScenery.draw_through()`): it holds nothing, so this drawer's own serves every scenery it
## builds.
var _scenery := SceneryDrawer.new()

func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Holds `group`'s page for a look whose pictures are on none the events' manager holds, until `let_go()`.
func hold(group: StringName) -> void:
	_atlas.acquire(group)

## Gives back a page `hold()` took.
func let_go(group: StringName) -> void:
	_atlas.release(group)

## Stands `picture` on `canvas` with the middle of its bottom edge at `foot`, in `canvas`'s own
## space, at `size` (its own size for zero), mirrored left to right when `mirrored`, tinted by
## `colour` (`Sprites.draw_standing()`).
func stand(canvas: CanvasItem, picture: String, foot: Vector2, size := Vector2.ZERO,
		mirrored := false, colour := Color.WHITE) -> void:
	Sprites.draw_standing(canvas, EventPictures.drawn(_atlas, picture), foot, size, mirrored, colour)

## Lays one part of a house's front over a fire in it (`FrontDrawer.lay()`), the front's foot at `foot`.
func lay(canvas: CanvasItem, laid: HouseFront.Laid, foot: Vector2) -> void:
	FrontDrawer.new(_atlas).lay(canvas, laid, foot)

## Lays `picture` on `canvas` into `rect`, in `canvas`'s own space, tinted by `colour`.
func paint(canvas: CanvasItem, picture: String, rect: Rect2, colour := Color.WHITE) -> void:
	canvas.draw_texture_rect(EventPictures.drawn(_atlas, picture), rect, false, colour)

## What a canvas item has to wear to draw `picture`, for one whose page holds numbers in place of colors, and null for every
## other (`AtlasLibrary.material_of()`).
func material_of(picture: String) -> ShaderMaterial:
	return _atlas.material_of(StringName(picture))

## Lays on `canvas` the part of `picture` that falls inside `band` when the whole picture fills
## `whole`, both in `canvas`'s own space: one slice's share of a wide scene. A picture that holds numbers in place of colors
## is laid by this alone, on a canvas that wears `material_of()` it.
func paint_band(canvas: CanvasItem, picture: String, whole: Rect2, band: Rect2) -> void:
	var name := StringName(picture)
	var texture := _atlas.region_by_number(name, canvas) if _atlas.is_by_number(name) else _atlas.region(name)
	var texels := texture.get_size() / whole.size
	canvas.draw_texture_rect_region(texture, band,
			Rect2((band.position - whole.position) * texels, band.size * texels))

## Whether `paint_faded()` can draw `picture`: it draws by coordinates on the page, so the page has to
## hold the whole canvas, which the bake does for a picture its group lists under `whole` in
## `assets/atlases/membership.json` (and for one with no empty canvas to cut).
func can_paint_faded(picture: String) -> bool:
	var texture := EventPictures.drawn(_atlas, picture)
	return texture.region.size == texture.get_size()

## Lays on `canvas` the part of `picture` inside `outline` when the whole picture fills `whole`, all in
## `canvas`'s own space, at `shares` of its own strength at each corner of `outline` and evenly in
## between: a picture that fades toward an edge that is not upright. Drawn by coordinates on the page,
## so a picture the page holds only part of (`can_paint_faded()`) is an error and is not drawn.
func paint_faded(canvas: CanvasItem, picture: String, whole: Rect2, outline: PackedVector2Array,
		shares: PackedFloat32Array) -> void:
	if not can_paint_faded(picture):
		push_error("paint_faded() needs '%s' whole on its page: list it under its group's `whole` in assets/atlases/membership.json" % picture)
		return
	var texture := EventPictures.drawn(_atlas, picture)
	var texels := texture.region.size / whole.size
	var page := texture.atlas.get_size()
	var on_the_page := PackedVector2Array()
	var colours := PackedColorArray()
	for i in outline.size():
		# A corner on the picture's own edge reads the middle of its last pixel, since past it lies what is no picture
		# and a cut there would show as a thin line.
		var texel := ((outline[i] - whole.position) * texels).clamp(_HALF_A_PIXEL, texture.region.size - _HALF_A_PIXEL)
		on_the_page.append((texture.region.position + texel) / page)
		colours.append(Color(1.0, 1.0, 1.0, shares[i]))
	canvas.draw_polygon(outline, colours, on_the_page, texture.atlas)

## The retained layers of a partly animated `picture` (`EventScenery`): the part of every span of
## it inside `band` (no area for all of it) when the whole picture is `extent` standing on
## `anchor`, mirrored about `anchor` when `mirrored`, and `shadow`, the contact shadow, whole (`""`
## for none). One slice of a crash, or a figure on its feet. Not yet in the tree;
## the look puts it where it stands.
func scenery(picture: String, extent: Vector2, anchor: Vector2, shadow: String,
		band: Rect2, mirrored := false) -> EventScenery:
	var built := EventScenery.new()
	built.draw_through(_atlas, _scenery_drawer())
	built.configure(picture, extent, anchor, shadow, band, mirrored)
	return built

## What the scenery `scenery()` builds is handed to lay its pictures through: this drawer's own, or
## whatever a drawer extending this one answers (a suite's recording drawer hands its own).
func _scenery_drawer() -> SceneryDrawer:
	return _scenery

## Fills a shadow's `outline` on `canvas`, in `canvas`'s own space, in the shadow's colour: what
## an object that draws its own shadow (`--polygon-shadows`, a capsule, a rectangle, a drawing on a
## node that is not the event's own canvas) puts down instead of a node's picture.
func fill_shadow(canvas: CanvasItem, outline: PackedVector2Array) -> void:
	canvas.draw_colored_polygon(outline, Palette.SHADOW)

## The shadow of `owner`, a child of it drawn from the shadow page (`GroundShadow.under()`), or null
## where the library draws shadows as polygons (`--polygon-shadows`) or this drawer has no atlas.
func shadow_under(owner: Node2D) -> GroundShadow:
	return GroundShadow.under(owner, _atlas)

## Draws one danger caret (`Sprites.draw_caret()`) on `canvas`: its tip at `at`, `width` across,
## in `colour`, hollow when `hollow` (its thing is still in its warning) and filled otherwise. The
## look calls it once for a costly mark and twice, stacked, for a lethal one.
func caret(canvas: CanvasItem, at: Vector2, width: float, colour: Color, hollow: bool) -> void:
	Sprites.draw_caret(canvas, at, width, colour, hollow)
