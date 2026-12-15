extends "res://tests/resistance_rig.gd"
## M188: the narrow targets are reachable on their day, and a task is placed near its mark; where
## the nearest place stands in for one, and where the nearest live mast stands in for day 11's, a
## way from home to it is confirmed.
##
## **A real city, for a stated reason**: reachability is the director's over the ground of a day's
## real plan, the closures and the bodies the events stand, which a stand-in would restate. The two
## cases of a place that stands in (day 6's place, day 11's mast) stand on drawn streets
## (`DrawnStreetMap`) instead, since each is one interaction: what it asks of a city is a mark's alley
## and, for the mast, the run's mast sites, which are geometry over the streets, with a nearest mast
## beyond the ground drawn round the mark; the day is still the one the dawn plans on them. The sweeps
## over generated cities (the three of the placement case and the four of the narrow targets) keep
## them: each asks a guarantee of the days a generator makes.


func run(t: TestRunner) -> void:
	_test_a_task_is_placed_near_its_mark(t)
	_test_the_nearest_place_that_stands_in_is_confirmed(t)
	_test_the_nearest_live_mast_that_stands_in_is_confirmed(t)
	_test_the_narrow_targets_are_reachable_on_their_day(t)
	_free_city()

## The same three seeds `tests/probes/m184_route_timing.gd` times days 6-13 against.
## feathery-marmot, "a task's target is near its mark" — *"the van should spawn close to the mark
## not across the city"* · *"this applies to almost all tasks"* (minty-hedgehog, statement 3). On
## three cities, each day whose task is placed rather than fixed — day 6's man shouting, day 7's
## van, day 8's burnt building on a run with no day-3 fire, day 11's mast, day 13's roadblock — is
## planned the way a played day is and its mark read standing on it, the screen her view around
## her: the task lands where one of her paths first reaches the edge of a
## `ResistanceDirector.NEAR_THE_MARK` (576px) circle round her — worked out here by its own walk
## over the day's obstruction (`_edge_of_her_circle()`) — or the director says nothing on the edge
## qualified; day 11's mast is one her paths reach inside or on that circle; day 13's roadblock is
## one the day placed that her paths reach within its widest ring, or one its swap puts across the
## nearest section, however far (the director's run log says which); and a task put in
## the world is put outside her view, day 13's found roadblock excepted, which stood there all along. *("create a circle around the current player position with the
## radius of the desired distance -- then follow the path until it reaches the edge of the
## circle".)* Before, it was drawn anywhere within 576px as the crow flies. On each of these days
## the units round where she read the mark have drawn by then, as far as the task is looked for
## and `UnitDraw.draw_ahead()` beyond: she is put down on the mark here, across a city the day's
## start drew only round her door.
func _test_a_task_is_placed_near_its_mark(t: TestRunner) -> void:
	var checked := [0]
	var fell_back := [0]
	for seed_value: int in [SEED, 90210, 1234567]:
		for day: int in [6, 7, 8, 11, 13]:
			# A city and a run of its own for every day, so no scar or step carries over.
			_build_city_in_a_new_run(t, seed_value)
			var lines: Array[String] = []
			var read := _read_the_mark_on(t, day, seed_value, lines)
			var director: ResistanceDirector = read[0]
			var mark: Vector2 = read[1]
			var player: Stroller = read[2]
			var step := director.current_step()
			t.check(step != null and not step.is_pickup,
					"seed %d day %d: reading the mark puts its task on offer" % [seed_value, day])
			if step != null and not step.is_pickup:
				checked[0] += 1
				# The units round where she read the mark draw before its task is looked for
				# (`ResistanceDirector._draw_the_ground_round_her()`), so what it is placed
				# among and the paths it is found by are not changed by a unit drawn later.
				var looked_within: float = ResistanceDirector.ROADBLOCK_WIDER_REACH.back() if day == 13 \
						else ResistanceDirector.NEAR_THE_MARK
				t.check(RunCity.events(_city).walk_events().unit_draw().units().undrawn_within(mark,
						looked_within + UnitDraw.draw_ahead(Lattices.game())).is_empty(),
						("seed %d day %d: the units round where she read the mark have drawn, as " +
						"far as its task is looked for (%.0fpx) and %.0fpx beyond")
						% [seed_value, day, looked_within, UnitDraw.draw_ahead(Lattices.game())])
				var mast := step.target_kind == ResistanceSteps.TargetKind.MAST
				var target := director.contact_position() if mast or director.rider() == null \
						else director.rider().global_position
				var circle := _edge_of_her_circle(director, mark)
				var edge: Dictionary = circle[0]
				var inside: Dictionary = circle[1]
				# Day 13's roadblock is the nearest the day placed, or one swapped in, that her paths
				# reach within the widest of `ROADBLOCK_WIDER_REACH` (`_place_the_roadblock_near()`),
				# touched from ground within a tile and a half of its body; that is not a fallback.
				var wider := _paths_reach_between(director, mark, 0.0,
						ResistanceDirector.ROADBLOCK_WIDER_REACH.back()) if day == 13 else {}
				var on_it := false
				var centre := _city.map().world_to_tile(target)
				for step_to: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT,
						Vector2i.UP, Vector2i.DOWN]:
					var tile := centre + step_to
					if edge.has(tile) or (mast and inside.has(tile)):
						on_it = true
				var touch := EventPlan.new(Shipped.rows().by_id("roadblock"),
						Vector2.ZERO).blocking_radius() + Tuning.TILE_SIZE * 1.5
				for tile: Vector2i in wider:
					if _city.map().tile_to_world(tile).distance_to(target) <= touch:
						on_it = true
				# The nearest place stands in when nothing qualified: the director's run log says so
				# (`_pick_near()` for a mark's task, `_place_at_a_mast()` for day 11's).
				var fell_back_here := false
				var swapped_here := false
				for line in lines:
					fell_back_here = fell_back_here or "nothing qualifies where a path reaches" in line \
							or "no mast stands where a path reaches" in line
					# Day 13's swap, with none close by, takes the nearest section however far.
					swapped_here = swapped_here or "is put across a section" in line
				t.check(on_it or fell_back_here or swapped_here,
						("seed %d day %d: the task stands where her path reaches the circle's " +
						"edge (day 13: or the wider reach its roadblock is offered next, or the " +
						"section its swap takes), or nothing there qualified") % [seed_value, day])
				if fell_back_here:
					fell_back[0] += 1
				# A roadblock the day placed stood there all along, so day 13's may be in her view.
				if not mast and day != 13:
					t.check(not _would_show(ResistanceDirector.TASK_BOX, target),
							"seed %d day %d: and was put in the world outside her view"
							% [seed_value, day])
			player.free()
			director.free()
	_free_city()
	t.check(checked[0] > 0 and fell_back[0] * 3 < checked[0],
			"tasks were placed (%d), most on the edge rather than by the fallback (%d)"
			% [checked[0], fell_back[0]])

