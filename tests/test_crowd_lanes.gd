extends RefCounted
## `CrowdLanes`, the arithmetic of the lanes: which way the traffic beside a sidewalk goes
## (`way_beside()`), over a hand-laid street (`FakeStreetMap`) and no city.

func run(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		_test_the_way_beside_a_sidewalk_is_its_own_lanes(t, lattice)
	_test_there_is_no_way_beside_a_tile_with_no_curb(t)

## The city drives on the right, so the lane against each of a street's two sidewalks goes its own
## way: up the screen beside the east sidewalk and down it beside the west one, right beside the
## south sidewalk and left beside the north one. Both tiles of a sidewalk answer the same. The lane a
## car headed that way is given (`road_lane()`) is the one whose tile touches the sidewalk.
func _test_the_way_beside_a_sidewalk_is_its_own_lanes(t: TestRunner, lattice: StreetLattice) -> void:
	var map := FakeStreetMap.new(lattice)
	var corner := lattice.box_origin(Vector2i.ONE * 2)
	var box := lattice.box_size()
	map.lay_a_street(corner + Vector2i(0, box.y), 4, true)
	map.lay_a_street(corner + Vector2i(box.x, 0), 4, false)
	var near: Array[int] = [0, 1]
	var east: Array[int] = [box.x - 2, box.x - 1]
	var south: Array[int] = [box.y - 2, box.y - 1]
	var sides: Array[Array] = [
			[true, near, Vector2.DOWN, "west"], [true, east, Vector2.UP, "east"],
			[false, near, Vector2.LEFT, "north"], [false, south, Vector2.RIGHT, "south"]]
	for side in sides:
		var vertical: bool = side[0]
		var offsets: Array[int] = side[1]
		var expected: Vector2 = side[2]
		for offset in offsets:
			var across := Vector2i(offset, box.y + 1) if vertical else Vector2i(box.x + 1, offset)
			var way := CrowdLanes.way_beside(map, corner + across)
			t.check(way == expected, "the traffic beside the %s sidewalk, tile %d, goes %s (%s)"
					% [side[3], offset, expected, way])
		var lane := CrowdLanes.road_lane(lattice.streets(vertical), expected.x + expected.y)
		var curb := offsets[1] if offsets == near else offsets[0]
		t.check(absi(lane - curb) == 1,
				"and a car going that way drives the lane touching the %s curb (%d beside %d)"
				% [side[3], lane, curb])

## No one lane runs beside a corner of a junction, and the carriageway and a building have no curb.
func _test_there_is_no_way_beside_a_tile_with_no_curb(t: TestRunner) -> void:
	var map := FakeStreetMap.new()
	var corner := Lattices.game().box_origin(Vector2i.ONE * 2)
	map.lay_a_street(corner, Lattices.across().width() + 4, true)
	for at: Array in [[corner, "a junction's corner"],
			[corner + Vector2i(2, Lattices.across().width() + 1), "the carriageway"],
			[corner + Vector2i(-3, Lattices.across().width() + 1), "a building"]]:
		var tile: Vector2i = at[0]
		t.check(CrowdLanes.way_beside(map, tile) == Vector2.ZERO,
				"there is no lane beside %s" % at[1])
