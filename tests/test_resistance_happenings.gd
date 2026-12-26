extends RefCounted
## `ResistanceHappenings`, what the resistance's story puts in the street besides the task, checked
## with no city: the happenings are handed a stand-in for the day's events (`FakeEventManager`) and
## for the fronts the story changes (`FakeCityFronts`), as `ResistanceDirector.setup()` hands them
## the city's, and a run of the suite's own.
##
## Day 11's market goes where the day's route tree says she is heading: the suite hands the happenings a
## `FakeRouteTree` that names the cells ahead of her, so what is checked is that the happenings ask
## the tree and board up the block whose frontage those cells reach, not the nearer block they would
## fall back to.
##
## The map is drawn by hand (`DrawnStreetMap.drawn()`; no generated city was read off for it), so no seed
## is pinned and a change to the generator cannot move a case: `HOME_BLOCK`, `NEARER_MARKET` and
## `FURTHER_MARKET` are fixed blocks, and what links them to what the cases need is the premise check of
## the market case (both market blocks out of her sight, the first nearer). The drawn city holds the streets of a full-size map, her home on one block with its
## doorstep and the street in front of it (`HOME_BLOCK`), and, for day 11's market, two commercial blocks
## whose arcs wait to board up (`NEARER_MARKET`, `FURTHER_MARKET`), each planned the way the generator
## plans one (`BlockPlan`, a commercial start then `BOARDED_UP` on a later day). What the drawn map lacks
## is the day the generator plans, calm ground and the crowd's walk; no case here asks for them. The
## cases that check the raid's view are handed a siting built over the map (`SpawnSiting.new()`) with
## a view they aim; the others are handed none, which the happenings read as none (`setup()`), so
## what holds the raid back there is her distance from her door alone. The real door's picture once
## sealed is the city's (`tests/test_home_block.gd`).

## The block she lives on, in the drawn city.
const HOME_BLOCK := Vector2i(4, 3)
## The two blocks day 11's market can be: both commercial today, both boarding up on a later day, both
## out of sight of her door (`OUT_OF_SIGHT`), the second further from it than the first.
const NEARER_MARKET := Vector2i(7, 3)
const FURTHER_MARKET := Vector2i(9, 8)
## The day the two market blocks' arcs board them up, after day 11 so that each is waiting.
const BOARDING_DAY := 13
## The seed of the suite's own run, which the cases here read nothing from.
const RUN_SEED := 2
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_the_pages_of_a_day_are_held_on_that_day_alone(t)
	_test_the_raid_seals_her_street_door(t)
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2), Lattices.of(8, 2, 3, 2)]:
		_test_the_raid_waits_at_her_building_with_the_doorstep_open(t, lattice)
	_test_the_raid_waits_for_the_patrol_cars_beat_to_be_out_of_her_view(t)
	_test_the_raid_waits_for_each_van_to_be_out_of_her_view(t)
	_test_the_market_goes_where_the_route_tree_says_she_is_heading(t, GroundRules.plain(), Vector2.RIGHT)
	_test_the_market_goes_where_the_route_tree_says_she_is_heading(t, GroundRule.new(GroundRule.LEAST, 1.0), Vector2.DOWN)
	_test_the_column_stands_in_a_lane_of_the_main_road_whose_width_is_its_own(t)
	_test_the_column_has_room_for_all_its_trucks(t)
	_test_the_market_falls_back_to_the_nearest_block_out_of_her_sight(t)
	_test_the_market_waits_while_she_can_see_it(t)
	_test_the_neighbors_window_is_boarded_from_day_eleven(t)

## The raid's vans are drawn on the day of the raid, the men carrying the barrier's poles on the day of the park and the
## army's trucks on every day their row may be drawn, so each page is held on those days alone (`ResistanceHappenings.pages_of()`).
func _test_the_pages_of_a_day_are_held_on_that_day_alone(t: TestRunner) -> void:
	var the_armys: Array[int] = []
	for day in range(Shipped.rows().by_id("military_convoy").own_first_day(), Tuning.RUN_LENGTH_DAYS + 1):
		the_armys.append(day)
	var alone: Dictionary[StringName, Array] = {CarriedPoles.ATLAS_GROUP: [ResistanceSteps.swing_day()],
			VehicleKit.of(&"riot_van").page(): [ResistanceSteps.NEIGHBOR_DAY], VehicleKit.of(&"army_truck").page(): the_armys}
	for page in alone:
		var days: Array[int] = []
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			if page in ResistanceHappenings.pages_of(day):
				days.append(day)
		t.check(days == alone[page], "%s is held on its own days alone (%s)" % [page, days])

