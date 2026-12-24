extends RefCounted
## The police car is a solid body she walks round in every patrol state, and it ends the day only
## in front of it while it drives.
##
## The player's words *(2026-10-07, azure-koala: "police cars don't have a hitbox"; 2026-10-10,
## leafy-puffin, offered "solid in every state, lethal only in front while driving": "yes to the
## police car hitbox")*. Her real `CharacterBody2D` rig is swept against a real `police_patrol`
## instance's body with the explicit `move_and_collide()` sweep `tests/test_bollards.gd` uses (one
## displacement per step, not `move_and_slide()`'s own), and the car is stepped by hand, a frame
## at a time, told where she and her pram are the way `EventManager` tells it.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const OneBoxStreet := preload("res://tests/one_box_street.gd")
const OpenRoad := preload("res://tests/open_road.gd")

const STEP := 1.0 / 60.0
const WALK := 2.0

func run(t: TestRunner) -> void:
	_test_her_walk_into_a_standing_car_stops_at_its_side(t)
	_test_a_car_made_where_she_stands_holds_its_body_back_from_its_first_frame(t)
	await _test_the_body_is_its_drawn_ground_contact_along_its_heading(t)
	_test_a_driving_car_beside_her_is_solid_and_not_lethal(t)
	_test_a_driving_car_ahead_of_her_is_solid_and_not_lethal(t)
	_test_in_front_of_a_driving_car_is_lethal_after_its_warning(t)
	_test_a_car_that_is_not_driving_strikes_nobody(t)
	_test_off_the_carriageway_it_stops_for_her_pram(t)
	_test_the_car_never_drives_into_her(t)
	_test_an_investigating_car_never_leaves_the_carriageway(t)
	_test_the_raids_car_never_reverses_onto_her(t)
	_test_a_sent_patrol_refused_its_turn_stands_in_the_box_and_goes_on(t)
	_test_a_car_leaving_turns_away_and_never_vanishes_beside_her(t)
	_test_it_gives_way_at_a_zebra_she_waits_at(t)
	_test_it_goes_on_past_somebody_who_does_not_want_to_cross(t)
	_test_it_stands_when_she_steps_off_the_curb_in_front_of_it(t)
	_test_it_does_not_stand_for_her_on_a_crosswalk_far_off(t)
	_test_it_stops_at_a_red_light(t)
	_test_a_far_zebra_holds_it_out_of_the_box(t)
	_test_the_crosswalk_of_its_second_corner_holds_it_out_of_the_box(t)
	_test_the_box_it_holds_at_is_the_crossing_streets(t)
	_test_the_light_it_obeys_is_its_own_streets(t)
	_test_a_driving_car_in_the_box_never_strikes_her_walking_over_the_far_zebra(t)

# ------------------------------------------------------------------ the rig ---

func _patrol() -> EventDef:
	return Shipped.rows().by_id("police_patrol")

## A live car of `def` on `route`, in the tree so its body exists, stepped by hand, drawn through
## `drawer` when one is handed in. With no `map` it drives on open road as wide as the game's widest.
func _car(t: TestRunner, def: EventDef, route: PackedVector2Array, map: WorldMap,
		where: WhereSheIs, lights: TrafficSignals = null,
		drawer: EventDrawer = null) -> EventInstance:
	var car := EventInstance.new()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
			.on(map if map != null else OpenRoad.new(Lattices.widest_road_px())) \
			.hearing(where).stopping_at(lights)
	if drawer != null:
		surroundings.drawing_through(drawer)
	car.setup(def, route[0], route, (route[1] - route[0]).normalized(), surroundings)
	t.add_child(car)
	car.set_process(false)
	return car

## `car` as one already driving its route, the state a car closing on her is in. A car is created
## standing (`EventInstance.setup()`) and drives off on its first step when nobody has been told
## where she is, since there is nobody in its way, so a rig that asks about the warning over a
## driving car takes that step before it tells the car about her.
func _already_driving(car: EventInstance) -> void:
	car.step(STEP)

## Her real rig, facing `facing`, with the pram body on her circumference as `_physics_process()`
## puts it.
func _her(t: TestRunner, at: Vector2, facing: Vector2) -> Stroller:
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	t.add_child(player)
	player.set_physics_process(false)
	player.reset_at(at, facing)
	var pram := player.get_node("PramCollisionShape2D") as CollisionShape2D
	pram.position = facing * Tuning.PLAYER_BODY_RADIUS
	return player

## What `EventManager` tells the one object every instance hears once a frame: where she is and
## where her pram is; and what she wants at a crosswalk (`wish`), going at `going`, where the case is about one, with no
## time passing for it, so that she goes on wanting to cross for as long as she stands at a curb.
func _tell(where: WhereSheIs, player: Stroller, wish: CrosswalkWish = null, going := Vector2.ZERO) -> void:
	if wish != null:
		wish.follow(0.0, player.global_position, going)
	where.tell(player.global_position,
			player.global_position + player.facing_direction() * Tuning.PLAYER_BODY_RADIUS, null, false, true, false,
			wish, going)

## One frame of the car, its body's transform (the car and everything under it) pushed to the physics
## server at once rather than at the tree's next flush, which a synchronous sweep never reaches.
func _drive(car: EventInstance, where: WhereSheIs, player: Stroller, wish: CrosswalkWish = null,
		going := Vector2.ZERO) -> void:
	_tell(where, player, wish, going)
	car.step(STEP)
	car.propagate_call("force_update_transform", [], true)

## From the middle of `car` to its nose, as it heads.
func _to_its_nose(car: EventInstance) -> float:
	return car.vehicle_ground().half_extents(car.facing_now()).x

## How far she gets walking `heading` for up to `distance`, stopping at the first contact.
func _walk(player: Stroller, heading: Vector2, distance: float) -> float:
	var walked := 0.0
	while walked < distance:
		if player.move_and_collide(heading * WALK) != null:
			break
		walked += WALK
	return walked

## Whether the car holds still for one more step with her where she is: it is held when the step it
## takes leaves it where it was, which is all a car standing for her shows.
func _stands(car: EventInstance, where: WhereSheIs, player: Stroller, wish: CrosswalkWish = null) -> bool:
	var was_at := car.global_position
	_drive(car, where, player, wish)
	return car.global_position.is_equal_approx(was_at)

# ------------------------------------------------------------- the reproduction ---

## **The reproduction**: walked at side-on, a standing patrol car stops her at its flank — with no
## body she walked straight through it and out of the far side.
func _test_her_walk_into_a_standing_car_stops_at_its_side(t: TestRunner) -> void:
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), PackedVector2Array([Vector2.ZERO, Vector2(400.0, 0.0)]), null,
			car_where)
	var to_its_side := car.vehicle_ground().half_extents(car.facing_now()).y
	for approach: Vector2 in [Vector2.DOWN, Vector2.UP]:
		var start: Vector2 = -approach * 80.0
		var player := _her(t, start, approach)
		var walked := _walk(player, approach, 160.0)
		var stopped_at := player.global_position.distance_to(car.global_position)
		t.check(walked < 160.0, "walking %s into a standing patrol car, she is stopped (%.0fpx)"
				% [approach, walked])
		# Her pram leads, 14px out on her circumference with its own 8px: it is what touches.
		var touch := to_its_side + Tuning.PLAYER_BODY_RADIUS \
				+ Stroller.PRAM_BODY_RADIUS
		t.check(absf(stopped_at - touch) <= WALK + 0.5,
				"and stopped where its flank is: her centre %.1fpx from its middle, the touch %.1f"
				% [stopped_at, touch])
		player.free()
	car.free()

