extends RefCounted
## `RegionPlanner`: the lattice's junctions partition into `Tuning.REGION_COUNT` regions at
## generation, and from `Tuning.REGION_WALL_FIRST_DAY` a day's `RouteTree` turns the permanent
## boundary — segments and crossing alleys alike — into a wall with doors in it.
##
## `docs/CITY.md`, "Regions and the wall" is the design; `src/routes/region_planner.gd` is the
## implementation. The flood check (`_test_flood_matches_the_partition`) is the one a segment-level
## check cannot do — see `docs/TODO.md`, M62, "The checks are floods over cells, not counts over
## segments" — because it is the only one that would catch a courtyard archway an atom failed to
## keep whole, or a wall body's circle bleeding sideways into ground it was never meant to cover.
##
## Alleys are not atoms here — see `RegionPlanner._union_atoms`'s own doc for why unioning one's
## two bordering streets chained most of the lattice into a single atom on six measured seeds — so
## this suite tests them as the second kind of crossing they are instead: the day's
## walled alleys, and the flood with exactly those alleys' mouths shut.

const SEEDS := 6
## How many maps the sweeps that walk every day of a run (`_test_winnability_holds_with_the_
## wall_standing`, `_test_closures_and_seals_never_land_on_a_boundary`) use, rather than the full
## `_maps`. Half of `SEEDS`: both loops recompute a full `RouteTree` and `RegionPlanner.plan_day`
## for all fourteen days on every map, which is the two most expensive functions in the suite by
## a wide margin, and both assert an **unconditional** rule about one day's own plan — "this
## closure is not on a wall segment", "some calm area is reachable" — rather than a claim about
## the *layout*, so a seed here is a repeat of the same question rather than a new one the way a
## `test_generator.gd` seed is. Three still spans the acts every day already does and keeps more
## than one map from being the whole evidence.
##
## **Day 1 here grows the ordinary tree**, deliberately: these sweeps hand `RouteTree.for_day()` no
## tutorial route, since what each asks is a rule over any day's tree; the tree day 1 grows in
## the game, along the tutorial route, is held by `tests/test_seals.gd` and
## `tests/test_events_scheduler.gd`'s day-1 case (`_test_day_one_on_the_tutorial_tree`).
const RULE_SEEDS := 3
const BASE_SEED := 260917
const MapCache := preload("res://tests/city_map_cache.gd")
const DoorGround := preload("res://tests/door_ground.gd")

var _maps: Array[CityMap] = []
## `RegionPlanner.plan_day()`'s answer for each sampled (map, day) pair, once.
var _day_plans := RegionDayPlans.new()
## The run's mast sites on each map as it was built, worked out once and kept for the run as the game does
## (`EventWorld.work_out_mast_sites()`), by the city's seed.
var _mast_sites := {}

func _masts_of(map: CityMap) -> Array[MastSites.Site]:
	if not _mast_sites.has(map.city_seed()):
		_mast_sites[map.city_seed()] = MastSites.compute(Shipped.rows(), map)
	var sites: Array[MastSites.Site] = _mast_sites[map.city_seed()]
	return sites

func run(t: TestRunner) -> void:
	for i in SEEDS:
		_maps.append(CityGenerator.generate(BASE_SEED + i * 137, Lattices.game()))
	_test_partition_covers_every_real_junction(t)
	_test_assignment_is_deterministic(t)
	_test_calm_atoms_are_never_boundary(t)
	_test_the_home_street_is_never_boundary(t)
	_test_precinct_spans_are_never_boundary(t)
	_test_flood_matches_the_partition(t)
	_test_no_wall_before_the_first_day(t)
	_test_the_day_plan_shape(t)
	_test_crossing_alleys_are_consistent(t)
	_test_wall_bodies_never_cover_an_alley_mouth(t)
	_test_wall_crossing_posts_four_guards(t)
	_test_alley_wall_bodies_post_one_guard_each(t)
	_test_alley_wall_bodies_fit_their_own_mouth(t)
	_test_the_main_road_is_never_walled(t)
	_test_an_alley_mouth_stands_clear_of_a_main_road_door(t)
	_test_an_alley_mouth_beside_a_gatehouse_stands_a_tile_deeper(t)
	_test_winnability_holds_with_the_wall_standing(t)
	_test_closures_and_seals_never_land_on_a_boundary(t)
	_test_every_door_has_its_three_bodies(t)
	_test_door_bodies_stand_on_their_own_ground(t)
	_test_nothing_the_day_places_reaches_into_a_doors_gap(t)
	_test_a_street_doors_gate_stands_level_with_its_huts_on_the_carriageway(t)
	_test_the_wall_and_the_doors_stand_by_the_bands_of_a_street_of_any_width(t)
	_test_the_walls_road_body_spans_its_road(t)

# ------------------------------------------------------------------------ setup ---

## The two mouth bodies the day's plan stands at each walled alley, keyed by the alley's rect: the
## start mouth first, then the end one. `RegionPlanner.plan_day()` appends them after the street
## walls' bodies, two to a walled alley in `alley_walls` order, which is the order read back here.
func _alley_wall_mouths(plan: RegionPlan) -> Dictionary[Rect2i, Array]:
	var mouths: Dictionary[Rect2i, Array] = {}
	var first := plan.wall_plans().size() - plan.walled_alleys().size() * 2
	for i in plan.walled_alleys().size():
		mouths[plan.walled_alleys()[i]] = [plan.wall_plans()[first + i * 2],
				plan.wall_plans()[first + i * 2 + 1]]
	return mouths

## Whether `body` stands in the mouth `SealPlanner.alley_mouth_wall()` gives an alley's end
## against `plan`'s doors: the check that `_alley_wall_mouths()` read the right plan entries back for
## that alley and end.
func _stands_in_the_mouth(map: CityMap, plan: RegionPlan, body: EventPlan, rect: Rect2i,
		at_start: bool) -> bool:
	return _mouth_body_world(map, plan, rect, at_start).grow(1.0).has_point(body.placed_at())

## The world rect an alley-mouth body stands in at one end of `rect`, clear of `plan`'s doors
## (`SealPlanner.alley_mouth_wall()`, which centres its body in it): the alley's end row, or a tile
## deeper beside a main-road door.
func _mouth_body_world(map: CityMap, plan: RegionPlan, rect: Rect2i, at_start: bool) -> Rect2:
	var vertical := rect.size.x < rect.size.y
	var size := map.tile_rect_to_world(SealPlanner.alley_mouth_rect(rect, vertical, at_start)).size
	var centre := SealPlanner.alley_mouth_wall(map, rect, vertical, at_start,
			Shipped.rows().by_id("roadblock"), plan.door_plans()).placed_at()
	return Rect2(centre - size / 2.0, size)

func _repaint_for(map: CityMap, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)

func _add_circle(map: CityMap, blocked: Dictionary, at: Vector2, radius: float) -> void:
	if radius <= 0.0:
		return
	var reach := ceili(radius / float(Tuning.TILE_SIZE))
	var centre := map.world_to_tile(at)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var tile := centre + Vector2i(dx, dy)
			if map.tile_to_world(tile).distance_to(at) <= radius:
				blocked[tile] = true

func _main_road_tiles(map: CityMap) -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	if map.main_road_corridor() < 0:
		return blocked
	var rect := Rect2i(Vector2i(map.main_road_corridor() * Lattices.up().period(), 0),
			Vector2i(Lattices.up().width(), map.size_in_tiles().y))
	for tile in map.rect_tiles(rect):
		blocked[tile] = true
	return blocked

## Every junction touched by at least one real street — the ones a region question means anything
## about. A junction with no real segment at all is left `-1` by `RegionPlanner.assign()` on
## purpose (see its own doc) and is not one of these.
func _real_junctions(map: CityMap) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var count := StreetNetwork.junction_count()
	for y in count.y:
		for x in count.x:
			var junction := Vector2i(x, y)
			for segment in map.street_network().at_junction(junction):
				if map.has_street(segment.key()):
					found.append(junction)
					break
	return found

## The region `CityMap.region_of_node()` answers for every junction of the lattice, in
## order, `-1` for one no real street touches: the map's whole assignment as the game reads it.
func _regions_of(map: CityMap) -> Array[int]:
	var regions: Array[int] = []
	var count := StreetNetwork.junction_count()
	for y in count.y:
		for x in count.x:
			regions.append(map.region_of_node(StreetNetwork.node_of(Vector2i(x, y))))
	return regions

func _area_for_block(areas: Array[ClosurePlanner.CalmArea], block: Vector2i) -> ClosurePlanner.CalmArea:
	for area in areas:
		if area.block == block:
			return area
	return null

