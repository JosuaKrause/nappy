extends RefCounted
## **One sidewalk of one street, in px** (`StreetSide`): which ground it is, which way its road lies, how its tiles are
## counted from each end and how a foot is laid behind its road, on the game's streets, on streets whose two directions and
## whose tiles differ (`Lattices.the_players_streets()`) and on longer blocks. No map: a side is a value over the lattice.

func run(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets(),
			Lattices.asked_for({"block": "10x14"})]:
		for runs_up: bool in [false, true]:
			for low: bool in [true, false]:
				_test_a_side_lies_between_its_road_and_its_block(t, lattice, runs_up, low)
				_test_its_tiles_are_counted_from_either_end(t, lattice, runs_up, low)
				_test_a_foot_is_laid_behind_the_road(t, lattice, runs_up, low)
				_test_an_opening_takes_the_sidewalk_before_it(t, lattice, runs_up, low)

static func _side(lattice: StreetLattice, runs_up: bool, low: bool) -> StreetSide:
	return StreetSide.new(lattice, Vector3i(4, 3, 1 if runs_up else 0),
			lattice.streets(runs_up).curb_lanes()[0 if low else 1])

## The px of `rect` across the street and along it, as (low across, high across, low along, high along).
static func _in_street(rect: Rect2, runs_up: bool) -> Vector4:
	return Vector4(rect.position.x, rect.end.x, rect.position.y, rect.end.y) if runs_up \
			else Vector4(rect.position.y, rect.end.y, rect.position.x, rect.end.x)

func _test_a_side_lies_between_its_road_and_its_block(t: TestRunner, lattice: StreetLattice, runs_up: bool,
		low: bool) -> void:
	var side := _side(lattice, runs_up, low)
	var street := lattice.streets(runs_up)
	var road_edge := street.start_px(4 if runs_up else 3) \
			+ (street.sidewalk_px() if low else street.sidewalk_px() + street.road_px())
	var ground := _in_street(side.ground(), runs_up)
	var curb := _in_street(side.curb_lane(), runs_up)
	t.check(is_equal_approx(ground.y if low else ground.x, road_edge)
			and is_equal_approx(ground.y - ground.x, street.sidewalk_px()),
			"up %s, low %s: the side ends at the road's edge and is a sidewalk wide" % [runs_up, low])
	t.check(is_equal_approx(curb.y if low else curb.x, road_edge) and side.ground().encloses(side.curb_lane())
			and curb.z == ground.z and curb.w == ground.w, "and its curb lane lies against the road, as long as it is")
	var toward := side.toward_the_road()
	t.check((toward.x if runs_up else toward.y) == (1 if low else -1), "the road lies %s of it" % toward)
	var beside := lattice.grid().rect_of(lattice.block_rect(side.block()))
	var faces := _in_street(beside, runs_up)
	t.check(is_equal_approx(faces.y if low else faces.x, ground.x if low else ground.y)
			and is_equal_approx(faces.z, ground.z), "and the block %s begins where it ends" % side.block())

func _test_its_tiles_are_counted_from_either_end(t: TestRunner, lattice: StreetLattice, runs_up: bool,
		low: bool) -> void:
	var side := _side(lattice, runs_up, low)
	var ground := _in_street(side.ground(), runs_up)
	var tile := lattice.grid().size_of(side.tiles().position)
	var long := tile.y if runs_up else tile.x
	var near := _in_street(side.stretch(false, 3, 2), runs_up)
	var far := _in_street(side.stretch(true, 3, 2), runs_up)
	t.check(is_equal_approx(near.z - ground.z, 2.0 * long) and is_equal_approx(near.w - near.z, 2.0 * long),
			"up %s: the third and fourth tile begin two tiles from the near end (%s)" % [runs_up, near])
	t.check(is_equal_approx(ground.w - far.w, 2.0 * long) and is_equal_approx(far.w - far.z, 2.0 * long),
			"and two tiles from the far one (%s)" % far)

func _test_a_foot_is_laid_behind_the_road(t: TestRunner, lattice: StreetLattice, runs_up: bool, low: bool) -> void:
	var side := _side(lattice, runs_up, low)
	var from := _in_street(side.ground(), runs_up).z + 70.0
	var foot := side.foot_at(from, Vector2(15, 10), 6.0)
	var there := _in_street(foot, runs_up)
	var curb := _in_street(side.curb_lane(), runs_up)
	t.check(foot.size == Vector2(15, 10) and is_equal_approx(there.z, from)
			and is_equal_approx(curb.y - there.y if low else there.x - curb.x, 6.0),
			"up %s, low %s: the foot's near face lies 6 px behind the road (%s)" % [runs_up, low, foot])
	var section := _in_street(side.cross_section(foot, 2), runs_up)
	var ground := _in_street(side.ground(), runs_up)
	var tile := lattice.grid().size_of(side.tiles().position)
	var more := 2.0 * (tile.y if runs_up else tile.x)
	t.check(section.is_equal_approx(Vector4(ground.x, ground.y, there.z - more, there.w + more)),
			"its cross-section is the whole sidewalk, two tiles further each way (%s)" % section)

func _test_an_opening_takes_the_sidewalk_before_it(t: TestRunner, lattice: StreetLattice, runs_up: bool,
		low: bool) -> void:
	var side := _side(lattice, runs_up, low)
	var away := -side.toward_the_road()
	var along := Vector2i(absi(away.y), absi(away.x))
	var at_the_house := (side.tiles().position if low else side.tiles().end - Vector2i.ONE - along * 9) + away + along * 4
	var before := side.ground_before(Rect2i(at_the_house, Vector2i.ONE), 1)
	var tile := lattice.grid().size_of(side.tiles().position)
	t.check(side.ground().encloses(before) and is_equal_approx(_in_street(before, runs_up).w
			- _in_street(before, runs_up).z, 3.0 * (tile.y if runs_up else tile.x)),
			"up %s, low %s: an opening one tile wide takes three of the sidewalk (%s)" % [runs_up, low, before])
	t.check(not side.ground_before(Rect2i(at_the_house + away, Vector2i.ONE), 1).has_area(),
			"and one that does not reach the sidewalk takes none")