## **A car made after the tick's word is handed where she is before its first frame**
## (`WhereSheIs.handle_for_an_event()`): made where she stands it holds its body back round her, and puts
## it down the first frame she is not there; made with her elsewhere its body is down at once.
func _test_a_car_made_where_she_stands_holds_its_body_back_from_its_first_frame(t: TestRunner) -> void:
	var route := PackedVector2Array([Vector2.ZERO, Vector2(400.0, 0.0)])
	var told := WhereSheIs.nowhere()
	told.tell(Vector2(6.0, 0.0), Vector2(20.0, 0.0))
	var on_her := _car(t, _patrol(), route, null, told)
	t.check(not on_her.is_solid(),
			"a car made where she stands holds its body back from its first frame")
	told.tell(Vector2(0.0, 300.0), Vector2.INF)
	on_her.step(STEP)
	t.check(on_her.is_solid(), "and puts it down once she is not where it stands")
	on_her.free()
	var far := WhereSheIs.nowhere()
	far.tell(Vector2(0.0, 300.0), Vector2.INF)
	var clear := _car(t, _patrol(), route, null, far)
	t.check(clear.is_solid(), "a car made with her elsewhere puts its body down at once")
	clear.free()

## What `shown` stood of `picture`, in order.
func _pictures_stood(shown: Array[Dictionary], picture: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in shown:
		if entry.kind == &"stand" and entry.picture == picture:
			found.append(entry)
	return found

## The collision shape of the solid body the car carries, found by type among its children.
func _body_shape(car: EventInstance) -> CollisionShape2D:
	for child in car.get_children():
		if child is StaticBody2D:
			return child.get_child(0) as CollisionShape2D
	return null

## The body is the ground of the car she sees, a rectangle as long and as wide as that is at its heading, and it turns
## with the car: longer across the screen than up it.
func _test_the_body_is_its_drawn_ground_contact_along_its_heading(t: TestRunner) -> void:
	var ground := _patrol().vehicle_ground()
	var facing_east := EventPictures.icon_for(_patrol().picture())
	var side := EventPictures.native_size(facing_east)
	t.check(ground.half_length(false) * 2.0 <= side.x, "the body is no longer than the side view is drawn (%.0fpx)"
			% side.x)
	var route := PackedVector2Array([Vector2.ZERO, Vector2(0.0, 80.0), Vector2(400.0, 80.0)])
	var car_where := WhereSheIs.nowhere()
	var recording := RecordingEventDrawer.new()
	var car := _car(t, _patrol(), route, null, car_where, null, recording)
	var collision := _body_shape(car)
	var box := collision.shape as RectangleShape2D
	t.check(box != null and box.size.is_equal_approx(ground.half_extents(Vector2.DOWN) * 2.0),
			"driving south, its collision is the ground it is seen on")
	var lies := Vector2.RIGHT.rotated(collision.rotation)
	t.check(absf(lies.dot(Vector2.DOWN)) > 0.999, "and lies north-south (%s)" % lies)
	# Round the corner of its route, with nobody told where she is: the car turns east on its own.
	var frames := 0
	while not car.facing_now().is_equal_approx(Vector2.RIGHT) and frames < 600:
		car.step(STEP)
		frames += 1
	t.check(car.facing_now().is_equal_approx(Vector2.RIGHT), "the car turns east at the corner of its route")
	lies = Vector2.RIGHT.rotated(collision.rotation)
	t.check(absf(lies.dot(Vector2.RIGHT)) > 0.999
			and box.size.is_equal_approx(ground.half_extents(Vector2.RIGHT) * 2.0),
			"and turned east, east-west, as long as it is seen there (%s)" % lies)
	# Drawn on real frames, the picture it tells its drawer to stand is the side view, and its foot
	# is where the bottom of the picture lands.
	car.set_process(true)
	for i in 2:
		await car.get_tree().process_frame
	var bodies := _pictures_stood(recording.shown_on(car), facing_east)
	t.check(bodies.size() == 1, "its side picture is drawn once (%d)" % bodies.size())
	t.check(not bodies.is_empty() and is_equal_approx(bodies[0].foot.y, ground.southern_reach(Vector2.RIGHT)),
			"its side picture's bottom lands on its body's southern edge, %.0fpx below the node"
			% ground.southern_reach(Vector2.RIGHT))
	car.free()

# ----------------------------------------------------------------- driving ---

## Beside a car driving past, she is never struck, the car never comes into her, and walking into
## its flank stops her against it.
func _test_a_driving_car_beside_her_is_solid_and_not_lethal(t: TestRunner) -> void:
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(),
			PackedVector2Array([Vector2(-200.0, 0.0), Vector2(400.0, 0.0)]), null, car_where)
	var player := _her(t, Vector2(0.0, 60.0), Vector2.UP)
	var struck := false
	var deepest := INF
	var pressed := false
	var stopped := false
	for i in int(6.0 / STEP):
		_drive(car, car_where, player)
		struck = struck or car.is_lethal_at(player.global_position)
		deepest = minf(deepest, GapToHer.between(car, player))
		# Level with its middle, she walks up into its flank and leans on it as it passes.
		if not pressed and absf(car.global_position.x) < 4.0:
			pressed = true
			stopped = _walk(player, Vector2.UP, 60.0) < 60.0
	t.check(pressed and stopped, "walking into a driving car's flank stops her against it")
	t.check(not struck, "a driving car never strikes her beside it")
	t.check(deepest >= -0.01, "and its body never came into her or her pram (closest %.2fpx)"
			% deepest)
	t.check(car.global_position.x > 100.0, "and it drove on past her (%.0f)" % car.global_position.x)
	player.free()
	car.free()

## Behind a car driving away from her, nothing strikes her; she follows it and walks into its rear,
## which stops her.
func _test_a_driving_car_ahead_of_her_is_solid_and_not_lethal(t: TestRunner) -> void:
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), PackedVector2Array([Vector2(40.0, 0.0), Vector2(800.0, 0.0)]),
			null, car_where)
	var player := _her(t, Vector2.ZERO, Vector2.RIGHT)
	var struck := false
	var touched := false
	for i in int(3.0 / STEP):
		_drive(car, car_where, player)
		struck = struck or car.is_lethal_at(player.global_position)
		# She walks after it faster than it drives, so she catches its rear bumper.
		if player.move_and_collide(Vector2.RIGHT * Tuning.WALK_SPEED * STEP) != null:
			touched = true
	t.check(touched, "walking after a driving car, she catches up with its rear and is stopped")
	t.check(not struck, "and a car never strikes her behind it")
	player.free()
	car.free()

