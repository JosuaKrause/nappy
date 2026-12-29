extends RefCounted
## A city map's copy (`CityMap.copy()`): that it is a city the generator's guarantees hold on, that
## it answers every question the map it was copied from answers, and that nothing either map is
## then handed reaches the other. And its capture (`CityMap.capture()`, `restored()`): that a map
## restored from what a map captured captures the same facts again, for a generated map and its copy.
##
## **Real generated maps, because a copy is only as lossless as the fields generation fills**: a
## hand-drawn map leaves the block plans, the zones, the regions and the landmarks empty, and an
## empty field copies trivially whether `copy()` carries it or not. This is a direct test of the city
## map, on the cities the generator builds.
##
## **Two comparisons, and the second is why the suite reads members.** The first asks both maps the
## questions the game asks them, through their methods: every tile's ground and today's record, the
## streets, the lots, the landmarks, the calm, and each block's purpose on every day of a run. The
## second compares every member each map declares, private ones included, member by member and into
## the plans, layouts and records they hold: a field that `copy()` forgets to carry is a field no
## method may happen to ask about on these seeds, and only this comparison fails on it, for a field
## the states this suite builds fill: a generated map as generated and repainted, one in the middle
## of a day with holds, seals, a body and tree pits, one in act III with a street closed and a park
## fenced, and an authored scene's map with its stretch and dawn ground. A new field empty in all
## of those compares equal by default and is not guarded. Not compared: the world a map is drawn in, its navigator and its movers' moves,
## which a copy starts without (`copy()`'s doc), the street lattice, compared by its segments, and
## the cache of tiles by type, which fills on the first ask.

const SEEDS: Array[int] = [4242, 3, 77]

## The authored scene whose city is copied, for the fields only a recipe fills.
const SCENE := "res://scene-recipes/task-07-package.json"

## What the member comparison leaves out, with `copy()`'s doc saying why for each.
const _NOT_COMPARED: Array[String] = ["world", "_navigator", "moves", "separation", "_network",
		"_tiles_by_type"]

## The hand-drawn map the tiles-of-a-type case switches the scene's edges on.
const _SCENE_EDGE_SIZE := Vector2i(30, 12)

## How far apart the tiles are that `_answers()` asks one tile at a time, each way.
const _STRIDE := 3

## Every layer a mover can be stopped by, so `ground_for()` lays out the whole of today's record.
const _ALL_LAYERS := Mover.GROUND | Mover.POSTS | Mover.TODAY

func run(t: TestRunner) -> void:
	for seed_value in SEEDS:
		var original := CityGenerator.generate(seed_value, Lattices.game())
		_test_a_copy_keeps_the_generators_guarantees(t, original, seed_value)
		_test_a_copy_answers_what_the_map_answers(t, original, seed_value)
		_test_a_copy_taken_during_a_day_carries_the_days_record(t, original, seed_value)
		_test_what_one_map_is_handed_leaves_the_other_alone(t, original, seed_value)
		_test_a_copy_taken_in_act_three_carries_the_closures_and_the_fence(t, original, seed_value)
		_test_a_restored_map_captures_what_it_was_restored_from(t, original, seed_value)
		_test_a_road_dug_up_is_closed_ground(t, original, seed_value)
	_test_a_map_with_front_yards_and_a_least_of_four_keeps_both_through_a_copy_and_a_restore(t)
	_test_a_map_of_two_archways_keeps_every_courts_archways_through_a_copy_and_a_restore(t)
	_test_a_copy_of_an_authored_scene_map_carries_its_recipe(t)
	_test_what_an_authored_scene_writes_is_what_the_map_answers(t)
	_test_a_map_with_no_calm_ground_says_none(t)
	_test_a_place_in_a_park_is_in_that_parks_lot_to_its_rim(t)
	_test_a_new_day_moves_the_day_record(t)
	_test_the_tiles_of_a_type_follow_the_scene_edges(t)
	_test_a_calm_areas_edge_is_one_object_until_the_ground_shown_changes(t)

## Every tile of a park of several blocks, the street it absorbed and its rim included, is in that park's lot, though the
## middle of the next block is nearer to the rim than the park's own; and a tile of the next block is in that block's.
## On a hand-drawn map with one park, of each shape in turn.
func _test_a_place_in_a_park_is_in_that_parks_lot_to_its_rim(t: TestRunner) -> void:
	for shape: Vector2i in Tuning.CALM_ZONE_SHAPES:
		var map := CityMap.new(Lattices.game())
		var zone := Rect2i(Vector2i(3, 3), shape)
		map.record_zone(zone.position, zone)
		for block in map.rect_tiles(zone):
			map.record_zone_member(block, zone.position)
		var elsewhere := 0
		for tile in map.rect_tiles(map.lot_rect(zone.position)):
			if map.lot_holding(map.tile_to_world(tile)) != zone.position:
				elsewhere += 1
		t.check(elsewhere == 0, "every tile of a park of %s blocks is in its lot (%d are not)" % [shape, elsewhere])
		var beside := zone.position + Vector2i(shape.x, 0)
		t.check(map.lot_holding(map.tile_to_world(map.lot_rect(beside).position)) == beside,
				"and the first tile of the block beside it is in that block's")

