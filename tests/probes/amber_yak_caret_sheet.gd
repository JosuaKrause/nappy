extends RefCounted
## Evidence rig for amber-yak, the telegraph phase gets a second channel: the sheet of the caret's
## three hollow forms, drawn before any of them is wired, so one can be picked by eye. Each form is
## the caret `Sprites.draw_caret()` draws today (the same three points, filled in the mark's colour,
## a 2px outline in `Palette.OUTLINE`) with its middle cut out: a band of the mark's colour a third
## of the caret's half-width wide, never under 3px, a 1px dark line on the band's inner edge, and
## the middle (A) left open so the ground shows through, (B) in a pale tone, (C) in the outline's
## dark. The first row is today's filled caret, for comparison.
##
## Columns: each ground a caret stands over (the asphalt, sidewalk, grass and crosswalk tiles,
## rasterised from their authored SVGs under `art/tiles/`), by amber single and red doubled
## (`Palette.MARK_COSTLY`, `Palette.MARK_LETHAL`, the second chevron stacked as
## `EventLook._draw_mark()` stacks it), by the caret's largest and smallest size
## (`EventPictures.MARK_WIDTH` at a swell of 1 and of 0: 1.0 and 0.55 of it). Everything is drawn at
## `ZOOM`, the camera's play zoom, so a pixel of the sheet is a pixel of the screen.
##
## A headless run makes no pixels, so this rasterises on the CPU the way the engine fills a
## polygon with no antialiasing: a pixel takes a shape when its centre is inside it, and a line's
## pixels are those whose centre lies within half its width of the line. The outline's corners are
## rounded here where the engine's polyline joins are not, a difference of a pixel at a corner.
##
## Not a suite: it saves two PNGs and prints where, so it lives under `tests/probes/`, where the
## runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/amber_yak_caret_sheet.gd
##
## It draws two passes. Pass 1 takes the design's first numbers as they stand: the band a third of
## the half-width, never under 3px, and the doubled red's upper chevron drawn over the lower one,
## as today. Pass 2 is what pass 1 showed was needed: the band 0.3 of the half-width at every size,
## with no floor, so the smallest caret keeps a middle; and the lower chevron of a hollow pair drawn
## over the upper one, so the upper's tip does not land in the lower's middle.
##
## Output goes to `OUT_DIR`, per pass `N`: `sheet-passN.png`, every form on every ground;
## `options-passN.png`, the forms alone at the smallest size on asphalt and sidewalk, the question
## the sheet answers; and `options-passN-x3.png`, that picture enlarged three times, pixel for
## pixel, to see how each form is built.

const OUT_DIR := "user://amber-yak-caret-sheet"
## The camera's play zoom (`scenes/player/stroller.tscn`): screen pixels per world pixel.
const ZOOM := 2.0
## A cell's side, in world pixels.
const CELL := 48.0
## Where a caret's tip stands in its cell, in world pixels from the cell's top-left corner.
const TIP := Vector2(24.0, 36.0)
## The pale middle tried in form B: the palette has no paper tone for a mark, so the sheet borrows
## the nearest light the palette holds.
const PALE := Palette.BUTTON_SYMBOL
const BACKGROUND := Color("2b2930")
const INK := Color("e9e4d8")
const LABEL_WIDTH := 120
const HEADER_HEIGHT := 52

## One pass's numbers: the band's share of the caret's half-width, its floor in world pixels, and
## whether a hollow doubled caret draws its lower chevron last.
class Pass:
	var band_share: float
	var band_floor: float
	var lower_on_top: bool

	func _init(share: float, floor_px: float, lower_last: bool) -> void:
		band_share = share
		band_floor = floor_px
		lower_on_top = lower_last

	func band(width: float) -> float:
		return maxf(band_floor, width * band_share)

	func draws_lower_last() -> bool:
		return lower_on_top

var _pass: Pass

enum Form { FILLED, OPEN, PALE_MIDDLE, DARK_MIDDLE }

const FORM_LABELS := {
	Form.FILLED: "TODAY",
	Form.OPEN: "A OPEN",
	Form.PALE_MIDDLE: "B PALE",
	Form.DARK_MIDDLE: "C DARK",
}

const GROUNDS := ["road", "sidewalk", "grass", "crossing_v"]
const GROUND_LABELS := ["ASPHALT", "SIDEWALK", "GRASS", "CROSSWALK"]

