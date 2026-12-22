extends RefCounted
## `StreetLattice` and the `StreetSection` it hands out for each direction: where every street, block
## and junction box lies, held on a lattice of square tiles six to a street both ways
## (`Lattices.square_tiles()`) and on one whose two directions differ, since an answer taken from the
## wrong direction is right on the first and wrong on the second; the game's own streets, whose tiles
## are not square, are the cases on the player's streets (`Lattices.the_players_streets()`).

const PX := Tuning.TILE_SIZE
## The odd lattice's numbers (`_odd()`): a street seven tiles wide up the screen and six across it, on
## blocks of eight with sidewalks of two, so the two periods are fifteen and fourteen.
const BLOCK := 8
const SIDEWALK := 2

func run(t: TestRunner) -> void:
	_test_each_direction_has_its_own_width(t)
	_test_streets_and_cross_streets_name_the_direction(t)
	for lattice: StreetLattice in [Lattices.square_tiles(), _odd(), _deep()]:
		_test_every_coordinate_is_in_one_street_or_one_block(t, lattice)
		_test_a_street_is_sidewalk_road_sidewalk(t, lattice)
		_test_the_far_sidewalk_is_across_the_road(t, lattice)
		_test_the_lanes_are_the_tiles_they_name(t, lattice)
		_test_px_agree_with_tiles(t, lattice)
		_test_the_blocks_fill_the_map_between_the_streets(t, lattice)
		_test_a_tile_is_in_a_box_a_street_or_a_block(t, lattice)
		_test_a_street_lies_between_its_two_boxes(t, lattice)
		_test_the_sidewalks_line_the_road(t, lattice)
		_test_a_box_has_four_corners_of_sidewalk(t, lattice)
		_test_a_road_lane_has_its_curb_and_its_middle(t, lattice)
	_test_a_lane_is_its_line_its_band_and_its_curb(t)
	_test_where_a_walker_and_a_car_go_down_a_lane(t)
	_test_the_players_streets_in_px(t)
	_test_where_a_walker_and_a_car_go_down_the_players_streets(t)
	_test_where_the_players_streets_lie_on_the_map(t)
	_test_a_point_across_the_players_streets(t)
	_test_which_of_the_players_streets_binds(t)
	_test_the_road_a_tile_stands_on(t)
	_test_a_width_its_tiles_cannot_carry_is_refused(t)
	_test_the_street_that_binds(t)
	_test_the_grid_the_streets_lay(t)
	_test_the_block_and_the_sidewalk_are_numbers_too(t)
	_test_a_block_and_its_tiles_have_a_width_and_a_depth(t)

static func _odd() -> StreetLattice:
	return Lattices.seven_up_six_across(BLOCK, SIDEWALK)

## Blocks ten tiles wide and thirteen deep, where whoever takes a block's other side is wrong.
static func _deep() -> StreetLattice:
	return Lattices.asked_for({"block": "10x13", "streets-up": "64,96", "streets-across": "64,64"})

static func _sections(lattice: StreetLattice) -> Array[StreetSection]:
	return [lattice.up(), lattice.across()]

static func _name(lattice: StreetLattice, section: StreetSection) -> String:
	return "a street of %d %s, beside one of %d" % [section.width(),
			"up" if section.runs_up() else "across",
			lattice.streets(not section.runs_up()).width()]

## Every answer that has two directions takes each from its own.
func _test_each_direction_has_its_own_width(t: TestRunner) -> void:
	var odd := _odd()
	t.check(odd.up().width() == 7 and odd.up().road() == 3 and odd.up().period() == 15,
			"the street up is seven wide, three of it road, fifteen to the next")
	t.check(odd.across().width() == 6 and odd.across().road() == 2 and odd.across().period() == 14,
			"the street across is six wide, two of it road, fourteen to the next")
	t.check(odd.map_tiles() == Vector2i(Tuning.CITY_BLOCKS.x * 15 + 7, Tuning.CITY_BLOCKS.y * 14 + 6),
			"the map is wider than it is high: %s" % odd.map_tiles())
	t.check(odd.block_rect(Vector2i(1, 2)) == Rect2i(22, 34, 8, 8),
			"block (1, 2) is a square past two streets up and three across: %s" % odd.block_rect(Vector2i(1, 2)))
	t.check(odd.box_rect(Vector2i(1, 2)) == Rect2i(15, 28, 7, 6),
			"a box is as wide as the street up and as high as the street across: %s"
			% odd.box_rect(Vector2i(1, 2)))
	t.check(odd.box_middle(Vector2i(1, 2)) == Vector2(18.5, 31.0),
			"its middle is the middle of both: %s" % odd.box_middle(Vector2i(1, 2)))
	t.check(odd.offsets_at(Vector2i(21, 33)) == Vector2i(6, 5) and odd.offsets_at(Vector2i(22, 34)) == -Vector2i.ONE,
			"a box's last tile is the last of both streets and the next is a block's")
	var lot := Rect2i(22, 34, 8, 8)
	t.check(odd.with_the_streets_round(lot) == Rect2i(15, 28, 22, 20),
			"a block's streets are seven tiles beside it and six above and below: %s" % odd.with_the_streets_round(lot))

