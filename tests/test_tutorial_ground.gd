extends RefCounted
## The tutorial's ground (`TutorialGround`): a function of the main road's corridor, the city's seed
## and the home's block alone, so each case here hands it numbers and no map. What it holds is the
## layout's own geometry: the route is one bend and four lesson streets (one along her own street,
## then three) ending at the park's near corner, the park street goes on from there along the park,
## the park is one block at the far end of the second run, three blocks out going north and four
## going south, and inside the elbow, the side the route leaves on is the one the main road is
## not on, the two sides are mirror images, and what is claimed and marked is what the design's table
## says for one worked case. What the generator does with the ground is `tests/test_generator.gd`'s.

## The home block of a city eleven blocks across.
const HOME := Vector2i(5, 5)

func run(t: TestRunner) -> void:
	_test_the_design_table_for_the_eastern_southern_shape(t)
	_test_the_route_is_four_streets_and_one_bend(t)
	_test_the_route_leaves_on_the_side_the_main_road_is_not_on(t)
	_test_the_park_is_one_block_three_north_or_four_south_inside_the_elbow(t)
	_test_every_street_meeting_the_route_has_claimed_ground_beside_it(t)
	_test_the_western_shapes_mirror_the_eastern(t)
	_test_the_seed_picks_the_bend_and_nothing_else(t)
	_test_the_paving_kept_off_is_the_marked_streets_and_the_route_boxes(t)

## A seed whose hash makes the second run go south, and one that makes it go north: the layout's
## own question, found by asking it rather than assuming the hash.
func _seeds(main_road: int) -> Dictionary:
	var found := {}
	var seed_value := 0
	while found.size() < 2 and seed_value < 100:
		var ground := TutorialGround.for_city(main_road, seed_value, HOME)
		var junctions := ground.junctions()
		found["south" if junctions[4].y > junctions[0].y else "north"] = seed_value
		seed_value += 1
	return found

func _every_shape() -> Array[TutorialGround]:
	var found: Array[TutorialGround] = []
	for main_road in range(3, 9):
		for seed_value: int in _seeds(main_road).values():
			found.append(TutorialGround.for_city(main_road, seed_value, HOME))
	return found

## The worked table: the route east of the doorstep, one street along it, then three south, and the
## park street on along the park.
func _test_the_design_table_for_the_eastern_southern_shape(t: TestRunner) -> void:
	var ground := TutorialGround.for_city(4, _seeds(4)["south"], HOME)
	t.check(ground.junctions() == [Vector2i(6, 6), Vector2i(7, 6), Vector2i(7, 7), Vector2i(7, 8),
			Vector2i(7, 9)], "east then south: five junctions from the doorstep's end")
	t.check(ground.park_block() == Vector2i(6, 9), "the park is inside the elbow")
	t.check(ground.park_street_key() == Vector3i(7, 9, 1)
			and ground.park_street_far_junction() == Vector2i(7, 10),
			"the park street goes on south from the route's last junction to the park's far corner")
	t.check(ground.lesson_street_keys().size() == 4 and ground.marked_streets().size() == 16,
			"four lesson streets, and sixteen marked streets with the park street among them")
	var plain: Array[Vector2i] = [Vector2i(6, 5), Vector2i(7, 5), Vector2i(6, 6), Vector2i(7, 6),
			Vector2i(6, 7), Vector2i(7, 7), Vector2i(6, 8), Vector2i(7, 8), Vector2i(7, 9),
			Vector2i(6, 10), Vector2i(7, 10)]
	var found := ground.plain_blocks()
	found.sort()
	plain.sort()
	t.check(found == plain, "the blocks kept plain are the table's: %s" % [found])
	t.check(not ground.claims(HOME), "the home's block is nobody's claim")
	t.check(not ground.marks(Vector3i(5, 6, 0)), "the doorstep's street carries no mark")
	t.check(ground.marks(Vector3i(7, 8, 1)) and ground.marks(Vector3i(6, 6, 0))
			and ground.marks(Vector3i(7, 9, 1)), "the lesson streets and the park street are marked")
	t.check(ground.marks(Vector3i(7, 5, 1)) and ground.marks(Vector3i(7, 10, 0))
			and ground.marks(Vector3i(7, 10, 1)), "side streets at junctions past the first are marked")
	t.check(not ground.marks(Vector3i(6, 5, 1)) and not ground.marks(Vector3i(6, 6, 1)),
			"the streets at the first junction are first-block ground and unmarked")

func _test_the_route_is_four_streets_and_one_bend(t: TestRunner) -> void:
	for ground in _every_shape():
		var junctions := ground.junctions()
		var turns := 0
		for index in range(2, junctions.size()):
			var before := junctions[index - 1] - junctions[index - 2]
			var after := junctions[index] - junctions[index - 1]
			t.check(absi(after.x) + absi(after.y) == 1,
					"junctions %s: step %d is one street" % [junctions, index])
			turns += 1 if before != after else 0
		t.check(turns == 1, "junctions %s: the route bends once" % [junctions])
		t.check(ground.lesson_street_keys().size() == junctions.size() - 1,
				"a lesson street between every two junctions")