## How far either way her view reaches in the two tests of a place that stands in: past the
## circle a task is placed on and the ground drawn round where she read the mark
## (`ResistanceDirector.NEAR_THE_MARK` and `UnitDraw.draw_ahead()`, 1,024px), with a street's
## length to spare, so the nearest place out of her view stands beyond all of it.
const WIDE_VIEW_HALF := Vector2(1600.0, 1600.0)

## **The nearest place that stands in for a task near its mark is one she can be sent to**
## (`ResistanceDirector._nearest_to_the_mark()`, `WayConfirmation`). Day 6's mark is read with a
## view so wide that every place where her paths reach the circle round her is in it, so nothing
## there qualifies and the nearest place out of her view stands in, with no cap on how far: beyond
## the ground drawn round where she read the mark. The run log says the fallback placed it, it
## stands past that ground, and the units along a way from home to it and round it have drawn
## (`_the_way_has_drawn()`), so no unit drawn later can shut the way or stand a body on it.
func _test_the_nearest_place_that_stands_in_is_confirmed(t: TestRunner) -> void:
	_build_city_on_a_map_in_a_new_run(t, DrawnStreetMap.drawn(StreetMap.MAIN_ROAD,
			[] as Array[Vector2i], [] as Array[Vector4i], HOME_BLOCK, Vector2i(-1, -1),
			FAR_FROM_THE_MASTS_ALLEY_BLOCKS))
	var lines: Array[String] = []
	var read := _read_the_mark_on(t, 6, SEED, lines, WIDE_VIEW_HALF)
	var director: ResistanceDirector = read[0]
	var mark: Vector2 = read[1]
	var player: Stroller = read[2]
	var step := director.current_step()
	var fell_back := false
	for line in lines:
		fell_back = fell_back or "nothing qualifies where a path reaches" in line
	t.check(step != null and not step.is_pickup and fell_back and director.rider() != null,
			"with everything near her in her view, the nearest place out of it stands in for "
			+ "day 6's task")
	if step != null and not step.is_pickup and director.rider() != null:
		var target := director.rider().global_position
		t.check(target.distance_to(mark)
				> ResistanceDirector.NEAR_THE_MARK + UnitDraw.draw_ahead(Lattices.game()),
				"%.0fpx from the mark, beyond the ground drawn round where she read it"
				% target.distance_to(mark))
		t.check(_the_way_has_drawn(_city.map().world_to_tile(target)),
				"and the units along a way from home to it have drawn")
	player.free()
	director.free()
	_free_city()

