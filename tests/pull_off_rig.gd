extends "res://tests/crowd_street_rig.gd"
## **A car of the crowd let go in front of her, and what it does**: one car standing in a lane of a map of nothing but
## streets (`tests/fixtures/street_map.gd`), held by an event figure until it is let go, straight on or committed to a
## turn the way the game commits one, with her standing or walking off in front of it, and the seconds from then to
## its horn, its strike and its moving off. `tests/test_tuning_fairness.gd` and the table of cases
## (`tests/way_table_rig.gd`) read the traffic fairness contract off it, on today's streets and the player's.

const BUS := preload("res://src/autoload/event_bus.gd")

## How a car of the table is let go (`tests/way_table_rig.gd`): straight on; handed a turn round
## (`CarTurn.about_face()`) whose arc begins 10px or 70px in front of its centre, or at its centre, so that it is in
## its arc already; or handed the turn into the side street ahead, toward its own kerb (`CarTurn.into_an_arm()`),
## standing 10px short of where the arc begins.
enum Way { STRAIGHT, ROUND_SOON, ROUND_LATER, IN_ITS_ARC, INTO_A_SIDE_STREET }

## The roads a car pulls off on, as `[lattice, whether the street runs up the screen]`: one of 64px, narrower
## than any of the game's, and the game's of 96 across and 128 up.
func roads_pulled_off_on() -> Array[Array]:
	return [[Lattices.square_tiles(), true], [Lattices.the_players_streets(), false], [Lattices.the_players_streets(), true]]

## The px a car covers in `seconds` from a stand, speeding up at `CarStrategy.CAR_ACCELERATE` to `speed` and going on
## at it: as far as the horn of a car pulling off reaches.
func covered_from_a_stand(seconds: float, speed: float) -> float:
	var speeding := speed / CarStrategy.CAR_ACCELERATE
	if seconds <= speeding:
		return CarStrategy.CAR_ACCELERATE * seconds * seconds * 0.5
	return speed * speeding * 0.5 + speed * (seconds - speeding)

## The warning a run of the rig measured, for a message: the seconds from the horn to the strike, or that there was no
## horn or no strike.
func warning(met: Dictionary) -> String:
	if met["strike"] < 0.0:
		return "with no strike"
	return "%.2fs" % (met["strike"] - met["horn"]) if met["horn"] >= 0.0 else "with no horn"

## The longest a run of `a_car_pulling_off_at_her()` lasts, in seconds: two of the longest horn standing for her, a turn
## round and the way back at her with time over.
const RUN_UP_TO := 14.0

## How long a car stands, in seconds, before a run of the rig is over with it standing: the whole run, where a case asks
## whether it stands for good.
var stands_at_most := RUN_UP_TO

## How far a car let go has come once it has moved off, in px. A turn whose arc leaves her clear by a hair's breadth can begin
## and be asked again a tick later, a tenth of a px on, where it touches her: the car stands, and nobody sees that it stirred.
const HAS_MOVED := 1.0