## Her street door: ordinary at day 10's start, sealed the moment the raid actually arrives, out
## of her sight (PLAYTEST-131), and the scar it leaves is what every later day and a reloaded save
## read it from (`City._sync_home_door()`).
func _test_the_raid_seals_her_street_door(t: TestRunner) -> void:
	var map := _drawn_city()
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	run_state.header().set_day(ResistanceSteps.NEIGHBOR_DAY)
	var events := FakeEventManager.new()
	var fronts := FakeCityFronts.new()
	var happenings := ResistanceHappenings.new()
	happenings.setup(Shipped.rows(), map, run_state, events, DayStreets.new(), fronts,
			null, null)
	happenings.start_day(ResistanceSteps.NEIGHBOR_DAY)
	t.check(fronts.seals() == 0, "the door is ordinary at day 10's start")
	var door := map.doorstep_world_position()
	happenings.tick(STEP, door + Vector2(0.0, Tuning.OUT_OF_SIGHT + 64.0), Vector2.ZERO)
	t.check(fronts.seals() == 1, "and sealed the moment the raid arrives, out of her sight")
	var sealed := false
	for scar in run_state.attempt_spend().scars():
		if String(scar["id"]) == City.SEALED_DOOR_SCAR:
			sealed = true
	t.check(sealed, "which leaves a scar for every later day to read")
	events.free()

## Day 11: **the market is boarded up where the route tree says she is going.** Two blocks wait to
## board up, both out of her sight; the tree names a cell of the one further from her, so that is the
## one that goes, and the nearer one, which the happenings fall back to when the tree says nothing
## (`ResistanceHappenings._market_out_of_her_sight()`), stays as it is. She walks `heading` under `rule`: down the
## screen at the least share of speeds she is seen to go slower than `Tuning.AHEAD_MIN_SPEED`, and has chosen her way
## after as long, since she covers her walk.
func _test_the_market_goes_where_the_route_tree_says_she_is_heading(t: TestRunner, rule: GroundRule,
		heading: Vector2) -> void:
	var map := _drawn_city(Lattices.under(rule))
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	run_state.header().set_day(ResistanceHappenings.MARKET_DAY)
	var state := run_state.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(map.plans_by_block(), ResistanceHappenings.MARKET_DAY)
	var door := map.doorstep_world_position()
	var nearer := NEARER_MARKET
	var further := FURTHER_MARKET
	t.check(_distance_to_rect(door, _frontage_of(map, nearer)) >= Tuning.OUT_OF_SIGHT
			and _distance_to_rect(door, _frontage_of(map, nearer))
			< _distance_to_rect(door, _frontage_of(map, further)),
			"both blocks are out of her sight and the first is nearer, or this test checks nothing")
	var frontage := _frontage_of(map, further)
	var cell := map.route_cells().cell_of(map.world_to_tile(frontage.get_center()))
	var tree := FakeRouteTree.new(map).set_cells_ahead({cell: 100.0})
	t.check(frontage.has_point(tree.cell_centre(cell)),
			"the cell the tree names lies in the further block's frontage")
	var streets := DayStreets.new()
	var no_closures: Array[RoadClosure] = []
	streets.begin_day(tree, null, no_closures)
	var events := FakeEventManager.new()
	var happenings := ResistanceHappenings.new()
	happenings.setup(Shipped.rows(), map, run_state, events, streets,
			FakeCityFronts.new(), null, null)
	happenings.start_day(ResistanceHappenings.MARKET_DAY)
	happenings.tick(EventDirector.ON_HER_WAY_AFTER, door, rule.travel().step(heading, Tuning.WALK_SPEED))
	t.check(state.purpose_of(map.plans_by_block(), further) == GameEnums.BlockPurpose.BOARDED_UP,
			"under %s, the block the tree's cells reach is boarded up" % rule.words())
	t.check(state.purpose_of(map.plans_by_block(), nearer) == GameEnums.BlockPurpose.COMMERCIAL,
			"and the nearer block, which the happenings fall back to, is not")
	events.free()