func run(t: TestRunner) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var tiles: Array[Image] = []
	for ground: String in GROUNDS:
		tiles.append(_tile(ground))
	var forms: Array[Form] = [Form.FILLED, Form.OPEN, Form.PALE_MIDDLE, Form.DARK_MIDDLE]
	var passes: Array[Pass] = [Pass.new(1.0 / 3.0, 3.0, false), Pass.new(0.3, 0.0, true)]
	for i in passes.size():
		_pass = passes[i]
		var suffix := "-pass%d" % (i + 1)
		var sheet := _sheet(forms, tiles, [0, 1, 2, 3], [1.0, 0.55])
		sheet.save_png(_out("sheet%s.png" % suffix))
		var options := _sheet(forms, tiles, [0, 1], [0.55])
		options.save_png(_out("options%s.png" % suffix))
		options.resize(options.get_width() * 3, options.get_height() * 3, Image.INTERPOLATE_NEAREST)
		options.save_png(_out("options%s-x3.png" % suffix))
	print("amber_yak_caret_sheet: written under %s" % ProjectSettings.globalize_path(OUT_DIR))
	t.check(true, "amber_yak_caret_sheet probe ran")

func _out(name: String) -> String:
	return ProjectSettings.globalize_path(OUT_DIR.path_join(name))

# -------------------------------------------------------------------- the sheet ---

## One row per form, one cell per ground in `grounds` by colour by scale in `scales`, with the
## labels round them.
func _sheet(forms: Array[Form], tiles: Array[Image], grounds: Array[int],
		scales: Array[float]) -> Image:
	var side := roundi(CELL * ZOOM)
	var per_ground := 2 * scales.size()
	var columns := grounds.size() * per_ground
	var gap := 6
	var width := LABEL_WIDTH + columns * side + (grounds.size() - 1) * gap
	var height := HEADER_HEIGHT + forms.size() * side
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(BACKGROUND)
	for g in grounds.size():
		var left := LABEL_WIDTH + g * (per_ground * side + gap)
		_text(image, GROUND_LABELS[grounds[g]], Vector2i(left + 4, 6))
		var column := 0
		for lethal: bool in [false, true]:
			for scale in scales:
				var label := ("RED " if lethal else "AMBER ") + ("BIG" if scale >= 1.0 else "SMALL")
				_text(image, label, Vector2i(left + column * side + 4, 28))
				for r in forms.size():
					var cell := _cell(tiles[grounds[g]], forms[r], lethal, scale)
					image.blit_rect(cell, Rect2i(0, 0, side, side),
							Vector2i(left + column * side, HEADER_HEIGHT + r * side))
				column += 1
	for r in forms.size():
		_text(image, FORM_LABELS[forms[r]], Vector2i(6, HEADER_HEIGHT + r * side + side / 2 - 5))
	return image

## A cell of `tile` with one caret on it, or two stacked for a lethal one, as
## `EventLook._draw_mark()` places them.
func _cell(tile: Image, form: Form, lethal: bool, scale: float) -> Image:
	var side := roundi(CELL * ZOOM)
	var cell := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in range(0, side, tile.get_height()):
		for x in range(0, side, tile.get_width()):
			cell.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i(x, y))
	var width := EventPictures.MARK_WIDTH * scale
	var colour := Palette.MARK_LETHAL if lethal else Palette.MARK_COSTLY
	var upper := TIP - Vector2(0.0, width * 0.85)
	if lethal and form != Form.FILLED and _pass.draws_lower_last():
		_caret(cell, upper, width, colour, form)
		_caret(cell, TIP, width, colour, form)
		return cell
	_caret(cell, TIP, width, colour, form)
	if lethal:
		_caret(cell, upper, width, colour, form)
	return cell

# ------------------------------------------------------------------ the caret ---

## The caret's three points as `Sprites.draw_caret()` places them: its tip at `at`, reaching
## `width` to either side.
static func _outer(at: Vector2, width: float) -> PackedVector2Array:
	return PackedVector2Array([
		at + Vector2(-width, -width * 0.8),
		at + Vector2(width, -width * 0.8),
		at + Vector2(0.0, width * 0.5),
	])

