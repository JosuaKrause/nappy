extends RefCounted
## `LaneBerth`: how far over in its lane a car keeps for somebody at the curb.

func run(t: TestRunner) -> void:
	_test_it_stands_where_it_is(t)
	_test_it_goes_over_and_back(t)
	_test_what_it_says_of_further_on(t)
	_test_it_lays_its_way(t)
	_test_a_wide_one_has_what_a_car_leaves_of_the_other_lane(t)
	_test_who_runs_up_on_it(t)

func _test_it_stands_where_it_is(t: TestRunner) -> void:
	var berth := LaneBerth.new()
	berth.keep(8.0)
	for _tick in 60:
		berth.drives(0.0)
	t.check(berth.over() == 0.0, "a car that stands does not slide over (%.2f px)" % berth.over())

func _test_it_goes_over_and_back(t: TestRunner) -> void:
	for travel: float in [1.0, 3.0, 6.0]:
		var berth := LaneBerth.new()
		for keeps: float in [8.0, 0.0]:
			berth.keep(keeps)
			var steepest := 0.0
			var driven := 0.0
			while berth.over() != keeps and driven < 200.0:
				var was := berth.over()
				berth.drives(travel)
				driven += travel
				steepest = maxf(steepest, absf(berth.over() - was) / travel)
			t.check(berth.over() == keeps, "%.0f px a tick, it comes to %.0f px over (%.2f after %.0f)" % [travel, keeps, berth.over(), driven])
			t.check(steepest <= LaneBerth.SLANTS + 0.001, "and never steeper than it steers (%.3f)" % steepest)

func _test_what_it_says_of_further_on(t: TestRunner) -> void:
	var berth := LaneBerth.new()
	berth.keep(8.0)
	var said: Array[float] = []
	for driven: float in [0.0, 8.0, 24.0, 80.0]:
		said.append(berth.over_after(driven))
	t.check(berth.over() == 0.0, "asking moves nothing")
	t.check(said[-1] == 8.0, "it says where it comes to (%.2f)" % said[-1])
	var on := 0.0
	for i in said.size():
		while on < [0.0, 8.0, 24.0, 80.0][i]:
			berth.drives(1.0)
			on += 1.0
		t.check(absf(berth.over() - said[i]) < 0.5, "and is there after %.0f px (%.2f, said %.2f)" % [on, berth.over(), said[i]])

## The way laid into a `DrivenWay` is where the car then drives: from its line to as far over as it keeps, toward the middle
## of the road, as long as it was asked for, and no piece further over than the car is at the piece's ends.
func _test_it_lays_its_way(t: TestRunner) -> void:
	for side: float in [1.0, -1.0]:
		var berth := LaneBerth.new()
		berth.keep(8.0)
		var way := DrivenWay.new(VehicleFootprint.of(VehicleFootprint.CROWD_CAR))
		berth.lay(way, Vector2.ZERO, Vector2.RIGHT, 100.0, side)
		var to_the_middle := LaneBerth.toward_the_middle(Vector2.RIGHT) * side
		t.check(berth.over() == 0.0, "laying its way moves nothing")
		t.check(absf(way.length() - 100.0) < 0.01, "it lays as much as it was asked for (%.1f px)" % way.length())
		var first := way.pieces()[0].place(0.0)
		var last := way.pieces()[-1].place(0.0)
		t.check(first == Vector2.ZERO, "from where the car is (%s)" % first)
		t.check(absf(last.dot(to_the_middle) - 8.0) < 0.01, "to as far over as it keeps, on the side of the road's middle (%s)" % last)
		var on := 0.0
		for piece in way.pieces():
			while on < piece.begins_after() + piece.length():
				berth.drives(1.0)
				on += 1.0
			t.check(piece.place(0.0).dot(to_the_middle) <= berth.over() + 0.5,
					"a piece is no further over than the car is by its end (%.2f, %.2f)" % [piece.place(0.0).dot(to_the_middle), berth.over()])

