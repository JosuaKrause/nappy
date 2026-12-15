extends RefCounted
## The tutorial's ground (`TutorialGround`): a function of the main road's corridor, the city's seed
## and the home's block alone, so each case here hands it numbers and no map. What it holds is the
## layout's own geometry: the first walk is one bend and four lesson streets (one along her own
## street, then three) ending at its park's near corner, its park street goes on from there along the
## park, the park is one block at the far end of the second run, three blocks out going north and four
## going south, and inside the elbow; the second walk is the first's streets and one street more, the
## leg, to the second park's corner, two blocks from the first along its row, with a park street of
## its own straight on; the side the walks leave on is the one the main road is not on, the two sides
## are mirror images, and what is claimed and marked is what the design's tables say for the worked
## cases. What the generator does with the ground is `tests/test_generator.gd`'s.

## The home block of a city eleven blocks across.
const HOME := Vector2i(5, 5)

func run(t: TestRunner) -> void:
	_test_the_design_table_for_the_eastern_southern_shape(t)
	_test_each_shapes_second_walk_is_the_design_table(t)
	_test_the_second_walk_starts_with_the_first_and_adds_the_leg(t)
	_test_the_leg_runs_beside_neither_park_and_the_second_park_street_beside_the_second(t)
	_test_the_first_walk_is_four_streets_and_one_bend(t)
	_test_the_walks_leave_on_the_side_the_main_road_is_not_on(t)
	_test_the_first_park_is_one_block_three_north_or_four_south_inside_the_elbow(t)
	_test_every_street_meeting_a_walk_has_claimed_ground_beside_it(t)
	_test_the_western_shapes_mirror_the_eastern(t)
	_test_the_seed_picks_the_bend_and_nothing_else(t)
	_test_the_paving_kept_off_is_the_marked_streets_and_both_walks_boxes(t)

## A seed whose hash makes the second run go south, and one that makes it go north: the layout's
## own question, found by asking it rather than assuming the hash.
func _seeds(main_road: int) -> Dictionary:
	var found := {}
	var seed_value := 0
	while found.size() < 2 and seed_value < 100:
		var junctions := TutorialGround.for_city(main_road, seed_value, HOME, Lattices.game()).walks()[0].junctions()
		found["south" if junctions[4].y > junctions[0].y else "north"] = seed_value
		seed_value += 1
	return found

func _every_shape() -> Array[TutorialGround]:
	var found: Array[TutorialGround] = []
	for main_road in range(3, 9):
		for seed_value: int in _seeds(main_road).values():
			found.append(TutorialGround.for_city(main_road, seed_value, HOME, Lattices.game()))
	return found

## The key of the street between two neighbouring junctions, written out so the cases read the
## lattice's own convention (a key names the block a street runs along the north or west edge of).
static func _between(one: Vector2i, other: Vector2i) -> Vector3i:
	if one.y == other.y:
		return Vector3i(mini(one.x, other.x), one.y, 0)
	return Vector3i(one.x, mini(one.y, other.y), 1)

## The two blocks a street runs between.
static func _beside(key: Vector3i) -> Array[Vector2i]:
	var blocks: Array[Vector2i] = [Vector2i(key.x, key.y),
			Vector2i(key.x, key.y - 1) if key.z == 0 else Vector2i(key.x - 1, key.y)]
	return blocks

