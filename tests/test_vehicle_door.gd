extends RefCounted
## The rule of the doors (`VehicleDoor`): what holds for every vehicle that lets somebody out, whatever its numbers.
##
## A door is held to what its vehicle covers (`VehicleDoor.footprint()`), the one place the game keeps that until an install
## gives the vehicle's row a body of that size and asks the same question of it (`VehicleDoor.is_in_the_wall_of()`).

## A man's reach round his feet.
const REACH := 9.0
## A frame of the game, in seconds.
const FRAME := 1.0 / 60.0
## A body long and wide, for the doors made up here.
const BODY := Vector2(180.0, 60.0)
const HEADINGS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

func run(t: TestRunner) -> void:
	_every_row_that_lets_men_out_has_a_door(t)
	_it_lies_in_its_vehicle(t)
	_it_opens_and_shuts(t)
	_nobody_is_in_neither_place(t)
	_which_side_shows(t)
	_he_stands_clear(t)
	_it_is_shut_before_anybody_sets_off(t)
	_two_stand_side_by_side(t)

## Every row whose hunt lets men out of a vehicle, the escape's own van among them, is drawn as one that has a door, so no
## install can miss one.
func _every_row_that_lets_men_out_has_a_door(t: TestRunner) -> void:
	var asked := 0
	var chargers := EventCatalogue.shipped_charger_timing()
	var catalogue := EventCatalogue.new(chargers, Lattices.game())
	var rows := CatalogueRows.of(catalogue)
	rows.append(catalogue.escape_van())
	for cold in rows:
		for level: int in [0, EventDef.HEAT_INVESTIGATES_LEVEL, EventDef.HEAT_HUNTS_LEVEL]:
			var row := cold.at_heat(level, chargers)
			if row.lets_out() <= 0:
				continue
			asked += 1
			for heading in HEADINGS:
				t.check(VehicleDoor.of(row.look().picture(), heading) != null,
						"%s at heat %d lets men out and has a door for them heading %s" % [row.id(), level, heading])
	t.check(asked > 0, "there were rows that let men out (%d)" % asked)

## Every door lies in its wall of what its own vehicle covers, and whoever comes through it stands outside that.
func _it_lies_in_its_vehicle(t: TestRunner) -> void:
	for look: EventDef.Look in [EventDef.Look.FIRE_ENGINE, EventDef.Look.POLICE_CAR, EventDef.Look.RIOT_VAN,
			EventDef.Look.UNMARKED_VAN]:
		var body := VehicleDoor.footprint(look)
		for heading in HEADINGS:
			var door := VehicleDoor.of(look, heading)
			t.check(door.is_in_the_wall_of(body.x, body.y), "look %d: the door lies in the vehicle's wall" % look)
			var spot := door.stands_at(REACH).abs() - body * 0.5
			t.check(maxf(spot.x, spot.y) > REACH, "look %d: he stands beside the vehicle and not in it" % look)
	for wall: VehicleDoor.Wall in [VehicleDoor.Wall.SIDE, VehicleDoor.Wall.BACK]:
		var reaches := (BODY.x if wall == VehicleDoor.Wall.SIDE else BODY.y) * 0.5
		var made := func(from: float, to: float) -> VehicleDoor:
			return VehicleDoor.new(VehicleDoor.Way.TURNS, wall, BODY, from, to)
		var inside: VehicleDoor = made.call(-10.0, 10.0)
		t.check(inside.is_in_the_wall_of(BODY.x, BODY.y), "a door in the middle of a wall is in it")
		t.check(not inside.is_in_the_wall_of(BODY.x - 8.0, BODY.y - 8.0), "and not in that of a smaller vehicle")
		t.check(not inside.is_in_the_wall_of(BODY.x + 8.0, BODY.y + 8.0), "nor in that of a larger one")
		var beyond: VehicleDoor = made.call(reaches - 10.0, reaches + 10.0)
		t.check(not beyond.is_in_the_wall_of(BODY.x, BODY.y), "nor is one in it that reaches past its end")
		var behind: VehicleDoor = made.call(-reaches - 10.0, -reaches + 10.0)
		t.check(not behind.is_in_the_wall_of(BODY.x, BODY.y), "nor one that reaches past the other")
	var proud := VehicleDoor.new(VehicleDoor.Way.SLIDES, VehicleDoor.Wall.SIDE, BODY, -10.0, 10.0, 3.0)
	var plain := VehicleDoor.new(VehicleDoor.Way.SLIDES, VehicleDoor.Wall.SIDE, BODY, -10.0, 10.0)
	t.check(proud.is_in_the_wall_of(BODY.x, BODY.y), "a board under the door does not take it out of its wall")
	t.close_to(proud.stands_at(REACH).y - plain.stands_at(REACH).y, 3.0, "and he stands clear of it")

