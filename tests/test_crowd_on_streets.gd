extends "res://tests/crowd_street_rig.gd"
## **`Crowd`'s own rules, one interaction at a time, on a hand-drawn map of nothing but streets**
## (`tests/fixtures/street_map.gd`; no generated city, so no map seed is searched for or pinned; the
## crowd's own random numbers are seeded with 1, as a day's start needs a generator and the cases do
## not depend on which): the day's start putting the lights back to the top of their cycle, a
## junction's right of way going to the nearest car, a car striking and sounding its horn only for
## somebody on the carriageway and sounding nothing as it rolls to a stand, a car crediting its leader's speed when it asks whether it may enter a
## box, the last car of a queue stopping short of a box and letting the crossing street by, a car let into one being counted in it, a car's caret reaching the whole impact horizon, and a turning car's landing being booked in
## the index for the cars that step before it.
##
## The crowd is a real `Crowd` on that map in a bare world (`crowd_street_rig.gd`'s way of building
## one, with the lights handed in so a test can read them), its cars the real cars the game places
## through `Crowd.add_recipe_actor()`: a suite of the crowd's rules has to run the rules on cars, and
## what a car does with a box or a horn is the crowd's tick over the car's own lane, which is what is
## asked about. What each of those collaborators does by itself is its own suite's
## (`test_traffic_signals.gd`, `test_car_front.gd`, `test_turns.gd`).

const BUS := preload("res://src/autoload/event_bus.gd")
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_the_day_puts_the_lights_back_to_the_top_of_their_cycle(t)
	_test_the_nearest_car_takes_an_unsignalled_box_first(t)
	await _test_a_car_warns_and_strikes_only_on_the_carriageway(t)
	await _test_a_car_that_rolls_to_a_stand_beside_her_is_silent(t)
	_test_a_car_may_follow_a_moving_leader_into_a_box(t)
	_test_the_last_car_of_a_queue_stops_before_the_box(t)
	_test_a_car_with_no_room_beyond_the_box_keeps_nobody_waiting(t)
	_test_a_car_let_into_a_box_is_counted_for_whoever_is_put_down(t)
	_test_a_car_foresees_her_anywhere_within_the_horizon(t)
	_test_a_turning_cars_landing_is_booked_for_the_cars_that_step_before_it(t)
	for past: bool in [false, true]:
		await _test_a_car_that_waits_for_her_at_a_junction_leaves_it_free(t, past)
	await _test_the_traffic_goes_on_past_somebody_who_stays_at_the_curb(t)

## A crowd on `map` whose lights are `signals`, in a bare world held under `t`.
func _a_crowd_with_lights(t: TestRunner, map: CityMap, signals: TrafficSignals) -> Crowd:
	var world := WorldContext.new()
	t.add_child(world)
	var crowd := Crowd.new()
	crowd.name = "Crowd"
	world.add_child(crowd)
	crowd.setup(Shipped.rows(), world, map, signals, DayStreets.new())
	return crowd

func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return rng

## A fresh day finds every light at the top of its cycle, as it found them the first time: the
## lights belong to the city and outlive the day, so an attempt started again from the same seed
## has to meet the same cars at the same lights.
func _test_the_day_puts_the_lights_back_to_the_top_of_their_cycle(t: TestRunner) -> void:
	var map := StreetMap.full()
	var signals := TrafficSignals.new(map)
	var crowd := _a_crowd_with_lights(t, map, signals)
	var fresh := TrafficSignals.new(map)
	var junction := Vector2i(map.main_road_corridor(), 3)
	for tenth in ceili(Tuning.signal_cycle_seconds(Lattices.across().period_px()) * 10.0):
		if signals.green_for(junction, true) != fresh.green_for(junction, true):
			break
		signals.advance(0.1)
	t.check(signals.green_for(junction, true) != fresh.green_for(junction, true),
			"the lights a day has run on are at another point of their cycle than fresh ones")
	crowd.start_day(1, _rng(), Vector2.ZERO)
	var same := true
	for step in 40:
		for along in 4:
			var at := Vector2i(map.main_road_corridor(), along)
			same = same and signals.green_for(at, true) == fresh.green_for(at, true) \
					and signals.green_for(at, false) == fresh.green_for(at, false) \
					and signals.amber_for(at, true) == fresh.amber_for(at, true)
		signals.advance(0.5)
		fresh.advance(0.5)
	t.check(same, "a day's start puts them back where fresh ones stand, and they then keep in step")
	free_crowd(crowd)