## `tiles_of_type()` answers what `tile_at()` answers now. Every writer of the ground and every
## switch of the recipe window or the stretch is asked on both sides: the lists are asked first, so
## a stale one is cached, then the writer or switch runs, then each list equals a fresh scan. A
## missing drop in any one of them fails its own pair. Hand-drawn, since each case is a few tiles.
func _test_the_tiles_of_a_type_follow_the_scene_edges(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _SCENE_EDGE_SIZE)
	_around(t, map, "set_tile", func() -> void:
		map.set_tile(Vector2i(3, 3), GameEnums.TileType.SIDEWALK))
	_around(t, map, "fill_rect", func() -> void:
		map.fill_rect(Rect2i(6, 6, 3, 2), GameEnums.TileType.ALLEY))
	var snapshot := map.tiles_snapshot()
	map.set_tile(Vector2i(10, 7), GameEnums.TileType.SIDEWALK)
	_around(t, map, "restore_tiles", func() -> void:
		map.restore_tiles(snapshot))
	_around(t, map, "show_recipe_window", func() -> void:
		map.show_recipe_window(Rect2i(2, 2, 10, 6)))
	map.begin_stretch()
	_around(t, map, "add_stretch_tile", func() -> void:
		map.add_stretch_tile(Vector2i(4, 4), GameEnums.TileType.SIDEWALK))
	_around(t, map, "show_stretch", func() -> void:
		map.show_stretch())
	var kept := {}
	_around(t, map, "witness_only", func() -> void:
		kept["edges"] = map.witness_only())
	_around(t, map, "restore_edges", func() -> void:
		var edges: Array[bool] = []
		edges.assign(kept["edges"] as Array)
		map.restore_edges(edges))
	_around(t, map, "drop_the_stretch", func() -> void:
		map.drop_the_stretch())

## Asks every list, runs `change`, and asks every list again, each against a fresh scan.
func _around(t: TestRunner, map: CityMap, name: String, change: Callable) -> void:
	_check_the_tiles_of_a_type_are_a_scan(t, map, "before %s" % name)
	change.call()
	_check_the_tiles_of_a_type_are_a_scan(t, map, "after %s" % name)

func _check_the_tiles_of_a_type_are_a_scan(t: TestRunner, map: CityMap, when: String) -> void:
	for type: GameEnums.TileType in [GameEnums.TileType.ALLEY, GameEnums.TileType.SIDEWALK,
			GameEnums.TileType.BUILDING]:
		var scan: Array[Vector2i] = []
		for y in _SCENE_EDGE_SIZE.y:
			for x in _SCENE_EDGE_SIZE.x:
				if map.tile_at(Vector2i(x, y)) == type:
					scan.append(Vector2i(x, y))
		t.check(map.tiles_of_type(type) == scan,
				"%s: the tiles of type %d are a fresh scan" % [when, type])

## **A finished map hands out one edge a calm area** (`calm_edge()`), the same object on every ask and after
## whatever shows the map otherwise has been taken off again (`witness_only()`, `restore_edges()`, which a
## city does while it is built). While an authored scene shows a part of the map it gets the edge of the
## ground it shows: a recipe's window that holds the park and nothing round it, and a stretch that holds the
## park and the sidewalk west of it alone, laid again after the stretch wrote the ground, as its builder does.
func _test_a_calm_areas_edge_is_one_object_until_the_ground_shown_changes(t: TestRunner) -> void:
	var park := Rect2i(12, 4, 4, 4)
	var map := _park_with_sidewalk_round_it(park)
	var edge := map.calm_edge(Vector2i.ZERO)
	t.check(is_same(edge, map.calm_edge(Vector2i.ZERO)) and edge.frontage().size() == 16,
			"one edge, with the ground on all four sides (%d tiles)" % edge.frontage().size())
	var shown := map.witness_only()
	t.check(is_same(edge, map.calm_edge(Vector2i.ZERO)), "the same one while a scene's edges are off")
	map.restore_edges(shown)
	t.check(is_same(edge, map.calm_edge(Vector2i.ZERO)), "and the same one once they are back")
	map.show_recipe_window(park)
	t.check(not is_same(edge, map.calm_edge(Vector2i.ZERO)), "a recipe's window gets the edge of what it shows")
	shown = map.witness_only()
	t.check(is_same(edge, map.calm_edge(Vector2i.ZERO)), "a whole-city rule of that scene the one laid")
	map.restore_edges(shown)
	map = _park_with_sidewalk_round_it(park)
	map.begin_stretch()
	for tile in map.rect_tiles(park):
		map.add_stretch_tile(tile, GameEnums.TileType.PARK)
	for tile in map.rect_tiles(Rect2i(park.position + Vector2i.LEFT, Vector2i(1, park.size.y))):
		map.add_stretch_tile(tile, GameEnums.TileType.SIDEWALK)
	map.lay_calm_edges()
	map.show_stretch()
	t.check(map.calm_edge(Vector2i.ZERO).frontage().size() == park.size.y,
			"in a stretch with one of them, that side alone (%d tiles)"
			% map.calm_edge(Vector2i.ZERO).frontage().size())
	shown = map.witness_only()
	t.check(is_same(map.calm_edge(Vector2i.ZERO), map.calm_edge(Vector2i.ZERO)),
			"and a whole-city rule of the stretch one laid edge")
	map.restore_edges(shown)

