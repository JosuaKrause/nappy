extends RefCounted
## `BodyStance`: how a body built at a point stands on its street (`of()`, `of_plan()`): where
## its center stands, which way it lies, the side a vehicle standing still shows, and each of
## its pieces (`pieces()`), which every reader of a body's layout (the walk's ground, the map's
## record, the route rig, a live body and its look) takes from it.
##
## Rows are the catalogue's own, built as they are (data), except check 4's, a bare row with a shape and no body. The map is a stand-in per street axis
## (`tests/east_west_street.gd` and the north-south twin below), so no city is generated and the
## street a body lies along is the one the test says. The expected values are read off the rows'
## declared parts, so a redrawn crash picture does not break the suite.

## A map that answers every tile as on a north-south street and on no east-west one: a spread or a
## wide scene runs across the screen, as the twin of `EastWestStreet`.
class NorthSouthStreet extends WorldMap:
	## Overrides WorldMap.corridor_offsets.
	func corridor_offsets(_tile: Vector2i) -> Vector2i:
		return Vector2i(0, -1)

## A map of the lattice's streets side by side, east-west when `north_south` is false and north-south
## when it is true, the corridor and pavement answers a city's streets give
## (`StreetLattice.offsets_at()`, `CityMap.pavement_inward()`) with no city generated.
class SidewalkStreets extends WorldMap:
	var _north_south := false
	var _lattice: StreetLattice

	func _init(north_south: bool, lattice := Lattices.game()) -> void:
		_north_south = north_south
		_lattice = lattice

	## Overrides WorldMap.lattice.
	func lattice() -> StreetLattice:
		return _lattice

	## Overrides WorldMap.corridor_offsets.
	func corridor_offsets(tile: Vector2i) -> Vector2i:
		if _north_south:
			return Vector2i(lattice().up().offset_at(tile.x), -1)
		return Vector2i(-1, lattice().across().offset_at(tile.y))

	## Overrides WorldMap.pavement_inward.
	func pavement_inward(tile: Vector2i) -> Vector2i:
		var offsets := corridor_offsets(tile)
		var offset := maxi(offsets.x, offsets.y)
		var step := Vector2i.RIGHT if _north_south else Vector2i.DOWN
		var street := lattice().streets(_north_south)
		if offset < street.road_start():
			return -step
		if offset >= street.road_end():
			return step
		return Vector2i.ZERO

## A map that answers every tile's corridor offsets as the city's lattice does
## (`StreetSection.offset_at()` on each coordinate), so a tile lies on a north-south street, an
## east-west one, a junction or off the streets as the lattice says, with no city generated.
class Lattice extends WorldMap:
	## Overrides WorldMap.corridor_offsets.
	func corridor_offsets(tile: Vector2i) -> Vector2i:
		return Vector2i(Lattices.up().offset_at(tile.x), Lattices.across().offset_at(tile.y))

const EastWestStreet = preload("res://tests/east_west_street.gd")

const _AT := Vector2(336.0, 336.0)

func run(t: TestRunner) -> void:
	_test_the_crash_lies_across_a_north_south_street(t)
	_test_the_crash_lies_down_an_east_west_street(t)
	_test_a_row_that_spans_the_street_stands_at_its_kerb(t)
	_test_a_shape_with_no_body_has_no_pieces(t)
	_test_the_crash_leaves_the_lane_along_each_curb_open(t)
	_test_a_stood_point_is_stood_where_it_is(t)
	_test_a_stood_body_lays_its_pieces_out_where_its_build_point_does(t)
	_test_a_planned_body_stands_where_its_plan_was_placed(t)
	_test_a_body_stands_in_the_middle_of_the_band_of_the_street_it_is_on(t)
	_test_a_stance_lays_its_pieces_out_round_any_point(t)
	_test_only_a_car_that_drives_lies_along_its_heading(t)
	_test_where_a_body_stands_is_read_from_one_place(t)
	_test_a_kerbed_body_is_left_where_it_is_and_an_unpinned_one_is_centred(t)
	_test_a_parked_vehicle_stands_across_its_sidewalk(t)
	_test_a_body_shuts_the_lanes_beside_it_she_cannot_pass(t)
	_test_a_body_in_the_road_stands_on_its_lanes_line(t)
	_test_a_spread_rotates_with_the_street(t)
	_test_stationary_vehicles_face_their_street(t)
	_test_a_crash_is_solid_only_where_its_cars_are(t)
	_test_whoever_stands_by_the_crash_takes_the_tile_under_his_feet(t)

func _test_the_crash_lies_across_a_north_south_street(t: TestRunner) -> void:
	var map: WorldMap = NorthSouthStreet.new()
	var row := Shipped.rows().by_id("car_accident")
	var stance := BodyStance.of(map, row, _AT, Vector2.RIGHT)
	var pieces := stance.pieces()
	var parts: Array[BodyPiece] = row.body().pieces() + row.body().people_beside()
	t.check(row.body().pieces().size() == 2 and pieces.size() == parts.size() and pieces.size() > 2,
			"the crash is its two cars and whoever stands by them on a north-south street (%d)" % pieces.size())
	for k in mini(pieces.size(), parts.size()):
		t.check(pieces[k].center().is_equal_approx(stance.center() + parts[k].middle_on(true)),
				"piece %d stands where it does on that street" % k)
		t.check(pieces[k].ground_shape() == parts[k].shape_on(true) and pieces[k].axis() == Vector2.RIGHT,
				"piece %d covers its ground as seen there" % k)