## The streets the two stand-in cases are played on (`DrawnStreetMap`): her home on a block
## and a through-alley on each of two blocks, one midway along the map's north edge and one along its
## south edge, a long way from every mast site (`MastSites` spreads the run's six by farthest-point
## sampling, to the map's corners and its middle), so day 11's nearest live mast to the mark stands past
## the ground drawn round it (day 6's place needs only the alley). Two alleys, since the day plans a robbery in an alley and its body shuts
## both of that alley's mouths, which leaves a one-alley map with nowhere for the mark.
const HOME_BLOCK := Vector2i(3, 3)
const FAR_FROM_THE_MASTS_ALLEY_BLOCKS: Array[Vector2i] = [Vector2i(5, 0), Vector2i(5, 10)]

## **The nearest live mast that stands in for day 11's task is one she can be sent to**
## (`ResistanceDirector._nearest_confirmed_mast()`, `WayConfirmation`). Day 11's mark is read with
## the view that wide (`WIDE_VIEW_HALF`), so no ground where her paths reach the circle round her
## can take a mast out of her view, and with no mast standing there the nearest live one anywhere
## stands in. The run log says the fallback placed it, it stands past the ground drawn round where
## she read the mark, and a tile beside its foot has no undrawn unit within
## `UnitDraw.draw_ahead()` of it and a way from home over ground that has drawn
## (`_the_way_has_drawn()`), so no unit drawn later can stand a body on it or shut the way.
func _test_the_nearest_live_mast_that_stands_in_is_confirmed(t: TestRunner) -> void:
	_build_city_on_a_map_in_a_new_run(t, DrawnStreetMap.drawn(StreetMap.MAIN_ROAD,
			[] as Array[Vector2i], [] as Array[Vector4i], HOME_BLOCK, Vector2i(-1, -1),
			FAR_FROM_THE_MASTS_ALLEY_BLOCKS))
	var lines: Array[String] = []
	var read := _read_the_mark_on(t, 11, SEED, lines, WIDE_VIEW_HALF)
	var director: ResistanceDirector = read[0]
	var mark: Vector2 = read[1]
	var player: Stroller = read[2]
	var fell_back := false
	for line in lines:
		fell_back = fell_back or "no mast stands where a path reaches" in line
	var at := director.contact_position()
	t.check(fell_back and at != Vector2.INF,
			"with everything near her in her view and no mast there, the nearest live mast stands "
			+ "in for day 11's task")
	if fell_back and at != Vector2.INF:
		t.check(at.distance_to(mark) > ResistanceDirector.NEAR_THE_MARK + UnitDraw.draw_ahead(Lattices.game()),
				"%.0fpx from the mark, beyond the ground drawn round where she read it"
				% at.distance_to(mark))
		var foot := _city.map().world_to_tile(at)
		var way := false
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			way = way or _the_way_has_drawn(foot + side)
		t.check(way, "and the units round a tile beside it, and along a way from home to that "
				+ "tile, have drawn")
	player.free()
	director.free()
	_free_city()

## Cities whose narrow targets the day's own seals and bodies could ring, found by
## `tests/probes/m181_resistance_targets.gd`'s wide run: each had a last-night destination cut off
## from home before the day kept a route to it. Chosen for what they would catch rather than for
## luck: the guarantee is a rule about every day, and these are days the rule has work to do on.
const NARROW_TARGET_SEEDS: Array[int] = [196838, 355218, 323542, 252271]

