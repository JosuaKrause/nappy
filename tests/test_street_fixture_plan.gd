extends RefCounted
## **Where the lamps and the lights stand** (`StreetFixturePlan`): a lamp at a crossing, the main road's lamps, the
## lights for people on foot and the lamps of the sides, and that a kind left out moves no other; the spots are
## `tests/test_street_spots.gd`'s. Asked of maps of nothing but their streets
## (`StreetMap.full()`), on which a case takes a street out, lays a precinct, lays the tutorial's ground or
## keeps a scene's own: which crossings have one, at which corner, how far behind the roads and turned
## which way. The streets are the game's and, where px are asked for, a lattice whose two directions differ.
##
## The route of the first two days is the real one (`TutorialRoute`), since what is held is that no lamp
## stands where the two agree she walks. What a generated city's day does beside its lamps is
## `tests/test_events_placement.gd`'s.

const SEED := 4242
const LAMP := Fixture.Kind.STREET_LAMP

func run(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2)]:
		_test_every_ordinary_crossing_has_one(t, lattice)
		_test_a_lamp_stands_behind_both_roads_with_its_arm_over_one(t, lattice)
	_test_a_corner_without_both_its_streets_has_none(t)
	_test_a_precincts_crossings_have_none(t)
	_test_the_same_city_has_the_same_lamps(t)
	_test_no_lamp_stands_where_the_first_walks_turn(t)
	_test_a_scenes_own_ground_has_none(t)
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets(), Lattices.asked_for({"block": "10x14"})]:
		_test_a_light_for_people_on_foot_stands_at_each_end_of_a_walk(t, lattice)
		_test_the_main_road_has_a_lamp_on_each_sidewalk_of_each_block(t, lattice)
		_test_a_sides_lamp_stands_where_no_tree_and_no_spot_is(t, lattice)
	_test_a_kind_left_out_moves_no_other(t)
	_test_her_own_street_holds_nothing(t)

static func _streets(lattice := Lattices.game(), precincts: Array[Vector4i] = []) -> CityMap:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, precincts, lattice)
	map.generated_from(SEED)
	return map

## The lamps of `map` by the junction whose box each stands in, checked to be one to a box.
static func _by_junction(t: TestRunner, map: CityMap) -> Dictionary[Vector2i, Fixture]:
	var found: Dictionary[Vector2i, Fixture] = {}
	for lamp in _of_kind(map, LAMP):
		var junction := map.lattice().junction_at(lamp.tile())
		t.check(lamp.kind() == LAMP and not lamp.is_on_a_street() and junction != Vector2i(-1, -1),
				"the lamp at %s stands in a junction's box and on no street" % lamp.place())
		t.check(not found.has(junction), "and it is the only one there: %s" % junction)
		found[junction] = lamp
	return found

