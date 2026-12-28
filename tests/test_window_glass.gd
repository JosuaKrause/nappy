extends RefCounted
## **The lit glass a shine is laid with** (`WindowGlass`): the pixels the light changes, without what lies solid over
## them, and none for a window with its lamp off.
##
## The pictures are small ones made here and handed in, so it reads no atlas: a window of 64 px whose lit picture
## differs from its dark one in a square of glass, and a fire escape that lays a solid bar and a shade over it.

## The glass of the made window, on its picture.
const GLASS := Rect2i(20, 13, 24, 35)
## In whole bytes, as a picture holds it.
var _lit_colour := Color8(230, 180, 100)
const FRAME := Color(0.5, 0.5, 0.5)

func run(t: TestRunner) -> void:
	_test_the_pane_is_the_glass(t)
	_test_a_solid_thing_over_it_takes_the_glass_and_a_shade_stays(t)
	_test_a_dark_window_has_no_pane(t)
	_test_what_moves_shines_in_the_glass_only(t)

static func _window(look: CityKit.WindowLook) -> CityKit.Part:
	return CityKit.window(look, false)

## The pictures by name: every window is the frame, lit or dark in its glass; a fire escape is clear but for a solid
## row across the glass and a shade across another; anything else is all light, as a moving picture's pixels are.
func _picture(picture: StringName) -> Image:
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	if CityKit.is_a_lit_window(picture) or CityKit.is_a_dark_window(picture):
		image.fill(FRAME)
		image.fill_rect(GLASS, _lit_colour if CityKit.is_a_lit_window(picture) else Color(0.1, 0.1, 0.1))
	elif picture.contains("escape"):
		image.fill_rect(Rect2i(0, 20, 64, 2), Color(0.2, 0.2, 0.2))
		image.fill_rect(Rect2i(0, 30, 64, 2), Color(0.0, 0.0, 0.0, 0.3))
	else:
		image.fill(_lit_colour)
	return image

func _glass() -> WindowGlass:
	return WindowGlass.new(0.5, _picture)

static func _laid(part: CityKit.Part, at: Vector2) -> HouseFront.Laid:
	return HouseFront.Laid.new(part, at, Vector2(0.0, 640.0))

func _test_the_pane_is_the_glass(t: TestRunner) -> void:
	var part := _window(CityKit.WindowLook.LIT_BLIND)
	var panes := _glass().of_front([_laid(part, Vector2(100.0, -64.0))] as Array[HouseFront.Laid])
	t.check(panes.size() == 1, "a lit window has a pane")
	if panes.size() != 1:
		return
	var image := panes[0].picture().get_image()
	t.check(panes[0].corner() == Vector2(100.0, -64.0) - part.ground_point(), "where the window's picture lies")
	var in_glass := image.get_pixel(30, 30)
	t.check(in_glass.a == 1.0 and in_glass.is_equal_approx(_lit_colour), "with the lit glass")
	t.check(image.get_pixel(16, 30).a == 0.0 and image.get_pixel(30, 8).a == 0.0, "and none of the frame")

func _test_a_solid_thing_over_it_takes_the_glass_and_a_shade_stays(t: TestRunner) -> void:
	var window := _window(CityKit.WindowLook.LIT_BLIND)
	var escape := CityKit.escape(CityKit.Escape.LOWEST)
	var at := Vector2(100.0, -64.0)
	# Stood so that its picture's corner lies on the window's.
	var beside := at - window.ground_point() + escape.ground_point()
	var glass := _glass()
	var panes := glass.of_front([_laid(window, at), _laid(escape, beside)] as Array[HouseFront.Laid])
	var image := panes[0].picture().get_image()
	t.check(image.get_pixel(30, 20).a == 0.0, "no glass where the iron lies over it")
	var shaded := image.get_pixel(30, 30)
	t.check(shaded.a == 1.0 and shaded.r < _lit_colour.r, "a shade over it stays in the glass")
	t.check(image.get_pixel(30, 40).is_equal_approx(image.get_pixel(30, 25)), "the rest is as it was")
	var before := glass.of_front([_laid(escape, beside), _laid(window, at)] as Array[HouseFront.Laid])
	t.check(before[0].picture().get_image().get_pixel(30, 20).a == 1.0, "what is laid before a window covers nothing")

func _test_a_dark_window_has_no_pane(t: TestRunner) -> void:
	var laid: Array[HouseFront.Laid] = []
	for look: CityKit.WindowLook in [CityKit.WindowLook.DARK_BLIND, CityKit.WindowLook.BOARDED,
			CityKit.WindowLook.BROKEN, CityKit.WindowLook.BURNT]:
		laid.append(_laid(_window(look), Vector2(0.0, -64.0)))
	t.check(_glass().of_front(laid).is_empty(), "a dark, boarded, broken or burnt window has no pane")

func _test_what_moves_shines_in_the_glass_only(t: TestRunner) -> void:
	var glass := _glass()
	var window := _window(CityKit.WindowLook.LIT_BLIND).picture()
	var moving := RoomMoves.Piece.new(&"moving-rooms/made", Rect2(), Vector2(8.0, 8.0))
	var pane := glass.of_a_piece(window, moving)
	var image := pane.picture().get_image()
	t.check(pane.corner() == Vector2(8.0, 8.0), "it lies where the piece does")
	# (22, 15) of the piece is (30, 23) of the window, in its glass; (2, 2) is (10, 10), on its frame.
	t.check(image.get_pixel(22, 15).a == 1.0 and image.get_pixel(2, 2).a == 0.0, "cut to the window's glass")
	var dark := RoomMoves.glass_of(CityKit.WindowLook.DARK_BLIND, false)
	t.check(glass.of_a_piece(window, dark) == null, "a light gone out shines nothing")