## **The day keeps a route to its narrow resistance target** (`docs/CITY.md`, "Guarantees"): day
## 9's door, day 12's swing and the power station's front door, planned through the real day
## order —
## `City.start_day()`, `EventManager.start_day()`, then the director's day (`start_day()` and, on
## days 9 and 12, her read of the mark that puts the task in the world) — and asked of an independent flood (`_day_reachability()`). Two things per day: some tile
## of the pool is legal, unobstructed and reachable from home, and the tile the director actually
## picks is one of them.
##
## The finale's day plans at full heat, since the finale is only offered once the goal is met and
## the heat is what the scheduler reads; days 9 and 12 plan cold, each asked fresh as `--day N`
## boots it.
##
## **Day 12 owes a second park as well**: some calm area other than the swing's, clean — no field
## the day planned reaching its ground — and reachable from home under the same flood, which is
## where she settles the baby once the swing's park is taken.
func _test_the_narrow_targets_are_reachable_on_their_day(t: TestRunner) -> void:
	var checked := 0
	for seed_value in NARROW_TARGET_SEEDS:
		for day: int in [9, 12, Tuning.RUN_LENGTH_DAYS]:
			var step := ResistanceSteps.narrow_target_on(day)
			if not step:
				continue
			# A city and a run of its own for every day, planned as `--day N` boots it: the
			# mark of the day read (days 9 and 12), the last night offered at full heat.
			_build_city_in_a_new_run(t, seed_value)
			var city := _city
			if step.needs_goal:
				_run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
			var read := _read_the_mark_on(t, day, seed_value)
			var director: ResistanceDirector = read[0]
			var player: Stroller = read[2]
			var region_plan: RegionPlan = city.streets().region_plan()
			var pool := NarrowTargetPool.tiles(step, city.map(), region_plan)
			var walled: Array[Rect2i] = region_plan.walled_alleys() if region_plan else []
			var allow_held := ResistanceSteps.stands_on_held_ground(step)
			var reachability := _day_reachability(city)
			var grid: ReachabilityGrid = reachability[0]
			var blocked: Dictionary = reachability[1]
			var reached: Dictionary = reachability[2]
			var reachable := 0
			for tile in pool:
				if _stands_on_legal_ground(city.map(), tile, walled, allow_held, grid, blocked,
						reached):
					reachable += 1
			checked += 1
			t.check(reachable > 0,
					("seed %d day %d: some tile of step %d's target is legal, unobstructed " +
					"and reachable from home (%d of %d)")
					% [seed_value, day, step.index, reachable, pool.size()])
			if step.target_kind == ResistanceSteps.TargetKind.PARK_SWING:
				t.check(_a_second_clean_park_is_reached(city, grid, blocked, reached),
						"seed %d day 12: a clean calm area besides the swing's is reachable"
						% seed_value)

			var on_offer := director.current_step()
			var at := director.contact_position() \
					if on_offer != null and on_offer.index == step.index else Vector2.INF
			var at_tile := city.map().world_to_tile(at) if at != Vector2.INF else Vector2i(-1, -1)
			# The station's contact stands on its door, on the facade, and is touched from the
			# pavement straight below it, which is the ground asked about.
			if step.target_kind == ResistanceSteps.TargetKind.STATION_DOOR and at != Vector2.INF:
				at_tile = city.map().world_to_tile(at + Vector2.DOWN * Tuning.TILE_SIZE)
			t.check(at != Vector2.INF and _stands_on_legal_ground(city.map(), at_tile, walled,
					allow_held, grid, blocked, reached),
					"seed %d day %d: step %d's contact stands on reachable ground at %s"
					% [seed_value, day, step.index, at_tile])
			player.free()
			director.free()
	_free_city()
	t.check(checked > 0, "the sweep actually checked some day (%d)" % checked)

## Whether some calm area other than the day's swing park has calm ground reached under
## `_day_reachability()`'s flood and no field of the day's catalogue on it — the rows the day
## rolled (every one of them given a role) and the masts, each asked the spoil rule's own
## question (`EventPlan.spoils()`); the seals and the region wall are the street's,
## and do not count. The booted day's live plans are read, since nothing after dawn hands out
## its `DayEvents`.
func _a_second_clean_park_is_reached(city: City, grid: ReachabilityGrid, blocked: Dictionary,
		reached: Dictionary) -> bool:
	var swing := CityGenerator.swing_park(city.map())
	var catalogue: Array[EventPlan] = []
	for plan in RunCity.events(city).plans():
		if plan.role() != GameEnums.BlockerRole.NONE or plan.mast_id() != "":
			catalogue.append(plan)
	for block in city.map().calm_blocks_now():
		if block == swing:
			continue
		var rect := ClosurePlanner.calm_area_rect(city.map(), block)
		var ground := city.map().tile_rect_to_world(rect)
		if catalogue.any(func(plan: EventPlan) -> bool: return plan.spoils(ground)):
			continue
		for tile in city.map().rect_tiles(rect):
			if Tile.is_calm(city.map().tile_at(tile)) and grid.reaches(tile, blocked, reached):
				return true
	return false
