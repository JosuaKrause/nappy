extends "res://tests/crowd_street_rig.gd"
## **The fairness contracts that are about shared numbers rather than about an event**, stated over
## `Tuning` and failing the suite, and so CI, when a number is unfair. A row of the catalogue validates
## itself when it is first asked for (`EventDef.validate()`, which also holds a pursuer to
## `Tuning.validate_pursuit()`); traffic, the signals, the return patrols and the calm areas have no row to hang that on,
## so the contracts live here.
##
## Each check states the contract in the terms it is felt in, with the numbers in the message, so a
## failure says which number to move and by how much.
##
## **The traffic's contract is about the warning she gets and not about a number**, so it is also asked of
## cars driven at her: a real `Crowd` with one car (`crowd_street_rig.gd`) and a real event's car, each on a
## map of nothing but streets (`tests/fixtures/street_map.gd`), on today's streets and on the player's. The
## numbers, the crowd's watch, the road under her feet and the car's own nose each have a say in that
## warning, which is why this suite combines them.

const BUS := preload("res://src/autoload/event_bus.gd")

func run(t: TestRunner) -> void:
	_test_the_horn_is_long_enough_to_cross_the_carriageway(t)
	await _test_a_car_driven_at_her_warns_her_in_time(t)
	await _test_a_car_driven_into_a_box_warns_for_the_wider_road(t)
	await _test_a_car_that_pulls_off_at_her_warns_her_in_time(t)
	await _test_a_car_that_would_pull_off_at_her_waits_while_she_walks_off(t)
	await _test_a_car_drives_off_past_her_beside_its_path(t)
	await _test_a_car_turning_short_of_her_does_not_stand_for_her(t)
	await _test_a_car_speeding_up_toward_a_turn_short_of_her_is_silent(t)
	_test_an_events_car_driven_at_her_warns_her_in_time(t)
	_test_a_door_holds_some_walkers(t)
	_test_a_walker_can_get_round_a_body(t)
	_test_a_walker_makes_way_by_the_lanes_of_its_sidewalk(t)
	_test_a_checkpoint_holds_the_lanes_it_stands_across(t)
	_test_the_side_streets_green_clears_the_carriageway(t)
	_test_the_amber_clears_the_lethal_half_of_a_committed_car(t)
	_test_the_return_patrols_keep_their_shape(t)
	_test_the_city_has_a_calm_area_for_every_day_of_an_act(t)

# --------------------------------------------------------------------- traffic ---

