extends RefCounted
## `DawnContext`, the dawn in one object: what it answers a phase that places the catalogue's rows.
## A day is handed the catalogue's rows of a kind in the shape the run's heat puts them in; a walk
## with a bag of its own, which stands that bag's rows and no other, is handed none of any kind. A
## walk with no corridor is laid out along the streets it names, and the ground she is put down on is
## where her door puts her on a day and the walk's start on the escape.
##
## Built as the game builds it, by hand: the walk's spec (data) and the day's seed, with the heat
## handed as the dawn hands it (`use_the_run()`). The map, the walk, the calm areas and the plan
## builder are `null`, since nothing under test reads them, bar the case of the ground she is put
## down on, which is handed a bare map with her door laid on it, and the case of the pictures the
## dawn's rules ask: a drawn map of streets, a plan builder handing a fake of the pictures' boxes
## (`DrawnBoxesByRow`), and the rules the dawn composes asked over them, since nothing else says
## what they were composed of.

func run(t: TestRunner) -> void:
	_test_a_day_is_handed_the_catalogues_rows_as_the_heat_puts_them(t)
	_test_a_walk_with_a_bag_of_its_own_is_handed_none(t)
	_test_a_walk_with_no_corridor_is_laid_out_along_its_streets(t)
	_test_the_ground_she_starts_on_is_where_the_walk_puts_her(t)
	_test_a_dawn_keeps_the_main_road_open_by_its_walks_own_spec(t)
	_test_only_the_park_a_route_remembers_is_seen_from_its_junction(t)
	_test_a_scar_or_spoiler_is_asked_her_lines_among_what_is_placed_and_stands(t)
	_test_the_two_judges_of_a_dawn_share_one_line_ground(t)
	_test_a_dawns_rules_ask_the_plan_builders_pictures(t)

## The calm areas of the park case: two blocks with the calm ground each is handed, nothing else.
class _Areas extends CalmAreas:
	var grounds := {}

	## Overrides CalmAreas.rect_of.
	func rect_of(block: Vector2i) -> Rect2i:
		return grounds.get(block, Rect2i())

## A tutorial route that answers what the park case asks of one: whether it is walked again, the park
## it remembers and the box it passes there.
class _Remembering extends TutorialRoute:
	var again := true
	var remembered := Rect2i()
	var box: Array[Vector2i] = []

	func _init() -> void:
		super(null, null, [] as Array[StreetNetwork.Segment], [] as Array[Vector2i],
				Vector2i(-1, -1), Rect2i())

	## Overrides TutorialRoute.is_walked_again.
	func is_walked_again() -> bool:
		return again

	## Overrides TutorialRoute.remembered_park.
	func remembered_park() -> Rect2i:
		return remembered

	## Overrides TutorialRoute.remembered_park_junction.
	func remembered_park_junction() -> Array[Vector2i]:
		return box

## The judge of her lines of the scar and spoiler case: refuses the plans standing on the tiles it is handed
## and records the list each of its asks is made among.
class _Judge extends StreetInvalidation:
	var refused: Array[Vector2i] = []
	var asked_among: Array[EventPlan] = []
	var asks := 0
	var _lattice: CityMap

	func _init(map: CityMap) -> void:
		super(map, null, [] as Array[Rect2], PackedVector2Array(), null)
		_lattice = map

	## Overrides StreetInvalidation.keeps_her_lines.
	func keeps_her_lines(candidate: EventPlan, around: Array[EventPlan]) -> bool:
		asks += 1
		asked_among = around
		return not refused.has(_lattice.world_to_tile(candidate.placed_at()))

## The corridor of the hand-drawn map the main-road case runs on.
const SPINE := 3

const KINDS: Array[GameEnums.EventKind] = [GameEnums.EventKind.AMBIENT,
		GameEnums.EventKind.SCRIPTED, GameEnums.EventKind.ONE_SHOT, GameEnums.EventKind.RECURRING]

