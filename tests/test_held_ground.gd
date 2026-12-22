extends RefCounted
## `HeldGround`: the ground a hold keeps the crowd's cars off, an area and what lies within a drive of
## it by road.

func run(t: TestRunner) -> void:
	_test_a_car_is_held_where_it_could_drive_to_the_area_by_road(t)

## **A car that could reach the area in the drive is held, and one that could not by any street is
## not**: beside the area the drive is straight to it, and off its corner it is across and then along,
## so a car as far off on both sides as one beside it is held has twice the road to drive and is free.
func _test_a_car_is_held_where_it_could_drive_to_the_area_by_road(t: TestRunner) -> void:
	var area := Rect2(1000.0, 2000.0, 640.0, 360.0)
	var held := HeldGround.new(area, 500.0)
	t.check(held.covers(area.get_center()) and held.covers(area.position) and held.covers(area.end),
			"the area itself is held, its edges with it")
	for off: Vector2 in [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0)]:
		var edge := area.get_center() + off * area.size * 0.5
		t.check(held.covers(edge + off * 499.0) and not held.covers(edge + off * 501.0),
				"straight out of the side toward %s a car is held for the whole drive and no farther" % off)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var at := area.get_center() + corner * area.size * 0.5
		t.check(held.covers(at + corner * 249.0) and not held.covers(at + corner * 251.0),
				"off the corner toward %s the two ways it has to drive are added up" % corner)
	t.check(HeldGround.new(area).covers(area.get_center())
			and not HeldGround.new(area).covers(area.end + Vector2(1.0, 0.0)),
			"with no drive the ground is the area alone")