## A car is not an event, so `Tuning.validate_event()` never sees it: it has no telegraph, it is not in
## the catalogue, and it is lethal. What stands in for the telegraph is the road itself — the carriageway
## is painted, permanent and learnable, and stepping off the kerb is a choice the player makes. On top of
## that, a car that is actually going to hit somebody sounds its horn first, and that
## warning must be long enough to walk the whole width of the road she stands on with the doubled margin a
## hard fail is owed. The dark junction of the last night's blackout is held to this check too: the spine's
## traffic does not give way at its zebras lit or dark, so what is left between her and a hard fail
## is the painted carriageway and the horn, stated in seconds of the car's own travel.
##
## Here by formula, on every road of both lattices; below by the warning a car gives that is driven at her.
func _test_the_horn_is_long_enough_to_cross_the_carriageway(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		for street: StreetSection in [lattice.up(), lattice.across()]:
			var road := street.road_px()
			t.check(Tuning.car_horn_time(road) >= Tuning.required_horn_time(road),
					"Unfair traffic: a horn of %.2fs < required %.2fs (carriageway %.0fpx)"
					% [Tuning.car_horn_time(road), Tuning.required_horn_time(road), road])
		# The horn above is only as long as the crowd watches far enough to let the fastest car sound it,
		# measured to the car's middle where the horn is timed from its nose.
		var widest := maxf(lattice.up().road_px(), lattice.across().road_px())
		var needs := Tuning.CAR_SPEED.y * Tuning.car_horn_time(widest) + Tuning.CAR_STRIKE_HALF_LENGTH
		t.check(Tuning.car_horn_watch(lattice.widest_road_px()) >= needs,
				"Unfair traffic: the crowd watches %.0fpx out < %.0fpx the fastest car needs on a road of %.0fpx"
				% [Tuning.car_horn_watch(lattice.widest_road_px()), needs, widest])

## **The warning she gets from the crowd's own cars**: one driven at her where she stands in its lane, at the
## slowest and the fastest a car goes, on both directions' roads, sounds its horn at least as long before its
## nose reaches her as she needs to walk that road. The streets are today's and the player's.
func _test_a_car_driven_at_her_warns_her_in_time(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		for vertical: bool in [true, false]:
			for speed: float in [Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y]:
				var street := lattice.streets(vertical)
				# In the middle of the fourth block along the street, clear of both of its zebras.
				var along := lattice.cross_streets(vertical).end_px(3) + lattice.block() * Tuning.TILE_SIZE * 0.5
				var warning := await _the_warning_of_a_car(t, lattice, vertical, along, speed)
				t.check(warning >= Tuning.required_horn_time(street.road_px()),
						"a car at %.0fpx/s warns her %.2fs before it strikes, at least the %.2fs to walk %.0fpx of road"
						% [speed, warning, Tuning.required_horn_time(street.road_px()), street.road_px()])

## **In a junction box she has the wider road's warning**, whichever street the car is on: driven down the
## narrower of the two at her in the middle of the box, where the way off it is the wider one's.
func _test_a_car_driven_into_a_box_warns_for_the_wider_road(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var warning := await _the_warning_of_a_car(t, lattice, false, lattice.up().middle_px(3), Tuning.CAR_SPEED.y)
	var widest := lattice.up().road_px()
	t.check(widest > lattice.across().road_px(), "the street the car is not on has the wider road")
	t.check(warning >= Tuning.required_horn_time(widest),
			"driven across a box at her, a car warns her %.2fs, at least the %.2fs to walk the wider road's %.0fpx"
			% [warning, Tuning.required_horn_time(widest), widest])

## Seconds from the horn to the strike of one car of the crowd that drives at `speed` at her, who stands
## `along` its street in its lane: the fourth street of that direction on a map of nothing but `lattice`'s
## streets, off the main road, so that no light holds it. It goes down the lane by the far curb, the lower or
## the righthand one, whose line lies in its own tile on every one of these roads. -1 where it never sounded or
## never struck.
func _the_warning_of_a_car(t: TestRunner, lattice: StreetLattice, vertical: bool, along: float,
		speed: float) -> float:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var crowd := a_crowd(t, map)
	crowd.leave_out(true, false)
	var street := lattice.streets(vertical)
	var far_lane := street.road_lanes()[1]
	var lane := CrowdLanes.lane_centre(street, 3, far_lane)
	var her_place := Vector2(lane, along) if vertical else Vector2(along, lane)
	var heading := (Vector2.DOWN if vertical else Vector2.RIGHT) * CrowdLanes.road_direction(street, far_lane)
	# Further off than the longest horn reaches, so the first of it is heard.
	var from := her_place - heading * (Tuning.car_horn_watch(lattice.widest_road_px()) + 60.0)
	var placed := crowd.add_recipe_actor("car", CrowdAgent.Kind.CAR, from, heading, speed, 1)
	t.check(placed["error"] == "", "the car is placed: %s" % placed["error"])
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.global_position = her_place
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	# The tick of the first horn and of the strike, counted on the ticks the crowd itself runs on.
	var at := {}
	var now := [0]
	bus.car_near_miss.connect(func(_where: Vector2) -> void:
		if not at.has("horn"):
			at["horn"] = now[0])
	bus.hard_fail_triggered.connect(func(_why: String) -> void: at["strike"] = now[0])
	var each := func(ticks: int) -> bool:
		now[0] = ticks
		return at.has("strike")
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(8.0), PhysicsTicks.FASTER, each)
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	her.free()
	bus.free()
	free_crowd(crowd)
	if not at.has("horn") or not at.has("strike"):
		return -1.0
	var ticks: int = at["strike"] - at["horn"]
	return float(ticks) / float(Engine.physics_ticks_per_second)

## The roads a car pulls off on, as `[lattice, whether the street runs up the screen]`: today's of 64px, and the
## player's of 96 across and 128 up.
func _roads_pulled_off_on() -> Array[Array]:
	return [[Lattices.game(), true], [Lattices.the_players_streets(), false], [Lattices.the_players_streets(), true]]

## The px a car covers in `seconds` from a stand, speeding up at `CarStrategy.CAR_ACCELERATE` to `speed` and going on
## at it: as far as the horn of a car pulling off reaches.
func _covered_from_a_stand(seconds: float, speed: float) -> float:
	var speeding := speed / CarStrategy.CAR_ACCELERATE
	if seconds <= speeding:
		return CarStrategy.CAR_ACCELERATE * seconds * seconds * 0.5
	return speed * speeding * 0.5 + speed * (seconds - speeding)

## **A car that pulls off from a stand warns her in time, however near her it stood**: at the slowest and the fastest
## a car goes, in both lanes of roads of 64, 96 and 128px, standing in its lane `from_nose` px in front of a car that
## stood and is let go, she is warned at least as long before its nose reaches her as she needs to walk the road. From
## just past the reach a horn has as the car pulls off (`_covered_from_a_stand()` in the road's horn) it is the horn
## counted while it speeds up; from 40px it is the car that stands for her, sounds its horn
## while it stands and drives off a horn later. Either way it is let go and does not stand for good: she is struck in
## the end, since she never moves.
func _test_a_car_that_pulls_off_at_her_warns_her_in_time(t: TestRunner) -> void:
	for road: Array in _roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var needs := Tuning.required_horn_time(street.road_px())
		for lane: int in street.road_lanes():
			for speed: float in [Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y]:
				var reach := _covered_from_a_stand(Tuning.car_horn_time(street.road_px()), speed)
				for from_nose: float in [40.0, reach + 2.0]:
					var met := await _a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false)
					var what := "a car of %.0fpx/s standing %.0fpx from her in lane %d of a road of %.0fpx" \
							% [speed, from_nose, lane, street.road_px()]
					t.check(met["horn"] >= 0.0 and met["strike"] >= 0.0,
							"%s is let go, warns her and reaches her (horn %.2fs, strike %.2fs)"
							% [what, met["horn"], met["strike"]])
					t.check(met["strike"] - met["horn"] >= needs and met["strike"] >= needs,
							"%s warns her %.2fs before its nose reaches her, %.2fs after it is let go, at least the %.2fs to walk the road"
							% [what, met["strike"] - met["horn"], met["strike"], needs])

## **Nearer than a horn could warn her, a car does not run her over while she walks off at once, and drives off once
## she has**: let go 40px behind her, it stands while she walks out of its path toward the road's far curb, sounds
## nothing at her while she is in its path, and drives within a horn of being let go. A car speeding up past her
## while she is still within the horn's band beside its path sounds its horn as it goes, as one at its speed would.
func _test_a_car_that_would_pull_off_at_her_waits_while_she_walks_off(t: TestRunner) -> void:
	for road: Array in _roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var met := await _a_car_pulling_off_at_her(t, lattice, vertical, street.road_lanes()[1], Tuning.CAR_SPEED.x,
				40.0, true)
		t.check(met["strike"] < 0.0 and met["out of its path"] >= 0.0
				and (met["horn"] < 0.0 or met["horn"] >= met["out of its path"]),
				"walking off a road of %.0fpx in front of a car let go 40px from her, she is not struck and hears nothing while she is in its path (horn %.2fs, out of its path %.2fs, strike %.2fs)"
				% [street.road_px(), met["horn"], met["out of its path"], met["strike"]])
		t.check(met["drives"] >= 0.0 and met["drives"] <= Tuning.car_horn_time(street.road_px()),
				"and it drives off %.2fs after it is let go, within a horn of %.2fs"
				% [met["drives"], Tuning.car_horn_time(street.road_px())])

## **Beside its path she holds no car**: with her 20px to the side of a standing car's line, 40px in front of its
## nose, toward the road's middle (out of the strike's width and inside the horn's band), it is let go and drives
## off at once, sounds no horn while it stands, and drives past her without striking. On all three roads.
func _test_a_car_drives_off_past_her_beside_its_path(t: TestRunner) -> void:
	for road: Array in _roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var met := await _a_car_pulling_off_at_her(t, lattice, vertical, street.road_lanes()[1], Tuning.CAR_SPEED.x,
				40.0, false, 20.0)
		t.check(met["on the road"] and met["drives"] >= 0.0 and met["drives"] <= 0.3,
				"a car let go with her on the road 20px beside its line, on a road of %.0fpx, drives off at once (%.2fs after)"
				% [street.road_px(), met["drives"]])
		t.check(met["strike"] < 0.0 and (met["horn"] < 0.0 or met["horn"] >= met["moves"]),
				"and sounds nothing while it stands, nor strikes her (horn %.2fs, moves %.2fs, strike %.2fs)"
				% [met["horn"], met["moves"], met["strike"]])

## **A car that turns off its line short of her does not stand for her, and still does where it reaches her**: on
## all three roads, a car let go with a turn round (`CarTurn.about_face()`) whose arc begins 10px in front of its
## centre, with her on its line 40, 60 and 90px in front of its nose, past where it leaves its line, drives off at
## once, sounds nothing and turns away without striking her. With her 4px past where the arc begins, where its nose
## still swings on over her as it starts round, and with her 40px in front of its nose and the arc 70px on, short of
## which it reaches her on its line, it stands for her and warns her as a car with no turn does.
func _test_a_car_turning_short_of_her_does_not_stand_for_her(t: TestRunner) -> void:
	for road: Array in _roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var lane: int = street.road_lanes()[1]
		for from_nose: float in [40.0, 60.0, 90.0]:
			var met := await _a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x, from_nose, false,
					0.0, 10.0)
			t.check(met["drives"] >= 0.0 and met["drives"] <= 0.3 and met["horn"] < 0.0 and met["strike"] < 0.0,
					"a car let go to turn round 10px on, with her %.0fpx from its nose on a road of %.0fpx, drives off at once (%.2fs after) and turns away, sounding nothing (horn %.2fs) and not striking her (%.2fs)"
					% [from_nose, street.road_px(), met["drives"], met["horn"], met["strike"]])
		var needs := Tuning.required_horn_time(street.road_px())
		for reaches: Array in [[14.0, 10.0], [40.0, 70.0]]:
			var met := await _a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x, reaches[0], false,
					0.0, reaches[1])
			t.check(met["horn"] >= 0.0 and met["strike"] >= 0.0 and met["strike"] - met["horn"] >= needs,
					"a car let go to turn round %.0fpx on, with her %.0fpx from its nose on a road of %.0fpx, stands for her and warns her %.2fs before it reaches her, at least the %.2fs to walk the road (horn %.2fs, strike %.2fs)"
					% [reaches[1], reaches[0], street.road_px(), met["strike"] - met["horn"], needs, met["horn"],
					met["strike"]])

