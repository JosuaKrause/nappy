extends RefCounted
## Puts six houses and her front together from what `CityKit` answers alone, as pictures, to see that the parts
## fit and that the order of laying them holds, and under them the first house and her front again with the power
## out, in the color of the last night: run as a suite for one call (the folder's README says how), it
## writes the picture ASSEMBLED names.

const ART := "res://art/illustrated/"
const HIGH := 330
const BAND := HIGH + 60

var _canvas: Image
var _west := 0.0
var _wide := 0.0
## Whether the power is out.
var _dark := false

func run(t: TestRunner) -> void:
	_canvas = Image.create_empty(1160, 3 * BAND, false, Image.FORMAT_RGBA8)
	_canvas.fill(Color("8f8a80"))
	_house(Vector2(20, HIGH), false)
	_house(Vector2(400, HIGH), true)
	_hers(Vector2(800, HIGH))
	var bars := CityKit.WindowLook.BURNT_UNDER_THE_LEDGE
	var tall := CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE
	_burnt(Vector2(20, BAND + HIGH), 5.5, [[bars, bars, bars, bars, bars]], [])
	_burnt(Vector2(400, BAND + HIGH), 3.0, [[], [CityKit.WindowLook.TALL_BURNT, CityKit.WindowLook.TALL_BURNT,
			CityKit.WindowLook.TALL_BURNT], [tall, tall, tall]],
			[CityKit.burnt_shop(), CityKit.door(CityKit.Door.BURNT)])
	var plain := CityKit.WindowLook.BURNT
	_burnt(Vector2(800, BAND + HIGH), 4.0, [[plain, -1, -1, plain], [plain, -1, -1, plain], [bars, bars, bars, bars]],
			[null, CityKit.portico(true)])
	_burnt(Vector2(602, BAND + HIGH), 3.0, [[-1, -1, bars]], [CityKit.portico(true, true)])
	_dark = true
	_house(Vector2(20, 2 * BAND + HIGH), false)
	_hers(Vector2(800, 2 * BAND + HIGH))
	var night := Palette.LIGHT_DUSK * Palette.act_tint(4)
	for y in range(2 * BAND, 3 * BAND):
		for x in _canvas.get_width():
			_canvas.set_pixel(x, y, Color(_canvas.get_pixel(x, y) * night, 1.0))
	t.check(_canvas.save_png(OS.get_environment("ASSEMBLED")) == OK, "the picture is written")

func _lay(part: CityKit.Part, at: Vector2, tint := Color.WHITE) -> void:
	var image := Image.load_from_file(ART + String(part.picture()).trim_prefix("illustrated/") + ".png")
	image.convert(Image.FORMAT_RGBA8)
	if tint != Color.WHITE:
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, image.get_pixel(x, y) * tint)
	var piece := Rect2i(part.piece_on_a_house(Vector2(image.get_size()), at.x - _west, _wide))
	_canvas.blend_rect(image, piece, Vector2i(at - part.ground_point()) + piece.position)

## What a house lays first: its bricks, its foot and its bands, its pipes, its two edges. Over a shop there is
## no pipe on the ground floor.
func _wall(foot: Vector2, bays: float, floors: int, color: Color, burnt: bool, shops: Array[bool]) -> void:
	_west = foot.x
	_wide = bays * CityKit.BAY
	for x in range(0, ceili(bays), 4):
		_lay_bricks(foot + Vector2(x * CityKit.BAY, 0), floors, color)
	for bay in ceili(bays):
		var at := foot + Vector2(bay * CityKit.BAY, 0)
		_lay(CityKit.strip(CityKit.Strip.FOOT, burnt), at)
		for level in range(1, floors):
			_lay(CityKit.strip(CityKit.Strip.BAND, burnt, bay + level), at - Vector2(0, (level - 1) * CityKit.FLOOR))
	for east: bool in [false, true]:
		for level in floors:
			var up := Vector2(0, level * CityKit.FLOOR)
			var pipe := CityKit.pipe(level == 0, burnt)
			if level > 0 or not shops[int(east)]:
				_lay(pipe, foot - up + Vector2(pipe.at_the_end(east, _wide), 0))
			_lay(CityKit.edge(), foot - up + Vector2(CityKit.edge().at_the_end(east, _wide), 0))

func _lay_bricks(at: Vector2, floors: int, color: Color) -> void:
	var bricks := Image.load_from_file(ART + String(CityKit.bricks().picture()).trim_prefix("illustrated/") + ".png")
	bricks.convert(Image.FORMAT_RGBA8)
	var high := int(floors * CityKit.FLOOR)
	var wide := int(minf(bricks.get_width(), _west + _wide - at.x))
	for y in high:
		for x in wide:
			_canvas.set_pixel(int(at.x) + x, int(at.y) - high + y,
					bricks.get_pixel(x, bricks.get_height() - high + y) * color)

## The windows of the top floor on one side of the ledge or the other, and the ledge between them.
func _ledge(foot: Vector2, bays: float, floors: int, burnt: bool, top: Array[CityKit.Part]) -> void:
	for over: bool in [false, true]:
		for bay in top.size():
			if top[bay] != null and top[bay].goes_over_the_ledge() == over:
				_lay(top[bay], foot + Vector2(bay * CityKit.BAY, -(floors - 1) * CityKit.FLOOR))
		if not over:
			for bay in ceili(bays):
				_lay(CityKit.strip(CityKit.Strip.LEDGE, burnt, bay),
						foot + Vector2(bay * CityKit.BAY, -floors * CityKit.FLOOR))

