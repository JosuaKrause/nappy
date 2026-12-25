extends RefCounted
## **The crowd gives way to the movers that keep their course** (inbox #884 in plaid-raven): a
## walker steps aside or is pushed, and a crowd car stands, while the event figure keeps its course.
## What a walker does about a figure standing still depends on what it is (inbox #905 in freckled-moose): it walks
## round an object or a vehicle and may walk through a person or an animal. A crowd car stands for a
## figure in its lane, moving or standing, never drives through one and never stands in a junction
## box for one, and turns round behind one that has parked (inbox #909 in freckled-moose).
##
## The rig is `test_crowd_bodies.gd`'s: a crowd on a real generated map (no city around it, no
## day planned on it), agents placed by hand on a straight stretch of street this seed's map
## has, and the crowd stepped as it is in the game (`Crowd.step()`, which gathers the map's
## separation pass first). The figure is a move put on the map's list by hand
## (`WorldMap.list_move()`), since what the crowd reads is the move and never the event behind
## it. **The events' own half** — a row's body's `is_walked_round()` and `parks()` reaching its
## move, an event leaving the list of moves where it goes, and a placement leaving the move
## where it was put — is `test_event_moves.gd`'s.

const MapCache := preload("res://tests/city_map_cache.gd")
const RIG := preload("res://tests/test_crowd_bodies.gd")
const SEED := 4242
const STEP := 1.0 / 60.0

var _rig: RIG = RIG.new()

func run(t: TestRunner) -> void:
	_test_a_placement_is_not_a_walk(t)
	_test_a_walker_is_told_of_the_keepers_it_can_notice(t)
	_test_only_what_has_parked_and_stands_is_asked_for_alone(t)
	_test_a_parked_long_vehicle_is_among_the_parked_in_every_part(t)
	_test_a_long_vehicle_moves_nobody_it_does_not_touch(t)
	_test_the_steps_before_a_touch(t)
	_test_a_walker_is_told_who_changed(t)
	var map := MapCache.of(SEED)
	var crowd := _rig.a_crowd(t, map)

	_test_a_walker_steps_round_a_standing_object(t, crowd, map)
	_test_a_walker_may_pass_through_a_standing_person(t, crowd, map)
	_test_a_car_stands_behind_a_stopped_figure_and_goes_on_when_it_goes(t, crowd, map)
	_test_a_car_turns_round_behind_a_parked_figure(t, crowd, map)
	_test_a_car_never_drives_through_a_figure_that_stops_in_front_of_it(t, crowd, map)
	_test_a_car_holds_at_the_line_for_a_figure_standing_past_the_box(t, crowd, map)
	_test_a_car_keeps_out_of_a_box_an_events_car_takes(t, crowd, map)

	_rig.free_crowd(crowd)

# ------------------------------------------------------------------- the rig ---

## A figure's move, standing at `at`, on `map`'s list: the radius an event figure walks at
## (`EventInstance.FIGURE_RADIUS`), keeping its course, a walker going round it while it stands
## when `stood_round`.
func _a_figure(map: WorldMap, at: Vector2, stood_round: bool) -> MoveProposal:
	var move := MoveProposal.new()
	move.use_body_radius(EventInstance.FIGURE_RADIUS)
	move.be_walked_round(stood_round)
	map.list_move(move, at)
	return move