func _test_the_crash_lies_down_an_east_west_street(t: TestRunner) -> void:
	var map: WorldMap = EastWestStreet.new()
	var row := Shipped.rows().by_id("car_accident")
	var stance := BodyStance.of(map, row, _AT, Vector2.RIGHT)
	var pieces := stance.pieces()
	var parts: Array[BodyPiece] = row.body().pieces() + row.body().people_beside()
	t.check(row.body().pieces().size() == 2 and pieces.size() == parts.size() and pieces.size() > 2,
			"the crash is its two cars and whoever stands by them on a east-west street (%d)" % pieces.size())
	for k in mini(pieces.size(), parts.size()):
		t.check(pieces[k].center().is_equal_approx(stance.center() + parts[k].middle_on(false)),
				"piece %d stands where it does on that street" % k)
		t.check(pieces[k].ground_shape() == parts[k].shape_on(false) and pieces[k].axis() == Vector2.RIGHT,
				"piece %d covers its ground as seen there" % k)

## The crowd goes round what the record of standing bodies holds, which is read off the pieces' tiles.
func _test_whoever_stands_by_the_crash_takes_the_tile_under_his_feet(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("car_accident")
	for map: WorldMap in [NorthSouthStreet.new(), EastWestStreet.new()]:
		var pieces := BodyStance.of(map, row, _AT, Vector2.RIGHT).pieces()
		for piece: StandingPiece in pieces.slice(row.body().pieces().size()):
			t.check(piece.tiles().has(map.world_to_tile(piece.center())), "somebody at %s takes his own tile" % piece.center())

func _test_a_row_that_spans_the_street_stands_at_its_kerb(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("roadblock")
	var lane := _carriageway_point()
	t.check(lane != Vector2.INF, "there is a carriageway point whose kerb is elsewhere")
	if lane == Vector2.INF:
		return
	var pieces := BodyStance.of(WorldMap.open_ground(), row, lane, Vector2.RIGHT).pieces()
	t.check(pieces.size() == 1, "the roadblock is one piece (%d)" % pieces.size())
	if pieces.is_empty():
		return
	t.check(pieces[0].center().is_equal_approx(_in_from_the_kerb(lane)),
			"it stands on the kerb beside its lane")
	t.check(not pieces[0].center().is_equal_approx(lane), "and not where it was built")

## Where a row that stands at its kerb stands, built at `lane` on `_carriageway_point()`'s street running up the
## screen: on the kerb beside the lane, moved toward the road by half of what the road is wider than a sidewalk, which is
## nothing where the two are as wide.
func _in_from_the_kerb(lane: Vector2) -> Vector2:
	var curb := Lattices.game().curb_beside(lane)
	return curb + (lane - curb).normalized() * 0.5 * (Lattices.up().road_px() - Lattices.up().sidewalk_px())

## A point in a carriageway lane of a street running up the screen, which the kerb beside it moves, or `Vector2.INF`
## when there is none.
func _carriageway_point() -> Vector2:
	for tile_x in range(0, 60):
		var at := Lattices.px_at(Vector2(float(tile_x) + 0.5, 10.5))
		if not Lattices.game().curb_beside(at).is_equal_approx(at):
			return at
	return Vector2.INF

func _test_a_shape_with_no_body_has_no_pieces(t: TestRunner) -> void:
	var draft := EventDraft.new("", Lattices.game())
	draft.body(BodySpec.footprint(GroundShape.point(10.0)))
	var row := draft.build()
	t.check(not row.has_a_body(), "the row has a shape and no body")
	t.check(BodyStance.of(WorldMap.open_ground(), row, _AT, Vector2.RIGHT).pieces().is_empty(),
			"a row with no body answers no pieces")

## The cars take tiles of the road and whoever looks on one of his sidewalk, so on each sidewalk the lane along the curb
## stays open, which a body across the street would shut.
func _test_the_crash_leaves_the_lane_along_each_curb_open(t: TestRunner) -> void:
	var map := NorthSouthStreet.new()
	var row := Shipped.rows().by_id("car_accident")
	var stance := BodyStance.of(map, row, _AT, Vector2.RIGHT)
	var half_road := Lattices.game().streets(true).road_px() * 0.5
	var pieces := stance.pieces()
	var beside_the_road := 0
	for n in pieces.size():
		t.check(not pieces[n].tiles().is_empty(), "piece %d covers tiles" % n)
		for tile in pieces[n].tiles():
			var out := absf(TileGrid.even().middle_of(tile).x - stance.center().x)
			if n < row.body().pieces().size():
				t.check(out <= half_road, "tile %s, which a car covers, is on the road" % tile)
			t.check(out <= half_road or out > half_road + Tuning.TILE_SIZE, "tile %s leaves the lane along the curb open" % tile)
			beside_the_road += 1 if out > half_road else 0
	t.check(beside_the_road == 2, "somebody takes a tile of each sidewalk (%d)" % beside_the_road)
	var whole := row.ground_shape().tiles_under(TileGrid.even(), stance.center(), Vector2.RIGHT)
	for side: float in [-1.0, 1.0]:
		var lane := stance.center() + Vector2(side * (half_road + 0.5 * Tuning.TILE_SIZE), 0.0)
		t.check(whole.has(TileGrid.even().tile_at(lane)), "and a body across the street would shut that lane")

## The rows `EventDef.stands_on_its_band_middle()` holds for, whichever the catalogue has.
func _rows_on_the_band_middle() -> Array[EventDef]:
	var rows: Array[EventDef] = []
	for row in CatalogueRows.every():
		if row.stands_on_its_band_middle():
			rows.append(row)
	return rows

## **Standing a stood point gives the same point**, for each row that stands on its band's middle and each
## parked one, on both street axes, each of the street's six lanes and a point at the lane's middle and two off it:
## the middle lies on the line between the band's two lanes, and a second standing read the lane
## past that line and moved the point half a tile toward the other lane. A point not yet stood still
## moves to the middle.
func _test_a_stood_point_is_stood_where_it_is(t: TestRunner) -> void:
	var rows := _rows_on_the_band_middle()
	for row in CatalogueRows.every():
		if row.sidewalk_lane() == EventDef.Pavement.PARKED:
			rows.append(row)
	t.check(not rows.is_empty(), "there were rows to ask (%d)" % rows.size())
	var asked := 0
	var moved := 0
	var unstood := 0
	for north_south: bool in [false, true]:
		var map := SidewalkStreets.new(north_south)
		var across := Vector2.RIGHT if north_south else Vector2.DOWN
		for lane in Lattices.game().streets(north_south).width():
			var first := Lattices.game().streets(north_south).start_of(1)
			var tile := Vector2i(first + lane, Lattices.across().block_middle(1)) if north_south \
					else Vector2i(Lattices.up().block_middle(1), first + lane)
			for from_the_middle: float in [0.0, 5.0, -9.0]:
				var built := map.tile_to_world(tile) + across * from_the_middle
				for row in rows:
					var once := BodyStance.of(map, row, built, Vector2.RIGHT).center()
					var twice := BodyStance.of(map, row, once, Vector2.RIGHT).center()
					asked += 1
					if not twice.is_equal_approx(once):
						moved += 1
					if from_the_middle == 0.0 and map.pavement_inward(tile) != Vector2i.ZERO \
							and once.is_equal_approx(built):
						unstood += 1
	# The one row that stands at its kerb is stood where it is as well.
	var lane := _carriageway_point()
	var roadblock := Shipped.rows().by_id("roadblock")
	var kerb := BodyStance.of(WorldMap.open_ground(), roadblock, lane, Vector2.RIGHT).center()
	t.check(lane != Vector2.INF and kerb != lane
			and BodyStance.of(WorldMap.open_ground(), roadblock, kerb, Vector2.RIGHT).center() \
					.is_equal_approx(kerb),
			"the roadblock stood at its kerb is stood where it is")
	t.check(asked == (Lattices.up().width() + Lattices.across().width()) * 3 * rows.size() and moved == 0,
			"a stood point is stood where it is: %d of %d moved" % [moved, asked])
	# From each of the four sidewalk lanes of a street the body moves off the lane's middle it was
	# built at: the guard that the sweep above is not asking points that never move.
	t.check(unstood == 0, "a sidewalk point built at a lane's middle is moved (%d stayed)" % unstood)

## **A stance made from a point already stood lays its pieces out where its build point's
## does**: a stance is made from a build point and never from a stance, and where a caller holds
## only the point a body already stands at (a successor built where its predecessor stood,
## `successor_of()`; a rig's or a test's) it still gets the body built at `at`.
func _test_a_stood_body_lays_its_pieces_out_where_its_build_point_does(t: TestRunner) -> void:
	var asked := 0
	var differ := 0
	for north_south: bool in [false, true]:
		var map := SidewalkStreets.new(north_south)
		for lane in Lattices.game().streets(north_south).width():
			var first := Lattices.game().streets(north_south).start_of(1)
			var tile := Vector2i(first + lane, Lattices.across().block_middle(1)) if north_south \
					else Vector2i(Lattices.up().block_middle(1), first + lane)
			var built := map.tile_to_world(tile)
			for row in _rows_on_the_band_middle():
				var from_build := BodyStance.of(map, row, built, Vector2.RIGHT).pieces()
				var stood := BodyStance.of(map, row, built, Vector2.RIGHT).center()
				var from_stood := BodyStance.of(map, row, stood, Vector2.RIGHT).pieces()
				asked += 1
				var same := from_build.size() == from_stood.size()
				for k in mini(from_build.size(), from_stood.size()):
					same = same and from_build[k].center().is_equal_approx(from_stood[k].center())
				if not same:
					differ += 1
	t.check(asked > 0 and differ == 0,
			"a stood body's pieces are its build point's: %d of %d differ" % [differ, asked])

func _test_a_planned_body_stands_where_its_plan_was_placed(t: TestRunner) -> void:
	var map := SidewalkStreets.new(false)
	var at := map.tile_to_world(Vector2i(Lattices.up().block_middle(1), Lattices.across().start_of(1)))
	for id: String in ["market_stall", "roadblock", "car_accident"]:
		var row := Shipped.rows().by_id(id)
		var plan := EventPlan.new(row, at)
		var from_plan := BodyStance.of_plan(map, plan)
		var from_row := BodyStance.of(map, row, at, plan.faces())
		t.check(from_plan.center() == from_row.center(),
				"%s's planned body stands where its row stands a body built at the plan's point" % id)
		t.check(from_plan.lies_vertically() == from_row.lies_vertically()
				and _shows_its_side(from_plan) == _shows_its_side(from_row),
				"%s's planned body lies as one built at the plan's point and facing does" % id)

## **A stance lays the one body out wherever it is asked**: round its own center (`pieces()`),
## round the origin (what a live body's collision body and shadow are made from) and round a
## point a live body has moved to are the same pieces, shifted, along the same spine, on both
## street axes.
func _test_a_stance_lays_its_pieces_out_round_any_point(t: TestRunner) -> void:
	var elsewhere := Vector2(120.0, -40.0)
	var asked := 0
	var differ := 0
	for map: WorldMap in [NorthSouthStreet.new(), EastWestStreet.new()]:
		for id: String in ["car_accident", "market_stall", "moving_van"]:
			var stance := BodyStance.of(map, Shipped.rows().by_id(id), _AT,
					Vector2.RIGHT)
			var own := stance.pieces()
			var round_the_origin := stance.pieces_at(Vector2.ZERO, Vector2.RIGHT)
			var moved := stance.pieces_at(elsewhere, Vector2.RIGHT)
			t.check(round_the_origin.size() == own.size() and moved.size() == own.size(),
					"%s lays the same pieces out round any point (%d, %d, %d)"
					% [id, own.size(), round_the_origin.size(), moved.size()])
			for k in mini(own.size(), mini(round_the_origin.size(), moved.size())):
				asked += 1
				var shift := round_the_origin[k].center()
				var same := own[k].center().is_equal_approx(stance.center() + shift)
				same = same and moved[k].center().is_equal_approx(elsewhere + shift)
				same = same and own[k].axis() == round_the_origin[k].axis() \
						and own[k].axis() == moved[k].axis()
				if not same:
					differ += 1
			t.check(stance.round_the_origin().size() == own.size(),
					"%s keeps the same pieces round the origin as it lays out there (%d)"
					% [id, stance.round_the_origin().size()])
			for k in mini(own.size(), stance.round_the_origin().size()):
				t.check(stance.round_the_origin()[k].center().is_equal_approx(
						round_the_origin[k].center()) and stance.round_the_origin()[k].axis()
						== round_the_origin[k].axis(),
						"%s's kept piece %d is the one it lays out round the origin" % [id, k])
	t.check(asked > 0 and differ == 0,
			"pieces round any point are shifted copies: %d of %d differ" % [differ, asked])

## **Only a car that drives lies along the heading it is asked with**; every other row lies
## along its street whatever it heads, which is why a live body that does not drive never lays
## its pieces out again.
func _test_only_a_car_that_drives_lies_along_its_heading(t: TestRunner) -> void:
	var map := NorthSouthStreet.new()
	var drivers := 0
	var stood_still := 0
	for row in CatalogueRows.every():
		if row.body() == null or row.ground_shape() == null:
			continue
		var stance := BodyStance.of(map, row, _AT, Vector2.RIGHT)
		var along_up := stance.spine_along(Vector2.UP)
		var along_down := stance.spine_along(Vector2.DOWN)
		if row.drives():
			drivers += 1
			t.check(along_up.is_equal_approx(Vector2.UP)
					and along_down.is_equal_approx(Vector2.DOWN),
					"%s, a car that drives, lies along the heading it is asked with" % row.id())
			t.check(stance.spine_along(Vector2.ZERO).is_equal_approx(Vector2.RIGHT),
					"%s with no heading lies along the right" % row.id())
		else:
			stood_still += 1
			t.check(along_up == along_down,
					"%s lies along its street whatever it heads" % row.id())
	t.check(drivers > 0 and stood_still > 0,
			"there were cars that drive and rows that do not (%d, %d)" % [drivers, stood_still])

## **Where a body stands once built is `BodyStance.of()`'s one answer**, which a body
## moved after dawn (`EventInstance.move_to()`) takes as a new body does: on a pavement lane, a
## stationary solid row the pavement does not pin is stood on the middle of its band and a parked
## vehicle where one stands across its sidewalk; on a carriageway lane, a row that spans the street is stood on the kerb beside it; a mobile row, a
## pinned one or one with no body where it is put.
func _test_where_a_body_stands_is_read_from_one_place(t: TestRunner) -> void:
	var map := SidewalkStreets.new(false)
	var lane := Vector2i(Lattices.up().block_middle(1), Lattices.across().start_of(1))
	t.check(map.pavement_inward(lane) != Vector2i.ZERO, "the street has a pavement lane to stand a body on")
	var at := map.tile_to_world(lane)
	var solid_unpinned := 0
	for def in CatalogueRows.every():
		var stands := BodyStance.of(map, def, at, Vector2.RIGHT).center()
		var is_centred := def.stands_on_its_band_middle()
		if is_centred:
			solid_unpinned += 1
		var is_parked := def.sidewalk_lane() == EventDef.Pavement.PARKED
		t.check((stands != at) == (is_centred or is_parked),
				"%s stands %s" % [def.id(), "on the middle of its band, off its lane" if is_centred
				else "parked across its sidewalk" if is_parked else "where it is put"])
	t.check(solid_unpinned > 0, "the catalogue has a stationary solid row the pavement does not pin")
	var on_the_road := _carriageway_point()
	t.check(on_the_road != Vector2.INF, "the street has a carriageway lane beside a kerb")
	var at_the_kerb := 0
	var in_the_middle := 0
	for def in CatalogueRows.every():
		var stands := BodyStance.of(WorldMap.open_ground(), def, on_the_road, Vector2.RIGHT).center()
		var kerbed := def.stands_at_its_kerb()
		var mid_street := def.stands_mid_street()
		if kerbed:
			at_the_kerb += 1
		if mid_street:
			in_the_middle += 1
		var expected := on_the_road
		if kerbed:
			expected = _in_from_the_kerb(on_the_road)
		elif mid_street:
			expected = Lattices.game().street_middle_beside(on_the_road)
		t.check(stands.is_equal_approx(expected), "%s stands %s" % [def.id(), "on the kerb beside its lane" if kerbed
				else "on the middle of its street" if mid_street else "where it is put on the road"])
	t.check(at_the_kerb > 0, "the catalogue has a row that spans the street and stands at its kerb")
	t.check(in_the_middle > 0, "and a row that closes its street and stands on the middle of it")

## **The kerb exception must not silently regress.** `food_cart` is `pavement_side == AT_THE_KERB` on
## purpose, so a body stood on a kerb lane's pavement is left flush against the kerb where a body with any
## `pavement_side`, `construction`, is stood on the middle of the two-lane band. That it leaves her a lane is
## `tests/test_sidewalk_is_shut.gd`'s.
func _test_a_kerbed_body_is_left_where_it_is_and_an_unpinned_one_is_centred(t: TestRunner) -> void:
	var map := SidewalkStreets.new(true)
	# The kerb lane of a north-south street's near-start pavement pair — a sidewalk's width less one
	# is the tile whose road-side neighbour is the carriageway.
	var kerb_tile := Vector2i(Lattices.game().sidewalk() - 1, Lattices.across().width() + 3)

	var cart := Shipped.rows().by_id("food_cart")
	var pinned := BodyStance.of(map, cart, map.tile_to_world(kerb_tile), Vector2.RIGHT)
	t.check(pinned.center().is_equal_approx(map.tile_to_world(kerb_tile)),
			"'food_cart' (AT_THE_KERB) is left exactly where it was placed, not re-centred")

	# The exemption is meaningful, not a no-op: an ANY-`pavement_side` body sited on the very same
	# tile does get moved, onto the middle of the two-lane band — the line between this tile and the
	# one `pavement_inward()` answers for this lane, wherever the grid lays it.
	var barrier := Shipped.rows().by_id("construction")
	var centred := BodyStance.of(map, barrier, map.tile_to_world(kerb_tile), Vector2.RIGHT)
	var band_centre := Lattices.px_at(Vector2(kerb_tile) + Vector2(0.5, 0.5)
			+ Vector2(map.pavement_inward(kerb_tile)) * 0.5)
	t.check(centred.center().is_equal_approx(band_centre),
			"'construction' (pavement_side ANY) is re-centred onto the pavement band")

## **Where a parked vehicle stands across each sidewalk of each kind of street**, in px from its street's low edge,
## worked out by hand on streets of square tiles (sidewalks of 64, `Lattices.square_tiles()`) and the player's (80 on a street running up, 72 on one
## across): on a street up the middle of the sidewalk; on one across 6.5 free in front of it on the low sidewalk and 12.5
## on the high one, whichever vehicle stands there, so its middle is half its own width as seen before that. A plan reads the same place with no map (`EventPlan.body_at()`).
func _test_a_parked_vehicle_stands_across_its_sidewalk(t: TestRunner) -> void:
	# The lattice, the row, then the low and the high sidewalk of a street up, and of one across: the middle, or for a
	# vehicle the line its front side stands on.
	var by_hand: Array[Array] = [
		[Lattices.square_tiles(), "delivery_van", 32.0, 160.0, 57.5, 179.5],
		[Lattices.square_tiles(), "ice_cream_van", 32.0, 160.0, 57.5, 179.5],
		[Lattices.square_tiles(), "moving_van", 32.0, 160.0, 57.5, 179.5],
		[Lattices.square_tiles(), "night_raid", 32.0, 160.0, 57.5, 179.5],
		[Lattices.the_players_streets(), "delivery_van", 40.0, 248.0, 65.5, 227.5],
		[Lattices.the_players_streets(), "repair_van", 40.0, 248.0, 65.5, 227.5],
		[Lattices.the_players_streets(), "night_raid", 40.0, 248.0, 65.5, 227.5],
	]
	for case: Array in by_hand:
		var lattice: StreetLattice = case[0]
		var id: String = case[1]
		var row := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice).by_id(id)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			for high: bool in [false, true]:
				var want: float = case[2 + (2 if horizontal else 0) + (1 if high else 0)]
				var offset := segment.section().curb_lanes()[1 if high else 0]
				var first := segment.tile_rect().position
				var plan := EventPlan.new(row, map.tile_to_world(
						first + (Vector2i(3, offset) if horizontal else Vector2i(offset, 3))))
				if horizontal and plan.row().body().stands_on_its_ground():
					want -= VehicleFootprint.of(plan.row().body().vehicles()[0]).half_width(false)
				var stands := BodyStance.of_plan(map, plan).center()
				var name := "%s on the %s sidewalk of a street running %s (%.0fpx of sidewalk)" % [id,
						"high" if high else "low", "across" if horizontal else "up", segment.section().sidewalk_px()]
				t.close_to(SpanningStreets.across(map, segment, stands), want, name)
				t.check(plan.body_at().is_equal_approx(stands),
						"%s is read in the same place with no map (%s, %s)" % [name, plan.body_at(), stands])

## **The sidewalk lanes a body leaves her too narrow a strip on** (`lanes_beside_it_she_cannot_pass()`), as the tiles
## that name them, worked out by hand on streets of square tiles (`Lattices.square_tiles()`: sidewalks of 64, lanes' lines 16 and 48px into the low
## sidewalk and 144 and 176 into the street on the high one) and the player's (80 up the screen, lines 20 and 60, and 228
## and 268 on the high sidewalk of 288; 72 across it, lines 18 and 54, and 186 and 222 on the high sidewalk of 240), on
## the low and the high sidewalk of a street running up and of one running across:
##
## - **a parked delivery van.** On a street up it covers both lanes' lines, its own ground, and shuts none. On one
##   across the strip up the screen of it is behind it and the lane whose line is there is shut over its whole length,
##   five tiles for each of the three vehicles: the one along the houses on the low sidewalk, the one at the curb on
##   the high.
## - **the reversing lorry, 56px across, against the building.** It leaves 20px at its nose, toward the curb (26 or 27
##   on the player's), and the curb lane is shut: on the low sidewalk the strip is on the body's high side, on the high
##   sidewalk on its low side, so the two halves of the rule are each asked on both kinds of street.
## - **the man with a leaf blower, 22px, on the middle of the sidewalk.** He leaves 21px either side and shuts both
##   lanes; on the player's street up 29, which she passes, and none; on the player's street across 25, and both.
## - **the food cart at the curb**, which leaves her a lane on purpose: 34px, and none.
func _test_a_body_shuts_the_lanes_beside_it_she_cannot_pass(t: TestRunner) -> void:
	# The lattice, the row, then the lanes shut on the low and the high sidewalk of a street up and of one across, as
	# offsets across the street.
	var by_hand: Array[Array] = [
		[Lattices.square_tiles(), "delivery_van", [], [], [0], [4]],
		[Lattices.the_players_streets(), "delivery_van", [], [], [0], [4]],
		[Lattices.square_tiles(), "reversing_lorry", [1], [4], [1], [4]],
		[Lattices.the_players_streets(), "reversing_lorry", [1], [5], [1], [4]],
		[Lattices.square_tiles(), "leaf_blower", [0, 1], [4, 5], [0, 1], [4, 5]],
		[Lattices.the_players_streets(), "leaf_blower", [], [], [0, 1], [4, 5]],
		[Lattices.the_players_streets(), "food_cart", [], [], [], []],
	]
	for case: Array in by_hand:
		var lattice: StreetLattice = case[0]
		var id: String = case[1]
		var row := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice).by_id(id)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			for high: bool in [false, true]:
				var offset := segment.section().curb_lanes()[1 if high else 0]
				var first := segment.tile_rect().position
				var tile := first + (Vector2i(3, offset) if horizontal else Vector2i(offset, 3))
				var shut := BodyStance.of(map, row, map.tile_to_world(tile), Vector2.RIGHT if horizontal else Vector2.DOWN) \
						.lanes_beside_it_she_cannot_pass()
				var want: Array[Vector2i] = []
				for lane: int in case[2 + (2 if horizontal else 0) + (1 if high else 0)]:
					for along: int in range(1, 6) if row.body().stands_on_its_ground() else [3]:
						want.append(Vector2i(first.x + along, first.y + lane) if horizontal else Vector2i(first.x + lane, first.y + along))
				shut.sort()
				want.sort()
				t.check(shut == want, "%s on the %s sidewalk of a street running %s (%.0fpx of sidewalk) shuts %s: %s"
						% [id, "high" if high else "low", "across" if horizontal else "up", segment.section().sidewalk_px(),
						want, shut])