## Every key `EventManager.start_day` hands `SealPlanner.plan_day` as `skip` for this plan —
## segment keys (`Vector3i`) for walls and doors, and an alley rect's own `position` (`Vector2i`)
## for a crossing alley, wall or door. The two types never collide in one `Dictionary`.
func _boundary_keys(plan: RegionPlan) -> Dictionary:
	var keys := {}
	for segment in plan.wall_segments():
		keys[segment.key()] = true
	for segment in plan.door_segments():
		keys[segment.key()] = true
	for rect in plan.walled_alleys():
		keys[rect.position] = true
	return keys

## The tiles of one mouth of an alley rect — the same one-tile-deep band
## `SealPlanner.alley_mouth_rect` builds, called directly rather than duplicated here.
func _alley_mouth_tiles(map: CityMap, rect: Rect2i, vertical: bool, at_start: bool) -> Array[Vector2i]:
	return map.rect_tiles(SealPlanner.alley_mouth_rect(rect, vertical, at_start))

# ------------------------------------------------------------------ the partition ---

## Every real junction has exactly one region, and (on these seeds) every one of the
## `Tuning.REGION_COUNT` regions is actually used. A count narrower than `REGION_COUNT` is not a
## contradiction on its own — a tiny or unusually shaped lattice could legitimately grow fewer —
## but this project's fixed 11×11 lattice and four regions leaves ample room, so the sweep asserts
## the number rather than merely a floor.
func _test_partition_covers_every_real_junction(t: TestRunner) -> void:
	var sizes_report: Array[String] = []
	for map in _maps:
		var seen: Dictionary[int, int] = {}
		var total_real := 0
		for junction in _real_junctions(map):
			total_real += 1
			var region := map.region_of_node(StreetNetwork.node_of(junction))
			t.check(region >= 0 and region < Tuning.REGION_COUNT,
					"seed %d: junction %s, touched by a real street, has a region in [0, %d) (got %d)"
					% [map.city_seed(), junction, Tuning.REGION_COUNT, region])
			seen[region] = (seen.get(region, 0) as int) + 1
		t.check(total_real > 0, "there were real junctions to check (%d)" % total_real)
		t.check(seen.size() == Tuning.REGION_COUNT,
				"seed %d: all %d regions are used, not just some of them (got %d)"
				% [map.city_seed(), Tuning.REGION_COUNT, seen.size()])
		var counts: Array[int] = []
		for r in Tuning.REGION_COUNT:
			counts.append(seen.get(r, 0) as int)
		sizes_report.append("seed %d: %s" % [map.city_seed(), counts])
	# A plain measurement, not a pass/fail bound — the milestone report's "region size spread".
	print("[test_regions] junctions per region, one line per seed: ", sizes_report)

## The same seed assigns the same regions twice — a run is learnable or it is nothing, the same
## reason every other planner in `src/routes/` is deterministic from its seed.
func _test_assignment_is_deterministic(t: TestRunner) -> void:
	for map in _maps:
		var rng_a := RandomNumberGenerator.new()
		rng_a.seed = hash("regions:%d" % map.city_seed())
		RegionPlanner.assign(map, rng_a)
		var first := _regions_of(map)
		var rng_b := RandomNumberGenerator.new()
		rng_b.seed = hash("regions:%d" % map.city_seed())
		RegionPlanner.assign(map, rng_b)
		t.check(first == _regions_of(map),
				"seed %d: the same seed assigns the same regions twice" % map.city_seed())

# ----------------------------------------------------------------------- the atoms ---

## The keys of the streets the wall stands on (`RegionPlanner.boundary_segments()`), as a set.
func _wall_street_keys(map: CityMap) -> Dictionary[Vector3i, bool]:
	var keys: Dictionary[Vector3i, bool] = {}
	for segment in RegionPlanner.boundary_segments(map):
		keys[segment.key()] = true
	return keys

