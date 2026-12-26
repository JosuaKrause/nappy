extends RefCounted
## **Where the things with a body stand** (`StreetSpots`), as the map's fixtures hold them with every kind handed in
## (`CityMap.lay_fixtures()`): one spot to a side, in its third and fourth tile, what a spot may hold, clear of what
## she uses, on none of the streets that may have none.
##
## **A sweep over generated cities, on the game's blocks and on longer ones**, since each case is an exact rule every
## city keeps, about ground only the generator lays (alleys, archways, the lessons' streets, her own street, the
## trees); how many there are of each is a measurement (`tests/probes/spotted_moose_sites.gd`). Where a rule turns on one
## thing beside one side, on one field's sites or on what the blocks are, the map is drawn (`StreetMap`).

const StreetMap := preload("res://tests/fixtures/street_map.gd")

const SEEDS: Array[int] = [4242, 77, 90210]
const BIN := Fixture.Kind.BIN
const MAILBOX := Fixture.Kind.MAILBOX
const RELAY := Fixture.Kind.RELAY_BOX
const STAND := Fixture.Kind.BIKE_STAND

func run(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.asked_for({"block": "10x14"})]:
		for seed_value in SEEDS:
			var map := CityGenerator.generate(seed_value, lattice)
			map.lay_fixtures(_every_kind())
			var spots := _spots(map)
			t.check(spots.size() > 50, "seed %d: the city has spots (%d)" % [seed_value, spots.size()])
			_test_a_spot_stands_in_the_third_and_fourth_tile(t, map, spots)
			_test_a_spot_holds_what_it_may(t, spots)
			_test_no_spot_stands_where_none_may(t, map, spots)
			_test_the_boxes_keep_clear_of_the_openings(t, map, spots)
			_test_every_field_with_a_spot_has_a_mailbox(t, map, spots)
	_test_a_side_with_a_tree_has_none(t)
	_test_an_alley_moves_no_other_sides_spot(t)
	_test_a_field_with_one_site_has_a_mailbox(t)
	_test_newspaper_boxes_stand_only_before_shops_and_civic_blocks(t)

static func _every_kind() -> Array[Fixture.Kind]:
	var every: Array[Fixture.Kind] = []
	every.assign(Fixture.Kind.values())
	return every

## What stands in each spot of `map`, by its side.
static func _spots(map: CityMap) -> Dictionary[Vector4i, Array]:
	var found: Dictionary[Vector4i, Array] = {}
	for kind in _every_kind():
		for fixture in map.fixtures().of_kind(kind):
			if fixture.body() != null:
				if not found.has(fixture.side().identity()):
					found[fixture.side().identity()] = []
				found[fixture.side().identity()].append(fixture)
	return found

## Whichever end its things are counted from, all of a side's feet lie in one stretch of its third and fourth tile, no
## nearer than 8 px to each other, and leave her 28 px and more.
func _test_a_spot_stands_in_the_third_and_fourth_tile(t: TestRunner, map: CityMap,
		spots: Dictionary[Vector4i, Array]) -> void:
	for at in spots:
		var held := spots[at]
		var side: StreetSide = (held[0] as Fixture).side()
		var ends := [side.stretch(false, 3, 2), side.stretch(true, 3, 2)]
		t.check(ends.any(func(end: Rect2) -> bool: return held.all(func(fixture: Fixture) -> bool:
			return end.encloses(fixture.foot()))), "the spot of %s is one stretch of two tiles from the third" % at)
		for fixture: Fixture in held:
			var across := side.ground().size.x if side.runs_up() else side.ground().size.y
			var foot := fixture.foot()
			var reach := foot.end - side.ground().position if side.toward_the_road().x + side.toward_the_road().y < 0 \
					else side.ground().end - foot.position
			t.check(across - (reach.x if side.runs_up() else reach.y) >= 42.0,
					"%s leaves 42 px of the sidewalk at %s" % [Fixture.Kind.find_key(fixture.kind()), at])
			t.check(map.fixtures().refused_tiles().has(fixture.tile()), "and the day is refused its tile")
			for other: Fixture in held:
				t.check(other == fixture or not other.foot().grow(7.9).intersects(foot), "8 px lie between two feet at %s" % at)

func _test_a_spot_holds_what_it_may(t: TestRunner, spots: Dictionary[Vector4i, Array]) -> void:
	var bicycles := Fixture.Kind.BICYCLE
	var alone: Array = [[Fixture.Kind.HYDRANT], [BIN], [bicycles], [STAND, STAND]]
	for box: Fixture.Kind in [MAILBOX, RELAY, Fixture.Kind.NEWS_BOXES]:
		alone.append_array([[box], [box, BIN]])
	alone.append([STAND, BIN])
	for at in spots:
		var held := spots[at].map(func(fixture: Fixture) -> int: return fixture.kind())
		t.check(alone.has(held), "the spot of %s holds one thing, two stands or one with a bin: %s" % [at, held])