func _both_ways() -> Array[VehicleDoor]:
	return [VehicleDoor.new(VehicleDoor.Way.TURNS, VehicleDoor.Wall.SIDE, BODY, 0.0, 20.0),
			VehicleDoor.new(VehicleDoor.Way.SLIDES, VehicleDoor.Wall.SIDE, BODY, 0.0, 20.0)]

func _it_opens_and_shuts(t: TestRunner) -> void:
	for door in _both_ways():
		t.check(door.opening(-FRAME) == 0, "a door is shut until it begins to open")
		t.check(door.opening(0.0) > 0, "and moves in the picture in which it begins")
		t.check(door.opening(door.through_after()) == door.pictures(), "it stands open when somebody comes through it")
		var before := 0
		for n in ceili(door.through_after() / FRAME) + 1:
			var now := door.opening(float(n) * FRAME)
			t.check(now >= before, "it never goes back as it opens")
			before = now
	var turns := _both_ways()[0]
	t.check(turns.opening(-FRAME) == 0 and turns.opening(0.0) == turns.pictures(), "a door on hinges is shut or open")
	var slides := _both_ways()[1]
	var seen: Dictionary[int, bool] = {}
	for n in ceili(slides.through_after() / FRAME) + 1:
		seen[slides.opening(float(n) * FRAME)] = true
	t.check(seen.size() == slides.pictures(), "each picture of a sliding door gets its turn at 60 frames a second")

## Out: in the seat until one frame, outside from that frame on, the door open in it. In: the other way round, at the same time.
func _nobody_is_in_neither_place(t: TestRunner) -> void:
	for door in _both_ways():
		for goes: VehicleDoor.Goes in [VehicleDoor.Goes.OUT, VehicleDoor.Goes.IN]:
			var starts_outside := goes == VehicleDoor.Goes.IN
			t.check(door.is_outside(goes, 0.0) == starts_outside, "the door begins to open with him where he was")
			var changes := 0
			var was := starts_outside
			for n in 60:
				var at := float(n) * FRAME
				var now := door.is_outside(goes, at)
				if now != was:
					changes += 1
					t.check(door.opening(at) == door.pictures(), "he goes through a door that stands open")
				was = now
			t.check(changes == 1 and was != starts_outside, "he goes through it once")

func _which_side_shows(t: TestRunner) -> void:
	var side := _both_ways()[0]
	var back := VehicleDoor.new(VehicleDoor.Way.TURNS, VehicleDoor.Wall.BACK, BODY, -20.0, 20.0)
	for heading: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		t.check(side.is_in_view(heading, Vector2.DOWN), "the side toward the viewer shows its door")
		t.check(not side.is_in_view(heading, Vector2.UP), "the vehicle hides the door on its far side")
	for heading: Vector2 in [Vector2.UP, Vector2.DOWN]:
		t.check(side.is_in_view(heading, Vector2.LEFT) and side.is_in_view(heading, Vector2.RIGHT),
				"heading up or down the screen the leaves of both sides show")
	t.check(back.is_in_view(Vector2.UP, Vector2.LEFT), "heading up the screen the back shows")
	t.check(not back.is_in_view(Vector2.DOWN, Vector2.LEFT), "heading down it the vehicle hides its back")

