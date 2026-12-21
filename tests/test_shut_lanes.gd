extends RefCounted
## **Which lanes of the road something standing in a street shuts to the cars** (`ShutLanes`): the lanes
## whose line it covers, and the one its own middle stands in. Asked of streets of two widths, seven tiles up
## the screen and six across it on blocks of eight with sidewalks of two, where a road of three has its lanes'
## lines off the middles of its tiles; every place is written out.
##
## The second street up starts at tile 15, so its road runs from 544px to 640, its lanes down 568 and 616,
## named by the tiles 17 and 19, its middle tile 18. The second street across starts at tile 14: its road runs
## from 512 to 576, its lanes along 528 and 560, named by 16 and 17.

## The row of tiles the bodies on the street up stand in, in the block under its second box, and its middle.
const ROW := 24
const ROW_MIDDLE := 784.0

func run(t: TestRunner) -> void:
	_test_the_lanes_a_body_shuts_on_a_road_of_three(t)
	_test_a_body_shuts_the_rows_it_covers_the_line_in(t)
	_test_the_lanes_a_body_shuts_on_a_road_of_two(t)
	_test_a_box_is_in_a_lane_of_each_street(t)
	_test_the_lanes_a_body_shuts_on_the_players_roads(t)
	_test_the_map_holds_what_a_body_shuts_until_it_goes(t)
	_test_the_map_holds_the_sidewalk_lanes_a_body_shuts_to_walkers(t)
	_test_tiles_alone_shut_the_lanes_they_name(t)

static func _shut(shape: GroundShape, at: Vector2, axis := Vector2.RIGHT) -> ShutLanes:
	var shut := ShutLanes.new(Lattices.seven_up_six_across(8, 2))
	shut.shut_by(shape, at, axis)
	return shut

## Three bodies by what they cover of the road of 96px from its west curb: a fire truck's width stopped in the
## near lane, -2.6 to 50.6, which shuts that lane and leaves the one coming the other way; a disc of 12 at 38,
## 26 to 50, which covers neither line and shuts the lane its middle is in; and a firefight's 18 to 78, which
## covers both lines. The middle tile of the three is under every one of them, and is nobody's lane.
func _test_the_lanes_a_body_shuts_on_a_road_of_three(t: TestRunner) -> void:
	var near := Vector2i(17, ROW)
	var far := Vector2i(19, ROW)
	for body: Array in [["a fire truck in the near lane", GroundShape.rect(Vector2(26.6, 10.0)), 24.0, [near]],
			["a fire truck in the far lane", GroundShape.rect(Vector2(26.6, 10.0)), 72.0, [far]],
			["a disc of 12 beside the near lane's line", GroundShape.point(12.0), 38.0, [near]],
			["a firefight over both lanes", GroundShape.segment(20.0, 10.0), 48.0, [near, far]]]:
		var shut := _shut(body[1], Vector2(544.0 + float(body[2]), ROW_MIDDLE))
		var expected: Array[Vector2i] = []
		expected.assign(body[3])
		t.check(shut.up() == expected and shut.across().is_empty(),
				"%s shuts %s, not %s and %s" % [body[0], expected, shut.up(), shut.across()])

## **On the widths the player chose a lane is half of its own road** (`Lattices.the_players_streets()`): the second street
## up has its road from 688 px to 816, its lanes down 720 and 784 named by the tiles 19 and 21, and the second across from
## 632 to 728, along 656 and 704 named by 18 and 19. On each, a fire truck on a lane's line shuts that lane, a disc of 12
## past the line, still in that lane's half, shuts it too, and a body over both lines both.
func _test_the_lanes_a_body_shuts_on_the_players_roads(t: TestRunner) -> void:
	for road: Array in [[true, 688.0, 32.0, 50.0, 96.0, [19, 21]], [false, 632.0, 24.0, 40.0, 72.0, [18, 19]]]:
		var up: bool = road[0]
		var names: Array = road[5]
		var axis := Vector2.RIGHT if up else Vector2.DOWN
		for body: Array in [["a fire truck in the near lane", GroundShape.rect(Vector2(26.6, 10.0)), road[2], [names[0]]],
				["a fire truck in the far lane", GroundShape.rect(Vector2(26.6, 10.0)), road[4], [names[1]]],
				["a disc of 12 past the near lane's line", GroundShape.point(12.0), road[3], [names[0]]],
				["a body over both lanes", GroundShape.segment(30.0, 10.0), (road[2] + road[4]) * 0.5, names]]:
			var across := float(road[1]) + float(body[2])
			# The middle of the third row (or column) of the block past the second box, from 800 px (or 896).
			var shut := ShutLanes.new(Lattices.the_players_streets())
			shut.shut_by(body[1], Vector2(across, 880.0) if up else Vector2(976.0, across), axis)
			var expected: Array[Vector2i] = []
			for tile: int in body[3]:
				expected.append(Vector2i(tile, 24) if up else Vector2i(26, tile))
			var found := shut.up() if up else shut.across()
			t.check(found == expected, "%s of a street %s shuts %s, not %s" % [body[0], "up" if up else "across", expected, found])

