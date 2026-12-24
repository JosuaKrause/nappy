extends "res://tests/pull_off_rig.gd"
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

## How far past the reach of its horn she stands, from a car's nose to her middle, for the car not to stand for her, in
## px: her body and her stroller in front of it, and a little.
const JUST_OUT_OF_REACH := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS + 4.0

func run(t: TestRunner) -> void:
	_test_the_horn_is_long_enough_to_cross_the_carriageway(t)
	await _test_a_car_driven_at_her_warns_her_in_time(t)
	await _test_a_car_driven_into_a_box_warns_for_the_wider_road(t)
	await _test_a_car_that_pulls_off_at_her_warns_her_in_time(t)
	await _test_a_car_that_would_pull_off_at_her_waits_while_she_walks_off(t)
	await _test_a_car_speeding_up_toward_a_turn_short_of_her_is_silent(t)
	await _test_a_car_turning_round_back_at_her_does_not_set_off(t)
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
		var needs := Tuning.CAR_SPEED.y * Tuning.car_horn_time(widest) + TheCar.half_length(Vector2.RIGHT)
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
				var along := lattice.cross_streets(vertical).end_px(3) + lattice.cross_streets(vertical).block() * Tuning.TILE_SIZE * 0.5
				var warning := await _the_warning_of_a_car(t, lattice, vertical, along, speed)
				t.check(warning >= Tuning.required_horn_time(street.road_px()),
						"a car at %.0fpx/s warns her %.2fs before it strikes, at least the %.2fs to walk %.0fpx of road"
						% [speed, warning, Tuning.required_horn_time(street.road_px()), street.road_px()])

## **In a junction box she has the wider road's warning**, whichever street the car is on: driven down the
## narrower of the two at her in the middle of the box, where the way off it is the wider one's. The wider one is the main
## road, its lights out, where a car owes her its horn alone: over an ordinary street she has the right there as on the
## paint beside her, and the car stands for her.
func _test_a_car_driven_into_a_box_warns_for_the_wider_road(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var warning := await _the_warning_of_a_car(t, lattice, false, lattice.up().middle_px(3), Tuning.CAR_SPEED.y, 3)
	var widest := lattice.up().road_px()
	t.check(widest > lattice.across().road_px(), "the street the car is not on has the wider road")
	t.check(warning >= Tuning.required_horn_time(widest),
			"driven across a box at her, a car warns her %.2fs, at least the %.2fs to walk the wider road's %.0fpx"
			% [warning, Tuning.required_horn_time(widest), widest])

## Seconds from the horn to the strike of one car of the crowd that drives at `speed` at her, who stands
## `along` its street in its lane: the fourth street of that direction on a map of nothing but `lattice`'s
## streets, with the lights out, so that none holds it. It goes down the lane by the far curb, the lower or
## the righthand one, whose line lies in its own tile on every one of these roads. The main road runs up corridor
## `main_road`, another street but where the case is about it. -1 where it never sounded or never struck.
func _the_warning_of_a_car(t: TestRunner, lattice: StreetLattice, vertical: bool, along: float,
		speed: float, main_road := StreetMap.MAIN_ROAD) -> float:
	var map := StreetMap.full(main_road, [], lattice)
	var lights := TrafficSignals.new(map)
	lights.use_power(false)
	var crowd := a_crowd(t, map, null, lights)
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

## **A car that pulls off from a stand warns her in time, however near her it stood**: at the slowest and the fastest
## a car goes, in both lanes of roads of 64, 96 and 128px, standing in its lane `from_nose` px in front of a car that
## stood and is let go, she is warned at least as long before its nose reaches her as she needs to walk the road, from
## just past the reach a horn has as the car pulls off (`covered_from_a_stand()` in the road's horn), counted while it
## speeds up, unless it stands for her first, since it has not come to its own speed by then. From 40px it does not set off for as long as she stands there, and sounds its horn once it has stood one for
## her.
func _test_a_car_that_pulls_off_at_her_warns_her_in_time(t: TestRunner) -> void:
	var reached := 0
	for road: Array in roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var needs := Tuning.required_horn_time(street.road_px())
		for lane: int in street.road_lanes():
			for speed: float in [Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y]:
				var reach := covered_from_a_stand(Tuning.car_horn_time(street.road_px()), speed)
				var near := await a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, 40.0, false)
				t.check(near["moves"] < 0.0 and near["strike"] < 0.0,
						"a car of %.0fpx/s standing 40px from her in lane %d of a road of %.0fpx does not set off while she stands there"
						% [speed, lane, street.road_px()])
				# About a horn's length of standing for her, and no earlier (the playtest spry-lynx).
				var horn := Tuning.car_horn_time(street.road_px())
				t.check(near["horn"] >= horn and near["horn"] <= horn + 0.5,
						"and sounds its horn once it has stood %.2fs for her (%.2fs)" % [horn, near["horn"]])
				for from_nose: float in [reach + JUST_OUT_OF_REACH]:
					var met := await a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false)
					var what := "a car of %.0fpx/s standing %.0fpx from her in lane %d of a road of %.0fpx" \
							% [speed, from_nose, lane, street.road_px()]
					t.check(met["horn"] >= 0.0, "%s is let go and warns her (horn %.2fs)" % [what, met["horn"]])
					reached += int(met["strike"] >= 0.0)
					t.check(met["strike"] < 0.0 or (met["strike"] - met["horn"] >= needs and met["strike"] >= needs),
							"%s warns her %s before it strikes her, %.2fs after it is let go, at least the %.2fs to walk the road"
							% [what, warning(met), met["strike"], needs])
	t.check(reached > 0, "some of them had their speed again by then and reached her (%d)" % reached)