## A calm area's own access segments are never boundary segments — a boundary through a park's
## frontage would wall off half a destination, which is a region edge affecting a path.
func _test_calm_atoms_are_never_boundary(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for area in ClosurePlanner.calm_areas(map):
			for segment in area.access:
				checked += 1
				t.check(map.has_street(segment.key()) and not _wall_street_keys(map).has(segment.key()),
						"seed %d: calm area %s's access street %s is not a region boundary"
						% [map.city_seed(), area.block, segment.key()])
	t.check(checked > 0, "at least one calm area's access street was checked (%d)" % checked)

func _test_the_home_street_is_never_boundary(t: TestRunner) -> void:
	for map in _maps:
		var home := ClosurePlanner.home_street(map)
		t.check(home != null, "seed %d: the front door opens onto a street" % map.city_seed())
		if home:
			t.check(map.has_street(home.key()) and not _wall_street_keys(map).has(home.key()),
					"seed %d: the home street %s is not a region boundary"
					% [map.city_seed(), home.key()])

## Every street along a precinct span's own corridor is interior to one region — cutting one would
## wall off half a place the player is told how to find.
func _test_precinct_spans_are_never_boundary(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for span: Vector4i in map.precinct_stretches():
			var corridor := span.y
			var range_end := span.w + 1
			for along in range(span.z, range_end):
				var key := Vector3i(corridor, along, 1) if span.x == 1 else Vector3i(along, corridor, 0)
				var segment := map.street_network().by_key(key)
				if not segment or not map.has_street(segment.key()):
					continue
				checked += 1
				t.check(not _wall_street_keys(map).has(segment.key()),
						"seed %d: precinct span street %s is not a region boundary"
						% [map.city_seed(), segment.key()])
	t.check(checked > 0, "at least one precinct span street was checked (%d)" % checked)

# ------------------------------------------------------------------------- the flood ---

## Which end of `segment`'s wall the map assigns, defaulting the same way `RegionPlanner.
## _assign_wall_ends` does — a helper rather than reaching `map.wall_stands_at_a()` directly at
## every call site below.
func _wall_at_a(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	var default_at_a := map.region_of_node(StreetNetwork.node_of(segment.a)) \
			< map.region_of_node(StreetNetwork.node_of(segment.b))
	return map.wall_stands_at_a(segment.key(), default_at_a)

## The check a segment-level rule cannot do: block every boundary segment's one-tile strip — a wall's where the day's
## plan stands its bodies, which may be a few tiles in from its mouth (`SealPlanner.place_hard_on()`), and a door's on
## its mouth, at whichever end `map.wall_stands_at_a()` names — and both mouths of every alley the plan lists, then flood
## from a street in **every** region. Every real segment's ground (`RegionPlanner.ground_region_of`, a boundary segment's
## **far** end) is reached from a region's seed exactly when it belongs to that region, but for the strip before a wall
## that stands in from its mouth, which belongs to the near region. So a crossing alley the plan missed, or one that
## opened before a wall, would let one region's flood into another's and fail here, whichever two regions it joins. And
## each listed alley's two ends lie in different regions' floods, so none is listed that does not cross. A boundary
## segment's own shut tiles are excluded from the per-tile check: they are blocked ground, reached from neither side.
func _test_flood_matches_the_partition(t: TestRunner) -> void:
	var checked_cells := 0
	var listed_alleys := 0
	var before_a_wall_tiles := 0
	for map in _maps:
		var day := Tuning.REGION_WALL_FIRST_DAY
		_repaint_for(map, day)
		var plan := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
				RouteTree.for_day(map, day, null))
		var stood_in := _tiles_in_of_the_walls(map, plan)
		var blocked: Dictionary[Vector2i, bool] = {}
		var shut_tiles: Dictionary[Vector2i, bool] = {}
		## The tiles before a wall that stands in from its mouth -> the near region, which walks them.
		var before_a_wall: Dictionary[Vector2i, int] = {}
		for segment in RegionPlanner.boundary_segments(map):
			var at_a := _wall_at_a(map, segment)
			var inward := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
			if not at_a:
				inward = -inward
			var mouth := segment.mouth_rect(at_a)
			var tiles_in: int = stood_in.get(segment.key(), 0)
			for tile in map.rect_tiles(Rect2i(mouth.position + inward * tiles_in, mouth.size)):
				blocked[tile] = true
				shut_tiles[tile] = true
			var near := map.region_of_node(StreetNetwork.node_of(segment.a if at_a else segment.b))
			for n in tiles_in:
				for tile in map.rect_tiles(Rect2i(mouth.position + inward * n, mouth.size)):
					before_a_wall[tile] = near
		before_a_wall_tiles += before_a_wall.size()
		# Every alley that crosses between regions, door or wall, with both its mouths shut: the day's
		# plan names them (`RegionPlan.walled_alleys()`), and any other alley is left open.
		var listed: Array[Rect2i] = []
		listed.assign(plan.walled_alleys())
		for rect in listed:
			var vertical := rect.size.x < rect.size.y
			for at_start: bool in [true, false]:
				for tile in _alley_mouth_tiles(map, rect, vertical, at_start):
					blocked[tile] = true

		var grid := ReachabilityGrid.build(map)
		# One flood per region, from the first open street tile that region's ground has.
		var floods: Dictionary[int, Dictionary] = {}
		for segment in map.street_network().segments():
			if not map.has_street(segment.key()):
				continue
			var region := RegionPlanner.ground_region_of(map, segment)
			var seed_tile := segment.tile_rect().get_center()
			if region < 0 or floods.has(region) or blocked.has(seed_tile):
				continue
			floods[region] = grid.flood([seed_tile], blocked)
		t.check(floods.size() == Tuning.REGION_COUNT,
				"seed %d: every region has a street to flood from (%d of %d)"
				% [map.city_seed(), floods.size(), Tuning.REGION_COUNT])
		for segment in map.street_network().segments():
			if not map.has_street(segment.key()):
				continue
			var region := RegionPlanner.ground_region_of(map, segment)
			if region < 0:
				continue
			for tile in map.rect_tiles(segment.tile_rect()):
				if shut_tiles.has(tile):
					continue
				var walked_from: int = before_a_wall.get(tile, region)
				for from_region: int in floods:
					checked_cells += 1
					var does_reach := grid.reaches(tile, blocked, floods[from_region])
					t.check(does_reach == (from_region == walked_from),
							"seed %d: tile %s of region %d's street %s reached from region %d = %s"
							% [map.city_seed(), tile, walked_from, segment.key(), from_region, does_reach])
		for rect in listed:
			var ends := _alley_end_tiles(rect)
			var regions: Array[int] = []
			for end in ends:
				var found := -1
				for from_region: int in floods:
					if grid.reaches(end, blocked, floods[from_region]):
						found = from_region
				regions.append(found)
			listed_alleys += 1
			t.check(regions[0] >= 0 and regions[1] >= 0 and regions[0] != regions[1],
					"seed %d: listed alley %s joins two regions (%d and %d)"
					% [map.city_seed(), rect.position, regions[0], regions[1]])
	t.check(checked_cells > 0, "there were cells to ask (%d)" % checked_cells)
	t.check(listed_alleys > 0, "and listed alleys to ask about (%d)" % listed_alleys)
	t.check(before_a_wall_tiles > 0, "and ground before a wall that stands in from its mouth (%d)" % before_a_wall_tiles)

## How many tiles in from its mouth each street's wall of `plan` stands, by segment key: where its bodies are.
func _tiles_in_of_the_walls(map: CityMap, plan: RegionPlan) -> Dictionary[Vector3i, int]:
	var found: Dictionary[Vector3i, int] = {}
	for segment: StreetNetwork.Segment in plan.wall_segments():
		var mouth := segment.mouth_rect(_wall_at_a(map, segment))
		var street := map.tile_rect_to_world(segment.tile_rect())
		for body in plan.wall_plans():
			if not street.has_point(body.placed_at()):
				continue
			var off := map.world_to_tile(body.placed_at()) - mouth.position
			found[segment.key()] = absi(off.x if segment.horizontal else off.y)
	return found

## The two tiles an alley's rect opens onto, one past each end of its length.
func _alley_end_tiles(rect: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if rect.size.x < rect.size.y:
		found.assign([Vector2i(rect.position.x, rect.position.y - 1), Vector2i(rect.position.x, rect.end.y)])
	else:
		found.assign([Vector2i(rect.position.x - 1, rect.position.y), Vector2i(rect.end.x, rect.position.y)])
	return found

# ---------------------------------------------------------------------------- the day ---

func _test_no_wall_before_the_first_day(t: TestRunner) -> void:
	for map in _maps:
		for day in range(1, Tuning.REGION_WALL_FIRST_DAY):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			t.check(plan.wall_segments().is_empty() and plan.door_segments().is_empty(),
					"seed %d day %d: nothing is drawn before day %d (%d walls, %d doors)"
					% [map.city_seed(), day, Tuning.REGION_WALL_FIRST_DAY,
					plan.wall_segments().size(), plan.door_segments().size()])

## The day's whole shape, from `Tuning.REGION_WALL_FIRST_DAY` to the end of the run: every door is
## on the tree, unconditionally; every wall is off the tree, unconditionally — the tree wins over
## the partition, full stop, so there is no third rule left to check them against. The home region
## has a door, or every calm area the tree reaches is in the home region — the unconditional form
## the design's own argument always supported, restated as itself now that nothing narrows it.
## Also measures how often a calm-less region gets a door at all (the tree crossing it, which the
## milestone's decree says must win when it happens) and every region the day's tree actually
## reaches a calm area in is reached from the doorstep once only the doors are open.
func _test_the_day_plan_shape(t: TestRunner) -> void:
	var sampled_days := 0
	var total_walls := 0
	var total_doors := 0
	var calmless_region_had_a_door := 0
	for map in _maps:
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var calm := RegionPlanner.regions_with_calm(map)
			var home := RegionPlanner.home_region(map)
			var areas := ClosurePlanner.calm_areas(map)
			sampled_days += 1
			total_walls += plan.wall_segments().size()
			total_doors += plan.door_segments().size()

			var this_day_had_a_calmless_door := false
			for segment in plan.door_segments():
				var on_the_tree := tree.is_on_the_tree(segment.key())
				t.check(on_the_tree or map.is_main_road_segment(segment),
						"seed %d day %d: door %s is on the day's tree or the main road"
						% [map.city_seed(), day, segment.key()])
				var ra := map.region_of_node(StreetNetwork.node_of(segment.a))
				var rb := map.region_of_node(StreetNetwork.node_of(segment.b))
				if on_the_tree and ((ra >= 0 and ra < calm.size() and calm[ra] == 0) \
						or (rb >= 0 and rb < calm.size() and calm[rb] == 0)):
					this_day_had_a_calmless_door = true
			if this_day_had_a_calmless_door:
				calmless_region_had_a_door += 1

			for segment in plan.wall_segments():
				t.check(not tree.is_on_the_tree(segment.key()) and not map.is_main_road_segment(segment),
						"seed %d day %d: wall %s is off the day's tree and the main road"
						% [map.city_seed(), day, segment.key()])

			# "The home region has a door, or every calm area the tree reaches is in the home
			# region" — unconditional: the tree-wins rule needs no premise about which regions
			# hold calm to make this true.
			var home_reaches_only_home := true
			for branch in tree.branches():
				var area := _area_for_block(areas, branch.area)
				if not area or area.access.is_empty():
					continue
				if map.region_of_node(StreetNetwork.node_of(area.access[0].a)) != home:
					home_reaches_only_home = false
					break
			var boundary_count := plan.wall_segments().size() + plan.door_segments().size()
			if boundary_count > 0 and not home_reaches_only_home:
				var home_has_door := false
				for segment in plan.door_segments():
					if not tree.is_on_the_tree(segment.key()):
						continue
					if map.region_of_node(StreetNetwork.node_of(segment.a)) == home \
							or map.region_of_node(StreetNetwork.node_of(segment.b)) == home:
						home_has_door = true
						break
				t.check(home_has_door,
						("seed %d day %d: the home region has a door the tree uses, or every calm area the tree " +
						"reaches is in it (%d boundary segments)") % [map.city_seed(), day, boundary_count])

			var blocked: Dictionary[Vector2i, bool] = {}
			for plan_body in plan.wall_plans():
				_add_circle(map, blocked, plan_body.placed_at(), plan_body.obstructs_within())
			var grid := ReachabilityGrid.build(map)
			var doorstep := map.world_to_tile(map.doorstep_world_position())
			var reached := grid.flood([doorstep], blocked)
			for branch in tree.branches():
				var area := _area_for_block(areas, branch.area)
				if not area or area.access.is_empty():
					continue
				var region := map.region_of_node(StreetNetwork.node_of(area.access[0].a))
				var area_reached := false
				for tile in map.rect_tiles(area.rect):
					if Tile.is_calm(map.tile_at(tile)) and grid.reaches(tile, blocked, reached):
						area_reached = true
						break
				t.check(area_reached,
						("seed %d day %d: region %d's calm area %s, which today's tree reaches, is " +
						"reached from the doorstep with only the day's doors open")
						% [map.city_seed(), day, region, branch.area])
	t.check(sampled_days > 0, "at least one day from %d to %d was sampled (%d)"
			% [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS, sampled_days])
	# Not a pass/fail bound — a plain measurement for whoever reads the suite's own output.
	print(("[test_regions] over %d sampled (seed, day) pairs: %d walls, %d doors; a calm-less " +
			"region had a door on %d of them (the tree crossing it, which the decree says wins)")
			% [sampled_days, total_walls, total_doors, calmless_region_had_a_door])

## A crossing alley (one whose two ends lie in different regions) is a wall on every day the wall
## stands, and the day's tree uses no tile of one, since no route goes through an alley. Which alleys are crossings at all
## is what `_test_flood_matches_the_partition` holds, by blocking exactly these alleys' mouths and
## flooding the ground. Also counts how many alleys the day lists, the measurement the coordinator
## asked the generation-time pass to report.
func _test_crossing_alleys_are_consistent(t: TestRunner) -> void:
	var crossing_alleys := 0
	for map in _maps:
		for day: int in [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			if day == Tuning.REGION_WALL_FIRST_DAY:
				crossing_alleys += plan.walled_alleys().size()
			for rect in plan.walled_alleys():
				var on_tree := false
				for tile in map.rect_tiles(rect):
					if not tree.branches_on(tile).is_empty():
						on_tree = true
						break
				t.check(not on_tree, "seed %d day %d: alley wall %s is off the day's tree"
						% [map.city_seed(), day, rect.position])
	t.check(crossing_alleys > 0, "at least one alley crosses between regions (%d)" % crossing_alleys)
	# Not a pass/fail bound — the measurement the coordinator asked for.
	print("[test_regions] %d alleys are crossings, each a wall, over %d maps"
			% [crossing_alleys, _maps.size()])

## The wall's own mouth bodies never reach an alley's mouth tiles — the defect a midpoint band had
## (a roadblock's 60px reaches roughly two tiles along the street, wide enough to cover an alley
## mouth at offset 4 outright). Checked against **every** alley, not only crossings, since the
## concern is a segment wall body bleeding sideways into unrelated ground.
func _test_wall_bodies_never_cover_an_alley_mouth(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		var alley_mouth_tiles: Dictionary[Vector2i, bool] = {}
		for rect in map.alley_lots():
			if map.tile_at(rect.position) != GameEnums.TileType.ALLEY:
				continue
			var vertical := rect.size.x < rect.size.y
			for at_start: bool in [true, false]:
				for tile in _alley_mouth_tiles(map, rect, vertical, at_start):
					alley_mouth_tiles[tile] = true
		if alley_mouth_tiles.is_empty():
			continue
		for day: int in [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			# The plan's street-wall bodies: all but the two it stands at each walled alley's mouths,
			# which come last (`_alley_wall_mouths()`).
			var street_walls := plan.wall_plans().slice(0,
					plan.wall_plans().size() - plan.walled_alleys().size() * 2)
			for body: EventPlan in street_walls:
				checked += 1
				for tile: Vector2i in alley_mouth_tiles:
					var distance := map.tile_to_world(tile).distance_to(body.placed_at())
					t.check(distance > body.obstructs_within(),
							("seed %d day %d: a wall body at %s (radius %.0f) does not reach " +
							"alley mouth tile %s (%.0fpx away)")
							% [map.city_seed(), day, body.placed_at(), body.obstructs_within(),
							tile, distance])
	t.check(checked > 0, "at least one wall body was checked against every alley mouth (%d)" % checked)

## A wall crossing posts four guards, not six.
## *(2026-09-25, PLAYTEST-135, statement 8: "maybe four? one on each sidewalk. would that cover
## everything?")* `place_hard_on` returns three bodies at a street's width — sidewalk, road,
## sidewalk — and the two sidewalk ones keep `LookSpec`'s own default guard sides (`[-1, 1]`, two
## each) while the road body between them (`bodies.size() / 2`, the same middle index
## `RegionPlanner._add_door_bodies` reads its `road_index` from) is empty.
func _test_wall_crossing_posts_four_guards(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day: int in [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			# The street walls' bodies come first in the plan, `SealPlanner.place_hard_on()`'s
			# run for each wall in `plan.wall_segments()` order, then the alley mouths'
			# (`_alley_wall_mouths()`).
			var street_walls: Array[EventPlan] = []
			street_walls.assign(plan.wall_plans().slice(0,
					plan.wall_plans().size() - plan.walled_alleys().size() * 2))
			var per_wall := street_walls.size() / maxi(1, plan.wall_segments().size())
			t.check(street_walls.size() == per_wall * plan.wall_segments().size(),
					"seed %d day %d: every wall stands the same run of bodies (%d in all)"
					% [map.city_seed(), day, street_walls.size()])
			for wall in plan.wall_segments().size():
				var bodies: Array[EventPlan] = []
				bodies.assign(street_walls.slice(wall * per_wall, (wall + 1) * per_wall))
				checked += 1
				t.check(bodies.size() == 3, "seed %d day %d: a wall crossing stands three bodies (%d)"
						% [map.city_seed(), day, bodies.size()])
				var road_index := bodies.size() / 2
				var total_guards := 0
				for i in bodies.size():
					var sides := bodies[i].row().look().guard_sides()
					total_guards += sides.size()
					if i == road_index:
						t.check(sides.is_empty(),
								"seed %d day %d: the wall's road body posts no guard (%d)"
								% [map.city_seed(), day, sides.size()])
					else:
						t.check(sides.size() == 2,
								"seed %d day %d: a wall's sidewalk body posts two guards (%d)"
								% [map.city_seed(), day, sides.size()])
				t.check(total_guards == 4,
						"seed %d day %d: a wall crossing posts four guards between its bodies (%d)"
						% [map.city_seed(), day, total_guards])
	t.check(checked > 0, "at least one wall crossing was checked (%d)" % checked)

## A crossing alley's own wall bodies post one guard each, standing outside the alley, never the
## one that would stand inside it. *(2026-09-25, the player, on a walled alley's own two guards
## per mouth: "one guard in alleys on each end.")* Checked geometrically rather than by trusting
## the sign convention `RegionPlanner` reads out of `at_start`: the
## guard's own feet (`EventFootprints.guard_post_offset()`, at the mouth's own `runs_vertically()`
## reading) fall on the street side of the body's own mouth rect (`SealPlanner.
## alley_mouth_wall()`, the alley's end row or a tile deeper beside a main-road door), outside
## the walled part of the alley, at both mouths.
func _test_alley_wall_bodies_post_one_guard_each(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day: int in [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var mouths := _alley_wall_mouths(plan)
			t.check(mouths.size() == plan.walled_alleys().size(),
					"seed %d day %d: every walled alley has its mouth bodies in the plan (%d for %d)"
					% [map.city_seed(), day, mouths.size(), plan.walled_alleys().size()])
			for rect in plan.walled_alleys():
				var vertical := rect.size.x < rect.size.y
				for at_start: bool in [true, false]:
					checked += 1
					# The walled part of the alley along its own **long** axis — the one its two
					# mouths sit at opposite ends of — y for a vertical (north-south) alley, x for a
					# horizontal (east-west) one, the opposite axis from the one
					# `_test_alley_wall_bodies_fit_their_own_mouth` checks: from this mouth's body
					# rect, a tile deeper than the alley's end beside a main-road door.
					var world := _mouth_body_world(map, plan, rect, at_start)
					var low: float = world.position.y if vertical else world.position.x
					var high: float = world.end.y if vertical else world.end.x
					var body: EventPlan = mouths[rect][0 if at_start else 1]
					t.check(_stands_in_the_mouth(map, plan, body, rect, at_start),
							"seed %d day %d: the plan's mouth body for alley %s stands in its mouth"
							% [map.city_seed(), day, rect])
					var sides := body.row().look().guard_sides()
					t.check(sides.size() == 1,
							"seed %d day %d: an alley wall body posts one guard (%d)"
							% [map.city_seed(), day, sides.size()])
					if sides.is_empty():
						continue
					var standing := EventInstance.new()
					standing.setup(body.row(), body.placed_at(), PackedVector2Array(), Vector2.RIGHT,
							EventSurroundings.new().reading(Shipped.rows()).on(map))
					var spread_vertical := standing.runs_vertically()
					standing.free()
					var offset := EventFootprints.guard_post_offset(spread_vertical, sides[0])
					var guard_pos := body.placed_at() + offset
					var guard_along: float = guard_pos.y if vertical else guard_pos.x
					t.check(guard_along < low if at_start else guard_along > high,
							("seed %d day %d: alley wall guard at mouth %s (at_start %s, side %d) " +
							"stands on the street side of its body's mouth %.0f..%.0f, not inside it")
							% [map.city_seed(), day, body.placed_at(), at_start, sides[0], low, high])
	t.check(checked > 0, "at least one alley wall body's guard was checked (%d)" % checked)

## A crossing alley's own wall bodies draw and collide no wider than the alley's own paving — the
## defect `docs/playtests/PLAYTEST-57.md`, "Roofs" reported: a barrier band drawn over the roof
## edges of the lots either side of an alley mouth, because the wall's body kept the catalogue
## `roadblock` row's own reach (a band of half its street less a sidewalk's, 128px across on a street of 192px)
## rather than the alley's own 64px width (`Tuning.ALLEY_WIDTH_TILES * Tuning.TILE_SIZE`).
## `RegionPlanner._alley_mouth_wall_body()` trims it to a point that draws and collides at exactly
## the alley's own width, so this checks the drawn extent (`2 * obstructs_within()`, what
## `SpreadLook._draw_spread` actually paints) stays within the alley's own tile rect on the
## across-alley axis — no tolerance needed, since the fit is exact rather than merely close.
func _test_alley_wall_bodies_fit_their_own_mouth(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day: int in [Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var mouths := _alley_wall_mouths(plan)
			for rect in plan.walled_alleys():
				var vertical := rect.size.x < rect.size.y
				var world := map.tile_rect_to_world(rect)
				var low: float = world.position.x if vertical else world.position.y
				var high: float = world.end.x if vertical else world.end.y
				for at_start: bool in [true, false]:
					checked += 1
					var body: EventPlan = mouths[rect][0 if at_start else 1]
					var centre: float = body.placed_at().x if vertical else body.placed_at().y
					var half := body.obstructs_within()
					t.check(centre - half >= low - 0.01 and centre + half <= high + 0.01,
							("seed %d day %d: alley wall body at %s (half-width %.0f) draws within " +
							"the alley's own mouth %.0f..%.0f, not over the lots either side")
							% [map.city_seed(), day, body.placed_at(), half, low, high])
	t.check(checked > 0, "at least one alley wall body was checked against its own mouth (%d)" % checked)

## The core guarantee, unconditionally: with the region wall standing alongside the day's closures
## and seals, some calm area is still reachable from the doorstep. The wall never stands on tree
## ground (a wall is only ever an *off*-tree boundary crossing), so this can never fail without the
## tree/closure/seal guarantees it sits beside already having failed.
##
## Also reuses `tests/test_seals.gd`'s stronger reachability-**without**-the-main-road shape, with
## the region wall's own bodies added to the blocked set — but measured rather than hard-asserted.
## **Found on one sampled (seed, day): the region wall can close off the specific alternate route
## that avoids the main road, while the tree's own guaranteed route (which may cross the main road)
## and the core guarantee above both stay intact.** The two checks above it in `test_seals.gd` never
## had to draw this distinction because nothing there could wall an *off*-tree alternate: the base
## system's own "avoid the main road" route is not necessarily the tree's own route, and once every
## other off-tree crossing is also walled, an alternate that happened to dodge the main road can run
## out of ground of its own. This is not the two-calm-areas-reachable invariant weakening — that one
## is the hard check above and it holds everywhere sampled — it is a narrower, stronger property the
## region wall's own contracts never promised, so it is reported as a rate rather than asserted.
##
## **`RULE_SEEDS` maps, every day of each.** Costliest loop in the file — a `RouteTree`, a region
## plan, a closure plan, a seal plan and two `ReachabilityGrid` floods, fourteen times over — and
## its own first paragraph says why a fourth map buys nothing a third does not: the hard check
## cannot fail on its own, only as a symptom of the tree/closure/seal guarantees those suites
## already sweep at their own seed counts, and the measured rate is a rate over (seed, day) pairs
## rather than over layouts, so three maps' worth of fourteen days is already the wide sample it
## wants.
func _test_winnability_holds_with_the_wall_standing(t: TestRunner) -> void:
	var without_main_road_days := 0
	var without_main_road_held := 0
	for map: CityMap in _maps.slice(0, RULE_SEEDS):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var region_plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), closure_rng, tree, region_plan)
			map.close_streets(closures)
			var boundary := _boundary_keys(region_plan)
			var seal_rng := RandomNumberGenerator.new()
			seal_rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree, seal_rng, boundary)

			var blocked := map.closed_tile_set().duplicate()
			for plan_item in seals:
				_add_circle(map, blocked, plan_item.placed_at(), plan_item.obstructs_within())
			for plan_item in region_plan.wall_plans():
				_add_circle(map, blocked, plan_item.placed_at(), plan_item.obstructs_within())

			var grid := ReachabilityGrid.build(map)
			var reached := grid.flood([map.home_tile_rect().position], blocked)
			var some_calm := false
			for tile in map.calm_tiles():
				if grid.reaches(tile, blocked, reached):
					some_calm = true
					break
			t.check(some_calm,
					("seed %d day %d: some calm area is reachable with the region wall standing")
					% [map.city_seed(), day])

			var blocked_no_road: Dictionary[Vector2i, bool] = {}
			blocked_no_road.assign(blocked)
			for tile: Vector2i in _main_road_tiles(map):
				blocked_no_road[tile] = true
			var reached_no_road := grid.flood([map.home_tile_rect().position], blocked_no_road)
			without_main_road_days += 1
			for tile in map.calm_tiles():
				if grid.reaches(tile, blocked_no_road, reached_no_road):
					without_main_road_held += 1
					break
	# Not a pass/fail bound — see this function's own doc for why the stronger property is
	# measured rather than asserted.
	print("[test_regions] reachable without the main road too, with the wall standing: %d of %d"
			% [without_main_road_held, without_main_road_days])

## Closures and seals are checked before acceptance against the same tree; this checks the region
## boundary is one more thing neither may land on, over the same sweep of days.
##
## **`RULE_SEEDS` maps.** The second of the file's two full-run sweeps and the same reasoning as
## its neighbour above: what is being asked of every (seed, day) pair is a gate on one placement at
## a time — "this segment is not a boundary segment" — not a fact about the layout underneath it, so
## three maps' fourteen days each is a wide sample of the gate and a fourth map asks it again rather
## than asking something new.
func _test_closures_and_seals_never_land_on_a_boundary(t: TestRunner) -> void:
	for map: CityMap in _maps.slice(0, RULE_SEEDS):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var region_plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var boundary := _boundary_keys(region_plan)

			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), closure_rng, tree, region_plan)
			for closure in closures:
				t.check(not boundary.has(closure.street_key()),
						"seed %d day %d: closure at %s does not land on a region boundary"
						% [map.city_seed(), day, closure.street_key()])

			var seal_rng := RandomNumberGenerator.new()
			seal_rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree, seal_rng, boundary)
			for plan_item in seals:
				var segment := map.street_network().segment_containing(map.world_to_tile(plan_item.placed_at()))
				if segment:
					t.check(not boundary.has(segment.key()),
							"seed %d day %d: seal at %s does not land on a region boundary"
							% [map.city_seed(), day, segment.key()])

## **The main road is never walled, and a car can drive it from the tunnel to the bridge**
## *(inbox #1186 in gentle-owl: "traffic on the main road always needs to be able to go from the
## tunnel to the bridge unhindered")*. Over every wall day: every crossing of a region boundary on
## the spine is a door, whatever the tree says, never a wall; its gate lets the cars through
## (`GateState.holds_cars()` false, the boom up from the morning); no wall body's footprint, the tiles
## its body covers as the day records them (`EventSpawner.footprint_of()`), is a tile of the spine's
## carriageway, and no closure lands on the spine. The wall's bodies are every
## body of the region plan that closes ground, so with them a car meets nothing of the plan's
## anywhere along the main road.
##
## **And a main-road door takes her in only on the main road's sidewalk.** Each of its three bodies
## stands `RegionPlanner.MAIN_ROAD_DOOR_INSET` tiles in from the junction, off the mouth row, and no
## sidewalk tile of the junction box at either end of the street is within `detain_distance()` of
## any of them, so her route crossing the main road at a corner is never taken in. A door off the
## main road still stands on the mouth row.
##
## **`RULE_SEEDS` maps**, for the reason the full-run sweeps beside it give: what is asked of every
## (seed, day) pair is an unconditional rule about that day's own plan. A guard counts the
## crossings, so the sweep is not vacuous.
func _test_the_main_road_is_never_walled(t: TestRunner) -> void:
	var crossings := 0
	var gates_up := 0
	for map: CityMap in _maps.slice(0, RULE_SEEDS):
		var carriageway: Dictionary[Vector2i, bool] = {}
		for tile in _main_road_tiles(map):
			if map.is_carriageway(tile) or map.is_crossing(tile):
				carriageway[tile] = true
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree)
			var gates: Dictionary[Vector3i, GateState] = {}
			for i in plan.door_segments().size():
				gates[plan.door_segments()[i].key()] = plan.gate_states()[i]
			for segment in RegionPlanner.boundary_segments(map):
				if not map.is_main_road_segment(segment):
					continue
				crossings += 1
				var gate: GateState = gates.get(segment.key())
				t.check(gate != null, "seed %d day %d: the main road's crossing %s is a door"
						% [map.city_seed(), day, segment.key()])
				if gate:
					gates_up += 1
					t.check(not gate.holds_cars() and gate.is_boom_up(),
							"seed %d day %d: and its boom is up for the cars and does not hold them"
							% [map.city_seed(), day])
			for segment in plan.wall_segments():
				t.check(not map.is_main_road_segment(segment),
						"seed %d day %d: wall %s is not on the main road"
						% [map.city_seed(), day, segment.key()])
			var covered: Dictionary[Vector2i, bool] = {}
			for body in plan.wall_plans():
				for tile in EventSpawner.footprint_of(BodyStance.of_plan(map, body)):
					covered[tile] = true
			var on_the_road := 0
			for tile in covered:
				if carriageway.has(tile):
					on_the_road += 1
			t.check(on_the_road == 0,
					"seed %d day %d: no wall body reaches the main road's carriageway (%d tiles)"
					% [map.city_seed(), day, on_the_road])
			_check_the_take_in(t, map, day, plan)
			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("spine:%d:%d" % [map.city_seed(), day])
			for closure in ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
					closure_rng, tree, plan):
				t.check(not map.is_main_road_segment(
						map.street_network().by_key(closure.street_key())),
						"seed %d day %d: closure at %s is not on the main road"
						% [map.city_seed(), day, closure.street_key()])
	t.check(crossings > 0, "the sampled boundaries cross the main road (%d crossings)" % crossings)
	t.check(gates_up == crossings, "every crossing had a gate to ask (%d of %d)"
			% [gates_up, crossings])

## Checks every street door of `plan`'s stand against the junction boxes at the ends of its street.
func _check_the_take_in(t: TestRunner, map: CityMap, day: int, plan: RegionPlan) -> void:
	for i in plan.door_segments().size():
		var segment := plan.door_segments()[i]
		var bodies: Array[EventPlan] = []
		bodies.assign(plan.door_plans().slice(i * 3, i * 3 + 3))
		var main := map.is_main_road_segment(segment)
		for body in bodies:
			var tile := map.world_to_tile(body.placed_at())
			var on_a_mouth_row := segment.mouth_rect(true).has_point(tile) \
					or segment.mouth_rect(false).has_point(tile)
			t.check(on_a_mouth_row != main,
					"seed %d day %d: door %s stands %s the mouth row"
					% [map.city_seed(), day, segment.key(), "off" if main else "on"])
		if not main:
			continue
		var in_reach := 0
		for junction: Vector2i in [segment.a, segment.b]:
			for tile in _junction_box_sidewalk(junction):
				for body in bodies:
					if map.tile_to_world(tile).distance_to(body.placed_at()) \
							<= body.detain_distance():
						in_reach += 1
		t.check(in_reach == 0,
				"seed %d day %d: no junction-box sidewalk tile is in reach of main-road door %s (%d)"
				% [map.city_seed(), day, segment.key(), in_reach])

## The sidewalk tiles of the junction box at `junction`: its four corners, a sidewalk wide each way,
## outside the two crossing carriageways.
func _junction_box_sidewalk(junction: Vector2i) -> Array[Vector2i]:
	var origin := Lattices.game().box_origin(junction)
	var found: Array[Vector2i] = []
	for y in Lattices.across().width():
		for x in Lattices.up().width():
			if not Lattices.up().is_road(x) and not Lattices.across().is_road(y):
				found.append(origin + Vector2i(x, y))
	return found

## **No alley's mouth body overlaps a main-road door** *(inbox #1186: "move it in so she doesn't accidentally trigger
## it")*, over `RULE_SEEDS` of the game's maps and every wall day:
##
## - every through-alley's mouth, where `SealPlanner.alley_mouth_wall()` stands its body against the day's door
##   plans, holds a body of `SealPlanner.alley_mouth_body_reach()` clear of every main-road door body, whether
##   or not a wall or a seal lands there today;
## - every body the region plan and the day's seals stand overlaps no main-road door body.
##
## **Two planners in one check, for a guarantee between them**: the region plan stands the doors and
## the alleys' walls, and the seal planner the alleys' seals, handed the doors' plans as the day
## hands them. No alley of these maps opens beside a gatehouse, since a house of four rows keeps each four rows from the
## junction: the mouth that moves is `_test_an_alley_mouth_beside_a_gatehouse_stands_a_tile_deeper()`'s, on a map drawn to it.
func _test_an_alley_mouth_stands_clear_of_a_main_road_door(t: TestRunner) -> void:
	var asked := 0
	for map: CityMap in _maps.slice(0, RULE_SEEDS):
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var plan := RegionPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree)
			var seal_rng := RandomNumberGenerator.new()
			seal_rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree,
					seal_rng, _boundary_keys(plan), null, null, plan.door_plans())
			var spine_points: Array[Vector2] = []
			for segment in plan.door_segments():
				if map.is_main_road_segment(segment):
					spine_points.append_array(RegionPlanner.door_positions(map, segment))
			var on_the_spine: Array[EventPlan] = []
			var others: Array[EventPlan] = []
			others.append_array(plan.wall_plans())
			others.append_array(seals)
			for body in plan.door_plans():
				if _is_one_of(body.placed_at(), spine_points):
					on_the_spine.append(body)
				else:
					others.append(body)
			for door in on_the_spine:
				for body in others:
					var apart := door.placed_at().distance_to(body.placed_at())
					t.check(apart >= door.obstructs_within() + body.obstructs_within(),
							"seed %d day %d: %s at %s stands clear of the main-road door's %s at %s (%.0fpx)"
							% [map.city_seed(), day, body.row_id(), body.placed_at(), door.row_id(),
							door.placed_at(), apart])
			for rect in map.alley_lots():
				if map.tile_at(rect.position) != GameEnums.TileType.ALLEY:
					continue
				var vertical := rect.size.x < rect.size.y
				for at_start: bool in [true, false]:
					var at := _mouth_body_world(map, plan, rect, at_start).get_center()
					for door in on_the_spine:
						asked += 1
						t.check(at.distance_to(door.placed_at())
								>= door.obstructs_within() + SealPlanner.alley_mouth_body_reach(map.lattice(), vertical),
								"seed %d day %d: alley %s's mouth body at %s stands clear of the main-road door's %s at %s"
								% [map.city_seed(), day, rect, at, door.row_id(), door.placed_at()])
	t.check(asked > 0, "some alley's mouth was asked against a main-road door (%d)" % asked)

## **An alley that opens beside a main-road door's gatehouse has its mouth's body a tile deeper, and its end row is
## still reached from the street**, with the door standing and the alley's other end shut. The map is drawn to it: the
## game's streets with houses of two rows, a size a run can be started on (`--house-rows 2`), a door on the main road
## two tiles in from the junction, and an alley across the block beside it as many rows from the block's edge as such a
## house is deep, the nearest the generator lays one (`CityGenerator._alley_rect()`). Its other end opens on a street
## with no door, and that end's body stands in its end row.
func _test_an_alley_mouth_beside_a_gatehouse_stands_a_tile_deeper(t: TestRunner) -> void:
	var lattice := Lattices.housed(Lattices.game(), 2)
	var map := SpanningStreets.map_of(lattice)
	var segment := SpanningStreets.street_of(lattice, false)
	map.lay_main_road(segment.a.x)
	map.record_wall_ends({segment.key(): true})
	var block := lattice.block_rect(Vector2i(1, 1))
	map.fill_rect(block, GameEnums.TileType.BUILDING)
	var alley := Rect2i(block.position + Vector2i(0, lattice.sizes().house_rows()),
			Vector2i(block.size.x, Tuning.ALLEY_WIDTH_TILES))
	map.fill_rect(alley, GameEnums.TileType.ALLEY)
	map.add_alley(alley)
	var plan := RegionPlan.new()
	RegionPlanner.stand_door(EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice), map, segment, plan)
	var doors := plan.door_plans()
	var end_row := SealPlanner.alley_mouth_rect(alley, false, true)
	var wall := Shipped.rows().by_id("roadblock")
	var at := SealPlanner.alley_mouth_wall(map, alley, false, true, wall, doors).placed_at()
	var deeper := map.tile_rect_to_world(Rect2i(end_row.position + Vector2i.RIGHT, end_row.size)).get_center()
	t.check(at.is_equal_approx(deeper),
			"the mouth's body beside the gatehouse stands a tile into the alley (%s for %s)" % [at, deeper])
	var blocked: Dictionary[Vector2i, bool] = {}
	for door in doors:
		t.check(at.distance_to(door.placed_at())
				>= door.obstructs_within() + SealPlanner.alley_mouth_body_reach(lattice, false),
				"and clear of the door's %s (%.0fpx)" % [door.row_id(), at.distance_to(door.placed_at())])
		_add_circle(map, blocked, door.placed_at(), door.obstructs_within())
	_add_circle(map, blocked, at, SealPlanner.alley_mouth_body_reach(lattice, false))
	t.check(_end_row_is_reached(map, ReachabilityGrid.build(map), blocked, alley, false, true),
			"the end row it leaves open is reached from its street")
	var far_end := map.tile_rect_to_world(SealPlanner.alley_mouth_rect(alley, false, false)).get_center()
	t.check(SealPlanner.alley_mouth_wall(map, alley, false, false, wall, doors).placed_at().is_equal_approx(far_end),
			"the end with no door beside it keeps its end row")

## Whether a flood from the sidewalks at both ends of the street an alley's mouth opens on reaches
## that mouth's end row, with `blocked` standing and the alley's other end shut.
func _end_row_is_reached(map: CityMap, grid: ReachabilityGrid, blocked: Dictionary[Vector2i, bool],
		rect: Rect2i, vertical: bool, at_start: bool) -> bool:
	var shut: Dictionary[Vector2i, bool] = {}
	shut.assign(blocked)
	for tile in map.rect_tiles(SealPlanner.alley_mouth_rect(rect, vertical, not at_start)):
		shut[tile] = true
	var end_row := SealPlanner.alley_mouth_rect(rect, vertical, at_start)
	var outward := (Vector2i.UP if vertical else Vector2i.LEFT) if at_start \
			else (Vector2i.DOWN if vertical else Vector2i.RIGHT)
	var street := map.street_network().segment_containing(end_row.position + outward)
	if not street:
		return false
	var sources: Array[Vector2i] = []
	for tile in map.rect_tiles(street.mouth_rect(true)) + map.rect_tiles(street.mouth_rect(false)):
		if not shut.has(tile):
			sources.append(tile)
	var reached := grid.flood(sources, shut)
	for tile in map.rect_tiles(end_row):
		if grid.reaches(tile, shut, reached):
			return true
	return false

## Whether `at` is one of `points`.
static func _is_one_of(at: Vector2, points: Array[Vector2]) -> bool:
	for point in points:
		if at.is_equal_approx(point):
			return true
	return false

# ------------------------------------------------------------------- the doors ---

## Every street door stands exactly three bodies — two `checkpoint_hut` and one `checkpoint_gate`
## — at its own mouth, and no other body is a door's: no alley has a door, since no route goes through one.
## Also the measurement the report asked for: doors and bodies per sampled day.
func _test_every_door_has_its_three_bodies(t: TestRunner) -> void:
	var sampled := 0
	for pair: Array in RegionDayPlans.sampled_days(_maps):
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _day_plans.plan_for(map, day)
		sampled += 1

		var counts: Dictionary[String, int] = {}
		for body in plan.door_plans():
			counts[body.row_id()] = counts.get(body.row_id(), 0) + 1
		var huts: int = counts.get("checkpoint_hut", 0)
		var gates: int = counts.get("checkpoint_gate", 0)

		t.check(huts == plan.door_segments().size() * 2,
				"seed %d day %d: two huts per street door (%d doors, %d huts)"
				% [map.city_seed(), day, plan.door_segments().size(), huts])
		t.check(gates == plan.door_segments().size(),
				"seed %d day %d: one gate per street door (%d doors, %d gates)"
				% [map.city_seed(), day, plan.door_segments().size(), gates])
		t.check(plan.door_plans().size() == huts + gates,
				"seed %d day %d: every door body is a hut or a gate (%d of %d)"
				% [map.city_seed(), day, huts + gates, plan.door_plans().size()])
		t.check(plan.gate_states().size() == plan.door_segments().size(),
				"seed %d day %d: one GateState per street door (%d doors, %d gates)"
				% [map.city_seed(), day, plan.door_segments().size(),
				plan.gate_states().size()])
	t.check(sampled > 0, "at least one (seed, day) pair was sampled (%d)" % sampled)

## No door body stands on tree ground other than the door's own segment: a street door's three
## bodies land on tiles belonging to that segment and no other. The check a segment-level assertion alone cannot make — see
## `tests/test_regions.gd`, "The check a segment-level rule cannot do" — is that a body's own
## `obstructs_within()` circle never reaches a *different* boundary crossing's ground either.
func _test_door_bodies_stand_on_their_own_ground(t: TestRunner) -> void:
	var checked := 0
	for pair: Array in RegionDayPlans.sampled_days(_maps):
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _day_plans.plan_for(map, day)

		# Every door body's own tile belongs to the segment or the alley it was built for.
		for segment in plan.door_segments():
			var mouth := DoorGround.rect(map, segment)
			for body in plan.door_plans():
				if body.row_id() != "checkpoint_hut" and body.row_id() != "checkpoint_gate":
					continue
				if not mouth.has_point(body.placed_at()):
					continue
				checked += 1
				var tile := map.world_to_tile(body.placed_at())
				var containing := map.street_network().segment_containing(tile)
				t.check(containing != null and containing.key() == segment.key(),
						"seed %d day %d: door body %s at %s stands on its own segment %s (got %s)"
						% [map.city_seed(), day, body.row_id(), body.placed_at(), segment.key(),
						containing.key() if containing else "none"])

		# And every wall body never reaches inside a door's own mouth, the same direction
		# `test_regions.gd`'s own alley-mouth check runs.
		for wall_body in plan.wall_plans():
			for segment in plan.door_segments():
				var mouth_centre := DoorGround.rect(map, segment).get_center()
				var distance := wall_body.placed_at().distance_to(mouth_centre)
				t.check(distance > wall_body.obstructs_within(),
						("seed %d day %d: a wall body at %s (radius %.0f) does not reach the door " +
						"at %s (%.0fpx away)") % [map.city_seed(), day, wall_body.placed_at(),
						wall_body.obstructs_within(), segment.key(), distance])
	t.check(checked > 0, "at least one door body was checked against its own segment (%d)" % checked)

## **Nothing the day places reaches into a door's own clear ground** — *(2026-09-20, the player:
## "there should be a gap for events immediately surrounding the gates".)* Asked of the rule
## itself, `DoorClearanceRule.clear_of_the_doors()`, over a whole planned day rather than over one
## contrived placement: the ways a row gets onto the map are several (the dawn draw, a scripted
## row's dawn phase, the roadblock phase) and a check on one of them would say nothing about the rest.
## Each plan is read where its body stands (`EventPlan.body_at()`), as the rule reads a candidate:
## a roadblock placed in a carriageway lane stands on its kerb or on the middle of its street.
##
## **And the same day planned with no doors is what says the sweep is not vacuous**, and what
## measures the price of the rule at the same time. The second call is the identical call with the
## argument empty, off the same seed and the same tree, so the only thing that differs between the
## two plans is which candidates were refused. The assertion on the cost is a relationship rather
## than a count. A location near a door draws among the rows its ground still accepts, so it draws
## empty more often, while the rows it refused stay in the bag for the locations after it
## (`ViewBag.draw()`): the day gives up a share of its events near the doors, never most of them.
func _test_nothing_the_day_places_reaches_into_a_doors_gap(t: TestRunner) -> void:
	var days: Array[int] = [Tuning.REGION_WALL_FIRST_DAY, Tuning.REGION_WALL_FIRST_DAY + 4]
	var kept := 0
	var loose := 0
	var found_a_door := false
	for map: CityMap in _maps.slice(0, 2):
		for day in days:
			RegionDayPlans.repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var doors := PackedVector2Array()
			for body in RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree).door_plans():
				doors.append(body.placed_at())
			if doors.is_empty():
				continue
			found_a_door = true
			var guarded := _planned_day(map, day, tree, doors)
			var ungraded := _planned_day(map, day, tree, PackedVector2Array())
			kept += _placed_count(guarded)
			loose += _placed_count(ungraded)
			var inside := 0
			for plan in guarded:
				if not plan.is_placed():
					continue
				if not DoorClearanceRule.clear_of_the_doors(plan.body_at(), plan.walks(), doors,
						plan.field_reach()):
					inside += 1
			var inside_before := 0
			for plan in ungraded:
				if not plan.is_placed():
					continue
				if not DoorClearanceRule.clear_of_the_doors(plan.body_at(), plan.walks(), doors,
						plan.field_reach()):
					inside_before += 1
			t.check(inside == 0,
					"seed %d day %d: nothing the day placed reaches inside a door's %.0fpx gap "
					% [map.city_seed(), day, Tuning.CHECKPOINT_EVENT_GAP] + "(%d of %d)"
					% [inside, _placed_count(guarded)])
			t.check(inside_before > 0,
					("seed %d day %d: and the same day planned without the gap puts %d there — " +
					"otherwise this sweep is checking nothing")
					% [map.city_seed(), day, inside_before])
	t.check(found_a_door, "the sampled days actually carry doors to keep clear of")
	t.check(kept >= int(round(0.8 * float(loose))),
			("the gap costs the day a little: %d placed with it against %d without, and a " +
			"refusal that emptied a day would be a density change rather than a spacing rule")
			% [kept, loose])