## In its lane in front of it, on the carriageway, a driving car warns her the horn of the road she is on,
## in seconds of its travel, before it strikes — longer than walking off the carriageway takes — and then strikes her
## before its body would ever stop against her.
func _test_in_front_of_a_driving_car_is_lethal_after_its_warning(t: TestRunner) -> void:
	for facing: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT]:
		var car_where := WhereSheIs.nowhere()
		var route := PackedVector2Array([Vector2(-300.0, 0.0), Vector2(600.0, 0.0)])
		var car := _car(t, _patrol(), route, null, car_where)
		var player := _her(t, Vector2.ZERO, facing)
		var warned_at := -1.0
		var struck_at := -1.0
		var held := false
		for i in int(6.0 / STEP):
			var was_at := car.global_position
			_drive(car, car_where, player)
			var now := float(i) * STEP
			if warned_at < 0.0 and car.closes_on(player.global_position):
				warned_at = now
			held = held or car.global_position.is_equal_approx(was_at)
			if car.is_lethal_at(player.global_position):
				struck_at = now
				break
		t.check(struck_at > 0.0, "facing %s in its lane, a driving car strikes her" % facing)
		var warning := struck_at - warned_at
		t.check(warned_at >= 0.0 and warning >= Tuning.required_horn_time(Lattices.widest_road_px()),
				"facing %s, warned %.2fs before the strike, at least the %.2fs to walk off the road"
				% [facing, warning, Tuning.required_horn_time(Lattices.widest_road_px())])
		t.check(absf(warning - Tuning.car_horn_time(Lattices.widest_road_px())) <= 2.0 * STEP,
				"and the warning is that road's horn (%.2fs)" % warning)
		t.check(not held, "facing %s, the strike fires before the car would stop against her"
				% facing)
		t.check(car.source().will_be_lethal(player.global_position),
				"and the doubled caret was up over the car")
		player.free()
		car.free()

## A car that is not driving its route strikes nobody in front of it: leaving once it is over, and
## the investigating car, which stops where it notices her and stands for the man it lets out.
func _test_a_car_that_is_not_driving_strikes_nobody(t: TestRunner) -> void:
	# Its route runs out short of her, and it leaves the way it was going: at her.
	var leaving_where := WhereSheIs.nowhere()
	var leaving_route := PackedVector2Array([Vector2(-300.0, 0.0), Vector2(-100.0, 0.0)])
	var leaving := _car(t, _patrol(), leaving_route, null, leaving_where)
	var player := _her(t, Vector2(0.0, 0.0), Vector2.LEFT)
	var frames := 0
	while not leaving.is_on_its_way_out() and frames < int(10.0 / STEP):
		leaving.step(STEP)
		frames += 1
	t.check(leaving.is_on_its_way_out(), "the car is leaving once its route has run out")
	var struck := false
	var deepest := INF
	for i in int(5.0 / STEP):
		_drive(leaving, leaving_where, player)
		struck = struck or leaving.is_lethal_at(player.global_position)
		deepest = minf(deepest, GapToHer.between(leaving, player))
	t.check(not struck, "a leaving car never strikes her in front of it")
	t.check(deepest >= -0.01 and _stands(leaving, leaving_where, player),
			"it stops against her instead (closest %.2fpx)" % deepest)
	leaving.free()
	var hot := Shipped.rows().heated(_patrol(), Tuning.RESISTANCE_GOAL)
	var start := Vector2(-140.0, 0.0)
	var investigating_where := WhereSheIs.nowhere()
	var investigating := _car(t, hot, PackedVector2Array([start, Vector2(600.0, 0.0)]), null,
			investigating_where)
	struck = false
	var noticed := false
	var furthest := 0.0
	for i in int(4.0 / STEP):
		_drive(investigating, investigating_where, player)
		noticed = noticed or not investigating.is_waiting()
		struck = struck or investigating.is_lethal_at(player.global_position)
		furthest = maxf(furthest, investigating.global_position.distance_to(start))
	t.check(noticed, "the heated car noticed her, in its lane %.0fpx ahead" % start.length())
	t.check(not struck, "stopped to investigate, it never strikes her")
	t.check(furthest < 0.01, "it stopped where it noticed her and came no nearer (%.2fpx)" % furthest)
	investigating.free()
	player.free()

## Off the carriageway nothing strikes her: a pram poking over the kerb into its lane is a car that
## stops for her. On the carriageway beside the same kerb, inside the strike of the car in its lane, it
## strikes: a lane's line lies as far from its curb as half its road's lane is wide, so how far into
## the road the strike reaches is the car's width against the road's, and the step is taken within it.
func _test_off_the_carriageway_it_stops_for_her_pram(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var kerb := _a_kerb(map)
	t.check(kerb.size() == 3, "found a carriageway lane beside a sidewalk")
	if kerb.size() != 3:
		return
	var lane: Vector2 = kerb[0]
	var outward: Vector2 = kerb[1]
	var along: Vector2 = kerb[2]
	var edge := lane + outward * absf(outward.dot(map.grid().size_of(map.world_to_tile(lane)))) * 0.5
	var route := PackedVector2Array([lane - along * _beyond_its_warning(), lane + along * 200.0])
	# Her centre just on the sidewalk, her pram reaching into the lane further than the car can keep over for it: a few px
	# further back it goes past, clear of the pram.
	var on_the_sidewalk := edge + outward * 0.5
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), route, map, car_where)
	var player := _her(t, on_the_sidewalk, -outward)
	var struck := false
	var deepest := INF
	for i in int(6.0 / STEP):
		_drive(car, car_where, player)
		struck = struck or car.is_lethal_at(player.global_position)
		deepest = minf(deepest, GapToHer.between(car, player))
	t.check(map.tile_at(map.world_to_tile(on_the_sidewalk)) == GameEnums.TileType.SIDEWALK,
			"she stands on the sidewalk")
	t.check(not struck, "with her on the sidewalk, a car never strikes her")
	t.check(_stands(car, car_where, player) and deepest >= -0.01,
			"it stops for her pram in its lane instead (closest %.2fpx)" % deepest)
	# Standing for her, it stays harmless however she then steps into the road in front of it.
	var nose := car.global_position + along * (_to_its_nose(car) + Tuning.PLAYER_BODY_RADIUS
			+ 3.0)
	player.reset_at(Vector2(nose.x, lane.y), -along)
	for i in int(3.0 / STEP):
		_drive(car, car_where, player)
		struck = struck or car.is_lethal_at(player.global_position)
	t.check(not struck and _stands(car, car_where, player),
			"a car standing for her never strikes her when she steps in front of it")
	# And it drives on once she is out of its way.
	player.global_position = on_the_sidewalk + outward * float(Tuning.TILE_SIZE)
	var stood_at := car.global_position
	for i in int(1.0 / STEP):
		_drive(car, car_where, player)
	t.check(car.global_position.distance_to(stood_at) > 30.0,
			"and it drives on once she is out of its way")
	car.free()
	var in_the_road := lane + outward * (TheCar.half_width(Vector2.RIGHT) - 4.0)
	t.check(map.tile_at(map.world_to_tile(in_the_road)) == GameEnums.TileType.ROAD,
			"the step is on the carriageway")
	player.global_position = in_the_road
	car = _car(t, _patrol(), route, map, car_where)
	struck = false
	for i in int(6.0 / STEP):
		_drive(car, car_where, player)
		if car.is_lethal_at(player.global_position):
			struck = true
			break
	t.check(struck, "a step into the road at the same kerb, it strikes her")
	car.free()
	player.free()

## How far a patrol drives in a second more than its longest horn, on the game's widest road: a car
## that far from her, coming at her, has its whole warning to give before it reaches her, so it drives
## on rather than standing for her.
func _beyond_its_warning() -> float:
	return _patrol().route().speed() * (Tuning.car_horn_time(Lattices.widest_road_px()) + 1.0)

## `[lane centre, outward toward the sidewalk, along the street]` of the first east-west carriageway
## lane on `map` with a sidewalk tile on its north side, or empty.
func _a_kerb(map: CityMap) -> Array:
	for y in range(1, map.size_in_tiles().y - 1):
		for x in range(8, map.size_in_tiles().x - 8):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.ROAD:
				continue
			if map.tile_at(tile + Vector2i.UP) != GameEnums.TileType.SIDEWALK:
				continue
			var run := true
			for dx in range(-3, 4):
				run = run and map.tile_at(tile + Vector2i(dx, 0)) == GameEnums.TileType.ROAD \
						and map.tile_at(tile + Vector2i(dx, -1)) == GameEnums.TileType.SIDEWALK
			if run:
				return [map.tile_to_world(tile), Vector2.UP, Vector2.RIGHT]
	return []