## A walk with no corridor (`RouteSource.corridor()` is null): two streets of a bare city's lattice
## and a point she starts at.
class _Walk extends RouteSource:
	var streets: Array[StreetNetwork.Segment] = []
	var begins := Vector2(640, 480)

	## Overrides RouteSource.streets_on_the_walk.
	func streets_on_the_walk() -> Array[StreetNetwork.Segment]:
		return streets

	## Overrides RouteSource.start.
	func start() -> Vector2:
		return begins

static func _context(spec: DaySpec, heat := 0) -> DawnContext:
	var context := DawnContext.new(Shipped.rows(), spec, 7, null, null, null, null,
			Callable())
	context.use_the_run([], [], heat)
	return context

## **The rows of a day at a heat are the catalogue's own**, the very objects the heat chose
## (`EventCatalogue.of_kind()`): a context that dropped the heat answers the cold
## rows.
func _test_a_day_is_handed_the_catalogues_rows_as_the_heat_puts_them(t: TestRunner) -> void:
	var day := 8
	var heat := Tuning.RESISTANCE_GOAL
	var context := _context(DaySpec.for_day(day), heat)
	var heated := 0
	for kind in KINDS:
		var asked := context.catalogue_rows(kind)
		var expected := Shipped.rows().of_kind(kind, day, heat)
		t.check(asked == expected, "a day at heat %d is handed the catalogue's rows of kind %d"
				% [heat, kind])
		for def in expected:
			if def.answers_to_heat():
				heated += 1
	t.check(heated > 0, "some row of day %d responds to the heat (%d)" % [day, heated])

## A walk with a bag of its own is the escape city's spec, the one the game gives a bag.
func _test_a_walk_with_a_bag_of_its_own_is_handed_none(t: TestRunner) -> void:
	var spec := DaySpec.for_section(DaySpec.Section.CITY, 60.0)
	t.check(not spec.walk_bag().is_empty(), "the escape city's spec has a bag of its own")
	var rows := 0
	for kind in KINDS:
		rows += Shipped.rows().of_kind(kind, spec.day_number(), 0).size()
	t.check(rows > 0, "the catalogue has rows on the escape city's day (%d), so none is a choice"
			% rows)
	var context := _context(spec)
	for kind in KINDS:
		t.check(context.catalogue_rows(kind).is_empty(),
				"a walk with a bag of its own is handed no row of kind %d" % kind)

## A walk with no corridor is laid out along the two streets it names and no other: asked of a
## context whose walk is a stand-in naming two streets of a bare city's lattice.
func _test_a_walk_with_no_corridor_is_laid_out_along_its_streets(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var lattice := map.street_segments()
	var walk := _Walk.new()
	walk.streets = [lattice[3], lattice[lattice.size() - 2]] as Array[StreetNetwork.Segment]
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), 7, map, walk,
			null, null, Callable())
	var named := {walk.streets[0].key(): true, walk.streets[1].key(): true}
	var found := context.locations().all()
	var only_those := not found.is_empty()
	for location in found:
		only_those = only_those and location.segment() != null \
				and named.has(location.segment().key())
	t.check(only_those, "every location of a walk with no corridor is of a street it names (%d)"
			% found.size())
	var seen := {}
	for location in found:
		seen[location.segment().key()] = true
	t.check(seen.size() == 2, "and both streets it names are laid out (%d seen)" % seen.size())

## **The ground she is put down on** is kept clear where she is put down: a day answers the spot
## her door puts her on, not the doorstep tile its route starts from, and the escape answers where
## its walk starts.
func _test_the_ground_she_starts_on_is_where_the_walk_puts_her(t: TestRunner) -> void:
	var walk := _Walk.new()
	var map := CityMap.new(Lattices.game())
	map.lay_home(Rect2i(40, 50, 2, 2))
	var of_a_day := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), 7, map, walk, null, null,
			Callable())
	var of_the_escape := DawnContext.new(Shipped.rows(),
			DaySpec.for_section(DaySpec.Section.CITY, 180.0), 7, map, walk, null, null, Callable())
	t.check(of_a_day.ground_she_starts_on() == map.stepping_out_position(),
			"a day keeps the ground she steps out on clear (%s)" % of_a_day.ground_she_starts_on())
	t.check(of_a_day.ground_she_starts_on() != walk.start(),
			"and not the walk's own start, the doorstep below it")
	t.check(of_the_escape.ground_she_starts_on() == walk.begins,
			"the escape keeps the ground its walk starts on clear (%s)"
			% of_the_escape.ground_she_starts_on())