## A map with the park `park` as the first block's open ground, two tiles of sidewalk round it, its edges laid.
func _park_with_sidewalk_round_it(park: Rect2i) -> CityMap:
	var map := CityMap.new(Lattices.game(), _SCENE_EDGE_SIZE)
	map.fill_rect(park.grow(2), GameEnums.TileType.SIDEWALK)
	map.fill_rect(park, GameEnums.TileType.PARK)
	var layout := BlockLayout.new()
	layout.carve_open_ground(park)
	map.carve_block(Vector2i.ZERO, layout)
	map.lay_calm_edges()
	return map

## A new day repaints the map, which replaces the day's records with no closure to write them, so
## the day record's version moves and whatever kept the records (`CrowdPockets`, `ClearGround`)
## reads them again.
func _test_a_new_day_moves_the_day_record(t: TestRunner) -> void:
	var map := CityGenerator.generate(SEEDS[0], Lattices.game())
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	var before := map.day_record_version()
	map.repaint(state)
	t.check(map.day_record_version() != before,
			"repainting the map for a day moves the day record")

## A generated map, and its copy, capture the same facts, and the map restored from them captures
## them again: a fact `capture()` names and `restored()` drops, or reads under another name, fails
## here rather than in the draft tool that saves a scene.
func _test_a_restored_map_captures_what_it_was_restored_from(t: TestRunner, original: CityMap,
		seed_value: int) -> void:
	var facts := _comparable(original.capture())
	t.check(not (facts["block_plans"] as Dictionary).is_empty(),
			"seed %d: the capture holds the block arcs" % seed_value)
	t.check(_comparable(original.copy().capture()) == facts,
			"seed %d: the copy captures what the map captures" % seed_value)
	var restored := CityMap.restored(original.capture(), Lattices.game())
	t.check(_comparable(restored.capture()) == facts,
			"seed %d: the restored map captures what it was restored from" % seed_value)

## **The two facts the game's cities cannot show**: the front yards beside her doorstep, which none of
## the game's cities has (their pieces hold the least), and the least rows a city was laid by, which on
## the game's lattice is the default a map falls back to. On a city of the fixture (blocks of 10 on streets
## of 7 and 6, handed the least rows 4, where both pieces are yards) a copy and a map restored from the
## capture hold both, so that a line dropping either one fails here and not in a later step that reads them.
func _test_a_map_with_front_yards_and_a_least_of_four_keeps_both_through_a_copy_and_a_restore(
		t: TestRunner) -> void:
	var lattice := Lattices.housed(Lattices.seven_up_six_across(10, 2), 4)
	var original := CityGenerator.generate(SEEDS[0], lattice)
	t.check(original.front_yard_lots().size() == 2 and original.least_building_rows() == 4,
			"the fixture's city has the two front yards and the least rows 4 it was laid by")
	for twin: CityMap in [original.copy(), CityMap.restored(original.capture(), lattice)]:
		t.check(twin.front_yard_lots() == original.front_yard_lots(),
				"the front yards of a copy and of a restored map are the map's own")
		t.check(twin.least_building_rows() == 4,
				"the least rows of a copy and of a restored map are the one the map was laid by")