## Five bays and a half, three floors: a shop, two windows, a door, a window, the half bay.
func _house(foot: Vector2, late: bool) -> void:
	_wall(foot, 5.5, 3, Color("b08a5c") if not late else Color("a3746a"), false, [true, false])
	var top: Array[CityKit.Part] = []
	for level: int in [1, 2]:
		for bay in 5:
			var look := (bay * 5 + level * 3) % 12 as CityKit.WindowLook
			if late and bay in [1, 3]:
				look = CityKit.WindowLook.BOARDED if level == 1 else CityKit.WindowLook.BROKEN
			if not late and bay in [3, 4] and not CityKit.stands_behind_an_escape(look):
				look = CityKit.WindowLook.DARK_PLANT
			if _dark and look >= CityKit.WindowLook.LIT_LAMP:
				look = CityKit.WindowLook.DARK_CAT
			if level == 2:
				top.append(CityKit.window(look, false))
			else:
				_lay(CityKit.window(look, false), foot + Vector2(bay * CityKit.BAY, -level * CityKit.FLOOR))
	_ledge(foot, 5.5, 3, false, top)
	var shop := CityKit.shop(CityKit.Goods.CAFE, CityKit.Trade.SHUT if late else CityKit.Trade.AWNING, _dark)
	var window := CityKit.window(CityKit.WindowLook.BROKEN if late \
			else CityKit.WindowLook.DARK_PLANT if _dark else CityKit.WindowLook.LIT_LAMP, true)
	var boarded := CityKit.window(CityKit.WindowLook.BOARDED if late else CityKit.WindowLook.DARK_CAT, true)
	var x := 0.0
	var before: CityKit.Part = null
	for part: CityKit.Part in [shop, window, boarded, CityKit.door(CityKit.Door.BLUE, _dark)]:
		var at := foot + Vector2(x, 0)
		_lay(part, at)
		if before != null and CityKit.a_sheet_fits_between(before, part):
			_lay(CityKit.sheet(CityKit.Sheet.RULES), at)
			if late:
				_lay(CityKit.sprayed(GraffitiLook.Sign.TWO_BIRDS, 1, CityKit.Ground.WALL), at)
				_lay(CityKit.sprayed(GraffitiLook.Sign.TWO_BIRDS, 1, CityKit.Ground.PAPER), at)
		if part == shop:
			for place in shop.sheet_places():
				_lay(CityKit.torn_sheet(CityKit.Sheet.UNIFORM, 1), at + place)
			if late:
				_lay(CityKit.sprayed(GraffitiLook.Sign.SPROUT, 2, CityKit.Ground.SHUTTER), at + shop.sign_place())
		x += part.bays() * CityKit.BAY
		before = part
	if not late:
		var over := foot + Vector2(3 * CityKit.BAY, 0)
		_lay(CityKit.escape(CityKit.Escape.LOWEST), over - Vector2(0, CityKit.FLOOR))
		_lay(CityKit.escape(CityKit.Escape.FLIGHT_WITH_A_POT), over - Vector2(0, 2 * CityKit.FLOOR))
		_lay(CityKit.escape(CityKit.Escape.TO_THE_ROOF), over - Vector2(0, 2 * CityKit.FLOOR))

## A burnt house: its windows by floor from the ground, -1 for none, and what stands on its ground floor from the
## west, null for a bay left to its window.
func _burnt(foot: Vector2, bays: float, windows: Array[Array], below: Array[CityKit.Part]) -> void:
	var floors := windows.size()
	var shop := not below.is_empty() and below[0] != null
	_wall(foot, bays, floors, Color("786959"), true, [shop, false])
	var top: Array[CityKit.Part] = []
	for level in floors:
		for bay in windows[level].size():
			var look: int = windows[level][bay]
			var part: CityKit.Part = null if look < 0 else CityKit.window(look as CityKit.WindowLook, level == 0)
			if level == floors - 1:
				top.append(part)
			elif part != null:
				_lay(part, foot + Vector2(bay * CityKit.BAY, -level * CityKit.FLOOR))
	_ledge(foot, bays, floors, true, top)
	var x := 0.0
	for part in below:
		if part != null:
			_lay(part, foot + Vector2(x, 0))
		x += CityKit.BAY * (part.bays() if part != null else 1)

## Her door, steps, gardens and their shadow, before a wall of one floor.
func _hers(foot: Vector2) -> void:
	var wall := foot - Vector2(0, CityKit.FLOOR)
	_west = foot.x
	_wide = 5.0 * CityKit.BAY
	for x: int in [0, 4]:
		_lay_bricks(wall + Vector2(x * CityKit.BAY, 0), 1, Color("9a6a55"))
	for bay: int in [0, 1, 3, 4]:
		_lay(CityKit.window(CityKit.WindowLook.LIT_BOOKS if bay == 1 and not _dark else CityKit.WindowLook.DARK_DRAWN, true),
				wall + Vector2(bay * CityKit.BAY, 0))
	_west -= 40.0  # what stands before the house is not cut at its ends
	_wide += 80.0
	_lay(CityKit.her_gardens_shadow(), foot, Color(0.12, 0.1, 0.16, 0.35))
	_lay(CityKit.her_door(false, false, _dark), wall + Vector2(2 * CityKit.BAY, 0))
	_lay(CityKit.her_garden(false), foot)
	_lay(CityKit.her_garden(true), foot + Vector2(3 * CityKit.BAY, 0))
	var steps := Image.load_from_file(ART + "ground/her_steps.png")
	steps.convert(Image.FORMAT_RGBA8)
	_canvas.blend_rect(steps, Rect2i(Vector2i.ZERO, steps.get_size()), Vector2i(foot + Vector2(2 * CityKit.BAY, -steps.get_height())))