## **A body that stands in a lane of the road stands on the lane's line** (`StreetLane.line()`): on the player's street
## running up, 32px from its curb, where the tile it is put on has its middle 22px from it; on one running across, on the
## tile's own middle, 24px; and on the middle tile of a road three wide, which names no lane, where it is put.
func _test_a_body_in_the_road_stands_on_its_lanes_line(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var row := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice).by_id("lane_crater")
	var map := SpanningStreets.map_of(lattice)
	# Whether the street runs across, the tile across it, and the px from the street's low edge.
	for case: Array in [[false, 2, 112.0], [false, 3, 144.0], [false, 4, 176.0], [true, 2, 96.0], [true, 3, 144.0]]:
		var horizontal: bool = case[0]
		var offset: int = case[1]
		var want: float = case[2]
		var segment := SpanningStreets.street_of(lattice, horizontal)
		var tile := segment.tile_rect().position + (Vector2i(3, offset) if horizontal else Vector2i(offset, 3))
		var stands := BodyStance.of(map, row, map.tile_to_world(tile), Vector2.RIGHT).center()
		t.close_to(SpanningStreets.across(map, segment, stands), want,
				"a crater in the road's tile %d of a street running %s" % [offset, "across" if horizontal else "up"])

## **A spread's rotation is a property of the street it stands on.** Playtest 13 and 19 both report
## it from play: *"they're always horizontal even when they should be vertical."* A tile whose `x`
## sits inside a corridor band and whose `y` does not is on a north-south street, where the default
## lay (along local X) already blocks the traffic; a tile whose `y` is inside a band and `x` is not
## is on an east-west street, where the spread has to rotate onto local Y to block anything at all.
## The lattice stand-in answers each tile as the city's streets do, which is arithmetic over
## `Tuning`'s constants alone.
func _test_a_spread_rotates_with_the_street(t: TestRunner) -> void:
	var map := Lattice.new()

	var ns_tile := Vector2i(Lattices.up().width() / 2, Lattices.across().width() + 3)
	t.check(Lattices.up().offset_at(ns_tile.x) >= 0 and Lattices.across().offset_at(ns_tile.y) < 0,
			"tile %s sits on a north-south street" % ns_tile)
	t.check(not _runs_vertically_at(map, map.tile_to_world(ns_tile)),
			"a north-south street keeps the spread's default lay along local X")

	var ew_tile := Vector2i(Lattices.up().width() + 3, Lattices.across().width() / 2)
	t.check(Lattices.across().offset_at(ew_tile.y) >= 0 and Lattices.up().offset_at(ew_tile.x) < 0,
			"tile %s sits on an east-west street" % ew_tile)
	t.check(_runs_vertically_at(map, map.tile_to_world(ew_tile)),
			"an east-west street rotates the spread onto local Y")

	# A junction belongs to both corridors at once, and ground off any corridor belongs to
	# neither — neither has one street to lie across, so both keep the default lay.
	var junction_tile := Vector2i(Lattices.up().width() / 2, Lattices.across().width() / 2)
	t.check(Lattices.up().offset_at(junction_tile.x) >= 0
			and Lattices.across().offset_at(junction_tile.y) >= 0,
			"tile %s is a junction, on both corridors at once" % junction_tile)
	t.check(not _runs_vertically_at(map, map.tile_to_world(junction_tile)),
			"a junction has no single street to be wrong about")

	var block_tile := Vector2i(Lattices.up().width() + 3, Lattices.across().width() + 3)
	t.check(Lattices.up().offset_at(block_tile.x) < 0 and Lattices.across().offset_at(block_tile.y) < 0,
			"tile %s is off any corridor — a square, a park, a courtyard" % block_tile)
	t.check(not _runs_vertically_at(map, map.tile_to_world(block_tile)),
			"ground that was never a street keeps the default lay too")

	t.check(not _runs_vertically_at(WorldMap.open_ground(), Vector2.ZERO),
			"a data-level rig on open ground gets the unrotated default")