## Day 10's raid: vans at her building and a patrol, arriving only once she is out of sight of her
## door, and never on her own sidewalk — the doorstep stays reachable along it. The siting the
## raid is held to is built over the map with a view the case aims (`SpawnSiting.new()`), as the
## game builds it over the city's.
func _test_the_raid_waits_at_her_building_with_the_doorstep_open(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _drawn_city(lattice)
	var view := VisibleView.new()
	var siting := SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return view)
	var events := FakeEventManager.new()
	var happenings := _raid_happenings(map, events, siting)
	var door := map.doorstep_world_position()
	var away := door + Vector2(0.0, Tuning.OUT_OF_SIGHT + 64.0)
	view.look(Rect2(), null)
	var before := events.instances()
	happenings.tick(STEP, door, Vector2.ZERO)
	t.check(_raid_since(events, before).is_empty(), "nothing arrives while she is at her door")
	view.look(Rect2(door - Vector2(400.0, 400.0), Vector2(800.0, 800.0)), null)
	happenings.tick(STEP, away, Vector2.ZERO)
	t.check(_raid_since(events, before).is_empty(), "or while any of it would be on screen")
	view.look(Rect2(), null)
	happenings.tick(STEP, away, Vector2.ZERO)
	var vans := 0
	var patrols := 0
	var door_tile := map.world_to_tile(door)
	var raid := _raid_since(events, before)
	for instance in raid:
		if instance.row_id() == "night_raid":
			vans += 1
			t.check(not instance.pursues(), "a van at her door does not hunt")
			t.check(instance.facing_now() == CrowdLanes.way_beside(map,
					map.world_to_tile(instance.global_position)),
					"and is parked the way the lane beside it goes (%s)" % instance.facing_now())
			for tile in EventSpawner.footprint_of(BodyStance.of(map, instance.row(),
					instance.global_position, Vector2.RIGHT)):
				t.check(tile.y > door_tile.y + Lattices.game().sidewalk() - 1,
						"a van's body is off her own sidewalk (%s)" % tile)
		elif instance.row_id() == "police_patrol":
			patrols += 1
			t.check(instance.ground_shape() != null, "the patrol car keeps its shape")
			t.check(instance.is_on_a_call(), "and it is on a call as it paces before her door")
			var road := lattice.across()
			var on := road.into_px(instance.global_position.y)
			var half := instance.row().vehicle_ground().half_width(false)
			t.check(road.lane(CrowdLanes.road_lane(road, -1.0)).line() == on, "on the line of its lane (%.1f px into the street, %.1f)" % [on, road.lane(CrowdLanes.road_lane(road, -1.0)).line()])
			t.check(on - half > road.sidewalk_px(), "and with its side off her sidewalk (%.1f px)" % (on - half - road.sidewalk_px()))
	t.check(vans == 2 and patrols == 1, "two vans and a patrol at her building (%d, %d)"
			% [vans, patrols])
	for instance in raid:
		events.retire(instance)
	before = events.instances()
	happenings.start_day(ResistanceSteps.NEIGHBOR_DAY + 1)
	happenings.tick(STEP, away, Vector2.ZERO)
	t.check(_raid_since(events, before).is_empty(), "and only on day 10")
	events.free()

