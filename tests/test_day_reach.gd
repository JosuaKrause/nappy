extends RefCounted
## `DayReach`, where she can get to from home: what shuts the way and what does not, what a unit
## draws later shutting more, and a shortest way from home, checked here once on a street laid out by hand — a sidewalk two tiles wide and forty
## long, home at its west end, and a grid of such streets with a way round wherever one is cut
## (`_street()`, `_grid_of_streets()`) — with rows built by hand. Everything that asks whether a place can be
## reached (the resistance's placements, the park cordon's last gap) is handed the object.

## The sidewalk's tile column a body stands across, and one beyond it.
const ACROSS := 20
const BEYOND := Vector2i(30, 5)

func run(t: TestRunner) -> void:
	_test_a_body_across_the_street_shuts_the_way(t)
	_test_a_door_body_shuts_nothing(t)
	_test_a_plan_not_placed_shuts_nothing(t)
	_test_a_soft_seal_band_and_a_closure_are_shut(t)
	_test_her_paths_stop_at_the_circle_and_at_what_is_shut(t)
	_test_a_body_drawn_later_shuts_the_way_once_told(t)
	_test_what_leaves_her_no_room_is_wider_than_what_is_shut(t)
	_test_the_way_from_home_walks_the_open_ground(t)
	_test_the_way_from_home_goes_round_by_the_shortest(t)
	_test_a_tile_found_by_a_longer_walk_is_walked_to_by_the_shorter(t)
	_test_a_reach_told_of_more_answers_as_a_fresh_flood_does(t)
	_test_the_first_question_after_a_draw_does_not_flood(t)
	_test_a_reach_flooded_ahead_is_not_flooded_by_the_question(t)
	_test_a_flood_a_draw_interrupts_is_begun_again(t)
	_test_a_flood_under_way_is_finished_by_the_question(t)
	_test_a_reach_flooded_ahead_answers_as_a_fresh_flood_does(t)
	_test_a_flood_under_way_at_a_draw_is_begun_again_over_random_draws(t)
	_test_her_paths_over_a_circle_are_kept_until_more_is_shut(t)
	_test_a_path_asked_towards_one_tile_answers_as_the_whole_walk_does(t)
	_test_a_tile_no_walk_reaches_has_no_way_from_home(t)
	_test_a_way_kept_ahead_is_the_way_from_home(t)

## A grid of sidewalks two tiles wide, every fourteen tiles, over buildings, home at the west end of
## the first row: ground with a way round wherever one street is cut.
func _grid_of_streets() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(48, 32))
	map.fill_rect(Rect2i(0, 0, 48, 32), GameEnums.TileType.BUILDING)
	for k in 3:
		map.fill_rect(Rect2i(0, 5 + k * 12, 48, 2), GameEnums.TileType.SIDEWALK)
		map.fill_rect(Rect2i(5 + k * 14, 0, 2, 32), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 5, 1, 1))
	return map

## A barricade standing on `tile`.
func _on(map: CityMap, tile: Vector2i) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id("barricade"),
			map.tile_to_world(tile) + Vector2(0, Tuning.TILE_SIZE * 0.5))

func _street() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(40, 12))
	map.fill_rect(Rect2i(0, 0, 40, 12), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 5, 40, 2), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 5, 1, 1))
	return map

## `id` standing across the sidewalk at tile column `x`.
func _across(map: CityMap, x: int, id := "barricade") -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id(id),
			map.tile_to_world(Vector2i(x, 5)) + Vector2(0, Tuning.TILE_SIZE * 0.5))

func _test_a_body_across_the_street_shuts_the_way(t: TestRunner) -> void:
	var map := _street()
	var open := DayReach.of(map, [] as Array[EventPlan])
	t.check(open.reaches(BEYOND), "with nothing standing, the far end of the street is reached")
	var reach := DayReach.of(map, [_across(map, ACROSS)] as Array[EventPlan])
	t.check(not reach.reaches(BEYOND), "a barricade across the street cuts off the ground beyond it")
	t.check(reach.is_shut(Vector2i(ACROSS, 5)) and reach.shut().has(Vector2i(ACROSS, 5)),
			"and the ground under it is shut")
	t.check(reach.reaches(Vector2i(10, 5)), "while the ground on home's side of it is still reached")