## **A car speeding up toward a turn short of her is silent**: let go with her just past the reach its horn has as
## it pulls off, so that it does not stand for her, on its line, and a turn round whose arc begins 10px in front of
## its centre, it drives off and turns away with no horn; the same car with no turn sounds its horn at her, so it is
## the turn, not the distance, that keeps it silent. On all three roads.
func _test_a_car_speeding_up_toward_a_turn_short_of_her_is_silent(t: TestRunner) -> void:
	for road: Array in _roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var lane: int = street.road_lanes()[1]
		var speed := Tuning.CAR_SPEED.x
		var from_nose := _covered_from_a_stand(Tuning.car_horn_time(street.road_px()), speed) + 2.0
		var turning := await _a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false, 0.0, 10.0)
		var straight := await _a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false)
		t.check(turning["drives"] >= 0.0 and turning["horn"] < 0.0 and turning["strike"] < 0.0 and straight["horn"] >= 0.0,
				"a car let go %.0fpx from her on a road of %.0fpx, to turn round 10px on, drives off (%.2fs after) with no horn (%.2fs) and no strike (%.2fs), where with no turn it sounds its horn (%.2fs)"
				% [from_nose, street.road_px(), turning["drives"], turning["horn"], turning["strike"], straight["horn"]])

## One car of the crowd standing in lane `lane` of the fourth street of that direction on a map of nothing but
## `lattice`'s streets, held there by an event figure in front of it (the crowd stands for one, `CarStrategy`), with
## her standing on the road `from_nose` px in front of its nose; then the figure goes and the crowd is handed her, and
## she stands there or, `walks_off`, walks at once across the road to its far curb; `beside` px to the side of the
## car's line, toward the road's middle, where it is not 0; and, where `turns_at` is not less than 0, handed a turn round
## (`CarTurn.about_face()`) as it is let go, whose arc begins `turns_at` px in front of its centre. The seconds from then to the car's
## first horn at her, to its strike, to the first tick it moves, to the first it drives fast enough to strike
## anybody and to the first she is out of its path (further from its line than the strike reaches), each -1 for
## never.
func _a_car_pulling_off_at_her(t: TestRunner, lattice: StreetLattice, vertical: bool, lane: int, speed: float,
		from_nose: float, walks_off: bool, beside := 0.0, turns_at := -1.0) -> Dictionary:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var crowd := a_crowd(t, map)
	crowd.leave_out(true, false)
	var street := lattice.streets(vertical)
	var heading := (Vector2.DOWN if vertical else Vector2.RIGHT) * CrowdLanes.road_direction(street, lane)
	var line := CrowdLanes.lane_centre(street, 3, lane)
	# She stands in the middle of the fourth block along the street, and the car stands where its nose is
	# `from_nose` short of her: placed further back still, it drives up to the figure in front of that place.
	var along := lattice.cross_streets(vertical).end_px(3) + lattice.block() * Tuning.TILE_SIZE * 0.5
	var her_place := Vector2(line, along) if vertical else Vector2(along, line)
	var stands_at := her_place - heading * (Tuning.CAR_STRIKE_HALF_LENGTH + from_nose)
	var placed := crowd.add_recipe_actor("car", CrowdAgent.Kind.CAR, stands_at - heading * 120.0, heading, speed, 1)
	t.check(placed["error"] == "", "the car is placed: %s" % placed["error"])
	var car: CrowdAgent = placed["actor"]
	var figure := MoveProposal.new()
	figure.use_body_radius(8.0)
	figure.be_walked_round(true)
	var figure_at := stands_at + heading * (Tuning.CAR_STRIKE_HALF_LENGTH + CarStrategy.FIGURE_SETBACK + 8.0)
	# Stepped into place from beside the lane on the second tick, as a figure that has moved: the crowd gives way
	# to a figure that moved and not to one that was only put there.
	map.list_move(figure, figure_at + heading.orthogonal() * 6.0)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	crowd.use_focus(FakeCrowdFocus.new(her_place))
	var at := {}
	var now := [0]
	bus.car_near_miss.connect(func(_where: Vector2) -> void:
		if not at.has("horn"):
			at["horn"] = now[0])
	bus.hard_fail_triggered.connect(func(_why: String) -> void: at["strike"] = now[0])
	# Toward the road's middle from the car's line, and on over it to the far curb.
	var to_middle := signf(street.middle_px(3) - line)
	var inward := Vector2(to_middle, 0.0) if vertical else Vector2(0.0, to_middle)
	var off := her_place + inward * street.road_px()
	var each := func(ticks: int) -> bool:
		now[0] = ticks
		if ticks == 2:
			figure.place(figure_at)
		if not at.has("let go"):
			# Let go once it has stood a little while, with her `from_nose` in front of where it stands.
			if ticks < 30 or car.speed() > 0.0:
				return false
			at["let go"] = ticks
			map.unlist_move(figure)
			her.global_position = car.global_position + heading * (Tuning.CAR_STRIKE_HALF_LENGTH + from_nose) \
					+ inward * beside
			at["on the road"] = Tile.is_road(map.tile_type_at_world(her.global_position))
			if turns_at >= 0.0:
				var way := CrowdLanes.road_direction(street, lane)
				var from := car.global_position.y if vertical else car.global_position.x
				car.take_the_turn(CarTurn.about_face(lattice, vertical, way, 3, lane, line, from + way * turns_at,
						CrowdLanes.road_lane(street, -way), Vector2i(-1, -1)), turns_at)
			crowd.use_player(her)
			return false
		if walks_off:
			her.global_position = her.global_position.move_toward(off,
					Tuning.WALK_SPEED * Engine.time_scale / Engine.physics_ticks_per_second)
		var across := absf((her.global_position - car.global_position).dot(heading.orthogonal()))
		if not at.has("out of its path") and across > Tuning.CAR_STRIKE_HALF_WIDTH:
			at["out of its path"] = ticks
		if not at.has("moves") and car.speed() > 0.0:
			at["moves"] = ticks
		if not at.has("drives") and car.speed() >= Tuning.CAR_STRIKE_MIN_SPEED:
			at["drives"] = ticks
		return at.has("strike") or ((walks_off or beside > 0.0 or turns_at >= 0.0) and at.has("drives")
				and ticks - int(at["drives"]) > 60)
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(10.0), PhysicsTicks.FASTER, each)
	map.unlist_move(figure)
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	her.free()
	bus.free()
	free_crowd(crowd)
	var met := {"on the road": at.get("on the road", false)}
	for what: String in ["horn", "strike", "moves", "drives", "out of its path"]:
		met[what] = float(int(at[what]) - int(at["let go"])) / float(Engine.physics_ticks_per_second) \
				if at.has(what) and at.has("let go") else -1.0
	return met