## **The patrol car's beat is held to the view on its own**, apart from the vans. The beat
## runs `RAID_PATROL_REACH_TILES` either side of her door, further than the vans'
## `RAID_VAN_OFFSET_TILES`, so a view that holds one end of the beat and neither van is one only
## the patrol car's own check can refuse (`ResistanceHappenings._maybe_raid()`): the view is the
## car's own drawing box standing at the beat's far end, and the raid holds back; with the view
## looking at nothing the same tick brings it. The two premises are checked first, or the test
## would pass on the vans' check alone: neither van would be drawn in that view, and the car would.
func _test_the_raid_waits_for_the_patrol_cars_beat_to_be_out_of_her_view(t: TestRunner) -> void:
	var map := _drawn_city()
	var view := VisibleView.new()
	var siting := SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return view)
	var events := FakeEventManager.new()
	var happenings := _raid_happenings(map, events, siting)
	var door := map.doorstep_world_position()
	var door_tile := map.world_to_tile(door)
	var corridor := door_tile.y - Lattices.across().offset_at(door_tile.y)
	var far_side := corridor + Lattices.across().width() - Lattices.game().sidewalk()
	var lane := corridor + Lattices.game().sidewalk()
	var beat_end := map.tile_to_world(
			Vector2i(door_tile.x + ResistanceHappenings.RAID_PATROL_REACH_TILES, lane))
	var van_box := EventFootprints.footprint_of(Shipped.rows().by_id("night_raid"))
	var car_box := EventFootprints.footprint_of(Shipped.rows().by_id("police_patrol"))
	view.look(Rect2(beat_end + car_box.position, car_box.size), null)
	var van_in_view := false
	for side: int in [-1, 1]:
		var van_at := map.tile_to_world(
				Vector2i(door_tile.x + side * ResistanceHappenings.RAID_VAN_OFFSET_TILES, far_side))
		van_in_view = van_in_view or _would_show(siting, van_box, van_at)
	t.check(not van_in_view and _would_show(siting, car_box, beat_end),
			"the view holds the patrol car's far end and neither van, or this test checks the vans alone")
	var before := events.instances()
	var away := door + Vector2(0.0, Tuning.OUT_OF_SIGHT + 64.0)
	happenings.tick(STEP, away, Vector2.ZERO)
	t.check(_raid_since(events, before).is_empty(),
			"the raid waits while the patrol car's beat would be drawn in her view, the vans out of it")
	view.look(Rect2(), null)
	happenings.tick(STEP, away, Vector2.ZERO)
	t.check(_raid_since(events, before).size() == 3, "and arrives the moment none of it would be")
	events.free()

## **Each van is held to the view on its own**, apart from the patrol car's beat: the mirror of
## the beat's case above. The vans stand `RAID_VAN_OFFSET_TILES` either side of her door, nearer it
## than the beat's ends (`RAID_PATROL_REACH_TILES`), so a view that is one van's own drawing box
## holds neither end of the beat, and only the vans' check (`ResistanceHappenings._maybe_raid()`)
## can refuse it: the raid holds back while the view holds the van, and the same tick brings it with
## the view looking at nothing. Checked for each van with a view of its own, and the premises
## first, or the test would pass on the patrol car's check alone: the van would be drawn in that
## view and neither end of the beat would.
func _test_the_raid_waits_for_each_van_to_be_out_of_her_view(t: TestRunner) -> void:
	var map := _drawn_city()
	var door := map.doorstep_world_position()
	var door_tile := map.world_to_tile(door)
	var corridor := door_tile.y - Lattices.across().offset_at(door_tile.y)
	var far_side := corridor + Lattices.across().width() - Lattices.game().sidewalk()
	var lane := corridor + Lattices.game().sidewalk()
	var van_box := EventFootprints.footprint_of(Shipped.rows().by_id("night_raid"))
	var car_box := EventFootprints.footprint_of(Shipped.rows().by_id("police_patrol"))
	var away := door + Vector2(0.0, Tuning.OUT_OF_SIGHT + 64.0)
	for side: int in [-1, 1]:
		var view := VisibleView.new()
		var siting := SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return view)
		var events := FakeEventManager.new()
		var happenings := _raid_happenings(map, events, siting)
		var van_at := map.tile_to_world(
				Vector2i(door_tile.x + side * ResistanceHappenings.RAID_VAN_OFFSET_TILES, far_side))
		# The van's middle alone: its end lies beside the car at the end of its beat.
		view.look(Rect2(van_at + Vector2(van_box.get_center().x - 8.0, van_box.position.y),
				Vector2(16.0, van_box.size.y)), null)
		var beat_in_view := false
		for end: int in [-1, 1]:
			var beat_end := map.tile_to_world(Vector2i(
					door_tile.x + end * ResistanceHappenings.RAID_PATROL_REACH_TILES, lane))
			beat_in_view = beat_in_view or _would_show(siting, car_box, beat_end)
		t.check(_would_show(siting, van_box, van_at) and not beat_in_view,
				"the view holds the van at %d and neither end of the patrol car's beat, or this test checks the beat alone" % side)
		var before := events.instances()
		happenings.tick(STEP, away, Vector2.ZERO)
		t.check(_raid_since(events, before).is_empty(),
				"the raid waits while the van at %d would be drawn in her view, the beat out of it" % side)
		view.look(Rect2(), null)
		happenings.tick(STEP, away, Vector2.ZERO)
		t.check(_raid_since(events, before).size() == 3,
				"and arrives the moment the view moves off the van at %d" % side)
		events.free()