func _test_the_route_leaves_on_the_side_the_main_road_is_not_on(t: TestRunner) -> void:
	for main_road in range(3, 9):
		for seed_value: int in _seeds(main_road).values():
			var junctions := TutorialGround.for_city(main_road, seed_value, HOME).junctions()
			var east := junctions[1].x > junctions[0].x
			t.check(east == (main_road < HOME.x + 1),
					"main road %d: the route leaves %s" % [main_road, "east" if east else "west"])
			t.check(not (east and junctions.any(func(j: Vector2i) -> bool: return j.x <= main_road))
					and not (not east and junctions.any(func(j: Vector2i) -> bool: return j.x >= main_road)),
					"main road %d: no junction of the route stands on or past the main road" % main_road)

func _test_the_park_is_one_block_three_north_or_four_south_inside_the_elbow(t: TestRunner) -> void:
	for ground in _every_shape():
		var park := ground.park_block()
		var away := (park - HOME).abs()
		# The second run starts on the doorstep's street's row: north it passes the home's own row, so
		# the far end is three rows out, and south it is four.
		t.check(away.x == 1 and away.y == (3 if park.y < HOME.y else 4),
				"the park %s is a column beside the home's and three rows out going north, four going south"
				% [park])
		var along := ground.park_street_key()
		var beside: Array[Vector2i] = [Vector2i(along.x, along.y),
				Vector2i(along.x - 1, along.y)]
		t.check(beside.has(park), "the park %s runs along the park street" % [park])
		var junctions := ground.junctions()
		var corner := junctions[junctions.size() - 1]
		var ends: Array[Vector2i] = [Vector2i(along.x, along.y), Vector2i(along.x, along.y + 1)]
		t.check(along.z == 1 and ends.has(corner) and ends.has(ground.park_street_far_junction())
				and ground.park_street_far_junction() != corner,
				"the park street leaves the route's last junction, the park's near corner, and goes "
				+ "on along the park")
		var bend := junctions[1]
		var home_side := signi(junctions[0].x - bend.x)
		t.check(signi(park.x * 2 + 1 - bend.x * 2) == home_side,
				"the park %s lies on the home side of the second run" % [park])
		t.check(ground.claims(park) and not ground.plain_blocks().has(park),
				"the park is claimed and is not one of the plain blocks")

func _test_every_street_meeting_the_route_has_claimed_ground_beside_it(t: TestRunner) -> void:
	var lattice := Rect2i(Vector2i.ZERO, Tuning.CITY_BLOCKS)
	for ground in _every_shape():
		for key in ground.marked_streets():
			var along_x := key.z == 0
			var beside: Array[Vector2i] = [Vector2i(key.x, key.y),
					Vector2i(key.x, key.y - 1) if along_x else Vector2i(key.x - 1, key.y)]
			for block in beside:
				t.check(not lattice.has_point(block) or ground.claims(block),
						"street %s: block %s beside it is claimed" % [key, block])
		for block in ground.plain_blocks():
			t.check(block != HOME and lattice.has_point(block),
					"plain block %s is a block of the city and not the home" % [block])

func _test_the_western_shapes_mirror_the_eastern(t: TestRunner) -> void:
	var east := TutorialGround.for_city(4, _seeds(4)["south"], HOME)
	var west := TutorialGround.for_city(7, _seeds(7)["south"], HOME)
	var last := Tuning.CITY_BLOCKS.x - 1
	var mirrored: Array[Vector2i] = []
	for junction in east.junctions():
		mirrored.append(Vector2i(last + 1 - junction.x, junction.y))
	t.check(west.junctions() == mirrored, "the western route is the eastern one's mirror image")
	t.check(west.park_block() == Vector2i(last - east.park_block().x, east.park_block().y),
			"and so is its park")
	var plain := west.plain_blocks()
	var expected: Array[Vector2i] = []
	for block in east.plain_blocks():
		expected.append(Vector2i(last - block.x, block.y))
	plain.sort()
	expected.sort()
	t.check(plain == expected, "and the blocks kept plain")

func _test_the_seed_picks_the_bend_and_nothing_else(t: TestRunner) -> void:
	var seeds := _seeds(4)
	var south := TutorialGround.for_city(4, seeds["south"], HOME)
	var north := TutorialGround.for_city(4, seeds["north"], HOME)
	t.check(south.junctions().slice(0, 2) == north.junctions().slice(0, 2),
			"the first run is the same whichever way the second goes")
	t.check(south.junctions()[4].y > HOME.y + 1 and north.junctions()[4].y < HOME.y + 1,
			"the second run goes south for one seed and north for the other")
	var again := TutorialGround.for_city(4, seeds["south"], HOME)
	t.check(again.junctions() == south.junctions() and again.plain_blocks() == south.plain_blocks(),
			"the same numbers give the same ground")

func _test_the_paving_kept_off_is_the_marked_streets_and_the_route_boxes(t: TestRunner) -> void:
	var ground := TutorialGround.for_city(4, _seeds(4)["south"], HOME)
	var kept := ground.paving_kept_off()
	var period := CityMap.period()
	for key in ground.marked_streets():
		var rect := StreetNetwork.Segment.new(Vector2i(key.x, key.y), key.z == 0).tile_rect()
		t.check(kept.has(rect), "the marked street %s's paving is kept off" % [key])
	var boxes: Array[Vector2i] = ground.junctions()
	boxes.append(ground.park_street_far_junction())
	for junction in boxes:
		t.check(kept.has(Rect2i(junction * period, Vector2i.ONE * Tuning.STREET_WIDTH)),
				"the box at %s is kept off" % [junction])
	var doorstep := StreetNetwork.Segment.new(Vector2i(5, 6), true).tile_rect()
	t.check(not kept.has(doorstep), "the doorstep's street is not kept off")
