extends RefCounted
## Block purposes and the arcs they travel.
##
## This is where the invariant M15 replaced gets checked. The old rule was that the
## `CityMap` is immutable for the run; the new one is weaker and still load-bearing:
##
##     the street lattice and the block boundaries are fixed for the run;
##     what a block *is* may change, and only ever along the arc the generator planned.
##
## The first half is testable and is tested here, hard: pushing every block to the end of
## its arc must not move a single walkable tile. The geometry the player learns stays true
## whatever happens to the city on top of it.

const SEEDS := 24
const BASE_SEED := 90210
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

## Generated once and shared. Each of these tests wants the same sweep, and generating a
## city is the expensive part of this suite by a wide margin.
var _maps: Array[CityMap] = []

func run(t: TestRunner) -> void:
	for i in SEEDS:
		_maps.append(CityGenerator.generate(BASE_SEED + i * 7, Lattices.game()))
	_test_every_block_has_an_arc(t)
	_test_arcs_only_move_forward(t)
	_test_enough_calm_survives_the_whole_run(t)
	_test_a_cause_only_fires_where_the_arc_expects_it(t)
	_test_purposes_never_change_what_is_walkable(t)
	_test_a_requisitioned_block_stops_being_calm(t)
	_test_a_courtyard_can_be_reached(t)
	_test_the_same_seed_plans_the_same_arcs(t)
	_test_the_trees_of_a_lot_keep_their_distance(t)
	_test_a_quiet_square_is_dressed_with_its_monument(t)
	_test_tree_runs_are_straight_runs_of_three_to_five(t)
	_test_tree_runs_are_fixed_for_the_seed(t)
	_test_trees_line_only_the_streets_a_run_may_take(t)
	_test_a_side_street_of_her_first_walks_has_trees_near_its_ends_alone(t)
	_test_pits_keep_their_spacing_across_a_whole_run(t)
	_test_the_spacing_is_the_runs_own_on_streets_of_two_widths(t)
	_test_a_pit_is_on_its_streets_inner_sidewalk_on_streets_of_two_widths(t)
	_test_a_run_stays_off_a_precinct_on_streets_of_two_widths(t)
	_test_two_runs_on_one_line_keep_their_gap_on_streets_of_two_widths(t)
	_test_a_pit_is_never_on_a_junction_or_a_mouth(t)
	await _test_street_tree_beds_are_ground_decals(t)
	await _test_unstreamed_decals_draw_every_bed(t)

func _map(index: int = 0) -> CityMap:
	return _maps[index]

## Every block belongs to exactly one lot, and every lot has a plan starting on day 1.
##
## Since M21 a lot is not always a block: a four-block calm zone is one entry in `block_plans`
## and four blocks of ground, and the three it absorbed are known only by the anchor `anchor_of()`
## names for them. The two sets have to partition the city between them — a block in neither is
## ground nothing paints, and a block in both is a park with a building in the middle of it.
func _test_every_block_has_an_arc(t: TestRunner) -> void:
	var map := _map()
	var absorbed := 0
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			if map.anchor_of(Vector2i(x, y)) != Vector2i(x, y):
				absorbed += 1
	t.check(map.plans_by_block().size() + absorbed == Tuning.CITY_BLOCKS.x * Tuning.CITY_BLOCKS.y,
			"every block is in exactly one lot (%d lots, %d absorbed)"
			% [map.plans_by_block().size(), absorbed])
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			t.check(map.has_plan_for(map.anchor_of(block)),
					"block %s belongs to a lot with an arc" % block)
	for block: Vector2i in map.blocks_with_plans():
		var plan: BlockPlan = map.plans_by_block()[block]
		t.check(plan.step_count() >= 1, "block %s has at least a starting purpose" % block)
		t.check(plan.step_at(0).from_day == 1, "block %s starts on day 1" % block)
		t.check(plan.step_at(0).cause == GameEnums.BlockCause.SCHEDULED,
				"block %s does not need a cause to be what it starts as" % block)

## An arc is a line, not a tree: it never goes backwards in time, so a player who learns
## that a boarded-up street is on its way to something worse is never wrong about the order.
func _test_arcs_only_move_forward(t: TestRunner) -> void:
	for i in SEEDS:
		var map := _map(i)
		for block: Vector2i in map.blocks_with_plans():
			var plan: BlockPlan = map.plans_by_block()[block]
			var previous := 0
			for step: BlockPlan.Step in plan.steps_in_order():
				t.check(step.from_day >= previous,
						"seed %d block %s: arc days never go backwards" % [map.city_seed(), block])
				previous = step.from_day
				t.check(step.from_day <= Tuning.RUN_LENGTH_DAYS,
						"seed %d block %s: no step is scheduled past the run"
						% [map.city_seed(), block])

## The hard floor. A day can only be won on calm ground, so an arc set that takes all of it
## makes an unwinnable run rather than a hard one. Checked on the *last* day, with every
## scheduled step taken and every event-caused one forced, which is the worst case.
func _test_enough_calm_survives_the_whole_run(t: TestRunner) -> void:
	for i in SEEDS:
		var map := _map(i)
		var state := _worst_case(map)
		var calm := state.calm_blocks(map.plans_by_block())
		t.check(calm.size() >= CityGenerator.MIN_CALM_BLOCKS_AT_END,
				"seed %d ends the run with %d calm blocks, needs %d"
				% [map.city_seed(), calm.size(), CityGenerator.MIN_CALM_BLOCKS_AT_END])