## **Nearer than a horn could warn her, a car does not run her over while she walks off at once, and drives off once
## she has**: let go 40px behind her, it stands while she walks out of its path toward the road's far curb, sounds
## nothing at her while she is in its path, and drives within a horn of being let go. A car speeding up past her
## while she is still within the horn's band beside its path sounds its horn as it goes, as one at its speed would.
func _test_a_car_that_would_pull_off_at_her_waits_while_she_walks_off(t: TestRunner) -> void:
	for road: Array in roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var met := await a_car_pulling_off_at_her(t, lattice, vertical, street.road_lanes()[1], Tuning.CAR_SPEED.x,
				40.0, true)
		t.check(met["strike"] < 0.0 and met["out of its path"] >= 0.0
				and (met["horn"] < 0.0 or met["horn"] >= met["out of its path"]),
				"walking off a road of %.0fpx in front of a car let go 40px from her, she is not struck and hears nothing while she is in its path (horn %.2fs, out of its path %.2fs, strike %.2fs)"
				% [street.road_px(), met["horn"], met["out of its path"], met["strike"]])
		t.check(met["drives"] >= 0.0 and met["drives"] <= Tuning.car_horn_time(street.road_px()),
				"and it drives off %.2fs after it is let go, within a horn of %.2fs"
				% [met["drives"], Tuning.car_horn_time(street.road_px())])

## **A car speeding up toward a turn short of her is silent**: let go with her just past the reach its horn has as
## it pulls off, so that it does not stand for her, on its line, and a turn round whose arc begins 10px in front of
## its centre, it drives off and turns away with no horn; the same car with no turn sounds its horn at her, so it is
## the turn, not the distance, that keeps it silent. On all three roads.
func _test_a_car_speeding_up_toward_a_turn_short_of_her_is_silent(t: TestRunner) -> void:
	for road: Array in roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var lane: int = street.road_lanes()[1]
		var speed := Tuning.CAR_SPEED.x
		var from_nose := covered_from_a_stand(Tuning.car_horn_time(street.road_px()), speed) + JUST_OUT_OF_REACH
		var turning := await a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false, 0.0,
				Way.ROUND_SOON)
		var straight := await a_car_pulling_off_at_her(t, lattice, vertical, lane, speed, from_nose, false)
		t.check(turning["drives"] >= 0.0 and turning["horn"] < 0.0 and turning["strike"] < 0.0 and straight["horn"] >= 0.0,
				"a car let go %.0fpx from her on a road of %.0fpx, to turn round 10px on, drives off (%.2fs after) with no horn (%.2fs) and no strike (%.2fs), where with no turn it sounds its horn (%.2fs)"
				% [from_nose, street.road_px(), turning["drives"], turning["horn"], turning["strike"], straight["horn"]])

## **A car that would turn round and come back at her does not set off**: with a turn round whose arc begins 10px in
## front of its centre, and her 60px behind its centre on the line of the lane its turn lands it in, it stands for as
## long as she is there, on the game's two roads, 96 and 128 px. Its way to her is round its arc and back down the other lane,
## which its line, ahead of it, never meets. A road of 64 px has no half turn a car stays on the road in.
func _test_a_car_turning_round_back_at_her_does_not_set_off(t: TestRunner) -> void:
	for road: Array in [[Lattices.the_players_streets(), false], [Lattices.the_players_streets(), true]]:
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var lane: int = street.road_lanes()[0]
		var line := CrowdLanes.lane_centre(street, 3, lane)
		var lands := CrowdLanes.road_lane(street, -CrowdLanes.road_direction(street, lane))
		var beside := absf(CrowdLanes.lane_centre(street, 3, lands) - line)
		var met := await a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x,
				-TheCar.half_length(Vector2.DOWN) - 60.0, false, beside, Way.ROUND_SOON)
		t.check(met["strike"] < 0.0 and met["moves"] < 0.0,
				"a car that would turn round on a road of %.0fpx and come back at her 60px behind it stands (moves %.2fs)"
				% [street.road_px(), met["moves"]])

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
				var along := lattice.cross_streets(vertical).end_px(3) + lattice.cross_streets(vertical).block() * Tuning.TILE_SIZE * 0.5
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
		var drives := CarStrategy.braking_distance(slowest) + box + TheCar.half_length(Vector2.DOWN)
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