func _test_a_door_body_shuts_nothing(t: TestRunner) -> void:
	var map := _street()
	var hut := _across(map, ACROSS, "checkpoint_hut")
	t.check(not DayReach.of(map, [hut] as Array[EventPlan]).reaches(BEYOND),
			"a hut that is not a door's body stands in the way like any other body")
	hut.stand_as_a_door()
	t.check(DayReach.of(map, [hut] as Array[EventPlan]).reaches(BEYOND),
			"and the same hut stood at a region door shuts nothing: a door is a crossing")

func _test_a_plan_not_placed_shuts_nothing(t: TestRunner) -> void:
	var map := _street()
	var unplaced := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2.INF)
	t.check(DayReach.of(map, [unplaced] as Array[EventPlan]).reaches(BEYOND),
			"a row the day budgeted but has not sited stands nowhere")

func _test_a_soft_seal_band_and_a_closure_are_shut(t: TestRunner) -> void:
	var map := _street()
	var band := {}
	for y in range(5, 7):
		band[Vector2i(ACROSS, y)] = true
	for tile: Vector2i in band:
		map.seal_soft_tile(tile)
	t.check(not DayReach.of(map, [] as Array[EventPlan]).reaches(BEYOND),
			"a soft seal's band across the sidewalk shuts it: the red arrow cannot walk it")
	map.clear_day_soft_seals()
	map.close_streets([FakeClosure.over_set(band)] as Array[RoadClosure])
	t.check(not DayReach.of(map, [] as Array[EventPlan]).reaches(BEYOND),
			"and so does today's closure")

## **Close by is a walk inside a circle** (`DayReach.paths_over()`, the measure day 13's dawn and its
## task both take): from a seed, tile by tile along the sidewalk, every tile reached is nearer the
## centre than the radius, the walk stops at shut ground even where the circle goes on, and a seed
## standing on shut ground still walks out of it, as she may stand inside a body's disc.
func _test_her_paths_stop_at_the_circle_and_at_what_is_shut(t: TestRunner) -> void:
	var map := _street()
	var from := Vector2i(5, 5)
	var centre := map.tile_to_world(from)
	var radius := Tuning.TILE_SIZE * 9.5
	var open := DayReach.paths_over(map, {}, [from] as Array[Vector2i], centre, radius)
	t.check(open.has(Vector2i(14, 5)) and not open.has(Vector2i(15, 5)),
			"along an open sidewalk the walk reaches nine tiles east and stops at the circle")
	t.check(is_equal_approx(float(open[Vector2i(14, 6)]),
			map.tile_to_world(Vector2i(14, 6)).distance_to(centre)),
			"and each tile it reaches carries its distance from the centre")
	var shut := {Vector2i(8, 5): true, Vector2i(8, 6): true}
	var cut := DayReach.paths_over(map, shut, [from] as Array[Vector2i], centre, radius)
	t.check(cut.has(Vector2i(7, 5)) and not cut.has(Vector2i(8, 5)) and not cut.has(Vector2i(9, 5)),
			"ground shut across the sidewalk ends the walk there, though the circle goes on")
	var inside := DayReach.paths_over(map, shut, [Vector2i(8, 5)] as Array[Vector2i],
			map.tile_to_world(Vector2i(8, 5)), radius)
	t.check(inside.has(Vector2i(7, 5)) and inside.has(Vector2i(9, 5))
			and not inside.has(Vector2i(8, 6)),
			"a seed on shut ground walks out of it onto the open ground either side, never onto more of it")

## **What a unit draws as she walks shuts the way once the reach is told** (`shut_more()`): the
## next question floods again, over the ground the new body stands on, and a row that obstructs
## nothing changes nothing.
func _test_a_body_drawn_later_shuts_the_way_once_told(t: TestRunner) -> void:
	var map := _street()
	var reach := DayReach.of(map, [] as Array[EventPlan])
	t.check(reach.reaches(BEYOND), "with nothing standing, the far end of the street is reached")
	reach.shut_more([EventPlan.new(Shipped.rows().by_id("barricade"), Vector2.INF)]
			as Array[EventPlan])
	t.check(reach.reaches(BEYOND), "a drawn row with no place shuts nothing")
	t.check(reach.times_shut_more() == 0, "and is not a draw that shut more")
	reach.shut_more([_across(map, ACROSS)] as Array[EventPlan])
	t.check(reach.times_shut_more() == 1, "a draw that shut ground is counted")
	t.check(not reach.reaches(BEYOND) and reach.is_shut(Vector2i(ACROSS, 5)),
			"told of a barricade drawn across the street, the ground beyond it is cut off")
	t.check(reach.reaches(Vector2i(10, 5)), "and home's side of it is still reached")

