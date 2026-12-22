extends RefCounted
## When a pole of day 12's barrier leaves an officer's hand (`CordonStringer`). **His real figure stands in it, with
## the poles**, since what is asked is what passes between his hand and them: the hand's own timing is
## `tests/test_dropping_arm.gd`'s and a pole's fall `tests/test_cordon_pole.gd`'s.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const PLACE := Vector2(100, 60)
const PACE := 60.0

func run(t: TestRunner) -> void:
	_test_he_lets_a_pole_go_shortly_before_its_place(t)
	_test_an_empty_hand_lets_nothing_go(t)
	_test_a_pole_that_is_due_stands_or_falls(t)
	_test_two_officers_never_put_two_poles_at_one_place(t)

## An officer in a world of his own, coming from the left with the barrier at his left.
class Case extends RefCounted:
	var world := WorldContext.new()
	var officer := CordonOfficer.new()
	var poles: CordonStringer.Poles
	var stringer: CordonStringer

	func _init(t: TestRunner, at: Vector2) -> void:
		t.add_child(world)
		var atlas := RecordingAtlas.new()
		officer.use_atlas(atlas)
		officer.carry_poles(false, HandPlaces.new())
		officer.position = at
		world.add_entity(officer)
		officer.walk(Vector2.RIGHT, 2.0, 0.03)
		poles = CordonStringer.Poles.new(world, atlas)
		stringer = CordonStringer.new(officer, poles, world, atlas)

## Whether a pole is still on its way: the tape's fastening on it is not yet over its place.
static func _is_falling(pole: CordonPole) -> bool:
	return pole.fastening() != pole.position - Vector2(0.0, CordonPole.HOUSING)

func _test_he_lets_a_pole_go_shortly_before_its_place(t: TestRunner) -> void:
	var case := Case.new(t, PLACE + Vector2(-20, 16))
	case.stringer.come_toward(PLACE, 20.0, PACE, true)
	t.check(case.poles.at(PLACE) == null, "20 px of his walk before it he still holds it")
	case.stringer.come_toward(PLACE, 10.0, PACE, true)
	var pole := case.poles.at(PLACE)
	t.check(pole != null and _is_falling(pole), "10 px before it, it falls")
	t.check(not case.officer.has_a_pole_ready(), "and his hand is empty")
	case.world.free()

func _test_an_empty_hand_lets_nothing_go(t: TestRunner) -> void:
	var case := Case.new(t, PLACE + Vector2(-10, 16))
	case.officer.let_go(true)
	case.stringer.come_toward(PLACE, 10.0, PACE, true)
	t.check(case.poles.at(PLACE) == null, "he drops none while the next is not in his hand")
	case.world.free()

func _test_a_pole_that_is_due_stands_or_falls(t: TestRunner) -> void:
	var beside := Case.new(t, PLACE + Vector2(0, 16))
	beside.stringer.plant(PLACE, true)
	var dropped := beside.poles.at(PLACE)
	t.check(dropped != null and _is_falling(dropped), "beside its place with a pole in hand he drops it")
	beside.world.free()
	var past := Case.new(t, PLACE + Vector2(90, 16))
	past.stringer.plant(PLACE, true)
	var stands := past.poles.at(PLACE)
	t.check(stands != null and not _is_falling(stands), "and it simply stands where he has walked on")
	t.check(past.officer.has_a_pole_ready(), "with his own still in his hand")
	past.world.free()

func _test_two_officers_never_put_two_poles_at_one_place(t: TestRunner) -> void:
	var case := Case.new(t, PLACE + Vector2(-10, 16))
	case.stringer.come_toward(PLACE, 10.0, PACE, true)
	var first := case.poles.at(PLACE)
	case.stringer.plant(PLACE, true)
	case.stringer.plant(PLACE + Vector2(0.4, 0), true)
	var there := 0
	for node in case.world.layers().node(DrawLayer.Layer.ENTITIES).get_children():
		there += 1 if node is CordonPole else 0
	t.check(there == 1 and case.poles.at(PLACE) == first, "a place that has its pole gets no other (%d)" % there)
	case.world.free()