## Happenings on day 10 over `map`, handed `events` and `siting`, with its own run and the fronts
## stand-in, started.
func _raid_happenings(map: CityMap, events: FakeEventManager, siting: SpawnSiting) -> ResistanceHappenings:
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	run_state.header().set_day(ResistanceSteps.NEIGHBOR_DAY)
	var happenings := ResistanceHappenings.new()
	# The rows of the map's own streets, since a van stands at the curb of the street it is written for.
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
	happenings.setup(rows, map, run_state, events, DayStreets.new(),
			FakeCityFronts.new(), null, null, null, siting)
	happenings.start_day(ResistanceSteps.NEIGHBOR_DAY)
	return happenings

## Whether a drawing of `box` about its feet, standing at `at`, would be drawn in `siting`'s view.
func _would_show(siting: SpawnSiting, box: Rect2, at: Vector2) -> bool:
	return not siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, siting.ask_of_drawing(box), at)

## Day 10's raid as `events` holds it: the night raid's vans and the patrol car pacing between
## them, among the live instances that were not in `before` (an earlier `instances()`).
func _raid_since(events: FakeEventManager, before: Array[EventInstance]) -> Array[EventInstance]:
	var found: Array[EventInstance] = []
	for instance in events.instances():
		if instance in before or instance.is_gone():
			continue
		if instance.row_id() == "night_raid" or (instance.row_id() == "police_patrol"
				and instance.row().paces_a_beat()):
			found.append(instance)
	return found

## Day 11: **with the route tree naming nothing, the market is the nearest block out of her sight.**
## Two blocks wait to board up, both out of her sight, and the tree's cells reach neither; once the
## market's wait is over (`MARKET_GONE_BY`) the happenings take the block nearest her door, so the
## nearer one is boarded up and the further one is not (`ResistanceHappenings._market_out_of_her_sight()`).
func _test_the_market_falls_back_to_the_nearest_block_out_of_her_sight(t: TestRunner) -> void:
	var map := _drawn_city()
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	run_state.header().set_day(ResistanceHappenings.MARKET_DAY)
	var state := run_state.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(map.plans_by_block(), ResistanceHappenings.MARKET_DAY)
	var door := map.doorstep_world_position()
	t.check(_distance_to_rect(door, _frontage_of(map, NEARER_MARKET)) >= Tuning.OUT_OF_SIGHT
			and _distance_to_rect(door, _frontage_of(map, NEARER_MARKET))
			< _distance_to_rect(door, _frontage_of(map, FURTHER_MARKET)),
			"both blocks are out of her sight and the first is nearer, or this test checks nothing")
	var tree := FakeRouteTree.new(map).set_cells_ahead({})
	var streets := DayStreets.new()
	var no_closures: Array[RoadClosure] = []
	streets.begin_day(tree, null, no_closures)
	var events := FakeEventManager.new()
	var happenings := ResistanceHappenings.new()
	happenings.setup(Shipped.rows(), map, run_state, events, streets,
			FakeCityFronts.new(), null, null)
	happenings.start_day(ResistanceHappenings.MARKET_DAY)
	happenings.tick(ResistanceHappenings.MARKET_GONE_BY, door, Vector2.RIGHT * Tuning.WALK_SPEED)
	happenings.tick(ResistanceHappenings.MARKET_GONE_BY, door, Vector2.RIGHT * Tuning.WALK_SPEED)
	t.check(state.purpose_of(map.plans_by_block(), NEARER_MARKET) == GameEnums.BlockPurpose.BOARDED_UP,
			"the nearest block out of her sight is boarded up")
	t.check(state.purpose_of(map.plans_by_block(), FURTHER_MARKET) == GameEnums.BlockPurpose.COMMERCIAL,
			"and the further one is not")
	events.free()

