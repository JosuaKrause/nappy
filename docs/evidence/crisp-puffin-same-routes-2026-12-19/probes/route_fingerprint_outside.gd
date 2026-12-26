extends RefCounted
## **`tests/probes/route_fingerprint.gd` for twelve seeds outside its 48, on the game's lattice and on one
## with streets seven tiles wide up the screen and six across (blocks of eight, sidewalks of two)**, every
## day of each: it prints the tree, the corridor, the closures and the seals of a day (`RF`) and the
## escape's chains (`RFE`), and not the grid or the floods, which `RouteTree` does not touch. The header
## below is the original's.
##
## **Everything a day plans on the route search's cells, printed as one hash a piece**, so a change to
## the cells, the grid or the growth can be shown to leave the game's answers what they were. Not a
## suite: it prints rather than asserts. Run by name, before and after a change, and compare the two:
##
##     tools/test.sh probes/route_fingerprint.gd > before.txt
##     grep '^RF' before.txt > before.fp     (and the same for after; `diff` the two)
##
## `SEEDS` generated cities (`FIRST_SEED` in steps of `SEED_STEP`), each on every day of the run,
## planned as the dawn plans it (`DayPlanner`): the block arcs, the day's tutorial route, the tree, the
## region plan, the closures, the holds and the seals. An `RF` line a day holds the hash of:
##
## - `grid`, every node's cell and every boundary it has, of the grid the tree is grown on and of the one that
##   sees the precinct posts;
## - `flood`, which tiles the doorstep reaches with nothing blocked and round twelve discs of blocked
##   tiles;
## - `tree`, every branch's routes cell by cell, the tree's cells, its streets, rim, gaps, junctions
##   and end tiles;
## - `corridor`, how far off the routes every tile is;
## - `closures`, the streets the day closes and how;
## - `seals`, every seal's body, where it stands and its row.
##
## An `RFE` line a city holds the escape's two chains, cell by cell, and the streets they leave open.

const SEEDS: Array[int] = [700001, 700102, 700203, 700304, 700405, 700506,
		800003, 800104, 800205, 800306, 800407, 800508]

func run(t: TestRunner) -> void:
	var days := 0
	for wide: bool in [false, true]:
		var lattice: StreetLattice = Lattices.seven_up_six_across(8, 2) if wide else Lattices.game()
		for seed_value in SEEDS:
			var map := CityGenerator.generate(seed_value, lattice)
			var walks := TutorialWalks.on(map)
			for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
				_print_a_day(map, walks, day, wide)
				days += 1
			_print_the_escape(map, wide)
	print("RF_TOTAL %d days" % days)
	t.check(days > 0, "there were days to print (%d)" % days)

func _print_a_day(map: CityMap, walks: TutorialWalks, day: int, wide: bool) -> void:
	var spec := DaySpec.for_day(day)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var walked := walks.route_for(spec.tutorial_walk())
	var tree := RouteTree.for_day(map, day, walked)
	var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region)
	map.close_streets(closures)
	map.clear_day_holds()
	for closure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
	var boundary := {}
	for segment in region.wall_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
		boundary[segment.key()] = true
	for segment in region.door_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
		boundary[segment.key()] = true
	for rect in region.walled_alleys():
		boundary[rect.position] = true
	for rect in region.door_alleys():
		boundary[rect.position] = true
	if spec.keeps_the_home_streets_clear():
		for segment in map.street_network().around_blocks(
				Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary,
			map.held_streets(), walked, region.door_plans())
	var shut: Array[String] = []
	for closure in closures:
		shut.append("%s %s" % [closure.street_key(), closure.kind()])
	var bodies: Array[String] = []
	for plan in seals:
		bodies.append("%s %s %s %s %s" % [plan.row_id(), plan.placed_at(), plan.body_at(),
				plan.faces(), plan.blocking_radius()])
	print("RF %d %s %d | tree %d (%d branches) | corridor %d | closures %d (%d) | seals %d (%d)"
			% [map.city_seed(), wide, day, _tree_of(tree),
			tree.branches().size(), _corridor_of(map, tree), hash(shut), shut.size(),
			hash(bodies), bodies.size()])

func _grid_of(map: CityMap) -> int:
	var said: Array = []
	for mover: Mover in [null, Mover.ground()]:
		var grid := ReachabilityGrid.build(map, mover)
		for node in grid.node_count():
			said.append(grid.cell_of(node))
			said.append(grid.any_tile_of(node))
			said.append(grid.neighbours(node))
	return hash(said)

func _floods_of(map: CityMap, day: int) -> int:
	var grid := ReachabilityGrid.build(map)
	var from := map.world_to_tile(map.doorstep_world_position())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("discs:%d:%d" % [map.city_seed(), day])
	var blocked := {}
	for _k in 12:
		var centre := Vector2i(rng.randi_range(0, map.size_in_tiles().x - 1),
				rng.randi_range(0, map.size_in_tiles().y - 1))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				blocked[centre + Vector2i(dx, dy)] = true
	var answers := PackedByteArray()
	for shut: Dictionary in [{}, blocked]:
		var reached := grid.flood([from], shut)
		for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
			answers.append(1 if grid.reaches(tile, shut, reached) else 0)
	return hash(answers)

func _tree_of(tree: RouteTree) -> int:
	var said: Array = []
	for branch in tree.branches():
		said.append(branch.area)
		said.append(branch.routes)
	said.append(tree.cells())
	for segment in tree.streets_on_the_walk():
		said.append(segment.key())
	said.append(tree.rim())
	said.append(tree.gaps())
	said.append(tree.junctions())
	said.append(tree.end_tiles().keys())
	return hash(said)

func _corridor_of(map: CityMap, tree: RouteTree) -> int:
	var corridor := tree.corridor()
	var depths := PackedByteArray()
	for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
		depths.append(corridor.depth(tile))
		depths.append(1 if corridor.carries_a_route(tile) else 0)
	return hash(depths)

func _print_the_escape(map: CityMap, wide: bool) -> void:
	var walk := FinalePlanner.route(map)
	var said: Array = []
	for chain in walk.chains:
		said.append(chain.cells.keys())
		said.append(chain.complete)
	said.append(walk.open_cells.keys())
	for segment in walk.streets_on_the_walk():
		said.append(segment.key())
	for rect in map.alley_lots():
		said.append(walk.reaches_the_alley(map, rect))
	print("RFE %d %s | %s | %d" % [map.city_seed(), wide, walk.summary(0), hash(said)])