## **The cars of the events keep the same contract**, the patrol car, the fire truck and the unmarked van
## (`VehicleSpec`): driven at her where she stands in their lane, on both directions' roads of today's
## streets and of the player's, each warns her at least as long before its strike as she needs to walk the road.
## The van is its row without the man it pulls up to let out and the notice it does so on, so that it drives on.
func _test_an_events_car_driven_at_her_warns_her_in_time(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
		var van := Shipped.rows().by_id("abduction").redraft()
		van.hunt(null)
		van.hunting(null)
		van.notice(null)
		for row: EventDef in [Shipped.rows().by_id("police_patrol"), Shipped.rows().by_id("fire_truck"), van.build()]:
			for vertical: bool in [true, false]:
				var street := lattice.streets(vertical)
				var along := lattice.cross_streets(vertical).end_px(3) + lattice.block() * Tuning.TILE_SIZE * 0.5
				var warning := _the_warning_of_an_event(t, map, row, vertical, along)
				t.check(warning >= Tuning.required_horn_time(street.road_px()),
						"%s warns her %.2fs before it strikes, at least the %.2fs to walk %.0fpx of road"
						% [row.id(), warning, Tuning.required_horn_time(street.road_px()), street.road_px()])

## Seconds from the mark over her head to the strike of the car of `def`, driven down the fourth street of that
## direction of `map` at her, who stands `along` it in its lane. -1 where it never warned or never struck.
func _the_warning_of_an_event(t: TestRunner, map: CityMap, def: EventDef, vertical: bool, along: float) -> float:
	var street := map.lattice().streets(vertical)
	var lane := CrowdLanes.lane_centre(street, 3, CrowdLanes.road_lane(street, 1.0))
	var her := Vector2(lane, along) if vertical else Vector2(along, lane)
	var heading := Vector2.DOWN if vertical else Vector2.RIGHT
	var warns := EventCarDriving.PATROL_STRIKE_LEAD + Tuning.car_horn_time(map.lattice().widest_road_px())
	var from := her - heading * (def.speed() * warns + 100.0)
	var where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	car.setup(def, from, PackedVector2Array([from, her + heading * 400.0]), heading,
			EventSurroundings.new().reading(Shipped.rows()).on(map).hearing(where))
	car.restore(EventSave.new(def.telegraphs_for(), 0.0))
	t.add_child(car)
	car.set_process(false)
	where.tell(her, her + heading.orthogonal() * Tuning.PLAYER_BODY_RADIUS)
	var warned_at := -1
	var struck_at := -1
	var step := 1.0 / 60.0
	for frame in int(14.0 / step):
		car.step(step)
		if warned_at < 0 and car.closes_on(her):
			warned_at = frame
		if car.is_lethal_at(her):
			struck_at = frame
			break
	car.free()
	return float(struck_at - warned_at) * step if warned_at >= 0 and struck_at >= 0 else -1.0

## The three answers a walker may be given at a door are one draw of one number, so the two fractions have
## to leave something over — held is the remainder, and a remainder of nothing is a door nobody is ever
## held at with no error anywhere to say so.
func _test_a_door_holds_some_walkers(t: TestRunner) -> void:
	t.check(WalkerStrategy.WALKER_DOOR_PASS_FRACTION + WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION < 1.0,
			"No walker is ever held at a door: pass %.3f + turn back %.3f leaves nothing"
			% [WalkerStrategy.WALKER_DOOR_PASS_FRACTION, WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION])

## A walker going round a solid body has to have finished crossing to the other lane of its own footway by
## the time it gets there. Stated over the distance rather than the time, because what it is really about
## is where the walker is when it reaches the body.
func _test_a_walker_can_get_round_a_body(t: TestRunner) -> void:
	for street in _every_street():
		var lane_gap := _between_the_lanes_of_a_sidewalk(street)
		var crossing_run := lane_gap / CrowdAgent.STEER_SPEED * Tuning.PEDESTRIAN_SPEED.y
		var start := float(WalkerStrategy.WALKER_BODY_SIDESTEP_TILES * Tuning.TILE_SIZE)
		t.check(start >= crossing_run,
				"A walker cannot get round a body: it starts %.0fpx out and needs %.0fpx to cross the %.0fpx "
				% [start, crossing_run, lane_gap] + "to the other lane of its footway")

## **How near her line a walker has to come to make way, and how far it steps over**, hold against the lanes of every
## sidewalk: somebody passing her midway between two lanes makes way, and somebody in the far lane from hers does not;
## and a walker that steps over for her is clear of her and stops short of the other lane.
func _test_a_walker_makes_way_by_the_lanes_of_its_sidewalk(t: TestRunner) -> void:
	for street in _every_street():
		var gap := _between_the_lanes_of_a_sidewalk(street)
		t.check(WalkerStrategy.CROWD_YIELD_LATERAL > gap * 0.5 and WalkerStrategy.CROWD_YIELD_LATERAL < gap,
				"a walker makes way within %.0fpx of its line, past half of the %.0f between two lanes and short of all"
				% [WalkerStrategy.CROWD_YIELD_LATERAL, gap])
		t.check(Tuning.BUMP_STEP_ASIDE > Tuning.BUMP_CLEAR_RADIUS and Tuning.BUMP_STEP_ASIDE < gap,
				"a walker steps %.0fpx over, past the %.0f that clear her and short of the next lane at %.0f"
				% [Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_CLEAR_RADIUS, gap])

## **A checkpoint's hut holds both lanes of its own sidewalk and no other, and its boom both lanes of its road**: the
## hut stands on the middle line of the sidewalk and the boom on the middle line of the road, on streets of any width.
func _test_a_checkpoint_holds_the_lanes_it_stands_across(t: TestRunner) -> void:
	for street in _every_street():
		for hut_lane in street.sidewalk_lanes():
			var hut := street.sidewalk_middle_px(hut_lane)
			for offset in street.sidewalk_lanes():
				var apart := absf(CrowdLanes.walker_lane_centre(street, 0, offset, street.sidewalk_lanes()) - hut)
				var its_own := (offset < street.road_start()) == (hut_lane < street.road_start())
				t.check((apart <= WalkerDoorHold.LANE_TOLERANCE) == its_own,
						"a hut holds the lane %.0fpx off it: %s, its tolerance is %.0f"
						% [apart, its_own, WalkerDoorHold.LANE_TOLERANCE])
		for offset in street.sidewalk_lanes():
			var off_the_boom := absf(CrowdLanes.walker_lane_centre(street, 0, offset, street.sidewalk_lanes())
					- street.middle_px(0))
			t.check(off_the_boom > WalkerDoorHold.LANE_TOLERANCE,
					"the boom, %.0fpx off a walker's lane, is no hut of his" % off_the_boom)
		for offset in street.road_lanes():
			var off_its_line := absf(CrowdLanes.lane_centre(street, 0, offset) - street.middle_px(0))
			t.check(off_its_line < Crowd.GATE_LANE_TOLERANCE,
					"a car's lane, %.0fpx off the boom's middle, is held by it (tolerance %.0f)"
					% [off_its_line, Crowd.GATE_LANE_TOLERANCE])

## Today's streets and the player's, both directions of each.
func _every_street() -> Array[StreetSection]:
	return [Lattices.up(), Lattices.across(), Lattices.the_players_streets().up(), Lattices.the_players_streets().across()]

## How far apart the two lines lie that walkers go down one sidewalk of `street` by.
func _between_the_lanes_of_a_sidewalk(street: StreetSection) -> float:
	var lanes := street.sidewalk_lanes()
	return CrowdLanes.walker_lane_centre(street, 0, lanes[1], lanes) - CrowdLanes.walker_lane_centre(street, 0, lanes[0], lanes)

# --------------------------------------------------------------------- signals ---

## A zebra on an ordinary street is kept by the drivers: traffic gives way to somebody standing at the
## kerb, and `CAR_ZEBRA_SIGHT` is what makes that visible before she steps off. On a main road nobody
## gives way, and the only thing standing between her and a hard fail is the length of the light — so
## the side street's green has to be long enough to cross the carriageway with the same doubled margin
## every other lethal thing in the game owes. Stated over the crossing she is making rather than over
## the light she is watching: it is the side street that is green while the main road is stopped, and the
## main road runs up the screen.
func _test_the_side_streets_green_clears_the_carriageway(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		var road := lattice.up().road_px()
		t.check(Tuning.SIGNAL_SIDE_GREEN_SECONDS > Tuning.required_horn_time(road),
				"Unfair signal: side green %.2fs < %.2fs needed to cross %.0fpx of carriageway"
				% [Tuning.SIGNAL_SIDE_GREEN_SECONDS, Tuning.required_horn_time(road), road])

## **She walks onto the main road as the side street's green begins, and no car of it can still strike her
## there**: the slowest car, which commits as the amber begins with its nose just nearer the box than it can
## stop in, has driven that distance, the box and its own lethal front half by the time the amber is over.
## The box is as long along the main road as the streets that cross it are wide.
func _test_the_amber_clears_the_lethal_half_of_a_committed_car(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		var slowest := Tuning.CAR_SPEED.x
		var box := lattice.across().width_px()
		var drives := CarStrategy.braking_distance(slowest) + box + Tuning.CAR_STRIKE_HALF_LENGTH
		t.check(Tuning.signal_amber_seconds(box) * slowest > drives,
				"Unfair signal: a car drives %.0fpx in an amber of %.2fs < the %.0fpx out of a box of %.0fpx"
				% [Tuning.signal_amber_seconds(box) * slowest, Tuning.signal_amber_seconds(box), drives, box])
		t.check(Tuning.signal_main_green_seconds(lattice.across().period_px(), box) > Tuning.SIGNAL_SIDE_GREEN_SECONDS,
				"and the two ambers leave the main road the longer green (%.1fs)"
				% Tuning.signal_main_green_seconds(lattice.across().period_px(), box))

# -------------------------------------------------------------- return patrols ---

## The return leg's own pacing is fair by construction as long as its shape holds: an interval that
## is ordered and strictly shorter than `AHEAD_INTERVAL`'s on both ends — the rows this owes have to
## be able to land inside the return leg they were sized against, not merely inside "the day" the
## ordinary pacing still covers.
func _test_the_return_patrols_keep_their_shape(t: TestRunner) -> void:
	t.check(EventDirector.RETURN_PATROL_INTERVAL.x <= EventDirector.RETURN_PATROL_INTERVAL.y,
			"RETURN_PATROL_INTERVAL is not ordered: %s" % EventDirector.RETURN_PATROL_INTERVAL)
	t.check(EventDirector.RETURN_PATROL_INTERVAL.x < EventDirector.AHEAD_INTERVAL.x
			and EventDirector.RETURN_PATROL_INTERVAL.y < EventDirector.AHEAD_INTERVAL.y,
			("RETURN_PATROL_INTERVAL %s is not shorter than AHEAD_INTERVAL %s: the return "
			% [EventDirector.RETURN_PATROL_INTERVAL, EventDirector.AHEAD_INTERVAL])
			+ "would owe patrols no faster than an ordinary walk already gets")

# ------------------------------------------------------------------ calm areas ---

## A day spoils every calm area she has used so far this act, so an act of N days burns N of them
## and the last day of an act is winnable only with one more in reserve. `CityGenerator`'s floor
## on calm areas is authored apart from the act lengths, so the two are held together here:
## moving an act boundary, or lengthening the run, fails this rather than leaving the last day of
## an act short of places to recover.
func _test_the_city_has_a_calm_area_for_every_day_of_an_act(t: TestRunner) -> void:
	var needed := Tuning.calm_areas_needed()
	t.check(CityGenerator.MIN_CALM_BLOCKS >= needed,
			"Unfair city: MIN_CALM_BLOCKS %d < %d calm areas the longest act (%d days) needs"
			% [CityGenerator.MIN_CALM_BLOCKS, needed, Tuning.longest_act_days()])