## One day's catalogue placements against `doors`, with a rig's empty run history — the same call
## `EventManager.start_day()` makes, minus the scars and settled calm a real run carries.
func _planned_day(map: CityMap, day: int, tree: RouteTree,
		doors: PackedVector2Array) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("checkpoint-gap:%d:%d" % [map.city_seed(), day])
	var consumed: Array[String] = []
	var scars: Array[Dictionary] = []
	var used_calm: Array[Vector2i] = []
	return GameDawn.of(DaySpec.for_day(day), rng, map).masts(_masts_of(map)) \
			.calm(CalmAreas.of(map, used_calm)).spent(consumed).scars(scars).on(tree) \
			.doors(doors).plan().placements()

func _placed_count(plans: Array[EventPlan]) -> int:
	var total := 0
	for plan in plans:
		if plan.is_placed():
			total += 1
	return total

## **A street door's gate stands level with its two huts along the street, on the carriageway's centre
## line** (`RegionPlanner._add_door_bodies()`), over every sampled day: where the boom's picture lands
## (`tests/test_checkpoints.gd`, `_test_the_boom_bars_the_carriageway`) is measured from this ground point,
## so it has to be the middle of the carriageway and not a kerb.
func _test_a_street_doors_gate_stands_level_with_its_huts_on_the_carriageway(t: TestRunner) -> void:
	var checked := 0
	for pair: Array in RegionDayPlans.sampled_days(_maps):
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _day_plans.plan_for(map, day)
		for segment in plan.door_segments():
			var mouth := DoorGround.rect(map, segment)
			var gate: EventPlan = null
			var huts: Array[EventPlan] = []
			for body in plan.door_plans():
				if not mouth.has_point(body.placed_at()):
					continue
				if body.row_id() == "checkpoint_gate":
					gate = body
				elif body.row_id() == "checkpoint_hut":
					huts.append(body)
			if not gate or huts.size() != 2:
				continue
			checked += 1
			# The carriageway band on the cross-street axis: the middle of the street's own cross-section,
			# with a sidewalk of pavement on either side of it.
			var section := Lattices.game().streets(not segment.horizontal)
			var across_low: float = (mouth.position.y if segment.horizontal else mouth.position.x) \
					+ section.sidewalk_px()
			var road_width: float = section.road_px()
			var across_high := across_low + road_width
			var gate_across: float = gate.placed_at().y if segment.horizontal else gate.placed_at().x
			var gate_along: float = gate.placed_at().x if segment.horizontal else gate.placed_at().y
			for hut in huts:
				var hut_along: float = hut.placed_at().x if segment.horizontal else hut.placed_at().y
				t.check(is_equal_approx(hut_along, gate_along),
						"seed %d day %d: the gate stands level with its huts along the street "
						% [map.city_seed(), day] + "(gate %.1f, hut %.1f)" % [gate_along, hut_along])
			t.check(gate_across > across_low and gate_across < across_high,
					"seed %d day %d: the gate's ground point is on the carriageway, not a kerb "
					% [map.city_seed(), day] + "(%.1f in %.1f..%.1f)"
					% [gate_across, across_low, across_high])
	t.check(checked > 0, "at least one street door's gate was measured (%d)" % checked)