## The box of the junction where vertical corridor `across` meets horizontal corridor `along`, in
## world pixels.
func _box_of(across: int, along: int) -> Rect2:
	return Lattices.game().grid().rect_of(Lattices.game().box_rect(Vector2i(across, along)))

## Two cars on crossing streets come to one box that no light decides, one of them well ahead of the
## other (the near one at the box a hundred pixels off, the far one nearly two hundred). Right of way
## goes to the nearest: the near car drives through at its own pace and the far one waits at the line
## until the box is empty, so the far one is never in the box while the near one is.
func _test_the_nearest_car_takes_an_unsignalled_box_first(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	var box := _box_of(2, 2)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var cruise := Tuning.CAR_SPEED.x
	var near := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(Lattices.up(), 1.0),
			box.position.y - 100.0 - TheCar.half_length(Vector2.DOWN), 1.0, true, Lattices.up().sidewalk_lanes(), cruise)
	var far := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(Lattices.across(), 1.0),
			box.position.x - 190.0 - TheCar.half_length(Vector2.RIGHT), 1.0, false, Lattices.across().sidewalk_lanes(), cruise)
	t.check(far.distance_to_junction() - near.distance_to_junction() > Crowd.CAR_JUNCTION_TIE,
			"one car is clearly nearer the box than the other")
	var near_slowest := INF
	var near_last_in := -1
	var far_first_in := -1
	for frame in 480:
		crowd.step(STEP)
		if near.global_position.y < box.end.y:
			near_slowest = minf(near_slowest, near.speed())
		if box.has_point(near.global_position):
			near_last_in = frame
		if far_first_in < 0 and box.has_point(far.global_position):
			far_first_in = frame
	t.check(near_slowest > cruise * 0.9,
			"the nearer car is never held on its way through (slowest %.0f of %.0f px/s)"
			% [near_slowest, cruise])
	t.check(far_first_in >= 0 and far_first_in > near_last_in,
			"the farther car enters only once the nearer one is out (in at frame %d, nearer out at %d)"
			% [far_first_in, near_last_in])
	free_crowd(crowd)

## A driving car sounds its horn at somebody on the carriageway ahead of it and strikes her when it
## reaches her, but it does neither for somebody on the sidewalk, where the horn's box (twice the
## strike's width) still reaches: the kerb is the edge she chose to step over. She stands four
## pixels into the sidewalk, in the horn's width and out of the strike's, as the car drives past.
func _test_a_car_warns_and_strikes_only_on_the_carriageway(t: TestRunner) -> void:
	var map := StreetMap.full()
	var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var kerb_side := 1.0 if lane == Lattices.up().road_lanes()[-1] else -1.0
	var lane_x := CrowdLanes.lane_centre(Lattices.up(), 2, lane)
	var road := Lattices.up()
	var kerb := road.middle_px(2) + kerb_side * road.road_px() * 0.5
	# A stretch of the street between two boxes, with the car's way past her clear of both.
	var from_y := 24.0 * float(Tuning.TILE_SIZE)
	var warned := await _watch_her_at(t, map, lane, Vector2(kerb + kerb_side * 4.0, from_y + 100.0),
			from_y)
	t.check(warned["on_sidewalk"], "the case stands her on the sidewalk, and not on the road")
	t.check(warned["near_misses"] == 0 and warned["struck"] == 0,
			"a car driving past her on the sidewalk sounds no horn and strikes nobody (%d, %d)"
			% [warned["near_misses"], warned["struck"]])
	var on_road := await _watch_her_at(t, map, lane, Vector2(lane_x, from_y + 100.0), from_y)
	t.check(not on_road["on_sidewalk"] and on_road["near_misses"] > 0,
			"and the same car sounds its horn at her in its lane (%d near misses)" % on_road["near_misses"])