## Whether a spread row set up at `at` on `map` lies down the screen (`BodyStance.lies_vertically()`,
## which a live event's looks draw and lay their slices by), decided once from the street it stands on.
func _runs_vertically_at(map: WorldMap, at: Vector2) -> bool:
	return BodyStance.of(map, Shipped.rows().by_id("construction"), at,
			Vector2.RIGHT) \
			.lies_vertically()

## How the row `id` stands on `map` when it is built at `at` facing right.
func _stance_of(id: String, map: WorldMap, at: Vector2) -> BodyStance:
	return BodyStance.of(map, Shipped.rows().by_id(id), at, Vector2.RIGHT)

## Stationary seal vehicles use the street axis even though their default facing is right. The van
## faces along it and the burnt car lies across it.
func _test_stationary_vehicles_face_their_street(t: TestRunner) -> void:
	var map := Lattice.new()
	var ns_tile := Vector2i(Lattices.up().width() / 2, Lattices.across().width() + 3)
	var ew_tile := Vector2i(Lattices.up().width() + 3, Lattices.across().width() / 2)
	t.check(not _shows_its_side(_stance_of("moving_van", map, map.tile_to_world(ns_tile))),
			"a moving van on a north-south street uses its end view")
	t.check(_shows_its_side(_stance_of("moving_van", map, map.tile_to_world(ew_tile))),
			"a moving van on an east-west street uses its side view")
	t.check(_shows_its_side(_stance_of("burnt_out_car", map, map.tile_to_world(ns_tile))),
			"a burnt car across a north-south street uses its side view")
	t.check(not _shows_its_side(_stance_of("burnt_out_car", map, map.tile_to_world(ew_tile))),
			"a burnt car across an east-west street uses its end view")
	t.check(_shows_its_side(_stance_of("moving_van", WorldMap.open_ground(), Vector2.ZERO)),
			"off-street or data-level placement follows the vehicle's own default facing")