## **What is shut leaves her no room on more than it stands on** (`leaves_room()`): every tile whose middle her own circle
## cannot stand on beside it, here worked out from the body's reach. A later draw's are told apart from what was tight.
func _test_what_leaves_her_no_room_is_wider_than_what_is_shut(t: TestRunner) -> void:
	var map := _street()
	# Its middle off the tiles' own, so that one of them lies between its edge and hers.
	var body := EventPlan.new(Shipped.rows().by_id("barricade"), map.tile_to_world(Vector2i(ACROSS, 5)) + Vector2(10.0, Tuning.TILE_SIZE * 0.5))
	var reach := DayReach.of(map, [body] as Array[EventPlan])
	var agree := true
	var only_tight := 0
	for x in range(ACROSS - 6, ACROSS + 7):
		var tile := Vector2i(x, 5)
		var gap := map.tile_to_world(tile).distance_to(body.body_at()) - body.blocking_radius()
		agree = agree and reach.leaves_room(tile) == (gap > Tuning.PLAYER_BODY_RADIUS) and reach.is_shut(tile) == (gap <= 0.0)
		only_tight += 1 if not reach.is_shut(tile) and not reach.leaves_room(tile) else 0
	t.check(agree and only_tight > 0, "a tile leaves room where her circle clears the body (%d beside it do not)" % only_tight)
	var before := reach.tight_count()
	reach.shut_more([body, _across(map, ACROSS - 8)] as Array[EventPlan])
	var after := reach.tight_after(before, 1000)
	t.check(after.size() == reach.tight_count() - before and after.has(Vector2i(ACROSS - 8, 5))
			and not after.has(Vector2i(ACROSS, 5)), "what a later draw takes is told apart from what was taken (%s)" % [after])
	t.check(reach.tight_after(before, 2) == after.slice(0, 2), "a share of it at a time")

## **A shortest way from home** (`way_from_home()`): home first and the tile last, a tile a step,
## over open ground only, as short as the street allows; none where a body cuts the tile off.
func _test_the_way_from_home_walks_the_open_ground(t: TestRunner) -> void:
	var map := _street()
	var way := DayReach.of(map, [] as Array[EventPlan]).way_from_home(BEYOND)
	var steps_ok := not way.is_empty()
	for k in range(1, way.size()):
		var step := way[k] - way[k - 1]
		steps_ok = steps_ok and absi(step.x) + absi(step.y) == 1 and map.is_walkable(way[k])
	t.check(steps_ok and way[0] == map.home_tile() and way[-1] == BEYOND,
			"a way from home to the far end walks the sidewalk a tile a step, home to the tile")
	var shortest := absi(BEYOND.x - map.home_tile().x) + absi(BEYOND.y - map.home_tile().y) + 1
	t.check(way.size() == shortest, "and is as short as the street allows (%d tiles of %d)"
			% [way.size(), shortest])
	var cut := DayReach.of(map, [_across(map, ACROSS)] as Array[EventPlan])
	t.check(cut.way_from_home(BEYOND).is_empty(), "a barricade across the street leaves no way")
	t.check(not cut.way_from_home(Vector2i(10, 5)).is_empty(), "while home's side still has one")

## **And the shortest round what is shut**: with the street cut and a second sidewalk four tiles
## south of it, joined to it either side of the cut, the way walks away from the tile to go round,
## and takes no more steps than going round asks: thirty east, and five south and five north again.
func _test_the_way_from_home_goes_round_by_the_shortest(t: TestRunner) -> void:
	var map := _street()
	map.fill_rect(Rect2i(8, 10, 24, 2), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(8, 7, 2, 3), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(26, 7, 2, 3), GameEnums.TileType.SIDEWALK)
	var reach := DayReach.of(map, [_across(map, ACROSS)] as Array[EventPlan])
	var way := reach.way_from_home(BEYOND)
	var steps_ok := not way.is_empty()
	var south := 0
	for k in range(1, way.size()):
		var step := way[k] - way[k - 1]
		steps_ok = steps_ok and absi(step.x) + absi(step.y) == 1 and map.is_walkable(way[k]) \
				and not reach.is_shut(way[k])
		south = maxi(south, way[k].y)
	t.check(steps_ok and south == 10 and way[0] == map.home_tile() and way[-1] == BEYOND,
			"with the street cut, a way from home goes round by the sidewalk south of it")
	t.check(way.size() == 30 + 5 + 5 + 1,
			"and is as short as going round allows (%d tiles of %d)" % [way.size(), 41])

