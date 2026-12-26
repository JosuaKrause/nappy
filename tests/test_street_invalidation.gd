extends RefCounted
## `StreetInvalidation`, the rules a walk composes, with each rule's own suite holding the rule. Here:
## a candidate a rule refuses has no room (`-INF`); one no rule refuses has the room round it, all
## of it (`INF`) where nothing stands near; the escape's flag adds one notice at a time; and a pacing
## man whose beat walls his sidewalk is given a wall's role. On a bare map with no route tree, so
## the route rules ask nothing. **Which rules a day and the escape compose**, on a hand-drawn map
## (`StreetMap.full()`) under a fake corridor that names the routes, and with a fake walk's ground
## that keeps nothing (the escape's own rule, `WalkGround`, has its suite): a day with a corridor
## asks the line rule and the one-sidewalk rule, each naming itself among the refusals, and a walk
## kept open asks the one-sidewalk rule nowhere; both ask what stands for its ground. The hand-drawn map's
## streets are of square tiles (`Lattices.square_tiles()`, the rows fitted to them, `Shipped.square_tile_rows()`), which
## the tiles the cases name are worked out on. **A real `PlanBoxes` is built in the room's own case**,
## since what it holds is that `room_around()` with boxes answers what it answers without them, a
## guarantee that spans the two objects and that a stand-in box keeper would not hold.

## A walk's ground that keeps nothing, so only the rules round it refuse.
class _OpenWalk extends WalkGround:
	func _init(map: CityMap) -> void:
		super(map)

	## Overrides WalkGround.accepts.
	func accepts(_candidate: EventPlan) -> bool:
		return true

const NONE: Array[EventPlan] = []
## The corridor the hand-drawn map's spine runs along.
const SPINE := 3

## Whether the candidate's ask is refused by the ground alone, the ask finished.
static func _refused_by_the_ground_alone(rules: StreetInvalidation, candidate: EventPlan,
		role: GameEnums.BlockerRole, tile: Vector2i, placed: Array[EventPlan],
		around: Array[EventPlan]) -> bool:
	var ask := rules.begin_room(candidate, role, tile, placed, around)
	ask.finish()
	return ask.was_refused_by_the_ground_alone()

