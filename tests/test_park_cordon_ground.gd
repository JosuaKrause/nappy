extends RefCounted
## `ParkCordonGround`, the sweep of the ground outside day 12's park that the cordon's first tick
## chooses its last gap from and that is asked ahead: it is made once for a park and an obstruction
## and made again for any other, and what it sweeps is the obstruction with the park's own ground
## shut.
##
## The map is a bare one that counts the sweeps it is asked for and answers a field of its own, so
## nothing here depends on a generated city.

## A map that records each sweep from home it is asked for, and answers a one-tile field.
class CountingMap extends CityMap:
	var sweeps := 0
	var last_shut: Dictionary = {}

	## Overrides CityMap.walk_field.
	func walk_field(_from: Vector2i, blocked: Dictionary = {}) -> PackedInt32Array:
		sweeps += 1
		last_shut = blocked.duplicate()
		return PackedInt32Array([sweeps])

func run(t: TestRunner) -> void:
	_test_the_same_park_and_obstruction_are_swept_once(t)
	_test_a_larger_obstruction_or_another_park_is_swept_again(t)
	_test_the_park_and_the_obstruction_are_both_shut_in_the_sweep(t)
	_test_a_changed_obstruction_of_the_same_size_or_a_smaller_one_is_swept_again(t)
	_test_a_forgotten_sweep_is_made_again(t)

func _test_the_same_park_and_obstruction_are_swept_once(t: TestRunner) -> void:
	var map := CountingMap.new()
	var ground := ParkCordonGround.new(map)
	var rect := Rect2i(4, 4, 3, 3)
	var first := ground.outside(rect, {Vector2i(1, 1): true})
	# An equal obstruction in a dictionary of its own is the same obstruction.
	var again := ground.outside(rect, {Vector2i(1, 1): true})
	t.check(map.sweeps == 1, "an ask for the park and obstruction already swept makes no sweep (%d)"
			% map.sweeps)
	t.check(first == again, "and answers the sweep it kept")

func _test_a_larger_obstruction_or_another_park_is_swept_again(t: TestRunner) -> void:
	var map := CountingMap.new()
	var ground := ParkCordonGround.new(map)
	var rect := Rect2i(4, 4, 3, 3)
	ground.outside(rect, {Vector2i(1, 1): true})
	ground.outside(rect, {Vector2i(1, 1): true, Vector2i(2, 2): true})
	t.check(map.sweeps == 2, "an obstruction that grew since is swept again (%d)" % map.sweeps)
	ground.outside(Rect2i(9, 9, 3, 3), {Vector2i(1, 1): true, Vector2i(2, 2): true})
	t.check(map.sweeps == 3, "another park is swept again (%d)" % map.sweeps)

func _test_the_park_and_the_obstruction_are_both_shut_in_the_sweep(t: TestRunner) -> void:
	var map := CountingMap.new()
	var ground := ParkCordonGround.new(map)
	var blocked := {Vector2i(1, 1): true}
	ground.outside(Rect2i(4, 4, 2, 2), blocked)
	t.check(map.last_shut.has(Vector2i(1, 1)), "the day's obstruction is shut")
	for tile: Vector2i in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(4, 5), Vector2i(5, 5)]:
		t.check(map.last_shut.has(tile), "the park's tile %s is shut" % tile)
	t.check(map.last_shut.size() == 5, "and nothing else (%d)" % map.last_shut.size())
	t.check(blocked.size() == 1, "the obstruction asked under is left as it was")

func _test_a_forgotten_sweep_is_made_again(t: TestRunner) -> void:
	var map := CountingMap.new()
	var ground := ParkCordonGround.new(map)
	var rect := Rect2i(4, 4, 3, 3)
	ground.outside(rect, {})
	ground.forget()
	ground.outside(rect, {})
	t.check(map.sweeps == 2, "a sweep given up is made again for the same ask (%d)" % map.sweeps)

## Equality decides, not growth or size: a body swapped for another of the same footprint and a body
## that left each give the cordon a sweep of the ground as it now stands.
func _test_a_changed_obstruction_of_the_same_size_or_a_smaller_one_is_swept_again(t: TestRunner) -> void:
	var map := CountingMap.new()
	var ground := ParkCordonGround.new(map)
	var rect := Rect2i(4, 4, 3, 3)
	ground.outside(rect, {Vector2i(1, 1): true})
	ground.outside(rect, {Vector2i(2, 2): true})
	t.check(map.sweeps == 2, "an obstruction of the same size on another tile is swept again (%d)"
			% map.sweeps)
	t.check(map.last_shut.has(Vector2i(2, 2)) and not map.last_shut.has(Vector2i(1, 1)),
			"under the tile it now holds")
	ground.outside(rect, {Vector2i(1, 1): true, Vector2i(2, 2): true})
	ground.outside(rect, {Vector2i(1, 1): true})
	t.check(map.sweeps == 4, "an obstruction that shrank is swept again (%d)" % map.sweeps)
	t.check(not map.last_shut.has(Vector2i(2, 2)), "without the tile that left")