## **A tile the search finds twice is walked to by the shorter walk.** A sidewalk five tiles by
## three, home at its north-west corner and the tile at its south-east, two tiles of it built on
## (marked `#`), so the one shortest way runs along the middle row:
##
##     H . . # .
##     . . n . .
##     . . a # T
##
## The search runs south and then east to `a`, which is shut in, and finds `n` from there, a step
## back north, five steps from home; `n` is three steps from home along the middle row, and the
## way through it is the six steps the corner-to-corner walk asks.
func _test_a_tile_found_by_a_longer_walk_is_walked_to_by_the_shorter(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Vector2i(6, 6))
	map.fill_rect(Rect2i(0, 0, 6, 6), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 1, 5, 3), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(3, 1, 1, 1), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(3, 3, 1, 1), GameEnums.TileType.BUILDING)
	map.lay_home(Rect2i(0, 1, 1, 1))
	var way := DayReach.of(map, [] as Array[EventPlan]).way_from_home(Vector2i(4, 3))
	t.check(way.size() == 4 + 2 + 1 and way.has(Vector2i(2, 2)),
			"a tile first found by a walk of five steps is walked to by the walk of three, and the "
			+ "way through it is the shortest (%d tiles of 7)" % way.size())

## **A reach told of more ground shut answers as a reach made over all of it does**
## (`shut_more()`, then `reaches()`): over the same questions asked in a random order, so the
## searches that answer one and the flood that answers the rest interleave, a barricade on home
## included.
func _test_a_reach_told_of_more_answers_as_a_fresh_flood_does(t: TestRunner) -> void:
	var map := _grid_of_streets()
	var sidewalk := map.tiles_of_type(GameEnums.TileType.SIDEWALK)
	var asked := 0
	var differing := 0
	for seed_value in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var plans: Array[EventPlan] = []
		var told := DayReach.of(map, plans)
		for round_index in 4:
			var drawn: Array[EventPlan] = []
			for _k in rng.randi_range(1, 3):
				drawn.append(_on(map, sidewalk[rng.randi_range(0, sidewalk.size() - 1)]))
			if seed_value == 3 and round_index == 1:
				drawn.append(_on(map, map.home_tile()))
			plans.append_array(drawn)
			told.shut_more(drawn)
			var fresh := DayReach.of(map, plans)
			var tiles: Array[Vector2i] = sidewalk.duplicate()
			tiles.shuffle()
			for k in mini(200, tiles.size()):
				var tile := tiles[k]
				asked += 1
				if told.reaches(tile) != fresh.reaches(tile):
					differing += 1
	t.check(asked > 0 and differing == 0,
			"over %d questions after a draw, a told reach answers as a fresh flood does (%d differ)"
			% [asked, differing])

## **The first question after a draw is answered without making the flood again** where a short walk
## from home answers it, and the flood is made again once the searches have taken up what a flood
## costs, whatever is asked. Counted by the floods a counting stand-in for the tile graph is asked.
func _test_the_first_question_after_a_draw_does_not_flood(t: TestRunner) -> void:
	var map := _street()
	var grid := CountingGrid.new(ReachabilityGrid.build(map))
	var reach := DayReach.of(map, [] as Array[EventPlan], grid)
	t.check(grid.floods() == 1, "a reach floods once when it is made")
	reach.shut_more([_across(map, ACROSS)] as Array[EventPlan])
	t.check(reach.reaches(Vector2i(4, 5)) and grid.floods() == 1,
			"told of a body far down the street, a tile a few steps from home is answered with no flood")
	t.check(not reach.reaches(BEYOND), "and the ground beyond the body is not reached, as before")
	t.check(grid.floods() == 2, "a far tile took up what a flood costs in searching, so the flood is made again")
	var answers_hold := true
	for _k in 40:
		answers_hold = answers_hold and reach.reaches(Vector2i(15, 6))
	t.check(answers_hold and grid.floods() == 2,
			"and the flood made again answers every question after it")

## A long sidewalk, home at its west end: a flood over it takes several steps
## (`ReachabilityFlood.KEYS_A_STEP` keys each).
func _long_street() -> CityMap:
	var map := CityMap.new(Lattices.game(), Vector2i(1200, 12))
	map.fill_rect(Rect2i(0, 0, 1200, 12), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 5, 1200, 2), GameEnums.TileType.SIDEWALK)
	map.lay_home(Rect2i(0, 5, 1, 1))
	return map