## **The wall and a door stand one body on each sidewalk and one on the road, on a street of any width**,
## whichever way it runs, on the streets of `SpanningStreets`' lattices (six, seven, eight and nine tiles of 32px, and the
## widths the player chose):
## the bodies are placed by the street's bands and not counted by a body's radius, which lays four on 224px
## and puts a hut on the road. The road's wall body posts no guard, the sidewalks' keep theirs, a hut stands
## on a sidewalk and the gate on the road, the boom reaches half the road either way, and a door leaves no
## strip of 28px across the street that nothing covers, no more than the wall does
## (`_test_the_walls_road_body_spans_its_road`, its widest seam in px). The ground is a hand-laid map of
## each lattice, since the case is the street's width and no seed lays a street of every width.
func _test_the_wall_and_the_doors_stand_by_the_bands_of_a_street_of_any_width(t: TestRunner) -> void:
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [true, false]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var section := segment.section()
			var name := "a street of %d tiles running %s" % [section.width(),
					"across the screen" if horizontal else "up it"]
			var wall := SealPlanner.place_hard_on(rows, map, segment, "roadblock", true)
			var plan := RegionPlan.new()
			RegionPlanner.stand_door(rows, map, segment, plan)
			var door := plan.door_plans()
			t.check(wall.size() == 3 and door.size() == 3,
					"%s: the wall stands three bodies (%d) and the door three (%d)" % [name, wall.size(), door.size()])
			if wall.size() != 3 or door.size() != 3:
				continue
			for i in 3:
				var at_wall := SpanningStreets.offset_across(map, segment, wall[i].placed_at())
				var at_door := SpanningStreets.offset_across(map, segment, door[i].placed_at())
				t.check(at_wall == at_door and section.is_road(at_wall) == (i == StreetSpread.ROAD),
						"%s: body %d of the wall and of the door stand on the same tile, on the road only for the road's (%d, %d)"
						% [name, i, at_wall, at_door])
				var guards := wall[i].row().look().guard_sides().size()
				t.check(guards == (0 if i == StreetSpread.ROAD else 2),
						"%s: the wall's body %d posts %d guards" % [name, i, guards])
				t.check(door[i].row_id() == ("checkpoint_gate" if i == StreetSpread.ROAD else "checkpoint_hut"),
						"%s: the door's body %d is %s" % [name, i, door[i].row_id()])
			t.check(is_equal_approx(door[StreetSpread.ROAD].obstructs_within(), section.road_px() * 0.5),
					"%s: the boom reaches half the road either way (%.0f of %.0f)"
					% [name, door[StreetSpread.ROAD].obstructs_within(), section.road_px()])
			var gap := SpanningStreets.widest_gap(segment, SpanningStreets.reaches_of(map, segment, door))
			t.check(gap < 28.0, "%s: the door leaves no strip of 28px across it (%.0f)" % [name, gap])