## One car of the crowd standing in lane `lane` of the fourth street of that direction on `map`, a map of nothing but
## `lattice`'s streets (one made for the run where none is handed in), held there by an event figure in front of it (the
## crowd stands for one, `CarStrategy`), with her standing on the road `from_nose` px in front of its nose; then the
## figure goes, the car is let go as `way` says (`Way`) and the crowd is handed her, and she stands there or,
## `walks_off`, walks at once across the road to its far curb; `beside` px to the side of the car's line, toward the
## road's middle, and the other way below 0. The car stands in the middle of the fourth block, or, let go into a side
## street, 10px short of where its turn into the arm ahead begins. Its ticks are taken `faster` times as often as the
## engine's rate. The seconds from being let go to the car's first horn at her, to its strike, to the first tick it
## has moved by (`HAS_MOVED`), to the first it drives fast enough to strike anybody and to the first she is out of its path (further from
## its line than the strike reaches), each -1 for never; and `closest`, how near its strike box came to her on the way
## it drove, in px outside the box, asked at four points between each two ticks (`nearest_the_box_came()`). A run ends
## at the strike, once the car is on no turn and she is behind its centre, where nothing it does can reach her, or
## once it has stood `stands_at_most`, or after `RUN_UP_TO`.
func a_car_pulling_off_at_her(t: TestRunner, lattice: StreetLattice, vertical: bool, lane: int, speed: float,
		from_nose: float, walks_off: bool, beside := 0.0, way := Way.STRAIGHT, map: CityMap = null,
		faster := PhysicsTicks.FASTER) -> Dictionary:
	if map == null:
		map = StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var crowd := a_crowd(t, map)
	crowd.leave_out(true, false)
	var street := lattice.streets(vertical)
	var direction := CrowdLanes.road_direction(street, lane)
	var heading := (Vector2.DOWN if vertical else Vector2.RIGHT) * direction
	var line := CrowdLanes.lane_centre(street, 3, lane)
	# Toward the road's middle from the car's line, and on over it to the far curb.
	var to_middle := signf(street.middle_px(3) - line)
	var inward := Vector2(to_middle, 0.0) if vertical else Vector2(0.0, to_middle)
	# The car stands in the middle of the fourth block along the street, its nose `from_nose` short of her, or 10px
	# short of where its turn into the side street ahead begins: placed further back still, it drives up to the
	# figure in front of that place.
	var along := lattice.cross_streets(vertical).end_px(3) + lattice.cross_streets(vertical).block() * Tuning.TILE_SIZE * 0.5 \
			- direction * (TheCar.half_length(heading) + from_nose)
	if way == Way.INTO_A_SIDE_STREET:
		along = _into_the_side_street(lattice, vertical, lane, line, -to_middle, Vector2i(-1, -1)).entry_point_along() \
				- direction * 10.0
	var stands_at := Vector2(line, along) if vertical else Vector2(along, line)
	var placed := crowd.add_recipe_actor("car", CrowdAgent.Kind.CAR, stands_at - heading * 120.0, heading, speed, 1)
	t.check(placed["error"] == "", "the car is placed: %s" % placed["error"])
	var car: CrowdAgent = placed["actor"]
	var figure := MoveProposal.new()
	figure.use_body_radius(8.0)
	figure.be_walked_round(true)
	var figure_at := stands_at + heading * (TheCar.half_length(heading) + CarStrategy.FIGURE_SETBACK + 8.0)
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
	crowd.use_focus(FakeCrowdFocus.new(stands_at))
	var at := {}
	var now := [0]
	bus.car_near_miss.connect(func(_where: Vector2) -> void:
		if not at.has("horn"):
			at["horn"] = now[0])
	bus.hard_fail_triggered.connect(func(_why: String) -> void: at["strike"] = now[0])
	var off := Vector2.ZERO
	var stood_at := PackedVector2Array([Vector2.ZERO])
	var each := func(ticks: int) -> bool:
		now[0] = ticks
		if ticks == 2:
			figure.place(figure_at)
		if not at.has("let go"):
			# Let go once it has stood a little while, with her `from_nose` in front of where it stands.
			if ticks < 30 or car.speed() > 0.0:
				return false
			at["let go"] = ticks
			stood_at[0] = car.position
			map.unlist_move(figure)
			her.global_position = car.global_position + heading * (TheCar.half_length(heading) + from_nose) \
					+ inward * beside
			off = her.global_position + inward * street.road_px()
			at["on the road"] = Tile.is_road(map.tile_type_at_world(her.global_position))
			var wish := CrosswalkWish.new(map)
			wish.follow(0.0, her.global_position, Vector2.ZERO)
			# The side street has a crosswalk on either side of this road, and the turn goes over the one at the car's own kerb.
			var across := her.global_position.x if vertical else her.global_position.y
			at["on the crosswalk it turns onto"] = way == Way.INTO_A_SIDE_STREET and WishAt.steps_out(wish, not vertical) \
					and WishAt.is_level(wish, not vertical, her.global_position) and (across - street.middle_px(3)) * to_middle < 0.0
			_let_go(car, lattice, vertical, lane, way, -to_middle)
			crowd.use_player(her)
			return false
		if walks_off:
			her.global_position = her.global_position.move_toward(off,
					Tuning.WALK_SPEED * Engine.time_scale / Engine.physics_ticks_per_second)
		at["stood"] = 0 if car.speed() > 0.0 else int(at.get("stood", 0)) + 1
		var offset := her.global_position - car.global_position
		if not at.has("out of its path") and absf(offset.dot(heading.orthogonal())) \
				> car.shape().rounding_radius() + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS:
			at["out of its path"] = ticks
		if not at.has("moves") and car.position.distance_to(stood_at[0]) >= HAS_MOVED:
			at["moves"] = ticks
		if not at.has("drives") and car.speed() >= Tuning.CAR_STRIKE_MIN_SPEED:
			at["drives"] = ticks
		if at.has("moves") and not car.is_turning() and offset.dot(car.heading()) < 0.0:
			at["past her"] = ticks
		return at.has("strike") or at.has("past her") or int(at["stood"]) >= PhysicsTicks.ticks_for(stands_at_most)
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(RUN_UP_TO), faster, each)
	map.unlist_move(figure)
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	her.free()
	bus.free()
	free_crowd(crowd)
	var met := {"on the road": at.get("on the road", false),
			"on the crosswalk it turns onto": at.get("on the crosswalk it turns onto", false)}
	for what: String in ["horn", "strike", "moves", "drives", "past her", "out of its path"]:
		met[what] = float(int(at[what]) - int(at["let go"])) / float(Engine.physics_ticks_per_second) \
				if at.has(what) and at.has("let go") else -1.0
	return met