## Day 11: **a market in her sight is not boarded up.** She stands in the middle of a candidate
## block's frontage and walks as long as the market waits for a way to be chosen, and then past it;
## the route tree names a cell of that very block, so the block is the one the happenings would
## choose were it out of her sight, and it stays commercial, whatever the day does with the others.
## Checked on each of the first two candidates, a block-arcs record of its own for each.
func _test_the_market_waits_while_she_can_see_it(t: TestRunner) -> void:
	var map := _drawn_city()
	for which in 2:
		var run_state := RunState.new()
		run_state.start_run(RUN_SEED)
		run_state.header().set_day(ResistanceHappenings.MARKET_DAY)
		var state := run_state.attempt_spend().block_arcs()
		state.reset()
		state.begin_day(map.plans_by_block(), ResistanceHappenings.MARKET_DAY)
		var block: Vector2i = [NEARER_MARKET, FURTHER_MARKET][which]
		var her := _frontage_of(map, block).get_center()
		var cell := map.route_cells().cell_of(map.world_to_tile(her))
		var tree := FakeRouteTree.new(map).set_cells_ahead({cell: 100.0})
		t.check(_frontage_of(map, block).has_point(tree.cell_centre(cell)),
				"the cell the tree names lies in the block's frontage")
		var streets := DayStreets.new()
		var no_closures: Array[RoadClosure] = []
		streets.begin_day(tree, null, no_closures)
		var events := FakeEventManager.new()
		var happenings := ResistanceHappenings.new()
		happenings.setup(Shipped.rows(), map, run_state, events, streets,
				FakeCityFronts.new(), null, null)
		happenings.start_day(ResistanceHappenings.MARKET_DAY)
		happenings.tick(ResistanceHappenings.MARKET_GONE_BY, her, Vector2.RIGHT * Tuning.WALK_SPEED)
		happenings.tick(ResistanceHappenings.MARKET_GONE_BY, her, Vector2.RIGHT * Tuning.WALK_SPEED)
		t.check(state.purpose_of(map.plans_by_block(), block) == GameEnums.BlockPurpose.COMMERCIAL,
				"the market in block %s is not boarded up with her standing in front of it" % block)
		events.free()

## Day 11: **the neighbor's window is boarded from this morning on, and not before.** The happenings
## ask the fronts to board it on the day's start from day 11 and not on the day before; the fronts'
## own boarding, its cell and its being the same on every later day and a fresh load, is
## `tests/test_home_block.gd`'s.
func _test_the_neighbors_window_is_boarded_from_day_eleven(t: TestRunner) -> void:
	var map := _drawn_city()
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	var fronts := FakeCityFronts.new()
	var happenings := ResistanceHappenings.new()
	var events := FakeEventManager.new()
	happenings.setup(Shipped.rows(), map, run_state, events, DayStreets.new(), fronts,
			null, null)
	happenings.start_day(ResistanceHappenings.MARKET_DAY - 1)
	t.check(fronts.boardings() == 0, "unboarded the day before")
	happenings.start_day(ResistanceHappenings.MARKET_DAY)
	t.check(fronts.boardings() == 1, "boarded from day 11's morning on")
	happenings.start_day(ResistanceHappenings.MARKET_DAY + 3)
	t.check(fronts.boardings() == 2, "and asked again on every later day, which the fronts answer once")
	events.free()

## A block's lot and the sidewalk round it, in world space: what a market on it stands in.
func _frontage_of(map: CityMap, block: Vector2i) -> Rect2:
	return map.tile_rect_to_world(map.lot_rect(block).grow(Lattices.game().sidewalk()))

## How far `point` is from `rect`, zero inside it.
func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var nearest := Vector2(clampf(point.x, rect.position.x, rect.end.x),
			clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(nearest)

## The drawn city on `lattice`: streets, her home on `HOME_BLOCK`, and the two market blocks with their arcs.
static func _drawn_city(lattice := Lattices.game()) -> CityMap:
	var map := DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK, Vector2i(-1, -1), [], Vector2i.ONE, [], lattice)
	for block: Vector2i in [NEARER_MARKET, FURTHER_MARKET]:
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.COMMERCIAL).then(
				GameEnums.BlockPurpose.BOARDED_UP, BOARDING_DAY, GameEnums.BlockCause.SCHEDULED))
	return map