## One car driving down `lane` of vertical corridor 2 from `from_y` at its cruising speed, and her
## standing at `her_at` for 1.2 seconds of the crowd's own physics frames: whether her tile is
## road, how many near misses the car sounded and how many strikes ended the day.
func _watch_her_at(t: TestRunner, map: CityMap, lane: int, her_at: Vector2, from_y: float) -> Dictionary:
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane, from_y, 1.0, true,
			Lattices.up().sidewalk_lanes(), Tuning.CAR_SPEED.x)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.global_position = her_at
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	crowd.use_bus(EventBus)
	var heard: Array[Vector2] = []
	var on_near_miss := func(at: Vector2) -> void: heard.append(at)
	var struck: Array[String] = []
	var on_hard_fail := func(reason: String) -> void: struck.append(reason)
	EventBus.car_near_miss.connect(on_near_miss)
	EventBus.hard_fail_triggered.connect(on_hard_fail)
	for frame in 72:
		await t.get_tree().physics_frame
	EventBus.car_near_miss.disconnect(on_near_miss)
	EventBus.hard_fail_triggered.disconnect(on_hard_fail)
	var on_sidewalk := not Tile.is_road(map.tile_type_at_world(her_at))
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
	free_crowd(crowd)
	return {"on_sidewalk": on_sidewalk, "near_misses": heard.size(), "struck": struck.size()}

## **A car that rolls to a stand beside her does not sound its horn at her**: one comes up to the main road's
## red light on a side street, and from the moment it is down to half the speed it could run anybody over
## at (`Tuning.CAR_STRIKE_MIN_SPEED`) she is beside its nose, nearer than half a car to its middle and
## further than it drives in a horn at that speed. That near she touches its nose (`WayPastHer.may_set_off()`), so it stands
## there at once, and it has sounded nothing.
func _test_a_car_that_rolls_to_a_stand_beside_her_is_silent(t: TestRunner) -> void:
	var map := StreetMap.full()
	var signals := TrafficSignals.new(map)
	var crowd := _a_crowd_with_lights(t, map, signals)
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	# The main road's green has just begun, so the side street's red lasts past the car's stop.
	var junction := Vector2i(map.main_road_corridor(), 3)
	while signals.green_for(junction, true):
		signals.advance(0.1)
	while not signals.green_for(junction, true):
		signals.advance(0.1)
	var box := _box_of(junction.x, junction.y)
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 3, CrowdLanes.road_lane(Lattices.across(), 1.0),
			box.position.x - 190.0, 1.0, false, [], Tuning.CAR_SPEED.x)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.global_position = box.get_center() + Vector2(0.0, 2000.0)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	crowd.use_player(her)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var horns := [0]
	bus.car_near_miss.connect(func(_where: Vector2) -> void: horns[0] += 1)
	var rolled := [0]
	var each := func(_ticks: int) -> bool:
		if car.speed() > Tuning.CAR_STRIKE_MIN_SPEED * 0.5:
			return false
		her.global_position = car.global_position + Vector2(TheCar.half_length(car.heading()) - 2.0,
				-TheCar.half_width(car.heading()) - 4.0)
		rolled[0] += 1 if car.speed() > 0.0 else 0
		return car.speed() <= 0.0
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(8.0), PhysicsTicks.FASTER, each)
	t.check(rolled[0] > 0 and car.speed() <= 0.0 and Tile.is_road(map.tile_type_at_world(her.global_position)),
			"the car rolled to a stand beside her on the road (%d ticks, now %.0fpx/s)" % [rolled[0], car.speed()])
	t.check(horns[0] == 0, "and sounded nothing at her (%d horns)" % horns[0])
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	her.free()
	bus.free()
	free_crowd(crowd)