## **A court with two archways keeps both through a copy and a restore.** The game's cities have one, so
## the second archway (`BlockLayout.passage_rects()`) is a fact only a city handed two shows: on a city of
## the fixture laid by two, a copy and a map restored from the capture hold the same archways, in the same
## order, on every court.
func _test_a_map_of_two_archways_keeps_every_courts_archways_through_a_copy_and_a_restore(
		t: TestRunner) -> void:
	var lattice := Lattices.housed(Lattices.seven_up_six_across(10, 2), 4, 2)
	var original := CityGenerator.generate(SEEDS[0], lattice)
	var two := 0
	for twin: CityMap in [original.copy(), CityMap.restored(original.capture(), lattice)]:
		for block: Vector2i in original.blocks_with_layouts():
			var layout: BlockLayout = original.layout_of(block)
			t.check((twin.layout_of(block) as BlockLayout).passage_rects() == layout.passage_rects(),
					"block %s keeps its archways, in order, through a copy and a restore" % [block])
			two += int(layout.passage_rects().size() == 2)
	t.check(two > 0, "the city had a court with two archways to keep (%d)" % two)
	var carved := BlockLayout.new()
	carved.carve_passage(Rect2i(1, 0, 1, 2))
	carved.carve_passage(Rect2i(1, 6, 1, 2))
	t.check(BlockLayout.restored(carved.capture()).passage_rects() == carved.passage_rects(),
			"a layout captured with two archways is restored with the two")

## A capture with each block's arc written out as its steps, so two captures compare by value
## rather than by which `BlockPlan` each holds.
func _comparable(facts: Dictionary) -> Dictionary:
	var arcs := {}
	var plans: Dictionary = facts["block_plans"]
	for block: Vector2i in plans:
		var plan: BlockPlan = plans[block]
		var steps: Array = [plan.forced_open_day()]
		for step in plan.steps_in_order():
			steps.append([step.purpose, step.from_day, step.cause])
		arcs[block] = steps
	var comparable := facts.duplicate()
	comparable["block_plans"] = arcs
	return comparable

## A map no day has marked calm ground on has nothing to count, so its summary says none.
func _test_a_map_with_no_calm_ground_says_none(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Vector2i(8, 8))
	t.check(map.calm_blocks_now().is_empty() and map.calm_summary(CityState.new()) == "none",
			"a map with no calm blocks summarizes its calm ground as none")

## The copy of a generated city is one `CityGenerator.validation_problems()` passes, every guarantee
## of it: the calm blocks, the home, the routes to the parks.
func _test_a_copy_keeps_the_generators_guarantees(t: TestRunner, original: CityMap, seed_value: int) -> void:
	var problems := CityGenerator.validation_problems(original.copy())
	t.check(problems.is_empty(), "seed %d: the copy passes every guarantee (%s)" % [seed_value, problems])

func _test_a_copy_answers_what_the_map_answers(t: TestRunner, original: CityMap, seed_value: int) -> void:
	var twin := original.copy()
	t.check(twin != original, "seed %d: the copy is another map" % seed_value)
	_check_the_same(t, original, twin, "seed %d, as generated" % seed_value)
	_check_the_tile_types_are_what_tile_at_answers(t, original, "seed %d, as generated" % seed_value)
	# And the same after a day's repaint, on each map: what the plans and layouts paint is the same.
	for day: int in [8, Tuning.RUN_LENGTH_DAYS]:
		var map := original.copy()
		var copied := map.copy()
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		var other := CityState.new()
		other.begin_day(copied.plans_by_block(), day)
		map.repaint(state)
		copied.repaint(other)
		_check_the_same(t, map, copied, "seed %d, repainted for day %d" % [seed_value, day])

## A map in the middle of a day, the day's records on it, copies with every record carried: the
## closures, the soft seals, a body, the holds, the emptied tree pits, and a handover still waiting
## for the next repaint.
func _test_a_copy_taken_during_a_day_carries_the_days_record(t: TestRunner, original: CityMap,
		seed_value: int) -> void:
	var map := original.copy()
	var street := _a_street_tile(map)
	var segment := map.street_network().segment_containing(street)
	map.hold_segment(segment.key(), HeldStreets.Why.SEAL)
	map.seal_soft_tile(street)
	var body: Array[Vector2i] = [street + Vector2i.RIGHT]
	map.obstruct_tiles(7, body)
	map.obstruct_tiles(8, body, true)
	var pits: Array[Vector2i] = [street]
	map.set_closure_tree_pits(pits)
	var fallen: Array[Vector2i] = [street + Vector2i.LEFT]
	map.set_seal_tree_pits(fallen)
	var spent: Array[Vector2i] = [map.calm_blocks_now()[0]]
	map.set_spent_calm(spent)
	var twin := map.copy()
	_check_the_same(t, map, twin, "seed %d, during a day" % seed_value)
	# The handover is carried too: both maps' next repaint shuts the same calm.
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 2)
	var other := CityState.new()
	other.begin_day(twin.plans_by_block(), 2)
	map.repaint(state)
	twin.repaint(other)
	_check_the_same(t, map, twin, "seed %d, the next repaint" % seed_value)
	# And a body the copy carries is the copy's to give back.
	twin.release_obstruction(7)
	t.check(twin.is_obstructed(body[0]) and twin.passable(body[0], Mover.put_down()) and not map.passable(body[0], Mover.put_down()),
			"seed %d: a body that gives way keeps off who walks there and not who is put down there, one that stays both" % seed_value)
	twin.release_obstruction(8)
	t.check(not twin.is_obstructed(body[0]) and map.is_obstructed(body[0]),
			"seed %d: a body given back on the copy still stands on the map" % seed_value)