func _test_streets_and_cross_streets_name_the_direction(t: TestRunner) -> void:
	var odd := _odd()
	t.check(odd.up().runs_up() and not odd.across().runs_up(), "the section up runs up, the one across does not")
	t.check(odd.streets(true) == odd.up() and odd.streets(false) == odd.across(),
			"a vertical street is one that runs up the screen")
	t.check(odd.cross_streets(true) == odd.across() and odd.cross_streets(false) == odd.up(),
			"the streets it meets run the other way")

## Counted tile by tile from the map's low edge: each street, then the block after it.
func _test_every_coordinate_is_in_one_street_or_one_block(t: TestRunner, lattice: StreetLattice) -> void:
	for section in _sections(lattice):
		var wrong: Array[int] = []
		var at := 0
		for index in 3:
			if section.start_of(index) != at or section.end_of(index) != at + section.width():
				wrong.append(at)
			for offset in section.width():
				if section.offset_at(at) != offset or section.index_at(at) != index or section.street_at(at) != index \
						or lattice.street_at(section.runs_up(), at) != index:
					wrong.append(at)
				at += 1
			for _tile in section.block():
				if section.offset_at(at) != -1 or section.index_at(at) != index or section.street_at(at) != -1 \
						or lattice.street_at(section.runs_up(), at) != -1:
					wrong.append(at)
				at += 1
		t.check(wrong.is_empty(), "%s: every tile is in the street or the block it is counted in (wrong at %s)"
				% [_name(lattice, section), wrong])
		t.check(section.index_at(-1) == -1 and section.offset_at(-1) == -1,
				"%s: the tile outside the map is in no street and before the first" % _name(lattice, section))
		t.check(section.block_middle(1) == section.end_of(1) + section.block() / 2,
				"%s: a block's middle tile is half a block past its street" % _name(lattice, section))

func _test_a_street_is_sidewalk_road_sidewalk(t: TestRunner, lattice: StreetLattice) -> void:
	for section in _sections(lattice):
		var read := ""
		for offset in section.width():
			read += "r" if section.is_road(offset) else "s"
		t.check(read == "ss" + "r".repeat(section.road()) + "ss",
				"%s: two sidewalks with the road between: %s" % [_name(lattice, section), read])
		t.check(not section.is_road(-1), "%s: off the street is no road" % _name(lattice, section))
		var last := section.width() - 1
		t.check(section.into_sidewalk(0) == 0 and section.into_sidewalk(1) == 1
				and section.into_sidewalk(last - 1) == 0 and section.into_sidewalk(last) == 1,
				"%s: a sidewalk is counted from its own low tile" % _name(lattice, section))
		t.check(section.sidewalk_middle_px(0) == float(PX) and section.sidewalk_middle_px(last) == float(section.width() - 1) * PX,
				"%s: each sidewalk's middle is between its two tiles" % _name(lattice, section))

## **What is across the road from a sidewalk is what the whole of its street's road lies before**, on either side of
## it, from every tile to every tile of the blocks beside the street; from its road and from a block nothing is.
func _test_the_far_sidewalk_is_across_the_road(t: TestRunner, lattice: StreetLattice) -> void:
	for section in _sections(lattice):
		var wrong := 0
		var across := 0
		for one in range(section.start_of(1) - section.block(), section.end_of(1) + section.block()):
			for other in range(section.start_of(1) - section.block(), section.end_of(1) + section.block()):
				var between := 0
				for tile in range(mini(one, other) + 1, maxi(one, other)):
					between += int(section.is_road(section.offset_at(tile)))
				var expected := section.street_at(one) == 1 and between == section.road()
				across += int(expected)
				wrong += int(section.is_across_the_road(one, other) != expected)
		t.check(across > 0 and wrong == 0, "%s: %d pairs lie across the road, %d answered otherwise"
				% [_name(lattice, section), across, wrong])