## A fire in a block whose plan has no fire in it leaves the shell and changes nothing else.
## Without this a scar anywhere would drag every block it touched along somebody else's arc.
func _test_a_cause_only_fires_where_the_arc_expects_it(t: TestRunner) -> void:
	var map := _map()
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)

	var unmoved := 0
	for block: Vector2i in map.blocks_with_plans():
		var before := state.purpose_of(map.plans_by_block(), block)
		# Day 1 is before every fire step's from_day, so nothing may move.
		state.apply_cause(map.plans_by_block(), block, GameEnums.BlockCause.FIRE, 1)
		if state.purpose_of(map.plans_by_block(), block) == before:
			unmoved += 1
	t.check(unmoved == map.plans_by_block().size(),
			"a cause before its arc's day moves nothing (%d of %d moved)"
			% [map.plans_by_block().size() - unmoved, map.plans_by_block().size()])

	# And a calm block has no fire step at all, whatever day it is.
	var calm_unmoved := true
	for block in map.calm_blocks_now():
		var before := state.purpose_of(map.plans_by_block(), block)
		state.apply_cause(map.plans_by_block(), block, GameEnums.BlockCause.FIRE,
				Tuning.RUN_LENGTH_DAYS)
		if state.purpose_of(map.plans_by_block(), block) != before:
			calm_unmoved = false
	t.check(calm_unmoved, "a fire in a park does not turn the park into a burnt-out block")

## The replacement invariant, stated as a test. Push every block to the end of its arc and
## the set of walkable tiles must be identical, tile for tile. No requisition, boarding or
## fire can seal a street, open a shortcut, or move the route the player learned on day 1.
func _test_purposes_never_change_what_is_walkable(t: TestRunner) -> void:
	for i in SEEDS:
		var map := _map(i)
		var before := _walkable_set(map)
		map.repaint(_worst_case(map))
		var after := _walkable_set(map)
		t.check(before == after,
				"seed %d: the whole run's worth of change moves no walkable tile"
				% map.city_seed())
	# And on blocks of 10 with the least rows of a building 4, where the two pieces beside her doorstep are
	# front yards: solid ground no building stands over, which no purpose's change opens.
	var yards := 0
	for i in 4:
		var map := CityGenerator.generate(BASE_SEED + i * 7, Lattices.housed(Lattices.seven_up_six_across(10, 2), 4))
		var before := _walkable_set(map)
		map.repaint(_worst_case(map))
		t.check(before == _walkable_set(map),
				"seed %d on blocks of 10: the whole run's worth of change moves no walkable tile" % map.city_seed())
		for yard in map.front_yard_lots():
			yards += 1
			for tile in map.rect_tiles(yard):
				t.check(not map.is_walkable(tile),
						"seed %d: the front yard's tile %s is still solid at the end of the run" % [map.city_seed(), tile])
	t.check(yards > 0, "the cities on blocks of 10 have front yards to ask (%d found)" % yards)

## Requisitioning is the point of the whole mechanism: the same ground, no longer calm.
func _test_a_requisitioned_block_stops_being_calm(t: TestRunner) -> void:
	var found := false
	for i in SEEDS:
		var map := _map(i)
		var state := _worst_case(map)
		map.repaint(state)
		for block: Vector2i in map.blocks_with_plans():
			if state.purpose_of(map.plans_by_block(), block) \
					!= GameEnums.BlockPurpose.REQUISITIONED:
				continue
			found = true
			var layout: BlockLayout = map.layout_of(block)
			for tile in map.rect_tiles(layout.open_ground()):
				t.check(not Tile.is_calm(map.tile_at(tile)),
						"seed %d: requisitioned block %s has no calm ground left"
						% [map.city_seed(), block])
				t.check(map.is_walkable(tile),
						"seed %d: requisitioned block %s is still walkable"
						% [map.city_seed(), block])
		if found:
			return
	t.check(found, "at least one seed in the sweep requisitions something")

## A court with no way in is a hole in the map. The first version of courtyards was exactly
## that and failed the connectivity check on every seed; the archway is why it does not.
func _test_a_courtyard_can_be_reached(t: TestRunner) -> void:
	for i in SEEDS:
		var map := _map(i)
		var reachable := map.walk_field(map.home_tile_rect().position)
		for rect in map.courtyard_lots():
			for tile in map.rect_tiles(rect):
				t.check(map.reaches(reachable, tile),
						"seed %d: courtyard tile %s is reachable from home"
						% [map.city_seed(), tile])