## With every street there and no precinct, every junction off the main road has a lamp, the map's own
## corners included, where two streets meet; the main road's have none.
func _test_every_ordinary_crossing_has_one(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var lamps := _by_junction(t, map)
	var count := StreetNetwork.junction_count()
	for y in count.y:
		for x in count.x:
			var junction := Vector2i(x, y)
			t.check(lamps.has(junction) == (x != StreetMap.MAIN_ROAD),
					"the crossing %s of the streets with the main road %d: a lamp is %s"
					% [junction, StreetMap.MAIN_ROAD, lamps.has(junction)])

## The near edges of a foot 12 px wide and 8 deep lie 6 px from the edge of the road running up and of the
## one running across, on the sidewalk's side of both, and its arm points at a road.
func _test_a_lamp_stands_behind_both_roads_with_its_arm_over_one(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var ways := {}
	for lamp in _of_kind(map, LAMP):
		var box := lattice.grid().rect_of(lattice.box_rect(lattice.junction_at(lamp.tile())))
		var middle := box.get_center()
		var out := lamp.place() - middle
		var gap := out.abs() - Vector2(lattice.up().road_px(), lattice.across().road_px()) * 0.5 - Vector2(6, 4)
		t.check(gap.is_equal_approx(Vector2(6, 6)),
				"the foot at %s lies 6 px behind each road (%s)" % [lamp.place(), gap])
		t.check(map.tile_at(lamp.tile()) == GameEnums.TileType.SIDEWALK
				and lattice.grid().tile_at(lamp.place()) == lamp.tile(), "on the sidewalk tile it names")
		var over := Vector2(lamp.faces())
		t.check(over.length() == 1.0 and over.dot(out) < 0.0,
				"its arm reaches back over a road (%s from %s)" % [lamp.faces(), out])
		ways[lamp.faces()] = true
	t.check(ways.size() == 4, "the lamps of a city face all four ways: %s" % [ways.keys()])

## With the street north of a crossing gone, its lamp is at one of the two corners south of the crossing
## road; with the east one gone too, at the south-west one; with only two streets in line, nowhere.
func _test_a_corner_without_both_its_streets_has_none(t: TestRunner) -> void:
	var junction := Vector2i(8, 4)
	var north := Vector3i(8, 3, 1)
	var east := Vector3i(8, 4, 0)
	var south := Vector3i(8, 4, 1)
	var cases: Array[Array] = [
		[[north], [Vector2i(0, 1), Vector2i(1, 1)]],
		[[north, east], [Vector2i(0, 1)]],
		[[north, south], []],
		[[north, east, south], []]]
	for of_it in cases:
		var gone: Array = of_it[0]
		var allowed: Array = of_it[1]
		# Several cities' rolls, so a lamp at a corner it may not take is met.
		for city in 12:
			var map := _streets()
			map.generated_from(city)
			for key: Vector3i in gone:
				map.mark_street_absent(key)
			var lamp: Fixture = _by_junction(t, map).get(junction)
			if allowed.is_empty():
				t.check(lamp == null, "a crossing with the streets %s gone has no lamp" % [gone])
				continue
			t.check(lamp != null and allowed.has(_corner_of(map, junction, lamp)),
					"with the streets %s gone the lamp stands at one of the corners %s" % [gone, allowed])

## Which corner of `junction`'s box `lamp` stands at, `Vector2i(0 west or 1 east, 0 north or 1 south)`.
static func _corner_of(map: CityMap, junction: Vector2i, lamp: Fixture) -> Vector2i:
	var middle := map.grid().rect_of(map.lattice().box_rect(junction)).get_center()
	return Vector2i(1 if lamp.place().x > middle.x else 0, 1 if lamp.place().y > middle.y else 0)

## A precinct along the fourth street running across, from block 6 to block 8: the crossings at its two ends
## and the two it passes have no lamp, and their neighbors have theirs.
func _test_a_precincts_crossings_have_none(t: TestRunner) -> void:
	var precincts: Array[Vector4i] = [Vector4i(0, 4, 6, 8)]
	var lamps := _by_junction(t, _streets(Lattices.game(), precincts))
	for x in range(6, 10):
		t.check(not lamps.has(Vector2i(x, 4)), "the crossing %d of the precinct has no lamp" % x)
	for beside: Vector2i in [Vector2i(10, 4), Vector2i(7, 3), Vector2i(7, 5)]:
		t.check(lamps.has(beside), "the crossing %s beside it has one" % beside)

func _test_the_same_city_has_the_same_lamps(t: TestRunner) -> void:
	var once := _by_junction(t, _streets())
	var cut := _streets()
	cut.mark_street_absent(Vector3i(8, 3, 1))
	var again := _by_junction(t, cut)
	var moved: Array[Vector2i] = []
	for junction in once:
		if again[junction].place() != once[junction].place() or again[junction].faces() != once[junction].faces():
			moved.append(junction)
	t.check(not once.is_empty() and moved.all(func(junction: Vector2i) -> bool:
		return junction in [Vector2i(8, 3), Vector2i(8, 4)]),
			"a street gone moves no lamp but its own two crossings': %s" % [moved])
	var other := _streets()
	other.generated_from(SEED + 1)
	var elsewhere := _by_junction(t, other)
	t.check(once.keys().any(func(junction: Vector2i) -> bool:
		return elsewhere[junction].place() != once[junction].place()), "another city rolls its own corners")

## For each of the four shapes the tutorial's ground takes: no lamp on a tile of the two corners her line
## turns round at in a box, and the crossings of both walks still have one where a corner is left.
func _test_no_lamp_stands_where_the_first_walks_turn(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var map := _with_the_tutorial(east, south)
			var lamps := _by_junction(t, map)
			var lit := 0
			var walks := TutorialWalks.on(map)
			for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
				var route := walks.route_for(walk)
				t.check(route != null, "the walk stands on the map")
				var line := route.corners_of_the_line()
				for junction in route.junctions():
					if not lamps.has(junction):
						continue
					lit += 1
					t.check(not line.has(lamps[junction].tile()),
							"east %s, south %s: the lamp of %s is off her line" % [east, south, junction])
			t.check(lit > 0, "some crossings of the walks have a lamp (%d)" % lit)

static func _with_the_tutorial(east: bool, south: bool) -> CityMap:
	var map := _streets()
	var home := (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2
	map.record_home_block(home)
	var lot := Lattices.game().block_rect(home)
	map.lay_home(Rect2i(lot.position.x + lot.size.x / 2 - 1, lot.end.y - 2, 2, 2))
	var ground := TutorialGround.new(east, south, home, Lattices.game())
	map.lay_tutorial(ground)
	for block in ground.park_blocks():
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.PARK))
		map.fill_rect(Lattices.game().block_rect(block), GameEnums.TileType.PARK)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	map.recompute_calm(state)
	return map

func _test_a_scenes_own_ground_has_none(t: TestRunner) -> void:
	var map := _streets()
	map.keep_dawn_ground()
	t.check(_of_kind(map, LAMP).is_empty(), "a scene lays only what it lists")

static func _every_kind() -> Array[Fixture.Kind]:
	var every: Array[Fixture.Kind] = []
	every.assign(Fixture.Kind.values())
	return every

static func _of_kind(map: CityMap, kind: Fixture.Kind) -> Array[Fixture]:
	return StreetFixturePlan.laid_on(map, [] as Array[Fixture], [kind] as Array[Fixture.Kind])

## Four to a crossing of the main road, each 6 px behind both roads and turned to whoever comes over the main road, and
## 8 px and more from the crossing's traffic lights.
func _test_a_light_for_people_on_foot_stands_at_each_end_of_a_walk(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var lights := _of_kind(map, Fixture.Kind.WALK_LIGHT)
	var heads := _of_kind(map, Fixture.Kind.TRAFFIC_LIGHT)
	t.check(lights.size() == 4 * StreetNetwork.junction_count().y and heads.size() == TrafficSignals.new(map).heads().size(),
			"four at each crossing of the main road (%d), beside its %d heads" % [lights.size(), heads.size()])
	for light in lights:
		var junction := lattice.junction_at(light.tile())
		var out := light.place() - lattice.grid().rect_of(lattice.box_rect(junction)).get_center()
		var behind := out.abs() - Vector2(lattice.up().road_px(), lattice.across().road_px()) * 0.5 - light.foot().size * 0.5
		t.check(junction.x == StreetMap.MAIN_ROAD and behind.is_equal_approx(Vector2(6, 6))
				and light.faces() == Vector2i(-1 if out.x > 0.0 else 1, 0),
				"the light at %s stands between the walk and the road and looks over the main road" % light.place())
		t.check(not heads.any(func(head: Fixture) -> bool: return head.foot().grow(8.0).intersects(light.foot())),
				"and 8 px from every traffic light")

## One on each sidewalk of each block, in the fourth tile from one of its ends, its arm over the road.
func _test_the_main_road_has_a_lamp_on_each_sidewalk_of_each_block(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var sides := {}
	for lamp in _of_kind(map, Fixture.Kind.SIDE_LAMP):
		_check_a_sides_lamp(t, lamp)
		if lamp.street().z == 1 and lamp.street().x == StreetMap.MAIN_ROAD:
			sides[lamp.side().identity()] = true
	t.check(sides.size() == 2 * Tuning.CITY_BLOCKS.y, "every side of the main road has one (%d)" % sides.size())

static func _check_a_sides_lamp(t: TestRunner, lamp: Fixture) -> void:
	var side := lamp.side()
	t.check((side.stretch(false, 4, 1).encloses(lamp.foot()) or side.stretch(true, 4, 1).encloses(lamp.foot()))
			and side.curb_lane().encloses(lamp.foot()) and lamp.faces() == side.toward_the_road(),
			"the lamp at %s stands in the fourth tile from an end, at the curb" % lamp.place())

func _test_a_sides_lamp_stands_where_no_tree_and_no_spot_is(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var tree_side := _of_kind(map, Fixture.Kind.SIDE_LAMP).filter(func(lamp: Fixture) -> bool:
		return lamp.street().x != StreetMap.MAIN_ROAD)[0] as Fixture
	var tree := Fixture.new(Fixture.Kind.STREET_TREE, tree_side.place(), tree_side.tile(), tree_side.street(), Vector2.ZERO)
	var laid := StreetFixturePlan.laid_on(map, [tree] as Array[Fixture], _every_kind())
	var lamps := 0
	var spots := {}
	for fixture in laid:
		if fixture.body() != null:
			spots[fixture.side().identity()] = true
	for fixture in laid:
		if fixture.kind() == Fixture.Kind.SIDE_LAMP:
			lamps += 1
			t.check(not spots.has(fixture.side().identity()) and fixture.side().identity() != tree_side.side().identity(),
					"the lamp at %s has its side alone" % fixture.place())
	t.check(lamps > 0 and not spots.is_empty(), "there are lamps (%d) and spots (%d)" % [lamps, spots.size()])

## Every kind is where it is with all of them laid, whichever one is asked for alone.
func _test_a_kind_left_out_moves_no_other(t: TestRunner) -> void:
	var map := _streets()
	var all := StreetFixturePlan.laid_on(map, [] as Array[Fixture], _every_kind())
	for kind in _every_kind():
		var alone := _of_kind(map, kind).map(func(fixture: Fixture) -> Rect2: return fixture.foot())
		var among := all.filter(func(fixture: Fixture) -> bool: return fixture.kind() == kind).map(
				func(fixture: Fixture) -> Rect2: return fixture.foot())
		t.check(alone == among, "%s stands where it stands among the others" % Fixture.Kind.find_key(kind))
	var again := StreetFixturePlan.laid_on(_streets(), [] as Array[Fixture], _every_kind())
	t.check(again.map(func(fixture: Fixture) -> Rect2: return fixture.foot())
			== all.map(func(fixture: Fixture) -> Rect2: return fixture.foot()), "and the same city lays the same list")

## Neither sidewalk of the street her door opens onto has a spot or a lamp, though the same street of the same cities has
## both when she does not live on it. Over several cities, since which of its sides would have one is each city's roll.
func _test_her_own_street_holds_nothing(t: TestRunner) -> void:
	var home := Vector2i(2, 4)
	var hers := Vector3i(home.x, home.y + 1, 0)
	var lot := Lattices.game().block_rect(home)
	var door := Rect2i(lot.position.x + lot.size.x / 2 - 1, lot.end.y - 2, 2, 2)
	var spots := 0
	var lamps := 0
	for city in 12:
		var map := _streets()
		map.generated_from(city)
		for fixture in _on_the_street(map, hers):
			if fixture.kind() == Fixture.Kind.SIDE_LAMP:
				lamps += 1
			else:
				spots += 1
		map.lay_home(door)
		var found := _on_the_street(map, hers).map(func(fixture: Fixture) -> String:
			return Fixture.Kind.find_key(fixture.kind()))
		t.check(found.is_empty(), "city %d: nothing stands on her own street %s" % [city, found])
	t.check(spots > 0 and lamps > 0,
			"it has spots (%d) and lamps (%d) where it is not hers" % [spots, lamps])

static func _on_the_street(map: CityMap, key: Vector3i) -> Array[Fixture]:
	return StreetFixturePlan.laid_on(map, [] as Array[Fixture], _every_kind()).filter(
			func(fixture: Fixture) -> bool: return fixture.is_on(key))