## Walks one walker down its lane at a figure standing on that lane five tiles ahead, for six
## seconds, and reports the nearest its centre came to the figure's, how near the two bodies touch,
## and whether it got past. With `walked_first`, the figure walks a step into place once the walker
## has set off and then stands, so it is one that has moved; without, it was placed there and
## never moved.
func _walk_at_a_standing_figure(crowd: Crowd, map: CityMap, stood_round: bool,
		walked_first: bool) -> Dictionary:
	var run: Vector2i = _rig.a_straight_run(map, Lattices.across().block())
	if run.x < 0:
		return {}
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var walker: CrowdAgent = _rig.place_on(crowd, map, CrowdAgent.Kind.WALKER, run.x, 0,
			map.grid().rows().start_of(run.y) + 4.0, 1.0)
	var at := Vector2(walker.position.x, map.grid().rows().start_of(run.y + 5))
	var figure := _a_figure(map, at - Vector2(0.0, 6.0) if walked_first else at, stood_round)
	var closest := INF
	var deepest := walker.position.y
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in int(round(6.0 / STEP)):
		if walked_first and frame == 2:
			figure.place(at)
		crowd.step(STEP)
		closest = minf(closest, walker.position.distance_to(at))
		deepest = maxf(deepest, walker.position.y)
	map.unlist_move(figure)
	return {"closest": closest,
			"touching": walker.lane().shape().reach() + figure.body_radius(),
			"past": deepest > at.y + float(Tuning.TILE_SIZE)}

## A vehicle's move, a patrol car's size (the reach of `police_patrol`'s body), standing at `at`
## on `map`'s list, keeping its course, parked when `parked`.
func _a_vehicle(map: CityMap, at: Vector2, parked: bool) -> MoveProposal:
	var move := MoveProposal.new()
	move.use_body_radius(Shipped.rows().by_id("police_patrol").ground_shape().reach())
	move.be_walked_round(true)
	move.be_parked(parked)
	map.list_move(move, at)
	return move

## A vertical corridor of ordinary street holding a whole block's stretch, the junction box after it
## and three tiles past the box: the corridor and the first along tile of the stretch, or `(-1, -1)`.
func _a_block_before_a_box(map: CityMap) -> Vector2i:
	var length := 2 * Lattices.across().period() + Lattices.across().width()
	var run: Vector2i = _rig.a_straight_run(map, length)
	if run.x < 0:
		return run
	for along in range(run.y, run.y + length):
		if posmod(along, Lattices.across().period()) == Lattices.across().width() \
				and along + Lattices.across().block() + Lattices.across().width() + 3 <= run.y + length:
			return Vector2i(run.x, along)
	return Vector2i(-1, -1)

## Drives one crowd car south down its lane, inside a block's stretch, at a vehicle
## standing in that lane at `figure_along`, which stepped into place from beside the lane on the
## second frame, so it is one that has moved. `car_along` is where the car starts, `stand` how many
## seconds the vehicle stands before it leaves the list, and `after` how long the car is watched
## after that. Reports the frames the car's body overlapped the vehicle's, whether the car ever had
## its nose in the box ahead, its speed when the vehicle left, whether it turned round or off the
## street, and the furthest south it got.
func _drive_at_a_vehicle(crowd: Crowd, map: CityMap, corridor: int, car_along: float,
		figure_along: float, parked: bool, stand: float, after: float) -> Dictionary:
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var car: CrowdAgent = _rig.place_on(crowd, map, CrowdAgent.Kind.CAR, corridor, lane, car_along,
			1.0)
	var at := Vector2(CrowdLanes.lane_centre(Lattices.up(), corridor, lane), figure_along)
	var figure := _a_vehicle(map, at + Vector2(6.0, 0.0), parked)
	var overlapping := 0
	var in_the_box := false
	var speed_when_it_left := -1.0
	var deepest := car.position.y
	crowd.use_focus(FakeCrowdFocus.new(at))
	for frame in int(round((stand + after) / STEP)):
		if frame == 2:
			figure.place(at)
		if frame == int(round(stand / STEP)):
			speed_when_it_left = car.speed()
			map.unlist_move(figure)
		crowd.step(STEP)
		if figure.is_on_the_list() and _overlaps(car, figure):
			overlapping += 1
		in_the_box = in_the_box or car.junction_occupied().x >= 0
		if _rig.still_driving_down(car, corridor):
			deepest = maxf(deepest, car.position.y)
	if figure.is_on_the_list():
		map.unlist_move(figure)
	var turned: bool = not _rig.still_driving_down(car, corridor)
	return {"overlapping": overlapping, "in_the_box": in_the_box, "speed": speed_when_it_left,
			"turned": turned, "deepest": deepest, "at": at, "car": car}

