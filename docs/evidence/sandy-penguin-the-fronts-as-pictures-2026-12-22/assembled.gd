extends RefCounted
## Puts two houses and her front together from the numbers of `CityKit` alone, as pictures, to see that they
## fit: run as a suite for one call (the folder's README says how), it writes the picture ASSEMBLED names.

const ART := "res://art/illustrated/"
const HIGH := 330

var _canvas: Image

func run(t: TestRunner) -> void:
	_canvas = Image.create_empty(1160, HIGH + 60, false, Image.FORMAT_RGBA8)
	_canvas.fill(Color("8f8a80"))
	_house(Vector2i(20, HIGH), false)
	_house(Vector2i(400, HIGH), true)
	_hers(Vector2i(800, HIGH))
	t.check(_canvas.save_png(OS.get_environment("ASSEMBLED")) == OK, "the picture is written")

func _lay(part: CityKit.Part, at: Vector2, from := 0, wide := -1, tint := Color.WHITE) -> void:
	var image := Image.load_from_file(ART + String(part.picture()).trim_prefix("illustrated/") + ".png")
	image.convert(Image.FORMAT_RGBA8)
	if tint != Color.WHITE:
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, image.get_pixel(x, y) * tint)
	var piece := Rect2i(from, 0, image.get_width() - from if wide < 0 else wide, image.get_height())
	_canvas.blend_rect(image, piece, Vector2i(at - part.ground_point()) + Vector2i(from, 0))

## Five bays and a half, three floors: a shop, two windows, a door, a window, the half bay.
func _house(foot: Vector2i, late: bool) -> void:
	var half := int(CityKit.HALF_BAY)
	for x: int in [0, 256]:
		_lay(CityKit.bricks(), Vector2(foot) + Vector2(x, 0), 0, 256 if x == 0 else 64 + half,
				Color("b08a5c") if not late else Color("a3746a"))
	for bay in 6:
		var at := Vector2(foot) + Vector2(bay * CityKit.BAY, 0)
		var wide := half if bay == 5 else -1
		_lay(CityKit.strip(CityKit.Strip.FOOT), at, 0, wide)
		for level: int in [1, 2]:
			_lay(CityKit.strip(CityKit.Strip.BAND), at - Vector2(0, (level - 1) * CityKit.FLOOR), 0, wide)
			if bay < 5:
				var look := (bay * 5 + level * 3) % 12 as CityKit.WindowLook
				if late and bay in [1, 3]:
					look = CityKit.WindowLook.BOARDED if level == 1 else CityKit.WindowLook.BROKEN
				if bay in [3, 4]:
					look = CityKit.WindowLook.DARK_PLANT if not late else look
				_lay(CityKit.window(look, false), at - Vector2(0, level * CityKit.FLOOR))
		_lay(CityKit.strip(CityKit.Strip.LEDGE), at - Vector2(0, 3 * CityKit.FLOOR), 0, wide)
	var shop := CityKit.shop(CityKit.Goods.CAFE, CityKit.Trade.SHUT if late else CityKit.Trade.AWNING)
	var window := CityKit.window(CityKit.WindowLook.BROKEN if late else CityKit.WindowLook.LIT_LAMP, true)
	var boarded := CityKit.window(CityKit.WindowLook.BOARDED if late else CityKit.WindowLook.DARK_CAT, true)
	var x := 0.0
	var before: CityKit.Part = null
	for part: CityKit.Part in [shop, window, boarded, CityKit.door(CityKit.Door.BLUE)]:
		var at := Vector2(foot) + Vector2(x, 0)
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
		var over := Vector2(foot) + Vector2(3 * CityKit.BAY, 0)
		_lay(CityKit.escape(CityKit.Escape.LOWEST), over - Vector2(0, CityKit.FLOOR))
		_lay(CityKit.escape(CityKit.Escape.FLIGHT_WITH_A_POT), over - Vector2(0, 2 * CityKit.FLOOR))
		_lay(CityKit.escape(CityKit.Escape.TO_THE_ROOF), over - Vector2(0, 2 * CityKit.FLOOR))

## Her door, steps, gardens and their shadow, before a wall of one floor.
func _hers(foot: Vector2i) -> void:
	var wall := Vector2(foot) - Vector2(0, CityKit.FLOOR)
	for x: int in [0, 256]:
		_lay(CityKit.bricks(), wall + Vector2(x, 0), 0, 256 if x == 0 else 64, Color("9a6a55"))
	for bay: int in [0, 1, 3, 4]:
		_lay(CityKit.window(CityKit.WindowLook.LIT_BOOKS if bay == 1 else CityKit.WindowLook.DARK_DRAWN, true),
				wall + Vector2(bay * CityKit.BAY, 0))
	_lay(CityKit.her_gardens_shadow(), Vector2(foot), 0, -1, Color(0.12, 0.1, 0.16, 0.35))
	_lay(CityKit.her_door(false, false), wall + Vector2(2 * CityKit.BAY, 0))
	_lay(CityKit.her_garden(false), Vector2(foot))
	_lay(CityKit.her_garden(true), Vector2(foot) + Vector2(3 * CityKit.BAY, 0))
	_lay(CityKit.her_steps(), Vector2(foot) + Vector2(2 * CityKit.BAY, 0))