## A man stands off the side, clear of an open leaf.
func _he_stands_clear(t: TestRunner) -> void:
	for door in _both_ways():
		t.check(door.stands_at(REACH).y - REACH > BODY.y * 0.5, "he stands beside the vehicle and not in it")
	var leaf := 20.0 - 20.0 * cos(VehicleDoor.OPEN_ANGLE)
	t.check(_both_ways()[0].stands_at(REACH).x + REACH < leaf, "he is clear of the leaf of a door that turns")
	t.close_to(_both_ways()[1].stands_at(REACH).x, 10.0, "a door that slides leaves him the middle of its opening")

## **Drawn by a clock that need not land on any of the door's moments**, at the game's 30 ticks a second and at 60, from
## the tick it opens in or from between two ticks: the door stands open in the first picture somebody is through it in and
## in no later one, a door on hinges is shut in the very next, a sliding one within its slide, and all of it long before a
## man who got out with his hand raised runs.
func _it_is_shut_before_anybody_sets_off(t: TestRunner) -> void:
	for door in _both_ways():
		for rate: float in [30.0, 60.0]:
			var step := 1.0 / rate
			for late: float in [0.0, 0.37, 0.99]:
				var passage := door.passage()
				var first := -1.0
				var open_in_the_first := false
				var open_later := 0
				var next := -1
				var shut_from := INF
				for n in ceili((door.through_after() + Tuning.WARNING_ALONE_MAX) / step):
					var at := (float(n) + late) * step
					var through := door.is_outside(VehicleDoor.Goes.OUT, at)
					var picture := passage.picture(at)
					if not through:
						t.check(picture == door.opening(at), "until they are through it, it shows its opening")
					elif first < 0.0:
						first = at
						open_in_the_first = picture == door.pictures()
					else:
						if next < 0:
							next = picture
						if picture == door.pictures():
							open_later += 1
						if picture == 0:
							shut_from = minf(shut_from, at)
				var told := "(%d ticks a second, %.2f of one late)" % [roundi(rate), late]
				t.check(first >= 0.0 and open_in_the_first, "it stands open in the first picture %s" % told)
				t.check(open_later == 0, "and in no later one %s" % told)
				if door.pictures() == 1:
					t.check(next == 0, "a door on hinges is shut in the very next %s" % told)
				t.check(shut_from - first < VehicleDoor.SLIDE_TAKES + step, "it is soon shut %s" % told)
				t.check(shut_from - first < Tuning.WARNING_ALONE_MAX, "and before he runs %s" % told)

## Two who get out of one door: apart from each other, as far out as one alone and so no farther into the street, about
## the place one alone takes, beside the vehicle, and clear of the leaf of a door that turns in a side.
func _two_stand_side_by_side(t: TestRunner) -> void:
	var doors := _both_ways()
	doors.append(VehicleDoor.new(VehicleDoor.Way.TURNS, VehicleDoor.Wall.BACK, BODY, -20.0, 20.0))
	var leaf := 20.0 - 20.0 * cos(VehicleDoor.OPEN_ANGLE)
	for i in doors.size():
		var door := doors[i]
		var one := door.stands_at(REACH)
		var first := door.stands_at(REACH, 0, 2)
		var second := door.stands_at(REACH, 1, 2)
		t.check(first.distance_to(second) > 2.0 * REACH, "neither stands over the other")
		for spot: Vector2 in [first, second]:
			var clear := spot.abs() - BODY * 0.5
			t.check(maxf(clear.x, clear.y) > REACH, "each stands beside the vehicle and not in it")
		if i < 2:
			t.check(is_equal_approx(first.y, one.y) and is_equal_approx(second.y, one.y), "neither stands farther out")
		else:
			t.check(is_equal_approx(first.x, one.x) and is_equal_approx(second.x, one.x), "neither stands farther back")
			t.check(absf(first.y) < 20.0 and absf(second.y) < 20.0, "each stands before the open back")
	var turns := doors[0]
	t.check(turns.stands_at(REACH, 1, 2).x + REACH < leaf, "the front one is clear of the leaf of a door that turns")
	var slides := doors[1]
	t.close_to((slides.stands_at(REACH, 0, 2).x + slides.stands_at(REACH, 1, 2).x) * 0.5, slides.stands_at(REACH).x,
			"the two are about the middle of the opening")