## A `spent` that says the time is there for `steps` asks: the one that decides whether a flood is
## begun, then a step each.
func _a_budget_of(steps: int) -> Callable:
	var left := [steps]
	return func() -> bool:
		left[0] -= 1
		return left[0] < 0

## **A reach the day's task will ask is flooded ahead, and the question then makes no flood**
## (`keep_flooded_ahead()`, `flood_ahead()`): one flood begun for the ground a draw shut, the whole
## flood the question would make never asked, and the answers a fresh reach's. A reach no task
## will ask, or one that is current, begins nothing.
func _test_a_reach_flooded_ahead_is_not_flooded_by_the_question(t: TestRunner) -> void:
	var map := _street()
	var grid := CountingGrid.new(ReachabilityGrid.build(map))
	var reach := DayReach.of(map, [] as Array[EventPlan], grid)
	reach.keep_flooded_ahead()
	reach.flood_ahead(_a_budget_of(100))
	t.check(grid.floods_begun() == 0, "a reach that is current begins no flood ahead")
	reach.shut_more([_across(map, ACROSS)] as Array[EventPlan])
	var unkept_grid := CountingGrid.new(ReachabilityGrid.build(map))
	var unkept := DayReach.of(map, [] as Array[EventPlan], unkept_grid)
	unkept.shut_more([_across(map, ACROSS)] as Array[EventPlan])
	unkept.flood_ahead(_a_budget_of(100))
	t.check(unkept_grid.floods_begun() == 0 and unkept.reaches(Vector2i(4, 5)),
			"a reach no task asks begins no flood ahead and answers all the same")
	reach.flood_ahead(_a_budget_of(100))
	t.check(grid.floods_begun() == 1 and grid.floods() == 1,
			"told of a body, the reach begins one flood ahead and the question has made none")
	t.check(not reach.reaches(BEYOND) and reach.reaches(Vector2i(15, 6)),
			"and what it answers is the ground left open, the far side shut")
	for _k in 20:
		reach.reaches(Vector2i(15, 6))
	t.check(grid.floods_begun() == 1 and grid.floods() == 1,
			"as many questions as are asked after it begin and make no flood")
	reach.flood_ahead(_a_budget_of(100))
	t.check(grid.floods_begun() == 1, "and a reach made current asks for no more")

## **A draw that shuts more ground drops the flood under way**: it was over ground that is gone, so
## the next steps begin again, and what is answered after is over all the ground shut.
func _test_a_flood_a_draw_interrupts_is_begun_again(t: TestRunner) -> void:
	var map := _long_street()
	var grid := CountingGrid.new(ReachabilityGrid.build(map))
	var plans: Array[EventPlan] = []
	var reach := DayReach.of(map, plans, grid)
	reach.keep_flooded_ahead()
	var first := _across(map, 300)
	plans.append(first)
	reach.shut_more([first] as Array[EventPlan])
	reach.flood_ahead(_a_budget_of(2))
	t.check(grid.floods_begun() == 1, "a flood is begun, and a step of it taken")
	var second := _across(map, 100)
	plans.append(second)
	reach.shut_more([second] as Array[EventPlan])
	reach.flood_ahead(_a_budget_of(1000))
	t.check(grid.floods_begun() == 2, "a draw shut more before it was done, so another was begun")
	var fresh := DayReach.of(map, plans)
	var differing := 0
	for x in range(0, 1200, 7):
		for y: int in [5, 6]:
			if reach.reaches(Vector2i(x, y)) != fresh.reaches(Vector2i(x, y)):
				differing += 1
	t.check(differing == 0 and not reach.reaches(Vector2i(200, 5)) and reach.reaches(Vector2i(50, 5)),
			"and it answers over both bodies' ground as a fresh reach does (%d differ)" % differing)
	t.check(grid.floods() == 1, "with no whole flood made since the reach was")

## **A question finishes the flood that is under way and does not search round it**, which costs
## less than a flood made whole and ends every search after it.
func _test_a_flood_under_way_is_finished_by_the_question(t: TestRunner) -> void:
	var map := _long_street()
	var grid := CountingGrid.new(ReachabilityGrid.build(map))
	var plans: Array[EventPlan] = []
	var reach := DayReach.of(map, plans, grid)
	reach.keep_flooded_ahead()
	var body := _across(map, 600)
	plans.append(body)
	reach.shut_more([body] as Array[EventPlan])
	reach.flood_ahead(_a_budget_of(2))
	t.check(reach.reaches(Vector2i(20, 5)) and not reach.reaches(Vector2i(900, 5)),
			"a flood begun and left short is finished by the question, whose answers are the ground's")
	t.check(grid.floods_begun() == 1 and grid.floods() == 1,
			"which made no flood of its own, whole or begun")