# ------------------------------------------------------------------ pinning ---

## **She is never inside it.** Stood anywhere round a car's route — beside it, behind it, in front
## of it, at a corner it turns — and facing any way, the car's body never overlaps her or her pram
## on any frame before it strikes her, so a car can stop against her but never push into her.
func _test_the_car_never_drives_into_her(t: TestRunner) -> void:
	var route := PackedVector2Array([Vector2(-160.0, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 160.0)])
	var worst := INF
	var held := 0
	var cases := 0
	for x in range(-48, 49, 12):
		for y in range(-48, 49, 12):
			var at := Vector2(float(x), float(y))
			if at.length() < 30.0:
				continue
			for facing: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
				cases += 1
				var car_where := WhereSheIs.nowhere()
				var car := _car(t, _patrol(), route, null, car_where)
				var player := _her(t, at, facing)
				for i in int(5.0 / STEP):
					_drive(car, car_where, player)
					if car.is_lethal_at(player.global_position):
						break
					worst = minf(worst, GapToHer.between(car, player))
				if _stands(car, car_where, player):
					held += 1
				player.free()
				car.free()
	t.check(worst >= -0.01, "over %d stands round a turning car, its body never came into her "
			% cases + "(closest %.2fpx)" % worst)
	t.check(held > 0, "and some of them it stopped for (%d)" % held)

## **The investigating car stays on its route, here a lane.** *(merry-stork: "an investigating
## police car should not leave the street. it should stop if close to her".)* Driving along the
## street at her where she stands backed against a building, it notices her, stops in its lane —
## on the road every frame — and comes no nearer, and she walks away along the wall. It goes where
## its route goes and no further; a route drawn across a sidewalk would take it there.
func _test_an_investigating_car_never_leaves_the_carriageway(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var wall := _a_wall(map)
	t.check(wall.size() == 2, "found a sidewalk against a building")
	if wall.size() != 2:
		return
	var against: Vector2 = wall[0]
	var inward: Vector2 = wall[1]
	# Her back to the building, her pram toward the street.
	var half_her_tile := absf(inward.dot(map.grid().size_of(map.world_to_tile(against)))) * 0.5
	var at := against + inward * (half_her_tile - Tuning.PLAYER_BODY_RADIUS - 1.0)
	var hot := Shipped.rows().heated(_patrol(), Tuning.RESISTANCE_GOAL)
	var lane := at - inward * 96.0
	# Along the lane toward her from the street's far side, ending just past her: the street the
	# sidewalk is found on runs out a few tiles the other way.
	var route := PackedVector2Array([lane - inward.orthogonal() * 260.0,
			lane + inward.orthogonal() * 60.0])
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, hot, route, map, car_where)
	var player := _her(t, at, -inward)
	t.check(Tile.is_road(map.tile_type_at_world(route[0]))
			and Tile.is_road(map.tile_type_at_world(route[1])), "its route is on the carriageway")
	var off_the_road := 0
	var stopped_at := Vector2.INF
	var moved_after := 0.0
	for i in int(6.0 / STEP):
		_drive(car, car_where, player)
		if not Tile.is_road(map.tile_type_at_world(car.global_position)):
			off_the_road += 1
		if stopped_at == Vector2.INF and not car.is_waiting():
			stopped_at = car.global_position
		elif stopped_at != Vector2.INF:
			moved_after = maxf(moved_after, car.global_position.distance_to(stopped_at))
	t.check(stopped_at != Vector2.INF, "the heated car noticed her")
	t.check(off_the_road == 0, "and it was on the carriageway every frame (%d off it)" % off_the_road)
	t.check(stopped_at != Vector2.INF and stopped_at.distance_to(at) <= hot.notice_within() + 0.5,
			"it stopped once close to her (%.0fpx)" % stopped_at.distance_to(at))
	t.check(moved_after < 0.01, "and never came over to her (%.2fpx)" % moved_after)
	var freest := 0.0
	for way: Vector2 in [inward.orthogonal(), -inward.orthogonal()]:
		player.global_position = at
		var walked := 0.0
		while walked < 64.0:
			var next: Vector2 = player.global_position + way * WALK
			if not map.is_walkable(map.world_to_tile(next)):
				break
			if player.move_and_collide(way * WALK) != null:
				break
			walked += WALK
		freest = maxf(freest, walked)
	t.check(freest >= 64.0, "she walks away along the wall (%.0fpx)" % freest)
	player.free()
	car.free()

func _a_wall(map: CityMap) -> Array:
	for y in range(1, map.size_in_tiles().y - 1):
		for x in range(8, map.size_in_tiles().x - 8):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
				continue
			if map.tile_at(tile + Vector2i.UP) != GameEnums.TileType.BUILDING:
				continue
			var run := true
			for dx in range(-3, 4):
				run = run and map.tile_at(tile + Vector2i(dx, 0)) == GameEnums.TileType.SIDEWALK
			if run and map.tile_at(tile + Vector2i(0, 2)) == GameEnums.TileType.ROAD:
				return [map.tile_to_world(tile), Vector2.UP]
	return []

# ------------------------------------------------------------- reversing ---

## **The raid's pacing car never reverses onto her.** The raid's patrol at her door paces a beat,
## turning round at each end. She steps into its lane behind it as it nears the end of its beat, at
## the distances from its tail a review measured a strike after 0.02 to 1.37s of warning: a turn that would put
## her in front of it within its warning is refused, and it stands for her instead. Far enough
## behind, it turns and comes back at her with its whole warning.
func _test_the_raids_car_never_reverses_onto_her(t: TestRunner) -> void:
	var patrol := _patrol()
	var pacing := patrol.redraft()
	pacing.route(patrol.route().pacing())
	var raid := pacing.build()
	var beat := PackedVector2Array([Vector2.ZERO, Vector2(400.0, 0.0)])
	var to_its_tail := raid.vehicle_ground().half_length(false)
	for clear: float in [20.0, 28.0, 40.0, 80.0, 120.0]:
		var behind := to_its_tail + clear
		var car_where := WhereSheIs.nowhere()
		var car := _car(t, raid, beat, null, car_where)
		var player := _her(t, Vector2(0.0, 80.0), Vector2.UP)
		# Drive it to just short of the end of its beat, then step in behind it.
		while car.global_position.x < 396.0:
			_drive(car, car_where, player)
		player.global_position = Vector2(car.global_position.x - behind, 0.0)
		var struck := false
		var deepest := INF
		for i in int(6.0 / STEP):
			_drive(car, car_where, player)
			struck = struck or car.is_lethal_at(player.global_position)
			deepest = minf(deepest, GapToHer.between(car, player))
		t.check(not struck, "stepped in %.0fpx behind the raid's car at the end of its beat, it never "
				% behind + "strikes her")
		t.check(_stands(car, car_where, player)
				and car.facing_now().is_equal_approx(Vector2.RIGHT),
				"%.0fpx behind: it stands, still facing away from her, rather than turning onto her"
				% behind)
		t.check(deepest >= -0.01, "%.0fpx behind: and its body never came into her" % behind)
		# Out of its lane, it turns and paces on.
		player.global_position = Vector2(player.global_position.x, 80.0)
		for i in int(1.0 / STEP):
			_drive(car, car_where, player)
		t.check(not _stands(car, car_where, player)
				and car.facing_now().is_equal_approx(Vector2.LEFT),
				"%.0fpx behind: once she is out of its lane it turns and paces back" % behind)
		player.free()
		car.free()
	# Further behind than its warning reaches, it turns at once and drives back at her, warning her
	# its whole horn time before the strike.
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, raid, beat, null, car_where)
	var player := _her(t, Vector2(0.0, 80.0), Vector2.RIGHT)
	while car.global_position.x < 396.0:
		_drive(car, car_where, player)
	var behind := _beyond_its_warning()
	player.global_position = Vector2(car.global_position.x - behind, 0.0)
	var warned_at := -1.0
	var struck_at := -1.0
	for i in int(8.0 / STEP):
		_drive(car, car_where, player)
		if warned_at < 0.0 and car.closes_on(player.global_position):
			warned_at = float(i) * STEP
		if car.is_lethal_at(player.global_position):
			struck_at = float(i) * STEP
			break
	t.check(struck_at > 0.0 and struck_at - warned_at >= Tuning.required_horn_time(Lattices.widest_road_px()),
			"%.0fpx behind, it turns, comes back and strikes her only after %.2fs of warning"
			% [behind, struck_at - warned_at])
	player.free()
	car.free()