## The worked table: the first walk east of the doorstep, one street along it, then three south,
## and the park street on along the park.
func _test_the_design_table_for_the_eastern_southern_shape(t: TestRunner) -> void:
	var ground := TutorialGround.for_city(4, _seeds(4)["south"], HOME, Lattices.game())
	var first := ground.walks()[0]
	t.check(first.junctions() == [Vector2i(6, 6), Vector2i(7, 6), Vector2i(7, 7), Vector2i(7, 8),
			Vector2i(7, 9)], "east then south: five junctions from the doorstep's end")
	t.check(first.park_block() == Vector2i(6, 9), "the first park is inside the elbow")
	t.check(first.park_street_key() == Vector3i(7, 9, 1)
			and first.park_street_far_junction() == Vector2i(7, 10),
			"the park street goes on south from the walk's last junction to the park's far corner")
	t.check(first.lesson_street_keys().size() == 4 and first.walked_before() == null,
			"four lesson streets, and no walk walked before the first")
	t.check(ground.marked_streets().size() == 22,
			"twenty-two marked streets for both walks (%d)" % ground.marked_streets().size())
	var plain: Array[Vector2i] = [Vector2i(6, 5), Vector2i(7, 5), Vector2i(6, 6), Vector2i(7, 6),
			Vector2i(6, 7), Vector2i(7, 7), Vector2i(6, 8), Vector2i(7, 8), Vector2i(7, 9),
			Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 8), Vector2i(9, 9), Vector2i(9, 8)]
	var found := ground.plain_blocks()
	found.sort()
	plain.sort()
	t.check(found == plain, "the blocks kept plain are the table's: %s" % [found])
	t.check(ground.park_blocks() == [Vector2i(6, 9), Vector2i(8, 9)], "both parks, the first first")
	t.check(not ground.claims(HOME), "the home's block is nobody's claim")
	t.check(not ground.marks(Vector3i(5, 6, 0)), "the doorstep's street carries no mark")
	t.check(ground.marks(Vector3i(7, 8, 1)) and ground.marks(Vector3i(6, 6, 0))
			and ground.marks(Vector3i(7, 9, 1)), "the lesson streets and the park street are marked")
	t.check(ground.marks(Vector3i(7, 5, 1)) and ground.marks(Vector3i(7, 10, 0))
			and ground.marks(Vector3i(7, 10, 1)), "side streets at junctions past the first are marked")
	t.check(not ground.marks(Vector3i(6, 5, 1)) and not ground.marks(Vector3i(6, 6, 1)),
			"the streets at the first junction are first-block ground and unmarked")

## The design's table of the second walk, one row a shape, the home at (5, 5): the first park, the
## park junction, the leg's far junction, the second park street's far junction, the second park and
## the blocks newly kept plain for it.
func _test_each_shapes_second_walk_is_the_design_table(t: TestRunner) -> void:
	var rows := [
		["east, north", 4, "north", Vector2i(6, 2), Vector2i(7, 3), Vector2i(8, 3), Vector2i(9, 3),
				Vector2i(8, 2), [Vector2i(8, 3), Vector2i(9, 3), Vector2i(9, 2)]],
		["east, south", 4, "south", Vector2i(6, 9), Vector2i(7, 9), Vector2i(8, 9), Vector2i(9, 9),
				Vector2i(8, 9), [Vector2i(8, 8), Vector2i(9, 9), Vector2i(9, 8)]],
		["west, north", 7, "north", Vector2i(4, 2), Vector2i(4, 3), Vector2i(3, 3), Vector2i(2, 3),
				Vector2i(2, 2), [Vector2i(2, 3), Vector2i(1, 3), Vector2i(1, 2)]],
		["west, south", 7, "south", Vector2i(4, 9), Vector2i(4, 9), Vector2i(3, 9), Vector2i(2, 9),
				Vector2i(2, 9), [Vector2i(2, 8), Vector2i(1, 9), Vector2i(1, 8)]],
	]
	for row: Array in rows:
		var label: String = row[0]
		var main_road: int = row[1]
		var turn: String = row[2]
		var first_park: Vector2i = row[3]
		var park_junction: Vector2i = row[4]
		var leg_end: Vector2i = row[5]
		var far: Vector2i = row[6]
		var second_park: Vector2i = row[7]
		var newly: Array = row[8]
		var ground := TutorialGround.for_city(main_road, int(_seeds(main_road)[turn]), HOME, Lattices.game())
		var first := ground.walks()[0]
		var second := ground.walks()[1]
		t.check(first.park_block() == first_park
				and first.junctions()[first.junctions().size() - 1] == park_junction,
				"%s: the first park and the park junction are the table's" % label)
		t.check(second.junctions().size() == 6 and second.junctions()[5] == leg_end
				and second.park_street_far_junction() == far
				and second.park_street_key() == _between(leg_end, far)
				and second.park_block() == second_park,
				"%s: the leg's far junction, the second park street's far junction and the second park "
				% label + "are the table's (%s)" % [second.junctions()])
		var plain := ground.plain_blocks()
		var lattice := Rect2i(Vector2i.ONE, Tuning.CITY_BLOCKS - Vector2i(2, 2))
		for block: Vector2i in newly:
			t.check(plain.has(block) and lattice.has_point(block),
					"%s: the block %s is kept plain, inside the outermost ring" % [label, block])
		t.check(plain.size() == 14, "%s: fourteen blocks kept plain (%d)" % [label, plain.size()])