## Whether a crowd car's capsule overlaps a figure's body: its centre nearer the car's spine than
## the two radii.
func _overlaps(car: CrowdAgent, figure: MoveProposal) -> bool:
	var spine := car.heading() * car.lane().shape().spine_half_length()
	var nearest := Geometry2D.get_closest_point_to_segment(figure.stands_at(), car.position - spine,
			car.position + spine)
	return nearest.distance_to(figure.stands_at()) < car.lane().shape().rounding_radius() + figure.body_radius() - 0.5

func _rng(day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd-yields:%d:%d" % [SEED, day])
	return rng

const PLACEMENT_WALK := 8.0

## **A resting figure stood on other ground by hand is placed, not walked there**
## (`MoveProposal.place()`): the separation pass reads no velocity off a step longer than
## `SeparationPass.PLACEMENT_STEP`, and the figure does not count as under way. A step under that
## limit is still a walk, so the pass does read steps at all. Both figures are moves put on a bare
## map's list by hand, since the pass reads the move and never the event behind it.
func _test_a_placement_is_not_a_walk(t: TestRunner) -> void:
	var at := Vector2(5000.0, 5000.0)
	var map := WorldMap.open_ground()
	var placed := _a_figure(map, at, false)
	var pass_over := map.course_keepers()
	pass_over.gather()
	placed.place(at + Vector2(400.0, 0.0))
	pass_over.gather()
	t.check(pass_over.walker_keepers_near(at).is_empty()
			and pass_over.walker_keepers_near(at + Vector2(400.0, 0.0)).is_empty()
			and not pass_over.has_keepers_for_cars(),
			"a 400px placement is no walk: no walker and no car gives way to the person put there")
	t.check(not pass_over.has_any(),
			"with nobody to give way to, a body's own step has nothing to ask the pass")
	var walker := _a_figure(map, at, false)
	pass_over.gather()
	walker.place(at + Vector2(PLACEMENT_WALK, 0.0))
	pass_over.gather()
	var kept: Array[SeparationPass.Keeper] = []
	for keeper in pass_over.walker_keepers_near(at):
		if keeper.move == walker:
			kept.append(keeper)
	t.check(kept.size() == 1, "a step under the placement limit puts the figure among the keepers")
	t.check(pass_over.has_any(), "with a figure to give way to, a body's step asks the pass")
	if kept.size() == 1:
		t.check(kept[0].step == Vector2(PLACEMENT_WALK, 0.0) and kept[0].ticks_still == 0,
				"a step under the placement limit is still a walk")

## **Asked for the parked alone, the pass answers what has parked and stands** (`SeparationPass.edge_ahead()`
## with `parked_only`), which a car turns round behind: not a vehicle that only stands, and not one that has
## parked and is being moved on.
func _test_only_what_has_parked_and_stands_is_asked_for_alone(t: TestRunner) -> void:
	var at := Vector2(5000.0, 5000.0)
	var map := WorldMap.open_ground()
	var vehicle := _a_figure(map, at, true)
	var pass_over := map.course_keepers()
	pass_over.gather()
	vehicle.place(at + Vector2(PLACEMENT_WALK, 0.0))
	pass_over.gather()
	pass_over.gather()
	var behind := vehicle.stands_at() + Vector2.LEFT * 100.0
	t.check(_road_to(pass_over, behind, false) < INF and _road_to(pass_over, behind, true) == INF,
			"a car gives way to a vehicle that stands and has not parked, and does not take it for parked")
	vehicle.be_parked(true)
	pass_over.gather()
	t.check(_road_to(pass_over, behind, true) == _road_to(pass_over, behind, false)
			and _road_to(pass_over, behind, true) < INF, "once it has parked it is among the parked")
	vehicle.place(vehicle.stands_at() + Vector2(PLACEMENT_WALK, 0.0))
	pass_over.gather()
	t.check(_road_to(pass_over, behind, true) == INF, "and not while it is being moved")

## **A vehicle at its real size is several bodies in the pass** (`MoveProposal.use_a_long_body()`), and parked, each
## of them is among the parked: whoever asks for those alone from along its length gets the answer every keeper
## gives, the part before it and not only the one at its tail.
func _test_a_parked_long_vehicle_is_among_the_parked_in_every_part(t: TestRunner) -> void:
	var map := WorldMap.open_ground()
	var half := VehicleFootprint.of(&"fire_truck").half_extents(Vector2.RIGHT)
	var truck := MoveProposal.new()
	truck.use_a_long_body(half, Vector2.RIGHT)
	truck.be_walked_round(true)
	truck.be_parked(true)
	var at := Vector2(5000.0, 5000.0)
	map.list_move(truck, at)
	var pass_over := map.course_keepers()
	pass_over.gather()
	var off: Array[float] = [-200.0, -half.x + half.y, -10.0]
	var unlike := 0
	for along in off:
		var from := at + Vector2(along, 0.0)
		var parked := _road_to(pass_over, from, true)
		unlike += int(parked == INF or parked != _road_to(pass_over, from, false))
	t.check(truck.body_places().size() > 2 and unlike == 0,
			"a parked truck of %d bodies is parked from anywhere along it (%d places answered otherwise)"
			% [truck.body_places().size(), unlike])
	map.unlist_move(truck)

## The road a body at `from` driving east has before a keeper, as `edge_ahead()` answers it.
func _road_to(pass_over: SeparationPass, from: Vector2, parked_only: bool) -> float:
	return pass_over.edge_ahead(from, Vector2.RIGHT, 20.0, 20.0, 300.0, 0.0, parked_only)

## **A walker is told of every keeper it can notice, in the order they joined, wherever the cell
## boundary falls** (`SeparationPass.walker_keepers_near()`): the keepers within the notice reach
## are in the answer for a point on either side of a boundary of the grid, a keeper standing
## two cells away is not among a standing walker's, and `touches_one_of()` says whether a step is
## inside the body of one of them.
func _test_a_walker_is_told_of_the_keepers_it_can_notice(t: TestRunner) -> void:
	var map := WorldMap.open_ground()
	var pass_over := map.course_keepers()
	var boundary := 2.0 * SeparationPass.NOTICE_REACH * 3.0
	var first := _a_figure(map, Vector2(boundary - 2.0, 5000.0), true)
	var second := _a_figure(map, Vector2(boundary + 40.0, 5030.0), true)
	var far := _a_figure(map, Vector2(boundary + 4000.0, 5000.0), true)
	pass_over.gather()
	for walker_at: Vector2 in [Vector2(boundary - 20.0, 5000.0), Vector2(boundary + 20.0, 5000.0)]:
		var heard: Array[MoveProposal] = []
		for keeper in pass_over.walker_keepers_near(walker_at):
			heard.append(keeper.move)
		t.check(heard.has(first) and heard.has(second) and not heard.has(far),
				"a walker at %s is told of the two figures within its notice and not of the far one"
				% walker_at)
		t.check(heard.find(first) < heard.find(second),
				"and of them in the order they joined the list")
	t.check(pass_over.walker_keepers_near(Vector2(boundary + 2000.0, 5000.0)).is_empty(),
			"a walker with no figure near is told of none")
	var walker := MoveProposal.new(true)
	walker.use_body_radius(7.0)
	walker.place(Vector2(boundary - 2.0 + EventInstance.FIGURE_RADIUS, 5000.0))
	t.check(pass_over.touches_one_of(pass_over.walker_keepers_near(walker.steps_to()), walker),
			"a step inside a figure's body touches it")
	walker.place(Vector2(boundary - 2.0 + EventInstance.FIGURE_RADIUS + 30.0, 5000.0))
	t.check(not pass_over.touches_one_of(pass_over.walker_keepers_near(walker.steps_to()), walker),
			"and a step clear of every body touches none")

# ------------------------------------------------------ a walker meets one ---

## **A walker walks round an object or a vehicle standing in its way** (inbox #905 in freckled-moose): placed on its
## lane and never moved, like a parked van, its body is never entered, and the walker gets past it.
func _test_a_walker_steps_round_a_standing_object(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var got := _walk_at_a_standing_figure(crowd, map, true, false)
	t.check(not got.is_empty(), "this city has a straight stretch of street to stand a figure on")
	if got.is_empty():
		return
	t.check(got["closest"] >= got["touching"] - 0.5,
			"a walker never walks into a standing object (came to %.1fpx, the bodies touch at %.1fpx)"
			% [got["closest"], got["touching"]])
	t.check(got["past"], "and it gets past the object rather than stopping at it")

## **A walker may walk through a person or an animal standing still** (inbox #905 in freckled-moose): one that walked
## into place and has stood there since, like a dog crouched before its charge, is not stood round,
## and the walker keeps to its lane through it.
func _test_a_walker_may_pass_through_a_standing_person(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var got := _walk_at_a_standing_figure(crowd, map, false, true)
	if got.is_empty():
		return
	t.check(got["closest"] < got["touching"] - 1.0,
			"a walker keeps its lane through a standing person (came to %.1fpx, the bodies touch at %.1fpx)"
			% [got["closest"], got["touching"]])
	t.check(got["past"], "and it walks on past")

# --------------------------------------------------------- a crowd car meets one ---

## **A car stands behind a vehicle stopped in its lane for as long as it stands, and goes on when it
## goes** (inbox #909 in freckled-moose): the patrol car at a red light or while its man is out is waited for, well past
## a moment's pause, and the car never turns round for it.
func _test_a_car_stands_behind_a_stopped_figure_and_goes_on_when_it_goes(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var block := _a_block_before_a_box(map)
	t.check(block.x >= 0, "this city has a block's stretch before a junction box to drive down")
	if block.x < 0:
		return
	var rows := map.grid().rows()
	var got := _drive_at_a_vehicle(crowd, map, block.x, rows.middle_of(block.y + 1),
			rows.middle_of(block.y + Lattices.across().block() - 1), false, 4.0, 3.0)
	t.check(got["speed"] >= 0.0 and got["speed"] < Tuning.CAR_STOPPED_SPEED,
			"a car stands behind a stopped vehicle for four seconds (%.1fpx/s when it left)"
			% got["speed"])
	t.check(not got["turned"], "and waits for it rather than turning round")
	t.check(got["overlapping"] == 0, "and never drives into it (%d frames it did)"
			% got["overlapping"])
	t.check(got["deepest"] > (got["at"] as Vector2).y,
			"and drives on past where it stood once it goes")

## **A car behind a parked vehicle in its lane turns round** (inbox #909 in freckled-moose), as it does at a blocked
## street, rather than standing behind it for the rest of the day.
func _test_a_car_turns_round_behind_a_parked_figure(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var block := _a_block_before_a_box(map)
	if block.x < 0:
		return
	var rows := map.grid().rows()
	var got := _drive_at_a_vehicle(crowd, map, block.x, rows.middle_of(block.y + 1),
			rows.middle_of(block.y + Lattices.across().block() - 1), true, 8.0, 0.0)
	t.check(got["turned"], "a car behind a parked vehicle turns round or off the street")
	t.check(got["overlapping"] == 0, "without ever driving into it (%d frames it did)"
			% got["overlapping"])

## **A car never drives through a figure standing in its lane** (inbox #909 in freckled-moose): one that steps into
## the lane closer than the car can brake for and stands is held off by the car's step, every frame
## it stands, however long that is. The figure stands two tiles ahead of a car at full speed, inside
## its braking distance from the moment it appears, so the brake alone leaves the car in it and only
## the step hold (`CarStrategy.give_way_on_the_step()`) keeps the overlap at 0: with that hold removed
## this check fails.
func _test_a_car_never_drives_through_a_figure_that_stops_in_front_of_it(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var block := _a_block_before_a_box(map)
	if block.x < 0:
		return
	var rows := map.grid().rows()
	var car_along := rows.middle_of(block.y + 1)
	var got := _drive_at_a_vehicle(crowd, map, block.x, car_along, rows.middle_of(block.y + 3), false,
			5.0, 0.0)
	t.check(got["overlapping"] == 0,
			"a car never drives through a vehicle that stops right in front of it (%d frames it did)"
			% got["overlapping"])

## **A car never stands in a junction box for a figure standing past it** (inbox #909 in freckled-moose, the box rule
## of the **crowd-traffic** skill): it holds at the stop line, since a car standing in the box would
## hold the crossing street too.
func _test_a_car_holds_at_the_line_for_a_figure_standing_past_the_box(t: TestRunner, crowd: Crowd,
		map: CityMap) -> void:
	var block := _a_block_before_a_box(map)
	if block.x < 0:
		return
	var rows := map.grid().rows()
	var far_side := rows.start_of(block.y + Lattices.across().block() + Lattices.across().width())
	var reach := Shipped.rows().by_id("police_patrol").ground_shape().reach()
	var got := _drive_at_a_vehicle(crowd, map, block.x, rows.middle_of(block.y + 1),
			far_side + reach + 8.0, false, 6.0, 0.0)
	t.check(not got["in_the_box"], "a car holds at the line for a vehicle standing just past the box")
	t.check(got["overlapping"] == 0, "and never drives into it (%d frames it did)"
			% got["overlapping"])

## A junction taken by an event's car (`RoadShare.takes()`) is entered by nobody: a car stands at its line for as long, and
## drives through once it is let go. While that car asks, it is told where the crowd's are.
func _test_a_car_keeps_out_of_a_box_an_events_car_takes(t: TestRunner, crowd: Crowd, map: CityMap) -> void:
	var block := _a_block_before_a_box(map)
	if block.x < 0:
		return
	crowd.start_day(1, _rng(1), Vector2.ZERO)
	crowd.clear()
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var car: CrowdAgent = _rig.place_on(crowd, map, CrowdAgent.Kind.CAR, block.x, lane, map.grid().rows().middle_of(block.y + 1), 1.0)
	crowd.use_focus(FakeCrowdFocus.new(car.position))
	var box := Vector2i(block.x, Lattices.across().index_at(block.y) + 1)
	var share := map.road_share()
	var entered := false
	var told := INF
	for _tick in int(6.0 / STEP):
		share.asks(RoadShare.Car.new(Vector2.ZERO, Vector2.RIGHT, Vector2.ONE), DrivenWay.new(), VehicleFootprint.of(&"fire_truck"))
		share.takes(box)
		crowd.step(STEP)
		entered = entered or car.junction_occupied() == box
		var way := DrivenWay.new()
		way.goes_straight(car.position + Vector2.UP * 200.0, Vector2.DOWN, 200.0)
		told = share.room_along(way, VehicleFootprint.of(VehicleFootprint.CROWD_CAR), 200.0)
	t.check(not entered and car.speed() < 1.0, "a car stands at the line of a box an event's car takes")
	t.check(told < 200.0, "and that car is told where it stands")
	for _tick in int(4.0 / STEP):
		crowd.step(STEP)
		entered = entered or car.junction_occupied() == box
	t.check(entered, "once it is let go the car drives into it")
	# One that it comes to behind others: whoever drives the way it does goes on, and nobody else.
	for along: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP]:
		crowd.clear()
		car = _rig.place_on(crowd, map, CrowdAgent.Kind.CAR, block.x, lane, map.grid().rows().middle_of(block.y + 1), 1.0)
		entered = false
		for _tick in int(6.0 / STEP):
			share.asks(RoadShare.Car.new(Vector2.ZERO, Vector2.RIGHT, Vector2.ONE), DrivenWay.new(), VehicleFootprint.of(&"fire_truck"))
			share.clears(box, along)
			crowd.step(STEP)
			entered = entered or car.junction_occupied() == box
		t.check(entered == (along == Vector2.DOWN), "with the box cleared for those going %s, a car going down %s" % [along,
				"drives in" if along == Vector2.DOWN else "waits"])

## **A vehicle much longer than it is wide moves the walkers its ground comes to and none beside it**
## (`MoveProposal.use_a_long_body()`): the fire engine driving by leaves whoever walks two px clear of its side where they are,
## anywhere from its nose to its tail, and pushes out who is in front of it.
func _test_a_long_vehicle_moves_nobody_it_does_not_touch(t: TestRunner) -> void:
	var map := WorldMap.open_ground()
	var half := VehicleFootprint.of(&"fire_truck").half_extents(Vector2.RIGHT)
	var truck := MoveProposal.new()
	truck.use_a_long_body(half, Vector2.RIGHT)
	truck.be_walked_round(true)
	var at := Vector2(5000.0, 5000.0)
	map.list_move(truck, at)
	var pass_over := map.course_keepers()
	pass_over.gather()
	t.close_to(pass_over.edge_ahead(at - Vector2(200.0, 0.0), Vector2.RIGHT, half.y, half.y, 300.0, 0.0), 200.0 - half.x,
			"one that has stood since it was made is there for the queue behind it", 0.5)
	t.check(pass_over.edge_ahead(at + Vector2(10.0, 0.0), Vector2.RIGHT, half.y, half.y, 300.0, 0.0) == INF
			and pass_over.room_ahead(at + Vector2(10.0, 0.0), Vector2.RIGHT, half) == INF,
			"and holds nobody it came into the world on who is before its middle, for whom it waits")
	truck.place(at + Vector2.RIGHT * 6.0)
	pass_over.gather()
	at += Vector2.RIGHT * 6.0
	var moved := 0
	for along in range(-90, 91, 10):
		moved += int(_cleared(pass_over, at + Vector2(along, half.y + 8.0 + 2.0)) != at + Vector2(along, half.y + 8.0 + 2.0))
	t.check(moved == 0, "nobody walking clear of its side is moved (%d)" % moved)
	var before := at + Vector2(half.x, 3.0)
	t.check(_cleared(pass_over, before).distance_to(before) > 4.0, "whoever is at its nose is")
	map.unlist_move(truck)

## **The steps a walker takes before he touches a figure are the ones the pass's own test finds clear**
## (`SeparationPass.steps_before_a_touch()` against `touches_one_of()`): as many or one fewer, past a person under way, an
## object and a vehicle that is several bodies, from all round them, straight at them and by them.
func _test_the_steps_before_a_touch(t: TestRunner) -> void:
	const MOST := 24
	const REACH := 7.0
	var map := WorldMap.open_ground()
	var pass_over := map.course_keepers()
	var at := Vector2(5000.0, 5000.0)
	var person := _a_figure(map, at + Vector2(54.0, 0.0), false)
	var object := _a_figure(map, at - Vector2(50.0, 0.0), true)
	var truck := MoveProposal.new()
	truck.use_a_long_body(VehicleFootprint.of(&"fire_truck").half_extents(Vector2.RIGHT), Vector2.RIGHT)
	truck.be_walked_round(true)
	map.list_move(truck, at + Vector2(0.0, 80.0))
	pass_over.gather()
	person.place(at + Vector2(50.0, 0.0))
	pass_over.gather()
	var too_many := 0
	var too_few := 0
	var met := 0
	var walker := MoveProposal.new(true)
	walker.use_body_radius(REACH)
	for from: Vector2 in [Vector2.ZERO, Vector2(20.0, 10.0), Vector2(-15.0, 25.0)]:
		for degrees in range(0, 360, 5):
			var step := Vector2.from_angle(deg_to_rad(degrees)) * 2.1
			var clear := 0
			while clear < MOST:
				walker.propose_to(at + from, at + from + step * float(clear + 1))
				if pass_over.touches_one_of(pass_over.walker_keepers_near(at + from), walker):
					break
				clear += 1
			var said := pass_over.steps_before_a_touch(at + from, step, REACH, MOST)
			too_many += int(said > clear)
			too_few += int(said < clear - 1)
			met += int(clear < MOST)
	t.check(met > 40, "the ways asked about meet a figure (%d)" % met)
	t.check(too_many == 0, "no way is said to be clear for a step that touches one (%d)" % too_many)
	t.check(too_few == 0, "and none for more than a step less than it is (%d)" % too_few)
	t.check(pass_over.steps_before_a_touch(at, Vector2.ZERO, REACH, 90) == 90, "one who stands clear of them is touched by none")
	t.check(pass_over.steps_before_a_touch(object.stands_at() + Vector2(5.0, 0.0), Vector2.ZERO, REACH, 90) == 0,
			"one who touches one already has no step")
	var far := at + Vector2(4000.0, 0.0)
	t.check(pass_over.steps_before_a_touch(far, Vector2.RIGHT * 2.0, REACH, 1000) * 2.0 < SeparationPass.NOTICE_REACH,
			"with nobody near, no more steps than lead to the end of what he can notice")
	for move: MoveProposal in [person, object, truck]:
		map.unlist_move(move)

## **A walker is told of a figure near him that changed, on the one tick it did** (`SeparationPass.has_a_changed_one_near()`):
## one that is new, walks, is set down elsewhere, reaches further, is one to go round now, or turns where it stands. Not of
## one that stands as it did, that is out of his notice, or that he may walk through.
func _test_a_walker_is_told_who_changed(t: TestRunner) -> void:
	var map := WorldMap.open_ground()
	var pass_over := map.course_keepers()
	var at := Vector2(5000.0, 5000.0)
	var figure := _a_figure(map, at, true)
	pass_over.gather()
	t.check(pass_over.has_a_changed_one_near(at + Vector2(100.0, 0.0)), "a new figure is told of")
	t.check(not pass_over.has_a_changed_one_near(at + Vector2(SeparationPass.NOTICE_REACH + 1.0, 0.0)),
			"and not to somebody who cannot notice it")
	pass_over.gather()
	t.check(not pass_over.has_a_changed_one_near(at), "one that stands as it did is not")
	var elsewhere := at + Vector2(400.0, 0.0)
	var changes: Dictionary[String, Callable] = {
		"walks": func() -> void: figure.place(at + Vector2(PLACEMENT_WALK, 0.0)),
		"is set down on other ground": func() -> void: figure.place(elsewhere),
		"reaches further": func() -> void: figure.use_body_radius(figure.body_radius() + 1.0),
		"is a vehicle now": func() -> void: figure.use_a_long_body(Vector2(60.0, 20.0), Vector2.RIGHT),
		"turns where it stands": func() -> void: figure.use_a_long_body(Vector2(60.0, 20.0), Vector2.DOWN),
	}
	for change: String in changes:
		changes[change].call()
		pass_over.gather()
		var told := pass_over.has_a_changed_one_near(figure.stands_at() + Vector2(0.0, 30.0))
		pass_over.gather()
		t.check(told, "one that %s is told of" % change)
		t.check(not pass_over.has_a_changed_one_near(figure.stands_at()), "and on no later tick")
	map.unlist_move(figure)
	var person := _a_figure(map, at, false)
	pass_over.gather()
	t.check(not pass_over.has_a_changed_one_near(at), "a new person who stands is nobody to give way to")
	person.be_walked_round(true)
	pass_over.gather()
	t.check(pass_over.has_a_changed_one_near(at), "and is told of once he is one to go round")
	map.unlist_move(person)

func _cleared(pass_over: SeparationPass, at: Vector2) -> Vector2:
	var walker := MoveProposal.new(true)
	walker.use_body_radius(8.0)
	walker.propose(at)
	return pass_over.clear_of_the_keepers(walker, Vector2.DOWN)