## **A reach flooded ahead, in steps of any size between draws, answers as a reach made over all
## the ground shut does**: the property of
## `_test_a_reach_told_of_more_answers_as_a_fresh_flood_does()` for the question's own flood, over
## the same random draws and the same random order of questions, with the steps a frame takes
## between them: none, a few, or as many as it needs.
func _test_a_reach_flooded_ahead_answers_as_a_fresh_flood_does(t: TestRunner) -> void:
	var map := _grid_of_streets()
	var sidewalk := map.tiles_of_type(GameEnums.TileType.SIDEWALK)
	var asked := 0
	var differing := 0
	for seed_value in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var plans: Array[EventPlan] = []
		var told := DayReach.of(map, plans)
		told.keep_flooded_ahead()
		for round_index in 4:
			var drawn: Array[EventPlan] = []
			for _k in rng.randi_range(1, 3):
				drawn.append(_on(map, sidewalk[rng.randi_range(0, sidewalk.size() - 1)]))
			if seed_value == 3 and round_index == 1:
				drawn.append(_on(map, map.home_tile()))
			plans.append_array(drawn)
			told.shut_more(drawn)
			var budgets: Array[int] = [0, 2, 3, 100]
			told.flood_ahead(_a_budget_of(budgets[rng.randi_range(0, budgets.size() - 1)]))
			var fresh := DayReach.of(map, plans)
			var tiles: Array[Vector2i] = sidewalk.duplicate()
			tiles.shuffle()
			for k in mini(200, tiles.size()):
				var tile := tiles[k]
				asked += 1
				if told.reaches(tile) != fresh.reaches(tile):
					differing += 1
	t.check(asked > 0 and differing == 0,
			"over %d questions after a draw and a flood ahead, a reach answers as a fresh flood does (%d differ)"
			% [asked, differing])

## **A draw that arrives while a flood is under way has it begun again, over random draws**: on a
## street long enough that a few asks leave a flood far from done (the city map's keys are few enough
## for one step to finish it), each round draws bodies at random, the first far down the street and the later ones within what a flood a step or two in has reached, then gives the flood
## a budget of none, a few asks or all it needs. A flood left under way over ground a later draw shuts
## would keep reaching what lies beyond that draw, so the answers are held against a reach made over all
## the ground shut, and the sweep must have met a flood under way at a draw.
func _test_a_flood_under_way_at_a_draw_is_begun_again_over_random_draws(t: TestRunner) -> void:
	var map := _long_street()
	var asked := 0
	var differing := 0
	var met_under_way := 0
	for seed_value in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var plans: Array[EventPlan] = []
		var grid := CountingGrid.new(ReachabilityGrid.build(map))
		var told := DayReach.of(map, plans, grid)
		told.keep_flooded_ahead()
		for _round in 2:
			var drawn: Array[EventPlan] = []
			for _k in rng.randi_range(1, 2):
				# The first draw is far down the street; the later ones fall within what a flood a step
				# or two in has reached.
				drawn.append(_across(map, rng.randi_range(250, 400) if _round == 0 else rng.randi_range(20, 120)))
			plans.append_array(drawn)
			# What the draw meets: the flood the grid began last, not yet done.
			if grid.has_a_flood_under_way():
				met_under_way += 1
			told.shut_more(drawn)
			# The first flood is left a step or two in; the second is given none, a few asks or all it needs.
			var budgets: Array[int] = [0, 3, 100000]
			var budget := 2 if _round == 0 else budgets[rng.randi_range(0, budgets.size() - 1)]
			told.flood_ahead(_a_budget_of(budget))
			# Not asked after the first round: a question finishes the flood under way.
			if _round == 0:
				continue
			var fresh := DayReach.of(map, plans)
			for x in range(0, 1200, 7):
				for y: int in [5, 6]:
					asked += 1
					if told.reaches(Vector2i(x, y)) != fresh.reaches(Vector2i(x, y)):
						differing += 1
	t.check(met_under_way > 0, "a draw met a flood under way (%d times)" % met_under_way)
	t.check(asked > 0 and differing == 0,
			"over %d questions, a reach whose flood a draw interrupted answers as a fresh flood does (%d differ)"
			% [asked, differing])