func _test_no_spot_stands_where_none_may(t: TestRunner, map: CityMap, spots: Dictionary[Vector4i, Array]) -> void:
	var her_own := map.street_network().segment_containing(map.doorstep_tiles()[0]).key()
	var lessons: Array[Vector3i] = []
	for walk in map.tutorial_ground().walks():
		lessons.append_array(walk.lesson_street_keys())
	var with_trees := map.fixtures().of_kind(Fixture.Kind.STREET_TREE)
	for at in spots:
		var side: StreetSide = (spots[at][0] as Fixture).side()
		t.check(side.street() != her_own and side.street() not in lessons and map.has_street(side.street()),
				"%s is a street of the city, not hers and no lesson's" % at)
		t.check(map.street_kind_at(side.runs_up(), side.tiles().position) == GameEnums.StreetKind.ORDINARY
				and map.street_kind_at(side.runs_up(), side.tiles().end - Vector2i.ONE) == GameEnums.StreetKind.ORDINARY,
				"an ordinary one from end to end")
		t.check(not with_trees.any(func(tree: Fixture) -> bool: return side.tiles().has_point(tree.tile())),
				"and has no tree on that side")

## No foot and no ground a picture hides lies within a tile of an alley's mouth or an archway, before it on the sidewalk.
func _test_the_boxes_keep_clear_of_the_openings(t: TestRunner, map: CityMap,
		spots: Dictionary[Vector4i, Array]) -> void:
	var footed: Array[Fixture] = []
	for kind: Fixture.Kind in Fixture.Kind.values():
		footed.append_array(map.fixtures().of_kind(kind).filter(func(one: Fixture) -> bool: return one.foot().has_area()))
	var passages := 0
	for tile in map.tiles_of_type(GameEnums.TileType.ALLEY):
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if map.tile_at(tile + step) != GameEnums.TileType.SIDEWALK:
				continue
			passages += 1
			var before := map.grid().rect_of(Rect2i(tile + step, Vector2i.ONE).merge(
					Rect2i(tile + step * map.lattice().sidewalk(), Vector2i.ONE)))
			var along := map.grid().size_of(tile) * Vector2(absi(step.y), absi(step.x))
			var kept := before.grow_individual(along.x, along.y, along.x, along.y).grow(-0.1)
			for fixture in footed:
				var clear := not fixture.foot().intersects(kept) and not fixture.hides().intersects(kept)
				t.check(clear or fixture.side() == null, "%s stands clear of the opening at %s"
						% [Fixture.Kind.find_key(fixture.kind()), tile])
	t.check(passages > 0 and not spots.is_empty(), "the city has openings (%d)" % passages)

func _test_every_field_with_a_spot_has_a_mailbox(t: TestRunner, map: CityMap,
		spots: Dictionary[Vector4i, Array]) -> void:
	var with_a_mailbox := {}
	var mailboxes := map.fixtures().of_kind(MAILBOX)
	for mailbox in mailboxes:
		with_a_mailbox[Vector2i(mailbox.street().x / 4, mailbox.street().y / 4)] = true
	for at in spots:
		t.check(with_a_mailbox.has(Vector2i(at.x / 4, at.y / 4)), "the field of the spot %s has a mailbox" % at)
	var block := Vector2(map.lattice().up().period_px(), map.lattice().across().period_px())
	for mailbox in mailboxes:
		for other in mailboxes:
			var apart := ((mailbox.place() - other.place()) / block).abs()
			t.check(other == mailbox or apart.x + apart.y > 1.0 - 98.0 / minf(block.x, block.y)
					or Vector2i(mailbox.street().x / 4, mailbox.street().y / 4)
					!= Vector2i(other.street().x / 4, other.street().y / 4),
					"two mailboxes of one field are a block apart (%s, %s)" % [mailbox.place(), other.place()])
	for relay in map.fixtures().of_kind(RELAY):
		# The spots are two blocks apart, middle to middle: a box stands up to 25 px along and 24 px across from the
		# middle of its own, so two boxes may be 98 px nearer.
		var spot := 98.0 / minf(block.x, block.y)
		t.check(mailboxes.all(func(mailbox: Fixture) -> bool:
			var blocks := ((mailbox.place() - relay.place()) / block).abs()
			return blocks.x + blocks.y > 2.0 - spot),
				"the relay mailbox at %s is two blocks from every mailbox" % relay.place())
		t.check(map.fixtures().of_kind(RELAY).all(func(other: Fixture) -> bool:
			var blocks := ((other.place() - relay.place()) / block).abs()
			return other == relay or blocks.x + blocks.y > 2.0 - spot),
				"and from every other relay mailbox")