func _test_the_lanes_are_the_tiles_they_name(t: TestRunner, lattice: StreetLattice) -> void:
	for section in _sections(lattice):
		var last := section.width() - 1
		t.check(section.sidewalk_lanes() == ([0, 1, last - 1, last] as Array[int]),
				"%s: a walker's lanes are the four sidewalk tiles: %s" % [_name(lattice, section), section.sidewalk_lanes()])
		t.check(section.curb_lanes() == ([1, last - 1] as Array[int]),
				"%s: the curb lanes are the two beside the road: %s" % [_name(lattice, section), section.curb_lanes()])
		t.check(section.road_lanes() == ([2, last - 2] as Array[int]),
				"%s: a car's lanes are the road's outer tiles: %s" % [_name(lattice, section), section.road_lanes()])
		t.check(section.every_lane().size() == section.width() and section.every_lane()[last] == last,
				"%s: every tile across is a lane of a precinct" % _name(lattice, section))

func _test_px_agree_with_tiles(t: TestRunner, lattice: StreetLattice) -> void:
	for section in _sections(lattice):
		t.check(section.width_px() == float(section.width() * PX) and section.road_px() == float(section.road() * PX)
				and section.period_px() == float(section.period() * PX),
				"%s: its width, its road and its period in px" % _name(lattice, section))
		t.check(section.start_px(2) == float(section.start_of(2) * PX) and section.end_px(2) == float(section.end_of(2) * PX)
				and section.middle_px(2) == section.start_px(2) + section.width_px() * 0.5,
				"%s: where one starts, ends and has its middle in px" % _name(lattice, section))
		t.check(section.index_at_px(section.start_px(2)) == 2 and section.index_at_px(section.start_px(2) - 1.0) == 1,
				"%s: a place in px is in the street its tile is in" % _name(lattice, section))
	t.check(lattice.narrowest_sidewalk_px() == 64.0 and lattice.widest_sidewalk_px() == 64.0 and lattice.nearest_far_lane_px() == 32.0,
			"a sidewalk is 64px and its outer lanes are one tile apart")

func _test_the_blocks_fill_the_map_between_the_streets(t: TestRunner, lattice: StreetLattice) -> void:
	var last := Tuning.CITY_BLOCKS - Vector2i.ONE
	t.check(lattice.block_rect(last).end + lattice.box_size() == lattice.map_tiles(),
			"the last block has a street past it on both axes, and the map ends there")
	t.check(lattice.box_rect(Tuning.CITY_BLOCKS).end == lattice.map_tiles(), "the last junction's box is the map's corner")
	for which: Vector2i in [Vector2i.ZERO, Vector2i(3, 5), last]:
		var rect := lattice.block_rect(which)
		t.check(rect.size == lattice.block_size() and lattice.block_of(rect.position) == which
				and lattice.block_of(rect.end - Vector2i.ONE) == which,
				"block %s is found from its first tile and its last" % which)
	var pair := lattice.blocks_rect(Rect2i(2, 3, 2, 2))
	t.check(pair.position == lattice.block_rect(Vector2i(2, 3)).position
			and pair.end == lattice.block_rect(Vector2i(3, 4)).end
			and pair.size == 2 * lattice.block_size() + lattice.box_size(),
			"four blocks take in the streets between them: %s" % pair)
	t.check(lattice.blocks_rect(Rect2i(2, 3, 1, 1)) == lattice.block_rect(Vector2i(2, 3)), "one block is its own rect")

func _test_a_tile_is_in_a_box_a_street_or_a_block(t: TestRunner, lattice: StreetLattice) -> void:
	var box := lattice.box_rect(Vector2i(2, 1))
	t.check(lattice.streets_before(box.position) == Vector2i(2, 1) and lattice.streets_before(box.end) == Vector2i(2, 1)
			and lattice.streets_before(box.position - Vector2i.ONE) == Vector2i(1, 0),
			"a box and the block past it are counted from its two streets")
	t.check(lattice.box_origin(Vector2i(2, 1)) == box.position and lattice.box_size() == box.size,
			"a box is its first tile and its size")
	for tile: Vector2i in [box.position, box.end - Vector2i.ONE]:
		t.check(lattice.junction_at(tile) == Vector2i(2, 1), "tile %s is in its junction's box" % tile)
	for tile: Vector2i in [box.position - Vector2i(1, 0), box.position - Vector2i(0, 1),
			Vector2i(box.end.x, box.position.y), Vector2i(box.position.x, box.end.y), box.end]:
		t.check(lattice.junction_at(tile) == Vector2i(-1, -1), "tile %s beside it is in none" % tile)

