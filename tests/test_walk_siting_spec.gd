extends RefCounted
## **What is sited after dawn keeps the walk's own home-street rule** (`DaySpec.keeps_the_home_streets_clear()`),
## not always a day's: the placement context the events ask for after dawn
## (`WalkSiting`, made by the `SitingMaker` the events are handed) refuses the street her front door opens onto on a walk that holds
## the home's streets, as the dawn placement does, and offers it on a walk that does not (the escape's
## city, which sets off from the service exit). The rule is the ground's a siting is handed
## (`RowGround`): the day's own, made at dawn under the day's spec and handed on with the walk, or,
## for a walk no dawn planned, one the events make under the spec the manager was handed
## (`EventManager.start_day()`, `use_the_spec()`), never the manager's own.
##
## What a ground refuses under the rule (`RowGround.tiles_for()`) is the suites' that ask it of a
## city; `tests/test_event_manager.gd` holds that a day's walk carries the dawn's ground and that the
## siting made at the day's start asks it, and this suite holds the rule is read off the walk's spec,
## and that every siting `EventsAhead` needs (the day's, a rigged route's and a mast's) is asked of
## the maker it is handed, with the walk's ground. **Every case stands on one drawn city**
## (`DrawnStreetMap`: the streets and her home on a block, so a home street exists and the rule has
## ground to keep or offer), since what is asked is whether the rule is read off the walk's spec,
## and the two rules differ on that city's ground (the cases that compare them check it, so they are
## never vacuous); no seed is pinned. It builds a real `EventManager` over that city for the first
## case, which asks the manager through its face (`use_the_spec()`, `queue_a_mast()`), and builds the parts it hands `EventsAhead` (the world, streaming, spawner
## and board) the way `EventManager._init()` does for the second: `EventsAhead` is the module
## under test, the maker is a fake.
## The director is real in the siting cases (a rigged route needs its route bag), over that map; in
## the hand-off case it is a fake that records what it is handed (`_RecordingDirector`). The siting
## the fake maker answers is a stand-in (`FakeWalkSiting`), so no siting is built over a city.
## **One case runs the real `SitingMaker`** over the drawn streets, with a fake of the pictures' boxes
## (`DrawnBoxesByRow`): the maker hands what it makes the plan builder's pictures, and only the siting it makes can be
## asked whether it did.

const DAY := 1
## The block her home stands on, in the drawn city.
const HOME_BLOCK := Vector2i(5, 5)
## The first day a poster crew is on the catalogue (`EventCatalogue._poster_crew()`).
const CREW_DAY := 4

## The drawn city every case stands on: the streets, with her home on `HOME_BLOCK`.
static func _city() -> CityMap:
	return DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK)

## A sidewalk tile halfway along the home block's west side, where she may stand and its street runs on open both
## ways: a pursuer is sent at her only from where his way is open.
static func _on_her_street(map: CityMap) -> Vector2i:
	var block := map.lattice().block_rect(HOME_BLOCK)
	return Vector2i(block.position.x - 1, block.get_center().y)

func run(t: TestRunner) -> void:
	_test_the_director_reads_the_rule_off_the_walks_spec(t)
	_test_the_events_ask_the_maker_they_are_handed_for_every_siting(t)
	_test_the_scans_a_rigging_asks_are_done_ahead_where_the_day_has_a_siting(t)
	_test_the_scans_of_a_row_a_unit_may_hand_her_walk_are_done_at_the_start(t)
	_test_a_walk_hands_the_director_what_its_spec_lets_it_send(t)
	_test_a_given_walk_sites_over_the_tree_it_is_handed(t)
	_test_the_escape_buildings_spec_holds_the_streets_and_sends_no_pursuer(t, _city())
	_test_what_is_sited_after_dawn_asks_the_plan_builders_pictures(t)

