extends RefCounted
## What the man a van lets out is answered by the crowd (`PassersBy`): nobody until the composition
## root hands in its two answers, and then what the crowd answers, asked each time.

func run(t: TestRunner) -> void:
	var nobody := PassersBy.new()
	t.check(nobody.nearest(Vector2.ZERO, 500.0, Rect2()) == Vector2.INF and nobody.take(Vector2.ZERO, 500.0) == null,
			"with no crowd handed in, there is nobody to run at or to take")
	var asked: Array[String] = []
	var crowd := PassersBy.new()
	crowd.use(func(to: Vector2, within: float, inside: Rect2) -> Vector2:
				asked.append("nearest %s %.0f %s" % [to, within, inside])
				return Vector2(10.0, 0.0),
			func(at: Vector2, within: float) -> PasserBy:
				asked.append("take %s %.0f" % [at, within])
				return PasserBy.standing_at(at, Color.RED))
	var view := Rect2(-50.0, -50.0, 100.0, 100.0)
	t.check(crowd.nearest(Vector2(1.0, 2.0), 160.0, view) == Vector2(10.0, 0.0),
			"it answers where the crowd says the nearest walker stands")
	var taken := crowd.take(Vector2(10.0, 0.0), 22.0)
	t.check(taken != null and taken.place() == Vector2(10.0, 0.0) and taken.coat() == Color.RED,
			"and gives up the walker the crowd gives up, in their coat")
	t.check(asked.size() == 2 and asked[0].contains("160") and asked[1].contains("22"),
			"each question reaches the crowd with its own radius")
	var later := PassersBy.new()
	t.check(later.nearest(Vector2.ZERO, 1.0, view) == Vector2.INF, "a second, unhanded one still answers nobody")