## **A crash is solid only where the cars are.** *(2026-09-12: "a car crash right now has a full
## bounding box even though there are gaps in the sprite. the bounding box should only be the
## crashed cars".)*
##
## Stated as what the player asked for rather than as the offsets themselves: a body at the two
## cars leaves a lane she can walk on each pavement, past whoever looks on there, and holds the middle of the road, and
## a body spanning the street leaves neither.
func _test_a_crash_is_solid_only_where_its_cars_are(t: TestRunner) -> void:
	var crash := Shipped.rows().by_id("car_accident")
	for vertical: bool in [false, true]:
		var carriageway := Lattices.game().streets(not vertical).road_px() * 0.5
		var map: WorldMap = EastWestStreet.new() if vertical else NorthSouthStreet.new()
		var stance := BodyStance.of(map, crash, _AT, Vector2.RIGHT)
		var street := "east-west" if vertical else "north-south"

		var half: float = crash.obstructs_within()
		for reach in _reaches_across(stance, crash.body().pieces().size()):
			t.check(reach <= carriageway,
					"a wrecked car sits on the carriageway, not on a %s pavement (%.1fpx of %.0f)"
					% [street, reach, carriageway])
		t.check(_walkable_lane_beside(stance, half, -1.0) >= 2.0 * Tuning.PLAYER_BODY_RADIUS,
				"a %s crash leaves her a lane on one side (%.0fpx)"
				% [street, _walkable_lane_beside(stance, half, -1.0)])
		t.check(_walkable_lane_beside(stance, half, 1.0) >= 2.0 * Tuning.PLAYER_BODY_RADIUS,
				"and one on the other (%.0fpx)" % _walkable_lane_beside(stance, half, 1.0))
		t.check(_is_blocked_at(stance, 0.0),
				"while the middle of the road, where the cars are, is still shut on a %s street"
				% street)