func _test_a_street_lies_between_its_two_boxes(t: TestRunner, lattice: StreetLattice) -> void:
	var from := Vector2i(2, 3)
	var east := lattice.street_rect(from, true)
	t.check(east.position == Vector2i(lattice.box_rect(from).end.x, lattice.box_rect(from).position.y)
			and east.end == Vector2i(lattice.box_rect(from + Vector2i.RIGHT).position.x, lattice.box_rect(from).end.y),
			"the street east runs from the box to the next: %s" % east)
	var south := lattice.street_rect(from, false)
	t.check(south.position == Vector2i(lattice.box_rect(from).position.x, lattice.box_rect(from).end.y)
			and south.end == Vector2i(lattice.box_rect(from).end.x, lattice.box_rect(from + Vector2i.DOWN).position.y),
			"the street south runs from the box to the next: %s" % south)

func _test_the_sidewalks_line_the_road(t: TestRunner, lattice: StreetLattice) -> void:
	for horizontal: bool in [true, false]:
		var street := lattice.street_rect(Vector2i(1, 1), horizontal)
		var bands := lattice.sidewalk_bands(street, horizontal)
		t.check(bands.size() == 2 and bands[0].position == street.position and bands[1].end == street.end,
				"the two sidewalks are the street's two edges: %s in %s" % [bands, street])
		var wrong := 0
		for y in range(street.position.y, street.end.y):
			for x in range(street.position.x, street.end.x):
				var tile := Vector2i(x, y)
				var offsets := lattice.offsets_at(tile)
				var road := lattice.streets(not horizontal).is_road(offsets.y if horizontal else offsets.x)
				var side := 0 if road else -1 if bands[0].has_point(tile) else 1
				if road == (bands[0].has_point(tile) or bands[1].has_point(tile)) \
						or lattice.sidewalk_side_at(tile) != (Vector2i.DOWN if horizontal else Vector2i.RIGHT) * side:
					wrong += 1
		t.check(wrong == 0, "every tile of the street is on the road or in one of them (%d are not)" % wrong)
	t.check(lattice.sidewalk_side_at(lattice.box_origin(Vector2i.ONE)) == Vector2i.ZERO
			and lattice.sidewalk_side_at(lattice.block_rect(Vector2i.ONE).position) == Vector2i.ZERO,
			"a box's corner and a block's tile are on no one street's sidewalk")

## The four corner squares of a box are its tiles on no road of either street, each its own, and the point
## a corner is nearest the middle by lies on that square's edge, at the edges of both roads.
func _test_a_box_has_four_corners_of_sidewalk(t: TestRunner, lattice: StreetLattice) -> void:
	var junction := Vector2i(2, 1)
	var box := lattice.box_rect(junction)
	var squares := {}
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var square := lattice.corner_rect(junction, corner)
		t.check(box.encloses(square), "the corner %s of a box lies in it: %s in %s" % [corner, square, box])
		for y in range(square.position.y, square.end.y):
			for x in range(square.position.x, square.end.x):
				squares[Vector2i(x, y)] = corner
		var px := lattice.grid().rect_of(square)
		var at := lattice.curb_corner(junction, corner)
		t.check(at.is_equal_approx(Vector2(px.position.x if corner.x == 1 else px.end.x,
				px.position.y if corner.y == 1 else px.end.y)),
				"its roads' edges meet at the square's inner corner: %s of %s" % [at, px])
	var wrong := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var offsets := lattice.offsets_at(Vector2i(x, y))
			var on_a_road := lattice.up().is_road(offsets.x) or lattice.across().is_road(offsets.y)
			if squares.has(Vector2i(x, y)) == on_a_road:
				wrong += 1
	t.check(wrong == 0, "and the four are the tiles of the box on neither road (%d are not)" % wrong)

## A point in each lane goes to the curb on its own side, and either to the street's middle, kept where it
## is along the street.
func _test_a_road_lane_has_its_curb_and_its_middle(t: TestRunner, lattice: StreetLattice) -> void:
	for vertical: bool in [true, false]:
		var street := lattice.streets(vertical)
		var along := lattice.cross_streets(vertical).end_px(1) + 10.0
		var start := street.start_px(1)
		var lines := {street.road_lanes()[0]: start + street.road_start() * PX,
				street.road_lanes()[1]: start + street.road_end() * PX}
		for lane: int in lines:
			var at := _at(vertical, start + (lane + 0.5) * PX, along)
			t.check(lattice.curb_beside(at).is_equal_approx(_at(vertical, lines[lane], along)),
					"%s: lane %d's curb is on its own side: %s" % [_name(lattice, street), lane, lattice.curb_beside(at)])
			t.check(lattice.street_middle_beside(at).is_equal_approx(_at(vertical, street.middle_px(1), along)),
					"%s: lane %d's middle is the street's: %s" % [_name(lattice, street), lane, lattice.street_middle_beside(at)])
		for off: Vector2 in [_at(vertical, start + 0.5 * PX, along), _at(vertical, street.end_px(1) + 10.0, along),
				lattice.box_middle(Vector2i.ONE) * PX]:
			t.check(lattice.curb_beside(off) == off and lattice.street_middle_beside(off) == off,
					"%s: %s, on no one street's road, is kept" % [_name(lattice, street), off])

