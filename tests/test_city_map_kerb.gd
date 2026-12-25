extends RefCounted
## `StreetLattice.curb_beside()`: where the kerb runs beside the carriageway lane a point stands in, the
## place a row that spans the street stands its body (`EventDef.stands_at_its_kerb()`, the
## roadblock). It is the lattice's geometry, so it is asked of points on the first north-south street,
## the first east-west one, and the junction box where they meet, with no map.

## A tile inside the first block, three tiles past the corridor on each axis: ground off the streets.
static func _off_the_corridors() -> Vector2i:
	return Lattices.game().box_size() + Vector2i.ONE * 3

func run(t: TestRunner) -> void:
	_test_a_lane_point_goes_to_its_own_kerb(t)
	_test_a_point_on_a_kerb_stays(t)
	_test_no_kerb_outside_one_corridors_carriageway(t)
	_test_a_lane_point_goes_to_the_middle_of_its_street(t)

## A point in either carriageway lane goes across its street to the kerb on its own side, 64px or
## 128px from the corridor's edge, and stays where it was along the street.
func _test_a_lane_point_goes_to_its_own_kerb(t: TestRunner) -> void:
	for side in 2:
		var lane := Lattices.up().road_lanes()[side]
		var kerb := Lattices.up().px_of(Lattices.up().road_start() if side == 0 else Lattices.up().road_end())
		var north_south := _centre(Vector2i(lane, _off_the_corridors().y)) + Vector2(3.0, 5.0)
		t.check(Lattices.game().curb_beside(north_south).is_equal_approx(Vector2(kerb, north_south.y)),
				"a point in the lane at %.0fpx across a north-south street goes to the kerb at %.0fpx"
				% [north_south.x, kerb])
		lane = Lattices.across().road_lanes()[side]
		kerb = Lattices.across().px_of(Lattices.across().road_start() if side == 0 else Lattices.across().road_end())
		var east_west := _centre(Vector2i(_off_the_corridors().x, lane)) + Vector2(-4.0, 2.0)
		t.check(Lattices.game().curb_beside(east_west).is_equal_approx(Vector2(east_west.x, kerb)),
				"a point in the lane at %.0fpx across an east-west street goes to the kerb at %.0fpx"
				% [east_west.y, kerb])

## A point already on either kerb line is where asking again puts it, so a body moved there and
## stood again (`EventInstance.move_to()`) stays.
func _test_a_point_on_a_kerb_stays(t: TestRunner) -> void:
	var along := _centre(_off_the_corridors()).y
	for kerb: float in [Lattices.up().px_of(Lattices.up().road_start()), Lattices.up().px_of(Lattices.up().road_end())]:
		var on_it := Vector2(kerb, along)
		t.check(Lattices.game().curb_beside(on_it) == on_it, "a point on the kerb at %.0fpx stays" % kerb)
		var once := Lattices.game().curb_beside(on_it + Vector2(-9.0, 0.0))
		t.check(Lattices.game().curb_beside(once) == once,
				"a point 9px short of the kerb at %.0fpx, stood twice, stays where once put it" % kerb)

## `StreetLattice.street_middle_beside()`: a point in either carriageway lane goes to the middle of its
## street, whichever lane, on either axis, with its place along the street kept; a sidewalk, a
## junction box and ground off the streets stay.
func _test_a_lane_point_goes_to_the_middle_of_its_street(t: TestRunner) -> void:
	for side in 2:
		var north_south := _centre(Vector2i(Lattices.up().road_lanes()[side], _off_the_corridors().y)) + Vector2(3.0, 5.0)
		t.check(Lattices.game().street_middle_beside(north_south).is_equal_approx(Vector2(Lattices.up().middle_px(0), north_south.y)),
				"a point in the lane at %.0fpx across a north-south street goes to its middle" % north_south.x)
		var east_west := _centre(Vector2i(_off_the_corridors().x, Lattices.across().road_lanes()[side])) + Vector2(-4.0, 2.0)
		t.check(Lattices.game().street_middle_beside(east_west).is_equal_approx(Vector2(east_west.x, Lattices.across().middle_px(0))),
				"a point in the lane at %.0fpx across an east-west street goes to its middle" % east_west.y)
	var sidewalk := _centre(Vector2i(1, _off_the_corridors().y))
	t.check(Lattices.game().street_middle_beside(sidewalk) == sidewalk, "a sidewalk point stays")
	var box_middle := _centre(Vector2i(Lattices.game().sidewalk(), Lattices.game().sidewalk()))
	t.check(Lattices.game().street_middle_beside(box_middle) == box_middle, "a junction box point stays")
	var block := _centre(_off_the_corridors())
	t.check(Lattices.game().street_middle_beside(block) == block, "a point off the streets stays")

## No kerb is beside a sidewalk, a junction box (in both corridors at once, with no one kerb) or
## ground off the streets: the point is kept.
func _test_no_kerb_outside_one_corridors_carriageway(t: TestRunner) -> void:
	var sidewalk := _centre(Vector2i(1, _off_the_corridors().y))
	t.check(Lattices.game().curb_beside(sidewalk) == sidewalk, "a sidewalk point stays")
	var box_middle := _centre(Vector2i(Lattices.game().sidewalk(), Lattices.game().sidewalk()))
	t.check(Lattices.game().curb_beside(box_middle) == box_middle, "a point in a junction box's middle stays")
	var zebra := _centre(Vector2i(Lattices.game().sidewalk(), 0))
	t.check(Lattices.game().curb_beside(zebra) == zebra, "a point on a junction box's zebra stays")
	var block := _centre(_off_the_corridors())
	t.check(Lattices.game().curb_beside(block) == block, "a point off the streets stays")

## The centre of `tile` in world space, on the game's tiles.
func _centre(tile: Vector2i) -> Vector2:
	return Lattices.game().grid().middle_of(tile)