## Along its street a body shuts a lane in each row whose middle it covers: a fire truck 110px long, stopped with
## its middle on a row's, over that row and the one to each side.
func _test_a_body_shuts_the_rows_it_covers_the_line_in(t: TestRunner) -> void:
	var truck := _shut(GroundShape.rect(Vector2(55.0, 26.6)), Vector2(568.0, ROW_MIDDLE), Vector2.DOWN)
	t.check(truck.up() == ([Vector2i(17, ROW - 1), Vector2i(17, ROW), Vector2i(17, ROW + 1)] as Array[Vector2i]),
			"three rows of its own lane: %s" % [truck.up()])

## On a road of two a lane's line is its tile's middle, so a body shuts the tiles of the road it stands on: a body
## at the curb, six px into the road, shuts neither lane, a truck in the near lane that one, and a small thing by
## the yellow line the lane it stands in.
func _test_the_lanes_a_body_shuts_on_a_road_of_two(t: TestRunner) -> void:
	var column := 24
	for body: Array in [["a body at the curb", GroundShape.point(22.0), 496.0, []],
			["a truck in the low lane", GroundShape.point(26.6), 528.0, [16]],
			["a small thing by the middle line", GroundShape.point(6.0), 546.0, [17]],
			["a tree across the street", GroundShape.segment(72.0, 24.0), 544.0, [16, 17]]]:
		var at := Vector2((column + 0.5) * Tuning.TILE_SIZE, float(body[2]))
		var shut := _shut(body[1], at, Vector2.DOWN)
		var expected: Array[Vector2i] = []
		for row: int in body[3]:
			expected.append(Vector2i(column, row))
		t.check(shut.across() == expected and shut.up().is_empty(),
				"%s shuts %s, not %s and %s" % [body[0], expected, shut.across(), shut.up()])

## A junction box is in a lane of each of its two streets, and each is asked by its own line: a body of 12 on the
## yellow line of the street up, where the low lane of the street across meets it, shuts that lane under itself and
## the far lane of the street up, whose band starts at the yellow line, beside itself.
func _test_a_box_is_in_a_lane_of_each_street(t: TestRunner) -> void:
	var shut := _shut(GroundShape.point(12.0), Vector2(592.0, 528.0))
	t.check(shut.up() == ([Vector2i(19, 16)] as Array[Vector2i])
			and shut.across() == ([Vector2i(18, 16)] as Array[Vector2i]),
			"each street's lane by its own line: %s and %s" % [shut.up(), shut.across()])
	# Above the box's road it is on the sidewalk of the street across, and in the street up alone.
	shut = _shut(GroundShape.point(12.0), Vector2(568.0, 496.0))
	t.check(shut.up() == ([Vector2i(17, 15)] as Array[Vector2i]) and shut.across().is_empty(),
			"and on the other street's sidewalk only the one: %s and %s" % [shut.up(), shut.across()])

