extends RefCounted
## `WindowRooms`, the table a house deals its windows from: what a light going on or off, a fire escape and the
## bars of a ground floor may rest on. `CityKit`'s rows and the pictures are data, read as they are.

const FOLDER := "res://art/illustrated/house-fronts"
## The windows nobody lives behind, which belong to no room.
const NO_ROOM: Array[CityKit.WindowLook] = [
	CityKit.WindowLook.BOARDED, CityKit.WindowLook.BROKEN, CityKit.WindowLook.BURNT,
	CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, CityKit.WindowLook.SEALED, CityKit.WindowLook.TALL_BURNT,
	CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE,
]

func run(t: TestRunner) -> void:
	_test_every_window_is_one_rooms(t)
	_test_a_window_keeps_its_place_as_its_light_goes(t)
	_test_the_light_is_brighter_than_the_dark(t)
	_test_water_holds_a_column_strongest(t)

func _every_look() -> Array[WindowRooms.Look]:
	var looks := WindowRooms.tall_looks()
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		looks.append_array(WindowRooms.looks(kind))
	return looks

## Each picture of a window somebody lives behind is one look's and on one side of it, so no dealt window shows
## another room when its light goes, and no picture is left that no house would show.
func _test_every_window_is_one_rooms(t: TestRunner) -> void:
	var times: Dictionary[CityKit.WindowLook, int] = {}
	for look in _every_look():
		for shown: CityKit.WindowLook in [look.lit(), look.dark()]:
			times[shown] = times.get(shown, 0) + 1
	for shown: CityKit.WindowLook in CityKit.WindowLook.values():
		var due := 0 if shown in NO_ROOM else 1
		t.check(times.get(shown, 0) == due, "%s is %d look's" % [_name_of(shown), due])

## A look's two pictures are allowed the same places: a dealt window is never one its fire escape or its ground
## floor takes only while its light is on.
func _test_a_window_keeps_its_place_as_its_light_goes(t: TestRunner) -> void:
	for look in _every_look():
		var name := _name_of(look.lit())
		t.check(CityKit.has_bars(look.lit()) == CityKit.has_bars(look.dark()), "%s has its bars in the dark too" % name)
		t.check(CityKit.stands_behind_an_escape(look.lit()) == CityKit.stands_behind_an_escape(look.dark()),
				"%s stands behind a landing in both or in neither" % name)
		t.check(CityKit.window(look.lit(), false).openings() == CityKit.window(look.dark(), false).openings(),
				"%s keeps its opening" % name)

func _test_the_light_is_brighter_than_the_dark(t: TestRunner) -> void:
	for look in _every_look():
		for barred: bool in [false, true]:
			if barred and not CityKit.has_bars(look.lit()):
				continue
			var lit := _brightness(CityKit.window(look.lit(), barred))
			var dark := _brightness(CityKit.window(look.dark(), barred))
			t.check(lit > dark, "%s is brighter than its dark picture (%.2f, %.2f)" % [_name_of(look.lit()), lit, dark])

## The pipes decide where a kitchen and a bathroom are, so each lies over its like more often than any room without
## water, and none always.
func _test_water_holds_a_column_strongest(t: TestRunner) -> void:
	for wet: WindowRooms.Kind in [WindowRooms.Kind.KITCHEN, WindowRooms.Kind.BATHROOM]:
		t.check(WindowRooms.stays_in_its_column(wet) < 1.0, "a home may have its water elsewhere")
		for dry: WindowRooms.Kind in [WindowRooms.Kind.LIVING_ROOM, WindowRooms.Kind.BEDROOM, WindowRooms.Kind.STUDY,
				WindowRooms.Kind.COVERED]:
			t.check(WindowRooms.stays_in_its_column(wet) > WindowRooms.stays_in_its_column(dry),
					"water holds a column stronger than %s" % WindowRooms.Kind.find_key(dry))

func _name_of(look: CityKit.WindowLook) -> String:
	return String(CityKit.WindowLook.find_key(look)).to_lower()

## How bright the brightest tenth of what one sees through a window is: the light itself. The mean would not do, since
## lit shutters hold their slats open and are darker between the glints.
func _brightness(part: CityKit.Part) -> float:
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, String(part.picture()).get_file()])
	var hole := part.openings()[0]
	var here := Rect2i(Rect2(hole.position + part.ground_point(), hole.size))
	var seen: Array[float] = []
	for y in range(here.position.y, here.end.y):
		for x in range(here.position.x, here.end.x):
			seen.append(image.get_pixel(x, y).get_luminance())
	seen.sort()
	var brightest := seen.slice(seen.size() * 9 / 10)
	var sum := 0.0
	for light: float in brightest:
		sum += light
	return sum / brightest.size()
