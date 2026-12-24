extends "res://tests/step_out_rig.gd"
## **A car that turns round in the street before a shut road comes over nobody at the curb** (`CarStrategy`, its half turn in
## the street): on a street running up the screen and on one across it, with her at either curb beside the turn, along the
## street or with her stroller out over the road. While she stands where it would come it waits, and it turns round once
## she has gone; for somebody a step further back it does not wait; and while she walks along the curb's very edge past it,
## it never drives into her. **One that stood for her on its arc does not set off while she touches it**, and goes on once she
## is clear of it.
##
## It runs the crowd and her together, as the rig says: what the crowd tells its cars of her is half of it.

## A road shut in mid-block: where the car is put down and which way it drives, the tiles that shut it, and a place at the
## middle of the road level with its half turn.
const SHUT: Array[Array] = [
	[Vector2(1328, 1380), Vector2.DOWN, [Vector2i(36, 46), Vector2i(37, 46), Vector2i(38, 46)], Vector2(1360, 1540)],
	[Vector2(1520, 1824), Vector2.RIGHT, [Vector2i(49, 50), Vector2i(49, 51)], Vector2(1645, 1800)]]
const STANDS := 6.0
const COMES_BACK_WITHIN := 8.0

func run(t: TestRunner) -> void:
	for row in SHUT:
		var way: Vector2 = row[1]
		var where := "driving %s" % way
		for curb: float in [-1.0, 1.0]:
			for level: float in [-25.0, 0.0, 25.0]:
				for faces_the_road: bool in [false, true]:
					for back: float in [0.0, 10.0]:
						var went := _turns_round(t, row, curb, level, back, faces_the_road, Vector2.ZERO)
						t.check(went.nearest > 0.0 and went.came_back,
								"%s, her at curb %.0f, %.0f px on and %.0f behind the edge%s: it comes no nearer than %.1f px, and back once she has gone (%s)"
								% [where, curb, level, back, ", her stroller out" if faces_the_road else "", went.nearest, went.came_back])
			var clear := _turns_round(t, row, curb, 0.0, 26.0, false, Vector2.ZERO)
			t.check(clear.nearest > 0.0 and clear.came_back_before_she_went, "%s, her a step behind curb %.0f: it does not wait for her" % [where, curb])
			for along: float in [-1.0, 1.0]:
				var walks := _turns_round(t, row, curb, along * -150.0, 1.0, false, way * along * Tuning.WALK_SPEED)
				t.check(walks.nearest > 0.0 and walks.came_back, "%s, her walking %s along the edge of curb %.0f: it drives no nearer than %.1f px, and comes back (%s)"
						% [where, "with it" if along > 0.0 else "toward it", curb, walks.nearest, walks.came_back])
		_check_it_does_not_set_off_into_her(t, row)
	give_up_the_crowd()

class Went extends RefCounted:
	## The least px between her ground and the car's while it drove on its arc.
	var nearest := INF
	var came_back := false
	var came_back_before_she_went := false