## **Nobody walks over a road that is dug up.** In each street of the city that can be closed between houses with an alley or an
## archway open on its middle, the tiles of the trench are closed ground with the ones beyond it that nothing else opens on, what
## opens on the street is as open as with the barriers alone, and no other street's ground changes.
func _test_a_road_dug_up_is_closed_ground(t: TestRunner, original: CityMap, seed_value: int) -> void:
	var map := original.copy()
	var asked := 0
	for segment in map.street_network().segments():
		if asked >= 6 or not map.has_street(segment.key()):
			continue
		var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment)]
		var road := RoadDugUp.in_the_street(closures[0], map, [] as Array[float])
		if road == null:
			continue
		map.close_streets(closures)
		var with_barriers := map.closed_tile_set().duplicate()
		if road.tiles().all(func(tile: Vector2i) -> bool: return with_barriers.has(tile)):
			continue
		asked += 1
		map.close_streets(closures, [road] as Array[RoadDugUp])
		t.check(road.tiles().all(map.is_closed), "seed %d %s: its tiles are closed" % [seed_value, segment.key()])
		var taken := map.closed_tile_set().keys().filter(func(tile: Vector2i) -> bool: return not with_barriers.has(tile))
		t.check(taken.all(closures[0].covers_tile), "seed %d %s: no ground off the street is lost" % [seed_value, segment.key()])
		for tile in closures[0].tiles(map):
			for out: Vector2i in [tile + Vector2i.LEFT, tile + Vector2i.RIGHT, tile + Vector2i.UP, tile + Vector2i.DOWN]:
				if map.is_open(tile) != (not with_barriers.has(tile)) and not closures[0].covers_tile(out) and map.is_open(out):
					t.check(map.lattice().junction_at(out).x >= 0, "seed %d %s: an opening at %s is shut" % [seed_value, segment.key(), tile])
	t.check(asked > 0, "seed %d: there are streets to ask (%d)" % [seed_value, asked])

## Act III's records: a map with a street closed and one park fenced (a repaint in act III with a
## spent calm area, `fenced_park` set), and the fence handed over again for the next repaint, copies
## with the closures, the fence and its handover carried. The fence is checked by name besides the
## member comparison, so a copy that drops it fails on a check that says what.
func _test_a_copy_taken_in_act_three_carries_the_closures_and_the_fence(t: TestRunner, original: CityMap,
		seed_value: int) -> void:
	var day := 9
	var map := original.copy()
	var spent: Array[Vector2i] = [map.calm_blocks_now()[0]]
	map.set_spent_calm(spent)
	map.set_fenced_park_state(Vector2i(-1, -1), 0, Tuning.act_for_day(day))
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var street := _a_street_tile(map)
	var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS,
			map.street_network().segment_containing(street))]
	var road := RoadDugUp.new(StreetFilling.roadworks(closures[0].barrier_runs_across()),
			closures[0].cause_centre(map), [street] as Array[Vector2i])
	map.close_streets(closures, [road] as Array[RoadDugUp])
	map.set_fenced_park_state(map.fenced_park_block(), map.fenced_park_act(), Tuning.act_for_day(day))
	t.check(map.fenced_park_block().x >= 0 and map.is_closed(street),
			"seed %d: the act III map has a fenced park and a street closed where its road is dug up" % seed_value)
	var twin := map.copy()
	t.check(twin.fenced_park_block() == map.fenced_park_block()
			and twin.fenced_park_act() == map.fenced_park_act(),
			"seed %d: the copy has the same fenced park" % seed_value)
	_check_the_same(t, map, twin, "seed %d, in act III" % seed_value)
	# The handover is carried: both maps' next repaint keeps the same fence standing.
	var next := CityState.new()
	next.begin_day(map.plans_by_block(), day + 1)
	var other := CityState.new()
	other.begin_day(twin.plans_by_block(), day + 1)
	map.repaint(next)
	twin.repaint(other)
	_check_the_same(t, map, twin, "seed %d, the next repaint in act III" % seed_value)

