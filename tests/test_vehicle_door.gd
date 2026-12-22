extends RefCounted
## The rule of the doors (`VehicleDoor`): what holds for every vehicle that lets somebody out, whatever its numbers.
##
## The bodies its doors are held to (`_bodies()`) are the measures of the models the pictures are made from, written here
## since the game has no vehicle of that size yet. An install that brings one into the game holds its doors to the row's own
## body with the same question (`VehicleDoor.is_in_the_side_of()`), and that vehicle's line here goes.

## A man's reach round his feet.
const REACH := 9.0
## A frame of the game, in seconds.
const FRAME := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_every_row_that_lets_men_out_has_a_door(t)
	_it_lies_in_its_vehicle(t)
	_it_opens_and_shuts(t)
	_nobody_is_in_neither_place(t)
	_which_side_shows(t)
	_he_stands_clear(t)

## How long and how wide each vehicle is that lets somebody out, in px, over whatever a man beside it has to stand clear of:
## the riot van's running boards stand out from its box.
func _bodies() -> Dictionary[EventDef.Look, Vector2]:
	return {
		EventDef.Look.FIRE_ENGINE: Vector2(185.1, 56.0),
		EventDef.Look.POLICE_CAR: Vector2(85.5, 41.8),
		EventDef.Look.RIOT_VAN: Vector2(148.0, 60.4),
		EventDef.Look.UNMARKED_VAN: Vector2(138.0, 52.0),
	}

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
			t.check(not VehicleDoor.of(row.look().picture()).is_empty(),
					"%s at heat %d lets men out and has a door for them" % [row.id(), level])
	t.check(asked > 0, "there were rows that let men out (%d)" % asked)

## Every door lies in the side of its own vehicle, and two of one side lie apart, from the nose back.
func _it_lies_in_its_vehicle(t: TestRunner) -> void:
	var bodies := _bodies()
	for look: EventDef.Look in bodies:
		var body := bodies[look]
		var nose := INF
		for door in VehicleDoor.of(look):
			t.check(door.is_in_the_side_of(body.x, body.y), "look %d: the door lies in the vehicle's side" % look)
			var spot := door.stands_at(REACH)
			t.check(spot.x + REACH < nose, "look %d: its doors come from the nose back, each with room beside it" % look)
			nose = spot.x - REACH
	var beyond := VehicleDoor.new(VehicleDoor.Way.TURNS, 90.0, 110.0, 28.0)
	t.check(not beyond.is_in_the_side_of(185.1, 56.0), "a door that reaches past the nose is not in the side")
	var behind := VehicleDoor.new(VehicleDoor.Way.SLIDES, -110.0, -90.0, 28.0)
	t.check(not behind.is_in_the_side_of(185.1, 56.0), "nor one that reaches past the tail")
	var inside := VehicleDoor.new(VehicleDoor.Way.TURNS, 65.0, 83.4, 8.5)
	t.check(not inside.is_in_the_side_of(185.1, 56.0), "nor one that lies nearer the middle than the side does")

func _both_ways() -> Array[VehicleDoor]:
	return [VehicleDoor.new(VehicleDoor.Way.TURNS, 0.0, 20.0, 30.0),
			VehicleDoor.new(VehicleDoor.Way.SLIDES, 0.0, 20.0, 30.0)]

func _it_opens_and_shuts(t: TestRunner) -> void:
	for door in _both_ways():
		t.check(door.opening(-FRAME) == 0, "a door is shut until it begins to open")
		t.check(door.opening(0.0) > 0, "and moves in the picture in which it begins")
		t.check(door.opening(door.through_after()) == door.pictures(), "it stands open when somebody comes through it")
		t.check(door.shutting(-FRAME) == door.pictures(), "it is open until it begins to shut")
		t.check(door.shutting(9.0) == 0, "and is shut in the end")
		var before := 0
		for n in ceili(door.through_after() / FRAME) + 1:
			var now := door.opening(float(n) * FRAME)
			t.check(now >= before, "it never goes back as it opens")
			before = now
	var turns := _both_ways()[0]
	t.check(turns.opening(0.0) == turns.pictures() and turns.shutting(0.0) == 0, "a door on hinges is shut or open")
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
	for heading: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		t.check(VehicleDoor.is_in_view(heading, Vector2.DOWN), "the side toward the viewer shows its door")
		t.check(not VehicleDoor.is_in_view(heading, Vector2.UP), "the vehicle hides the door on its far side")
	for heading: Vector2 in [Vector2.UP, Vector2.DOWN]:
		t.check(VehicleDoor.is_in_view(heading, Vector2.LEFT) and VehicleDoor.is_in_view(heading, Vector2.RIGHT),
				"heading up or down the screen both sides show")

## A man stands off the side, clear of an open leaf, and the next one clear of him.
func _he_stands_clear(t: TestRunner) -> void:
	for door in _both_ways():
		t.check(door.stands_at(REACH).y - REACH > 30.0, "he stands beside the vehicle and not in it")
	var leaf := 20.0 - 20.0 * cos(VehicleDoor.OPEN_ANGLE)
	t.check(_both_ways()[0].stands_at(REACH).x + REACH < leaf, "he is clear of the leaf of a door that turns")
	t.close_to(_both_ways()[1].stands_at(REACH).x, 10.0, "a door that slides leaves him the middle of its opening")
	t.check(not VehicleDoor.is_clear_after(REACH, REACH), "the next does not come out into the back of the one before")
	t.check(VehicleDoor.is_clear_after(3.0 * REACH, REACH), "and comes once he has gone on")