## With a tree on it a side that had a spot has none, and every other side that had a spot has it at the same end.
func _test_a_side_with_a_tree_has_none(t: TestRunner) -> void:
	var bare := _drawn()
	var sides := _sides_of(bare)
	var before := _by_side(StreetSpots.laid_on(bare, sides, {}))
	var at: Vector4i = before.keys()[0]
	var after := _by_side(StreetSpots.laid_on(bare, sides, {at: true}))
	t.check(not after.has(at), "the side %s has no spot with a tree on it" % at)
	t.check(before.size() > 1 and after.size() == before.size() - 1, "and no other side gains or loses one")
	for other in before:
		if other != at:
			t.check(after.has(other) and _end_of(after[other]) == _end_of(before[other]),
					"the spot of %s stands at its end" % other)

## A field of 4 by 4 blocks with one site alone has its mailbox there, whatever value the site drew: the other fields
## have far more sites than the city has mailboxes, so boxes handed out by value alone pass lone ones over.
func _test_a_field_with_one_site_has_a_mailbox(t: TestRunner) -> void:
	var field := Vector2i.ZERO
	for city in 8:
		var map := StreetMap.full()
		map.generated_from(city)
		var sides: Array[StreetSide] = []
		var alone: StreetSide = null
		for side in _sides_of(map):
			if Vector2i(side.street().x, side.street().y) / 4 != field:
				sides.append(side)
			elif alone == null and not StreetSpots.laid_on(map, [side] as Array[StreetSide], {}).is_empty():
				alone = side
		sides.append(alone)
		var found := StreetSpots.laid_on(map, sides, {})
		t.check(found.any(func(fixture: Fixture) -> bool:
			return fixture.kind() == MAILBOX and fixture.side().identity() == alone.identity()),
				"city %d: the one site of its field, %s, has a mailbox" % [city, alone.identity()])

## On streets where some blocks are shops, some civic and the rest housing, newspaper boxes stand before the first two
## alone.
func _test_newspaper_boxes_stand_only_before_shops_and_civic_blocks(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.generated_from(4242)
	for x in Tuning.CITY_BLOCKS.x:
		for y in Tuning.CITY_BLOCKS.y:
			if (x + y) % 2 == 0:
				map.plan_block(Vector2i(x, y), BlockPlan.of(GameEnums.BlockPurpose.COMMERCIAL if x % 2 == 0
						else GameEnums.BlockPurpose.CIVIC))
	map.lay_fixtures(_every_kind())
	var before := {}
	for boxes in map.fixtures().of_kind(Fixture.Kind.NEWS_BOXES):
		var purpose := map.starting_purpose(boxes.side().block())
		before[purpose] = true
		t.check(purpose in [GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.CIVIC],
				"the newspaper boxes at %s stand before a shop or a civic block (%s)"
				% [boxes.place(), GameEnums.BlockPurpose.find_key(purpose)])
	t.check(before.has(GameEnums.BlockPurpose.COMMERCIAL) and before.has(GameEnums.BlockPurpose.CIVIC),
			"there are boxes before both")

## Both sides of every street of `map`.
static func _sides_of(map: CityMap) -> Array[StreetSide]:
	var found: Array[StreetSide] = []
	for segment in map.street_segments():
		for lane in segment.section().curb_lanes():
			found.append(StreetSide.new(map.lattice(), segment.key(), lane))
	return found

## `fixtures` by the side each stands on.
static func _by_side(fixtures: Array[Fixture]) -> Dictionary[Vector4i, Array]:
	var found: Dictionary[Vector4i, Array] = {}
	for fixture in fixtures:
		if not found.has(fixture.side().identity()):
			found[fixture.side().identity()] = []
		found[fixture.side().identity()].append(fixture)
	return found

## An alley opened on a side moves the spots of its own side alone: every other side has its spot at the end it had.
func _test_an_alley_moves_no_other_sides_spot(t: TestRunner) -> void:
	var before := _spots(_drawn())
	var cut := _drawn()
	var block := Vector2i(3, 3)
	var lot := cut.lattice().block_rect(block)
	cut.add_alley(Rect2i(lot.position + Vector2i(3, 0), Vector2i(1, lot.size.y)))
	cut.lay_fixtures(_every_kind())
	var after := _spots(cut)
	for at in before:
		var side: StreetSide = (before[at][0] as Fixture).side()
		if side.block() == block:
			continue
		t.check(after.has(at) and _end_of(after[at]) == _end_of(before[at]), "the spot of %s stands at its end" % at)

static func _end_of(held: Array) -> bool:
	var first: Fixture = held[0]
	return first.side().stretch(false, 3, 2).encloses(first.foot())

static func _drawn() -> CityMap:
	var map := StreetMap.full()
	map.generated_from(4242)
	map.lay_fixtures(_every_kind())
	return map