func _test_the_same_seed_plans_the_same_arcs(t: TestRunner) -> void:
	var first := CityGenerator.generate(BASE_SEED + 21, Lattices.game())
	var second := CityGenerator.generate(BASE_SEED + 21, Lattices.game())
	var same := first.plans_by_block().size() == second.plans_by_block().size()
	for block: Vector2i in first.blocks_with_plans():
		var a: BlockPlan = first.plans_by_block()[block]
		var b: BlockPlan = second.plans_by_block().get(block)
		if not b or a.step_count() != b.step_count():
			same = false
			break
		for step in a.step_count():
			if a.step_at(step).purpose != b.step_at(step).purpose \
					or a.step_at(step).from_day != b.step_at(step).from_day \
					or a.step_at(step).cause != b.step_at(step).cause:
				same = false
	t.check(same, "the same seed plans the same arcs")

## Two trees planted closer than the wider of their canopies read as one clump. A lot's trees are
## placed by `ParkTrees` with a spacing between them (a park's own stand in groups, `ParkFurniture`), so this drives the real placement
## pipeline (a built `City`, a real `start_day`) across a few seeds and holds every pair of trees
## `CityMap.anchor_of` puts in the same lot at least as far apart as the wider of the two is drawn,
## each at its own picture and scale.
func _test_the_trees_of_a_lot_keep_their_distance(t: TestRunner) -> void:
	var checked_any_pair := false
	for seed_value: int in [BASE_SEED, BASE_SEED + 7, BASE_SEED + 14]:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var run := RunCity.started_run(BASE_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("m100-tree-spacing:%d" % seed_value)
		city.start_day(state, 1, rng)

		# Grouped by the lot's own anchor (`CityMap.anchor_of`), not by which of a zone's four
		# blocks a tree happens to sit on: a four-block calm zone is one lot, and `_dress_block`'s
		# own spacing check only ever compares trees it placed in the same call.
		var by_lot := {}
		for node in city.props():
			var prop := node as Prop
			if prop == null or prop.kind() != Prop.Kind.TREE:
				continue
			var anchor: Vector2i = map.anchor_of(map.block_at(prop.position))
			var lot: Array = by_lot.get(anchor, [])
			lot.append(prop)
			by_lot[anchor] = lot

		for anchor: Vector2i in by_lot:
			var trees: Array = by_lot[anchor]
			for i in trees.size():
				for j in range(i + 1, trees.size()):
					checked_any_pair = true
					var a: Prop = trees[i]
					var b: Prop = trees[j]
					var apart := a.position.distance_to(b.position)
					var wider := maxf(TreePictures.drawn_size(a.variant(), a.scale_factor()).x,
							TreePictures.drawn_size(b.variant(), b.scale_factor()).x)
					t.check(apart >= wider,
							"seed %d lot %s: two trees %.1fpx apart, under the %.1fpx the wider is drawn"
							% [seed_value, anchor, apart, wider])
		city.free()
	t.check(checked_any_pair, "at least one lot across these seeds had more than one tree to check")

## **A quiet square is dressed with its statue or fountain at its centre** (minty-hedgehog 11): the
## real dressing (a built `City`, a real `start_day`) on the first two cities of the sweep that have a
## square stands exactly one, of the kind the layout carved, at the middle of its footing, with no tree
## within the widest canopy's width of its base, at the largest a tree is drawn; and a square the arc requisitions keeps it standing on the
## churned ground, since its footing is solid all run and the dressing reads the layout, not the day's
## purpose.
func _test_a_quiet_square_is_dressed_with_its_monument(t: TestRunner) -> void:
	var dressed := 0
	var requisitioned := 0
	var clearance := Prop.MONUMENT_FOOTING_RADIUS + TreePictures.widest_canopy() * ParkTrees.SCALES.y
	for map in _maps:
		var squares: Array[Vector2i] = []
		for block: Vector2i in map.blocks_with_plans():
			if map.layout_of(block).has_monument():
				squares.append(block)
		if squares.is_empty():
			continue
		var run := RunCity.started_run(BASE_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("monuments:%d" % map.city_seed())
		city.start_day(state, 1, rng)
		for block in squares:
			var layout: BlockLayout = map.layout_of(block)
			var centre := map.tile_rect_to_world(layout.monument_rect()).get_center()
			var wanted := Prop.Kind.FOUNTAIN if layout.monument() == BlockLayout.Monument.FOUNTAIN \
					else Prop.Kind.STATUE
			var standing := _monuments_at(city, centre)
			t.check(standing.size() == 1 and standing[0] == wanted,
					"seed %d square %s: one %s stands at its centre (%s)"
					% [map.city_seed(), block, Prop.Kind.keys()[wanted], standing])
			var nearest := INF
			for node in city.props():
				var prop := node as Prop
				if prop != null and prop.kind() == Prop.Kind.TREE:
					nearest = minf(nearest, prop.position.distance_to(centre))
			t.check(nearest >= clearance, "seed %d square %s: the nearest tree stands %.0fpx from it, past %.0fpx"
					% [map.city_seed(), block, nearest, clearance])
			dressed += 1
		for block in squares:
			var plan: BlockPlan = map.plans_by_block()[block]
			for step in plan.steps_in_order():
				if step.becomes() != GameEnums.BlockPurpose.REQUISITIONED:
					continue
				var later := CityState.new()
				later.begin_day(map.plans_by_block(), step.earliest_day())
				if later.purpose_of(map.plans_by_block(), block) != GameEnums.BlockPurpose.REQUISITIONED:
					continue
				city.start_day(later, step.earliest_day(), rng)
				var centre := map.tile_rect_to_world(map.layout_of(block).monument_rect()).get_center()
				t.check(_monuments_at(city, centre).size() == 1,
						"seed %d square %s: requisitioned on day %d, it keeps its statue or fountain"
						% [map.city_seed(), block, step.earliest_day()])
				requisitioned += 1
		city.free()
		if dressed >= 2:
			break
	t.check(dressed > 0, "the sweep had quiet squares to dress (%d)" % dressed)
	print("  quiet squares: %d dressed, %d asked again once requisitioned" % [dressed, requisitioned])

## The kinds of the statues and fountains `city` stands within a pixel of `centre`.
func _monuments_at(city: City, centre: Vector2) -> Array[Prop.Kind]:
	var found: Array[Prop.Kind] = []
	for node in city.props():
		var prop := node as Prop
		if prop != null and prop.kind() in [Prop.Kind.STATUE, Prop.Kind.FOUNTAIN] \
				and prop.position.distance_to(centre) < 1.0:
			found.append(prop.kind())
	return found

# -------------------------------------------------------------- street trees ---

## The shape the player asked for: *"continuous segments of 3/4/5 blocks randomly placed on the
## map in both directions"*. A run is straight by construction — one corridor index, consecutive
## blocks — so what is worth asserting is that construction holds against a real lattice: every
## street of every run is a real ordinary street, no run is shorter or longer than the bounds, no
## two runs share a street, and both directions actually occur across a sweep.
func _test_tree_runs_are_straight_runs_of_three_to_five(t: TestRunner) -> void:
	var horizontal_seen := false
	var vertical_seen := false
	var total := 0
	for map in _maps:
		var taken := {}
		for run in StreetTrees.runs(map):
			total += 1
			horizontal_seen = horizontal_seen or run.horizontal
			vertical_seen = vertical_seen or not run.horizontal
			t.check(run.length >= StreetTrees.STREET_TREE_RUN_MIN_BLOCKS \
					and run.length <= StreetTrees.STREET_TREE_RUN_MAX_BLOCKS,
					"seed %d: a run is %d blocks long, outside %d-%d"
					% [map.city_seed(), run.length, StreetTrees.STREET_TREE_RUN_MIN_BLOCKS,
					StreetTrees.STREET_TREE_RUN_MAX_BLOCKS])
			var keys := run.segment_keys()
			t.check(keys.size() == run.length, "seed %d: a run names one street per block"
					% map.city_seed())
			for i in keys.size():
				var key: Vector3i = keys[i]
				t.check(not taken.has(key),
						"seed %d: street %s is in two runs at once" % [map.city_seed(), key])
				taken[key] = true
				t.check(map.has_street(key),
						"seed %d: a run covers %s, which is not a street this city has"
						% [map.city_seed(), key])
				var segment := map.street_network().by_key(key)
				t.check(segment != null and segment.horizontal == run.horizontal,
						"seed %d: a run's streets all run the same way" % map.city_seed())
				if i > 0:
					var previous: Vector3i = keys[i - 1]
					var step := Vector2i(key.x, key.y) - Vector2i(previous.x, previous.y)
					t.check(step == (Vector2i.RIGHT if run.horizontal else Vector2i.DOWN),
							"seed %d: a run's blocks are consecutive along one line" % map.city_seed())
	t.check(total > 0, "there were runs to check (%d across %d seeds)" % [total, SEEDS])
	t.check(horizontal_seen and vertical_seen,
			"runs are placed in both directions across the sweep")

## Trees are geometry she learns, so they are fixed for the run like a building: the same seed
## has to give the same runs and the same pits, whatever order anybody asks in.
func _test_tree_runs_are_fixed_for_the_seed(t: TestRunner) -> void:
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	var again := CityGenerator.generate(BASE_SEED, Lattices.game())
	var first := StreetTrees.planted(map)
	var second := StreetTrees.planted(again)
	var third := StreetTrees.planted(map)
	t.check(first.size() == second.size() and first.size() == third.size(),
			"the same seed plants the same number of trees (%d, %d, %d)"
			% [first.size(), second.size(), third.size()])
	var same := true
	for i in mini(first.size(), second.size()):
		if first[i].place() != second[i].place() or first[i].street() != second[i].street():
			same = false
	t.check(same, "the same seed plants the same trees in the same pits")

## **Rare, in the player's word** *(2026-09-12: "trees must be quite rare to be able to still place
## vans restaurants etc.")*. What keeps them rare is a rule about the placement, stated exactly on
## drawn cities (a `CityMap` filled in through the writers the generator uses, one purpose and one
## lattice to the case): a run is only ever laid on streets that are ordinary, in the lattice and in
## front of housing or shops, whole or not at all; there are at most `StreetTrees.STREET_TREE_RUNS`
## of them, none shares a street with another, and no tree stands off a run. How large a share of a
## *generated* city's ordinary streets that comes to is a measurement and not a test:
## `tests/probes/m115_tree_rarity.gd` prints it over 54 generated cities.
func _test_trees_line_only_the_streets_a_run_may_take(t: TestRunner) -> void:
	_check_a_full_lattice_is_lined_by_a_handful_of_runs(t)
	_check_runs_stay_on_the_one_street_line_that_may_take_them(t)
	_check_a_stretch_too_short_for_a_run_takes_none(t)
	_check_no_street_in_front_of_calm_ground_is_lined(t)
	_check_the_main_road_is_never_lined(t)

## A city every street of which a run may take: the whole lattice, every block housing.
func _drawn_city(purpose: GameEnums.BlockPurpose, lattice := Lattices.game(), seed_value := 4242) -> CityMap:
	var map := CityMap.new(lattice)
	map.generated_from(seed_value)
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			map.plan_block(Vector2i(x, y), BlockPlan.of(purpose))
	return map

## The street keys of `runs`, as a set.
## **A street of her first two walks that runs across has a tree only at its first or last pit**, since one further in would
## leave that sidewalk no room for what shuts a side street there; it has trees like any other.
func _test_a_side_street_of_her_first_walks_has_trees_near_its_ends_alone(t: TestRunner) -> void:
	var beside := 0
	for map in _maps:
		for tree in StreetTrees.planted(map):
			if tree.street().z != 0 or not map.tutorial_ground().marks(tree.street()):
				continue
			beside += 1
			var tiles := map.street_network().by_key(tree.street()).tile_rect()
			t.check(mini(tree.tile().x - tiles.position.x, tiles.end.x - 1 - tree.tile().x) <= 1,
					"seed %d: the tree at %s stands near an end of its street" % [map.city_seed(), tree.tile()])
	t.check(beside > 0, "some such street has trees (%d)" % beside)

func _run_streets(runs: Array[StreetTrees.Run]) -> Dictionary:
	var keys := {}
	for run in runs:
		for key in run.segment_keys():
			keys[key] = true
	return keys

func _check_a_full_lattice_is_lined_by_a_handful_of_runs(t: TestRunner) -> void:
	var map := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	var runs := StreetTrees.runs(map)
	var run_streets := _run_streets(runs)
	var along_runs := 0
	for run in runs:
		along_runs += run.length
	t.check(not runs.is_empty(), "a lattice every street of which may be lined is lined somewhere")
	t.check(runs.size() <= StreetTrees.STREET_TREE_RUNS,
			"at most %d runs (%d)" % [StreetTrees.STREET_TREE_RUNS, runs.size()])
	t.check(run_streets.size() == along_runs,
			"no street is in two runs (%d streets over %d blocks of run)"
			% [run_streets.size(), along_runs])
	t.check(run_streets.size() <= StreetTrees.STREET_TREE_RUNS * StreetTrees.STREET_TREE_RUN_MAX_BLOCKS,
			"the runs cover at most %d streets (%d)" % [StreetTrees.STREET_TREE_RUNS
			* StreetTrees.STREET_TREE_RUN_MAX_BLOCKS, run_streets.size()])
	var planted := StreetTrees.planted(map)
	t.check(not planted.is_empty(), "and the runs carry trees")
	for tree in planted:
		t.check(run_streets.has(tree.street()),
				"the tree at %s stands on a street of a run (%s)" % [tree.tile(), tree.street()])

## Every street but one line of eleven blocks is out of the lattice: whatever runs there are lie on it.
func _check_runs_stay_on_the_one_street_line_that_may_take_them(t: TestRunner) -> void:
	var map := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	var line := 4
	for segment in map.street_network().segments():
		var key := segment.key()
		if key.z != 0 or key.y != line:
			map.mark_street_absent(key)
	var runs := StreetTrees.runs(map)
	t.check(not runs.is_empty(), "the one street line that is left is lined")
	for run in runs:
		t.check(run.horizontal and run.index == line,
				"the run at %d along %d (horizontal: %s) lies on the street line left"
				% [run.first, run.index, run.horizontal])
	for tree in StreetTrees.planted(map):
		t.check(tree.street().z == 0 and tree.street().y == line,
				"the tree at %s stands on the street line left" % tree.tile())

## A run is taken whole or not at all (a run is a *place*, never a trimmed stretch): two streets in
## the lattice in a row are fewer than the shortest run, so none is laid there.
func _check_a_stretch_too_short_for_a_run_takes_none(t: TestRunner) -> void:
	var map := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	var kept: Array[Vector3i] = []
	for i in StreetTrees.STREET_TREE_RUN_MIN_BLOCKS - 1:
		kept.append(Vector3i(3 + i, 4, 0))
	for segment in map.street_network().segments():
		if not kept.has(segment.key()):
			map.mark_street_absent(segment.key())
	t.check(StreetTrees.runs(map).is_empty(),
			"%d streets in a row are too few for a run" % kept.size())
	t.check(StreetTrees.planted(map).is_empty(), "and nothing is planted")

## Streets in front of parks, squares and courtyards have no trees; a street with housing on one side
## and a park on the other is lined, one with calm on both is not.
func _check_no_street_in_front_of_calm_ground_is_lined(t: TestRunner) -> void:
	var all_calm := _drawn_city(GameEnums.BlockPurpose.PARK)
	t.check(StreetTrees.runs(all_calm).is_empty(), "no run beside parks only")
	t.check(StreetTrees.planted(all_calm).is_empty(), "and no tree")
	var half := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			if x % 2 == 0:
				half.plan_block(Vector2i(x, y), BlockPlan.of(GameEnums.BlockPurpose.FOREST))
	var runs := StreetTrees.runs(half)
	t.check(not runs.is_empty(), "streets with housing on one side are lined")
	for key: Vector3i in _run_streets(runs):
		# A segment key names the block it runs along the north or west edge of (`Vector3i(x, y, 0)`
		# is the street above block (x, y), `Vector3i(x, y, 1)` the street left of it), and the
		# block across is one step back: stated here from the drawn map's own plans, not by asking
		# `StreetTrees` which blocks it looked at.
		var across := Vector2i(key.x, key.y - 1) if key.z == 0 else Vector2i(key.x - 1, key.y)
		var fronts_housing := false
		for block: Vector2i in [Vector2i(key.x, key.y), across]:
			if half.has_plan_for(block) and half.starting_purpose(block) == GameEnums.BlockPurpose.RESIDENTIAL:
				fronts_housing = true
		t.check(fronts_housing, "the street %s of a run is in front of housing" % key)

## The main road is crossed rather than walked, so no run lies on it: with its corridor the only
## street line left in the lattice, nothing is lined, and with another line beside it, only that one.
func _check_the_main_road_is_never_lined(t: TestRunner) -> void:
	var main_road := 5
	var only_the_main_road := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	only_the_main_road.lay_main_road(main_road)
	for segment in only_the_main_road.street_network().segments():
		if segment.key().z != 1 or segment.key().x != main_road:
			only_the_main_road.mark_street_absent(segment.key())
	t.check(StreetTrees.runs(only_the_main_road).is_empty(),
			"the main road is the only street line left and nothing is lined")

	var beside := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL)
	beside.lay_main_road(main_road)
	for segment in beside.street_network().segments():
		if segment.key().z != 1 or absi(segment.key().x - main_road) > 1:
			beside.mark_street_absent(segment.key())
	var runs := StreetTrees.runs(beside)
	t.check(not runs.is_empty(), "the lines either side of the main road are lined")
	for run in runs:
		t.check(run.index != main_road,
				"no run goes down the main road (the run at %d down line %d)" % [run.first, run.index])

## The spacing is measured over the **run**, not over one street — which is the whole difference
## between "a pit every other lot-length" and "a pit every other lot-length within each block".
## Checked per kerb line, since the two kerbs of a street are two independent rows.
func _test_pits_keep_their_spacing_across_a_whole_run(t: TestRunner) -> void:
	var pairs := 0
	for map in _maps:
		var by_line := {}
		for tree in StreetTrees.planted(map):
			var horizontal := tree.street().z == 0
			# One key per kerb line: the axis, the cross coordinate the row stands on, and nothing
			# about which street of the run a given pit belongs to.
			var line := Vector3i(1 if horizontal else 0,
					tree.tile().y if horizontal else tree.tile().x, 0)
			var row: Array = by_line.get(line, [])
			row.append(tree.place().x if horizontal else tree.place().y)
			by_line[line] = row
		for line: Vector3i in by_line:
			var row: Array = by_line[line]
			var lot_lengths := 2.0 * map.lattice().cross_streets(line.x == 0).period_px()
			row.sort()
			for i in range(row.size() - 1):
				pairs += 1
				var apart: float = row[i + 1] - row[i]
				t.check(apart >= lot_lengths,
						"seed %d: two pits on one kerb line %.0fpx apart, under the %.0fpx floor"
						% [map.city_seed(), apart, lot_lengths])
	t.check(pairs > 0, "there were neighbouring pits to measure (%d)" % pairs)

## **Two lot-lengths are the run's own**: with streets seven tiles wide up the screen and six across it, a run
## across passes a street of seven each block and keeps its pits 960px apart, one down passes a street of six
## and keeps 896, so some of its pits stand nearer than a run across lets them.
func _test_the_spacing_is_the_runs_own_on_streets_of_two_widths(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var nearest := {true: INF, false: INF}
	for i in 12:
		var last := {}
		var pits := StreetTrees.planted(_drawn_city(GameEnums.BlockPurpose.RESIDENTIAL, lattice, 4242 + i))
		pits.sort_custom(func(a: Fixture, b: Fixture) -> bool:
			return a.place().x + a.place().y < b.place().x + b.place().y)
		for tree in pits:
			var across := tree.street().z == 0
			var line := Vector2i(1 if across else 0, tree.tile().y if across else tree.tile().x)
			var at := tree.place().x if across else tree.place().y
			if last.has(line):
				nearest[across] = minf(nearest[across], at - float(last[line]))
			last[line] = at
	t.check(nearest[true] == 960.0, "two pits of a run across the screen are 960px apart or more, nearest %.0f"
			% nearest[true])
	t.check(nearest[false] == 896.0, "and of one down it 896, nearest %.0f" % nearest[false])

## **A pit is on the sidewalk tile against the curb, in mid-block**, with streets seven tiles wide up the screen and
## six across it: on tiles 1 and 5 of a street up, which starts every 15 tiles, and on rows 1 and 4 of one across,
## which starts every 14; and between them along the street, a tile or more from either street mouth.
func _test_a_pit_is_on_its_streets_inner_sidewalk_on_streets_of_two_widths(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var sides := {true: {}, false: {}}
	var astray: Array[Vector2i] = []
	for i in 6:
		for tree in StreetTrees.planted(_drawn_city(GameEnums.BlockPurpose.RESIDENTIAL, lattice, 4242 + i)):
			var key := tree.street()
			var up := key.z == 1
			var at := tree.tile() - Vector2i(15 * key.x, 14 * key.y)
			sides[up][at.x if up else at.y] = true
			# A street up passes a street of six before its block, one across a street of seven.
			var along := at.y - 6 if up else at.x - 7
			if along < 1 or along > 6 or tree.place() != (Vector2(tree.tile()) + Vector2(0.5, 0.5)) * 32.0:
				astray.append(tree.tile())
	for up: bool in [true, false]:
		var found: Array = (sides[up] as Dictionary).keys()
		found.sort()
		t.check(found == ([1, 5] if up else [1, 4]), "the pits of a street %s stand on tiles %s of it"
				% ["up" if up else "across", found])
	t.check(astray.is_empty(), "and in mid-block: %s" % [astray])

## **A street is asked what it is in its own block**: with a precinct on the sixth and seventh blocks of the only
## street line left, runs are laid on the six blocks above it and the three below, and on none of it.
func _test_a_run_stays_off_a_precinct_on_streets_of_two_widths(t: TestRunner) -> void:
	var lined := {}
	for i in 12:
		var map := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL, Lattices.seven_up_six_across(8, 2), 4242 + i)
		map.add_precinct(Vector4i(1, 3, 6, 7))
		for segment in map.street_network().segments():
			if segment.key().z != 1 or segment.key().x != 3:
				map.mark_street_absent(segment.key())
		for key: Vector3i in _run_streets(StreetTrees.runs(map)):
			lined[key.y] = true
	var blocks: Array = lined.keys()
	blocks.sort()
	t.check(blocks == [0, 1, 2, 3, 4, 5, 8, 9, 10], "the blocks lined beside the precinct are %s" % [blocks])

## **Two runs on one street line keep two lot-lengths between their nearest pits**, whole blocks of it: three blocks
## from one run's last to the next one's first where a lot-length is a block and the street that crosses there. With
## streets twelve tiles wide up the screen and six across it the lot-lengths are twenty tiles and fourteen, and a
## run that took the other's would keep four blocks or two. On blocks 14 tiles of 48px wide a block is 672px, and a run
## that counted it in tiles of 32 would keep four as well.
func _test_two_runs_on_one_line_keep_their_gap_on_streets_of_two_widths(t: TestRunner) -> void:
	var of_two_widths := Lattices.of(8, 2, 2, 8)
	for case: Array in [[of_two_widths, 0], [of_two_widths, 1],
			[Lattices.asked_for({"block": "14x10", "tile": "48x32"}), 0]]:
		var lattice: StreetLattice = case[0]
		var axis: int = case[1]
		var nearest := 100
		for i in 24:
			var map := _drawn_city(GameEnums.BlockPurpose.RESIDENTIAL, lattice, 4242 + i)
			for segment in map.street_network().segments():
				if segment.key().z != axis or (segment.key().y if axis == 0 else segment.key().x) != 4:
					map.mark_street_absent(segment.key())
			var runs := StreetTrees.runs(map)
			for run in runs:
				for other in runs:
					if other.first > run.first:
						nearest = mini(nearest, other.first - (run.first + run.length - 1))
		t.check(nearest == 3, "two runs %s the screen are three blocks apart or more, nearest %d"
				% ["across" if axis == 0 else "up", nearest])

## The mouth margin is what keeps a pit off a crossing and off a checkpoint's own doorway, and it
## has to keep holding inside a run — a run's junctions are the places two of its streets meet, so
## they are exactly where a naive walk along the line would plant one.
func _test_a_pit_is_never_on_a_junction_or_a_mouth(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for tree in StreetTrees.planted(map):
			checked += 1
			var horizontal := tree.street().z == 0
			var along: int = tree.tile().x if horizontal else tree.tile().y
			var crossing := Lattices.game().cross_streets(not horizontal)
			var within := posmod(along, crossing.period())
			t.check(within >= crossing.width(),
					"seed %d: a pit at %s stands in a junction" % [map.city_seed(), tree.tile()])
			var into_block := within - crossing.width()
			t.check(into_block >= 1 and into_block <= crossing.block() - 2,
					"seed %d: a pit at %s stands in a street mouth" % [map.city_seed(), tree.tile()])
	t.check(checked > 0, "there were pits to check (%d)" % checked)

## A street tree keeps its upright art in the y-sorted entity layer, while the bed it stands in is
## owned by the flat decal layer. This is the rendering boundary that keeps a one-tile bed from
## covering the stroller while preserving the tree's ordinary sorting behavior.
##
## The beds are read off a recording drawer handed to the city's decals the way the city hands its
## own (`CityDecals.draw_through()`), the decals' streamed chunks prepared again with it
## (`refresh_street_tree_pits()`, which the city calls on a day's closures) and every chunk of the
## city prepared (`update_view()`, which the residency calls). The residency is first brought to the
## view the camera gives, where it stands while the camera does, so its own frame neither prepares
## nor releases a chunk while the beds are read.
func _test_street_tree_beds_are_ground_decals(t: TestRunner) -> void:
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	var run := RunCity.started_run(BASE_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var library := AtlasLibrary.new()
	RunCity.build(city, run, map, null, false, library)
	var decals: CityDecals = city.get_node("Decals")
	var planted := map.fixtures().of_kind(Fixture.Kind.STREET_TREE)
	var recorder := RecordingSceneryDrawer.new()
	decals.draw_through(recorder)
	city.prepare_scenery_in(Rect2(map.doorstep_world_position() - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0))
	decals.refresh_street_tree_pits()
	var whole := Rect2(Vector2.ZERO, map.world_size()).grow(
			SceneryGround.CHUNK_TILES * Tuning.TILE_SIZE)
	decals.update_view(whole, whole)
	await t.get_tree().process_frame
	var tree_count := 0
	for node in city.props():
		var prop := node as Prop
		if prop != null and prop.kind() == Prop.Kind.STREET_TREE:
			tree_count += 1
	t.check(planted.size() > 0, "the rendering contract has a planted tree to inspect")
	t.check(tree_count == planted.size() and tree_count > 0,
			"each planted street tree keeps one upright entity")
	var bed := library.region(CityDecals.TREE_PIT)
	_check_one_bed_for_each_tree(t, _beds_drawn(recorder.shown(), bed), bed, planted, map,
			"the city's streamed decals")
	t.check(not recorder.shown().is_empty()
			and recorder.shown().all(func(entry: Dictionary) -> bool:
				return (entry.canvas as Node).get_parent() == decals),
			"the beds are drawn by the decal layer's own chunks")
	var entities: Node2D = city.get_node("Entities")
	t.check(decals.get_parent() == city and entities.get_parent() == city,
			"beds and upright trees share the city but use separate layers")
	t.check(decals.z_index < entities.z_index and decals.get_index() < entities.get_index(),
			"beds draw below upright trees and the stroller")
	city.free()

## The decals drawn whole on their own canvas, the way they draw when they are not streamed: every
## bed of a planted tree drawn once, through the drawer they are handed.
func _test_unstreamed_decals_draw_every_bed(t: TestRunner) -> void:
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	var planted := map.fixtures().of_kind(Fixture.Kind.STREET_TREE)
	var atlas := AtlasLibrary.new()
	atlas.acquire(CityDecals.DECORATION_ATLAS)
	var recorder := RecordingSceneryDrawer.new()
	var decals := CityDecals.new()
	decals.use_atlas(atlas)
	decals.draw_through(recorder)
	decals.set_street_tree_pits(planted, map)
	t.add_child(decals)
	await t.get_tree().process_frame
	t.check(recorder.shown().all(func(entry: Dictionary) -> bool: return entry.canvas == decals),
			"unstreamed decals draw on their own canvas")
	var bed := atlas.region(CityDecals.TREE_PIT)
	_check_one_bed_for_each_tree(t, _beds_drawn(recorder.shown(), bed), bed, planted, map,
			"unstreamed decals")
	decals.free()
	atlas.release(CityDecals.DECORATION_ATLAS)

# ------------------------------------------------------------------ helpers ---

## Where each bed in `shown` was drawn, by its rectangle, counted: `bed` is the bed's picture.
func _beds_drawn(shown: Array[Dictionary], bed: Texture2D) -> Dictionary:
	var beds := {}
	for entry in shown:
		if entry.texture == bed:
			beds[entry.rect] = beds.get(entry.rect, 0) + 1
	return beds

## Every planted tree whose pit the map has not emptied has one bed (`bed`, the picture) drawn
## centred on its position at the picture's own size, and nothing else is drawn as a bed.
func _check_one_bed_for_each_tree(t: TestRunner, beds: Dictionary, bed: Texture2D,
		planted: Array[Fixture], map: CityMap, what: String) -> void:
	var expected := {}
	for entry in planted:
		if not map.is_tree_pit_emptied(entry.tile()):
			var rect := Rect2(entry.place() - bed.get_size() * 0.5, bed.get_size())
			expected[rect] = expected.get(rect, 0) + 1
	t.check(not expected.is_empty(), "%s: there are beds to draw (%d)" % [what, expected.size()])
	t.check(beds == expected,
			"%s: each planted street tree has one ground-layer bed (%d beds drawn for %d trees)"
			% [what, beds.size(), expected.size()])

## The end of the run with everything that could happen having happened: every scheduled
## step taken and every event-caused step forced.
func _worst_case(map: CityMap) -> CityState:
	var state := CityState.new()
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		state.begin_day(map.plans_by_block(), day)
		for block: Vector2i in map.blocks_with_plans():
			state.apply_cause(map.plans_by_block(), block, GameEnums.BlockCause.FIRE, day)
			state.apply_cause(map.plans_by_block(), block, GameEnums.BlockCause.MILITARY, day)
	return state

func _walkable_set(map: CityMap) -> Dictionary:
	var walkable := {}
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.is_walkable(tile):
				walkable[tile] = true
	return walkable