## She steps into the road before a car in the middle of its turn, and it stands; then she walks out of its ground
## behind it, where driving on would take it away from her.
func _check_it_does_not_set_off_into_her(t: TestRunner, row: Array) -> void:
	var way: Vector2 = row[1]
	var crowd := _before_a_shut_road(t, row)
	var away: Vector2 = (row[3] as Vector2) + Vector2(way.y, way.x) * 200.0
	var her := _her_at(t, crowd, away, way)
	var car := a_car_at(crowd, row[0], way)
	var touch := VehicleTouch.new(TheCar.footprint())
	var tick := 0
	while tick < 600 and not (car.lane().is_in_the_arc() and car.lane().turn().distance_travelled() > car.lane().turn().length() * 0.3):
		crowd._physics_process(TICK)
		tick += 1
	t.check(car.lane().is_in_the_arc(), "driving %s: it turns round" % way)
	her.reset_at(car.lane().turn().place_further_on(car.lane().turn().length() * 0.45), way)
	for _tick in 60:
		crowd._physics_process(TICK)
	t.check(car.lane().is_in_the_arc() and car.speed() < 1.0, "driving %s: it stands on its arc before her (%.0f px/s)" % [way, car.speed()])
	var back := -car.heading()
	var inside := car.position + back * 10.0
	var deepest := 0.0
	var fastest := 0.0
	for tick_of_hers in 60:
		her.reset_at(inside + back * Tuning.WALK_SPEED * tick_of_hers * TICK, back)
		her.velocity = back * Tuning.WALK_SPEED
		var deep := -touch.gap_in_a_turn(car.position, car.heading(), her.ground())
		crowd._physics_process(TICK)
		deepest = maxf(deepest, deep)
		if deep > 0.0:
			fastest = maxf(fastest, car.speed())
	t.check(deepest > 4.0 and fastest < 1.0, "driving %s: while she walks out of its ground behind it, from %.1f px in, it stands (%.0f px/s)" % [way, deepest, fastest])
	her.velocity = Vector2.ZERO
	her.reset_at(away, way)
	var came_back := false
	for _tick in 240:
		crowd._physics_process(TICK)
		came_back = came_back or not car.is_turning() and car.heading().is_equal_approx(-way)
	t.check(came_back, "driving %s: and it comes back once she has gone" % way)
	_let_her_go(crowd, her)

## The crowd on the streets of `row`, its road shut.
func _before_a_shut_road(t: TestRunner, row: Array) -> Crowd:
	var map := StreetMap.full(5, [] as Array[Vector4i], Lattices.the_players_streets())
	var shut: Array[Vector2i] = []
	shut.assign(row[2])
	map.obstruct_tiles(1, shut)
	give_up_the_crowd()
	return _the_crowd(t, map)

func _her_at(t: TestRunner, crowd: Crowd, at: Vector2, faces: Vector2) -> Stroller:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(at, faces)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	return her

func _let_her_go(crowd: Crowd, her: Stroller) -> void:
	crowd.use_player(null)
	crowd.use_focus(null)
	her.free()

## She stands `back` px behind the curb on the `curb` side, `level` px further along than the half turn, or goes on from there
## at `walks`; after `STANDS` seconds she steps away from the road.
func _turns_round(t: TestRunner, row: Array, curb: float, level: float, back: float, faces_the_road: bool, walks: Vector2) -> Went:
	var from: Vector2 = row[0]
	var way: Vector2 = row[1]
	var vertical := way.x == 0.0
	var crowd := _before_a_shut_road(t, row)
	var out := (Vector2.RIGHT if vertical else Vector2.DOWN) * curb
	var at: Vector2 = (row[3] as Vector2) + way * level + out * (Lattices.the_players_streets().streets(vertical).road_px() * 0.5 + back)
	var faces := -out if faces_the_road else walks.normalized() if walks != Vector2.ZERO else way
	var her := _her_at(t, crowd, at, faces)
	her.velocity = walks
	var car := a_car_at(crowd, from, way)
	var touch := VehicleTouch.new(TheCar.footprint())
	var went := Went.new()
	for tick in ceili((STANDS + COMES_BACK_WITHIN) / TICK):
		var has_gone := tick * TICK >= STANDS
		if has_gone:
			her.velocity = Vector2.ZERO
			her.reset_at(at + out * 60.0, out)
		elif walks != Vector2.ZERO:
			her.reset_at(at + walks * tick * TICK, faces)
			her.velocity = walks
		crowd._physics_process(TICK)
		if car.lane().is_in_the_arc() and car.speed() >= 1.0:
			went.nearest = minf(went.nearest, touch.gap_in_a_turn(car.position, car.heading(), her.ground()))
		if not car.is_turning() and car.heading().is_equal_approx(-way):
			went.came_back = true
			went.came_back_before_she_went = went.came_back_before_she_went or not has_gone
			if (car.position - at).dot(way) < -120.0:
				break
	_let_her_go(crowd, her)
	return went
