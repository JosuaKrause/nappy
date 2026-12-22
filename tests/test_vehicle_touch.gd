extends RefCounted
## **What touching a vehicle does** (`VehicleTouch`), asked with no vehicle on any street: which part of it she touches,
## what that does while it moves and while it stands, whichever way it heads and for a long vehicle as for a short one,
## her stroller counted as her body is; and how far it drives straight on before it touches her, which is what a
## vehicle stands for her by and warns her by. The far form is worked out rather than asked, so it is held here to the
## touch asked at every step of the way. And how soon she could be where a vehicle goes past her
## (`HerGround.seconds_to_reach()`), and when it is past: the least time is held against her walking there herself,
## starting and turning as she does.

## Two vehicles' grounds, one longer and one narrower than the other: the rule holds no size.
const GROUNDS: Array[Vector2] = [Vector2(11.0, 15.0), Vector2(30.0, 12.0)]
const HEADINGS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(0.6, 0.8)]
const CENTRE := Vector2(500.0, 300.0)
const DRIVES := 90.0
const BODY := Tuning.PLAYER_BODY_RADIUS
const PRAM := Stroller.PRAM_BODY_RADIUS
const TICK := 1.0 / 60.0
## A crowd car's middle to its side and to its bumper.
const SIDE := 15.0
const HALF := 26.0

func run(t: TestRunner) -> void:
	_test_every_side_moving_and_standing(t)
	_test_the_pram_is_her_ground(t)
	_test_any_motion_moves(t)
	_test_she_walks_into_its_side_and_not_into_its_back(t)
	_test_the_way_to_her_is_the_touch_asked_along_it(t)
	_test_no_way_of_hers_is_quicker_than_the_least_time(t)
	_test_her_stroller_turned_away_gives_the_car_longer(t)
	_test_it_is_past_her_with_its_tail(t)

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

## A standing vehicle sees her come as far off as she goes in `VehicleTouch.SEES_HER_COME`: at its side and its nose, and
## round its rear corner while she touches its back; not where she goes past it, away from it or straight at its back.
func _test_she_walks_into_its_side_and_not_into_its_back(t: TestRunner) -> void:
	var touch := VehicleTouch.new(GroundShape.segment(11.0, 15.0))
	var clear := SIDE + BODY
	var walks := Tuning.WALK_SPEED * VehicleTouch.SEES_HER_COME
	# Where she is along its heading and beside it, how she goes, and whether she walks into it.
	var ways := {
		"at its side from as far as she walks": [Vector2(0.0, clear + walks - 4.0), Vector2.UP * Tuning.WALK_SPEED, true],
		"at its side from further off": [Vector2(0.0, clear + walks + 4.0), Vector2.UP * Tuning.WALK_SPEED, false],
		"at its side from further off, running": [Vector2(0.0, clear + walks + 4.0), Vector2.UP * Tuning.RUN_SPEED, true],
		"at its nose": [Vector2(HALF + BODY + 20.0, 0.0), Vector2.LEFT * Tuning.WALK_SPEED, true],
		"away from its side": [Vector2(0.0, clear + 4.0), Vector2.DOWN * Tuning.WALK_SPEED, false],
		"nowhere, near its side": [Vector2(0.0, clear + 4.0), Vector2.ZERO, false],
		"along beside it": [Vector2(-40.0, clear + 10.0), Vector2.RIGHT * Tuning.WALK_SPEED, false],
		"at its back": [Vector2(-HALF - BODY - 2.0, 0.0), Vector2.RIGHT * Tuning.WALK_SPEED, false],
		"round its rear corner": [Vector2(-HALF - 4.0, SIDE + 11.0), Vector2(0.8, -0.6) * Tuning.WALK_SPEED, true],
	}
	for heading in HEADINGS:
		for what: String in ways:
			var at: Vector2 = ways[what][0]
			var going: Vector2 = ways[what][1]
			var into: bool = ways[what][2]
			var her := HerGround.new(CENTRE + at.rotated(heading.angle()))
			t.check(touch.she_walks_into_it(CENTRE, heading, her, going.rotated(heading.angle())) == into,
					"a vehicle heading %s and somebody who walks %s: %s" % [heading, what, into])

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