func _test_the_director_reads_the_rule_off_the_walks_spec(t: TestRunner) -> void:
	var map: CityMap = _city()
	var def := Shipped.rows().by_id("burning_building")
	var holds_it := EventScheduler.row_ground(map, null, true).tiles_for(def)
	var leaves_it := EventScheduler.row_ground(map, null, false).tiles_for(def)
	t.check(holds_it != leaves_it,
			"the two rules differ on this city's ground (there was a rule to keep)")
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.in_the_city(map))
	manager.setup(RunState.new())
	var maker := FakeSitingMaker.new(FakeWalkSiting.new())
	manager.use_sitings(maker)
	var offered: Array[Vector2i] = [Vector2i(1, 1)]
	manager.use_the_spec(DaySpec.for_day(DAY))
	manager.queue_a_mast(offered)
	t.check(maker.made.size() == 1
			and (maker.made[0][2] as RowGround).tiles_for(def) == holds_it,
			"a day's spec holds the home's streets after dawn")
	manager.use_the_spec(DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS))
	manager.queue_a_mast(offered)
	t.check(maker.made.size() == 2
			and (maker.made[1][2] as RowGround).tiles_for(def) == leaves_it,
			"and the escape city's spec does not, as its dawn placement does not")
	manager.free()

## **The escape building's spec splits the two settings** the day's and the escape city's spec
## keep alike: it holds the home's streets (the ground its siting is asked on keeps the street)
## and sends no poster pursuer (a torn poster there sends nobody, where a day's sends one). A
## swap of the two settings in `EventsAhead.use_the_walk_of()` fails here and nowhere else.
func _test_the_escape_buildings_spec_holds_the_streets_and_sends_no_pursuer(
		t: TestRunner, map: CityMap) -> void:
	var def := Shipped.rows().by_id("burning_building")
	var holds_it := EventScheduler.row_ground(map, null, true).tiles_for(def)
	var building := DaySpec.for_section(DaySpec.Section.BUILDING, RunConfig.FINALE_LENGTH_SECONDS)
	var asked := 0
	var pursuers := {}
	for spec: DaySpec in [DaySpec.for_day(DAY), building]:
		var manager := EventManager.new(Shipped.rows(),
				EventSurroundings.new().in_the_city(map))
		manager.setup(RunState.new())
		var maker := FakeSitingMaker.new(FakeWalkSiting.new())
		manager.use_sitings(maker)
		var her := Node2D.new()
		t.add_child(her)
		her.global_position = map.tile_to_world(_on_her_street(map))
		manager.use_player(her)
		manager.use_the_spec(spec)
		var offered: Array[Vector2i] = [Vector2i(1, 1)]
		manager.queue_a_mast(offered)
		manager.send_a_pursuer()
		pursuers[spec] = manager.pending_warnings().size()
		if spec == building:
			asked = maker.made.size()
			t.check(asked == 1 and (maker.made[0][2] as RowGround).tiles_for(def) == holds_it,
					"the building's spec holds the home's streets after dawn")
		manager.use_player(null)
		her.free()
		manager.free()
	t.check(pursuers[building] == 0, "and a torn poster under it sends no pursuer (%d warnings)"
			% pursuers[building])
	t.check(pursuers.values().max() == 1 and pursuers.values().min() == 0,
			"where a day's spec does send one, so the pursuer's absence is the spec's (%s)"
			% [pursuers.values()])