## **Only the park a route remembers is seen from its junction** (`DawnContext.seen_from()`): the
## route's box at that park's corner for the calm area whose ground is the park the route remembers,
## and nothing for another area, for a route that is not walked again and for a day with no route.
func _test_only_the_park_a_route_remembers_is_seen_from_its_junction(t: TestRunner) -> void:
	var remembered_block := Vector2i(3, 1)
	var other_block := Vector2i(5, 1)
	var areas := _Areas.new()
	areas.grounds = {remembered_block: Rect2i(40, 8, 20, 20), other_block: Rect2i(80, 8, 20, 20)}
	var route := _Remembering.new()
	route.remembered = Rect2i(40, 8, 20, 20)
	route.box = [Vector2i(38, 29), Vector2i(39, 29), Vector2i(38, 30), Vector2i(39, 30)]
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(2), 7, null, null, areas, null,
			Callable())
	t.check(context.seen_from(remembered_block).is_empty(), "a day with no route sees no park from anywhere")
	context.use_the_tutorial_route(route)
	t.check(context.seen_from(remembered_block) == route.box,
			"the park the route remembers is seen from the box the route passes at its corner")
	t.check(context.seen_from(other_block).is_empty(), "no other park is seen from there")
	t.check(context.seen_from(Vector2i(9, 9)).is_empty(), "nor is a block that is no calm area")
	route.again = false
	t.check(context.seen_from(remembered_block).is_empty(),
			"a route that is not walked again, day 1's, sees no park from anywhere")

## **A dawn composes the main road's rule by its walk's own spec** (`DaySpec.seals_off_the_main_road()`):
## on a hand-drawn lattice whose spine is corridor `SPINE`, the rules of an ordinary day's dawn
## refuse a roadblock across the spine's carriageway and name `MainRoadOpenRule` among the refusals;
## those of the escape's city, which seals the main road itself, do not ask it. The rule's own suite
## holds what it refuses, and `StreetInvalidation`'s that it composes it.
func _test_a_dawn_keeps_the_main_road_open_by_its_walks_own_spec(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.lay_main_road(SPINE)
	var tile := Vector2i(SPINE * Lattices.up().period() + 3, 20)
	var none: Array[EventPlan] = []
	var asked := {}
	var specs: Array[DaySpec] = [DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY),
			DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)]
	for spec in specs:
		var context := DawnContext.new(Shipped.rows(), spec, 7, map, _Walk.new(), CalmAreas.new(),
				null, Callable())
		context.use_the_run([], [], 0)
		var roadblock := EventPlan.new(Shipped.rows().by_id("roadblock"), map.tile_to_world(tile))
		var room := context.rules().room(roadblock, GameEnums.BlockerRole.WALL, tile, none, none)
		asked[spec.seals_off_the_main_road()] = [room, context.rules().refusals().has("MainRoadOpenRule")]
	var day_asked: Array = asked.get(false, [])
	var escape_asked: Array = asked.get(true, [])
	t.check(day_asked.size() == 2 and day_asked[0] == -INF and day_asked[1] == true,
			"an ordinary day's dawn refuses a roadblock across the main road, by the main-road rule")
	t.check(escape_asked.size() == 2 and escape_asked[0] != -INF and escape_asked[1] == false,
			"the escape's dawn does not ask that rule")