func run(t: TestRunner) -> void:
	_test_the_room_among_the_plans_near_is_the_room_among_every_plan(t)
	_test_a_candidates_own_field_is_kept_clear_past_every_spacing(t)
	var map := CityMap.new(Lattices.game())
	var cafe := Shipped.rows().by_id("cafe_tables")
	var calm := Rect2(Vector2(1000, 1000), Vector2(256, 256))
	var rules := StreetInvalidation.new(map, null, [calm] as Array[Rect2], PackedVector2Array(), null)
	var in_the_calm := EventPlan.new(cafe, calm.get_center())
	var clear := EventPlan.new(cafe, Vector2(3000, 3000))
	t.check(rules.room(in_the_calm, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE) == -INF,
			"a candidate a rule refuses has no room")
	t.check(rules.room(clear, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE) == INF,
			"one no rule refuses, with nothing near, has all the room there is")
	t.check(clear.role() == GameEnums.BlockerRole.FRICTION, "and keeps the role it was asked with")
	t.check(_refused_by_the_ground_alone(rules, in_the_calm, GameEnums.BlockerRole.FRICTION,
			Vector2i.ZERO, NONE, NONE),
			"a candidate the calm ground refuses is refused by the ground alone, among any plans")
	var flock := Shipped.rows().by_id("pigeon_flock")
	var placed: Array[EventPlan] = [EventPlan.new(flock, Vector2(5000, 5000))]
	var beside := EventPlan.new(flock, Vector2(5000 + flock.notice_within(), 5000))
	var day := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(), null)
	var escape := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(),
			GamePlanBuilder.over(map))
	t.check(day.room(beside, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, placed, placed) != -INF,
			"a day lets two waiting rows notice her from the same ground")
	t.check(escape.room(beside, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, placed, placed) == -INF,
			"the escape's walk, one notice at a time, does not")
	t.check(not _refused_by_the_ground_alone(escape, beside, GameEnums.BlockerRole.FRICTION,
			Vector2i.ZERO, placed, placed),
			"a candidate refused for the notices of the plans it stands among is not refused by the ground alone")
	var crowded: Array[EventPlan] = [EventPlan.new(cafe, clear.placed_at())]
	t.check(day.room(clear, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, crowded, crowded) == -INF
			and not _refused_by_the_ground_alone(day, clear, GameEnums.BlockerRole.FRICTION,
			Vector2i.ZERO, crowded, crowded),
			"and one a plan beside it leaves no room is not either")
	t.check(not _refused_by_the_ground_alone(day, clear, GameEnums.BlockerRole.FRICTION,
			Vector2i.ZERO, NONE, NONE), "a candidate that is allowed has no refusal to read")
	t.check(RouteLineRule.new(RouteLineGround.new(map, null)).reads_the_plans(), "a rule that asks the plans says so")
	_test_a_room_is_asked_a_rule_at_a_time(t)
	_test_the_quiet_ground_is_kept_from_the_moment_it_is_told(t)
	_test_the_way_across_is_asked_and_counted_under_its_own_rule(t)
	_test_the_ground_is_told_the_announced_list_once(t)
	_test_a_day_and_the_escape_compose_their_rules(t)
	_test_a_day_keeps_the_main_road_open_and_the_escape_does_not(t)
	_test_every_walk_keeps_a_standing_body_off_a_lamps_foot(t)
	_test_every_walk_keeps_a_park_open_past_its_benches(t)
	_test_every_walk_keeps_a_row_off_what_stands(t)
	_test_no_vehicle_is_put_down_in_the_end_of_another(t)
	_test_a_judge_handed_the_pictures_keeps_a_man_in_view(t)

## **A way across is asked, and counted under its own rule** (inbox #2139 in curly-bison): her route comes
## along the east street's north sidewalk and goes up the north street's east sidewalk, and a leaf blower on
## the west street's north sidewalk one tile from the box keeps her line and takes every place across the
## street. It is refused with no room, the refusal counted under `WayAcrossRule` and not under
## `RouteLineRule`; a walk with no route tree is not asked; `keeps_her_lines()`, the question of a plan that
## is no draw's candidate, refuses it and lets cafe tables on the same tile stand.
func _test_the_way_across_is_asked_and_counted_under_its_own_rule(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var tiles: Array[Vector2i] = []
	for rect: Rect2i in [Rect2i(48, 42, 8, 2), Rect2i(46, 42, 2, 2), Rect2i(46, 34, 2, 8)]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				tiles.append(Vector2i(x, y))
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes(
			[Vector3i(3, 3, 0), Vector3i(3, 2, 1)] as Array[Vector3i],
			[Vector2i(3, 3)] as Array[Vector2i], tiles)
	var at := Vector2i(41, 43)
	var day := StreetInvalidation.new(map, corridor, [] as Array[Rect2], PackedVector2Array(), null)
	var blower := EventPlan.new(Shipped.square_tile_rows().by_id("leaf_blower"), map.tile_to_world(at))
	t.check(day.room(blower, GameEnums.BlockerRole.WALL, at, NONE, NONE) == -INF
			and day.refusals().get("WayAcrossRule", 0) == 1 and not day.refusals().has("RouteLineRule"),
			"a leaf blower that takes the last way across is refused, counted under the way rule alone")
	var bare := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(), null)
	t.check(bare.room(blower, GameEnums.BlockerRole.WALL, at, NONE, NONE) > -INF,
			"a walk with no route tree is not asked")
	var judge := StreetInvalidation.new(map, corridor, [] as Array[Rect2], PackedVector2Array(), null)
	var tables := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), map.tile_to_world(at))
	t.check(not judge.keeps_her_lines(blower, NONE) and judge.keeps_her_lines(tables, NONE),
			"keeps_her_lines() refuses the leaf blower and lets cafe tables on the same tile stand")