## **The scans a rigged route asks of its row are done ahead** (`EventsAhead.prepare_her_route_for()`,
## asked at the dawn of the day whose mark unlocks the task that rigs): the day's siting is asked to
## prepare the row's ground, a row her route's bag is sent ahead by itself has none to scan, and a
## day with no siting makes none for it, since the context grows a corridor a day with nothing left
## for her walk never reads. The siting is a stand-in that records the rows it was asked to prepare,
## handed in through the maker as the game hands the real one. **The walk's plans are read ahead with
## them** (`WalkSiting.read_the_walk_ahead()`), once for the call, since the siting that lays the row
## judges it among them.
func _test_the_scans_a_rigging_asks_are_done_ahead_where_the_day_has_a_siting(t: TestRunner) -> void:
	var map: CityMap = _city()
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map))
	world.use_run(RunState.new())
	var board := WarningBoard.new(world)
	var spawner := EventSpawner.new(world, board)
	var streaming := EventStreaming.new(world, spawner, WalkEvents.new())
	var tree := FakeRouteTree.new(map)
	var walk := FakeWalkEvents.new()
	var plans: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("burning_building"), Vector2.INF)]
	walk.set_plans(plans)
	var siting := FakeWalkSiting.new()
	var maker := FakeSitingMaker.new(siting)
	var ahead := EventsAhead.new(world, streaming, spawner, board, walk)
	var director := EventDirector.new(Shipped.rows(), map, world.navigator())
	ahead.use_director(director, null)
	ahead.use_sitings(maker)
	ahead.use_the_walk_of(_spec_that(true))
	ahead.start_day(DAY, tree)
	var mast := Shipped.rows().mast()
	var ids: Array[String] = [mast.id()]
	var before := siting.prepared.size()
	var reads := siting.walk_reads
	ahead.prepare_her_route_for(ids)
	var prepared: EventDef = siting.prepared.back()
	t.check(siting.walk_reads == reads + 1,
			"and the walk's plans are read ahead, once (%d reads)" % [siting.walk_reads - reads])
	t.check(siting.prepared.size() == before + 1 and prepared.id() == mast.id(),
			"a day with a siting has its row's ground prepared ahead (%d rows, %d before)"
			% [siting.prepared.size(), before])
	t.check(siting.prepared.back() == director.routed_row(mast.id(), 0),
			"the row prepared is the one her route's bag would make, which the rigging reads, and "
			+ "not the catalogue's own, whose ground is another question")
	t.check(prepared != mast and not prepared.ground_kinds().is_empty(),
			"the mast's copy carries the sidewalk and the square it is offered")
	var sent_row := Shipped.rows().by_id("dog_walker")
	t.check(sent_row.is_sent_ahead(), "the row asked about is one the director sends ahead")
	var sent: Array[String] = [sent_row.id()]
	ahead.prepare_her_route_for(sent)
	t.check(siting.prepared.size() == before + 1 and siting.walk_reads == reads + 1,
			"a row the director sends by itself has no ground to prepare and no plans to read ahead")
	walk.set_plans([] as Array[EventPlan])
	ahead.start_day(DAY, tree)
	var made := maker.made.size()
	before = siting.prepared.size()
	ahead.prepare_her_route_for(ids)
	t.check(maker.made.size() == made and siting.prepared.size() == before,
			"a day with none leaves it to the rigging: no siting is made, nothing prepared")

## **The scans the first row a unit hands to her walk asks are done at the walk's start**
## (`EventsAhead.start_day()`): on a day whose catalogue has a row a unit may hand over (the poster
## crew, from day 4) the siting is made and asked to prepare it, and **the director is handed none**
## by it, since it is handed one when the first row comes over. A day without such a row makes none. **A rigged route asked before any crew is handed takes the
## siting the start made** (`EventsAhead._the_days_siting()`), so the saving is not paid again in the
## touch.
func _test_the_scans_of_a_row_a_unit_may_hand_her_walk_are_done_at_the_start(t: TestRunner) -> void:
	var map: CityMap = _city()
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map))
	world.use_run(RunState.new())
	var board := WarningBoard.new(world)
	var spawner := EventSpawner.new(world, board)
	var streaming := EventStreaming.new(world, spawner, WalkEvents.new())
	var tree := FakeRouteTree.new(map)
	var walk := FakeWalkEvents.new()
	var siting := FakeWalkSiting.new()
	var maker := FakeSitingMaker.new(siting)
	var ahead := EventsAhead.new(world, streaming, spawner, board, walk)
	var director := _RecordingDirector.new(Shipped.rows(), map, world.navigator())
	ahead.use_director(director, null)
	ahead.use_sitings(maker)
	ahead.use_the_walk_of(_spec_that(true))
	walk.set_plans([] as Array[EventPlan])
	ahead.start_day(DAY, tree)
	t.check(maker.made.is_empty() and siting.prepared.is_empty(),
			"a day with no row a unit may hand to her walk makes no siting at its start")
	var crew := Shipped.rows().by_id("poster_crew")
	ahead.start_day(CREW_DAY, tree)
	t.check(maker.made.size() == 1 and siting.prepared.has(crew),
			"a day with one has its siting made and the crew's ground prepared at its start (%d made)"
			% maker.made.size())
	t.check(director.sitings.back() == null,
			"and the director is handed no siting by it")
	# The mark's touch rigs her route before any crew is handed: it takes the prepared siting.
	var rigger := _RiggingDirector.new(Shipped.rows(), map, world.navigator())
	ahead.use_director(rigger, null)
	maker.made.clear()
	siting.prepared.clear()
	ahead.start_day(CREW_DAY, tree)
	var rigged := ahead.rig_her_route([Shipped.rows().mast().id()], 4)
	t.check(not rigged.is_empty() and maker.made.size() == 1,
			"a rigged route takes the siting made at the start and asks no second (%d asks, %d marbles)"
			% [maker.made.size(), rigged.size()])
	t.check(rigger.rigged_with.size() == 1 and rigger.rigged_with[0] == siting,
			"and the director is handed that siting, with the crew's ground already prepared on it")
	t.check(siting.prepared.has(crew), "the crew's row was prepared on it at the start")
	ahead.prepare_her_route_for([Shipped.rows().mast().id()] as Array[String])

