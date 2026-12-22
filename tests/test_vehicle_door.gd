extends RefCounted
## The rule of the doors (`VehicleDoor`): what holds for every vehicle that lets somebody out, whatever its numbers.

## A man's reach round his feet, and the two men of the riot van from one another.
const REACH := 9.0
const APART := 28.0

func run(t: TestRunner) -> void:
	_every_row_that_lets_men_out_has_a_door(t)
	_it_opens_and_shuts(t)
	_which_side_shows(t)
	_he_stands_clear(t)

## Every row whose hunt lets men out of a vehicle is drawn as one that has a door, so no install can miss one.
func _every_row_that_lets_men_out_has_a_door(t: TestRunner) -> void:
	var asked := 0
	var chargers := EventCatalogue.shipped_charger_timing()
	for cold in CatalogueRows.of(EventCatalogue.new(chargers, Lattices.game())):
		for level: int in [0, EventDef.HEAT_INVESTIGATES_LEVEL, EventDef.HEAT_HUNTS_LEVEL]:
			var row := cold.at_heat(level, chargers)
			if row.lets_out() <= 0:
				continue
			asked += 1
			t.check(not VehicleDoor.of(row.look().picture()).is_empty(),
					"%s at heat %d lets men out and has a door for them" % [row.id(), level])
	t.check(asked > 0, "there were rows that let men out (%d)" % asked)

func _it_opens_and_shuts(t: TestRunner) -> void:
	t.check(VehicleDoor.opening(0.0) == 0, "a door that begins to open is shut")
	t.check(VehicleDoor.opening(VehicleDoor.TAKES - 0.01) < VehicleDoor.PICTURES,
			"it is not open before its time, so nobody is out before there is a way out")
	t.check(VehicleDoor.opening(VehicleDoor.TAKES) == VehicleDoor.PICTURES, "it is open when its time is up")
	t.check(VehicleDoor.shutting(0.0) == VehicleDoor.PICTURES and VehicleDoor.shutting(VehicleDoor.TAKES) == 0,
			"it shuts from open to shut in the same time")
	t.check(VehicleDoor.opening(-1.0) == 0 and VehicleDoor.opening(9.0) == VehicleDoor.PICTURES,
			"before and after its time it stands still")

func _which_side_shows(t: TestRunner) -> void:
	for heading: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		t.check(VehicleDoor.is_in_view(heading, Vector2.DOWN), "the side toward the viewer shows its door")
		t.check(not VehicleDoor.is_in_view(heading, Vector2.UP), "the vehicle hides the door on its far side")
	for heading: Vector2 in [Vector2.UP, Vector2.DOWN]:
		t.check(VehicleDoor.is_in_view(heading, Vector2.LEFT) and VehicleDoor.is_in_view(heading, Vector2.RIGHT),
				"heading up or down the screen both sides show")

## A man stands off the side, clear of an open leaf, and two stand clear of each other.
func _he_stands_clear(t: TestRunner) -> void:
	for look: EventDef.Look in [EventDef.Look.FIRE_ENGINE, EventDef.Look.POLICE_CAR, EventDef.Look.RIOT_VAN,
			EventDef.Look.UNMARKED_VAN]:
		var nose := INF
		for door in VehicleDoor.of(look):
			var alone := door.stands_at(REACH)
			t.check(alone.y > 2.0 * REACH, "%s: he stands beside the vehicle and not in it" % door.called())
			t.check(alone.x < nose, "%s: its doors come from the nose back" % door.called())
			nose = alone.x
			var first := door.stands_at(REACH, 0, 2, APART)
			var second := door.stands_at(REACH, 1, 2, APART)
			t.close_to(second.x - first.x, APART, "%s: two men stand apart" % door.called())
	var turns := VehicleDoor.new(&"door", VehicleDoor.Way.TURNS, 0.0, 20.0, 30.0)
	var leaf := 20.0 - 20.0 * cos(VehicleDoor.OPEN_ANGLE)
	t.check(turns.stands_at(REACH).x + REACH < leaf, "he is clear of the leaf of a door that turns")
	t.check(turns.stands_at(REACH, 1, 2, APART).x + REACH < leaf, "and so is the nearer of two")
	var slides := VehicleDoor.new(&"door", VehicleDoor.Way.SLIDES, 0.0, 20.0, 30.0)
	t.close_to(slides.stands_at(REACH).x, 10.0, "a door that slides leaves him the middle of its opening")