## How far each of the first `count` of a stance's solid pieces reaches across its street from the scene's middle.
func _reaches_across(stance: BodyStance, count: int) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for piece: StandingPiece in stance.pieces().slice(0, count):
		found.append(absf(_across(stance, piece)) + _half_across(stance, piece))
	return found

func _across(stance: BodyStance, piece: StandingPiece) -> float:
	var offset := piece.center() - stance.center()
	return offset.y if stance.lies_vertically() else offset.x

func _half_across(stance: BodyStance, piece: StandingPiece) -> float:
	var shape := piece.ground_shape()
	if not shape.is_rect():
		return shape.reach()
	return shape.rect_half_extents().y if stance.lies_vertically() else shape.rect_half_extents().x

## Whether her centre may stand at `offset` along the spread axis — clear of every piece by her own
## body radius, wherever along the street it stands.
func _is_blocked_at(stance: BodyStance, offset: float) -> bool:
	for piece in stance.pieces():
		if absf(offset - _across(stance, piece)) < _half_across(stance, piece) + Tuning.PLAYER_BODY_RADIUS:
			return true
	return false

## The widest way past the crash on one side of it (`side` −1 or +1), from the scene's far edge to its cars, with her
## body on it.
func _walkable_lane_beside(stance: BodyStance, half: float, side: float) -> float:
	var widest := 0.0
	var run := 0.0
	var offset := half - Tuning.PLAYER_BODY_RADIUS
	while offset > 0.0:
		run = 0.0 if _is_blocked_at(stance, side * offset) else run + 1.0
		widest = maxf(widest, run)
		offset -= 1.0
	return widest + 2.0 * Tuning.PLAYER_BODY_RADIUS if widest > 0.0 else 0.0