## An authored scene's city (`RecipeCityBuilder.build()`) copies with what only a recipe fills: its
## saved dawn ground, its stretch and the stretch being active, its tree moves and context.
func _test_a_copy_of_an_authored_scene_map_carries_its_recipe(t: TestRunner) -> void:
	var data: Dictionary = SceneRecipe.load_file(SCENE, Lattices.game()).data
	var map: CityMap = RecipeCityBuilder.build(Shipped.rows(), data).map
	t.check(map.is_void(Vector2i.ZERO) and map.has_recipe_dawn_ground(),
			"the authored map has an active stretch and saved dawn ground")
	var twin := map.copy()
	t.check(twin.is_void(Vector2i.ZERO) and twin.has_recipe_dawn_ground(),
			"the copy of an authored map keeps its stretch active and its dawn ground")
	_check_the_same(t, map, twin, "the authored scene map")

## Whatever the copy is handed, painted, closed or stood on leaves the map it was copied from as it
## was, and the other way round. Each map is compared with what it answered and held before (a
## snapshot of plain data, `_snapshot()`), not with another copy, which would share whatever the
## two maps wrongly shared.
func _test_what_one_map_is_handed_leaves_the_other_alone(t: TestRunner, original: CityMap,
		seed_value: int) -> void:
	var map := original.copy()
	var before := _snapshot(map)
	var twin := map.copy()
	_hand_a_day_to(twin)
	_check_alike(t, before, _snapshot(map),
			"seed %d, the map after its copy was handed a day" % seed_value)
	var other := map.copy()
	var copied := _snapshot(other)
	_hand_a_day_to(map)
	_check_alike(t, copied, _snapshot(other),
			"seed %d, the copy after the map it was taken from was handed a day" % seed_value)

# ------------------------------------------------------------------- helpers ---

## `tile_types()` is every tile's `tile_at()` answer, row by row, on a map answering as its own
## grid and on one answering as a stretch or a recipe's window.
func _check_the_tile_types_are_what_tile_at_answers(t: TestRunner, map: CityMap, situation: String) -> void:
	var types := map.tile_types()
	var size := map.size_in_tiles()
	var differing := 0
	for y in size.y:
		for x in size.x:
			if types[y * size.x + x] != map.tile_at(Vector2i(x, y)):
				differing += 1
	t.check(types.size() == size.x * size.y and differing == 0,
			"%s: the tile types are what `tile_at()` answers (%d of %d differ)"
			% [situation, differing, size.x * size.y])

## Paints, closes, holds, seals, stands a body on and replans a map, through its methods: every
## kind of write a day makes.
func _hand_a_day_to(map: CityMap) -> void:
	var street := _a_street_tile(map)
	map.set_tile(street + Vector2i.DOWN, GameEnums.TileType.BUILDING)
	map.hold_segment(map.street_network().segment_containing(street).key(), HeldStreets.Why.SEAL)
	map.seal_soft_tile(street)
	var body: Array[Vector2i] = [street + Vector2i.RIGHT]
	map.obstruct_tiles(11, body)
	var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS,
			map.street_network().segment_containing(street))]
	map.close_streets(closures)
	var pits: Array[Vector2i] = [street]
	map.set_seal_tree_pits(pits)
	var first_calm := map.calm_blocks_now()[0]
	var plan := map.plans_by_block()[first_calm] as BlockPlan
	plan.then(GameEnums.BlockPurpose.REQUISITIONED, 3, GameEnums.BlockCause.SCHEDULED)
	var spent: Array[Vector2i] = [first_calm]
	map.set_spent_calm(spent)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), Tuning.RUN_LENGTH_DAYS)
	map.repaint(state)

## The middle of the first segment's carriageway that is still a street on `map`, so a day's
## writes have a real street to land on.
func _a_street_tile(map: CityMap) -> Vector2i:
	for segment in map.street_network().segments():
		if not map.has_street(segment.key()):
			continue
		var tile := segment.tile_rect().get_center()
		if map.is_street(tile) and map.is_walkable(tile):
			return tile
	return Vector2i.ZERO

## Both comparisons of this suite's header, each a check of its own.
func _check_the_same(t: TestRunner, expected: CityMap, actual: CityMap, situation: String) -> void:
	_check_alike(t, _snapshot(expected), _snapshot(actual), situation)

## What `map` answers and what it holds, `_answers()` and `_members()`, as plain data of the
## suite's own that no later write to `map` reaches.
func _snapshot(map: CityMap) -> Array:
	return [_plain(_answers(map)), _members(map)]