## A car comes to an unsignalled box with nobody crossing, its leader just past the box's far side and
## driving on. The room it has to clear the box is the gap to the leader and what the leader is about
## to cover in a headway (the leader's speed, which the crowd tells the follower when it spaces the
## queue); a gap that is a few pixels short of a car's room beyond the box does not hold it at the
## line when the leader is moving, as it does when the leader stands. So it keeps its cruising speed
## up to the box.
func _test_a_car_may_follow_a_moving_leader_into_a_box(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	var box := _box_of(2, 2)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var cruise := Tuning.CAR_SPEED.x
	var lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var behind := 120.0
	var follower := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane,
			box.position.y - behind - 14.0, 1.0, true, Lattices.up().sidewalk_lanes(), cruise)
	# From the follower's middle to the leader's: to the box's far side, with the follower's own half length and a
	# gap's worth of road beyond it, less twenty pixels, which only the leader's own speed makes up.
	var room := behind + 14.0 + box.size.y + TheCar.half_length(Vector2.DOWN) + TheCar.least_gap(Vector2.DOWN) - 20.0
	var leader := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, lane,
			follower.global_position.y + room, 1.0, true, Lattices.up().sidewalk_lanes(), cruise)
	var slowest := INF
	for frame in 60:
		crowd.step(STEP)
		slowest = minf(slowest, follower.speed())
	t.check(leader.global_position.y > box.position.y,
			"the leader has driven on past the box's near edge (a case that is the box's, not the lane's)")
	t.check(slowest > cruise * 0.95,
			"a car whose leader is moving off past the box is not held at the line (slowest %.0f of %.0f px/s)"
			% [slowest, cruise])
	free_crowd(crowd)