## **The ground is told the announced list once, before either line rule asks, whichever asks first**: a stand-in
## ground handed to the invalidation logs what it is told and asked. A list announced is told to it once, ahead of the
## line rule's question and the way rule's, and is not told again by the asks that follow; where the line rule
## refuses, the way rule is not asked; a list it was not told is not read as announced, and announcing another tells
## the ground again.
func _test_the_ground_is_told_the_announced_list_once(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var at := Vector2i(41, 43)
	var blower := EventPlan.new(Shipped.square_tile_rows().by_id("leaf_blower"), map.tile_to_world(at))
	var told: Array[EventPlan] = [EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), Vector2(1600.0, 1408.0))]
	var other: Array[EventPlan] = []
	var ground := FakeRouteLineGround.new().touching([0] as Array[int])
	var day := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(), null, null,
			true, null, ground)
	t.check(not day.is_reading_among(told), "a list nobody announced is not read as announced")
	day.reads_among(told)
	t.check(day.room(blower, GameEnums.BlockerRole.WALL, at, NONE, told) > -INF
			and day.room(blower, GameEnums.BlockerRole.WALL, at, NONE, told) > -INF,
			"a candidate the ground lets stand is given its room, asked twice")
	var both_asks: Array[String] = ["read", "line 0", "ways 0", "line 0", "ways 0"]
	t.check(ground.log() == both_asks,
			"the ground is told once, before the line rule asks and then the way rule, and the asks tell it nothing")
	t.check(day.is_reading_among(told) and not day.is_reading_among(other),
			"an announced list is, and another list is not")
	var refusing := FakeRouteLineGround.new().touching([0] as Array[int]).refusing_the_line_at([0] as Array[int])
	var strict := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(), null, null,
			true, null, refusing)
	strict.reads_among(told)
	var line_only: Array[String] = ["read", "line 0"]
	t.check(strict.room(blower, GameEnums.BlockerRole.WALL, at, NONE, told) == -INF
			and refusing.log() == line_only,
			"where the line rule refuses the way rule is not asked, and the ground was told first")
	day.reads_among(other)
	t.check(ground.log().count("read") == 2 and day.is_reading_among(other),
			"announcing another list tells the ground again, once")