func _a_car() -> GroundShape:
	return GroundShape.segment(HALF - SIDE, SIDE)

func _facing(way: Vector2) -> HerGround:
	return HerGround.new(CENTRE, CENTRE + way * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)

## She runs for a line `way` px off from every facing, from a stand and from a walk along it: she is not there before the
## time that was said, less the tick the walk is counted in, and running straight at it no more than two later.
func _test_no_way_of_hers_is_quicker_than_the_least_time(t: TestRunner) -> void:
	var early: Array[String] = []
	var late: Array[String] = []
	for way: float in [24.0, 30.0, 45.0, 90.0]:
		for faces in 8:
			for going: Vector2 in [Vector2.ZERO, Vector2(0.0, Tuning.WALK_SPEED), Vector2(Tuning.WALK_SPEED, 0.0)]:
				var facing := Vector2.from_angle(TAU * faces / 8.0)
				var least := _facing(facing).seconds_to_reach(way, Vector2.RIGHT, going)
				var soonest := INF
				for turned: float in [-60.0, -30.0, 0.0, 30.0, 60.0]:
					soonest = minf(soonest, _she_gets_there_in(way, facing, going, Vector2.from_angle(deg_to_rad(turned))))
				var case := "%.0f px, facing %s, going %s: %.3f said, %.3f walked" % [way, facing, going, least, soonest]
				if soonest < least - TICK:
					early.append(case)
				if soonest > least + 2.5 * TICK:
					late.append(case)
	t.check(early.is_empty(), "she is nowhere sooner than the least time (%s)" % "; ".join(early.slice(0, 4)))
	t.check(late.is_empty(), "and the least time is no shorter than she can do (%s)" % "; ".join(late.slice(0, 4)))

func _she_gets_there_in(way: float, facing: Vector2, going: Vector2, heading: Vector2) -> float:
	var at := CENTRE
	for tick in 200:
		var most := at.x + Tuning.PLAYER_BODY_RADIUS
		most = maxf(most, at.x + facing.x * Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)
		if most >= CENTRE.x + way:
			return tick * TICK
		going = Stroller.eased(GroundRule.shipped().travel(), going, heading, Tuning.RUN_SPEED, TICK)
		at += going * TICK
		facing = facing.rotated(clampf(facing.angle_to(heading), -HerGround.TURNS_AT * TICK, HerGround.TURNS_AT * TICK))
	return INF

func _test_her_stroller_turned_away_gives_the_car_longer(t: TestRunner) -> void:
	var touch := VehicleTouch.new(_a_car())
	# It drives up the screen, its side 26 px from her middle.
	var at := CENTRE + Vector2(26.0 + SIDE, 60.0)
	t.check(touch.seconds_until_beside(at, Vector2.UP, _facing(Vector2.UP))
			> touch.seconds_until_beside(at, Vector2.UP, _facing(Vector2.RIGHT)),
			"standing along the road she needs longer to its side than standing turned to it")

func _test_it_is_past_her_with_its_tail(t: TestRunner) -> void:
	var touch := VehicleTouch.new(_a_car())
	var beside := CENTRE + Vector2(60.0, 0.0)
	var along := _facing(Vector2.DOWN)
	t.check(not touch.is_past(beside, Vector2.UP, along), "level with her it is not past")
	t.check(not touch.is_past(beside + Vector2.UP * (HALF + 1.0), Vector2.UP, _facing(Vector2.UP)),
			"nor with its tail past her middle and her stroller still beside it")
	t.check(touch.is_past(beside + Vector2.UP * (HALF + 1.0), Vector2.UP, along), "with its tail past all of her it is")
	t.check(touch.road_until_beside(beside, Vector2.UP, along) == 0.0
			and touch.road_until_beside(beside + Vector2.DOWN * 200.0, Vector2.UP, along) > 0.0,
			"the road to her runs out as its nose is level with her")
