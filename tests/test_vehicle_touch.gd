extends RefCounted
## **What touching a vehicle does** (`VehicleTouch`), asked with no vehicle on any street: which part of it she touches,
## what that does while it moves and while it stands, whichever way it heads and for a long vehicle as for a short one,
## her stroller counted as her body is; and how far it drives straight on before it touches her, which is what a
## vehicle stands for her by and warns her by. The far form is worked out rather than asked, so it is held here to the
## touch asked at every step of the way.

## Two vehicles' grounds, one longer and one narrower than the other: the rule holds no size.
const GROUNDS: Array[Vector2] = [Vector2(11.0, 15.0), Vector2(30.0, 12.0)]
const HEADINGS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(0.6, 0.8)]
const CENTRE := Vector2(500.0, 300.0)
const DRIVES := 90.0
const BODY := Tuning.PLAYER_BODY_RADIUS
const PRAM := Stroller.PRAM_BODY_RADIUS

func run(t: TestRunner) -> void:
	_test_every_side_moving_and_standing(t)
	_test_the_pram_is_her_ground(t)
	_test_any_motion_moves(t)
	_test_the_way_to_her_is_the_touch_asked_along_it(t)

func _test_every_side_moving_and_standing(t: TestRunner) -> void:
	for ground in GROUNDS:
		var touch := VehicleTouch.new(GroundShape.segment(ground.x, ground.y))
		var nose := ground.x + ground.y
		# Where she stands against it, along its heading and beside it, and the part of it that is.
		var against := {
			"its nose": [Vector2(nose + BODY, 0.0), VehicleTouch.Touched.FRONT_OR_SIDE],
			"its side": [Vector2(0.0, ground.y + BODY), VehicleTouch.Touched.FRONT_OR_SIDE],
			"its other side": [Vector2(0.0, -ground.y - BODY), VehicleTouch.Touched.FRONT_OR_SIDE],
			"its side by the rear wheel": [Vector2(-ground.x, ground.y + BODY), VehicleTouch.Touched.FRONT_OR_SIDE],
			"its back": [Vector2(-nose - BODY, 0.0), VehicleTouch.Touched.BACK],
			"nothing in front of it": [Vector2(nose + BODY + 3.0, 0.0), VehicleTouch.Touched.NONE],
			"nothing beside it": [Vector2(0.0, ground.y + BODY + 3.0), VehicleTouch.Touched.NONE],
			"nothing behind it": [Vector2(-nose - BODY - 3.0, 0.0), VehicleTouch.Touched.NONE],
		}
		for heading in HEADINGS:
			for what: String in against:
				var place: Vector2 = against[what][0]
				var part: VehicleTouch.Touched = against[what][1]
				var her := HerGround.new(CENTRE + place.rotated(heading.angle()))
				var told := "%s of a vehicle %.0fpx long heading %s" % [what, nose * 2.0, heading]
				t.check(touch.side_touched(CENTRE, heading, her) == part, "she touches %s" % told)
				t.check(touch.ends_the_day(CENTRE, heading, DRIVES, her) == (part == VehicleTouch.Touched.FRONT_OR_SIDE),
						"while it moves only its front and its side end the day: %s" % told)
				t.check(not touch.ends_the_day(CENTRE, heading, 0.0, her), "while it stands nothing does: %s" % told)

func _test_the_pram_is_her_ground(t: TestRunner) -> void:
	var touch := VehicleTouch.new(GroundShape.segment(11.0, 15.0))
	var beside := CENTRE + Vector2(0.0, 15.0 + BODY + PRAM)
	var pushing := HerGround.new(beside, beside + Vector2.UP * BODY, PRAM)
	t.check(touch.ends_the_day(CENTRE, Vector2.RIGHT, DRIVES, pushing), "its side against her stroller ends the day")
	t.check(not touch.ends_the_day(CENTRE, Vector2.RIGHT, DRIVES, HerGround.new(beside)),
			"and without the stroller she is clear of it there")
	t.check(touch.ends_the_day(CENTRE, Vector2.RIGHT, DRIVES, pushing.moved_to(beside + Vector2.RIGHT * 5.0)),
			"her stroller goes with her")

func _test_any_motion_moves(t: TestRunner) -> void:
	t.check(VehicleTouch.moves(Tuning.CAR_STRIKE_MIN_SPEED * 0.5), "a car that creeps moves")
	t.check(not VehicleTouch.moves(0.0), "a car that stands does not")

func _test_the_way_to_her_is_the_touch_asked_along_it(t: TestRunner) -> void:
	const STEP := 0.25
	var wrong: Array[String] = []
	var touched := 0
	var asked := 0
	for ground in GROUNDS:
		var touch := VehicleTouch.new(GroundShape.segment(ground.x, ground.y))
		for heading in HEADINGS:
			for ahead: float in [-90.0, -43.0, -30.0, 0.0, 39.0, 41.0, 90.0, 230.0]:
				for beside: float in [-40.0, -29.5, -28.0, -7.0, 0.0, 14.0, 25.5, 28.0, 29.5, 31.0]:
					var her := HerGround.new(CENTRE + Vector2(ahead, beside).rotated(heading.angle()))
					var swept := INF
					var at := 0.0
					while swept == INF and at <= 300.0:
						if touch.side_touched(CENTRE + heading * at, heading, her) == VehicleTouch.Touched.FRONT_OR_SIDE:
							swept = at
						at += STEP
					var worked := touch.straight_on_until(CENTRE, heading, her)
					asked += 1
					touched += 1 if swept < INF else 0
					if (swept == INF) != (worked == INF) or (swept < INF and absf(swept - worked) > STEP + 0.01):
						wrong.append("%s heading %s, %.1f ahead and %.1f beside: swept %.2f, worked %.2f"
								% [ground, heading, ahead, beside, swept, worked])
	t.check(wrong.is_empty(), "how far it drives before it touches her is the touch asked along the way: %s" % [wrong])
	t.check(touched > 0 and touched < asked, "some places are touched (%d) and some are not, of %d" % [touched, asked])