func _test_the_second_walk_starts_with_the_first_and_adds_the_leg(t: TestRunner) -> void:
	for ground in _every_shape():
		var first := ground.walks()[0]
		var second := ground.walks()[1]
		var keys := second.lesson_street_keys()
		t.check(second.walked_before() == first, "the second walk is walked after the first")
		t.check(second.junctions().slice(0, 5) == first.junctions()
				and keys.slice(0, 4) == first.lesson_street_keys() and keys.size() == 5,
				"the second walk starts with the first's junctions and lesson streets (%s)"
				% [second.junctions()])
		var leg := keys[4]
		t.check(ground.marks(leg) and not first.lesson_street_keys().has(leg)
				and leg != first.park_street_key(),
				"the leg %s is a marked side street of the first walk" % [leg])
		var junctions := second.junctions()
		t.check(junctions[5] - junctions[4] == junctions[1] - junctions[0],
				"the leg goes on across, the way the first run left the doorstep's street")

func _test_the_leg_runs_beside_neither_park_and_the_second_park_street_beside_the_second(
		t: TestRunner) -> void:
	for ground in _every_shape():
		var first := ground.walks()[0]
		var second := ground.walks()[1]
		var leg := second.lesson_street_keys()[4]
		var beside_leg := _beside(leg)
		t.check(not beside_leg.has(first.park_block()) and not beside_leg.has(second.park_block()),
				"the leg %s runs beside neither park" % [leg])
		t.check(_beside(second.park_street_key()).has(second.park_block()),
				"the second park street runs along the second park")
		var corner := second.junctions()[5]
		var park := second.park_block()
		var corners: Array[Vector2i] = [park, park + Vector2i(1, 0), park + Vector2i(0, 1),
				park + Vector2i.ONE]
		t.check(corners.has(corner), "the second walk's last junction is a corner of its park")
		var away := second.park_block() - first.park_block()
		t.check(away.y == 0 and absi(away.x) == 2,
				"the two parks are two blocks apart along one row (%s, %s)"
				% [first.park_block(), second.park_block()])
		t.check(ground.claims(park) and not ground.plain_blocks().has(park),
				"the second park is claimed and is not one of the plain blocks")

func _test_the_first_walk_is_four_streets_and_one_bend(t: TestRunner) -> void:
	for ground in _every_shape():
		var junctions := ground.walks()[0].junctions()
		var turns := 0
		for index in range(2, junctions.size()):
			var before := junctions[index - 1] - junctions[index - 2]
			var after := junctions[index] - junctions[index - 1]
			t.check(absi(after.x) + absi(after.y) == 1,
					"junctions %s: step %d is one street" % [junctions, index])
			turns += 1 if before != after else 0
		t.check(turns == 1, "junctions %s: the walk bends once" % [junctions])
		t.check(ground.walks()[0].lesson_street_keys().size() == junctions.size() - 1,
				"a lesson street between every two junctions")

func _test_the_walks_leave_on_the_side_the_main_road_is_not_on(t: TestRunner) -> void:
	for main_road in range(3, 9):
		for seed_value: int in _seeds(main_road).values():
			var ground := TutorialGround.for_city(main_road, seed_value, HOME, Lattices.game())
			var junctions := ground.walks()[1].junctions()
			junctions.append(ground.walks()[1].park_street_far_junction())
			var east := junctions[1].x > junctions[0].x
			t.check(east == (main_road < HOME.x + 1),
					"main road %d: the walks leave %s" % [main_road, "east" if east else "west"])
			t.check(not (east and junctions.any(func(j: Vector2i) -> bool: return j.x <= main_road))
					and not (not east and junctions.any(func(j: Vector2i) -> bool: return j.x >= main_road)),
					"main road %d: no junction of either walk stands on or past the main road" % main_road)

func _test_the_first_park_is_one_block_three_north_or_four_south_inside_the_elbow(t: TestRunner) -> void:
	for ground in _every_shape():
		var first := ground.walks()[0]
		var park := first.park_block()
		var away := (park - HOME).abs()
		# The second run starts on the doorstep's street's row: north it passes the home's own row, so
		# the far end is three rows out, and south it is four.
		t.check(away.x == 1 and away.y == (3 if park.y < HOME.y else 4),
				"the park %s is a column beside the home's and three rows out going north, four going south"
				% [park])
		var along := first.park_street_key()
		t.check(_beside(along).has(park), "the park %s runs along the park street" % [park])
		var junctions := first.junctions()
		var corner := junctions[junctions.size() - 1]
		var ends: Array[Vector2i] = [Vector2i(along.x, along.y), Vector2i(along.x, along.y + 1)]
		t.check(along.z == 1 and ends.has(corner) and ends.has(first.park_street_far_junction())
				and first.park_street_far_junction() != corner,
				"the park street leaves the walk's last junction, the park's near corner, and goes "
				+ "on along the park")
		var bend := junctions[1]
		var home_side := signi(junctions[0].x - bend.x)
		t.check(signi(park.x * 2 + 1 - bend.x * 2) == home_side,
				"the park %s lies on the home side of the second run" % [park])
		t.check(ground.claims(park) and not ground.plain_blocks().has(park),
				"the park is claimed and is not one of the plain blocks")