## **A lane as a strip across its street**, each written out in px from the street's low edge: on a road two
## tiles wide a car's lanes are 32 wide, their lines 16 from their curbs, and on one three wide 48 and 24. A
## sidewalk's lanes are a tile each on both, the inner one the one against the curb, and the middle tile of a
## road of three names no lane.
func _test_a_lane_is_its_line_its_band_and_its_curb(t: TestRunner) -> void:
	var six := {0: [16.0, Vector2(0, 32), 1.0, false], 1: [48.0, Vector2(32, 64), 1.0, true],
			2: [80.0, Vector2(64, 96), -1.0, false], 3: [112.0, Vector2(96, 128), 1.0, false],
			4: [144.0, Vector2(128, 160), -1.0, true], 5: [176.0, Vector2(160, 192), -1.0, false]}
	var seven := {0: six[0], 1: six[1],
			2: [88.0, Vector2(64, 112), -1.0, false], 4: [136.0, Vector2(112, 160), 1.0, false],
			5: [176.0, Vector2(160, 192), -1.0, true], 6: [208.0, Vector2(192, 224), -1.0, false]}
	for pair: Array in [[Lattices.square_tiles().up(), six], [Lattices.square_tiles().across(), six], [_odd().up(), seven],
			[_odd().across(), six]]:
		var street: StreetSection = pair[0]
		var lanes: Dictionary = pair[1]
		for tile in street.width():
			var lane := street.lane(tile)
			if not lanes.has(tile):
				t.check(lane == null, "tile %d of a street of %d names no lane" % [tile, street.width()])
				continue
			var expected: Array = lanes[tile]
			t.check(lane.tile() == tile and lane.line() == expected[0] and lane.band() == expected[1]
					and lane.curb_side() == expected[2] and lane.is_inner() == expected[3]
					and lane.is_road() == (tile in street.road_lanes()),
					"lane %d of a street of %d runs down %.0f in %s, its curb on the %s side"
					% [tile, street.width(), lane.line(), lane.band(), "low" if lane.curb_side() < 0.0 else "high"])
			var band: Vector2 = expected[1]
			t.check(lane.holds(band.x) and lane.holds(band.y - 1.0) and not lane.holds(band.x - 1.0)
					and not lane.holds(band.y), "and holds what stands in that band and nothing beside it")

## **Where a walker and a car go down the second street of each direction** (`CrowdLanes`), written out: a car on
## its lane's line, a walker 8px off its sidewalk lane's toward the curb on the inner lane and toward the building
## fronts on the outer one, and on a precinct's paving down the middle of every tile across.
func _test_where_a_walker_and_a_car_go_down_a_lane(t: TestRunner) -> void:
	var odd := _odd()
	var up := odd.up()
	var across := odd.across()
	# The second street up starts at 15 tiles, 480px; the second across at 14, 448px.
	t.check(CrowdLanes.lane_centre(up, 1, 2) == 568.0 and CrowdLanes.lane_centre(up, 1, 4) == 616.0,
			"a car goes 24px from its curb on a road three wide")
	t.check(CrowdLanes.lane_centre(across, 1, 2) == 528.0 and CrowdLanes.lane_centre(across, 1, 3) == 560.0,
			"and 16px from it on one two wide")
	var walked := {up: {0: 488.0, 1: 536.0, 5: 648.0, 6: 696.0}, across: {0: 456.0, 1: 504.0, 4: 584.0, 5: 632.0}}
	for street: StreetSection in walked:
		var lanes: Dictionary = walked[street]
		for lane: int in lanes:
			t.check(CrowdLanes.walker_lane_centre(street, 1, lane, street.sidewalk_lanes()) == lanes[lane],
					"a walker in lane %d of a street of %d goes down %.0f" % [lane, street.width(), lanes[lane]])
	var paving: Array[float] = []
	for lane in up.every_lane():
		paving.append(CrowdLanes.walker_lane_centre(up, 1, lane, up.every_lane()))
	t.check(paving == ([496.0, 528.0, 560.0, 592.0, 624.0, 656.0, 688.0] as Array[float]),
			"on a precinct's paving a walker goes down the middle of each tile: %s" % [paving])

