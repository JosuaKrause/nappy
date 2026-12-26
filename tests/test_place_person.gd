extends RefCounted
## `PlacePerson`: somebody who stays at one place, and which of their pictures shows when. Data, so nothing is mocked.

const STEP := 0.1
const ROUND: Array[int] = [0, 0, 1, 2, 1]

func run(t: TestRunner) -> void:
	_test_a_picture_shows_for_its_step_and_the_round_begins_again(t)
	_test_who_begins_later_is_that_many_steps_ahead(t)
	_test_every_picture_of_the_round_is_listed_once(t)
	_test_a_shadow_is_the_pictures_own(t)

func _test_a_picture_shows_for_its_step_and_the_round_begins_again(t: TestRunner) -> void:
	var one := PlacePerson.new("somebody", Vector2.ZERO, ROUND, STEP)
	for around: int in [0, 1, 7]:
		for step in ROUND.size():
			for within: float in [0.02, 0.08]:
				var now := (around * ROUND.size() + step) * STEP + within
				t.check(one.picture(now) == "somebody_%03d" % ROUND[step], "round %d, step %d: %s" % [around, step, one.picture(now)])

func _test_who_begins_later_is_that_many_steps_ahead(t: TestRunner) -> void:
	var first := PlacePerson.new("somebody", Vector2.ZERO, ROUND, STEP)
	var ahead := PlacePerson.new("somebody", Vector2.ZERO, ROUND, STEP, 3)
	for step in ROUND.size() * 2:
		var now := (step + 0.5) * STEP
		t.check(ahead.picture(now) == first.picture(now + 3 * STEP), "three steps ahead at step %d" % step)

func _test_every_picture_of_the_round_is_listed_once(t: TestRunner) -> void:
	var one := PlacePerson.new("somebody", Vector2.ZERO, ROUND, STEP)
	t.check(one.pictures() == (["somebody_000", "somebody_001", "somebody_002"] as Array[String]), "three pictures: %s" % [one.pictures()])

func _test_a_shadow_is_the_pictures_own(t: TestRunner) -> void:
	var one := PlacePerson.new("somebody", Vector2.ZERO, ROUND, STEP)
	t.check(not one.has_shadows(), "nobody has a shadow of their own unless it is said")
	one.with_shadows(Vector2(3.0, 4.0))
	t.check(one.has_shadows() and one.shadow(2.5 * STEP) == &"somebody_001_shadow", "the shadow of the picture that shows")
