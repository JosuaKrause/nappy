extends RefCounted
## `RoadShare`: how far an event's car gets along its way before one of the crowd's cars, whose box it is, and how long either
## half counts what it was told by the other.

const TRUCK := &"fire_truck"

func run(t: TestRunner) -> void:
	_test_the_room_along_a_straight_way(t)
	_test_the_room_round_a_turn(t)
	_test_who_is_in_the_way_in_a_box(t)
	_test_what_was_told_is_let_go(t)
	_test_the_road_it_is_about_to_drive(t)
	_test_several_long_cars_at_once(t)
	_test_who_goes_first_is_settled_once(t)

func _car(at: Vector2, heading: Vector2) -> RoadShare.Car:
	return RoadShare.Car.new(at, heading, VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_extents(heading))

## The way of one that drives on for 300 px from where it is.
func _straight() -> DrivenWay:
	var way := DrivenWay.new(_ground())
	way.goes_straight(Vector2.ZERO, Vector2.RIGHT, 300.0)
	return way

func _ground() -> VehicleFootprint:
	return VehicleFootprint.of(VehicleFootprint.CROWD_CAR)

func _told(cars: Array[RoadShare.Car], held := {}) -> RoadShare:
	var share := RoadShare.new()
	share.asks(_car(Vector2.ZERO, Vector2.RIGHT), _straight())
	share.tell(cars, held)
	return share

func _test_the_room_along_a_straight_way(t: TestRunner) -> void:
	var truck := VehicleFootprint.of(TRUCK)
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	for vertical: bool in [false, true]:
		var on := Vector2.DOWN if vertical else Vector2.RIGHT
		var way := DrivenWay.new(truck)
		way.goes_straight(Vector2.ZERO, on, 500.0)
		var here := "up the screen" if vertical else "across it"
		var bumpers := truck.half_length(vertical) + car.half_length(vertical)
		var before := _told([_car(on * 300.0, on)] as Array[RoadShare.Car])
		t.close_to(before.room_along(way, 500.0), 300.0 - bumpers, "%s it gets to the bumper of the car before it" % here, 0.01)
		var lane := on.orthogonal() * (64.0 if vertical else 48.0)
		t.check(_told([_car(on * 300.0 + lane, -on)] as Array[RoadShare.Car]).room_along(way, 500.0) == INF,
				"%s a car in the other lane is no matter" % here)
		t.check(_told([_car(-on * (bumpers - 4.0), on)] as Array[RoadShare.Car]).room_along(way, 500.0) == INF,
				"%s nor is the one behind it" % here)
		t.check(before.room_along(way, 100.0) == INF, "%s nor one further off than it looks" % here)

## Round a corner it is asked place by place: a car straight ahead that the way turns off from is no matter, and one in the
## street it turns into is.
func _test_the_room_round_a_turn(t: TestRunner) -> void:
	var truck := VehicleFootprint.of(TRUCK)
	var way := DrivenWay.new(truck)
	way.goes_straight(Vector2.ZERO, Vector2.RIGHT, 100.0)
	for i in 60:
		var angle := minf(i * 0.05, PI * 0.5)
		way.passes(Vector2(100.0, 0.0) + Vector2(sin(angle), 1.0 - cos(angle)) * 80.0 + Vector2.DOWN * maxf(0.0, i - 32) * 4.0,
				Vector2.from_angle(angle))
	t.check(_told([_car(Vector2(400.0, 0.0), Vector2.LEFT)] as Array[RoadShare.Car]).room_along(way, 400.0) == INF,
			"a car straight on past the corner is no matter")
	var room := _told([_car(Vector2(180.0, 230.0), Vector2.DOWN)] as Array[RoadShare.Car]).room_along(way, 400.0)
	t.check(room > 100.0 and room < 300.0, "one in the street it turns into it meets on its arc (%.0f)" % room)

func _test_who_is_in_the_way_in_a_box(t: TestRunner) -> void:
	var box := Vector2i(3, 4)
	var across := _told([] as Array[RoadShare.Car], {box: RoadShare.HELD_ACROSS})
	t.check(across.is_in_the_way_in(box, true, false), "a car of the crossing street is in the way of one going straight on")
	t.check(not across.is_in_the_way_in(box, false, false), "one of its own street is not")
	t.check(across.is_in_the_way_in(box, false, true), "but is of one that turns there")
	t.check(not across.is_in_the_way_in(Vector2i(3, 5), true, true), "and nobody is in another box")