## **Her paths over one circle are walked once until more ground is shut**: the task's place and the
## door's frontage ask for the same circle, and a draw that shuts ground the circle covers asks it again.
func _test_her_paths_over_a_circle_are_kept_until_more_is_shut(t: TestRunner) -> void:
	var map := _street()
	var reach := DayReach.of(map, [] as Array[EventPlan])
	var from: Array[Vector2i] = [Vector2i(5, 5)]
	var centre := map.tile_to_world(from[0])
	var radius := Tuning.TILE_SIZE * 9.5
	var first := reach.paths_within(map, from, centre, radius)
	var again := reach.paths_within(map, from, centre, radius)
	t.check(is_same(first, again), "the same circle asked twice is walked once")
	t.check(first.has(Vector2i(14, 5)), "and the walk reaches nine tiles east")
	var other := reach.paths_within(map, from, centre, radius * 0.5)
	t.check(not is_same(first, other) and other.size() < first.size(), "a smaller circle is its own walk")
	reach.shut_more([_across(map, 8)] as Array[EventPlan])
	var after := reach.paths_within(map, from, centre, radius)
	t.check(not is_same(first, after) and not after.has(Vector2i(14, 5)),
			"a draw that shuts ground across the circle has it walked again, short of the body")

## **Whether her paths reach one tile is what the whole walk over the circle says of it**
## (`DayReach.path_reaches_within()`): on a grid of streets cut by a body and by a shut tile, asked of
## every tile of the map over two circles, from a seed on open ground and from one inside a body's
## disc, each answer is the one `paths_within()` gives a reach that was asked nothing before.
func _test_a_path_asked_towards_one_tile_answers_as_the_whole_walk_does(t: TestRunner) -> void:
	var map := _grid_of_streets()
	var plans: Array[EventPlan] = [_on(map, Vector2i(10, 5)), _on(map, Vector2i(6, 18))]
	var shut := DayReach.shut_by(map, plans)
	var towards := DayReach.of(map, plans)
	var seeds: Array[Array] = [[Vector2i(5, 5)], [Vector2i(10, 5)], [Vector2i(5, 12)]]
	var agree := true
	var asked := 0
	var reached := 0
	for seed_tiles in seeds:
		var from: Array[Vector2i] = []
		from.assign(seed_tiles)
		var centre := map.tile_to_world(from[0])
		for tiles_round: float in [9.5, 22.5]:
			for x in range(0, 48, 2):
				for y in range(0, 32, 2):
					var tile := Vector2i(x, y)
					# A circle of its own for each ask, so no answer is read from one kept for another.
					var radius := Tuning.TILE_SIZE * tiles_round + float(asked) * 0.001
					var whole := DayReach.paths_over(map, shut, from, centre, radius)
					asked += 1
					reached += 1 if whole.has(tile) else 0
					if towards.path_reaches_within(map, from, centre, radius, tile) != whole.has(tile):
						agree = false
	t.check(asked > 0 and reached > 0 and reached < asked,
			"the sweep asked tiles her paths reach and tiles they do not (%d of %d)" % [reached, asked])
	t.check(agree, "every tile is answered as the walk over the whole circle answers it")

## **A tile `reaches()` says no to has no way from home, and one it says yes to has one**
## (`DayReach.way_from_home()` answers the first from the flood, with no search): on a grid of
## streets cut by two bodies, asked of every tile of the map, before and after a draw shuts more.
func _test_a_tile_no_walk_reaches_has_no_way_from_home(t: TestRunner) -> void:
	var map := _grid_of_streets()
	var reach := DayReach.of(map, [_on(map, Vector2i(10, 5)), _on(map, Vector2i(6, 18))] as Array[EventPlan])
	var agree := true
	var reached := 0
	var asked := 0
	for round_of_asks in 2:
		var oracle := _walked_from_home(map, reach)
		for x in 48:
			for y in 32:
				var tile := Vector2i(x, y)
				var has_a_way := not reach.way_from_home(tile).is_empty()
				asked += 1
				reached += 1 if has_a_way else 0
				agree = agree and has_a_way == oracle.has(tile) and has_a_way == reach.reaches(tile)
		reach.shut_more([_on(map, Vector2i(20, 5))] as Array[EventPlan])
	t.check(reached > 0 and reached < asked,
			"the sweep asked tiles with a way and tiles with none (%d of %d)" % [reached, asked])
	t.check(agree, "a tile has a way from home exactly where a plain walk from home reaches it, "
			+ "and where the flood does")