## **`begin_room()` is taken a rule at a time and answers what `room()` answers**: a candidate no rule
## refuses has its room after as many steps as the day has rules, the room round it where plans stand
## beside it; one the first rule refuses is over after one step and counted, by the ground alone where
## the calm ground refuses it; and a pacing man whose beat walls a route's sidewalk is done before a
## step is taken. A rule that answers in steps (the line rule) is stepped a piece at a time inside it.
func _test_a_room_is_asked_a_rule_at_a_time(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var cafe := Shipped.square_tile_rows().by_id("cafe_tables")
	var calm := Rect2(Vector2(1000, 1000), Vector2(256, 256))
	var rules := StreetInvalidation.new(map, null, [calm] as Array[Rect2], PackedVector2Array(), null)
	var clear := EventPlan.new(cafe, Vector2(3000, 3000))
	var crowded: Array[EventPlan] = [EventPlan.new(cafe, clear.placed_at())]
	var ask := rules.begin_room(clear, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE)
	var steps := 0
	while not ask.is_done():
		ask.advance()
		steps += 1
	t.check(steps >= 2 and ask.room() == INF,
			"a candidate no rule refuses is over after a step a rule (%d) and has all the room" % steps)
	var among := rules.begin_room(clear, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, crowded, crowded)
	among.finish()
	t.check(among.room() == -INF and not among.was_refused_by_the_ground_alone(),
			"a candidate on top of a plan has no room, and the plans are what refused it")
	var refused := rules.begin_room(EventPlan.new(cafe, calm.get_center()),
			GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE)
	refused.advance()
	t.check(refused.is_done() and refused.room() == -INF and refused.was_refused_by_the_ground_alone()
			and rules.refusals().get("UnusedCalmRule", 0) == 1,
			"a candidate the first rule refuses is over after one step, by the ground alone, and counted")
	refused.advance()
	t.check(rules.refusals().get("UnusedCalmRule", 0) == 1, "a step on an ask that is over counts nothing")
	var seam := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var tiles: Array[Vector2i] = []
	for x in range(34, 48):
		tiles.append_array([Vector2i(x, 46), Vector2i(x, 47)] as Array[Vector2i])
	for y in range(48, 56):
		tiles.append_array([Vector2i(46, y), Vector2i(47, y)] as Array[Vector2i])
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes(
			[Vector3i(2, 3, 0), Vector3i(3, 3, 1)] as Array[Vector3i],
			[Vector2i(3, 3)] as Array[Vector2i], tiles)
	var day := StreetInvalidation.new(seam, corridor, [] as Array[Rect2], PackedVector2Array(), null)
	var blower := EventPlan.new(Shipped.square_tile_rows().by_id("leaf_blower"), seam.tile_to_world(Vector2i(51, 46)))
	var line := day.begin_room(blower, GameEnums.BlockerRole.WALL, Vector2i(51, 46), NONE, NONE)
	var line_steps := 0
	while not line.is_done():
		line.advance()
		line_steps += 1
	t.check(line.room() == -INF and not line.was_refused_by_the_ground_alone()
			and day.refusals().has("RouteLineRule") and line_steps >= 2,
			"a candidate the line rule refuses is refused after the rules before it answered, among plans")
	var pacer := EventPlan.new(Shipped.square_tile_rows().by_id("homeless_yeller"),
			seam.tile_to_world(Vector2i(37, 47)), PackedVector2Array([
			seam.tile_to_world(Vector2i(35, 47)), seam.tile_to_world(Vector2i(40, 47))]))
	var walled := day.begin_room(pacer, GameEnums.BlockerRole.FRICTION, Vector2i(37, 47), NONE, NONE)
	t.check(walled.is_done() and walled.room() == -INF and walled.was_refused_by_the_ground_alone(),
			"a pacing man walling a route's sidewalk is answered before a step is taken")

## **A day's walk asks `MainRoadOpenRule` and the escape's does not**, each told by its own spec's
## answer, `DaySpec.seals_off_the_main_road()`: a roadblock across the spine's carriageway, on a
## hand-drawn lattice whose spine is corridor `SPINE`, has no room on a day and names the rule among
## the refusals, and has room on the escape's walk. The rule's own suite holds what it refuses.
func _test_a_day_keeps_the_main_road_open_and_the_escape_does_not(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	map.lay_main_road(SPINE)
	var ordinary := DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY)
	var escape := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)
	t.check(not ordinary.seals_off_the_main_road() and escape.seals_off_the_main_road(),
			"the day keeps the main road and the escape seals it, by their own settings")
	var none: Array[Rect2] = []
	var day := StreetInvalidation.new(map, null, none, PackedVector2Array(), null, null,
			not ordinary.seals_off_the_main_road())
	var night := StreetInvalidation.new(map, null, none, PackedVector2Array(), null, null,
			not escape.seals_off_the_main_road())
	var tile := Vector2i(SPINE * Lattices.square_tiles().up().period() + 3, 20)
	var roadblock := EventPlan.new(Shipped.square_tile_rows().by_id("roadblock"), map.tile_to_world(tile))
	t.check(day.room(roadblock, GameEnums.BlockerRole.WALL, tile, NONE, NONE) == -INF
			and day.refusals().has("MainRoadOpenRule"),
			"a day's walk refuses a roadblock across the main road, by the main-road rule")
	t.check(night.room(roadblock, GameEnums.BlockerRole.WALL, tile, NONE, NONE) != -INF
			and not night.refusals().has("MainRoadOpenRule"),
			"the escape's walk does not ask that rule")