## **The last car of a queue that ends just past a box stops at the box's line, not in the box**, on a street up the
## screen and on one across it, whose boxes are as long as the street that crosses each is wide. The queue is one car,
## standing for a figure in its lane so that its middle ends `past` px beyond the box's far side: with 50 or 84 px the
## next car, a gap behind it, would have its tail in the box, and with a gap and half a car, and a px, it stands clear. The same whether the car
## in front stands there already or comes up to its place with the next one behind it, still rolling when that one
## has to decide.
func _test_the_last_car_of_a_queue_stops_before_the_box(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for rolls: bool in [false, true]:
			var how := "%s, behind a car that %s" % ["down" if vertical else "right", "rolls up" if rolls else "stands"]
			for past: float in [50.0, 84.0]:
				var held := _drives_up_behind_a_queue(t, vertical, past, rolls)
				t.check(held.x <= 0.0, "%s %.0f px past the box: it waits at the line, its nose %.0f px into the box"
						% [how, past, held.x])
			var clear := TheCar.least_gap(Vector2.DOWN if vertical else Vector2.RIGHT) \
					+ TheCar.half_length(Vector2.DOWN if vertical else Vector2.RIGHT) + 1.0
			var through := _drives_up_behind_a_queue(t, vertical, clear, rolls)
			t.check(through.y >= 0.0, "%s %.0f px past the box: it drives through, its tail %.0f px clear of the box"
					% [how, clear, through.y])

## Where a car stands after fifteen seconds behind that queue: how far its nose is into the box (none at or under 0)
## and how far its tail is past it (clear of it from 0).
func _drives_up_behind_a_queue(t: TestRunner, vertical: bool, past: float, rolls: bool) -> Vector2:
	var map := StreetMap.full()
	var crowd := a_crowd(t, map)
	var street := Lattices.game().streets(vertical)
	var box := _box_of(3, 3)
	var near := box.position.y if vertical else box.position.x
	var far := box.end.y if vertical else box.end.x
	var way := Vector2.DOWN if vertical else Vector2.RIGHT
	var line := way.orthogonal().abs() * CrowdLanes.lane_centre(street, 3, CrowdLanes.road_lane(street, 1.0))
	# The first car stands six pixels (`CarStrategy.FIGURE_SETBACK`) short of a figure twelve wide, which steps there
	# from a few pixels off: a car gives way to nobody who has never moved.
	var figure := MoveProposal.new()
	figure.use_body_radius(12.0)
	figure.be_walked_round(true)
	var stands := line + way * (far + past + TheCar.half_length(way) + CarStrategy.FIGURE_SETBACK + 12.0)
	map.list_move(figure, stands + way * 6.0)
	var start := near - 330.0
	an_actor(crowd, CrowdAgent.Kind.CAR, line + way * (start + 140.0 if rolls else far + past), way, 150.0)
	var last := an_actor(crowd, CrowdAgent.Kind.CAR, line + way * start, way, 170.0)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	for frame in 900:
		crowd.step(STEP)
		if frame == 1:
			figure.place(stands)
	var along := last.position.dot(way)
	free_crowd(crowd)
	return Vector2(along + TheCar.half_length(way) - near, along - TheCar.half_length(way) - far)

## **A car held at an empty box by a queue beyond it takes no right of way**: one car stands for a figure past a box no
## light decides, the next one waits at the box's line behind it, and a car that comes up later on the crossing street,
## further off all the way to its own line, drives through.
func _test_a_car_with_no_room_beyond_the_box_keeps_nobody_waiting(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := a_crowd(t, map)
	var up := Lattices.up()
	var across := Lattices.across()
	var box := _box_of(3, 3)
	var line := CrowdLanes.lane_centre(up, 3, CrowdLanes.road_lane(up, 1.0))
	var figure := MoveProposal.new()
	figure.use_body_radius(12.0)
	figure.be_walked_round(true)
	var past := 50.0
	var stands := Vector2(line, box.end.y + past + TheCar.half_length(Vector2.DOWN) + CarStrategy.FIGURE_SETBACK + 12.0)
	map.list_move(figure, stands + Vector2.DOWN * 6.0)
	a_car_at(crowd, Vector2(line, box.end.y + past), Vector2.DOWN)
	var held := a_car_at(crowd, Vector2(line, box.position.y - 90.0), Vector2.DOWN)
	var lane := CrowdLanes.lane_centre(across, 3, CrowdLanes.road_lane(across, -1.0))
	var crossing := a_car_at(crowd, Vector2(box.end.x + 400.0, lane), Vector2.LEFT)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var furthest_in := -INF
	for frame in 900:
		crowd.step(STEP)
		if frame == 1:
			figure.place(stands)
		furthest_in = maxf(furthest_in, held.position.y + TheCar.half_length(Vector2.DOWN) - box.position.y)
	t.check(furthest_in <= 0.0, "the car with no room beyond the box waits at its line (nose %.0f px in)" % furthest_in)
	t.check(crossing.position.x + TheCar.half_length(Vector2.RIGHT) < box.position.x,
			"and the car on the crossing street has driven through (its tail %.0f px past the box)"
			% (box.position.x - crossing.position.x - TheCar.half_length(Vector2.RIGHT)))
	free_crowd(crowd)

## **A car that is let into a box is counted in it for whoever is put down that frame**: with two cars coming to one
## box and neither in it yet, the index a placement reads refuses the box across the nearer one's way, which drives
## in, and not across the way of the one told to wait.
func _test_a_car_let_into_a_box_is_counted_for_whoever_is_put_down(t: TestRunner) -> void:
	var crowd := a_crowd(t, StreetMap.full())
	var index := TrafficIndex.new()
	crowd.use_traffic(index)
	var box := _box_of(2, 2)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var up := Lattices.up()
	var across := Lattices.across()
	a_car_at(crowd, Vector2(CrowdLanes.lane_centre(up, 2, CrowdLanes.road_lane(up, 1.0)), box.position.y - 120.0),
			Vector2.DOWN)
	a_car_at(crowd, Vector2(box.position.x - 210.0, CrowdLanes.lane_centre(across, 2, CrowdLanes.road_lane(across, 1.0))),
			Vector2.RIGHT)
	crowd.step(STEP)
	var junction := Vector2i(2, 2)
	t.check(index.box_is_held_across(junction, LaneMover.HOLDS_EAST_WEST),
			"nobody is put into the box across the car that is let in")
	t.check(not index.box_is_held_across(junction, LaneMover.HOLDS_NORTH_SOUTH),
			"the one that waits keeps nobody out")
	free_crowd(crowd)

## The caret warns as early as the impact horizon allows: a car at top speed is foreseen to strike her
## anywhere it reaches within the horizon, and not beyond it.
func _test_a_car_foresees_her_anywhere_within_the_horizon(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	var top := Tuning.CAR_SPEED.y
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(Lattices.up(), 1.0),
			24.0 * float(Tuning.TILE_SIZE), 1.0, true, Lattices.up().sidewalk_lanes(), top)
	var forward := car.heading()
	var within := top * Tuning.EXPECTED_IMPACT_HORIZON * 0.9 + TheCar.half_length(forward)
	t.check(car.mood().will_be_lethal(car.global_position + forward * within),
			"a car at top speed is foreseen to strike her anywhere it reaches within the horizon")
	var beyond := top * Tuning.EXPECTED_IMPACT_HORIZON * 1.1 + TheCar.half_length(forward)
	t.check(not car.mood().will_be_lethal(car.global_position + forward * beyond),
			"and not one further off than that")
	free_crowd(crowd)

## **Two cars turning from opposite arms into the one exit lane never turn at once**, whichever steps
## first in a frame. A car turning south-to-east is on its arc, and a car coming the other way, which
## is first in the crowd's order and so steps before it, plans a turn into the same eastbound lane
## 32px beside the landing: the crowd books the turner's landing in the day's index when it rebuilds
## it, so the car that steps first finds the landing taken and waits, where without the booking it
## would see an index that predates the turner's claim and commit to the same piece of road.
##
## Walls close each car's way on (a lane of the street beyond the box, in its own lane only) and the
## west arm, so both turn east. The first car is placed first, so it steps first.
func _test_a_turning_cars_landing_is_booked_for_the_cars_that_step_before_it(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	var south_lane := CrowdLanes.road_lane(Lattices.up(), 1.0)
	var north_lane := CrowdLanes.road_lane(Lattices.up(), -1.0)
	var walls: Array[Vector2i] = []
	var tiles := Lattices.game().box_rect(Vector2i(2, 2))
	for step in 2:
		walls.append(Vector2i(tiles.position.x + south_lane, tiles.end.y + step))
		walls.append(Vector2i(tiles.position.x + north_lane, tiles.position.y - 1 - step))
		for row in range(tiles.position.y, tiles.end.y):
			walls.append(Vector2i(tiles.position.x - 1 - step, row))
	map.obstruct_tiles(1, walls)
	var box := _box_of(2, 2)
	crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
	var cruise := Tuning.CAR_SPEED.x
	var northbound := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, north_lane, box.end.y + 230.0,
			-1.0, true, Lattices.up().sidewalk_lanes(), cruise)
	var southbound := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, south_lane,
			box.position.y - 150.0, 1.0, true, Lattices.up().sidewalk_lanes(), cruise)
	var both_turning := 0
	var first_turned := false
	var second_turned := false
	for frame in 600:
		crowd.step(STEP)
		first_turned = first_turned or southbound.is_turning()
		second_turned = second_turned or northbound.is_turning()
		if southbound.is_turning() and northbound.is_turning() \
				and southbound.turn_lane_key() == northbound.turn_lane_key():
			both_turning += 1
	t.check(first_turned and second_turned, "both cars take their turn in the end (%s, %s)"
			% [first_turned, second_turned])
	t.check(both_turning == 0,
			"the car that steps first does not turn into the lane the other has booked (%d frames of both turning into it)"
			% both_turning)
	free_crowd(crowd)

## Her, standing at `at` for the crowd to meet: she is moved by nothing.
func _her_at(t: TestRunner, crowd: Crowd, at: Vector2) -> Stroller:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.global_position = at
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	return her

func _an_empty_street_crowd(t: TestRunner, map: CityMap) -> Crowd:
	var crowd := _a_crowd_with_lights(t, map, TrafficSignals.new(map))
	crowd.start_day(1, _rng(), Vector2.ZERO)
	crowd.clear()
	return crowd

## **A car that waits for her at a junction's crosswalk gives the junction up**, whichever side of it she stands on. For the
## crosswalk `past` it, it waits before the junction: stopped at that paint it would stand in the box. For the one before it,
## it stands at that paint, the nearest car to a box it does not drive into. She stands at the curb while a car
## drives up to the box and another comes from its left, a little later: the right of way was the first one's.
func _test_a_car_that_waits_for_her_at_a_junction_leaves_it_free(t: TestRunner, past: bool) -> void:
	var map := StreetMap.full()
	var crowd := _an_empty_street_crowd(t, map)
	var up := Lattices.up()
	var across := Lattices.across()
	var box := Rect2(up.start_px(2), across.start_px(2), up.width_px(), across.width_px())
	var into := across.sidewalk_px() * 0.25
	var her := _her_at(t, crowd, Vector2(box.position.x + up.sidewalk_px() - 10.0,
			box.end.y - into if past else box.position.y + into))
	var waits := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(up, 1.0),
			box.position.y - (190.0 if past else 130.0), 1.0)
	var crosses := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(across, -1.0),
			box.end.x + (210.0 if past else 330.0), -1.0, false)
	var in_the_box := 0
	for tick in roundi(CrosswalkWish.HOLDS_SECONDS * 30.0) - 15:
		await t.get_tree().physics_frame
		in_the_box += int(waits.junction_occupied() == Vector2i(2, 2))
	var there := "past" if past else "before"
	t.check(in_the_box == 0 and waits.speed() < Tuning.CAR_STOPPED_SPEED,
			"for her at the crosswalk %s it, a car stands before the box and never in it (%d ticks in it, %.0f px/s)"
			% [there, in_the_box, waits.speed()])
	t.check(crosses.position.x < box.get_center().x and crosses.speed() > Tuning.CAR_STRIKE_MIN_SPEED,
			"and the other street's car drives through (her %s it, %.0f px into the box)" % [there, box.end.x - crosses.position.x])
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
	free_crowd(crowd)

## **Somebody who stays at the curb of a crosswalk does not hold a car for good**: it stops for her, and drives on past
## her once the seconds she is waited for are over.
func _test_the_traffic_goes_on_past_somebody_who_stays_at_the_curb(t: TestRunner) -> void:
	var map := StreetMap.full()
	var crowd := _an_empty_street_crowd(t, map)
	var up := Lattices.up()
	var top := Lattices.across().start_px(2)
	var her := _her_at(t, crowd, Vector2(up.start_px(2) + up.sidewalk_px() - 10.0, top + Lattices.across().sidewalk_px() * 0.5))
	var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(up, 1.0), top - 190.0, 1.0)
	var stood := false
	for tick in roundi((CrosswalkWish.HOLDS_SECONDS + CrosswalkWish.GOES_SECONDS * 0.5) * 30.0):
		await t.get_tree().physics_frame
		stood = stood or (car.speed() < Tuning.CAR_STOPPED_SPEED and car.position.y < top)
	t.check(stood, "it stops for her")
	t.check(car.position.y > top + Lattices.across().sidewalk_px(), "and is past the crosswalk before she is waited for again")
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()
	free_crowd(crowd)
