extends RefCounted
## `ArchwayTintEnd`, the trial of inbox #2690: where the yellow curb ends on the street a route to a
## courtyard turns off from, on a hand-drawn map of streets (`StreetMap`) with one or two courts
## carved into its blocks and the routes written out tile by tile. Pure geometry over the map's
## streets, cells and archways, so no city and no tree: that a day's tree asks it, and that the ground
## is drawn by the answer, is `test_routes_kerb_tint.gd`'s.

## The block of the court every case has, whose archway opens north onto its street.
const BLOCK := Vector2i(3, 3)
## The block across that street, whose court, where a case carves one, opens south onto it.
const ACROSS := Vector2i(3, 2)
## How deep an archway is cut into its block, and how wide a court is, in tiles.
const ARCHWAY_DEPTH := 2
const COURT := 3

func run(t: TestRunner) -> void:
	_test_the_yellow_ends_at_the_far_jamb_from_the_end_the_route_leaves_by(t)
	_test_a_route_that_runs_on_keeps_the_street_whole(t)
	_test_a_route_that_stops_short_of_the_jamb_changes_nothing(t)
	_test_routes_from_both_ends_keep_the_street_whole(t)
	_test_two_courts_on_one_street_reach_to_the_farther_archway(t)
	_test_a_route_passing_an_archway_in_an_end_cell_keeps_the_street_whole(t)
	_test_a_route_from_other_ground_than_an_archway_cuts_nothing(t)

## The archway of `BLOCK`'s court, one tile wide in the middle of the block's north side.
static func _archway(map: CityMap) -> Rect2i:
	var block := map.lattice().block_rect(BLOCK)
	return Rect2i(block.position.x + block.size.x / 2, block.position.y, 1, ARCHWAY_DEPTH)

## The archway of `ACROSS`'s court, two tiles east of the other and opening south.
static func _archway_across(map: CityMap) -> Rect2i:
	var block := map.lattice().block_rect(ACROSS)
	return Rect2i(_archway(map).position.x + 2, block.end.y - ARCHWAY_DEPTH, 1, ARCHWAY_DEPTH)

static func _street(map: CityMap) -> StreetNetwork.Segment:
	return map.street_network().beside_block(BLOCK, StreetNetwork.Side.NORTH)

## The full streets with the court of `BLOCK`, and with the court of `ACROSS` where `both`.
static func _map(both := false) -> CityMap:
	var map := StreetMap.full()
	_carve(map, BLOCK, _archway(map), true)
	if both:
		_carve(map, ACROSS, _archway_across(map), false)
	return map

static func _carve(map: CityMap, block: Vector2i, archway: Rect2i, court_below: bool) -> void:
	var from_y := archway.end.y if court_below else archway.position.y - COURT
	var court := Rect2i(archway.position.x - COURT / 2, from_y, COURT, COURT)
	var layout := BlockLayout.new()
	layout.carve_open_ground(court)
	layout.carve_passage(archway)
	map.carve_block(block, layout)
	map.fill_rect(court, GameEnums.TileType.COURTYARD)
	map.fill_rect(archway, GameEnums.TileType.ALLEY)

## The cells under `tiles`, each once, as a route holds them.
static func _route(map: CityMap, tiles: Array[Vector2i]) -> Array:
	var cells: Array = []
	for tile in tiles:
		var cell := map.route_cells().cell_of(tile)
		if cells.is_empty() or cells.back() != cell:
			cells.append(cell)
	return cells