## Day 13's column drives in a lane of the main road: its trucks stand on the line of the lane that drives south or
## north, which on a road of three tiles is half the road from its curb, 24 px in from each (a street's lanes are its
## road's halves). The middle of the road is neither's. The column is sent once she has walked a while within
## `COLUMN_WITHIN` of that middle.
func _test_the_column_stands_in_a_lane_of_the_main_road_whose_width_is_its_own(t: TestRunner) -> void:
	var map := _drawn_city(Lattices.seven_up_six_across(8, 2))
	var run_state := RunState.new()
	run_state.start_run(RUN_SEED)
	var events := FakeEventManager.new()
	var happenings := ResistanceHappenings.new()
	happenings.setup(Shipped.rows(), map, run_state, events, DayStreets.new(), FakeCityFronts.new(), null, null)
	var middle := float(map.size_in_tiles().y) * 0.5 * Tuning.TILE_SIZE
	var street := map.lattice().up()
	var south := CrowdLanes.lane_centre(street, StreetMap.MAIN_ROAD, CrowdLanes.road_lane(street, 1.0))
	var north := CrowdLanes.lane_centre(street, StreetMap.MAIN_ROAD, CrowdLanes.road_lane(street, -1.0))
	t.check(south < north and happenings.column_fits_at(Vector2(south, middle), 1.0),
			"a column going south stands in the road's first lane, x = %.0f" % south)
	t.check(happenings.column_fits_at(Vector2(north, middle), -1.0), "and one going north in its last, x = %.0f" % north)
	t.check(not happenings.column_fits_at(Vector2((south + north) * 0.5, middle), 1.0), "and neither in the middle of the road")
	happenings.start_day(ResistanceHappenings.COLUMN_DAY)
	var far := Vector2(2512.0 + ResistanceHappenings.COLUMN_WITHIN + 10.0, middle)
	happenings.tick(EventDirector.ON_HER_WAY_AFTER, far, Vector2.UP * Tuning.WALK_SPEED)
	t.check(events.pending_warnings().is_empty(), "no column is warned of while she is further from the road's middle than it comes")
	var near := Vector2(2512.0 + ResistanceHappenings.COLUMN_WITHIN - 10.0, middle)
	happenings.tick(STEP, near, Vector2.UP * Tuning.WALK_SPEED)
	t.check(events.pending_warnings().size() == 1, "and one once she is within it of the road's middle, x = 2512")
	events.free()

## Wherever on the main road she is when the column comes, its three trucks stand one behind the other at its spacing, on the
## road: near either end too, where a front truck held at the road's end would have the others on one spot.
func _test_the_column_has_room_for_all_its_trucks(t: TestRunner) -> void:
	var map := _drawn_city(Lattices.seven_up_six_across(8, 2))
	var tall := map.world_size().y
	var came := 0
	var squeezed: Array[String] = []
	var y := Tuning.TILE_SIZE
	while y < tall:
		var run_state := RunState.new()
		run_state.start_run(RUN_SEED)
		var events := FakeEventManager.new()
		var happenings := ResistanceHappenings.new()
		happenings.setup(Shipped.rows(), map, run_state, events, DayStreets.new(), FakeCityFronts.new(), null, null)
		happenings.start_day(ResistanceHappenings.COLUMN_DAY)
		var her := Vector2(2512.0, y)
		happenings.tick(EventDirector.ON_HER_WAY_AFTER, her, Vector2.UP * Tuning.WALK_SPEED)
		for warning in events.pending_warnings():
			while not warning.tick(STEP, her):
				pass
		var trucks := events.instances()
		came += 1 if trucks.size() == Tuning.COLUMN_TRUCKS else 0
		for i in range(1, trucks.size()):
			var apart := absf(trucks[i].position.y - trucks[i - 1].position.y)
			if not is_equal_approx(apart, Tuning.COLUMN_SPACING) or trucks[i].position.y < 0.0 or trucks[i].position.y > tall:
				squeezed.append("she at %.0f, %.0f apart" % [y, apart])
		events.free()
		y += Tuning.TILE_SIZE * 4.0
	t.check(came > 0, "there were columns to ask (%d)" % came)
	t.check(squeezed.is_empty(), "and no two trucks of one are nearer than its spacing (%s)" % [squeezed])