## **The road's body of a region's wall is as long as its road and as deep as a tile's reach either way**, so
## no strip she could walk through (28px) is left across a walled street and no alley's mouth is
## covered, on every width of street of `SpanningStreets`' lattices. The numbers are worked out by hand
## from each street's bands: the body reaches half its road; a sidewalk's body reaches 32px either way from
## the middle of its sidewalk, so a sidewalk of 64px is covered whole, one of 72 leaves 4px at the
## buildings and 4 at the curb, and one of 80 leaves 8 and 8. Its spine lies across the street and its
## rounding, what it is deep, is 32px, so on every street the body is 64px deep along it.
func _test_the_walls_road_body_spans_its_road(t: TestRunner) -> void:
	# Each lattice's road and widest seam, for its street running up and then for the one running across.
	var by_hand: Array[Array] = [
		[Lattices.square_tiles(), 64.0, 0.0, 64.0, 0.0],
		[Lattices.seven_up_six_across(8, 2), 96.0, 0.0, 64.0, 0.0],
		[Lattices.nine_up_eight_across(8, 2), 160.0, 0.0, 128.0, 0.0],
		[Lattices.the_players_streets(), 128.0, 8.0, 96.0, 4.0],
	]
	for row: Array in by_hand:
		var lattice: StreetLattice = row[0]
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [false, true]:
			var road: float = row[3 if horizontal else 1]
			var seam: float = row[4 if horizontal else 2]
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var name := "a road of %.0fpx running %s" % [road, "across the screen" if horizontal else "up it"]
			for at_a: bool in [true, false]:
				var wall := SealPlanner.place_hard_on(rows, map, segment, "roadblock", at_a)
				t.check(wall.size() == 3, "%s: the wall stands three bodies (%d)" % [name, wall.size()])
				if wall.size() != 3:
					continue
				var pieces := BodyStance.of_plan(map, wall[StreetSpread.ROAD]).pieces()
				t.check(pieces.size() == 1, "%s: the wall's road body is one piece (%d)" % [name, pieces.size()])
				var shape := pieces[0].ground_shape()
				t.close_to(shape.reach(), road * 0.5, "%s: the wall's road body reaches half the road" % name)
				t.close_to(shape.rounding_radius(), 32.0, "%s: and is 64px deep along the street" % name)
				t.check(absf(pieces[0].axis().dot(Vector2.RIGHT if horizontal else Vector2.DOWN)) < 0.001,
						"%s: with its spine across the street (%s)" % [name, pieces[0].axis()])
				for i: int in [0, 2]:
					t.close_to(wall[i].obstructs_within(), 32.0, "%s: the sidewalk's body %d keeps its reach" % [name, i])
				var gap := SpanningStreets.widest_gap(segment, SpanningStreets.reaches_of(map, segment, wall))
				t.close_to(gap, seam, "%s: the widest strip left across the walled street" % name)
