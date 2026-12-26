extends RefCounted
## `ShutStreets`: whether a street is shut to her today, both its sidewalks blocked or a seal's noise over it, and
## which body shuts it. Alone, with no watcher.
##
## **The piece reads the map's own record of the day**, so the ground is a real `CityMap` of streets
## (`StreetMap.full()`), shut through the map's own writers (`seal_soft_tile()`, `obstruct_tiles()`,
## `hold_segment()`, `close_streets()`). The street asked of is the one across the screen from junction (3, 2)
## to (4, 2), and once the one up the screen from junction (3, 2).

const JUNCTION := Vector2i(3, 2)

func run(t: TestRunner) -> void:
	_test_an_open_street_is_not_shut(t)
	_test_a_seal_on_each_sidewalk_shuts_it(t)
	_test_a_hard_seal_shuts_it_by_its_bodies_or_its_noise(t)
	_test_a_closed_street_is_shut(t)
	_test_barriers_shut_a_street_that_an_alley_opens_on(t)
	_test_a_doors_street_is_open(t)
	_test_only_a_street_is_shut(t)
	_test_an_answer_is_the_grounds_as_it_stands_now(t)
	_test_the_rows_of_the_barriers(t)

func _street(horizontal := true) -> Rect2i:
	return Lattices.game().street_rect(JUNCTION, horizontal)

func _band(which: int, horizontal := true) -> Rect2i:
	return Lattices.game().sidewalk_bands(_street(horizontal), horizontal)[which]

## The tiles of the row `along` tiles into the street `rect`, or into one sidewalk of it.
func _row(rect: Rect2i, along: int, horizontal := true) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for across in rect.size.y if horizontal else rect.size.x:
		tiles.append(rect.position + (Vector2i(along, across) if horizontal else Vector2i(across, along)))
	return tiles