## Every tile a plain walk from home reaches over what the lattice's walker may cross, less what the
## reach shuts: written here, independent of the reach's own flood and search, as the answer
## `way_from_home()` and `reaches()` are held to.
func _walked_from_home(map: CityMap, reach: DayReach) -> Dictionary:
	var found := {map.home_tile(): true}
	var queue: Array[Vector2i] = [map.home_tile()]
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if found.has(next) or not map.in_bounds(next) or reach.is_shut(next) \
					or not map.passable(next, Mover.lattice()):
				continue
			found[next] = true
			queue.append(next)
	return found

## What a reach floods through, counted: the tile graph `inner` answers every question, and the
## floods it is asked are the cost the reach is held to.
## **A way a task will have confirmed is found ahead, and stands in for the search**
## (`keep_a_way_ahead_to()`, `way_kept_ahead()`): none until it is said, none where no time is given
## to make it, the way `way_from_home()` finds where there is, kept for the question while the ground
## is the same and made again once a draw has shut more, none while the reach is stale, and none
## once the task is placed.
func _test_a_way_kept_ahead_is_the_way_from_home(t: TestRunner) -> void:
	var map := _grid_of_streets()
	var far := Vector2i(47, 17)
	var reach := DayReach.of(map, [] as Array[EventPlan])
	reach.keep_flooded_ahead()
	var no_time := func() -> bool: return true
	t.check(reach.way_kept_ahead(_a_budget_of(5)).is_empty(), "no way is kept ahead until a task says")
	reach.keep_a_way_ahead_to(far)
	t.check(reach.way_kept_ahead(no_time).is_empty(), "and none is made where no time is given")
	var fresh := DayReach.of(map, [] as Array[EventPlan]).way_from_home(far)
	var kept := reach.way_kept_ahead(_a_budget_of(5))
	t.check(not kept.is_empty() and kept == fresh, "the way kept ahead is the way a fresh reach finds")
	var asked := reach.way_from_home(far)
	t.check(asked == fresh, "and the question finds the same way, a copy of it")
	asked.clear()
	t.check(reach.way_from_home(far) == fresh, "which no caller can change")
	var body := _on(map, kept[kept.size() / 2])
	reach.shut_more([body] as Array[EventPlan])
	t.check(reach.way_kept_ahead(_a_budget_of(5)).is_empty(),
			"a draw that shuts more leaves no way while the flood it owes is not made")
	reach.flood_ahead(_a_budget_of(100))
	var again := reach.way_kept_ahead(_a_budget_of(5))
	var over_all := DayReach.of(map, [body] as Array[EventPlan]).way_from_home(far)
	t.check(not again.is_empty() and again == over_all and again != kept,
			"and the way is made again over the ground as it stands, as a reach over all of it finds")
	t.check(reach.way_from_home(far) == over_all, "which the question finds too")
	reach.keep_no_way_ahead()
	t.check(reach.way_kept_ahead(_a_budget_of(5)).is_empty() and reach.way_from_home(far) == over_all,
			"a task placed keeps no way ahead, and the question still finds one")

class CountingGrid extends ReachabilityGrid:
	var _inner: ReachabilityGrid
	var _floods := 0
	var _begun := 0
	var _last: ReachabilityFlood = null

	func _init(inner: ReachabilityGrid) -> void:
		_inner = inner

	func floods() -> int:
		return _floods

	## How many floods were begun a few keys at a time.
	func floods_begun() -> int:
		return _begun

	## Overrides ReachabilityGrid.flood.
	func flood(sources: Array, blocked: Dictionary = {}) -> Dictionary:
		_floods += 1
		return _inner.flood(sources, blocked)

	## Whether the flood begun last is not yet done.
	func has_a_flood_under_way() -> bool:
		return _last != null and not _last.is_done()

	## Overrides ReachabilityGrid.begin_flood.
	func begin_flood(sources: Array, blocked: Dictionary = {}) -> ReachabilityFlood:
		_begun += 1
		_last = _inner.begin_flood(sources, blocked)
		return _last

	## Overrides ReachabilityGrid.reaches.
	func reaches(tile: Vector2i, blocked: Dictionary, reached: Dictionary) -> bool:
		return _inner.reaches(tile, blocked, reached)

	## Overrides ReachabilityGrid.node_at.
	func node_at(tile: Vector2i) -> int:
		return _inner.node_at(tile)