## **Every siting `EventsAhead` needs is asked of the maker it is handed**, with the walk's ground:
## at the day's start when a plan is left for her walk, on a rigged route (`rig_her_route()`) and for
## a mast (`queue_a_mast()`) of a day with none. The ground is the walk's own where the walk carries
## one, and where it carries none a ground made under the home-street rule the walk was started
## under (`EventsAhead.use_the_walk_of()`). Neither the ground nor the maker shows in any siting's
## answers, so the maker is a fake that records what it was asked, handed in as the game hands the
## real one (`EventsAhead.use_sitings()`). A siting no caller asks of the maker is a siting made by
## the class itself, which this holds cannot happen. A rigged route is not asked on a
## walk that does not hold the home's streets: that walk (the escape's city) has no route bag, so
## nothing rigs it.
func _test_the_events_ask_the_maker_they_are_handed_for_every_siting(t: TestRunner) -> void:
	var map: CityMap = _city()
	var def := Shipped.rows().by_id("burning_building")
	var holds_it := EventScheduler.row_ground(map, null, true).tiles_for(def)
	var leaves_it := EventScheduler.row_ground(map, null, false).tiles_for(def)
	t.check(holds_it != leaves_it, "the two rules differ on this city's ground (there was a rule to keep)")
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map))
	world.use_run(RunState.new())
	var board := WarningBoard.new(world)
	var spawner := EventSpawner.new(world, board)
	var streaming := EventStreaming.new(world, spawner, WalkEvents.new())
	var tree := FakeRouteTree.new(map)
	var walk := FakeWalkEvents.new()
	var fire := EventPlan.new(Shipped.rows().by_id("burning_building"), Vector2.INF)
	var plans: Array[EventPlan] = [fire]
	walk.set_plans(plans)
	var siting := FakeWalkSiting.new()
	var maker := FakeSitingMaker.new(siting)
	var ahead := EventsAhead.new(world, streaming, spawner, board, walk)
	ahead.use_director(EventDirector.new(Shipped.rows(), map, world.navigator()),
			null)
	ahead.use_sitings(maker)
	ahead.use_the_walk_of(_spec_that(true))
	ahead.start_day(DAY, tree)
	t.check(maker.made.size() == 1,
			"a day with a plan left for her walk asks the maker once at its start (%d)"
			% maker.made.size())
	if maker.made.size() == 1:
		t.check(maker.made[0][0] == DAY and maker.made[0][1] == tree,
				"for that day, over the day's tree")
		t.check((maker.made[0][2] as RowGround).tiles_for(def) == holds_it,
				"on a ground that keeps off the home street, the spec holding the home's streets")
	var rigged := ahead.rig_her_route([Shipped.rows().mast().id()], 4)
	t.check(not rigged.is_empty() and maker.made.size() == 1,
			"a rigged route asks no second siting while the day has one (%d asks, %d marbles)"
			% [maker.made.size(), rigged.size()])
	# A day with nothing left for her walk has no siting until a rig or a mast asks for one.
	walk.set_plans([] as Array[EventPlan])
	ahead.start_day(DAY, tree)
	var before := maker.made.size()
	ahead.rig_her_route([Shipped.rows().mast().id()], 4)
	t.check(maker.made.size() == before + 1,
			"a rigged route of a day with none asks the maker for one (%d asks, %d before)"
			% [maker.made.size(), before])
	t.check(maker.made.size() == before + 1
			and (maker.made.back()[2] as RowGround).tiles_for(def) == holds_it,
			"on a ground that keeps off the home street where the spec holds the home's streets")
	ahead.use_the_walk_of(_spec_that(true))
	ahead.start_day(DAY, tree)
	before = maker.made.size()
	var offered: Array[Vector2i] = [Vector2i(1, 1)]
	ahead.queue_a_mast(offered)
	t.check(maker.made.size() == before + 1,
			"a mast queued on a day with none asks the maker for one (%d asks, %d before)"
			% [maker.made.size(), before])
	# The ground each ask was given: the walk's where it carries one, else the home-street rule's.
	var carried := EventScheduler.row_ground(map, null, true)
	var carrying := _CarryingWalk.new(carried)
	var carried_asks := FakeSitingMaker.new(siting)
	var on_a_carried_walk := EventsAhead.new(world, streaming, spawner, board, carrying)
	on_a_carried_walk.use_sitings(carried_asks)
	on_a_carried_walk.use_director(EventDirector.new(Shipped.rows(), map,
			world.navigator()), null)
	on_a_carried_walk.use_the_walk_of(_spec_that(false))
	on_a_carried_walk.queue_a_mast(offered)
	t.check(carried_asks.made.size() == 1 and carried_asks.made[0][2] == carried,
			"a walk that carries a ground has it handed, whatever the spec holds")
	var holding := _the_ground_asked_of(maker, ahead, true, offered)
	var not_holding := _the_ground_asked_of(maker, ahead, false, offered)
	t.check(holding.tiles_for(def) == holds_it,
			"a walk of a spec that holds the home's streets is handed a ground that keeps off the home street")
	t.check(not_holding.tiles_for(def) == leaves_it,
			"and one that does not hold them is handed a ground that offers it")