## The tiles of row `y` from column `from` to column `to`, both included, in the order walked.
static func _along(y: int, from: int, to: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var step := 1 if to >= from else -1
	for x in range(from, to + step, step):
		found.append(Vector2i(x, y))
	return found

## The route out of `archway` onto the sidewalk beside its block, along it to the junction at the
## street's west end where `west` and its east end where not, and into that box.
static func _way_out(map: CityMap, archway: Rect2i, west: bool, across := false) -> Array:
	var rect := _street(map).tile_rect()
	var sidewalk := rect.position.y if across else rect.end.y - 1
	var door := archway.end.y - 1 if across else archway.position.y
	var box := rect.position.x - 1 if west else rect.end.x
	var tiles: Array[Vector2i] = [Vector2i(archway.position.x, door)]
	tiles.append_array(_along(sidewalk, archway.position.x, box))
	return _route(map, tiles)

## A route walking the whole of one sidewalk of the street, box to box.
static func _passing(map: CityMap, sidewalk: int) -> Array:
	var rect := _street(map).tile_rect()
	return _route(map, _along(sidewalk, rect.position.x - 1, rect.end.x))

## `ArchwayTintEnd` of `routes`, with every cell past a route's first run through, as a tree says.
static func _ends(map: CityMap, routes: Array[Array]) -> ArchwayTintEnd:
	var run_through: Array[Vector2i] = []
	for route in routes:
		for i in range(1, route.size()):
			run_through.append(route[i])
	return ArchwayTintEnd.of(map, routes, run_through)

## The columns of the street left plain, asked of both its sidewalks, which have to agree.
func _plain_columns(t: TestRunner, map: CityMap, ends: ArchwayTintEnd) -> Array[int]:
	var street := _street(map)
	var rect := street.tile_rect()
	var found: Array[int] = []
	for x in range(rect.position.x, rect.end.x):
		var south := ends.leaves_plain(street, Vector2i(x, rect.end.y - 1))
		t.check(ends.leaves_plain(street, Vector2i(x, rect.position.y)) == south,
				"both sidewalks answer alike at column %d" % x)
		if south:
			found.append(x)
	return found

static func _columns(from: int, past: int) -> Array[int]:
	var found: Array[int] = []
	for x in range(from, past):
		found.append(x)
	return found

func _test_the_yellow_ends_at_the_far_jamb_from_the_end_the_route_leaves_by(t: TestRunner) -> void:
	var map := _map()
	var archway := _archway(map)
	var rect := _street(map).tile_rect()

	var west := _plain_columns(t, map, _ends(map, [_way_out(map, archway, true)]))
	t.check(west == _columns(archway.end.x, rect.end.x),
			"a route leaving west leaves plain what lies east of the archway's far jamb (%s)" % [west])
	t.check(not archway.position.x in west, "the opening itself has yellow before it")

	var east := _plain_columns(t, map, _ends(map, [_way_out(map, archway, false)]))
	t.check(east == _columns(rect.position.x, archway.position.x),
			"and one leaving east what lies west of its far jamb (%s)" % [east])

func _test_a_route_that_runs_on_keeps_the_street_whole(t: TestRunner) -> void:
	var map := _map()
	var rect := _street(map).tile_rect()
	var turning := _way_out(map, _archway(map), true)
	for sidewalk in [rect.end.y - 1, rect.position.y] as Array[int]:
		var plain := _plain_columns(t, map, _ends(map, [turning, _passing(map, sidewalk)]))
		t.check(plain.is_empty(),
				"a route walking row %d past the archway keeps the street whole (%s)" % [sidewalk, plain])
	# And the court's own route, where it goes past its archway the other way before it turns back.
	var archway := _archway(map)
	var there := _way_out(map, archway, false).slice(0, 4)
	there.append_array(_route(map, _along(rect.position.y, archway.position.x + 5, rect.position.x - 1)))
	var own := _plain_columns(t, map, _ends(map, [there]))
	t.check(own.is_empty(), "a route that itself walks past its archway keeps the street whole (%s)" % [own])

## Another route on the street that never gets past the jamb: it comes in at the west box and goes no
## farther than a tile short of the archway.
func _test_a_route_that_stops_short_of_the_jamb_changes_nothing(t: TestRunner) -> void:
	var map := _map()
	var archway := _archway(map)
	var rect := _street(map).tile_rect()
	var short := _route(map, _along(rect.position.y, rect.position.x - 1, archway.position.x - 2))
	var plain := _plain_columns(t, map, _ends(map, [_way_out(map, archway, true), short]))
	t.check(plain == _columns(archway.end.x, rect.end.x),
			"a route short of the archway does not stretch the yellow past it (%s)" % [plain])

func _test_routes_from_both_ends_keep_the_street_whole(t: TestRunner) -> void:
	var map := _map()
	var archway := _archway(map)
	var plain := _plain_columns(t, map,
			_ends(map, [_way_out(map, archway, true), _way_out(map, archway, false)]))
	t.check(plain.is_empty(), "routes leaving both ways need the whole street (%s)" % [plain])

func _test_two_courts_on_one_street_reach_to_the_farther_archway(t: TestRunner) -> void:
	var map := _map(true)
	var near := _archway(map)
	var far := _archway_across(map)
	var rect := _street(map).tile_rect()
	var plain := _plain_columns(t, map, _ends(map,
			[_way_out(map, near, true), _way_out(map, far, true, true)]))
	t.check(plain == _columns(far.end.x, rect.end.x),
			"the yellow runs to the farther of two archways (%s)" % [plain])

## An archway a tile in from a corner stands in the street's first or last cell, so the cell the
## court's route turns in by is also the only one past the jamb that a route walking the whole street
## has there: what the court's route is excused, the passing one walks.
func _test_a_route_passing_an_archway_in_an_end_cell_keeps_the_street_whole(t: TestRunner) -> void:
	var rect := _street(StreetMap.full()).tile_rect()
	var block := StreetMap.full().lattice().block_rect(BLOCK)
	for in_the_last_cell in [true, false] as Array[bool]:
		var x := rect.end.x - 2 if in_the_last_cell else rect.position.x + 1
		var archway := Rect2i(x, block.position.y, 1, ARCHWAY_DEPTH)
		var map := StreetMap.full()
		_carve(map, BLOCK, archway, true)
		var turning := _way_out(map, archway, in_the_last_cell)
		var beyond := _columns(archway.end.x, rect.end.x) if in_the_last_cell \
				else _columns(rect.position.x, archway.position.x)
		var alone := _plain_columns(t, map, _ends(map, [turning]))
		t.check(alone == beyond, "alone, the court's route cuts past the jamb at column %d (%s)" % [x, alone])
		for sidewalk in [rect.end.y - 1, rect.position.y] as Array[int]:
			var plain := _plain_columns(t, map, _ends(map, [turning, _passing(map, sidewalk)]))
			t.check(plain.is_empty(),
					"a route walking row %d past the archway at column %d keeps the street whole (%s)"
					% [sidewalk, x, plain])

## A route that begins off the streets anywhere else, here in another block, and joins this street
## partway along it: the street is left as it is, the court's own route or not.
func _test_a_route_from_other_ground_than_an_archway_cuts_nothing(t: TestRunner) -> void:
	var map := _map()
	var rect := _street(map).tile_rect()
	var above := map.lattice().block_rect(ACROSS)
	var x := above.position.x + 2
	var tiles: Array[Vector2i] = [Vector2i(x, above.end.y - 1)]
	tiles.append_array(_along(rect.position.y, x, rect.position.x - 1))
	var plain := _plain_columns(t, map, _ends(map, [_route(map, tiles)]))
	t.check(plain.is_empty(), "no archway, no cut (%s)" % [plain])