## The map's record of it (`WorldMap.obstruct_body()`): two bodies shut one lane tile, and it opens with the second;
## a figure on foot is stopped by the ground under them and not by the lane; and a copy of the map keeps its own.
func _test_the_map_holds_what_a_body_shuts_until_it_goes(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var lane := Vector2i(17, ROW)
	var car := Mover.in_a_lane(true)
	var disc := GroundShape.point(12.0)
	var at := Vector2(582.0, ROW_MIDDLE)
	var shut := ShutLanes.new(map.lattice())
	shut.shut_by(disc, at, Vector2.RIGHT)
	var before := map.obstruction_version()
	for owner: int in [1, 2]:
		map.obstruct_body(owner, disc.tiles_under(TileGrid.even(), at), shut)
	t.check(map.obstruction_version() != before and not map.passable(lane, car)
			and map.passable(lane, Mover.in_a_lane(false)) and map.passable(lane, Mover.on_foot())
			and not map.passable(Vector2i(18, ROW), Mover.on_foot()),
			"the lane is shut to the cars of its own street alone, and the ground under the body to a walker")
	var twin := map.copy()
	map.release_obstruction(1)
	t.check(not map.passable(lane, car), "the other body still shuts it")
	before = map.obstruction_version()
	map.release_obstruction(2)
	t.check(map.obstruction_version() != before and map.passable(lane, car) and not twin.passable(lane, car),
			"gone with the second, on this map and not on its copy")
	twin.clear_day_obstructions()
	t.check(twin.passable(lane, car), "and a new day clears it")
	# A street running across has its own record of the lanes a body shuts, and gives them back the same way.
	var across_lane := Vector2i(24, 16)
	var across_car := Mover.in_a_lane(false)
	var truck := GroundShape.point(26.6)
	var truck_at := Vector2((24.5) * Tuning.TILE_SIZE, 528.0)
	var truck_shut := ShutLanes.new(map.lattice())
	truck_shut.shut_by(truck, truck_at, Vector2.DOWN)
	map.obstruct_body(3, truck.tiles_under(TileGrid.even(), truck_at), truck_shut)
	t.check(not map.passable(across_lane, across_car) and map.passable(across_lane, Mover.in_a_lane(true)),
			"a body in the street across shuts its lane to the cars of that street alone")
	map.release_obstruction(3)
	t.check(map.passable(across_lane, across_car), "and the lane opens when the body goes")

## **The sidewalk lanes a body shuts to the crowd's walkers** (`ShutLanes.shut_to_walkers()`) are the map's to hold as
## its car lanes are, with the body's own tiles: the ground the crowd's walkers keep off (`Mover.WALKER_GROUND`), and no
## figure on foot or car is stopped by the lane. Kept while either of two bodies that shut a lane stands, given back
## with the second, kept by a copy of the map, and cleared by a new day. A lane named twice by one body is named once.
func _test_the_map_holds_the_sidewalk_lanes_a_body_shuts_to_walkers(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var lane := Vector2i(24, 14)
	var walker := Mover.of(Mover.WALKER_GROUND)
	var under := Vector2i(24, 15)
	var shut := ShutLanes.new(map.lattice())
	shut.shut_to_walkers([lane, lane] as Array[Vector2i])
	t.check(shut.walkers() == ([lane] as Array[Vector2i]), "a lane named twice is held once: %s" % [shut.walkers()])
	var before := map.obstruction_version()
	for owner: int in [1, 2]:
		map.obstruct_body(owner, [under] as Array[Vector2i], shut)
	t.check(map.obstruction_version() != before and not map.passable(lane, walker) and not map.passable(under, walker)
			and map.passable(lane, Mover.on_foot()) and map.passable(lane, Mover.in_a_lane(false)),
			"the lane and the body's tile are kept off by the crowd's walkers, and the lane by no figure on foot or car")
	var twin := map.copy()
	map.release_obstruction(1)
	t.check(not map.passable(lane, walker) and not map.passable(under, walker), "the other body still shuts them")
	map.release_obstruction(2)
	t.check(map.passable(lane, walker) and map.passable(under, walker) and not twin.passable(lane, walker)
			and not twin.passable(under, walker), "gone with the second, on this map and not on its copy")
	twin.clear_day_obstructions()
	t.check(twin.passable(lane, walker) and twin.passable(under, walker), "and a new day clears them")

## Something known only by the tiles it stands on shuts the lanes those tiles name: the road's outer tiles, the
## middle one none.
func _test_tiles_alone_shut_the_lanes_they_name(t: TestRunner) -> void:
	var road: Array[Vector2i] = [Vector2i(16, ROW), Vector2i(17, ROW), Vector2i(18, ROW), Vector2i(19, ROW)]
	var shut := ShutLanes.under(Lattices.seven_up_six_across(8, 2), road)
	t.check(shut.up() == ([Vector2i(17, ROW), Vector2i(19, ROW)] as Array[Vector2i]) and shut.across().is_empty(),
			"the sidewalk's tile and the middle one shut nothing: %s" % [shut.up()])
	t.check(ShutLanes.under(null, road).up().is_empty(), "and a map with no streets has no lanes to shut")