## **A walk placed whole sites over the tree it was placed against**
## (`EventsAhead.start_a_given_walk()`'s `tree`): a mast queued on it asks the maker for a
## siting over that very tree, never over null, which makes the maker grow one again
## (`SitingMaker.make()`); a walk handed none asks with null, and does not keep the tree of
## a walk before it.
func _test_a_given_walk_sites_over_the_tree_it_is_handed(t: TestRunner) -> void:
	var map: CityMap = _city()
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map))
	world.use_run(RunState.new())
	var board := WarningBoard.new(world)
	var spawner := EventSpawner.new(world, board)
	var streaming := EventStreaming.new(world, spawner, WalkEvents.new())
	var maker := FakeSitingMaker.new(FakeWalkSiting.new())
	var ahead := EventsAhead.new(world, streaming, spawner, board, FakeWalkEvents.new())
	ahead.use_director(EventDirector.new(Shipped.rows(), map, world.navigator()),
			null)
	ahead.use_sitings(maker)
	ahead.use_the_walk_of(_spec_that(true))
	var tree := FakeRouteTree.new(map)
	var offered: Array[Vector2i] = [Vector2i(1, 1)]
	ahead.start_a_given_walk(DAY, tree)
	ahead.queue_a_mast(offered)
	t.check(maker.made.size() == 1 and maker.made[0][1] == tree,
			"a mast queued on a walk handed a tree is sited over it (%d asks)"
			% maker.made.size())
	ahead.start_a_given_walk(DAY)
	ahead.queue_a_mast(offered)
	t.check(maker.made.size() == 2 and maker.made[1][1] == null,
			"and on the next walk, handed none, over none: the first walk's tree is not kept")

## **Both starts of a walk hand the director what its spec lets it send**
## (`DaySpec.director_sends()`), not the day's number: a recording director is handed what
## `EventsAhead.start_day()` (a day's) and `start_a_given_walk()` (a walk placed whole) pass it.
## The escape city's spec hands `SENT_AHEAD_ROWS_OF_ITS_PLAN` on day 1 (the direct boot's day) and
## day 14 (a run's) with the share of the wait it names, and a day's hands the ordinary rows with
## all of it. What the director does with the values is `test_event_director.gd`'s.
func _test_a_walk_hands_the_director_what_its_spec_lets_it_send(t: TestRunner) -> void:
	var map: CityMap = _city()
	var escape := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
			.in_the_city(map))
	world.use_run(RunState.new())
	var board := WarningBoard.new(world)
	var spawner := EventSpawner.new(world, board)
	var streaming := EventStreaming.new(world, spawner, WalkEvents.new())
	var ahead := EventsAhead.new(world, streaming, spawner, board, FakeWalkEvents.new())
	var director := _RecordingDirector.new(Shipped.rows(), map, world.navigator())
	ahead.use_director(director, null)
	ahead.use_sitings(FakeSitingMaker.new(FakeWalkSiting.new()))
	ahead.use_the_walk_of(DaySpec.for_day(1))
	ahead.start_a_given_walk(1)
	ahead.start_day(1, null)
	var ordinary := DaySpec.DirectorSends.THE_DAYS_ROWS
	t.check(director.handed == [ordinary, ordinary],
			"both starts of an ordinary day's walk hand the ordinary rows (%s)" % [director.handed])
	director.handed.clear()
	ahead.use_the_walk_of(escape)
	for day: int in [1, Tuning.RUN_LENGTH_DAYS]:
		ahead.start_a_given_walk(day)
		ahead.start_day(day, null)
	var trucks := DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN
	t.check(director.handed == [trucks, trucks, trucks, trucks],
			"the escape city's walk hands the rows of its own plan on day 1 and day 14, by either "
			+ "start (%s)" % [director.handed])
	var share := escape.handout_wait_share()
	t.check(director.shares == [1.0, 1.0, share, share, share, share],
			"and each start hands the director the share of the wait its spec names (%s)"
			% [director.shares])

