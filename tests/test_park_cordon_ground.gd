extends RefCounted
## `ParkCordonGround`, the sweep of the ground outside day 12's park that the cordon's first tick
## chooses its last gap from and that is made over as she nears the park: what it asks the held walk
## field (`KeptWalkField`, whose own suite holds that the field is the sweep over what was asked) is
## the home's door and the day's obstruction with the park's own ground shut, and what it gives back
## is the field's answer.
##
## The held field is a stand-in that writes down what it is asked, so nothing here depends on a
## generated city. One case builds the real held field over a lattice drawn by hand, since what the
## cordon chooses from is the sweep itself: the field the dawn laid and the asks that followed made
## over must be the sweep over everything shut at the end (the stand-in cannot say that).

const WIDTH := 24
const HEIGHT := 16

## A held field that writes down each ask and each forgetting, and answers a one-tile field numbered
## by the asks so far.
class RecordingKept extends KeptWalkField:
	var doors: Array[Vector2i] = []
	var shuts: Array[Dictionary] = []
	var forgotten := 0

	func _init(map: CityMap) -> void:
		super(map, {})

	## Overrides KeptWalkField.lay.
	func lay(door: Vector2i, shut: Dictionary) -> PackedInt32Array:
		doors.append(door)
		shuts.append(shut.duplicate())
		return PackedInt32Array([doors.size()])

	## Overrides KeptWalkField.forget.
	func forget() -> void:
		forgotten += 1

func run(t: TestRunner) -> void:
	_test_the_park_and_the_obstruction_are_both_shut_from_the_home(t)
	_test_every_ask_goes_to_the_held_field_and_answers_what_it_says(t)
	_test_a_forgotten_sweep_is_the_held_fields_to_forget(t)
	_test_the_dawn_and_what_was_made_over_since_are_the_sweep_over_all_of_it(t)

func _test_the_park_and_the_obstruction_are_both_shut_from_the_home(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var kept := RecordingKept.new(map)
	var ground := ParkCordonGround.new(map, kept)
	var blocked := {Vector2i(1, 1): true}
	ground.outside(Rect2i(4, 4, 2, 2), blocked)
	t.check(kept.doors == ([map.home_tile_rect().position] as Array[Vector2i]),
			"the sweep is from home")
	var shut := kept.shuts[0]
	t.check(shut.has(Vector2i(1, 1)), "the day's obstruction is shut")
	for tile: Vector2i in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(4, 5), Vector2i(5, 5)]:
		t.check(shut.has(tile), "the park's tile %s is shut" % tile)
	t.check(shut.size() == 5, "and nothing else (%d)" % shut.size())
	t.check(blocked.size() == 1, "the obstruction asked under is left as it was")

func _test_every_ask_goes_to_the_held_field_and_answers_what_it_says(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var kept := RecordingKept.new(map)
	var ground := ParkCordonGround.new(map, kept)
	var rect := Rect2i(4, 4, 3, 3)
	var first := ground.outside(rect, {Vector2i(1, 1): true})
	var grown := ground.outside(rect, {Vector2i(1, 1): true, Vector2i(2, 2): true})
	t.check(kept.doors.size() == 2 and first == PackedInt32Array([1])
			and grown == PackedInt32Array([2]),
			"each ask is the held field's to answer (%d asks), and what it answers is given back"
			% kept.doors.size())
	t.check(kept.shuts[1].has(Vector2i(2, 2)) and kept.shuts[1].size() == 11,
			"under the obstruction as it grew, the park's nine tiles shut with it")

func _test_a_forgotten_sweep_is_the_held_fields_to_forget(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var kept := RecordingKept.new(map)
	var ground := ParkCordonGround.new(map, kept)
	ground.outside(Rect2i(4, 4, 3, 3), {})
	ground.forget()
	t.check(kept.forgotten == 1, "a sweep given up is the held field's given up")

## The lattice `KeptWalkField`'s suite sweeps, with a park block set in it.
func _lattice() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(WIDTH, HEIGHT))
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	for y: int in [2, 7, 12]:
		map.fill_rect(Rect2i(0, y, WIDTH, 1), GameEnums.TileType.SIDEWALK)
	for x: int in [3, 11, 19]:
		map.fill_rect(Rect2i(x, 0, 1, HEIGHT), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 1, 1, 1))
	return map

func _test_the_dawn_and_what_was_made_over_since_are_the_sweep_over_all_of_it(t: TestRunner) -> void:
	var map := _lattice()
	var ground := ParkCordonGround.new(map)
	var park := Rect2i(12, 3, 6, 3)
	var door := map.home_tile_rect().position
	var dawn := {Vector2i(15, 7): true}
	var swept := func(shut: Dictionary) -> PackedInt32Array:
		var all := shut.duplicate()
		for tile in map.rect_tiles(park):
			all[tile] = true
		return map.walk_field(door, all)
	t.check(ground.outside(park, dawn) == swept.call(dawn), "the dawn's ground is the sweep over it")
	var drawn := dawn.duplicate()
	drawn[Vector2i(11, 9)] = true
	drawn[Vector2i(3, 4)] = true
	t.check(ground.outside(park, drawn) == swept.call(drawn),
			"made over for the ground a unit drawn since shut, it is the sweep over all of it")
	t.check(not map.reaches(ground.outside(park, drawn), Vector2i(3, 4)),
			"the tile a unit's body stands on is not reached")
	var turned := drawn.duplicate()
	turned.erase(Vector2i(3, 4))
	turned[Vector2i(14, 7)] = true
	t.check(ground.outside(park, turned) == swept.call(turned),
			"a tile open again beside a tile shut since is the sweep over what is shut now, not the held field made over")
	t.check(ground.outside(park, dawn) == swept.call(dawn),
			"and a body that left gives its ground back: the sweep over what is shut now")