## **Every walk keeps a standing body off a lamp's foot**, the day's and the escape's: the riot van on the
## tile beside a lamp's has no room, the refusal counted under `FixtureGroundRule`. The rule's own suite holds
## what it refuses.
func _test_every_walk_keeps_a_standing_body_off_a_lamps_foot(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	map.lay_fixtures()
	var tile := map.fixtures().of_kind(Fixture.Kind.STREET_LAMP)[40].tile() + Vector2i(1, 0)
	var van := EventPlan.new(Shipped.square_tile_rows().by_id("night_raid"), map.tile_to_world(tile))
	var none: Array[Rect2] = []
	for keeps_the_main_road: bool in [true, false]:
		var rules := StreetInvalidation.new(map, null, none, PackedVector2Array(), null, null, keeps_the_main_road)
		t.check(rules.room(van, GameEnums.BlockerRole.WALL, tile, NONE, NONE) == -INF
				and rules.refusals().has("FixtureGroundRule"), "a van beside a lamp has no room, by the fixtures' rule")

## **Every walk keeps what it stands in a park off its benches**: a musician on a bench's tile has no room, the refusal
## counted under `ParkGroundRule`. The rule's own suite holds what it refuses.
func _test_every_walk_keeps_a_park_open_past_its_benches(t: TestRunner) -> void:
	var map := StreetMap.full()
	var block := Vector2i(4, 4)
	var layout := BlockLayout.new()
	layout.carve_open_ground(Lattices.game().block_rect(block))
	map.carve_block(block, layout)
	map.fill_rect(Lattices.game().block_rect(block), GameEnums.TileType.PARK)
	var tile := map.world_to_tile(map.park_furniture(block).benches()[0].at())
	var musician := EventPlan.new(Shipped.rows().by_id("busker"), map.tile_to_world(tile))
	var none: Array[Rect2] = []
	for keeps_the_main_road: bool in [true, false]:
		var rules := StreetInvalidation.new(map, null, none, PackedVector2Array(), null, null, keeps_the_main_road)
		t.check(rules.room(musician, GameEnums.BlockerRole.FRICTION, tile, NONE, NONE) == -INF
				and rules.refusals().has("ParkGroundRule"), "a musician on a bench has no room, by the park's rule")

## **What stands besides the placed rows is asked for its ground** by every walk, the day's and the
## escape's: cafe tables on the tile of a van that stands have no room though nothing is placed near
## them, the refusal counted under `SharedGroundRule`. The rule's own suite holds what it refuses.
func _test_every_walk_keeps_a_row_off_what_stands(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var none: Array[Rect2] = []
	var at := Vector2(3000, 3000)
	var tables := EventPlan.new(Shipped.rows().by_id("cafe_tables"), at)
	var standing: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("moving_van"), at)]
	var day := StreetInvalidation.new(map, null, none, PackedVector2Array(), null)
	var escape := StreetInvalidation.new(map, null, none, PackedVector2Array(), null,
			_OpenWalk.new(map), false)
	for walk: StreetInvalidation in [day, escape]:
		t.check(walk.room(tables, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, standing) == -INF
				and walk.refusals().get("SharedGroundRule", 0) == 1,
				"a walk refuses tables on the ground of a van that stands, by the shared-ground rule")