## The two checks of `_check_the_same()`, on two snapshots.
func _check_alike(t: TestRunner, expected: Array, actual: Array, situation: String) -> void:
	var asked: Dictionary = expected[0]
	var answered: Dictionary = actual[0]
	var differing: Array[String] = []
	for question: String in asked:
		if asked[question] != answered.get(question):
			differing.append(question)
	t.check(differing.is_empty(), "%s: the two maps answer every question alike (differ: %s)"
			% [situation, differing])
	var held: Dictionary = expected[1]
	var copied: Dictionary = actual[1]
	var unlike: Array[String] = []
	for member: String in held:
		if held[member] != copied.get(member):
			unlike.append(member)
	t.check(unlike.is_empty() and held.size() == copied.size(),
			"%s: the two maps hold every member alike (differ: %s)" % [situation, unlike])

## What the game asks a city map, keyed by the question, each answer plain data. The ground and
## today's record are read for every tile at once (`ground_for()`, `walk_tiles()`); the questions
## asked one tile at a time are asked of every `_STRIDE`th tile each way, a sample spread over the
## whole map that keeps the suite to seconds, and the member comparison covers every tile besides.
func _answers(map: CityMap) -> Dictionary:
	var found := {}
	found["ground and today's record"] = map.ground_for(Mover.of(_ALL_LAYERS))
	found["tile types"] = map.walk_tiles()
	var streets := PackedByteArray()
	var shut := PackedByteArray()
	var held := PackedByteArray()
	var pits := PackedByteArray()
	for y in range(0, map.size_in_tiles().y, _STRIDE):
		for x in range(0, map.size_in_tiles().x, _STRIDE):
			var tile := Vector2i(x, y)
			streets.append(int(map.is_street(tile)) + 2 * int(map.is_carriageway(tile)) \
					+ 4 * int(map.is_crossing(tile)))
			shut.append(int(map.is_shut(tile)) + 2 * int(map.is_closed(tile)))
			held.append(int(map.is_held_at(tile)))
			pits.append(int(map.is_tree_pit_emptied(tile)))
	found["streets"] = streets
	found["shut and closed"] = shut
	found["held"] = held
	found["emptied tree pits"] = pits
	found["blocked segments"] = map.blocked_segments()
	var segments := []
	for segment in map.street_network().segments():
		var key := segment.key()
		segments.append([key, map.has_street(key), map.is_hard_blocker(key),
				map.held_streets().has(key), RegionPlanner.ground_region_of(map, segment)])
	found["segments"] = segments
	var corridors := []
	for corridor in Tuning.CITY_BLOCKS.x + 1:
		corridors.append([map.is_main_road(true, corridor), map.is_main_road(false, corridor)])
	found["main road"] = corridors
	var lots := []
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			lots.append([map.lot_rect(block), map.anchor_of(block), map.calm_lot_blocks(block),
					map.starting_purpose(block)])
	found["lots"] = lots
	var arcs := []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		var purposes := []
		for block: Vector2i in map.blocks_with_plans():
			purposes.append([block, state.purpose_of(map.plans_by_block(), block),
					state.is_forced_open(block)])
		purposes.sort()
		arcs.append(purposes)
	found["each block's purpose each day"] = arcs
	found["home"] = [map.home_world_position(), map.doorstep_world_position()]
	found["power station"] = [map.has_power_station(), map.power_station_door_position(),
			map.power_station_door_street().key() if map.has_power_station() else Vector3i.ZERO]
	found["calm tiles"] = map.calm_tiles()
	found["home to the nearest calm"] = map.home_to_nearest_calm()
	found["standable"] = map.count_standable()
	found["regions with calm"] = RegionPlanner.regions_with_calm(map)
	return found

## Every member `map` declares, by name, each as plain data (`_plain()`), less `_NOT_COMPARED`, and
## its street lattice as its segments' keys.
func _members(map: CityMap) -> Dictionary:
	var found := _plain_members(map, _NOT_COMPARED)
	var keys := []
	for segment in map.street_network().segments():
		keys.append(segment.key())
	found["network"] = keys
	return found

## `object`'s script members, each as plain data, less `skipped`.
func _plain_members(object: Object, skipped: Array[String] = []) -> Dictionary:
	var found := {}
	for property in object.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name: String = property.name
		if name in skipped:
			continue
		found[name] = _plain(object.get(name))
	return found