## **A scar and a spoiler are asked her lines among what is placed and stands so far** (`keeps_the_routes()`,
## inbox #2139 in curly-bison): the dawn answers what the judge of her lines answers for a plan, and the judge
## is asked among the plans the dawn has placed and the ones that stand for the day (the seals and the region
## wall), the way the day's rules read them. What the judge refuses by its own rules is its own suite's
## (`tests/test_street_invalidation.gd`).
func _test_a_scar_or_spoiler_is_asked_her_lines_among_what_is_placed_and_stands(t: TestRunner) -> void:
	var map := StreetMap.full()
	var judge := _Judge.new(map)
	var at := Vector2i(41, 43)
	judge.refused.append(at)
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), 7, map, _Walk.new(), CalmAreas.new(),
			null, Callable())
	context.use_the_run([], [], 0)
	var seal := EventPlan.new(Shipped.rows().by_id("construction"), map.tile_to_world(Vector2i(20, 20)))
	var standing: Array[EventPlan] = [seal]
	context.use_what_stands(standing)
	var placed := EventPlan.new(Shipped.rows().by_id("cafe_tables"), map.tile_to_world(Vector2i(30, 30)))
	context.events().add(placed)
	context.use_the_judge_of_her_lines(judge)
	var blower := EventPlan.new(Shipped.rows().by_id("leaf_blower"), map.tile_to_world(at))
	var elsewhere := EventPlan.new(Shipped.rows().by_id("leaf_blower"), map.tile_to_world(Vector2i(37, 43)))
	t.check(not context.keeps_the_routes(blower), "a plan the judge of her lines refuses is not kept")
	t.check(context.keeps_the_routes(elsewhere), "and one it lets stand is")
	t.check(judge.asks == 2 and judge.asked_among.size() == 2 and judge.asked_among.has(seal)
			and judge.asked_among.has(placed),
			"each is asked among the plan placed and the one that stands (%d asks, %d plans)"
			% [judge.asks, judge.asked_among.size()])

## **The dawn's two judges ask one ground** (`DawnContext.rules()` and the judge of her lines that
## `keeps_the_routes()` asks): a stand-in ground handed to the context answers both, so each ask of either
## reaches it. A dawn whose two judges derived a ground each would leave this one unasked by one of them, and
## the flood would be done twice.
func _test_the_two_judges_of_a_dawn_share_one_line_ground(t: TestRunner) -> void:
	var map := StreetMap.full()
	# On the upper sidewalk of a street running across, past its corner: a rule about the ground asked before the line rule lets
	# him stand there.
	var at := Lattices.game().box_origin(Vector2i.ONE * 2) + Vector2i(Lattices.game().box_size().x + 4, 0)
	var ground := FakeRouteLineGround.new().touching([0] as Array[int])
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), 7, map, _Walk.new(), CalmAreas.new(),
			null, Callable())
	context.use_the_run([], [], 0)
	context.use_the_line_ground(ground)
	var none: Array[EventPlan] = []
	var blower := EventPlan.new(Shipped.rows().by_id("leaf_blower"), map.tile_to_world(at))
	context.rules().room(blower, GameEnums.BlockerRole.WALL, at, none, none)
	var after_the_rules := ground.log().size()
	t.check(after_the_rules > 0, "the day's rules ask the ground the dawn was handed (%d asks)" % after_the_rules)
	context.keeps_the_routes(blower)
	t.check(ground.log().size() > after_the_rules,
			"and so does the judge of her lines, which a ground of its own would leave unasked (%d asks)"
			% ground.log().size())

## **The rules a dawn places by ask the plan builder's pictures**, so a day puts nobody behind a parked vehicle: a
## dawn that leaves them out allows the man behind the van.
func _test_a_dawns_rules_ask_the_plan_builders_pictures(t: TestRunner) -> void:
	var map := StreetMap.full()
	var builder := PlanBuilder.new(map, EventInstance.mover_for, StreetInvalidation.room_around,
			DrawnBoxesByRow.new())
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), 7, map, _Walk.new(), _Areas.new(),
			builder, Callable())
	var answers := DrawnBoxesByRow.answers_of(context.rules(), map)
	t.check(not answers["man_behind"] and not answers["van_in_front"],
			"a day puts neither a man behind a van nor a van in front of a man (%s)" % [answers])
	t.check(answers["man_in_front"], "and allows the two where nothing is covered")