## A route along the west street's south sidewalk of junction (3, 3), across its box and down the
## south street's east sidewalk; the street east of the box beside it. A robbery on the walked
## sidewalk is a body no line rule asks, so a stall across from it is the one-sidewalk rule's.
func _test_a_day_and_the_escape_compose_their_rules(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var tiles: Array[Vector2i] = []
	for x in range(34, 48):
		tiles.append_array([Vector2i(x, 46), Vector2i(x, 47)] as Array[Vector2i])
	for y in range(48, 56):
		tiles.append_array([Vector2i(46, y), Vector2i(47, y)] as Array[Vector2i])
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes(
			[Vector3i(2, 3, 0), Vector3i(3, 3, 1)] as Array[Vector3i],
			[Vector2i(3, 3)] as Array[Vector2i], tiles).set_beside([Vector3i(3, 3, 0)] as Array[Vector3i])
	var none: Array[Rect2] = []
	var day := StreetInvalidation.new(map, corridor, none, PackedVector2Array(), null)
	var escape := StreetInvalidation.new(map, corridor, none, PackedVector2Array(), null,
			_OpenWalk.new(map))
	var robbery := EventPlan.new(Shipped.square_tile_rows().by_id("alley_robbery"),
			map.tile_to_world(Vector2i(37, 47)))
	var first: Array[EventPlan] = [robbery]
	var across := EventPlan.new(Shipped.square_tile_rows().by_id("market_stall"),
			map.tile_to_world(Vector2i(37, 42)))
	t.check(robbery.obstructs() and not robbery.counts_against_the_line(),
			"the robbery is a body the line rules do not ask")
	t.check(day.room(across, GameEnums.BlockerRole.WALL, Vector2i(37, 42), first, first) == -INF
			and day.refusals().has("OneSidewalkOpenRule"),
			"a day refuses a stall across her route's street from a robbery, by the one-sidewalk rule")
	t.check(escape.room(across, GameEnums.BlockerRole.WALL, Vector2i(37, 42), first, first) != -INF,
			"a walk kept open by its own rule does not ask it")
	day.reads_among(first)
	t.check(day.room(across, GameEnums.BlockerRole.WALL, Vector2i(37, 42), first, first) == -INF,
			"a day told the list it judges among refuses the same stall as before")
	var blower := EventPlan.new(Shipped.square_tile_rows().by_id("leaf_blower"),
			map.tile_to_world(Vector2i(51, 46)))
	t.check(day.room(blower, GameEnums.BlockerRole.WALL, Vector2i(51, 46), NONE, NONE) == -INF
			and day.refusals().has("RouteLineRule"),
			"a day refuses a leaf blower cutting her line at the box's seam, by the line rule")
	# A man pacing a stretch of the walked sidewalk, his beat reaching no junction box and no side
	# route, walls it: refused on ground a route runs along, whatever stands round him.
	var pacer := EventPlan.new(Shipped.square_tile_rows().by_id("homeless_yeller"),
			map.tile_to_world(Vector2i(37, 47)), PackedVector2Array([
			map.tile_to_world(Vector2i(35, 47)), map.tile_to_world(Vector2i(40, 47))]))
	t.check(day.room(pacer, GameEnums.BlockerRole.FRICTION, Vector2i(37, 47), NONE, NONE) == -INF
			and pacer.role() == GameEnums.BlockerRole.WALL
			and _refused_by_the_ground_alone(day, pacer, GameEnums.BlockerRole.FRICTION,
			Vector2i(37, 47), NONE, NONE),
			"a man pacing a walked sidewalk with no way out of his beat walls it and is refused by the ground alone")

## **The room round a candidate, asked only of the plans a box round it could reach, is the room
## asked of every plan** (`StreetInvalidation.room_around()` with its boxes and without), over plans of
## every row of the catalogue scattered over a field as dense as a day's, stationary and on a route,
## candidates of every row at random places, and at places a whisker either side of each distance a
## line of the answer reads (the spacings, a plan's field, the candidate's own); and again after plans
## move. The answers are `-INF` for some, `INF` for some and a finite room for some.
func _test_the_room_among_the_plans_near_is_the_room_among_every_plan(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var field := 4000.0
	var plans: Array[EventPlan] = []
	for def in CatalogueRows.every():
		for k in 3:
			var at := Vector2(rng.randf_range(0.0, field), rng.randf_range(0.0, field))
			if k == 2:
				var to := at + Vector2(rng.randf_range(-500.0, 500.0), rng.randf_range(-500.0, 500.0))
				plans.append(EventPlan.new(def, at, PackedVector2Array([at, to])))
			else:
				plans.append(EventPlan.new(def, at))
	plans.append(EventPlan.new(Shipped.rows().by_id("barricade"), Vector2.INF))
	var boxes := PlanBoxes.new()
	var refused := 0
	var free := 0
	var roomy := 0
	var differing := 0
	var asked := 0
	for round_of in 2:
		var candidates: Array[EventPlan] = []
		for def in CatalogueRows.every():
			var at := Vector2(rng.randf_range(0.0, field), rng.randf_range(0.0, field))
			candidates.append(EventPlan.new(def, at))
			var plan := plans[rng.randi_range(0, plans.size() - 2)]
			for distance: float in [EventScheduler.EVENT_SPACING_ANY, EventScheduler.EVENT_SPACING_SAME,
					plan.field_reach(), def.field_reach()]:
				for whisker: float in [-0.3, 0.3]:
					candidates.append(EventPlan.new(def, plan.body_at()
							+ Vector2.from_angle(rng.randf() * TAU) * (distance + whisker)))
		for candidate in candidates:
			var every := StreetInvalidation.room_around(candidate, plans)
			var near := StreetInvalidation.room_around(candidate, plans, boxes)
			asked += 1
			if every != near:
				differing += 1
			if every == -INF:
				refused += 1
			elif every == INF:
				free += 1
			else:
				roomy += 1
		for plan in plans:
			if plan.is_placed() and rng.randi() % 3 == 0:
				plan.came_at(plan.placed_at() + Vector2(rng.randf_range(-400.0, 400.0),
						rng.randf_range(-400.0, 400.0)))
	t.check(differing == 0, "the room among the plans near a candidate is the room among every plan, "
			+ "%d candidates asked, %d differ" % [asked, differing])
	t.check(refused > 20 and free > 20 and roomy > 5, "over candidates refused (%d), with all the room "
			% refused + "there is (%d) and with a room that bends (%d)" % [free, roomy])

## **A candidate whose own field reaches past both spacings and the plan's field** is refused by a
## plan inside that field and not by one beyond it, with the boxes and without: the one line of the
## bound that no row of the catalogue puts to the test, since none reaches further than the same-row
## spacing (`EVENT_SPACING_SAME`) and the fields of the plans.
func _test_a_candidates_own_field_is_kept_clear_past_every_spacing(t: TestRunner) -> void:
	var bare := EventDraft.new("lethal_by_hand", Lattices.game()).build()
	var draft := bare.redraft()
	draft.lethal(LethalSpec.at_its_core())
	draft.field(bare.field().holding_to(30.0).reaching(500.0))
	var lethal := draft.build()
	var other := EventDraft.new("quiet_by_hand", Lattices.game()).build()
	var boxes := PlanBoxes.new()
	var plans: Array[EventPlan] = [EventPlan.new(other, Vector2(3000, 3000))]
	var candidate := EventPlan.new(lethal, Vector2(3000, 3000 - 480.0))
	t.check(candidate.keeps_its_field_clear() and candidate.field_reach() > 480.0
			and candidate.field_reach() > EventScheduler.EVENT_SPACING_SAME,
			"the candidate keeps a field clear that reaches past the same-row spacing")
	t.check(StreetInvalidation.room_around(candidate, plans) == -INF
			and StreetInvalidation.room_around(candidate, plans, boxes) == -INF,
			"a plan 480px off, inside it and beyond every spacing and the plan's own field, refuses it, "
			+ "asked of every plan and asked of the plans near")
	var beyond := EventPlan.new(lethal, Vector2(3000, 3000 - candidate.field_reach() - 10.0))
	t.check(StreetInvalidation.room_around(beyond, plans) == INF
			and StreetInvalidation.room_around(beyond, plans, boxes) == INF,
			"and one just outside the field leaves all the room there is")

## **Two parked vehicles are never put down in each other, though their middles are further apart than the spacing**: from
## end to end they are longer than it, so the ground of the two is asked, among the plans near as among every plan; and so
## is a stall in a van's end. End to end with a px between them they are let.
func _test_no_vehicle_is_put_down_in_the_end_of_another(t: TestRunner) -> void:
	# On the upper sidewalk of a street running across, a tile past the crossing.
	var lattice := Lattices.game()
	var tile := Vector2i(0, 0)
	while lattice.offsets_at(tile).y != 0 or lattice.offsets_at(tile).x >= 0 or lattice.offsets_at(tile - Vector2i(2, 0)).x < 0:
		tile += Vector2i(0, 1) if lattice.offsets_at(tile).y != 0 else Vector2i(1, 0)
	var here := lattice.grid().middle_of(tile)
	for pair: Array in [["moving_van", "moving_van"], ["ice_cream_van", "repair_van"], ["market_stall", "ice_cream_van"],
			["moving_van", "roadblock"]]:
		var standing: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id(pair[1] as String), here)]
		var row := Shipped.rows().by_id(pair[0] as String)
		var its_end := standing[0].body_ground().box().end.x
		var apart := its_end - EventPlan.new(row, here).body_ground().box().position.x
		for boxes: PlanBoxes in [null, PlanBoxes.new()]:
			var into := EventPlan.new(row, here + Vector2(apart - 2.0, 0.0))
			t.check(apart > EventScheduler.EVENT_SPACING_ANY + 2.0
					and StreetInvalidation.room_around(into, standing, boxes) == -INF,
					"%s 2 px in the end of %s is refused, past the spacing" % pair)
			var clear := EventPlan.new(row, here + Vector2(apart + 2.0, 0.0))
			t.check(StreetInvalidation.room_around(clear, standing, boxes) > -INF, "%s past the end of %s is let" % pair)