## A director that records the siting each `rig_her_route()` is handed, and rigs as it does.
class _RiggingDirector extends EventDirector:
	var rigged_with: Array[WalkSiting] = []

	## Overrides EventDirector.rig_her_route.
	func rig_her_route(ids: Array[String], size: int, heat: int = 0,
			siting: WalkSiting = null, just_ahead := false) -> Array:
		rigged_with.append(siting)
		return super(ids, size, heat, siting, just_ahead)

## A director that records the `sends` and the siting each `start_day()` is handed and does nothing else.
class _RecordingDirector extends EventDirector:
	var handed: Array[DaySpec.DirectorSends] = []
	var shares: Array[float] = []
	var sitings: Array[WalkSiting] = []

	## Overrides EventDirector.start_day.
	func start_day(_day: int, _walk: WalkEvents, _rng: RandomNumberGenerator,
			sends: DaySpec.DirectorSends, siting: WalkSiting = null, _heat: int = 0,
			wait_share := 1.0) -> void:
		handed.append(sends)
		sitings.append(siting)
		shares.append(wait_share)

## A walk's spec that holds the home's streets (a day's), or one that does not (the escape's).
func _spec_that(holds: bool) -> DaySpec:
	if holds:
		return DaySpec.for_day(DAY)
	return DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)

## The ground a mast queued on a day with no siting is made over, under `holds`.
func _the_ground_asked_of(maker: FakeSitingMaker, ahead: EventsAhead, holds: bool,
		offered: Array[Vector2i]) -> RowGround:
	ahead.use_the_walk_of(_spec_that(holds))
	ahead.start_a_given_walk(DAY)
	ahead.queue_a_mast(offered)
	return maker.made.back()[2] as RowGround

## A walk that carries the ground its dawn made.
class _CarryingWalk extends FakeWalkEvents:
	var _carried: RowGround

	func _init(ground_carried: RowGround) -> void:
		_carried = ground_carried

	## Overrides WalkEvents.ground.
	func ground() -> RowGround:
		return _carried

## **What is sited while she walks asks the plan builder's pictures too** (`SitingMaker`): a man offered the tile
## behind a standing van and then an open one is laid on the open one.
func _test_what_is_sited_after_dawn_asks_the_plan_builders_pictures(t: TestRunner) -> void:
	var map := StreetMap.full()
	var world := EventWorld.new(EventSurroundings.new().reading(Shipped.rows()).in_the_city(map))
	world.use_run(RunState.new())
	world.use_plan_builder(PlanBuilder.new(map, EventInstance.mover_for, StreetInvalidation.room_around,
			DrawnBoxesByRow.new()))
	var behind := DrawnBoxesByRow.a_tile(map)
	var open := behind + Vector2i(0, 12)
	var walk := WalkEvents.new()
	walk.take([EventPlan.new(Shipped.rows().by_id("delivery_van"),
			map.tile_to_world(behind) + DrawnBoxesByRow.BELOW)] as Array[EventPlan])
	var ground := EventScheduler.row_ground(map, null, false)
	var siting := SitingMaker.new(world, walk).make(DAY, null, ground, true)
	var man := Shipped.rows().by_id("leaf_blower")
	t.check(not siting.lay_among(EventPlan.new(man, Vector2.ZERO), [behind] as Array[Vector2i]),
			"a man is not sited behind a standing van")
	t.check(siting.lay_among(EventPlan.new(man, Vector2.ZERO), [open] as Array[Vector2i]),
			"and is sited where nothing covers him")