## `value` with every object in it replaced by its members (`_plain_members()`), so two values
## compare equal exactly when they hold the same data, whichever objects hold it, and every array,
## dictionary and packed array in it new, so no later write to what it was read from reaches it.
## Godot shares a packed array by reference, so each packed type is copied through its own typed
## name.
func _plain(value: Variant) -> Variant:
	if value is PackedByteArray:
		return (value as PackedByteArray).duplicate()
	if value is PackedInt32Array:
		return (value as PackedInt32Array).duplicate()
	if value is PackedInt64Array:
		return (value as PackedInt64Array).duplicate()
	if value is PackedFloat32Array:
		return (value as PackedFloat32Array).duplicate()
	if value is PackedFloat64Array:
		return (value as PackedFloat64Array).duplicate()
	if value is PackedStringArray:
		return (value as PackedStringArray).duplicate()
	if value is PackedVector2Array:
		return (value as PackedVector2Array).duplicate()
	if value is PackedVector3Array:
		return (value as PackedVector3Array).duplicate()
	if value is PackedVector4Array:
		return (value as PackedVector4Array).duplicate()
	if value is PackedColorArray:
		return (value as PackedColorArray).duplicate()
	if value is Object:
		return _plain_members(value as Object)
	if value is Array:
		var items := []
		for item: Variant in value:
			items.append(_plain(item))
		return items
	if value is Dictionary:
		var entries := {}
		for key: Variant in value:
			entries[key] = _plain(value[key])
		return entries
	return value

## Each fact the scene recipes' builder writes through a method is what the matching question
## answers, on a hand-drawn map: the window, the closures, the tree moves and trees, the stretch's
## tiles, buildings, props, litter and cracks, the dawn ground and the lots of buildings. A
## method that writes the wrong field, or none, fails its question.
func _test_what_an_authored_scene_writes_is_what_the_map_answers(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), Vector2i(50, 20))
	var window := Rect2i(2, 3, 20, 10)
	t.check(not map.has_recipe_exterior(), "a map shows no recipe window until it is handed one")
	map.show_recipe_window(window)
	t.check(map.has_recipe_exterior() and map.recipe_window() == window,
			"the recipe window is the one it was handed")
	var street := map.street_network().segments()[0]
	var closure := RoadClosure.new(RoadClosure.Kind.ROADWORKS, street)
	map.add_recipe_closure(closure)
	var closures: Array[RoadClosure] = [closure]
	t.check(map.recipe_road_closures() == closures,
			"a recipe's closure is listed among the closures it hands the city")
	var from := Vector2i(5, 6)
	map.set_recipe_tree_moves({from: Vector2i(5, 9)})
	var sources: Array[Vector2i] = [from]
	t.check(map.tree_move_sources() == sources and map.has_tree_move_from(from)
			and map.tree_move_from(from) == Vector2i(5, 9), "a tree move is asked from its source tile")
	var trees: Array[Vector2i] = [Vector2i(7, 7)]
	map.set_recipe_trees(trees)
	t.check(map.recipe_tree_tiles() == trees, "a recipe's trees are the tiles it was handed")
	var lots: Array[Rect2i] = [Rect2i(10, 10, 4, 4)]
	map.set_building_lots(lots)
	t.check(map.building_lots() == lots, "the lots of buildings are the ones it was handed")
	t.check(not map.has_stretch() and not map.is_void(Vector2i.ZERO), "a map has no stretch until one begins")
	map.begin_stretch()
	var own := Vector2i(10, 5)
	map.add_stretch_tile(own, GameEnums.TileType.SIDEWALK)
	t.check(map.has_stretch() and map.in_stretch(own) and not map.in_stretch(Vector2i(11, 5))
			and map.tile_at(own) == GameEnums.TileType.SIDEWALK, "a stretch holds the tiles added to it")
	t.check(not map.is_void(Vector2i(11, 5)), "its void waits until it is shown")
	map.show_stretch()
	t.check(map.is_void(Vector2i(11, 5)) and not map.is_void(own),
			"a shown stretch makes every other tile void")
	_check_the_tile_types_are_what_tile_at_answers(t, map, "a map showing a stretch and a recipe window")
	var lot := Rect2i(33, 5, 3, 3)
	map.add_stretch_building(lot, {"height": 2})
	t.check(map.has_stretch_building_on(lot) and map.stretch_building_lots() == [lot],
			"a stretch's building stands on the lot it was added for")
	map.add_stretch_prop({"at": Vector2.ONE})
	map.add_stretch_litter({"at": Vector2.ONE})
	t.check(map.stretch_prop_list().size() == 1 and map.stretch_litter_list().size() == 1,
			"a stretch's props and litter are the ones added to it")
	map.add_stretch_crack(own, Vector2i(1, 2))
	t.check(map.stretch_crack_at(own) == Vector2i(1, 2) and map.stretch_crack_at(from) == null,
			"a stretch's crack is on the tile it was added for")
	t.check(not map.has_recipe_dawn_ground(), "no dawn ground is kept until it is asked for")
	map.keep_dawn_ground()
	t.check(map.has_recipe_dawn_ground(), "the dawn ground is kept once it is asked for")
