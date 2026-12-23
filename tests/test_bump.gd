extends RefCounted
## The geometry of a bump (`Bump`): when a contact begins and how long it lasts, and which way
## somebody who walks is moved out of her way.

const REACH := 14.0

func run(t: TestRunner) -> void:
	var between := (REACH + Tuning.BUMP_CLEAR_RADIUS) * 0.5
	t.check(Bump.overlap(between, false, REACH) == 0.0, "somebody she walks alongside is no contact")
	t.check(Bump.overlap(REACH - 1.0, false, REACH) > 0.0, "a contact begins within its reach")
	t.check(Bump.overlap(between, true, REACH) > 0.0, "and lasts past it once it has begun")
	t.check(Bump.overlap(Tuning.BUMP_CLEAR_RADIUS, true, REACH) == 0.0, "until the two are clear")
	t.close_to(Bump.overlap(between, true, REACH) + between, Tuning.BUMP_CLEAR_RADIUS,
			"and they are moved apart until they are clear")

	t.check(Bump.direction(Vector2(0.0, 5.0), Vector2.RIGHT) == Vector2.DOWN,
			"somebody she meets from the side is moved straight away from her")
	for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var out := Bump.direction(Vector2(5.0, 1.0), heading)
		t.check(out.is_equal_approx(Vector2.DOWN),
				"somebody met along his own way goes to the side he is on, heading %s" % heading)
	t.close_to(Bump.direction(Vector2.ZERO, Vector2.DOWN).length(), 1.0,
			"and somebody she stands right on goes to some side")

	t.check(Bump.startle_left(1.2, 1.2) == 1.0 and Bump.startle_left(0.0, 1.2) == 0.0,
			"a startle is whole as it begins and gone at its end")
	t.close_to(Bump.startle_left(0.6, 1.2), 0.5, "and half gone half way")
