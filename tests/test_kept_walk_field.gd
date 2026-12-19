extends RefCounted
## `KeptWalkField`: the walk field day 10's neighbor's walk is laid over, asked for again and again as
## the day's draws shut more ground. The city is a street lattice drawn by hand whose sweeps are
## counted and whose day record's version the test sets (`_Map`); the sweeps it hands back are
## checked against a fresh sweep of the same ground, which is the city's own and left real: what the
## field must equal is that sweep, and the repair that makes it over (`WalkFieldRepair`) has its own
## suite, so here it is only asked whether it ran.

const WIDTH := 24
const HEIGHT := 16

## A city that counts the sweeps it is asked for, and whose day record's version the test moves.
class _Map:
	extends CityMap
	var sweeps := 0
	var version := 0

	## Overrides CityMap.walk_field.
	func walk_field(from: Vector2i, blocked: Dictionary = {}) -> PackedInt32Array:
		sweeps += 1
		return super(from, blocked)

	## Overrides WorldMap.day_record_version.
	func day_record_version() -> int:
		return version

func run(t: TestRunner) -> void:
	_test_the_first_ask_sweeps_and_the_same_ground_asked_again_is_not_swept(t)
	_test_more_ground_shut_is_made_over_and_is_what_a_sweep_over_it_gives(t)
	_test_ground_that_is_open_again_is_swept_afresh(t)
	_test_another_door_or_another_days_record_is_swept_afresh(t)
	_test_the_ground_it_was_made_with_is_shut_in_every_sweep(t)
	_test_a_tile_off_the_map_shuts_nothing(t)
	_test_a_forgotten_field_is_swept_afresh(t)

func _lattice() -> _Map:
	var map := _Map.new(Lattices.game(), Vector2i(WIDTH, HEIGHT))
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	for y: int in [2, 7, 12]:
		map.fill_rect(Rect2i(0, y, WIDTH, 1), GameEnums.TileType.SIDEWALK)
	for x: int in [3, 11, 19]:
		map.fill_rect(Rect2i(x, 0, 1, HEIGHT), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 1, 1, 1))
	return map

func _door(map: CityMap) -> Vector2i:
	return map.world_to_tile(map.doorstep_world_position())

func _shut(tiles: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in tiles:
		found[tile] = true
	return found

func _test_the_first_ask_sweeps_and_the_same_ground_asked_again_is_not_swept(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	var shut := _shut([Vector2i(6, 2)])
	var first := kept.lay(_door(map), shut)
	t.check(map.sweeps == 1, "the first ask sweeps once")
	t.check(first == map.walk_field(_door(map), shut), "the ground it is asked over")
	map.sweeps = 0
	t.check(kept.lay(_door(map), shut.duplicate()) == first and map.sweeps == 0,
			"the same ground asked again is the field it held, with no sweep")

func _test_more_ground_shut_is_made_over_and_is_what_a_sweep_over_it_gives(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	var shut := _shut([Vector2i(6, 2)])
	kept.lay(_door(map), shut)
	shut[Vector2i(11, 5)] = true
	shut[Vector2i(14, 7)] = true
	map.sweeps = 0
	var made_over := kept.lay(_door(map), shut)
	t.check(map.sweeps == 0, "ground shut since is made over, not swept")
	t.check(made_over == map.walk_field(_door(map), shut),
			"and the field is the sweep over everything shut")
	map.sweeps = 0
	shut[Vector2i(3, 9)] = true
	t.check(kept.lay(_door(map), shut) == map.walk_field(_door(map), shut) and map.sweeps == 1,
			"and made over again from the one it made over")

func _test_ground_that_is_open_again_is_swept_afresh(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	kept.lay(_door(map), _shut([Vector2i(6, 2), Vector2i(11, 5)]))
	map.sweeps = 0
	var fewer := _shut([Vector2i(11, 5), Vector2i(14, 7)])
	var field := kept.lay(_door(map), fewer)
	t.check(map.sweeps == 1, "a tile open again is not a repair: the ground is swept afresh")
	t.check(field == map.walk_field(_door(map), fewer), "and the field is the sweep over it")

func _test_another_door_or_another_days_record_is_swept_afresh(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	var shut := _shut([Vector2i(6, 2)])
	kept.lay(_door(map), shut)
	map.sweeps = 0
	kept.lay(Vector2i(3, 7), shut)
	t.check(map.sweeps == 1, "another doorstep is swept afresh")
	map.sweeps = 0
	map.version += 1
	var field := kept.lay(Vector2i(3, 7), shut)
	t.check(map.sweeps == 1 and field == map.walk_field(Vector2i(3, 7), shut),
			"so is the same ground once the day's record has changed")

func _test_the_ground_it_was_made_with_is_shut_in_every_sweep(t: TestRunner) -> void:
	var map := _lattice()
	var also := _shut([Vector2i(15, 7)])
	var kept := KeptWalkField.new(map, also)
	var shut := _shut([Vector2i(6, 2)])
	var field := kept.lay(_door(map), shut)
	var both := shut.duplicate()
	both.merge(also)
	t.check(field == map.walk_field(_door(map), both), "a sweep is over the ground it was asked and the ground it was made with")
	map.sweeps = 0
	shut[Vector2i(15, 7)] = true
	t.check(kept.lay(_door(map), shut) == field and map.sweeps == 0,
			"a tile of both asked as shut changes nothing, with no sweep")
	shut[Vector2i(11, 5)] = true
	both[Vector2i(11, 5)] = true
	t.check(kept.lay(_door(map), shut) == map.walk_field(_door(map), both),
			"and ground shut since is made over with it")

## A field given up is not held for the next ask, even for ground that is the same or shut more.
func _test_a_forgotten_field_is_swept_afresh(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	var shut := _shut([Vector2i(6, 2)])
	kept.lay(_door(map), shut)
	kept.forget()
	map.sweeps = 0
	var same := kept.lay(_door(map), shut)
	t.check(map.sweeps == 1 and same == map.walk_field(_door(map), shut),
			"the same ground asked after the field was forgotten is swept")
	kept.forget()
	shut[Vector2i(11, 5)] = true
	map.sweeps = 0
	t.check(kept.lay(_door(map), shut) == map.walk_field(_door(map), shut) and map.sweeps == 2,
			"and so is ground shut more, which would have been made over from the field forgotten")

func _test_a_tile_off_the_map_shuts_nothing(t: TestRunner) -> void:
	var map := _lattice()
	var kept := KeptWalkField.new(map, {})
	var shut := _shut([Vector2i(6, 2)])
	var field := kept.lay(_door(map), shut)
	shut[Vector2i(-4, 3)] = true
	shut[Vector2i(WIDTH + 2, 3)] = true
	map.sweeps = 0
	t.check(kept.lay(_door(map), shut) == field and map.sweeps == 0,
			"tiles off the map change nothing and are not swept for")