## **A street of each direction on the widths the player chose, across it**, every number worked out by hand from the
## widths: up the screen 80, 128 and 80 px in tiles of 40 40, 44 40 44 and 40 40, across it 72, 96 and 72 in tiles of
## 36 36, 48 48 and 36 36. A car's lane is half the road, its line the middle of that half: 32 px from its curb on
## one and 24 on the other.
func _test_the_players_streets_in_px(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var up := lattice.up()
	var across := lattice.across()
	var edges: Array[float] = []
	for offset in up.width() + 1:
		edges.append(up.px_of(offset))
	t.check(edges == ([0.0, 40.0, 80.0, 124.0, 164.0, 208.0, 248.0, 288.0] as Array[float]),
			"the tiles of a street up share out its bands: %s" % [edges])
	edges.clear()
	for offset in across.width() + 1:
		edges.append(across.px_of(offset))
	t.check(edges == ([0.0, 36.0, 72.0, 120.0, 168.0, 204.0, 240.0] as Array[float]),
			"and those of one across: %s" % [edges])
	t.check(up.width_px() == 288.0 and up.road_px() == 128.0 and up.sidewalk_px() == 80.0
			and up.far_lane_px() == 40.0 and up.frontage_tile_px() == 40.0,
			"a street up is 288 wide, its road 128, its sidewalk 80 and its lanes 40 apart")
	t.check(across.width_px() == 240.0 and across.road_px() == 96.0 and across.sidewalk_px() == 72.0
			and across.far_lane_px() == 36.0 and across.frontage_tile_px() == 36.0,
			"one across is 240, 96, 72 and 36")
	t.check(up.sidewalk_middle_px(1) == 40.0 and up.sidewalk_middle_px(5) == 248.0
			and across.sidewalk_middle_px(1) == 36.0 and across.sidewalk_middle_px(4) == 204.0,
			"a sidewalk's middle is half of it from its street's edge")
	var lanes := {up: {0: [20.0, Vector2(0, 40)], 1: [60.0, Vector2(40, 80)], 2: [112.0, Vector2(80, 144)],
			4: [176.0, Vector2(144, 208)], 5: [228.0, Vector2(208, 248)], 6: [268.0, Vector2(248, 288)]},
			across: {0: [18.0, Vector2(0, 36)], 1: [54.0, Vector2(36, 72)], 2: [96.0, Vector2(72, 120)],
			3: [144.0, Vector2(120, 168)], 4: [186.0, Vector2(168, 204)], 5: [222.0, Vector2(204, 240)]}}
	for street: StreetSection in lanes:
		var expected: Dictionary = lanes[street]
		for tile in street.width():
			var lane := street.lane(tile)
			if not expected.has(tile):
				t.check(lane == null, "the middle tile of a road of three names no lane")
				continue
			var line_and_band: Array = expected[tile]
			t.check(lane.line() == line_and_band[0] and lane.band() == line_and_band[1],
					"lane %d of a street %.0f px wide runs down %.0f in %s" % [tile, street.width_px(), lane.line(), lane.band()])

## **Where a walker and a car go down the second of them**, from 608 px on a street up and 560 on one across: a car on
## its lane's line, and a walker 8 px off the middle of a lane 40 or 36 px wide.
func _test_where_a_walker_and_a_car_go_down_the_players_streets(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var driven := {lattice.up(): {2: 720.0, 4: 784.0}, lattice.across(): {2: 656.0, 3: 704.0}}
	var walked := {lattice.up(): {0: 620.0, 1: 676.0, 5: 828.0, 6: 884.0}, lattice.across(): {0: 570.0, 1: 622.0, 4: 738.0, 5: 790.0}}
	for street: StreetSection in driven:
		var roads: Dictionary = driven[street]
		for lane: int in roads:
			t.check(CrowdLanes.lane_centre(street, 1, lane) == roads[lane], "a car in lane %d goes down %.0f" % [lane, roads[lane]])
		var sidewalks: Dictionary = walked[street]
		for lane: int in sidewalks:
			t.check(CrowdLanes.walker_lane_centre(street, 1, lane, street.sidewalk_lanes()) == sidewalks[lane],
					"and a walker in lane %d goes down %.0f" % [lane, sidewalks[lane]])

## **Where those streets lie along the map**: a period up is seven tiles of street and ten of block, 608 px, and one
## across 560, and a block's tiles stay 32 px square.
func _test_where_the_players_streets_lie_on_the_map(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	t.check(lattice.up().period_px() == 608.0 and lattice.across().period_px() == 560.0,
			"a street and a block are 608 px along a street across and 560 along one up")
	t.check(lattice.up().start_px(2) == 1216.0 and lattice.up().end_px(2) == 1504.0
			and lattice.up().middle_px(2) == 1360.0, "the third street up starts at 1216, ends at 1504 and has its middle at 1360")
	var grid := lattice.grid()
	t.check(lattice.map_tiles() == Vector2i(194, 182) and grid.start_of(lattice.map_tiles()) == Vector2(6976, 6400),
			"the map is 194 by 182 tiles, 6976 by 6400 px")
	t.check(grid.rect_of(lattice.box_rect(Vector2i.ONE)) == Rect2(608, 560, 288, 240),
			"a junction box is 288 by 240 px: %s" % grid.rect_of(lattice.box_rect(Vector2i.ONE)))
	t.check(grid.rect_of(lattice.block_rect(Vector2i.ONE)) == Rect2(896, 800, 320, 320),
			"and a block 320 px a side: %s" % grid.rect_of(lattice.block_rect(Vector2i.ONE)))
	# 608 + 123 is the last px of the street's third tile, the road's first, and 608 + 124 the first of its fourth.
	t.check(grid.tile_at(Vector2(731, 800)) == Vector2i(19, 22) and grid.tile_at(Vector2(732, 832)) == Vector2i(20, 23),
			"a tile across a street is as wide as its band makes it, and 32 px along it")

## **A point of each lane of the road goes to its own curb and to the street's middle**, on those streets: the second
## street up starts at 608, with its curbs at 688 and 816 and its middle at 752; the second across at 560, with them at
## 632 and 728 and it at 680.
func _test_a_point_across_the_players_streets(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	for row: Array in [[true, 690.0, 688.0, 752.0], [true, 751.0, 688.0, 752.0], [true, 753.0, 816.0, 752.0],
			[true, 815.0, 816.0, 752.0], [false, 634.0, 632.0, 680.0], [false, 681.0, 728.0, 680.0]]:
		var along := 850.0 if row[0] else 950.0
		var at := _at(row[0], row[1], along)
		t.check(lattice.curb_beside(at) == _at(row[0], row[2], along)
				and lattice.street_middle_beside(at) == _at(row[0], row[3], along),
				"%s goes to its curb %s and its street's middle %s" % [at, lattice.curb_beside(at), lattice.street_middle_beside(at)])

## What a promise on whatever street it is kept is measured on: the two bounds that differ by direction, each by the
## name of the one that binds.
func _test_which_of_the_players_streets_binds(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	t.check(lattice.widest_street_px() == 288.0, "the widest street is the one up")
	t.check(lattice.narrowest_sidewalk_px() == 72.0 and lattice.widest_sidewalk_px() == 80.0,
			"the narrowest sidewalk is the one across and the widest the one up")
	t.check(lattice.widest_road_px() == 128.0, "the widest road is the one up")
	t.check(lattice.nearest_far_lane_px() == 36.0, "two lanes of a sidewalk are nearest on a street across")
	t.check(lattice.longest_period_px() == 608.0, "the longest period is the wider street's")

## **The road somebody stands on is her street's, and in a junction box the wider of its two**: on the fourth
## street up, seven tiles of street and ten of block to a period, and the fourth across, six and ten.
func _test_the_road_a_tile_stands_on(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	t.check(lattice.road_px_at(Vector2i(51 + 3, 48 + 11)) == 128.0, "in a street up, between two junctions: its 128")
	t.check(lattice.road_px_at(Vector2i(51 + 12, 48 + 2)) == 96.0, "in one across: its 96")
	t.check(lattice.road_px_at(Vector2i(51 + 3, 48 + 2)) == 128.0, "in the box of the two: the wider's 128")
	t.check(lattice.road_px_at(Vector2i(51 + 12, 48 + 11)) == 0.0, "and in a block: no road")

## **A band whose tiles would be under 32 px or 56 and over is refused, and says why**; the widths the game and the
## fixtures stand on are not. 56 is twice her body's 28 px. **A width under zero is one of them**.
func _test_a_width_its_tiles_cannot_carry_is_refused(t: TestRunner) -> void:
	for fine: Vector2i in [Vector2i(64, 2), Vector2i(72, 2), Vector2i(80, 2), Vector2i(96, 2), Vector2i(128, 3),
			Vector2i(110, 2), Vector2i(32, 1), Vector2i(288, 9)]:
		t.check(StreetSection.refusal_of(fine.x, fine.y).is_empty(),
				"%d px in %d tiles is taken: '%s'" % [fine.x, fine.y, StreetSection.refusal_of(fine.x, fine.y)])
	for refused: Array in [[Vector2i(62, 2), "31 px"], [Vector2i(112, 2), "56 px"], [Vector2i(128, 2), "64 px"],
			[Vector2i(128, 5), "28 px"], [Vector2i(56, 1), "56 px"], [Vector2i(73, 2), "73 px"]]:
		var band: Vector2i = refused[0]
		var why := StreetSection.refusal_of(band.x, band.y)
		t.check(why.contains(String(refused[1])), "%d px in %d tiles is refused and says so: '%s'" % [band.x, band.y, why])
	var under := StreetSection.refusal_of(-72, 2)
	t.check(under.contains("-72 px in 2 tiles"), "a width of -72 px is refused as what it is: '%s'" % under)

static func _at(vertical: bool, across: float, along: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _test_the_grid_the_streets_lay(t: TestRunner) -> void:
	var odd := _odd()
	var grid := odd.grid()
	var up := odd.up()
	var period_px := up.period_px()
	t.check(period_px == float(up.period()) * PX and up.px_of(3) == 3.0 * PX,
			"every tile of a street is a tile of the grid: a period of %d tiles is %.0f px" % [up.period(), period_px])
	t.check(grid.columns().start_of(up.period() + 2) == period_px + 2.0 * PX
			and grid.rows().start_of(odd.across().period()) == odd.across().period_px(),
			"the grid's columns are the up street's axis and its rows the across street's")
	t.check(up.coordinate_at(period_px + 2.5 * PX) == up.period() + 2
			and up.into_px(period_px + 2.5 * PX) == 2.5 * PX,
			"a place past the first street lies in its coordinate, and into its street by what is left of the period")
	t.check(grid.tile_at(Vector2(period_px + 2.5 * PX, 0.5 * PX)) == Vector2i(up.period() + 2, 0),
			"the grid names the tile of a place")

func _test_the_street_that_binds(t: TestRunner) -> void:
	var odd := _odd()
	t.check(odd.widest_street() == 7 and odd.widest_street_px() == 7.0 * PX, "the widest street is the one up")
	t.check(odd.longest_period_px() == 15.0 * PX, "the longest period is the wider street's")

## A lattice on blocks of twelve with sidewalks of one: nothing here knows the game's numbers.
func _test_the_block_and_the_sidewalk_are_numbers_too(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(12, 1)
	t.check(lattice.block_size() == Vector2i(12, 12) and lattice.sidewalk() == 1, "a block of twelve and a sidewalk of one")
	t.check(lattice.up().road() == 5 and lattice.across().road() == 4, "the roads take what the sidewalks leave")
	t.check(lattice.up().period() == 19 and lattice.across().period() == 18, "the periods follow the block")
	t.check(lattice.block_rect(Vector2i.ONE) == Rect2i(26, 24, 12, 12),
			"block (1, 1) lies past two of each: %s" % lattice.block_rect(Vector2i.ONE))

## A block of 10 by 13 tiles of 28 by 48 px on the player's streets: 280 px wide and 624 deep, each asked of the direction
## it lies between, and a street running up is as long as the block beside it is deep.
func _test_a_block_and_its_tiles_have_a_width_and_a_depth(t: TestRunner) -> void:
	var lattice := Lattices.asked_for({"block": "10x13", "tile": "28x48"})
	t.check(lattice.block_size() == Vector2i(10, 13) and lattice.up().block() == 10 and lattice.across().block() == 13,
			"the width is the streets up's and the depth the streets across's")
	t.check(lattice.up().period_px() == 288.0 + 280.0 and lattice.across().period_px() == 240.0 + 624.0,
			"the periods in px are %.0f and %.0f" % [lattice.up().period_px(), lattice.across().period_px()])
	t.check(lattice.grid().rect_of(lattice.block_rect(Vector2i(1, 1))).size == Vector2(280.0, 624.0),
			"and a block covers that much ground")
	t.check(lattice.street_rect(Vector2i(1, 1), false).size == Vector2i(7, 13)
			and lattice.street_rect(Vector2i(1, 1), true).size == Vector2i(10, 6),
			"a street running up is thirteen tiles long and one running across ten")