## Hands a standing `car` in lane `lane` of the fourth street the turn `way` names (`Way`), the way the game commits a
## car to one (`LaneMover.take_the_turn()`), with what is left of the straight run-up to its arc: none for a car
## let go straight on.
func _let_go(car: CrowdAgent, lattice: StreetLattice, vertical: bool, lane: int, way: Way, kerb: float) -> void:
	if way == Way.STRAIGHT:
		return
	var street := lattice.streets(vertical)
	var direction := CrowdLanes.road_direction(street, lane)
	var from := car.global_position.y if vertical else car.global_position.x
	var cross := car.global_position.x if vertical else car.global_position.y
	var turn: CarTurn
	if way == Way.INTO_A_SIDE_STREET:
		turn = _into_the_side_street(lattice, vertical, lane, cross, kerb, car.junction_ahead())
	else:
		var run_up: float = {Way.ROUND_SOON: 10.0, Way.ROUND_LATER: 70.0, Way.IN_ITS_ARC: 0.0}[way]
		turn = CarTurn.about_face(lattice, vertical, direction, 3, lane, cross, from + direction * run_up,
				CrowdLanes.road_lane(street, -direction), Vector2i(-1, -1), TheCar.footprint())
	car.take_the_turn(turn, maxf(0.0, (turn.entry_point_along() - from) * direction))

## The turn from lane `lane` of the fourth street, `cross` across it, into the side street at the end of the fourth
## block it is driving toward, the way `kerb` points across the street, its own kerb's side.
func _into_the_side_street(lattice: StreetLattice, vertical: bool, lane: int, cross: float, kerb: float,
		box: Vector2i) -> CarTurn:
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var direction := CrowdLanes.road_direction(street, lane)
	return CarTurn.into_an_arm(lattice, vertical, direction, 3, cross, 4 if direction > 0.0 else 3,
			CrowdLanes.road_lane(crossing, kerb), kerb, box, TheCar.footprint())
