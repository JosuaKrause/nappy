extends RefCounted
## `DoorstepHold`: the ground below her door is kept while she stands on it, however long that is, and is given
## back once, the first time she is found off it. On a hand-drawn map (`StreetMap.full()`, the streets and
## nothing on them), whose record of the bodies standing is what the crowd walks round by.

func run(t: TestRunner) -> void:
	_test_it_is_kept_while_she_stands_there_and_given_back_as_she_walks_off(t)
	_test_it_is_given_back_at_once_when_she_never_stands_on_it(t)
	_test_given_back_by_hand_it_is_over(t)

func _tiles() -> Array[Vector2i]:
	var tile := Vector2i(Lattices.up().period() + 1, 7)
	return [tile, tile + Vector2i.RIGHT]

func _kept(map: CityMap) -> bool:
	return _tiles().all(func(tile: Vector2i) -> bool: return map.is_obstructed(tile))

func _free(map: CityMap) -> bool:
	return not _tiles().any(func(tile: Vector2i) -> bool: return map.is_obstructed(tile))

func _test_it_is_kept_while_she_stands_there_and_given_back_as_she_walks_off(t: TestRunner) -> void:
	var map := StreetMap.full()
	t.check(_free(map), "fixture: nothing stands on the ground")
	var hold := DoorstepHold.new(map, _tiles())
	t.check(_kept(map), "the ground is kept from the start, with nobody told of her yet")
	for tile: Vector2i in _tiles():
		for _tick in 200:
			hold.watch_her(map.tile_to_world(tile))
	t.check(_kept(map), "and for as long as she stands on any of it")
	var off := map.tile_to_world(_tiles()[1] + Vector2i.DOWN)
	hold.watch_her(off)
	t.check(_free(map), "the first time she is found off it gives all of it back")
	hold.watch_her(map.tile_to_world(_tiles()[0]))
	t.check(_free(map), "and coming back to it does not take it again")

func _test_it_is_given_back_at_once_when_she_never_stands_on_it(t: TestRunner) -> void:
	var map := StreetMap.full()
	var hold := DoorstepHold.new(map, _tiles())
	hold.watch_her(map.tile_to_world(_tiles()[0] + Vector2i.UP))
	t.check(_free(map), "a day that starts her above it gives it back the first time it is told of her")

func _test_given_back_by_hand_it_is_over(t: TestRunner) -> void:
	var map := StreetMap.full()
	var before := DoorstepHold.new(map, _tiles())
	var after := DoorstepHold.new(map, _tiles())
	before.give_back()
	before.give_back()
	t.check(_kept(map), "one day's ground given back leaves the next day's kept")
	after.give_back()
	t.check(_free(map), "and that one given back leaves nothing on it")