## **`keep_quiet()` adds a refusal from the moment it is said**: before it a street musician loud on the
## ground has room, after it none, refused by the ground alone and counted under the rule's name,
## and one standing past its loud reach keeps all its room.
func _test_the_quiet_ground_is_kept_from_the_moment_it_is_told(t: TestRunner) -> void:
	var busker := Shipped.rows().by_id("busker")
	var ground := Rect2(Vector2(3000, 3000), Vector2(256, 256))
	var middle := ground.get_center().y
	var loud := EventPlan.new(busker, Vector2(ground.position.x - busker.loud_within() * 0.5, middle))
	var past := EventPlan.new(busker, Vector2(ground.position.x - busker.loud_within() - 40.0, middle))
	var rules := StreetInvalidation.new(CityMap.new(Lattices.game()), null, [] as Array[Rect2], PackedVector2Array(), null)
	t.check(rules.room(loud, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE) == INF,
			"before the quiet ground is told a street musician beside it has all the room there is")
	rules.keep_quiet([ground] as Array[Rect2])
	t.check(rules.room(loud, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE) == -INF,
			"after it, the same musician has none")
	t.check(_refused_by_the_ground_alone(rules, loud, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO,
			NONE, NONE), "and is refused by the ground alone, among any plans")
	t.check(int(rules.refusals().get("QuietGroundRule", 0)) >= 1,
			"the refusal is counted under the rule's name")
	t.check(rules.room(past, GameEnums.BlockerRole.FRICTION, Vector2i.ZERO, NONE, NONE) == INF,
			"one standing past its loud reach keeps its room")

## **A judge handed the pictures' boxes asks them** (`InViewRule`), in both orders: a man is refused behind a standing
## van and a van in front of a standing man, each counted under that rule, while the same two with the van up the
## street are both allowed.
func _test_a_judge_handed_the_pictures_keeps_a_man_in_view(t: TestRunner) -> void:
	var map := StreetMap.full()
	var rules := StreetInvalidation.new(map, null, [] as Array[Rect2], PackedVector2Array(), null, null, true,
			null, null, null, DrawnBoxesByRow.new())
	var answers := DrawnBoxesByRow.answers_of(rules, map)
	t.check(not answers["man_behind"], "a man is not put down behind a standing van")
	t.check(not answers["van_in_front"], "a van is not put down in front of a standing man")
	t.check(answers["man_in_front"], "a van up the street of him covers nothing")
	t.check(rules.refusals().get("InViewRule", 0) == 2, "both are the in-view rule's refusals (%s)"
			% [rules.refusals()])