func _test_what_was_told_is_let_go(t: TestRunner) -> void:
	var share := RoadShare.new()
	var half := VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_extents(Vector2.RIGHT)
	t.check(not share.is_asked() and share.is_clear_of_it(Vector2.ZERO, Vector2.RIGHT, half, 8.0), "nobody asks at first")
	share.asks(_car(Vector2.ZERO, Vector2.RIGHT), _straight())
	t.check(not share.is_clear_of_it(Vector2(-2.0 * half.x - 6.0, 0.0), Vector2.RIGHT, half, 8.0)
			and share.is_clear_of_it(Vector2(-2.0 * half.x - 9.0, 0.0), Vector2.RIGHT, half, 8.0)
			and share.is_clear_of_it(Vector2(0.0, 48.0), Vector2.RIGHT, half, 8.0), "no car is set down on the one that asks, nor right behind it")
	var ticks := 0
	while share.is_asked() and ticks < 20:
		share.tell([_car(Vector2.ZERO, Vector2.RIGHT)] as Array[RoadShare.Car], {Vector2i.ZERO: RoadShare.HELD_UP})
		ticks += 1
	t.check(ticks < 20 and not share.is_in_the_way_in(Vector2i.ZERO, true, true), "asked no more it is told no more, and forgets")
	share.takes(Vector2i.ONE)
	t.check(share.boxes_taken() == [Vector2i.ONE] and share.boxes_taken().is_empty(), "a box is taken for one tick")

## Nobody comes into the road before it: no car is set down there, nobody on foot sets out over it, and the boxes on it that it
## comes to behind others are theirs alone who drive before it.
func _test_the_road_it_is_about_to_drive(t: TestRunner) -> void:
	var share := RoadShare.new()
	var half := _ground().half_extents(Vector2.RIGHT)
	var at_a_curb := Vector2(200.0, 50.0)
	t.check(not share.comes_over(at_a_curb, Vector2.UP), "with nobody coming the road is anybody's")
	share.asks(_car(Vector2.ZERO, Vector2.RIGHT), _straight())
	t.check(not share.is_clear_of_it(Vector2(250.0, 0.0), Vector2.RIGHT, half, 8.0), "no car is set down in its lane before it")
	t.check(share.is_clear_of_it(Vector2(250.0, 48.0), Vector2.LEFT, half, 8.0), "the lane beside it stays the crowd's")
	t.check(share.is_clear_of_it(Vector2(300.0 + 2.0 * half.x + 1.0, 0.0), Vector2.RIGHT, half, 8.0), "and so does the road past where it goes")
	t.check(share.comes_over(at_a_curb, Vector2.UP), "nobody sets out over the road it comes along")
	t.check(not share.comes_over(at_a_curb, Vector2.DOWN), "but away from it")
	t.check(not share.comes_over(at_a_curb - Vector2(400.0, 0.0), Vector2.UP), "or behind it")
	share.is_held(true)
	t.check(not share.comes_over(at_a_curb, Vector2.UP), "one that a red light holds comes over nobody's way")
	share.clears(Vector2i.ONE, Vector2.RIGHT)
	t.check(share.boxes_cleared() == {Vector2i.ONE: Vector2.RIGHT} and share.boxes_cleared().is_empty(),
			"a box is for those before it, for one tick")

