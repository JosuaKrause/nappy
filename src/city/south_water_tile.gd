class_name SouthWaterTile
extends SubViewport
## The south water's one live tile (amber-puffin): a seamless square of the drifting Voronoi
## lines (`assets/shaders/south_water.gdshader`), which every south-water surface
## (`SceneryWater`) repeats over its cells. Only the tile runs the shader, so the water costs a
## frame one textured draw per surface plus the shader over the tile's 384×384 texels, whatever
## the screen's size; the shader run over every water pixel instead costs about twenty-five times
## a flat fill on the desktop, which a phone's renderer, already bound by the pixels it fills,
## cannot be trusted to pay (the record amber-puffin).
##
## The tile is drawn a texel a world pixel, so its pattern repeats every `CELL_SIZE * CELLS`
## world pixels and its outlines are magnified on screen as the ground is. It is drawn again on every frame while
## `keep_drawing()` is on, and not at all while it is off; its clock is the ground's
## (`set_clock()`), so it holds still while gameplay is paused.
##
## What the pattern is, its cells and how they breathe, is `assets/shaders/south_water_cells.gdshaderinc`'s, which the
## water risen up the sea wall draws from too (`risen_from()`).

const LINES_SHADER: Shader = preload("res://assets/shaders/south_water.gdshader")
## World pixels between neighbouring centroids, on average: three quarters of a ground cell, since
## the player asked for cells about half the size *(2026-12-03: "the scale of the voronois need to
## be maybe 2x smaller")*.
const CELL_SIZE := 24.0
## Cells a side. The shader's centroids repeat every this many, so the square wraps without a seam;
## sixteen cells of `CELL_SIZE` make a 384-texel side, twelve ground cells of a block, so a tile of a
## block never straddles the tile's edge; a street's tile may, and is then drawn in parts (`pieces_of()`).
const CELLS := 16
## The water's blue, #215979, and its outlines' white with their opacity in the alpha: the one
## place the water's colours are stated (`_give_the_water()` hands them to the shaders).
const BASE_COLOR := Color(0.129, 0.349, 0.475, 1.0)
const LINE_COLOR := Color(1.0, 1.0, 1.0, 0.85)

## The outlines' width, in world pixels.
const LINE_WIDTH := 1.25
## How fast the pattern slides north, in world pixels a second, taken over a whole surge: toward the sea wall, whose
## splashes are the outlines that come up to it (`SeaWallWater`). A cell only breathes where it stands, so without it
## hardly any would come.
const INFLOW := 5.0
## How far the slide swings along its sine, as a share of `INFLOW`, and the seconds from one push to the next: the
## water pushes in and then eases off, and the splashes at the sea wall come in surges with it (`SeaWallWater`)
## *(inbox #2696: "yes on the water")*. At 1 it comes to a stop between two pushes and pushes at twice `INFLOW`, and
## never draws back. The period is not 4.5 s, that of the wall's larger swell wave (`SeaWallWater.SWELL_PERIOD`), at
## which each place of the wall would meet every push at the same point of that wave for good.
const SURGE := 1.0
const SURGE_PERIOD := 5.0

var _lines: ShaderMaterial
## Every material that draws the pattern, the tile's own first: they share its cells, its colours and its clock.
var _materials: Array[ShaderMaterial] = []
## The water risen up a wall, keyed by where in the pattern the wall's foot is, so that feet a whole tile apart
## share one.
var _risen: Dictionary[float, SeaWallWater] = {}
var _clock := 0.0

func _init() -> void:
	name = "SouthWaterTile"
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(side(), side())
	_lines = lines_material()
	_materials.append(_lines)
	var canvas := ColorRect.new()
	canvas.name = "Lines"
	canvas.size = Vector2(side(), side())
	canvas.material = _lines
	add_child(canvas)

## The material the tile's square is drawn with. The boot's warmup draws through one too, so the
## renderer compiles the shader before the shore is first seen.
static func lines_material() -> ShaderMaterial:
	var lines := ShaderMaterial.new()
	lines.shader = LINES_SHADER
	_give_the_water(lines)
	return lines

## Hands `drawing` the size, repeat, outline and colours of the water, the same for every shader that draws it.
static func _give_the_water(drawing: ShaderMaterial) -> void:
	drawing.set_shader_parameter("cell_size", CELL_SIZE)
	drawing.set_shader_parameter("wrap_cells", CELLS)
	drawing.set_shader_parameter("line_width", LINE_WIDTH)
	drawing.set_shader_parameter("inflow", INFLOW)
	drawing.set_shader_parameter("surge", SURGE)
	drawing.set_shader_parameter("surge_period", SURGE_PERIOD)
	drawing.set_shader_parameter("base_color", BASE_COLOR)
	drawing.set_shader_parameter("line_color", LINE_COLOR)

## The picture of this water risen up a wall whose foot is at the world height `foot`, made when it is first
## asked for, on the tile's clock and drawn while the tile is.
func risen_from(foot: float) -> SeaWallWater:
	var place := fposmod(foot, side())
	if not _risen.has(place):
		var drawings: Array[ShaderMaterial] = [
			ShaderMaterial.new(), ShaderMaterial.new(), ShaderMaterial.new(), ShaderMaterial.new()]
		var risen := SeaWallWater.new(place, get_texture(), drawings[0], drawings[1], drawings[2], drawings[3])
		for drawing in drawings:
			_give_the_water(drawing)
			drawing.set_shader_parameter("elapsed", _clock)
		risen.set_clock(_clock)
		risen.keep_drawing(render_target_update_mode == SubViewport.UPDATE_ALWAYS)
		_materials.append_array(drawings)
		_risen[place] = risen
		add_child(risen)
	return _risen[place]

## The tile's side, in texels and in the world pixels it covers.
static func side() -> int:
	return roundi(CELL_SIZE * CELLS)

## Where in the tile the picture of a piece of the world is: the rectangle it covers in the world, taken
## modulo the tile, so neighbouring pieces, and the pieces of neighbouring chunks, draw neighbouring
## texels. The piece lies inside one repeat of the tile (`pieces_of()` cuts a tile's rectangle where it
## crosses the tile's edge), so its region does too.
func region_for(piece: Rect2) -> Rect2:
	return Rect2(RectCut.offset_of(piece.position, period()), piece.size)

## The pieces a ground tile's rectangle is cut into by the repeats of the tile: each is drawn from one
## region of it (`region_for()`), and a rectangle that straddles the tile's edge is drawn in parts.
func pieces_of(rect: Rect2) -> Array[Rect2]:
	return RectCut.parts(rect, period())

## The world a repeat of the tile covers, in px.
static func period() -> Vector2:
	return Vector2(side(), side())

## Sets the water's clock, in seconds, which moves its outlines.
func set_clock(seconds: float) -> void:
	_clock = seconds
	for drawing in _materials:
		drawing.set_shader_parameter("elapsed", seconds)
	for risen: SeaWallWater in _risen.values():
		risen.set_clock(seconds)

## Draws the tile again on every frame while `on`, and not at all while not: the ground keeps it on
## while a water surface stands.
func keep_drawing(on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	for risen: SeaWallWater in _risen.values():
		risen.keep_drawing(on)