func _test_every_street_meeting_a_walk_has_claimed_ground_beside_it(t: TestRunner) -> void:
	var lattice := Rect2i(Vector2i.ZERO, Tuning.CITY_BLOCKS)
	for ground in _every_shape():
		for key in ground.marked_streets():
			for block in _beside(key):
				t.check(not lattice.has_point(block) or ground.claims(block),
						"street %s: block %s beside it is claimed" % [key, block])
		for block in ground.plain_blocks():
			t.check(block != HOME and lattice.has_point(block),
					"plain block %s is a block of the city and not the home" % [block])

func _test_the_western_shapes_mirror_the_eastern(t: TestRunner) -> void:
	var last := Tuning.CITY_BLOCKS.x - 1
	for turn: String in ["south", "north"]:
		var east := TutorialGround.for_city(4, _seeds(4)[turn], HOME, Lattices.game())
		var west := TutorialGround.for_city(7, _seeds(7)[turn], HOME, Lattices.game())
		for index in 2:
			var mirrored: Array[Vector2i] = []
			for junction in east.walks()[index].junctions():
				mirrored.append(Vector2i(last + 1 - junction.x, junction.y))
			t.check(west.walks()[index].junctions() == mirrored,
					"%s, walk %d: the western walk is the eastern one's mirror image" % [turn, index])
			var park := east.walks()[index].park_block()
			t.check(west.walks()[index].park_block() == Vector2i(last - park.x, park.y),
					"%s, walk %d: and so is its park" % [turn, index])
		var plain := west.plain_blocks()
		var expected: Array[Vector2i] = []
		for block in east.plain_blocks():
			expected.append(Vector2i(last - block.x, block.y))
		plain.sort()
		expected.sort()
		t.check(plain == expected, "%s: and the blocks kept plain" % turn)

func _test_the_seed_picks_the_bend_and_nothing_else(t: TestRunner) -> void:
	var seeds := _seeds(4)
	var south := TutorialGround.for_city(4, seeds["south"], HOME, Lattices.game())
	var north := TutorialGround.for_city(4, seeds["north"], HOME, Lattices.game())
	t.check(south.walks()[0].junctions().slice(0, 2) == north.walks()[0].junctions().slice(0, 2),
			"the first run is the same whichever way the second goes")
	t.check(south.walks()[0].junctions()[4].y > HOME.y + 1
			and north.walks()[0].junctions()[4].y < HOME.y + 1,
			"the second run goes south for one seed and north for the other")
	var again := TutorialGround.for_city(4, seeds["south"], HOME, Lattices.game())
	t.check(again.walks()[1].junctions() == south.walks()[1].junctions()
			and again.plain_blocks() == south.plain_blocks()
			and again.marked_streets() == south.marked_streets(),
			"the same numbers give the same ground")

func _test_the_paving_kept_off_is_the_marked_streets_and_both_walks_boxes(t: TestRunner) -> void:
	for ground in _every_shape():
		var kept := ground.paving_kept_off()
		var period := Lattices.up().period()
		for key in ground.marked_streets():
			var rect := StreetNetwork.Segment.new(Lattices.game(), Vector2i(key.x, key.y), key.z == 0).tile_rect()
			t.check(kept.has(rect), "the marked street %s's paving is kept off" % [key])
		for walk in ground.walks():
			var boxes: Array[Vector2i] = walk.junctions()
			boxes.append(walk.park_street_far_junction())
			for junction in boxes:
				t.check(kept.has(Rect2i(junction * period, Vector2i.ONE * Lattices.across().width())),
						"the box at %s is kept off" % [junction])
	var ground := TutorialGround.for_city(4, _seeds(4)["south"], HOME, Lattices.game())
	var doorstep := StreetNetwork.Segment.new(Lattices.game(), Vector2i(5, 6), true).tile_rect()
	t.check(not ground.paving_kept_off().has(doorstep), "the doorstep's street is not kept off")