func _soft_seal(map: CityMap, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		map.seal_soft_tile(tile)

## Holds the street for `why` and stands a body on `tiles`.
func _stand_across(map: CityMap, why: HeldStreets.Why, tiles: Array[Vector2i]) -> void:
	map.hold_segment(map.street_network().segment_containing(_street().position).key(), why)
	map.obstruct_tiles(1, tiles)

## Whether every tile asked of along the street, its two ends and its middle, answers `shut`.
func _is_shut_everywhere(map: CityMap, shut: bool, horizontal := true) -> bool:
	var streets := ShutStreets.new(map)
	var street := _street(horizontal)
	for tile: Vector2i in [street.position, street.position + street.size / 2, street.end - Vector2i.ONE]:
		if streets.is_shut(tile) != shut:
			return false
	return true

func _test_an_open_street_is_not_shut(t: TestRunner) -> void:
	t.check(_is_shut_everywhere(StreetMap.full(), false) and _is_shut_everywhere(StreetMap.full(), false, false),
			"a street with nothing on it is open, across the screen and up it")

## **A soft seal shuts its street with a body on each sidewalk, level with each other or not**, the road
## between them open, and either body is a barrier; thinned to one body it shuts nothing.
func _test_a_seal_on_each_sidewalk_shuts_it(t: TestRunner) -> void:
	for horizontal: bool in [true, false]:
		for far_row: int in [3, 6]:
			var map := StreetMap.full()
			var near := _row(_band(0, horizontal), 3, horizontal)
			var far := _row(_band(1, horizontal), far_row, horizontal)
			_soft_seal(map, near)
			var where := "rows 3 and %d, %s the screen" % [far_row, "across" if horizontal else "up"]
			t.check(_is_shut_everywhere(map, false, horizontal), "with one sidewalk sealed the street is open (%s)" % where)
			t.check(not ShutStreets.new(map).shuts_its_street(near[0]), "and the lone body shuts nothing (%s)" % where)
			_soft_seal(map, far)
			t.check(_is_shut_everywhere(map, true, horizontal), "with each sidewalk sealed it is shut (%s)" % where)
			t.check(ShutStreets.new(map).shuts_its_street(near[0]) and ShutStreets.new(map).shuts_its_street(far[0]),
					"and each of the two bodies shuts it (%s)" % where)
			t.check(not ShutStreets.new(map).shuts_its_street(_street(horizontal).position),
					"a tile of the street no seal takes is no barrier (%s)" % where)

## **A hard seal or a region wall across the whole street shuts it, and so does a seal that stands on the road alone
## and shuts it by its noise**, the car accident: both sidewalks are free, and the road cannot be taken
## *(PLAYTEST-63: "it should emanate an excitement field that prevents the player from walking past it")*.
func _test_a_hard_seal_shuts_it_by_its_bodies_or_its_noise(t: TestRunner) -> void:
	for why: HeldStreets.Why in [HeldStreets.Why.SEAL, HeldStreets.Why.WALL]:
		var whole := StreetMap.full()
		var row := _row(_street(), 4)
		_stand_across(whole, why, row)
		t.check(_is_shut_everywhere(whole, true) and ShutStreets.new(whole).shuts_its_street(row[0]),
				"a body across the whole street shuts it (%s)" % HeldStreets.Why.find_key(why))
	var road: Array[Vector2i] = []
	for tile in _row(_street(), 4):
		if not _band(0).has_point(tile) and not _band(1).has_point(tile):
			road.append(tile)
	var crash := StreetMap.full()
	_stand_across(crash, HeldStreets.Why.SEAL, road)
	crash.hold_segment(crash.street_network().segment_containing(_street().position).key(), HeldStreets.Why.NOISE)
	var free := _band(0).position + Vector2i(4, 0)
	t.check(crash.passable(free, Mover.on_foot()), "beside the accident the sidewalk is free")
	t.check(not road.is_empty() and _is_shut_everywhere(crash, true) and ShutStreets.new(crash).shuts_its_street(road[0]),
			"and its noise shuts the street: the accident is a barrier")

func _test_a_closed_street_is_shut(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.close_streets([FakeClosure.new(map.rect_tiles(_street()))] as Array[RoadClosure])
	t.check(_is_shut_everywhere(map, true), "a closed street is shut")
	t.check(_is_shut_everywhere(map, false, false), "and the street round the corner is open")

## **The barriers of a closed street shut it at both its ends, with its middle open**: an alley lets her in between them, where the
## ground stays open (`CityMap.close_streets()`), and neither sidewalk goes on from one end to the other. On both kinds of street, and
## a tile of the barriers, which she is pressed against from the junction, shuts it.
func _test_barriers_shut_a_street_that_an_alley_opens_on(t: TestRunner) -> void:
	for horizontal: bool in [true, false]:
		var map := StreetMap.full()
		map.lay_home(Rect2i(Lattices.game().box_rect(Vector2i(5, 5)).position, Vector2i.ONE))
		var street := _street(horizontal)
		var block := Lattices.game().block_rect(JUNCTION)
		var middle := street.position + street.size / 2
		map.fill_rect(Rect2i(middle.x, block.position.y, 1, block.size.y) if horizontal
				else Rect2i(block.position.x, middle.y, block.size.x, 1), GameEnums.TileType.ALLEY)
		var closure := RoadClosure.new(RoadClosure.Kind.ROADWORKS, map.street_network().segment_containing(middle))
		map.close_streets([closure] as Array[RoadClosure])
		var where := "across the screen" if horizontal else "up the screen"
		t.check(not map.is_closed(middle) and map.is_closed(street.position) and map.is_closed(street.end - Vector2i.ONE),
				"its middle is open ground and its two ends are not (%s)" % where)
		t.check(_is_shut_everywhere(map, true, horizontal), "and the street is shut (%s)" % where)

## **A street held for a door has nothing on its sidewalks that stops her**: its huts let her through, so the map
## records no body of theirs, and the hold alone shuts nothing.
func _test_a_doors_street_is_open(t: TestRunner) -> void:
	var map := StreetMap.full()
	_stand_across(map, HeldStreets.Why.DOOR, [] as Array[Vector2i])
	t.check(_is_shut_everywhere(map, false) and not ShutStreets.new(map).shuts_its_street(_street().position),
			"a district door's street is open")

func _test_only_a_street_is_shut(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.close_streets([FakeClosure.new(map.rect_tiles(_street()))] as Array[RoadClosure])
	var streets := ShutStreets.new(map)
	t.check(not streets.is_shut(Lattices.game().box_rect(JUNCTION).position), "a junction box beside a shut street is no shut street")
	t.check(not streets.is_shut(_street().position - Vector2i(0, 1)), "nor is the block beside it")

## **An answer once given follows what comes to the street and goes from it**: a seal thinned to one body leaves the
## street open, a body that comes to stand on the other sidewalk shuts it, and it opens when that body goes. A street
## nothing comes to keeps its answer.
func _test_an_answer_is_the_grounds_as_it_stands_now(t: TestRunner) -> void:
	var map := StreetMap.full()
	_soft_seal(map, _row(_band(0), 3))
	var streets := ShutStreets.new(map)
	var at := _street().position
	t.check(not streets.is_shut(at) and not streets.is_shut(_street(false).position), "both streets are open")
	map.obstruct_tiles(7, _row(_band(1), 6))
	t.check(streets.is_shut(at) and streets.shuts_its_street(_row(_band(0), 3)[0]), "a body come to the other sidewalk shuts the one")
	t.check(not streets.is_shut(_street(false).position), "and not the other")
	map.release_obstruction(7)
	t.check(not streets.is_shut(at), "gone, it is open")
	map.obstruct_tiles(8, _row(_band(1), 2))
	map.clear_day_obstructions()
	t.check(not streets.is_shut(at), "and so it is with every body cleared")
	_soft_seal(map, _row(_band(1), 3))
	t.check(streets.is_shut(at), "a seal laid later shuts it")

## **The rows where a barrier stands**, the street's whole width: a seal's, and not those of another body that only makes
## the street shut; every body's on a street held for a wall; none while the street is open.
func _test_the_rows_of_the_barriers(t: TestRunner) -> void:
	for horizontal: bool in [true, false]:
		var map := StreetMap.full()
		var street := _street(horizontal)
		_soft_seal(map, _row(_band(0, horizontal), 3, horizontal))
		var streets := ShutStreets.new(map)
		t.check(streets.barred_rows(street.position).is_empty(), "an open street has none")
		map.obstruct_tiles(7, _row(_band(1, horizontal), 6, horizontal))
		var rows := streets.barred_rows(street.end - Vector2i.ONE)
		t.check(rows.size() == 1 and map.rect_tiles(rows[0]) == _row(street, 3, horizontal),
				"a seal's row, right across the street (%s)" % [rows])
		map.hold_segment(map.street_network().segment_containing(street.position).key(), HeldStreets.Why.WALL)
		t.check(streets.barred_rows(street.position).size() == 2, "and every body's on a street a wall holds")
