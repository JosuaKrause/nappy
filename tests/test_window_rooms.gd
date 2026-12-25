extends RefCounted
## `WindowRooms`, the table a house deals its windows from: what a light going on or off, a fire escape and the
## bars of a ground floor may rest on. `CityKit`'s rows, the pictures and the models' own table beside them
## (`places.json`, which the render writes) are data, read as they are.

const FOLDER := "res://art/illustrated/house-fronts"
## The windows nobody lives behind, which belong to no room.
const NO_ROOM: Array[CityKit.WindowLook] = [
	CityKit.WindowLook.BOARDED, CityKit.WindowLook.BROKEN, CityKit.WindowLook.BURNT,
	CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, CityKit.WindowLook.SEALED, CityKit.WindowLook.TALL_BURNT,
	CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE,
]

## The windows whose room does not tell, which look the same in either home beside the stairs.
const NO_SIDE: Array[WindowRooms.Kind] = [WindowRooms.Kind.COVERED, WindowRooms.Kind.COOLED]

func run(t: TestRunner) -> void:
	_test_every_window_is_one_looks(t)
	_test_a_window_keeps_its_room_as_its_light_goes(t)
	_test_two_windows_of_a_room_stand_as_it_has_them(t)
	_test_a_kinds_rooms_are_of_its_kind(t)
	_test_a_mirrored_room_is_the_same_the_other_way_round(t)
	_test_a_window_keeps_its_place_as_its_light_goes(t)
	_test_the_light_is_brighter_than_the_dark(t)
	_test_water_holds_a_column_strongest(t)

## Every room once: a covered window has no side, so its mirrored one is the same again.
func _every_room() -> Array[WindowRooms.Room]:
	var rooms := WindowRooms.tall_rooms()
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		rooms.append_array(WindowRooms.rooms(kind, false))
		if kind not in NO_SIDE:
			rooms.append_array(WindowRooms.rooms(kind, true))
	return rooms

## Every look of a room, and the one that stands in its place where something moves in it.
func _every_look() -> Array[WindowRooms.Look]:
	var looks: Array[WindowRooms.Look] = []
	for room in _every_room():
		for look in room.looks():
			looks.append(look)
			if RoomMoves.stands_as(look).lit() != look.lit():
				looks.append(RoomMoves.stands_as(look))
	return looks

## Each picture of a window somebody lives behind is one look's and on one side of it, so no picture is left that no
## house would show, and none stands for two rooms.
func _test_every_window_is_one_looks(t: TestRunner) -> void:
	var times: Dictionary[CityKit.WindowLook, int] = {}
	for look in _every_look():
		for shown: CityKit.WindowLook in [look.lit(), look.dark()]:
			times[shown] = times.get(shown, 0) + 1
	for shown: CityKit.WindowLook in CityKit.WindowLook.values():
		var due := 0 if shown in NO_ROOM else 1
		t.check(times.get(shown, 0) == due, "%s is %d look's" % [_name_of(shown), due])

## A look's two pictures are rendered from one model, its lamps on and off, so a window shows the same room when its
## light goes, its shutters and curtains as they were. Which model a picture is of is told by its render.
func _test_a_window_keeps_its_room_as_its_light_goes(t: TestRunner) -> void:
	var places := _models_places()
	for look in _every_look():
		for barred: bool in [false, true]:
			if barred and not CityKit.has_bars(look.lit()):
				continue
			var lit := _place_of(places, CityKit.window(look.lit(), barred))
			var dark := _place_of(places, CityKit.window(look.dark(), barred))
			t.check(_room_of(lit) != "" and _room_of(lit) == _room_of(dark) and _bay_of(lit) == _bay_of(dark),
					"%s keeps its room in the dark%s ('%s', '%s')" % [_name_of(look.lit()),
					" behind bars" if barred else "", _room_of(lit), _room_of(dark)])

## The windows beside each other show one room, in the order the room has them, so what stands in it runs on from one to
## the next.
func _test_two_windows_of_a_room_stand_as_it_has_them(t: TestRunner) -> void:
	var places := _models_places()
	var wide := 0
	for room in _every_room():
		var looks := room.looks()
		wide += 1 if looks.size() > 1 else 0
		for bay in looks.size():
			var place := _place_of(places, CityKit.window(looks[bay].lit(), false))
			t.check(_bay_of(place) == bay, "%s is window %d of its room" % [_name_of(looks[bay].lit()), bay])
			t.check(_room_of(place) == _room_of(_place_of(places, CityKit.window(looks[0].lit(), false))),
					"%s is in the room of the window beside it" % _name_of(looks[bay].lit()))
	t.check(wide > 0, "some rooms have two windows")

## A house stacks a column's kind of room, so each room stands under its own kind: its model's name begins with the
## kind's. A covered window and one with a machine are no modelled room, and their models are named for what hangs.
func _test_a_kinds_rooms_are_of_its_kind(t: TestRunner) -> void:
	var places := _models_places()
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		if kind in NO_SIDE:
			continue
		var word := String(WindowRooms.Kind.find_key(kind)).to_lower().get_slice("_", 0)
		for mirrored: bool in [false, true]:
			for room in WindowRooms.rooms(kind, mirrored):
				for look in room.looks():
					var model := _room_of(_place_of(places, CityKit.window(look.lit(), false)))
					t.check(model.begins_with(word + "_"),
							"%s, a room of kind %s, is of the model '%s'" % [_name_of(look.lit()), word, model])

## A home on the other side of the stairs has the same rooms, so a kind's rooms come in the same order both ways.
func _test_a_mirrored_room_is_the_same_the_other_way_round(t: TestRunner) -> void:
	var places := _models_places()
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		var plain := WindowRooms.rooms(kind, false)
		var mirrored := WindowRooms.rooms(kind, true)
		t.check(plain.size() == mirrored.size(), "%s has as many rooms mirrored" % WindowRooms.Kind.find_key(kind))
		for n in mini(plain.size(), mirrored.size()):
			var due := _room_of(_place_of(places, CityKit.window(plain[n].looks()[0].lit(), false)))
			var shown := _room_of(_place_of(places, CityKit.window(mirrored[n].looks()[0].lit(), false)))
			t.check(shown == (due if kind in NO_SIDE else due + ", mirrored"), "%s is %s mirrored" % [shown, due])

func _models_places() -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(FOLDER + "/places.json")) != OK:
		return {}
	return json.data

func _place_of(places: Dictionary, part: CityKit.Part) -> Dictionary:
	return places.get(String(part.picture()).get_file(), {})

## The model of the room a window's picture was rendered from, empty where the render names none.
func _room_of(place: Dictionary) -> String:
	return place.get("room", "")

## Which of its room's windows it is, from the west. A covered window is the only one of its own.
func _bay_of(place: Dictionary) -> int:
	return int(float(place.get("bay", 0.0)))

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

## The pipes decide where a kitchen and a bathroom are, so each lies over its like more often than any other kind of
## window, one with a cooling machine too, and none always.
func _test_water_holds_a_column_strongest(t: TestRunner) -> void:
	var with_water: Array[WindowRooms.Kind] = [WindowRooms.Kind.KITCHEN, WindowRooms.Kind.BATHROOM]
	for wet in with_water:
		t.check(WindowRooms.stays_in_its_column(wet) < 1.0, "a home may have its water elsewhere")
		for dry: WindowRooms.Kind in WindowRooms.Kind.values():
			if dry in with_water:
				continue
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