## The triangle left when every edge of `outer` moves `band` inward: the same shape, shrunk about
## its incentre by what the band takes off its inradius. Empty when the band fills it.
static func _inset(outer: PackedVector2Array, band: float) -> PackedVector2Array:
	var a := outer[0]
	var b := outer[1]
	var c := outer[2]
	var la := b.distance_to(c)
	var lb := a.distance_to(c)
	var lc := a.distance_to(b)
	var perimeter := la + lb + lc
	var centre := (a * la + b * lb + c * lc) / perimeter
	var area := absf((b - a).cross(c - a)) * 0.5
	var radius := area / (perimeter * 0.5)
	if band >= radius:
		return PackedVector2Array()
	var shrink := (radius - band) / radius
	return PackedVector2Array([centre + (a - centre) * shrink, centre + (b - centre) * shrink,
			centre + (c - centre) * shrink])

## Draws one caret of `form` into `cell`, in world pixels about the cell's corner.
func _caret(cell: Image, at: Vector2, width: float, colour: Color, form: Form) -> void:
	var outer := _outer(at, width)
	var inner := PackedVector2Array()
	if form != Form.FILLED:
		inner = _inset(outer, _pass.band(width))
	for y in cell.get_height():
		for x in cell.get_width():
			var p := (Vector2(float(x), float(y)) + Vector2(0.5, 0.5)) / ZOOM
			var paint := Color(0, 0, 0, 0)
			if Geometry2D.is_point_in_polygon(p, outer):
				paint = colour
				if not inner.is_empty() and Geometry2D.is_point_in_polygon(p, inner):
					match form:
						Form.OPEN:
							paint = Color(0, 0, 0, 0)
						Form.PALE_MIDDLE:
							paint = PALE
						Form.DARK_MIDDLE:
							paint = Palette.OUTLINE
			if not inner.is_empty() and _near_outline(p, inner, 0.5):
				paint = Palette.OUTLINE
			if _near_outline(p, outer, 1.0):
				paint = Palette.OUTLINE
			if paint.a > 0.0:
				cell.set_pixel(x, y, paint)

## Whether `p` lies within `half` of an edge of the closed `polygon`.
static func _near_outline(p: Vector2, polygon: PackedVector2Array, half: float) -> bool:
	for i in polygon.size():
		var from := polygon[i]
		var to := polygon[(i + 1) % polygon.size()]
		if Geometry2D.get_closest_point_to_segment(p, from, to).distance_to(p) <= half:
			return true
	return false

# ------------------------------------------------------------------ rendering ---

## The ground tile `name` rasterised from its authored SVG at `ZOOM`: the sources live under
## `art/`, which the engine imports nothing from, so the bytes are read with `FileAccess`.
func _tile(name: String) -> Image:
	var image := Image.new()
	image.load_svg_from_string(
			FileAccess.get_file_as_string("res://art/tiles/%s.svg" % name), ZOOM)
	image.convert(Image.FORMAT_RGBA8)
	return image

## A three-by-five pixel letter for each character the labels use, row by row, drawn two screen
## pixels to one.
const GLYPHS := {
	"A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
	"C": ["011", "100", "100", "100", "011"], "D": ["110", "101", "101", "101", "110"],
	"E": ["111", "100", "110", "100", "111"], "G": ["011", "100", "101", "101", "011"],
	"H": ["101", "101", "111", "101", "101"], "I": ["111", "010", "010", "010", "111"],
	"K": ["101", "101", "110", "101", "101"], "L": ["100", "100", "100", "100", "111"],
	"M": ["101", "111", "111", "101", "101"], "N": ["110", "101", "101", "101", "101"],
	"O": ["010", "101", "101", "101", "010"], "P": ["110", "101", "110", "100", "100"],
	"R": ["110", "101", "110", "101", "101"], "S": ["011", "100", "010", "001", "110"],
	"T": ["111", "010", "010", "010", "010"], "W": ["101", "101", "111", "111", "101"],
	"Y": ["101", "101", "010", "010", "010"], " ": ["000", "000", "000", "000", "000"],
}

func _text(image: Image, text: String, at: Vector2i) -> void:
	var x := at.x
	for character in text:
		var rows: Array = GLYPHS.get(character, GLYPHS[" "])
		for row in 5:
			var bits: String = rows[row]
			for column in 3:
				if bits[column] == "1":
					image.fill_rect(Rect2i(x + column * 2, at.y + row * 2, 2, 2), INK)
		x += 8
