extends RefCounted
## `RoomMoves`, the table of what moves behind the windows, against its own pictures, and `LightTurns`, when a room's light
## goes on and off: the two halves of what a window shows at a moment, both plain data and arithmetic.

const FOLDER := "res://art/"
## Two renders of one thing differ by up to this in a channel, which no eye sees.
const _NOISE := 2.5 / 255.0

func run(t: TestRunner) -> void:
	_test_every_picture_is_there_and_lies_in_the_window(t)
	_test_a_light_changes_nothing_outside_the_glass(t)
	_test_the_light_waits(t)
	_test_the_days_own_light_wins(t)

func _picture(name: StringName) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(FOLDER + String(name) + ".png"))

func _test_every_picture_is_there_and_lies_in_the_window(t: TestRunner) -> void:
	var used: Dictionary[String, bool] = {}
	var astray: Array[String] = []
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		var turn := RoomMoves.turn_of(look)
		if turn == 0.0:
			continue
		var window := Rect2(Vector2.ZERO, _picture(CityKit.window(look, false).picture()).get_size())
		for step in roundi(turn / RoomMoves.STEP):
			var piece := RoomMoves.piece_at(look, (step + 0.5) * RoomMoves.STEP)
			t.check(piece == RoomMoves.piece_at(look, (step + 0.5) * RoomMoves.STEP + turn), "the turn begins again")
			if piece == null:
				continue
			used[String(piece.picture()).get_file()] = true
			if not window.encloses(Rect2(piece.corner(), _picture(piece.picture()).get_size())):
				astray.append(String(piece.picture()))
	t.check(astray.is_empty(), "every part lies in its window (%s do not)" % ", ".join(astray))
	var idle: Array[String] = []
	for file in DirAccess.get_files_at("res://art/illustrated/moving-rooms"):
		if file.ends_with(".png") and not used.has(file.get_basename()):
			idle.append(file)
	t.check(not used.is_empty() and idle.is_empty(), "every picture is seen in some turn (%s are not)" % ", ".join(idle))

## A light that changes lays the glass of the other picture over the window: outside it the two are the same, and inside
## nothing shows through.
func _test_a_light_changes_nothing_outside_the_glass(t: TestRunner) -> void:
	var glass := Rect2i(RoomMoves.THE_GLASS)
	var rooms := 0
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		for mirrored: bool in [false, true]:
			for room in WindowRooms.rooms(kind, mirrored):
				var lit: Array[CityKit.WindowLook] = []
				for look in room.looks():
					lit.append(look.lit())
				if RoomMoves.Kind.LIGHT not in RoomMoves.in_a_room(lit):
					continue
				for look in room.looks():
					rooms += 1
					var on := _picture(CityKit.window(look.lit(), false).picture())
					var off := _picture(CityKit.window(look.dark(), false).picture())
					var wrong := 0
					for y in on.get_height():
						for x in on.get_width():
							var inside := glass.has_point(Vector2i(x, y))
							if not inside and _apart(on.get_pixel(x, y), off.get_pixel(x, y)) > _NOISE \
									or inside and minf(on.get_pixel(x, y).a, off.get_pixel(x, y).a) < 1.0:
								wrong += 1
					t.check(wrong == 0, "%s changes in its glass alone (%d px)" % [CityKit.WindowLook.find_key(look.lit()), wrong])
	t.check(rooms > 0, "there were rooms with a light to ask (%d)" % rooms)

## How far apart two pixels of one place are, in the channel they differ most in.
func _apart(one: Color, other: Color) -> float:
	var by := one - other
	return maxf(maxf(absf(by.r), absf(by.g)), maxf(absf(by.b), absf(by.a)))

func _test_the_light_waits(t: TestRunner) -> void:
	var soonest := INF
	var longest := 0.0
	var first: Dictionary[float, bool] = {}
	for room in 20:
		var turns := LightTurns.new(room)
		var last := -1.0
		var was := false
		for second in 3600:
			if turns.is_changed(false, second) == was:
				continue
			was = not was
			if last < 0.0:
				first[second] = true
			else:
				soonest = minf(soonest, second - last)
				longest = maxf(longest, second - last)
			last = second
	t.check(soonest >= 119.0 and longest <= 361.0, "a light waits two to six minutes (%.0f to %.0f s)" % [soonest, longest])
	t.check(first.size() > 10, "the rooms do not change together (%d moments of 20)" % first.size())

func _test_the_days_own_light_wins(t: TestRunner) -> void:
	for room in 20:
		var turns := LightTurns.new(room)
		var second := 0.0
		while not turns.is_changed(false, second):
			second += 1.0
		t.check(not turns.is_changed(true, second), "a light that dusk turns on is on")