## **A sent patrol whose way on turns it toward her stands in the junction box while she is on the
## carriageway round the corner within its warning, and goes on round it once she is off it**: its
## route worked out as it goes turns at a box where the street straight on is no through road
## (`WayOn`), and the turn that would newly put her in front of its nose is refused like a step into
## her (`EventCarDriving.check()`, the fifth trap of the events skill's `references/event-cars.md`),
## so it never strikes her from round a corner without its warning, and it stands no longer than she
## stays there. The stand is where the way on's turn and the car's check meet (the turn's three
## pieces decide where in the box the check refuses it), so this case drives a real `WayOn` over a
## hand-drawn lattice of three by three boxes (`StreetLayout.lay()`), the middle box's streets east
## and north closed so that the only way on from it is south: the patrol drives east toward it, and
## she stands on the street south of it, in the lane the patrol would turn into. Fails with
## `turns_onto_her` removed from the check.
func _test_a_sent_patrol_refused_its_turn_stands_in_the_box_and_goes_on(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Lattices.map_of(Vector2i.ONE * 2))
	map.index_posts()
	StreetLayout.lay(map)
	var closed := {}
	var middle_box := Lattices.game().box_rect(Vector2i.ONE)
	for lane: int in Lattices.across().road_lanes():
		closed[Vector2i(middle_box.end.x + 2, middle_box.position.y + lane)] = true
	for lane: int in Lattices.up().road_lanes():
		closed[Vector2i(middle_box.position.x + lane, Lattices.across().width() + 2)] = true
	map.close_streets([FakeClosure.over_set(closed)] as Array[RoadClosure])
	var way_on := WayOn.new(map, Navigator.new(map), ThroughRoads.over(map, Mover.vehicle()))
	var east := CrowdLanes.lane_centre(Lattices.across(), 1, CrowdLanes.road_lane(Lattices.across(), 1.0))
	var south := CrowdLanes.lane_centre(Lattices.up(), 1, CrowdLanes.road_lane(Lattices.up(), 1.0))
	var route := PackedVector2Array([Vector2(Lattices.px_at(Vector2(7.0, 0.0)).x, east),
			Vector2(Lattices.px_at(Vector2(10.0, 0.0)).x, east)])
	var box := map.tile_rect_to_world(middle_box)
	var where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), route, map, where)
	car.go_on_by(way_on)
	_already_driving(car)
	var player := _her(t, Vector2(south, box.end.y + 96.0), Vector2.UP)
	var struck := false
	for _i in int(8.0 / STEP):
		_drive(car, where, player)
		struck = struck or car.is_lethal_at(player.global_position)
	t.check(not struck, "driving to the box with her round its corner, it never strikes her")
	t.check(_stands(car, where, player) and box.has_point(car.global_position)
			and not car.is_on_its_way_out(),
			"it stands in the junction box, still the event it was (%v, facing %v)"
			% [car.global_position, car.facing_now()])
	player.global_position = Lattices.px_at(Vector2(26.0, 25.0))
	for _i in int(3.0 / STEP):
		_drive(car, where, player)
	t.check(car.global_position.y > box.end.y and absf(car.global_position.x - south) < 4.0,
			"once she is off the street round the corner, it turns and drives on south out of the "
			+ "box (%v)" % car.global_position)
	player.free()
	car.free()

# --------------------------------------------------------------- leaving ---

## **The investigating car drives on along its route once its man is back in, and never turns round
## in her view.** It stopped in its lane with her standing in it ahead; once the man it let out has
## given up and walked back in, it goes on standing while she is in its way — never pulling away
## into her, never striking her — and once she has stepped out of its lane it drives on the way it
## was going, past her, facing the same way every frame, and is gone only once out of her sight.
func _test_a_car_leaving_turns_away_and_never_vanishes_beside_her(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(_patrol(), Tuning.RESISTANCE_GOAL)
	var car_where := WhereSheIs.nowhere()
	# It starts further back than a horn of its travel on the widest road, so it is driving when it comes to her: one
	# made standing inside that never pulls away toward her in its lane.
	var car := _car(t, hot, PackedVector2Array([Vector2(-600.0, 0.0), Vector2(600.0, 0.0)]),
			null, car_where)
	var player := _her(t, Vector2.ZERO, Vector2.LEFT)
	var officer: EventInstance = null
	var officer_where := WhereSheIs.nowhere()
	var stopped_at := Vector2.INF
	var struck := false
	var stood_for_her := 0.0
	var crept := 0.0
	var turned := false
	var vanished_near := false
	var aside := false
	var elapsed := 0.0
	while elapsed < 30.0:
		_drive(car, car_where, player)
		elapsed += STEP
		struck = struck or car.is_lethal_at(player.global_position)
		turned = turned or car.facing_now().dot(Vector2.RIGHT) < 0.999
		if car.officers_owed() > 0:
			officer = EventInstance.new()
			var out := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(6))
			officer.setup(out, car.where_its_officer_may_get_out(out, 0, 1)[0],
					PackedVector2Array(), Vector2.RIGHT,
					EventSurroundings.new().reading(Shipped.rows()) \
					.hearing(officer_where))
			t.add_child(officer)
			officer.set_process(false)
			car.let_out(officer)
			stopped_at = car.global_position
			officer.give_up_the_chase()
		if officer and not officer.is_gone():
			officer_where.tell(player.global_position)
			officer.step(STEP)
		elif officer and not aside:
			# He is back in. She stays in its lane for two seconds, then steps out of it.
			stood_for_her += STEP
			if stood_for_her >= 2.0:
				player.global_position = Vector2(0.0, -60.0)
				aside = true
			else:
				crept = maxf(crept, car.global_position.distance_to(stopped_at))
		if car.is_gone():
			vanished_near = car.global_position.distance_to(player.global_position) \
					<= Tuning.OUT_OF_SIGHT
			break
	t.check(stopped_at != Vector2.INF
			and stopped_at.distance_to(Vector2.ZERO) <= hot.notice_within() + 0.5,
			"the investigating car stopped close to her (%.0fpx)" % stopped_at.length())
	t.check(stood_for_her >= 2.0 and crept < 0.01,
			"with her in its lane ahead once he was back in, it stood rather than pulling away into "
			+ "her (%.2fpx)" % crept)
	t.check(not struck, "it never struck her, standing or driving on")
	t.check(not turned, "it never turned round: it drove on the way it was going")
	t.check(car.is_gone() and not vanished_near,
			"and it was gone only once out of her sight, never beside her (finished %s, at %.0fpx)"
			% [car.is_gone(), car.global_position.distance_to(player.global_position)])
	if officer:
		officer.free()
	player.free()
	car.free()