## For her at the very edge of the curb one wider than the crowd's cars goes over the middle, clear of a car on the other
## lane's line; a car stays in its own.
func _test_a_wide_one_has_what_a_car_leaves_of_the_other_lane(t: TestRunner) -> void:
	for up: bool in [true, false]:
		var street := Lattices.game().streets(up)
		var lane := street.lane(CrowdLanes.road_lane(street, 1.0))
		var line := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, 1.0))
		var half_the_road := street.road_px() * 0.5
		var her_side := street.middle_px(2) + lane.curb_side() * (half_the_road + 0.1)
		var at := CarTurn.world(up, 0.0, line)
		var stands := CarTurn.world(up, 200.0, her_side)
		var her := HerGround.new(stands, stands + CarTurn.world(up, Tuning.PLAYER_BODY_RADIUS, 0.0), Stroller.PRAM_BODY_RADIUS)
		var cars := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
		var past_the_middle := {}
		for vehicle: VehicleFootprint in [cars, VehicleFootprint.of(&"fire_truck")]:
			var over := LaneBerth.beside(her, vehicle, lane, up, line, at, CarTurn.world(up, 1.0, 0.0), 400.0)
			past_the_middle[vehicle] = over + vehicle.half_width(up) - half_the_road * 0.5
		t.check(past_the_middle[cars] <= 0.0, "a car keeps inside its own lane (%.1f px)" % past_the_middle[cars])
		var truck: float = past_the_middle[VehicleFootprint.of(&"fire_truck")]
		t.check(truck > 0.0 and truck < half_the_road * 0.5 - cars.half_width(up),
				"the fire truck goes over the middle and leaves a car in the other lane its room (%.1f px)" % truck)

## Somebody at the curb behind its tail is nobody to it, but while she will be beside it within the seconds a vehicle looks
## ahead for her: it steers only while it drives, and slows for her before she is level with it.
func _test_who_runs_up_on_it(t: TestRunner) -> void:
	var street := Lattices.game().streets(false)
	var lane := street.lane(CrowdLanes.road_lane(street, 1.0))
	var line := 0.0
	var car := TheCar.footprint()
	var at_the_curb := line + lane.curb_side() * (car.half_width(false) + 10.0)
	var beside_it := LaneBerth.beside(HerGround.new(Vector2(0.0, at_the_curb)), car, lane, false, line, Vector2.ZERO, Vector2.RIGHT, 200.0)
	t.check(beside_it > 0.0, "it keeps over for her beside it (%.1f px)" % beside_it)
	var tail := car.half_length(false) + HerGround.new(Vector2.ZERO).reach()
	var runs := Vector2.RIGHT * Tuning.RUN_SPEED
	for asked: Array in [[tail + 5.0, Vector2.ZERO, 0.0], [tail + 5.0, -runs, 0.0], [tail + 5.0, runs, beside_it], [150.0, runs, beside_it],
			[tail + Tuning.RUN_SPEED * VehicleTouch.SEES_HER_COME + 5.0, runs, 0.0]]:
		var behind: float = asked[0]
		var going: Vector2 = asked[1]
		var over := LaneBerth.beside(HerGround.new(Vector2(-behind, at_the_curb)), car, lane, false, line, Vector2.ZERO, Vector2.RIGHT, 200.0, going)
		t.check(is_equal_approx(over, asked[2]), "%.0f px behind it going %.0f px/s along its way, it keeps %.1f px over (%.1f)" % [behind, going.x,
				asked[2], over])
	var from_the_wall := HerGround.new(Vector2(0.0, at_the_curb + lane.curb_side() * 40.0))
	for toward: float in [-1.0, 1.0]:
		var over := LaneBerth.beside(from_the_wall, car, lane, false, line, Vector2.ZERO, Vector2.RIGHT, 200.0,
				Vector2(0.0, toward * lane.curb_side() * Tuning.WALK_SPEED))
		t.check((over > 0.0) == (toward < 0.0), "and for her who comes to the curb, not for her who walks from it (%.1f px)" % over)