## Trucks one behind the other, and one that crosses their way: each stands behind the one before it, whoever stands in
## another's way is stood for, whichever came first, a junction one has is no other's but his who comes in behind it, and the
## crowd keeps clear of every one of them until it asks no more.
func _test_several_long_cars_at_once(t: TestRunner) -> void:
	var share := RoadShare.new()
	var truck := VehicleFootprint.of(&"army_truck")
	var half := truck.half_extents(Vector2.RIGHT)
	var front := share.joins()
	var behind := share.joins()
	var crossing := share.joins()
	var its_way := func(at: Vector2, heading: Vector2) -> DrivenWay:
		var way := DrivenWay.new(truck)
		way.goes_straight(at, heading, 300.0)
		return way
	var ask := func(who: int, at: Vector2, heading: Vector2) -> void:
		share.asks(RoadShare.Car.new(at, heading, truck.half_extents(heading)), its_way.call(at, heading) as DrivenWay, who)
	var tell := func() -> void:
		ask.call(front, Vector2(200.0, 0.0), Vector2.RIGHT)
		ask.call(behind, Vector2.ZERO, Vector2.RIGHT)
	tell.call()
	t.close_to(share.room_along(its_way.call(Vector2.ZERO, Vector2.RIGHT) as DrivenWay, 300.0, behind),
			200.0 - 2.0 * half.x, "the one behind has the road up to the tail of the one before it")
	t.check(share.room_along(its_way.call(Vector2(200.0, 0.0), Vector2.RIGHT) as DrivenWay, 300.0, front) == INF,
			"which nothing holds")
	var from_below := Vector2(200.0, 200.0)
	ask.call(crossing, from_below, Vector2.UP)
	t.check(share.room_along(its_way.call(from_below, Vector2.UP) as DrivenWay, 300.0, crossing) < 200.0,
			"one that meets them waits for the one in its way")
	ask.call(crossing, Vector2(400.0, 0.0), Vector2.UP)
	var before_it := 200.0 - half.x - truck.half_extents(Vector2.UP).y
	t.close_to(share.room_along(its_way.call(Vector2(200.0, 0.0), Vector2.RIGHT) as DrivenWay, 300.0, front), before_it,
			"and those that were there first stand before it where it is in theirs")
	t.check(share.deep_in_another(Vector2(200.0 + before_it + 5.0, 0.0), Vector2.RIGHT, half, front) > 4.0
			and share.deep_in_another(Vector2(200.0 + before_it - 5.0, 0.0), Vector2.RIGHT, half, front) < 0.0,
			"how deep one would be in another is told")
	share.takes(Vector2i.ONE, Vector2.RIGHT, front)
	t.check(not share.is_free_for(Vector2i.ONE, Vector2.UP, crossing) and share.is_free_for(Vector2i.ONE, Vector2.RIGHT, behind)
			and share.is_free_for(Vector2i.ONE, Vector2.RIGHT, front) and share.is_free_for(Vector2i.ZERO, Vector2.UP, crossing),
			"a junction one has is no other's, but his who comes in behind it")
	tell.call()
	share.takes(Vector2i.ONE, Vector2.DOWN, front)
	t.check(share.is_free_for(Vector2i.ONE, Vector2.RIGHT, behind), "it came in the way it did, however it has turned since")
	tell.call()
	t.check(share.is_free_for(Vector2i.ONE, Vector2.UP, crossing), "once it takes it no more it is anybody's")
	t.check(not share.is_clear_of_it(Vector2(200.0, 0.0), Vector2.RIGHT, half, 8.0)
			and not share.is_clear_of_it(Vector2(-60.0, 0.0), Vector2.RIGHT, half, 8.0), "no car is set down in any of them")
	share.is_held(true, front)
	t.check(share.comes_over(Vector2(120.0, 50.0), Vector2.UP), "the one behind still comes over a road the light holds the front one on")
	for i in 40:
		tell.call()
	t.check(share.is_clear_of_it(Vector2(400.0, -120.0), Vector2.UP, truck.half_extents(Vector2.UP), 8.0), "one that asks no more is forgotten, with no crowd to count its ticks")
	share.leaves(behind)
	t.check(share.is_clear_of_it(Vector2.ZERO, Vector2.RIGHT, half, 0.0), "and one that is gone at once")

## Two that come toward each other: who goes first is settled by the first word on it, for both of them the same, and stands while
## either still sees the other come; past each other they have settled nothing.
func _test_who_goes_first_is_settled_once(t: TestRunner) -> void:
	var share := RoadShare.new()
	var truck := VehicleFootprint.of(&"army_truck")
	var one := share.joins()
	var other := share.joins()
	var ask := func(who: int, at: float, heading: Vector2) -> int:
		var from := Vector2(at, 24.0 * heading.x)
		var way := DrivenWay.new(truck)
		way.goes_straight(from, heading, 100.0)
		share.asks(RoadShare.Car.new(from, heading, truck.half_extents(heading)), way, who)
		return share.comes_the_other_way(from, heading, 1000.0, who)
	ask.call(one, 0.0, Vector2.RIGHT)
	t.check(ask.call(other, 900.0, Vector2.LEFT) == one and ask.call(one, 0.0, Vector2.RIGHT) == other, "each sees the other come")
	t.check(share.goes_first(one, other) == 0, "nothing is settled between them")
	share.settles_who_goes_first(one, other, other)
	share.settles_who_goes_first(other, one, one)
	t.check(share.goes_first(one, other) == other and share.goes_first(other, one) == other, "the first word stands, for both")
	for i in 40:
		ask.call(one, 0.0, Vector2.RIGHT)
		ask.call(other, 900.0 - 10.0 * i, Vector2.LEFT)
	t.check(share.goes_first(one, other) == other, "for as long as they come toward each other")
	share.is_to_go_over(true, one)
	t.check(share.goes_over(one) and not share.goes_over(other), "one that is to go over the middle says so")
	for i in 20:
		ask.call(one, 0.0, Vector2.RIGHT)
		ask.call(other, -300.0 - 10.0 * i, Vector2.LEFT)
	t.check(share.goes_first(one, other) == 0, "and past each other it is over")