# ------------------------------------------------------------- giving way ---

## On a street whose traffic gives way, it stops short of the zebra she is on, never warns her and
## never strikes her there, and drives over once she has crossed.
func _test_it_gives_way_at_a_zebra_she_waits_at(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var zebra := StreetMap.a_zebra(map)
	t.check(zebra != Vector2.INF, "found a zebra on an east-west carriageway off the main road")
	if zebra == Vector2.INF:
		return
	var route := PackedVector2Array([zebra - Vector2(160.0, 0.0), zebra + Vector2(400.0, 0.0)])
	var car_where := WhereSheIs.nowhere()
	var wish := CrosswalkWish.new(map)
	var car := _car(t, _patrol(), route, map, car_where)
	var player := _her(t, zebra, Vector2.UP)
	var struck := false
	var warned := false
	for i in int(5.0 / STEP):
		_drive(car, car_where, player, wish)
		struck = struck or car.is_lethal_at(player.global_position)
		warned = warned or car.closes_on(player.global_position)
	var nose := car.global_position.x + _to_its_nose(car)
	var paint := map.grid().start_of(map.world_to_tile(zebra)).x
	t.check(not struck and not warned, "on the zebra she is never warned or struck")
	t.check(_stands(car, car_where, player, wish) and nose <= paint,
			"it stands short of the paint (nose %.0f, paint %.0f)" % [nose, paint])
	player.global_position = zebra + Vector2(0.0, -float(Tuning.TILE_SIZE) * 5.0)
	var stood_at := car.global_position
	for i in int(2.0 / STEP):
		_drive(car, car_where, player, wish)
	t.check(car.global_position.x > stood_at.x + 60.0, "and drives over once she has crossed")
	player.free()
	car.free()

## Told that she does not want to cross (`CrosswalkWish`), the car drives on past her where she stands beside the
## crosswalk, on the sidewalk against the wall.
func _test_it_goes_on_past_somebody_who_does_not_want_to_cross(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var zebra := StreetMap.a_zebra(map)
	var across := Lattices.across()
	var her := Vector2(zebra.x, across.start_px(across.index_at_px(zebra.y)) + 12.0)
	var wish := CrosswalkWish.new(map)
	for wanting: bool in [true, false]:
		var where := WhereSheIs.nowhere()
		var car := _car(t, _patrol(), PackedVector2Array([zebra - Vector2(160.0, 0.0), zebra + Vector2(400.0, 0.0)]),
				map, where)
		for i in int(5.0 / STEP):
			wish.follow(STEP, her, Vector2(0.0, Tuning.WALK_SPEED) if wanting else Vector2.ZERO)
			where.tell(her, Vector2.INF, null, false, true, false, wish)
			car.step(STEP)
		t.check((car.global_position.x < zebra.x) == wanting,
				"it waits for her walking to the road" if wanting else "and drives on past her standing at the wall")
		car.free()

## **While it drives on past her at the curb of a crosswalk, a step off it is never into the moving car**: whenever she
## runs out, straight across or at an angle, from the curb's edge or half a tile behind it, facing the road or along it,
## from the car a street off to the car beside her, it stands before any of her ground meets its front or its side.
func _test_it_stands_when_she_steps_off_the_curb_in_front_of_it(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var zebra := StreetMap.a_zebra(map)
	var across := Lattices.across()
	var edge := across.start_px(across.index_at_px(zebra.y)) + across.sidewalk_px()
	var player := _her(t, zebra, Vector2.DOWN)
	var close := 0
	var struck: Array[String] = []
	var touched: Array[String] = []
	var after := 0
	for back_by: float in [2.0, 18.0]:
		for turned: float in [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0]:
			for faces: Vector2 in [Vector2.DOWN, Vector2.RIGHT]:
				for turn in 2:
					after = (after + 37) % 132
					var case := "%d ticks in, %.0f px behind the curb, turned %.0f, facing %s" % [after, back_by, turned, faces]
					player.reset_at(Vector2(zebra.x, edge - back_by), faces)
					var wish := CrosswalkWish.new(map)
					wish.follow(CrosswalkWish.HOLDS_SECONDS, player.global_position, Vector2.ZERO)
					var where := WhereSheIs.nowhere()
					var car := _car(t, _patrol(), PackedVector2Array([zebra - Vector2(160.0, 0.0), zebra + Vector2(400.0, 0.0)]),
							map, where)
					var going := Vector2.ZERO
					var way := Vector2.DOWN.rotated(deg_to_rad(turned))
					for i in after + ceili(across.road_px() / Tuning.RUN_SPEED / STEP):
						if i == after:
							var ahead := player.global_position.x - car.global_position.x
							close += int(ahead > -30.0 and ahead < 90.0)
						if i >= after:
							going = Stroller.eased(map.ground_rule().travel(), going, way, Tuning.RUN_SPEED, STEP)
							player.reset_at(player.global_position + going * STEP, player.facing_direction().rotated(
									clampf(player.facing_direction().angle_to(way), -HerGround.TURNS_AT * STEP, HerGround.TURNS_AT * STEP)))
						wish.follow(STEP, player.global_position, going)
						if not WishAt.is_level(wish, false, player.global_position):
							# Off the end of the crosswalk.
							break
						where.tell(player.global_position,
								player.global_position + player.facing_direction() * Tuning.PLAYER_BODY_RADIUS, null, i >= after, true,
								false, wish, going)
						var was_at := car.global_position
						car.step(STEP)
						if car.is_lethal_at(player.global_position):
							struck.append(case)
							break
						if GapToHer.between(car, player) <= 1.0:
							if not car.global_position.is_equal_approx(was_at) \
									and player.global_position.x > car.global_position.x - _to_its_nose(car):
								touched.append(case)
							break
					car.free()
	player.free()
	t.check(struck.is_empty(), "it strikes her on no step off the curb (%s)" % "; ".join(struck))
	t.check(touched.is_empty(), "and its front or side touches her on none while it moves (%s)" % "; ".join(touched))
	t.check(close >= 15, "she stepped out close to it (%d times)" % close)

## **It stops for her at the crosswalk it comes to and at no other**: with her on the road of one further off than it
## sees, it drives on, mid-block and with its nose in a junction a street back alike.
func _test_it_does_not_stand_for_her_on_a_crosswalk_far_off(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var up := Lattices.up()
	var across := Lattices.across()
	var lane := StreetMap.a_zebra(map).y
	var curb := across.start_px(across.index_at_px(lane)) + across.sidewalk_px()
	# In the other lane, since a car stands for her in its own lane however far its horn reaches.
	var her := Vector2(up.start_px(4) + up.sidewalk_px() * 0.5, lane + across.road_px() * 0.5)
	t.check(map.is_crossing(map.world_to_tile(her)), "she stands on a crosswalk")
	var reach := _patrol().vehicle_ground().half_length(false)
	for from: float in [her.x - Tuning.CAR_ZEBRA_SIGHT - reach - 20.0, up.start_px(3) + up.sidewalk_px() + 10.0 - reach,
			up.start_px(1) - 100.0]:
		for walks_to_it: bool in [false, true]:
			var at := Vector2(her.x, curb - 20.0) if walks_to_it else her
			var wish := CrosswalkWish.new(map)
			var where := WhereSheIs.nowhere()
			var car := _car(t, _patrol(), PackedVector2Array([Vector2(from, lane), Vector2(her.x + 400.0, lane)]), map, where)
			for i in int(0.5 / STEP):
				wish.follow(STEP, at, Vector2(0.0, Tuning.WALK_SPEED) if walks_to_it else Vector2.ZERO)
				where.tell(at, Vector2.INF, null, false, true, false, wish)
				car.step(STEP)
			t.check(WishAt.steps_out(wish, false) and car.global_position.x > from + 20.0, "%.0f px off, it drives on while she %s (%.0f px)"
					% [her.x - from, "walks to the road" if walks_to_it else "is on it", car.global_position.x - from])
			car.free()

## Driving east at the main road, it stops short of the junction on a red light and goes on green.
func _test_it_stops_at_a_red_light(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var signals := TrafficSignals.new(map)
	var lane_y := StreetMap.lane_to_the_main_road(map)
	t.check(lane_y >= 0, "found an east-west lane coming to the main road")
	if lane_y < 0:
		return
	var box_x := Lattices.up().start_px(map.main_road_corridor())
	var lane := CrowdLanes.lane_centre(Lattices.across(), Lattices.across().index_at(lane_y),
			Lattices.across().offset_at(lane_y))
	var junction := Vector2i(map.main_road_corridor(), Lattices.across().index_at(lane_y))
	# The main road's green, which is the side street's red.
	signals.restart_cycle()
	while not signals.green_for(junction, true):
		signals.advance(0.25)
	t.check(not signals.green_for(junction, false), "the east-west arm is red")
	var route := PackedVector2Array([Vector2(box_x - 260.0, lane), Vector2(box_x + 400.0, lane)])
	var car_where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), route, map, car_where, signals)
	var was_at := car.global_position
	for i in int(5.0 / STEP):
		was_at = car.global_position
		car.step(STEP)
	var nose := car.global_position.x + _to_its_nose(car)
	t.check(car.global_position.is_equal_approx(was_at) and nose <= box_x - Tuning.CAR_STOP_LINE_SPARE + 0.5,
			"on red it stands at the stop line (nose %.0f, box %.0f)" % [nose, box_x])
	while not signals.green_for(junction, false):
		signals.advance(0.25)
	for i in int(2.0 / STEP):
		car.step(STEP)
	t.check(car.global_position.x > box_x, "and on green it drives through (%.0f)"
			% car.global_position.x)
	car.free()

# ------------------------------------------------------------------ the box ---

## **Nothing enters a box it cannot leave.** With her at the zebra on the far side of a junction,
## the car holds at the box's entry line rather than standing inside the box short of that zebra —
## at an ordinary junction, and at the main road on the side street's green, where the main road's
## traffic would otherwise be held up behind it; driving east and driving west; with her on either tile
## of that zebra, in its lane or at the curb (40px out). Back by the wall (64px out) she wants nothing, nor at the curb of
## the main road's junction, where the light tells her when: there the car drives on.
func _test_a_far_zebra_holds_it_out_of_the_box(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var lane_y := StreetMap.lane_to_the_main_road(map)
	t.check(lane_y >= 0, "found an east-west lane coming to the main road")
	if lane_y < 0:
		return
	var period := Lattices.up().period()
	var zebras := func(c: int) -> bool:
		for x: int in [c * period, c * period + 1, c * period + Lattices.up().width() - 2,
				c * period + Lattices.up().width() - 1]:
			if map.tile_at(Vector2i(x, lane_y)) != GameEnums.TileType.CROSSING:
				return false
		return map.tile_at(Vector2i(c * period - 4, lane_y)) == GameEnums.TileType.ROAD \
				and map.tile_at(Vector2i(c * period + Lattices.up().width() + 4, lane_y)) \
						== GameEnums.TileType.ROAD
	var ordinary := -1
	for c in range(1, map.main_road_corridor()):
		if zebras.call(c):
			ordinary = c
			break
	t.check(ordinary >= 0, "found an ordinary junction on that lane with zebras either side")
	var lane := CrowdLanes.lane_centre(Lattices.across(), Lattices.across().index_at(lane_y),
			Lattices.across().offset_at(lane_y))
	var signals := TrafficSignals.new(map)
	var green := Vector2i(map.main_road_corridor(), Lattices.across().index_at(lane_y))
	signals.restart_cycle()
	while not signals.green_for(green, false):
		signals.advance(0.25)
	var columns := Lattices.game().grid().columns()
	var worst := -INF
	var cases := 0
	for c: int in [ordinary, map.main_road_corridor()]:
		if c < 0:
			continue
		var what := "the main road" if c == map.main_road_corridor() else "an ordinary junction"
		var low: float = Lattices.up().start_px(c)
		for direction: float in [1.0, -1.0]:
			var near: float = low if direction > 0.0 else low + Lattices.up().width_px()
			var first: int = c * period + (Lattices.up().width() - Lattices.game().sidewalk()
					if direction > 0.0 else 0)
			var start: Vector2 = Vector2(near - direction * 220.0, lane)
			var route := PackedVector2Array([start, start + Vector2(direction * 820.0, 0.0)])
			for k in Lattices.game().sidewalk():
				for out: float in [0.0, 40.0, 64.0]:
					var her: Vector2 = Vector2(columns.middle_of(first + k), lane - out)
					var car_where := WhereSheIs.nowhere()
					var wish := CrosswalkWish.new(map, signals)
					var car := _car(t, _patrol(), route, map, car_where, signals)
					var player := _her(t, her, Vector2.UP)
					var furthest := -INF
					for i in int(6.0 / STEP):
						_drive(car, car_where, player, wish)
						var nose: float = (car.global_position.x - near) * direction \
								+ _to_its_nose(car)
						furthest = maxf(furthest, nose)
					cases += 1
					worst = maxf(worst, furthest)
					if out == 64.0 or out == 40.0 and c == map.main_road_corridor():
						t.check(furthest > 0.0, "at %s, her on the sidewalk %.0fpx out: it drives on" % [what, out])
						player.free()
						car.free()
						continue
					t.check(furthest <= -Tuning.CAR_STOP_LINE_SPARE + 0.5
							and _stands(car, car_where, player, wish),
							("at %s, driving %s, her at the far zebra's tile %d, %.0fpx out: it holds "
							% [what, "east" if direction > 0.0 else "west", k + 1, out])
							+ "at the box's entry line (nose %.1fpx from the box)" % furthest)
					player.free()
					car.free()
	t.check(cases == 24, "every case ran (%d of 24; the furthest nose %.1fpx from the box)"
			% [cases, worst])

## **Every corner of its route is known to it before the junction, not the first alone**: once round one, it waits before
## the box it turns off in next while she is on the crosswalk it turns onto there.
func _test_the_crosswalk_of_its_second_corner_holds_it_out_of_the_box(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var up := Lattices.up()
	var across := Lattices.across()
	var down := CrowdLanes.lane_centre(up, 2, CrowdLanes.road_lane(up, 1.0))
	var into := CrowdLanes.lane_centre(across, 1, CrowdLanes.road_lane(across, 1.0))
	var out := CrowdLanes.lane_centre(across, 2, CrowdLanes.road_lane(across, 1.0))
	var her := Vector2(up.end_px(2) - up.sidewalk_px() * 0.5, out)
	t.check(map.is_crossing(map.world_to_tile(her)), "she stands on the crosswalk past the second corner")
	var wish := CrosswalkWish.new(map)
	var where := WhereSheIs.nowhere()
	var car := _car(t, _patrol(), PackedVector2Array([Vector2(down - 200.0, into), Vector2(down, into), Vector2(down, out),
			Vector2(down + 400.0, out)]), map, where)
	var nose := _patrol().vehicle_ground().half_length(true)
	for i in int(12.0 / STEP):
		wish.follow(STEP, her, Vector2.ZERO)
		where.tell(her, Vector2.INF, null, false, true, false, wish)
		car.step(STEP)
	var short := across.start_px(2) - car.global_position.y - nose
	t.check(is_equal_approx(car.global_position.x, down) and short >= 0.0 and short < 40.0,
			"it waits before the junction it turns off in (%.0f px short of it)" % short)
	car.free()


## **The box it holds at is that of the street that crosses its own**: on streets seven tiles wide up the screen and
## six across it, with her at the far zebra of the third box along, it stands with its nose at that box's entry line,
## driving up, down, left and right. One that measured its own street's boxes would stand two tiles out on each.
func _test_the_box_it_holds_at_is_the_crossing_streets(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i.ONE * 4).end)
	map.index_posts()
	StreetLayout.lay(map)
	var box := lattice.box_rect(Vector2i.ONE * 2)
	for way: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		var heading := Vector2(way)
		var street := lattice.streets(way.y != 0)
		var lane := CrowdLanes.lane_centre(street, 2, CrowdLanes.road_lane(street, heading.x + heading.y))
		var entry := map.tile_rect_to_world(box).get_support(-heading)
		var line := Vector2(lane, entry.y) if way.y != 0 else Vector2(entry.x, lane)
		var paint := map.world_to_tile(Vector2(lane, map.tile_rect_to_world(box).get_support(heading).y) if way.y != 0 \
				else Vector2(map.tile_rect_to_world(box).get_support(heading).x, lane))
		if way.x + way.y > 0:
			paint -= way
		t.check(map.tile_at(paint) == GameEnums.TileType.CROSSING, "driving %s, the box's far row is a zebra" % way)
		var car_where := WhereSheIs.nowhere()
		var wish := CrosswalkWish.new(map)
		var car := _car(t, _patrol(), PackedVector2Array([line - heading * 220.0, line + heading * 600.0]), map,
				car_where)
		var player := _her(t, map.tile_to_world(paint), heading.orthogonal())
		for i in int(6.0 / STEP):
			_drive(car, car_where, player, wish)
		var nose := (car.global_position - line).dot(heading) + _to_its_nose(car)
		t.check(_stands(car, car_where, player, wish) and absf(nose + Tuning.CAR_STOP_LINE_SPARE) < 1.0,
				"driving %s it stands at the entry line of the crossing street's box (nose %.1fpx from the box)" % [way, nose])
		player.free()
		car.free()

## **The light it obeys is the one at its own street's junction**: on the same streets, driving east and west along
## the fifth street across to the main road, with that junction's light and the one of the street before it showing
## different colors, it stands before the box on its own red and drives in on its own green. The streets running up
## put its place on the street before, so a car that counted by them would obey the other light.
func _test_the_light_it_obeys_is_its_own_streets(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i.ONE * 5).end)
	map.index_posts()
	map.lay_main_road(2)
	StreetLayout.lay(map)
	var junction := Vector2i(2, 4)
	var before := Vector2i(2, 3)
	var box := map.tile_rect_to_world(lattice.box_rect(junction))
	for green: bool in [false, true]:
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
			var signals := TrafficSignals.new(map)
			signals.restart_cycle()
			var waited := 0.0
			while waited < 120.0 and (signals.green_for(junction, false) != green
					or signals.green_for(before, false) == green):
				signals.advance(0.25)
				waited += 0.25
			t.check(waited < 120.0, "the junction shows %s and the one before it does not"
					% ("green" if green else "red"))
			var lane := CrowdLanes.lane_centre(lattice.across(), junction.y,
					CrowdLanes.road_lane(lattice.across(), heading.x))
			var line := Vector2(box.get_support(-heading).x, lane)
			var car := _car(t, _patrol(), PackedVector2Array([line - heading * 160.0, line + heading * 400.0]),
					map, WhereSheIs.nowhere(), signals)
			for i in int(5.0 / STEP):
				car.step(STEP)
			var nose := (car.global_position - line).dot(heading) + _to_its_nose(car)
			t.check(nose > 0.0 if green else absf(nose + Tuning.CAR_STOP_LINE_SPARE) < 1.0,
					"driving %s on its own %s it %s (nose %.1fpx from the box)" % [heading,
					"green" if green else "red", "drives in" if green else "stands before the box", nose])
			car.free()

## **A driving car with its nose in the box strikes her on the far zebra only after the shortest fair horn**:
## the patrol drives east or west with its nose 60px into the box, and she walks at her own pace over
## the far zebra from the sidewalk 97px off its lane, stopping in the lane. Driving on out of the box over that zebra
## (a car with no line for it) strikes her well inside the horn's warning; the car as it is stops short
## of the paint, and nobody is struck at all. Each direction drives
## its own lane of the mocked junction (`OneBoxStreet.lane_y()`).
func _test_a_driving_car_in_the_box_never_strikes_her_walking_over_the_far_zebra(t: TestRunner) -> void:
	var map := OneBoxStreet.new()
	for direction: float in [1.0, -1.0]:
		var near := _box_near_edge(direction)
		var lane_y := OneBoxStreet.lane_y(direction)
		var start := Vector2(near + direction * 60.0, lane_y) \
				- Vector2(direction * _patrol().vehicle_ground().half_length(false), 0.0)
		var route := PackedVector2Array([start, start + Vector2(direction * 820.0, 0.0)])
		var car_where := WhereSheIs.nowhere()
		var wish := CrosswalkWish.new(map)
		var car := _car(t, _patrol(), route, map, car_where)
		_already_driving(car)
		var zebra_x := Lattices.game().grid().columns().middle_of(_far_zebra_tile(direction))
		var player := _her(t, Vector2(zebra_x, lane_y - 97.0),
				Vector2.DOWN)
		var warned_at := -1.0
		var struck_at := -1.0
		for i in int(6.0 / STEP):
			var walks := player.global_position.y < lane_y
			_drive(car, car_where, player, wish, Vector2.DOWN * Tuning.WALK_SPEED if walks else Vector2.ZERO)
			if walks:
				player.move_and_collide(Vector2.DOWN * Tuning.WALK_SPEED * STEP)
			var now := float(i) * STEP
			if warned_at < 0.0 and car.closes_on(player.global_position):
				warned_at = now
			if struck_at < 0.0 and car.is_lethal_at(player.global_position):
				struck_at = now
		var what := "east" if direction > 0.0 else "west"
		t.check(struck_at < 0.0 or (warned_at >= 0.0
				and struck_at - warned_at >= Tuning.required_horn_time(Lattices.widest_road_px())),
				"driving %s with its nose in the box and her walking over the far zebra, struck %.2fs after the horn began (needs %.2fs, or no strike)"
				% [what, struck_at - warned_at, Tuning.required_horn_time(Lattices.widest_road_px())])
		player.free()
		car.free()

## The near edge of the mocked box for a body travelling `direction` (`GiveWay.box_near_edge()`).
func _box_near_edge(direction: float) -> float:
	return GiveWay.box_near_edge(Lattices.up(), OneBoxStreet.BOX, direction)

## The tile along the lane of the zebra on the box's far side for `direction`, the one further along
## the way it travels.
func _far_zebra_tile(direction: float) -> int:
	var low := OneBoxStreet.BOX * Lattices.up().period()
	return low + Lattices.up().width() - 1 if direction > 0.0 else low
