extends RefCounted
## What the man a van lets out is answered by the crowd (`PassersBy`): nobody until the composition
## root hands in its three answers, and then what the crowd answers, asked each time.

func run(t: TestRunner) -> void:
	var nobody := PassersBy.new()
	t.check(nobody.nearest(Vector2.ZERO, 500.0, Rect2()) == Vector2.INF
			and nobody.the_one_at(Vector2.ZERO, 500.0) == Vector2.INF and nobody.take(Vector2.ZERO, 500.0) == null,
			"with no crowd handed in, there is nobody to run at, to keep running at or to take")
	var asked: Array[String] = []
	var crowd := PassersBy.new()
	crowd.use(func(to: Vector2, within: float, inside: Rect2) -> Vector2:
				asked.append("nearest %s %.0f %s" % [to, within, inside])
				return Vector2(10.0, 0.0),
			func(at: Vector2, within: float) -> Vector2:
				asked.append("the one at %s %.0f" % [at, within])
				return at + Vector2(1.0, 0.0),
			func(at: Vector2, within: float) -> PasserBy:
				asked.append("take %s %.0f" % [at, within])
				return PasserBy.standing_at(at, Color.RED))
	var view := Rect2(-50.0, -50.0, 100.0, 100.0)
	t.check(crowd.nearest(Vector2(1.0, 2.0), 160.0, view) == Vector2(10.0, 0.0),
			"it answers where the crowd says the nearest walker stands")
	t.check(crowd.the_one_at(Vector2(10.0, 0.0), 24.0) == Vector2(11.0, 0.0),
			"it answers where the walker he already runs at stands now")
	var taken := crowd.take(Vector2(10.0, 0.0), 22.0)
	t.check(taken != null and taken.place() == Vector2(10.0, 0.0) and taken.coat() == Color.RED,
			"and gives up the walker the crowd gives up, in their coat")
	t.check(asked.size() == 3 and asked[0].contains("160") and asked[1].contains("24") and asked[2].contains("22"),
			"each question reaches the crowd with its own radius")
	var later := PassersBy.new()
	t.check(later.nearest(Vector2.ZERO, 1.0, view) == Vector2.INF, "a second, unhanded one still answers nobody")
	_test_a_crowd_handed_in_late_answers_to_the_one_already_held(t, view)

## The composition root hands the crowd's answers in after the events exist: what a man holds of
## `EventSurroundings.passers_by()` before that answers nobody, and the very same object answers through
## what is handed in afterwards, with nothing re-made.
func _test_a_crowd_handed_in_late_answers_to_the_one_already_held(t: TestRunner, view: Rect2) -> void:
	var surroundings := EventSurroundings.new()
	var held_by_the_man := surroundings.passers_by()
	t.check(held_by_the_man.nearest(Vector2.ZERO, 500.0, view) == Vector2.INF,
			"before the crowd is handed in, what the man holds answers nobody")
	surroundings.passers_by().use(
			func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return Vector2(3.0, 4.0),
			func(_at: Vector2, _within: float) -> Vector2: return Vector2(3.0, 4.0),
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.BLUE))
	t.check(held_by_the_man.nearest(Vector2.ZERO, 500.0, view) == Vector2(3.0, 4.0),
			"and once it is, the same object answers through it")
	var taken := held_by_the_man.take(Vector2(3.0, 4.0), 22.0)
	t.check(taken != null and taken.coat() == Color.BLUE, "and gives up who the late crowd gives up")