## **A body that stands on its band's middle stands in the middle of the sidewalk band of the street it is on**, whose width is
## that street's own: on streets seven tiles wide up the screen and six across it, the low sidewalk's two tiles have
## their middle one tile in from the street's low edge, the high sidewalk's at 6 tiles in on the street seven wide
## and at 5 on the one six wide. A street starts at a multiple of its width in the stand-in map, tile 21 up
## the screen and 18 across.
func _test_a_body_stands_in_the_middle_of_the_band_of_the_street_it_is_on(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var rows := _rows_on_the_band_middle()
	t.check(not rows.is_empty(), "there were rows to ask (%d)" % rows.size())
	for north_south: bool in [true, false]:
		var map := SidewalkStreets.new(north_south, lattice)
		var start := lattice.up().start_of(1) if north_south else lattice.across().start_of(1)
		for lane: int in [0, 1, 4 if not north_south else 5, 5 if not north_south else 6]:
			var tile := Vector2i(start + lane, 20) if north_south else Vector2i(20, start + lane)
			var expected := (float(start) + (1.0 if lane < 2 else (6.0 if north_south else 5.0))) * Tuning.TILE_SIZE
			for row in rows:
				var centre := BodyStance.of(map, row, map.tile_to_world(tile), Vector2.RIGHT).center()
				var across := centre.x if north_south else centre.y
				t.check(is_equal_approx(across, expected),
						"%s on the %s street's sidewalk tile %d stands %.0f px across (its band's middle is at %.0f)"
						% [row.id(), "up-the-screen" if north_south else "across-the-screen", lane, across, expected])

## Whether a vehicle standing still shows its side: its spine lies across the screen.
func _shows_its_side(stance: BodyStance) -> bool:
	return absf(stance.spine_along(Vector2.RIGHT).x) > 0.5
