extends RefCounted
## The region door's own structure: `checkpoint_hut`/`checkpoint_gate`/`checkpoint_post`, placed by
## `RegionPlanner._add_door_bodies`/`_add_alley_door_bodies`, detained and released by
## `EventManager`, and the gate a car stops for in `Crowd._stop_for_gates()`.
##
## `docs/CITY.md`, "Regions and the wall" and `docs/EVENTS.md`, "Checkpoints" are the design;
## `tests/test_regions.gd` is the model this suite's data-level half follows — a segment-level
## check cannot see an alley mouth or a wall body bleeding sideways, so the shape checks below walk
## real tiles the same way that suite's own flood check does.
##
## **The holds are played on real physics ticks** (`PhysicsTicks`, one tick a frame): the manager is
## in the tree over open ground drawn in a world, and a run of its own (`EventSurroundings.on()`,
## then `EventManager.setup()`, as the escape's building is set up), so its own tick hands every
## instance where she is, steps them, starts the hold and releases it, and hers runs the input
## lock down and moves her camera; a finger is a touch pushed through the viewport. The
## street-door rigs further down stand a door laid by hand on drawn streets (`DrawnStreetMap`),
## in a real `City`, and let its manager tick as well, with her moved in each tick; so do the
## gate's cases, a real `City` on drawn streets handed a gate. Door bodies are stood as a scene
## recipe's walk stands its plans (`EventManager.start_recipe()`), all of a case's at once.
##
## **Generated cities, each for a stated reason**: the planner's own rules (`RegionPlanner`: every
## door's three bodies, each on its own segment, the boom across the carriageway, nothing the day
## places inside a door's gap, where `--spawn door` and `--spawn event` stand her) are guarantees of
## every city the generator makes, asserted over the four cities of `_maps`, since the planner
## cuts the doors out of the whole street network and the regions the walls make of it, which no
## drawn street holds; and the one case that asks the city's own dawn
## (`_test_the_manager_actually_places_the_door_structure()`) stands the manager on the door plan the
## dawn grew, because that the dawn hands its plans on is the wiring it holds. No case rests on a
## city that happens to lay a door in a place: the gate's and the street door's cases lay theirs.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const HaloRig := preload("res://tests/halo_rig.gd")
const StrollerSpy := preload("res://tests/stroller_interpolation_spy.gd")
const CameraSpy := preload("res://tests/camera_interpolation_spy.gd")
const DoorGround := preload("res://tests/door_ground.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")
const NorthSouthStreet := preload("res://tests/north_south_street.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 60.0
const SEEDS := 4
const BASE_SEED := 771105
## The seed of the run each test hands its manager, and the city it builds.
const RUN_SEED := 2
## How many times real time a wait for a hold to run its course goes at (`PhysicsTicks`): each of its
## ticks is that much longer, so a hold takes a third of the ticks. The checks made over it are
## stated in the seconds it covers.
const WAIT_SCALE := 3.0
## How close `_test_the_hold_charges_only_its_toll()` reads the toll — a frame or two of the
## Baby's own stepping either side of exactly `Tuning.CHAT_EXCITEMENT`. Named because the same
## number is what decides how loud the field beside the door has to be for that rig to be worth
## running: a leak smaller than this is one the assertion could not tell from a pass.
const TOLL_TOLERANCE := 1.5

var _maps: Array[CityMap] = []

## The run's mast sites on each city as it was built, worked out once and kept for the run as
## the game does (`EventWorld.work_out_mast_sites()`), by the city's seed.
var _mast_sites := {}

func _masts_of(map: CityMap) -> Array[MastSites.Site]:
	var sites: Array[MastSites.Site] = _mast_sites[map.city_seed()]
	return sites

## A stroller that records where the door puts her down: the manager carries
## `CheckpointController.lets_her_out` out as `Stroller.teleport_to()`.
class RecordingStroller extends Stroller:
	var _set_down: Array[Vector2] = []

	## Overrides Stroller.teleport_to.
	func teleport_to(where: Vector2) -> void:
		_set_down.append(where)
		super(where)

	## Every point `teleport_to()` was asked for, in order.
	func set_down() -> Array[Vector2]:
		return _set_down

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for i in SEEDS:
		_maps.append(CityGenerator.generate(BASE_SEED + i * 251))
		_mast_sites[_maps[i].city_seed()] = MastSites.compute(Shipped.rows(),
				_maps[i])
	_test_every_door_has_its_three_bodies(t)
	_test_door_bodies_stand_on_their_own_ground(t)
	await _test_the_boom_bars_the_carriageway(t)
	_test_the_three_rows_validate_and_are_never_rolled(t)
	_test_the_manager_actually_places_the_door_structure(t)
	_test_no_door_before_the_region_wall_starts(t)
	_test_door_target_lands_on_the_approach_side_of_a_hut(t)
	_test_event_spawn_off_a_checkpoint_stands_clear_of_its_hold(t)
	_test_a_solid_row_beside_a_door_does_not_lengthen_the_spawn_stand_off(t)
	_test_nothing_the_day_places_reaches_into_a_doors_gap(t)
	await _test_a_hut_detains_and_releases_on_the_other_side(t)
	await _test_she_stands_still_when_a_hold_lets_her_out(t)
	await _test_the_hold_charges_only_its_toll(t)
	await _test_a_boundarys_structures_charge_as_one(t)
	await _test_a_corner_of_two_doors_is_one_toll(t)
	await _test_she_is_never_drawn_at_the_place_she_went_in(t)
	await _test_the_release_resets_interpolation_after_showing_her_again(t)
	await _test_a_day_boundary_mid_hold_resets_interpolation_after_showing_her_again(t)
	await _test_entering_a_hold_resets_the_cameras_interpolation_too(t)
	_test_the_ground_she_is_let_out_onto_is_survivable(t)
	_test_the_run_that_killed_her_five_times(t)
	await _test_a_stroller_stopped_against_the_hut_is_detained(t)
	await _test_she_and_the_guard_are_gone_during_the_hold(t)
	await _test_the_whole_hold_reads_as_one_move(t)
	await _test_crossing_the_street_at_the_door_still_puts_her_through_it(t)
	_test_the_release_latch(t)
	await _test_walking_back_redetains_her(t)
	await _test_the_chatting_mother_still_detains_once(t)
	_test_a_car_stops_at_a_closed_gate_and_passes_once_it_opens(t)
	_test_a_car_is_never_held_at_a_gate_whose_boom_stays_up(t)
	await _test_the_boom_never_inspects_her(t)
	await _test_pressing_into_the_boom_off_its_centre_line_holds_her_flat(t)
	await _test_a_raised_boom_casts_the_oval_and_a_lowered_one_the_band(t)
	_test_the_arm_never_comes_down_on_her(t)
	await _test_walking_under_the_boom_sets_a_guard_on_her(t)
	await _test_the_guard_who_warned_is_the_guard_who_comes(t)
	await _test_a_hand_under_a_covered_corner_is_not_raised(t)
	_test_the_guard_leaves_room_to_answer(t)
	await _test_a_walk_under_the_boom_is_seen(t)
	await _test_a_raised_boom_does_not_open_the_checkpoint_for_her(t)
	await _test_a_huts_hold_ends_the_door_guards_chase(t)
	await _test_a_hold_at_the_guards_own_hut_ends_it_too(t)
	await _test_a_hold_does_not_end_the_roadblock_guard(t)
	await _test_a_huts_hold_does_not_end_the_robbers_chase(t)
	await _test_a_chase_with_no_hold_still_catches(t)

# ------------------------------------------------------------------------ setup ---

func _repaint_for(map: CityMap, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)

## Every (map, day) pair worth sampling: `Tuning.REGION_WALL_FIRST_DAY` through the end of the run,
## on every seed this suite generated.
func _sampled_days() -> Array[Array]:
	var found: Array[Array] = []
	for map in _maps:
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			found.append([map, day])
	return found

## `RegionPlanner.plan_day()`'s own answer for a (map, day) pair, computed once and shared by the
## three shape tests below rather than once each. **M125: measured at 112ms a pair** — repainting
## the map and planning the day is real work, and asking the same 32 pairs three times over was
## three-quarters of what this suite's shape section cost (10.8s of its ~11s, against 3.6s once
## the plan is shared). Keyed on `map.city_seed()`, which is distinct per generated map, rather than
## on the map object itself, so the cache reads the same regardless of which test asks first.
var _plan_cache: Dictionary[String, RegionPlan] = {}

func _plan_for(map: CityMap, day: int) -> RegionPlan:
	var key := "%d:%d" % [map.city_seed(), day]
	if not _plan_cache.has(key):
		_repaint_for(map, day)
		var tree := RouteTree.for_day(map, day, null)
		_plan_cache[key] = RegionPlanner.plan_day(Shipped.rows(), map,
				DaySpec.for_day(day), tree)
	return _plan_cache[key]

## The streets of `day` on `map`: the day's region plan and no closure, the tree being data the
## door target never asks.
func _streets_of(map: CityMap, day: int) -> DayStreets:
	var streets := DayStreets.new()
	var no_closures: Array[RoadClosure] = []
	streets.begin_day(RouteTree.new(), _plan_for(map, day), no_closures)
	return streets

## `DevRig.for_spawn_target("door")` as `main` asks it, on the streets of `day`: where it stands her,
## and what it told the run log.
func _spawn_at_a_door(map: CityMap, day: int, target: String, told: Array[String]) -> Vector2:
	var header := RunHeader.new()
	header.set_day(day)
	return DevRig.for_spawn_target(target, map, null, _streets_of(map, day), null, header,
			RecordingTrace.new(told))

## Before the region wall exists, the region plan holds no door bodies on any seed: `--spawn door`
## reaches its target on a day too early for it and falls back to the doorstep.
func _test_no_door_before_the_region_wall_starts(t: TestRunner) -> void:
	var day := 6
	var map := _maps[0]
	t.check(day < Tuning.REGION_WALL_FIRST_DAY,
			"day %d is before the region wall starts (day %d)" % [day, Tuning.REGION_WALL_FIRST_DAY])
	var told: Array[String] = []
	var at := _spawn_at_a_door(map, day, "door", told)
	t.check(at == map.home_world_position(),
			"no checkpoint exists yet, so --spawn door falls back to the doorstep")

## `door:0` lands on a walkable tile `TILE_SIZE * 4` back from the first hut, along its own
## `faces()` axis: the approach side a `--walk` in that same direction closes toward.
func _test_door_target_lands_on_the_approach_side_of_a_hut(t: TestRunner) -> void:
	var day := Tuning.REGION_WALL_FIRST_DAY
	var map := _maps[0]
	var huts: Array[EventPlan] = []
	for body in _plan_for(map, day).door_plans():
		if body.row_id() == "checkpoint_hut":
			huts.append(body)
	t.check(not huts.is_empty(), "seed %d day %d has at least one checkpoint hut" % [BASE_SEED, day])
	if huts.is_empty():
		return
	var told: Array[String] = []
	var at := _spawn_at_a_door(map, day, "door:0", told)
	t.check(map.is_walkable(map.world_to_tile(at)), "--spawn door:0 lands on a walkable tile (%s)" % at)
	var hut := huts[0]
	var expected := hut.placed_at() - hut.faces() * Tuning.TILE_SIZE * 4.0
	t.check(at.distance_to(expected) < Tuning.TILE_SIZE * 2.0,
			"stands close to four tiles back from the hut along its own facing axis (got %s, hut %s, facing %s)"
					% [at, hut.placed_at(), hut.faces()])
	var closer := at + hut.faces() * Tuning.TILE_SIZE
	t.check(closer.distance_to(hut.placed_at()) < at.distance_to(hut.placed_at()),
			"walking one tile in the hut's own facing direction closes the distance to it")

## `--spawn event:checkpoint_hut` (and the post and the gate) stands her outside the row's whole
## hold, not on its tile: a hut takes her in from `detain_distance()` (its body and the detain
## reach), nearer than the 60% of its field the step across the street covers, so a spawn inside
## it is inspected on the first frame. The door's bodies are stood in a manager on the real map, as
## the day's streaming holds them, and the rig is asked as `main` asks it.
func _test_event_spawn_off_a_checkpoint_stands_clear_of_its_hold(t: TestRunner) -> void:
	var day := Tuning.REGION_WALL_FIRST_DAY
	var seen := 0
	for map in _maps:
		var bodies := _plan_for(map, day).door_plans()
		if bodies.is_empty():
			continue
		var stood: Array[EventPlan] = []
		for body in bodies:
			stood.append(_door_plan(body.row_id(), body.placed_at(), body.faces(), body.gate()))
		var manager := _manager(t, map)
		_stand(manager, stood)
		var header := RunHeader.new()
		header.set_day(day)
		for id: String in ["checkpoint_hut", "checkpoint_post", "checkpoint_gate"]:
			var first: EventPlan = null
			for plan in manager.plans():
				if plan.row_id() == id and plan.is_placed():
					first = plan
					break
			if first == null:
				continue
			seen += 1
			var told: Array[String] = []
			var at := DevRig.for_spawn_target("event:" + id, map, manager, _streets_of(map, day), null,
					header, RecordingTrace.new(told))
			t.check(at.distance_to(first.placed_at()) > maxf(first.detain_distance(), first.solid_reach()),
					"--spawn event:%s on seed %d stands outside its own hold (%.0fpx from it)"
							% [id, map.city_seed(), at.distance_to(first.placed_at())])
			for other in stood:
				var reach := maxf(other.detain_distance(), other.solid_reach())
				t.check(at.distance_to(other.placed_at()) > reach,
						"--spawn event:%s on seed %d stands outside the hold of the door's %s too (%.0fpx, hold %.0fpx)"
								% [id, map.city_seed(), other.row_id(), at.distance_to(other.placed_at()), reach])
			t.check(map.is_walkable(map.world_to_tile(at)),
					"--spawn event:%s on seed %d stands on a walkable tile" % [id, map.city_seed()])
		_free_manager(manager)
	t.check(seen > 0, "the sampled days stand at least one checkpoint structure to spawn beside (%d)" % seen)

## A solid row that holds nobody has a `detain_distance()` as well (its body's reach), so a closing
## roadblock (reach 96px, past a hut's 80px hold) stood within three tiles of a hut must not lengthen
## the hut's stand-off: only the rows that detain her count, and the spawn is where it is without it.
func _test_a_solid_row_beside_a_door_does_not_lengthen_the_spawn_stand_off(t: TestRunner) -> void:
	var day := Tuning.REGION_WALL_FIRST_DAY
	var map: CityMap = null
	var bodies: Array[EventPlan] = []
	for candidate in _maps:
		bodies = _plan_for(candidate, day).door_plans()
		if not bodies.is_empty():
			map = candidate
			break
	t.check(map != null, "a sampled map has a door on day %d" % day)
	if map == null:
		return
	var stood: Array[EventPlan] = []
	var hut: EventPlan = null
	for body in bodies:
		var copy := _door_plan(body.row_id(), body.placed_at(), body.faces(), body.gate())
		stood.append(copy)
		if hut == null and body.row_id() == "checkpoint_hut":
			hut = copy
	var manager := _manager(t, map)
	_stand(manager, stood)
	var header := RunHeader.new()
	header.set_day(day)
	var told: Array[String] = []
	var alone := DevRig.for_spawn_target("event:checkpoint_hut", map, manager,
			_streets_of(map, day), null, header, RecordingTrace.new(told))
	var block := _door_plan("closing_roadblock", hut.placed_at() + hut.faces() * Tuning.TILE_SIZE, hut.faces())
	t.check(block.detain_distance() > hut.detain_distance(),
			"the closing roadblock's reach (%.0fpx) is longer than the hut's hold (%.0fpx), so it could lengthen the step"
					% [block.detain_distance(), hut.detain_distance()])
	t.check(not block.detains_her(), "a closing roadblock holds nobody")
	var with_block: Array[EventPlan] = stood.duplicate()
	with_block.append(block)
	_stand(manager, with_block)
	var beside := DevRig.for_spawn_target("event:checkpoint_hut", map, manager,
			_streets_of(map, day), null, header, RecordingTrace.new(told))
	t.check(beside == alone,
			"--spawn event:checkpoint_hut stands where it did with a closing roadblock a tile from the hut (%s, was %s)"
					% [beside, alone])
	_free_manager(manager)

# ------------------------------------------------------------------- the shape ---

## Every street door stands exactly three bodies — two `checkpoint_hut` and one `checkpoint_gate`
## — at its own mouth; every alley door stands exactly two `checkpoint_post`, one at each mouth.
## Also the measurement the report asked for: doors and bodies per sampled day.
func _test_every_door_has_its_three_bodies(t: TestRunner) -> void:
	var sampled := 0
	var total_doors := 0
	var total_alley_doors := 0
	var total_huts := 0
	var total_gates := 0
	var total_posts := 0
	for pair: Array in _sampled_days():
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _plan_for(map, day)
		sampled += 1
		total_doors += plan.door_segments().size()
		total_alley_doors += plan.door_alleys().size()

		var counts: Dictionary[String, int] = {}
		for body in plan.door_plans():
			counts[body.row_id()] = counts.get(body.row_id(), 0) + 1
		var huts: int = counts.get("checkpoint_hut", 0)
		var gates: int = counts.get("checkpoint_gate", 0)
		var posts: int = counts.get("checkpoint_post", 0)
		total_huts += huts
		total_gates += gates
		total_posts += posts

		t.check(huts == plan.door_segments().size() * 2,
				"seed %d day %d: two huts per street door (%d doors, %d huts)"
				% [map.city_seed(), day, plan.door_segments().size(), huts])
		t.check(gates == plan.door_segments().size(),
				"seed %d day %d: one gate per street door (%d doors, %d gates)"
				% [map.city_seed(), day, plan.door_segments().size(), gates])
		t.check(posts == plan.door_alleys().size() * 2,
				"seed %d day %d: two posts per alley door (%d alley doors, %d posts)"
				% [map.city_seed(), day, plan.door_alleys().size(), posts])
		t.check(plan.gate_states().size() == plan.door_segments().size(),
				"seed %d day %d: one GateState per street door (%d doors, %d gates)"
				% [map.city_seed(), day, plan.door_segments().size(),
				plan.gate_states().size()])
	t.check(sampled > 0, "at least one (seed, day) pair was sampled (%d)" % sampled)
	print(("[test_checkpoints] over %d sampled (seed, day) pairs: %d street doors (%d huts, " +
			"%d gates), %d alley doors (%d posts)")
			% [sampled, total_doors, total_huts, total_gates, total_alley_doors, total_posts])

## No door body stands on tree ground other than the door's own segment: a street door's three
## bodies land on tiles belonging to that segment and no other, and an alley door's two posts land
## in that alley's own rect. The check a segment-level assertion alone cannot make — see
## `tests/test_regions.gd`, "The check a segment-level rule cannot do" — is that a body's own
## `obstructs_within()` circle never reaches a *different* boundary crossing's ground either.
func _test_door_bodies_stand_on_their_own_ground(t: TestRunner) -> void:
	var checked := 0
	for pair: Array in _sampled_days():
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _plan_for(map, day)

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

## *(PLAYTEST-57: "the gate for the cars is too high up. it needs to be further down".)* The boom
## is the one body at a door whose picture is much wider than the body under it, so where the bar
## actually lands is a question only the drawing can answer — and a headless run's draw pass makes
## no pixels (see the **verify** skill), which is why the reach is read off the picture the gate
## draws: a real gate is drawn through a recording drawer (`tests/recording_event_drawer.gd`) and the
## lowered boom's opaque pixels are measured where it lands (`_drawn_boom_span()`).
##
## Three things about a street door, over every sampled day: the gate stands level with its two
## huts along the street, its own ground point is on the carriageway's centre line, and the arm it
## draws crosses the whole carriageway rather than lying along a kerb. The last one is what the
## picture got wrong: hung from the near post, the arm sat entirely to one side of the ground
## point, at the height of the road's upper kerb with the lanes open under it.
func _test_the_boom_bars_the_carriageway(t: TestRunner) -> void:
	var checked := 0
	var spans: Dictionary[Vector2, Vector2] = {}
	for pair: Array in _sampled_days():
		var map: CityMap = pair[0]
		var day: int = pair[1]
		var plan := _plan_for(map, day)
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

			# The cross-street axis, and the carriageway band on it: the middle of the street's own
			# cross-section, with `Tuning.SIDEWALK_WIDTH` tiles of pavement on either side of it.
			var across_low: float = (mouth.position.y if segment.horizontal else mouth.position.x) \
					+ Tuning.SIDEWALK_WIDTH * Tuning.TILE_SIZE
			var road_width: float = (Tuning.STREET_WIDTH - 2 * Tuning.SIDEWALK_WIDTH) \
					* Tuning.TILE_SIZE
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

			if not spans.has(gate.faces()):
				spans[gate.faces()] = await _drawn_boom_span(t, gate)
			var span: Vector2 = spans[gate.faces()]
			var arm_near := gate_across + span.x
			var arm_far := gate_across + span.y
			t.check(arm_near <= across_low and arm_far >= across_high,
					("seed %d day %d: the lowered arm crosses the whole carriageway (%.1f..%.1f " +
					"over %.1f..%.1f)")
					% [map.city_seed(), day, arm_near, arm_far, across_low, across_high])
			var arm_middle := 0.5 * (arm_near + arm_far)
			t.check(arm_middle > across_low and arm_middle < across_high,
					"seed %d day %d: and the middle of the bar is over the lanes, not a kerb "
					% [map.city_seed(), day] + "(%.1f in %.1f..%.1f)"
					% [arm_middle, across_low, across_high])

			# And the picture stays over ground the door is actually solid on: the three bodies
			# tile the street edge to edge at `Tuning.TILE_SIZE` spacing, so an arm that reaches
			# past the gate's own body is still over a hut's.
			var solid_low := gate_across - gate.obstructs_within()
			var solid_high := gate_across + gate.obstructs_within()
			for hut in huts:
				var hut_across: float = hut.placed_at().y if segment.horizontal else hut.placed_at().x
				solid_low = minf(solid_low, hut_across - hut.obstructs_within())
				solid_high = maxf(solid_high, hut_across + hut.obstructs_within())
			t.check(arm_near >= solid_low and arm_far <= solid_high,
					("seed %d day %d: the arm never reaches past the door's own solid line " +
					"(%.1f..%.1f over %.1f..%.1f)")
					% [map.city_seed(), day, arm_near, arm_far, solid_low, solid_high])
	t.check(checked > 0, "at least one street door's boom was measured (%d)" % checked)

## How far the lowered boom a gate planned like `gate` draws reaches to either side of its ground
## point, across the road it bars: `x` the near edge (negative), `y` the far edge, along the
## cross-street axis. The gate is made as the game makes one (`EventInstance.setup()`, a lowered
## boom for a `gate_state` of none) and stands in the tree until it has drawn; the picture it paints
## lands where the recording drawer says, and what the player sees of the boom is the opaque
## pixels of that picture along the cross axis, bar and posts together, so that is what is measured.
func _drawn_boom_span(t: TestRunner, gate: EventPlan) -> Vector2:
	var atlas := AtlasLibrary.new()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	var drawer := RecordingEventDrawer.new(atlas)
	var instance := EventInstance.new()
	instance.setup(gate.row(), Vector2.ZERO, PackedVector2Array(), gate.faces(),
			EventSurroundings.new().reading(Shipped.rows()) \
			.on(WorldMap.open_ground()) \
				.drawn_from(atlas) \
				.drawing_through(drawer))
	t.add_child(instance)
	await t.get_tree().process_frame
	var boom: Array[String] = [EventPictures.BOOM_GATE_NS_LOWERED, EventPictures.BOOM_GATE_EW_LOWERED]
	var drawn: Dictionary = {}
	for entry in drawer.draws:
		if entry["picture"] in boom:
			drawn = entry
	t.check(not drawn.is_empty(), "the gate draws a lowered boom")
	var span := Vector2.ZERO
	if not drawn.is_empty():
		var texture := atlas.region(StringName(drawn["picture"]))
		var image := texture.atlas.get_image().get_region(Rect2i(texture.region))
		var across_x: bool = drawn["picture"] == EventPictures.BOOM_GATE_NS_LOWERED
		var lo := 1 << 30
		var hi := -1
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.5:
					var along := x if across_x else y
					lo = mini(lo, along)
					hi = maxi(hi, along + 1)
		var origin: Vector2 = (drawn["rect"] as Rect2).position
		var first := origin.x if across_x else origin.y
		span = Vector2(first + lo, first + hi)
	instance.free()
	atlas.release(EventPictures.ATLAS_GROUP)
	return span

## The three rows exist and the ordinary catalogue roll never schedules one, over several days.
## What makes that true — `SCRIPTED`, `scripted_day 0`, like the seal pictures — is not
## restated: reading those two fields back off the row could only ever say somebody edited the
## catalogue, while the sweep below says whether a checkpoint can reach the map by the wrong door.
## Their fairness is `CatalogueRows.every()`'s own sweep in `tests/test_events_catalogue.gd`.
##
## **One map, every sampled day — M125.** `build_day()`'s refusal to roll a `SCRIPTED` row is a
## property of the scheduler and the catalogue flag, not of any one city's shape, so a second seed
## tests the same mechanism against different noise for no extra confidence: measured, this loop
## was 25.5s of the suite's ~39s, all four seeds paying for the same question. The day still runs
## the full `REGION_WALL_FIRST_DAY..RUN_LENGTH_DAYS` range, because *that* axis is real — a
## scripted-availability window is a fact about the day, not the map.
func _test_the_three_rows_validate_and_are_never_rolled(t: TestRunner) -> void:
	for id: String in ["checkpoint_hut", "checkpoint_gate", "checkpoint_post"]:
		t.check(Shipped.rows().by_id(id) != null, "'%s' is in the catalogue" % id)

	var map := _maps[0]
	var rolled := 0
	var scheduled := 0
	for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("checkpoints:%d:%d" % [map.city_seed(), day])
		var consumed: Array[String] = []
		for plan in GameDawn.of(DaySpec.for_day(day), rng, map).masts(_masts_of(map)) \
				.spent(consumed).plan().placements():
			scheduled += 1
			if plan.row_id().begins_with("checkpoint_"):
				rolled += 1
	t.check(scheduled > 0,
			"the scheduler actually placed something to ask the question of (%d plans)" % scheduled)
	t.check(rolled == 0,
			"the ordinary scheduler roll never places a checkpoint_hut/gate/post (%d)" % rolled)

## The wiring bug a data-level test cannot see: `RegionPlanner.plan_day()` building the right
## bodies is not the same as `EventManager` ever placing them. `region_plan.door_plans()` has
## to be appended to the walk's plans (`WalkEvents`) in `start_day()`, the same way
## `wall_plans()` already is, or the whole structure is correct data nobody ever meets — see
## `tests/test_event_manager.gd`'s own class doc on why this suite exists at all: "the bugs that
## live here are wiring bugs."
func _test_the_manager_actually_places_the_door_structure(t: TestRunner) -> void:
	var day := Tuning.REGION_WALL_FIRST_DAY
	var map := CityGenerator.generate(BASE_SEED)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	# No player in this rig, so nothing would ever stream in on its own — see
	# `test_event_manager.gd`'s own `_build_city()` for the same reasoning.
	RunCity.events(city).stream_within(INF)
	# `city.start_day()` first, unlike `test_event_manager.gd`'s own rigs, which begin the city's
	# streets themselves (`RigStreets.begin()`) — this test is specifically about
	# `EventManager.start_day()` placing the doors off the region plan the city's own dawn grew
	# (`DayStreets.region_plan()`), as real play does: the day director's dawn
	# (`DayDirector._dress_the_city()`) calls `city.start_day()` before its `_plan_the_walk()`
	# calls `events.start_day()`.
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures_rng := RandomNumberGenerator.new()
	closures_rng.seed = hash("checkpoint-wiring-closures:%d:%d" % [BASE_SEED, day])
	city.start_day(state, day, closures_rng)
	var events_rng := RandomNumberGenerator.new()
	events_rng.seed = hash("checkpoint-wiring-events:%d:%d" % [BASE_SEED, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events_rng, consumed)

	var region_plan := city.streets().region_plan()
	t.check(region_plan.door_plans().size() > 0,
			"day %d generated a door structure to place (%d bodies)"
			% [day, region_plan.door_plans().size()])

	var planned_ids: Dictionary[String, int] = {}
	for plan in RunCity.events(city).plans():
		if plan.row_id().begins_with("checkpoint_"):
			planned_ids[plan.row_id()] = planned_ids.get(plan.row_id(), 0) + 1
	t.check(int(planned_ids.get("checkpoint_hut", 0)) > 0,
			"the day's own plan carries checkpoint_hut, not just RegionPlanner's own list")
	t.check(int(planned_ids.get("checkpoint_gate", 0)) > 0,
			"and checkpoint_gate")

	var live_gate: EventInstance = null
	var live_hut: EventInstance = null
	for instance in RunCity.events(city).instances():
		if instance.row_id() == "checkpoint_gate" and not live_gate:
			live_gate = instance
		if instance.row_id() == "checkpoint_hut" and not live_hut:
			live_hut = instance
	t.check(live_hut != null, "with streaming off, a checkpoint_hut actually goes live")
	t.check(live_gate != null, "and a checkpoint_gate actually goes live")
	if live_gate:
		var shared: Array[GateState] = []
		shared.assign(region_plan.gate_states())
		for door_state in shared:
			door_state.set_boom_up(true)
		t.check(live_gate.is_raised(),
				"the live gate instance is handed the shared GateState (raising it raises the boom), not a null default")

	city.free()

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
			_repaint_for(map, day)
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

# ------------------------------------------------------------------- the detention ---
# A manager over open ground and a run of its own, set up as the escape's building is
# (`EventSurroundings.on()`, then `EventManager.setup()`), in the tree, so its own physics tick
# hands every instance where she is, steps them, starts the hold and releases it, in the order the
# game runs them. The
# stroller is the *real* scene rather than a bare `Stroller.new()`, so `global_position` — what
# the teleport actually moves — is meaningful: a bare rig has no `CollisionShape2D`, so
# `move_and_slide()` never moves it and only `velocity` is trustworthy. Its `Baby` child needs
# `name = "Baby"` set for the same reason `Stroller.baby_is_awake()`'s lookup finds it at all — see
# the verify skill. Each is added to the tree after the manager, so on every tick the manager runs
# first and she follows; the walk is driven on real physics ticks, one a frame (`PhysicsTicks`),
# and a position written to her between two of them is where the next tick finds her.

func _manager(t: TestRunner, on: WorldMap = null) -> EventManager:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	# The map is drawn in a world of its own, as a city's is (`City.build()`), which every event the
	# manager makes is added to; it is the manager's child, so the events go when it does. The whole
	# plan is in reach wherever she stands (`EventManager.stream_within()`, as the escape's building
	# hands it), so a plan put in by `_door_instance()` stays in however far a test walks her.
	var world := WorldContext.new()
	var map := on if on != null else WorldMap.open_ground()
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.on(map).drawn_in(world))
	manager.setup(run)
	manager.stream_within(INF)
	manager.add_child(world)
	t.add_child(manager)
	return manager

## Frees the manager and every event it has made.
func _free_manager(manager: EventManager) -> void:
	manager.free()

func _real_stroller(t: TestRunner) -> Stroller:
	return _stroller_with(t, null)

## The real stroller scene with a recording script on it: it keeps the scene's camera and body
## and answers where the door put her down (`set_down()`).
func _recording_stroller(t: TestRunner) -> RecordingStroller:
	return _stroller_with(t, RecordingStroller) as RecordingStroller

func _stroller_with(t: TestRunner, script: Script) -> Stroller:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var stroller: Stroller = scene.instantiate()
	if script != null:
		stroller.set_script(script)
	t.add_child(stroller)
	t.check(stroller.get_node_or_null("CollisionShape2D") != null,
			"the real stroller scene carries a CollisionShape2D")
	var baby := stroller.get_node_or_null("Baby")
	t.check(baby != null and baby.name == "Baby",
			"and a Baby named 'Baby', the name Stroller.baby_is_awake() looks up by")
	return stroller

## A door body planned at a known position and along-axis, the same shape
## `RegionPlanner._add_door_bodies` gives one — `face` carries the street's own axis, which
## `EventInstance.facing_now()` and `EventManager`'s detention teleport both read back. A gate's
## `gate_state` is the plan's, as the planner hands it. `age` and `route` are the plan's: where its
## instance arrives in its life, and the path a mover walks. `_stand()` puts it in the world.
func _door_plan(id: String, at: Vector2, face: Vector2, gate_state: GateState = null,
		age := 0.0, route := PackedVector2Array()) -> EventPlan:
	return _plan_of(Shipped.rows().by_id(id), at, face, gate_state, age, route)

## `_door_plan()` for a row that is not in the catalogue as it stands (a heated copy of one).
func _plan_of(def: EventDef, at: Vector2, face: Vector2, gate_state: GateState = null,
		age := 0.0, route := PackedVector2Array()) -> EventPlan:
	var plan := EventPlan.new(def, at, route)
	plan.face(face)
	plan.stand_as_the_boom_of(gate_state)
	plan.arrive_aged(age)
	return plan

## Starts a walk holding `plans`, as a scene recipe's runtime does
## (`EventManager.start_recipe()`: the plans taken as a walk planned whole, their bodies recorded,
## nothing the director would send), streamed round the first one, and answers each plan's live
## instance, in order. A walk started again clears what the one before stood, so every body a case
## needs is handed in at once.
func _stand(manager: EventManager, plans: Array[EventPlan]) -> Array[EventInstance]:
	var day := Tuning.REGION_WALL_FIRST_DAY
	manager.start_recipe(plans, DaySpec.for_day(day), day, plans[0].placed_at())
	var stood: Array[EventInstance] = []
	for plan in plans:
		stood.append(manager.event_of(plan))
	return stood

## One body of a door stood alone: `_stand()` of a single plan.
func _door_instance(manager: EventManager, id: String, at: Vector2, face: Vector2,
		gate_state: GateState = null, age := 0.0,
		route := PackedVector2Array()) -> EventInstance:
	var plan := _door_plan(id, at, face, gate_state, age, route)
	return _stand(manager, [plan] as Array[EventPlan])[0]

## Hand-drawn ground with a street through every tile, running the way `along` runs: what a door's boom
## stands on in a rig. On open ground with no street the boom's body (`BodySpec.across_its_street()`)
## falls back to the way it faces and lies along the road, a body the game never builds on a street.
func _street_running(along: Vector2) -> WorldMap:
	return EastWestStreet.new() if absf(along.x) >= absf(along.y) else NorthSouthStreet.new()

## Whether `gate`'s arm lies across the street it faces along `along`, as it does in a city.
func _arm_lies_across(gate: EventInstance, along: Vector2) -> bool:
	return absf(gate.solid_axis().normalized().dot(along)) < 0.01

## A whole street door across an east-west street at (5200, 5200) — the northern hut, the gate and
## the southern hut, a tile apart across the street, the geometry `RegionPlanner._add_door_bodies`
## builds — in a manager with a real stroller, the gate's shared boom state `gate_state` where one is
## handed. `_free_door_rig()` frees all of it.
func _door_rig(t: TestRunner, gate_state: GateState = null) -> Dictionary:
	var axis := Vector2.RIGHT
	var manager := _manager(t, _street_running(axis))
	var stroller := _real_stroller(t)
	manager.use_player(stroller)
	var road := Vector2(5200.0, 5200.0)
	var doors := _stand(manager, [
		_door_plan("checkpoint_hut", road - Vector2(0.0, 64.0), axis),
		_door_plan("checkpoint_gate", road, axis, gate_state),
		_door_plan("checkpoint_hut", road + Vector2(0.0, 64.0), axis)] as Array[EventPlan])
	t.check(_arm_lies_across(doors[1], axis), "the rig's boom lies across its street, as in a city")
	return {"manager": manager, "stroller": stroller, "doors": doors}

func _free_door_rig(rig: Dictionary) -> void:
	(rig["stroller"] as Stroller).free()
	_free_manager(rig["manager"] as EventManager)

## Lets the hold run its course: the manager's own ticks step every live instance (the hold's clock,
## `EventHold`, only runs down inside `EventInstance.step()`) and then start and release, and hers
## run the input lock down. `seconds` of ticks and two more, for the tick the release lands on.
func _pass_the_hold(t: TestRunner, seconds: float) -> void:
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(seconds, WAIT_SCALE) + 2,
			PhysicsTicks.FASTER, Callable(), WAIT_SCALE)

## The core rig: she walks into a hut, is detained for `EventCatalogue.CHECKPOINT_DETAIN_SECONDS`, and
## comes out the other side, outside the band, on the same pavement lane — the mirror of where she
## stood, reflected through the crossing's own cross-street line and pushed clear of the hold's own
## trigger. See `CheckpointController._release_finished_holds()`.
func _test_a_hut_detains_and_releases_on_the_other_side(t: TestRunner) -> void:
	var manager := _manager(t)
	var stroller := _recording_stroller(t)
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(4000.0, 4000.0)
	var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

	# On the positive side of the crossing, 16px off the axis — the "same pavement lane" the
	# release has to preserve.
	var entry := centre + axis * 40.0 + Vector2(0.0, 16.0)
	stroller.global_position = entry
	# Where the door puts her down, as it says it (`CheckpointController.lets_her_out`, which the
	# manager carries out on her), before her own tick moves her off it.
	var set_down := stroller.set_down()
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(stroller.is_detained(), "coming inside the hold's own trigger locks her input")
	t.check(hut.is_chatting(), "and starts a conversation")
	t.check(hut.has_chatted(), "which marks it as having chatted at least once")

	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	t.check(not hut.is_chatting(), "the conversation has ended")
	t.check(not hut.is_gone() and not hut.is_on_its_way_out(),
			"and the hut stays put — `detains_again()`, it does not depart like chatting_mother")

	t.check(set_down.size() == 1, "and she is let out once (%d)" % set_down.size())
	var released: Vector2 = set_down[0] if not set_down.is_empty() else Vector2.INF
	var released_offset := released - centre
	var released_along := released_offset.dot(axis)
	var released_cross := released_offset - axis * released_along
	t.check(released_along < 0.0,
			"released on the opposite side of the crossing from where she went in (%.1f)"
			% released_along)
	var clearance := hut.row().obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
			+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
	t.check(absf(released_along) >= clearance - 0.5,
			"and just clear of its body, as close to the door as she can stand (%.1f against %.1f)"
			% [absf(released_along), clearance])
	t.check(absf(released_along) < hut.detain_distance(),
			("which is *inside* the hold's own trigger, because the far side of a door is — the " +
			"latch is what keeps her from being taken straight back in (%.1f against %.1f)")
			% [absf(released_along), hut.detain_distance()])
	# Within her body settling against the hut's through the hold, as it does in play.
	t.check(released_cross.distance_to(Vector2(0.0, 16.0)) < 2.0,
			"on the same pavement lane she arrived on (%s)" % released_cross)
	t.check(stroller.velocity == Vector2.ZERO, "the teleport zeroes her velocity")
	var settled := stroller.global_position
	t.check(settled.distance_to(released) < 2.0,
			"and she stands where it put her, give or take her body settling against the hut's "
			+ "(%s against %s)" % [settled, released])

	# And she stands there, inside the trigger, for as long as she likes.
	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS * 3.0)
	t.check(not hut.is_chatting() and set_down.size() == 1,
			"released, and standing still is not taken in again however long she stands there")
	t.check(stroller.global_position.is_equal_approx(settled),
			"without having been moved again (%s)" % stroller.global_position)

	stroller.free()
	_free_manager(manager)

const _TOUCH_CONTROLS := preload("res://scenes/ui/touch_controls.tscn")
const UIScreens := preload("res://tests/ui_screens.gd")

func _release_move_actions() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)

## **An input held through a hold's release keeps steering her; one lifted during it leaves her
## standing still** *(2026-10-11, playtest velvet-marten #697: "if I don't lift my finger during the
## move I don't expect the movement to get reset"; for a key: "If I don't lift it I expect it to
## remain active")*, over the 2026-10-10 reset ("let's reset the movement to 0 when leaving so the
## player has a choice") for an input that was let go. Three ways to hold a heading: a key, a tap's
## finger and a joystick drag's finger. Each is walked into a hut with the heading held and let out
## twice. Held through (the key, the finger, still down at the release): she moves the first frame
## after it, in the held direction. Lifted during the hold: she has not moved a frame after it. A
## tap or a drag whose finger is already up when the hold lets her out counts as lifted.
func _test_she_stands_still_when_a_hold_lets_her_out(t: TestRunner) -> void:
	var axis := Vector2.RIGHT
	var centre := Vector2(4000.0, 4000.0)
	for held_through: bool in [true, false]:
		for way: String in ["a key", "a tap's finger", "a joystick drag's finger"]:
			var label := "%s %s" % [way, "held through the hold" if held_through
					else "lifted during the hold"]
			_release_move_actions()
			var manager := _manager(t)
			var stroller := _real_stroller(t)
			manager.use_player(stroller)
			var controls: TouchControls = _TOUCH_CONTROLS.instantiate()
			t.add_child(controls)
			# Her release reaches the controls as `main._make_player()` connects it.
			stroller.let_out_of_the_hold.connect(controls.stand_still_after_hold)
			if way == "a joystick drag's finger":
				controls.set_mode(ControlsMode.Mode.JOYSTICK)
			var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

			stroller.global_position = centre + axis * 40.0 + Vector2(0.0, 16.0)
			# A finger down on the controls, through the viewport as a real one is: due west of her
			# in the tap scheme, due west of the steering ring's centre in the joystick scheme.
			var finger_at := Vector2.ZERO
			if way == "a key":
				Input.action_press(&"move_left")
			else:
				if way == "a tap's finger":
					finger_at = controls.get_viewport().get_canvas_transform() \
							* (stroller.global_position + Vector2(-100.0, 0.0))
				else:
					finger_at = TouchControls.FOCUS_LEFT + Vector2(-150.0, 0.0)
				UIScreens.push(controls, UIScreens.touch_at(finger_at, true, 7))
				t.check(Input.is_action_pressed(&"move_left"), "%s: and it presses west" % label)
			await PhysicsTicks.pass_ticks(t, 1)
			t.check(stroller.is_detained(), "%s: she is held" % label)
			# Her physics runs through the hold, as it does in play: her input is ignored while it
			# lasts. A key or a finger lifted during it is lifted for good.
			var ticks := PhysicsTicks.ticks_for(EventCatalogue.CHECKPOINT_DETAIN_SECONDS, WAIT_SCALE) + 5
			for i in ticks:
				if not held_through and i == 3:
					if way == "a key":
						Input.action_release(&"move_left")
					else:
						UIScreens.push(controls, UIScreens.touch_at(finger_at, false, 7))
				await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER, Callable(), WAIT_SCALE)
				if not hut.is_chatting():
					break
			t.check(not hut.is_chatting(), "%s: and let out" % label)

			var released := stroller.global_position
			# One tick past the release is the first the player can see.
			await PhysicsTicks.pass_ticks(t, 1)
			if held_through:
				t.check(stroller.velocity.x < 0.0,
						"%s: she moves the first frame after the release, the way it points (%s)"
						% [label, stroller.velocity])
				t.check(stroller.input_she_moves_by().x < 0.0 \
						and TouchControls.current_heading(stroller).x < 0.0,
						"%s: and the knob and the blocked watch read it" % label)
			else:
				await PhysicsTicks.pass_ticks(t, 19)
				t.check(stroller.global_position.is_equal_approx(released) \
						and stroller.velocity == Vector2.ZERO,
						"%s: she has not moved a frame after the release (%s)"
						% [label, stroller.velocity])
				t.check(stroller.input_she_moves_by() == Vector2.ZERO \
						and TouchControls.current_heading(stroller) == Vector2.ZERO,
						"%s: the knob and the blocked watch read nothing while she stands" % label)
				# A new input moves her, from rest so leftover velocity cannot satisfy the check.
				stroller.velocity = Vector2.ZERO
				if way == "a key":
					Input.action_press(&"move_up")
				else:
					# A fresh press on another finger, due north this time.
					var north_at := TouchControls.FOCUS_LEFT + Vector2(0.0, -150.0)
					if way == "a tap's finger":
						north_at = controls.get_viewport().get_canvas_transform() \
								* (stroller.global_position + Vector2(0.0, -100.0))
					UIScreens.push(controls, UIScreens.touch_at(north_at, true, 8))
				await PhysicsTicks.pass_ticks(t, 5)
				t.check(stroller.velocity.y < 0.0, "%s: and a new input moves her" % label)
			_release_move_actions()
			controls.free()
			stroller.free()
			_free_manager(manager)

## **The hold charges its toll and nothing else.** She is inside the hut for those two seconds, not
## on the pavement, so a door standing beside a loud field has to cost exactly what a door standing
## on a quiet street costs — *"it works in both directions with the same cost each time"*. A
## `loudspeaker` stands across the corner at its full rate to make the rig mean something (a
## `roadblock`'s band costs nothing, so it cannot).
##
## **What makes it mean something is stated over what this rig could see**, not over the toll. With
## the fields left running through the hold, the loudspeaker alone would land its rate times the two
## seconds of the hold on top of the toll — and the assertion below reads the toll to within
## `TOLL_TOLERANCE`, so the leak has to be several times that or a rig that measured nothing would
## look identical to one that measured the rule. Said against the toll instead, the guard would be
## asking the neighbour to be louder than a door, which is a balance decision it has no business
## holding.
func _test_the_hold_charges_only_its_toll(t: TestRunner) -> void:
	# A bare world handed one `EventManager`, so a real `Baby` is driven against the same answer
	# the game's own city gives (`WorldContext.excitement_sources_at()`, whose door rule — a hold
	# silences everything else — is `ExcitementSources.all_at()`'s), rather than a rig that summed
	# the instances itself.
	var manager := _manager(t)
	var world := manager.world.drawn_in()
	var sets: Array[ExcitementSources] = [manager.excitement_sources()]
	world.use_excitement_sources(sets)
	var stroller := _real_stroller(t)
	manager.use_player(stroller)
	var baby := stroller.get_node_or_null("Baby") as Baby
	t.check(baby != null, "the real stroller carries the Baby whose meter this reads")
	baby.set_world(world)

	var axis := Vector2.RIGHT
	var centre := Vector2(5200.0, 5200.0)
	# Past its own telegraph, so the field it is standing there with is the field it declares.
	var stood := _stand(manager, [
		_door_plan("checkpoint_hut", centre, axis),
		_door_plan("loudspeaker", centre + Vector2(0.0, 72.0), axis, null,
				Shipped.rows().by_id("loudspeaker") \
				.telegraphs_for() + 1.0)] as Array[EventPlan])
	var hut := stood[0]
	var loud := stood[1]

	var entry := centre + axis * 60.0
	stroller.global_position = entry
	var beside_it := loud.source().contribution_at(entry)
	var would_leak := beside_it * EventCatalogue.CHECKPOINT_DETAIN_SECONDS
	t.check(would_leak > TOLL_TOLERANCE * 4.0,
			("a leak would be worth %.1f points of the loudspeaker beside the door over the hold, " +
			"well past the %.1f this rig reads the toll to — otherwise it checks nothing")
			% [would_leak, TOLL_TOLERANCE])

	var before := baby.excitement_level()
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting(), "walking up to the hut starts the hold")
	# Her tick and the baby's are the engine's, in the tree, after the manager's: every tick the
	# manager steps the instances, runs the hold's clock out inside `EventInstance.step()` and
	# releases her, and the baby, ticked after it, spends the tick on whatever that left standing.
	var guard := PhysicsTicks.ticks_for(EventCatalogue.CHECKPOINT_DETAIN_SECONDS) + 10
	# What the loudspeaker has landed on her by the end of each tick the hold was still running.
	var landed_in_the_hold := loud.source().landed()
	while hut.is_chatting() and guard > 0:
		landed_in_the_hold = loud.source().landed()
		guard -= 1
		await PhysicsTicks.pass_ticks(t, 1)
	t.check(not hut.is_chatting() and guard > 0, "and it runs its own clock out")
	t.close_to(baby.excitement_level() - before, Tuning.CHAT_EXCITEMENT,
			"the whole crossing costs the toll and nothing else (%.1f against %.0f)"
			% [baby.excitement_level() - before, Tuning.CHAT_EXCITEMENT], TOLL_TOLERANCE)
	t.close_to(landed_in_the_hold, 0.0,
			"and nothing of it is attributed to the loudspeaker beside the door while it runs (%.1f)"
			% landed_in_the_hold, 0.01)

	# And the moment she is out, the street is back: the silence is a fact about being inside a
	# door, not a shield the door leaves behind it.
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(manager.excitement_sources().total_at(stroller.global_position) > 0.0,
			"released, the fields around the door charge her again")

	stroller.free()
	_free_manager(manager)

## **A boundary's structures are one barrier, not five.** *(2026-09-20, the player: "since two
## gates can be adjacent to each other their influence shouldn't add up".)* The rig is the corner
## day 7 of the run died at, with the region wall's three `roadblock` bodies a tile apart across
## one street stood in for by three alley-door `checkpoint_post`s (a roadblock's band costs
## nothing, so the wall's own bodies would overlap nothing), and a door's hut and gate across the
## cross street, with her standing where the release sets her down.
##
## Three things have to agree, and the point of holding them together is that they are three
## different code paths reading one answer: the meter's own sum, what each body's `landed()` says
## it did, and which of them the halo would draw a rim on.
func _test_a_boundarys_structures_charge_as_one(t: TestRunner) -> void:
	var manager := _manager(t, _street_running(Vector2.RIGHT))
	var stroller := _real_stroller(t)
	manager.use_player(stroller)
	var axis := Vector2.RIGHT

	var here := Vector2(6400.0, 6400.0)
	var kit_plans: Array[EventPlan] = []
	for i in 3:
		kit_plans.append(_door_plan("checkpoint_post",
				here + Vector2(-56.0, -32.0 + i * 32.0), axis, null,
				Shipped.rows().by_id("checkpoint_post").telegraphs_for() + 1.0))
	kit_plans.append(_door_plan("checkpoint_hut", here + Vector2(0.0, 54.0), axis))
	kit_plans.append(_door_plan("checkpoint_gate", here + Vector2(64.0, 54.0), axis))
	var kit := _stand(manager, kit_plans)

	# She walks in at the middle of the kit, is held and let out, and is left standing where the
	# release sets her down: inside the fields of several of the boundary's bodies, latched against
	# being taken in again (`CheckpointController._latch_everything_she_was_let_out_into()`), which
	# is where a day's run was lost.
	stroller.global_position = here
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(stroller.is_detained(), "the middle of the kit holds her")
	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	t.check(not stroller.is_detained(), "and lets her out")
	var there := stroller.global_position
	var summed := 0.0
	var strongest := 0.0
	for body in kit:
		var rate := body.source().contribution_at(there)
		summed += rate
		strongest = maxf(strongest, rate)
	t.check(summed > strongest * 1.5,
			("the rig actually overlaps: summed %.1f/s against the strongest single %.1f/s — a " +
			"corner where nothing overlapped would pass this test with the rule deleted")
			% [summed, strongest])

	t.close_to(manager.excitement_sources().total_at(there), strongest,
			"the whole boundary kit charges the strongest of it and not the sum (%.1f/s against a "
			% manager.excitement_sources().total_at(there) + "sum of %.1f/s)" % summed, 0.01)

	var landed_on: Array[ExcitementSource] = []
	for pair: Array in manager.excitement_sources().sources_at(there):
		landed_on.append(pair[0])
	t.check(landed_on.size() == 1, "one source reaches the bar, not five (%d)" % landed_on.size())
	if landed_on.size() == 1:
		t.close_to(landed_on[0].contribution_at(there), strongest,
				"and it is the one that was the maximum, which is what its own landed() will "
				+ "carry and what the halo's colour is traced from", 0.01)

	var candidates: Array[EventExcitement] = []
	for structure in kit:
		candidates.append(structure.source())
	var picked := await HaloRig.lit_among(t, candidates, there)
	t.check(picked.size() == 1,
			("and the halo draws one rim, on that same body: a rim on a structure landing nothing " +
			"while its neighbour reads red is a cue disagreeing with the bar (%d picked)")
			% picked.size())

	# A step along the wall and the answer follows her: this is a maximum at a position, not a body
	# elected once. A short step, so she is still inside the circles she was latched against.
	stroller.global_position = there + Vector2(0.0, -12.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not stroller.is_detained(), "she is not taken in again by the step")
	var now_strongest := 0.0
	for body in kit:
		now_strongest = maxf(now_strongest, body.source().contribution_at(stroller.global_position))
	t.close_to(manager.excitement_sources().total_at(stroller.global_position), now_strongest,
			"and a step along the wall re-asks it rather than keeping the first answer", 0.01)

	stroller.free()
	_free_manager(manager)

## **A corner where two doors meet is still one toll.** *"going into a hut at a corner with two
## huts double counts the influence"* — a street door on one street and another on the street
## crossing it stand their bodies a tile or two apart, so the ground the first one lets her out
## onto is inside the second one's trigger. `_latch_everything_she_was_let_out_into()` arms a
## latch for **every** redetaining body whose reach covers the release point, not only the door
## that let her out, and the other door is exactly the case that reads as being taken straight
## back in.
func _test_a_corner_of_two_doors_is_one_toll(t: TestRunner) -> void:
	# The boom is on the north-south street's door, so the ground is that street.
	var manager := _manager(t, _street_running(Vector2.DOWN))
	var stroller := _recording_stroller(t)
	manager.use_player(stroller)

	# One door across an east-west street, and the corner door across the north-south street it
	# meets — its own huts facing along the other axis, the geometry `RegionPlanner._along_axis()`
	# gives a crossing on each.
	var corner := Vector2(6800.0, 6800.0)
	var corner_doors := _stand(manager, [
		_door_plan("checkpoint_hut", corner, Vector2.RIGHT),
		_door_plan("checkpoint_hut", corner + Vector2(0.0, -48.0), Vector2.DOWN),
		_door_plan("checkpoint_gate", corner + Vector2(0.0, -80.0), Vector2.DOWN)
	] as Array[EventPlan])
	var near_hut := corner_doors[0]
	var cross_hut := corner_doors[1]
	var cross_gate := corner_doors[2]

	stroller.global_position = corner + Vector2.RIGHT * 60.0
	var set_down := stroller.set_down()
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(near_hut.is_chatting(), "walking into the near hut starts one hold")
	t.check(not cross_hut.is_chatting() and not cross_gate.is_chatting(),
			"and the corner door's own bodies do not start a second one on top of it")

	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	t.check(set_down.size() == 1, "which lets her out once (%d)" % set_down.size())
	var released: Vector2 = set_down[0] if not set_down.is_empty() else Vector2.INF
	var settled := stroller.global_position
	var reached_by_the_other := cross_hut.global_position.distance_to(released) \
			<= cross_hut.detain_distance() \
			or cross_gate.global_position.distance_to(released) <= cross_gate.detain_distance()
	t.check(reached_by_the_other,
			("the release lands inside the corner door's own reach (%.1fpx from its hut, trigger " +
			"%.1fpx) — otherwise this test is not about a corner at all")
			% [cross_hut.global_position.distance_to(released), cross_hut.detain_distance()])

	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS * 3.0)
	t.check(not cross_hut.is_chatting() and not cross_gate.is_chatting(),
			"and standing where she was let out is not a second toll paid to the door round the "
			+ "corner, however long she stands there")
	t.check(not near_hut.is_chatting() and set_down.size() == 1,
			"nor to the one that let her out")
	t.check(stroller.global_position.is_equal_approx(settled),
			"and she is not moved again (%s)" % stroller.global_position)

	stroller.free()
	_free_manager(manager)

## **She reappears where she is let out, never for a frame where she went in** — *(2026-09-20, the
## player: "when I reappear I briefly spawn at my old location before teleporting to the new
## location. I should directly spawn at the new location".)*
##
## A hold's own seconds run down in its event's step (`EventInstance.step()`), and moving her out is
## the release's (`CheckpointController._release_finished_holds()`, from `check_detentions()`), later
## on the same physics tick. The hold ending must not show her: shown where its clock ran out, she
## would be back on the screen at the place she went in until the release moved her.
##
## **So the rig looks at her after every tick of the hold**, the state a drawn frame is made from
## (the manager's tick steps the hold and releases her in one go, so no frame is drawn between the
## hold's end and the release), and asserts that no tick leaves her visible at the place she went in;
## the tick the hold ends on has already moved her and shown her.
func _test_she_is_never_drawn_at_the_place_she_went_in(t: TestRunner) -> void:
	var manager := _manager(t)
	var stroller := _real_stroller(t)
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(7200.0, 7200.0)
	var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

	var entry := centre + axis * 60.0 + Vector2(0.0, 16.0)
	stroller.global_position = entry
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting() and not stroller.visible, "she goes in for the hold")

	# Every tick of the hold, ending on the one that lets her out.
	var seen_visible_at_the_entry := false
	var ticks_to_go := PhysicsTicks.ticks_for(EventCatalogue.CHECKPOINT_DETAIN_SECONDS) + 10
	while hut.is_chatting() and ticks_to_go > 0:
		ticks_to_go -= 1
		await PhysicsTicks.pass_ticks(t, 1)
		if stroller.visible and stroller.global_position.distance_to(entry) < 2.0:
			seen_visible_at_the_entry = true
	t.check(not hut.is_chatting(), "the hold's own clock runs out in its step")
	t.check(not seen_visible_at_the_entry,
			"and no tick of it has her visible at the place she went in")
	t.check(stroller.visible, "the tick it ends on is the one that shows her again")
	t.check(not stroller.global_position.is_equal_approx(entry),
			"already on the far side of the door (%s against %s)" % [stroller.global_position, entry])
	t.check((stroller.global_position - centre).dot(axis) < 0.0,
			"on the side the release put her, not the one she walked in from")

	stroller.free()
	_free_manager(manager)

## **The other half of the same bug, one layer down.** *(2026-09-27, playtest crisp-ferret: "the
## flicker when exiting a hut is still there btw. it's shorter now but it still happens"; "the
## position of the player is at its original position a frame before the player teleports".)* The
## test above proves the *state* — `visible` and `global_position` — lands correctly and together,
## which is everything a GDScript-level check can see. What it cannot see is Godot's own physics
## interpolation, which draws her between her last two physics-tick transforms — frozen at the
## door for the whole hold — and only honours a `reset_physics_interpolation()` call made while
## `is_visible_in_tree()` is true, silently dropping one made while she — or an ancestor — is
## hidden. `CheckpointController._release_finished_holds()` calls `Stroller.teleport_to()` (whose
## own reset is a documented no-op while she is still hidden — see
## `Stroller._reset_interpolation_if_shown()`) one line before
## `Stroller.show_after_inspection()`, so before `show_after_inspection()` gained a reset of its
## own, the release never made one that could land — which reads exactly as the report: the
## first frame drawn after she reappears still blends from the door.
##
## `tests/stroller_interpolation_spy.gd` is the hook: swapped onto a real `Stroller` in place of
## its own script, it records whether `is_visible_in_tree()` already read `true` whenever a genuine
## `NOTIFICATION_RESET_PHYSICS_INTERPOLATION` reaches the node — the one signal a headless suite
## can read without a physics tick or a drawn frame to wait for.
func _test_the_release_resets_interpolation_after_showing_her_again(t: TestRunner) -> void:
	var manager := _manager(t)
	# Not `_real_stroller(t)`: the script has to be swapped **before** the scene ever enters the
	# tree, or `_ready()` has already run against the genuine `Stroller` script and every
	# `@onready` var — `_camera` among them — is reset to null rather than carried over, since
	# swapping a running node's script does not replay `NOTIFICATION_READY`.
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var stroller: Stroller = scene.instantiate()
	stroller.set_script(StrollerSpy)
	var spy := stroller as StrollerSpy
	t.add_child(stroller)
	t.check(stroller.get_node_or_null("Camera2D") != null,
			"the spy script still ran the scene's own `_ready()`, camera included")
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(7400.0, 7400.0)
	var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

	stroller.global_position = centre + axis * 60.0 + Vector2(0.0, 16.0)
	# Entering the tree sends its own reset — there is no prior tick yet for a brand-new node to
	# interpolate from — which is not the release this test is about.
	spy.reset_seen_while_hidden = false
	spy.reset_seen_while_visible = false
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting() and not stroller.visible, "she goes in for the hold")
	t.check(not spy.reset_seen_while_hidden and not spy.reset_seen_while_visible,
			"and going in resets nothing of hers — only the camera's own focus moves — so there is "
			+ "nothing yet for the release below to be the first of")

	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	t.check(not hut.is_chatting() and stroller.visible, "the hold ends and she is shown again")
	t.check(not spy.reset_seen_while_hidden,
			"`_reset_interpolation_if_shown()` guards `teleport_to()`'s own call, so no reset is "
			+ "even attempted while she is still hidden — nothing here for Godot to discard")
	t.check(spy.reset_seen_while_visible,
			"and a reset reaches her once `visible` is already true — the one that actually lands, "
			+ "which `show_after_inspection()` is what has to make")

	stroller.free()
	_free_manager(manager)

## **A day boundary can land mid-hold, and `reset_at()` had the same ordering mistake
## `show_after_inspection()` was just fixed for** — *(pr-review on #413: "`reset_at()` ...
## has the identical ordering mistake ... Line 814's `reset_physics_interpolation()` runs on the
## body itself before `visible = true` ... exactly the call order this PR just finished proving is
## a silent no-op".)* `main._on_summary_continued()` dismisses the day summary and starts the next
## day in the same frame, with no fade between them, so a hold still running when a day's clock
## ran out reaches this exact path live. Same rig and the same spy as the test above; `reset_at()`
## rather than a release is what is driven, from inside a live hold so there is a stale
## interpolated pair for it to actually collapse.
func _test_a_day_boundary_mid_hold_resets_interpolation_after_showing_her_again(t: TestRunner) -> void:
	var manager := _manager(t)
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var stroller: Stroller = scene.instantiate()
	stroller.set_script(StrollerSpy)
	var spy := stroller as StrollerSpy
	t.add_child(stroller)
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(7600.0, 7600.0)
	var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

	stroller.global_position = centre + axis * 60.0 + Vector2(0.0, 16.0)
	spy.reset_seen_while_hidden = false
	spy.reset_seen_while_visible = false
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting() and not stroller.visible,
			"she goes in for the hold, same as the release test above")
	spy.reset_seen_while_visible = false

	# The day ends mid-hold: `reset_at()` is what a fresh day calls, hold or no hold.
	stroller.reset_at(Vector2(9000.0, 9000.0))
	t.check(stroller.visible, "reset_at() always shows her again, mid-hold or not")
	t.check(spy.reset_seen_while_visible,
			"and a reset reaches her once `visible` is already true — `reset_at()`'s own call, "
			+ "moved after its `visible = true` the same way `show_after_inspection()`'s was")

	stroller.free()
	_free_manager(manager)

## **The same bug, one call earlier: `focus_camera_on()`'s own reset, on the `Camera2D` riding
## under a body a hold has already hidden.** *(pr-review on #413: "the engine's skip condition is
## `is_visible_in_tree()` ... an ancestor's `visible = false` is enough to make the camera's reset
## a no-op too, the same as the body's ... worth either a quick visual check or a note for why it
## doesn't apply".)* Checked concretely rather than argued:
## `CheckpointController.check_detentions()` calls `hide_for_inspection()` then
## `focus_camera_on()`, in that order, and a plain `Camera2D.reset_physics_interpolation()` at
## that point *is* a no-op — `is_visible_in_tree()` walks the real parent chain regardless of
## `Camera2D.top_level`. `Stroller._force_reset_camera_interpolation()` is the fix, entirely
## inside this file: it toggles `visible` true for the one synchronous call the reset needs and
## back, since the controller's own call order is not this file's to change.
##
## `tests/camera_interpolation_spy.gd` is the same hook as the body's, swapped onto the real
## `Camera2D` child instead.
func _test_entering_a_hold_resets_the_cameras_interpolation_too(t: TestRunner) -> void:
	var manager := _manager(t)
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var stroller: Stroller = scene.instantiate()
	var camera := stroller.get_node("Camera2D") as Camera2D
	camera.set_script(CameraSpy)
	var spy := camera as CameraSpy
	t.add_child(stroller)
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(7800.0, 7800.0)
	var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

	stroller.global_position = centre + axis * 60.0 + Vector2(0.0, 16.0)
	# `add_child()` and `make_current()` both send their own reset before the hold is what this
	# test is about.
	spy.reset_seen_while_visible_in_tree = false
	spy.reset_seen_while_hidden_in_tree = false
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting() and not stroller.visible, "she goes in for the hold")
	t.check(spy.reset_seen_while_visible_in_tree,
			"and the camera's own reset, forced through `_force_reset_camera_interpolation()`, "
			+ "still lands while `is_visible_in_tree()` reads true for the one call it needs to")

	stroller.free()
	_free_manager(manager)

# ------------------------------------------------- the ground she is let out onto ---
# **A door cannot be refused or moved, so what is checked is what stands beside it.** A door is
# exactly a boundary crossing the day's `RouteTree` uses — `RegionPlanner.plan_day()`, "the tree
# wins, unconditionally" — so refusing one turns it into a wall across a street a route needs, and
# a region edge may never affect a path. `docs/TODO.md`'s own item offers the other half as the
# alternative and that is what is built: *"or the things that make it so are not placed beside
# it"*, which is `Tuning.CHECKPOINT_EVENT_GAP`, plus the boundary kit charging as one source.
#
# With those two in, the release point is survivable **by construction**, and the sweep below is
# what proves it over real cities rather than by argument:
#
# - She arrives at the toll, `Tuning.CHAT_EXCITEMENT`, and nothing else was charged during the hold.
# - Out to the gap's edge, no catalogue row's field can reach her — that is what the gap *is*.
# - The only things that can reach her there are the boundary's own structures, and they charge as
#   one: the strongest is `roadblock` at `intensity` 13, so the ceiling is one row's peak.
# - Walking pays back `EXCITEMENT_DECAY_WALKING` times the ground, worst case the main road's
#   0.35 multiplier.
#
# **Deliberately conservative wherever it can be.** Full peak with no telegraph damping and no
# pulse envelope; the worst ground in the city under her the whole way; a mover treated as standing
# at the nearest point of its whole route; and a segment field read as a disc grown by its own
# `half_length`, which over-reads off the spine rather than under-reading along it. A bound that
# holds here holds for the real thing.

## The summed field of a day's plan at a point, with the boundary kit collapsed to its strongest —
## the same rule `EventSources.sources_at()` applies, read off plans rather than live
## instances so a whole day can be swept without streaming it in.
func _planned_field_at(plans: Array[EventPlan], at: Vector2) -> float:
	var total := 0.0
	var strongest := 0.0
	for plan in plans:
		if not plan.is_placed() or plan.row().peak() <= 0.0:
			continue
		var gap := plan.distance_from(at)
		if plan.ground_shape() != null and plan.ground_shape().is_segment():
			# The field is a capsule about the body's own spine. Read as a disc grown by the spine's
			# half length, which is the conservative direction: too loud off the axis, never too
			# quiet along it.
			gap = maxf(0.0, gap - plan.ground_shape().spine_half_length())
		if gap > plan.heard_within():
			continue
		var rate := plan.row().emission_at_distance(gap)
		if plan.row().counts_as_one_barrier():
			strongest = maxf(strongest, rate)
		else:
			total += rate
	return total + strongest

## Walks her out of a door from `from` along `heading`, starting at the toll, and answers the
## highest the meter ever reaches before she is clear of the door's own gap. Decay at the worst
## ground in the city, so the answer is a ceiling rather than a measurement of one street.
func _peak_walking_out(plans: Array[EventPlan], from: Vector2,
		heading: Vector2) -> float:
	var decay := Tuning.EXCITEMENT_DECAY_WALKING * City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER
	var step := 4.0
	var seconds_per_step := step / Tuning.WALK_SPEED
	# Only what could possibly reach any point of this walk. A whole day is several hundred plans
	# and the walk asks at forty-odd points; filtering once against the far end of the walk plus the
	# row's own reach costs one distance check each and leaves a handful.
	var near: Array[EventPlan] = []
	for plan in plans:
		if not plan.is_placed() or plan.row().peak() <= 0.0:
			continue
		if plan.distance_from(from) <= Tuning.CHECKPOINT_EVENT_GAP + plan.field_reach():
			near.append(plan)
	var meter := Tuning.CHAT_EXCITEMENT
	var peak := meter
	var walked := 0.0
	while walked <= Tuning.CHECKPOINT_EVENT_GAP:
		var here := from + heading * walked
		meter = maxf(0.0, meter + (_planned_field_at(near, here) - decay) * seconds_per_step)
		peak = maxf(peak, meter)
		walked += step
	return peak

## The release points a door body has: `CheckpointController.CHECKPOINT_RELEASE_MARGIN` past its own solid edge
## on each side of the crossing, sampled across the pavement band because the release preserves
## whatever cross-street offset she walked in on.
func _release_points(body: EventPlan) -> Array[Vector2]:
	var axis: Vector2 = body.faces()
	var across := Vector2(-axis.y, axis.x)
	var clearance := body.obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
			+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
	var points: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for lane: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			points.append(body.placed_at() + axis * side * clearance
					+ across * lane * float(Tuning.TILE_SIZE))
	return points

## **A gate never lets her out into something that kills her at once.** Swept over real days: every
## door body, both sides, five lanes across, walked out of the door's own gap from the toll.
##
## **And the same days planned without the gap are what says the sweep is not vacuous.** The run
## this milestone comes from was let out at 72 and crying 0.4s later, so the unguarded number has to
## be able to break the same bound — a sweep whose "before" also passed would be measuring nothing.
## So the sweep takes every day the region wall stands, not two of them: whether a day without the
## gap puts something loud beside a door is the draw's, and two days are too few to count on it.
func _test_the_ground_she_is_let_out_onto_is_survivable(t: TestRunner) -> void:
	var days: Array[int] = []
	for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		days.append(day)
	var worst_guarded := 0.0
	var worst_unguarded := 0.0
	var releases := 0
	var unguarded_over := 0
	for map: CityMap in _maps.slice(0, 2):
		for day in days:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, null)
			var region := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			if region.door_plans().is_empty():
				continue
			var doors := PackedVector2Array()
			for body in region.door_plans():
				doors.append(body.placed_at())
			var guarded := _planned_day(map, day, tree, doors)
			var unguarded := _planned_day(map, day, tree, PackedVector2Array())
			# The wall and the door structure stand whatever the catalogue was allowed to place, so
			# both plans carry them — otherwise the "before" would be missing the very barriers the
			# non-additive rule is about.
			guarded.append_array(region.wall_plans())
			guarded.append_array(region.door_plans())
			unguarded.append_array(region.wall_plans())
			unguarded.append_array(region.door_plans())
			for body in region.door_plans():
				for point in _release_points(body):
					var heading := (point - body.placed_at()).normalized()
					releases += 1
					worst_guarded = maxf(worst_guarded, _peak_walking_out(guarded, point, heading))
					var loose := _peak_walking_out(unguarded, point, heading)
					worst_unguarded = maxf(worst_unguarded, loose)
					if loose >= Tuning.METER_MAX:
						unguarded_over += 1
	print("[test_checkpoints] walking out of %d release points from the toll: peak %.1f with the "
			% [releases, worst_guarded] + "gap, %.1f without (%d of them over %.0f)"
			% [worst_unguarded, unguarded_over, Tuning.METER_MAX])
	t.check(releases > 0, "the sampled days put release points on the map to walk out of (%d)"
			% releases)
	t.check(worst_guarded < Tuning.METER_MAX,
			("walking out of every door on every sampled day, from the toll and on the worst " +
			"ground in the city, the meter peaks at %.1f against %.0f")
			% [worst_guarded, Tuning.METER_MAX])
	t.check(unguarded_over > 0,
			("and the same days without the gap put %d of %d release points over it, peaking at " +
			"%.1f — otherwise this sweep is checking nothing")
			% [unguarded_over, releases, worst_unguarded])

## **The shape of the run that ended day 7 five times, as a regression.** She was let out on the
## north side of a `checkpoint_hut` 57, 61 and 112px from three `roadblock`s of the region wall
## on the cross street, with a `police_patrol` 66px off, taking 54/s and crying within half a
## second.
##
## Two different rules answer the two halves of it, and the test holds both:
##
## - **The patrol is refused.** It is a catalogue placement, so the gap keeps it out — and the
##   check is asked of the rule itself, at the distance the run actually put it at.
## - **The barriers are not**, and cannot be: they are the region wall, they stand where the
##   boundary is, and dropping one opens a street the partition means to hold. What makes them
##   survivable is that a roadblock's band costs nothing, so the wall's three add nothing to the
##   hut's own rate.
func _test_the_run_that_killed_her_five_times(t: TestRunner) -> void:
	var axis := Vector2.RIGHT
	var hut_at := Vector2(8000.0, 8000.0)
	var hut := EventPlan.new(Shipped.rows().by_id("checkpoint_hut"), hut_at)
	hut.face(axis)
	var clearance := hut.obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
			+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
	# Let out on the north side, the way the run was.
	var released := hut_at + Vector2(0.0, -clearance)

	var plans: Array[EventPlan] = [hut]
	var wall := Shipped.rows().by_id("roadblock")
	for distance: float in [57.0, 61.0, 112.0]:
		plans.append(EventPlan.new(wall,
				released + Vector2(-distance, 0.0)))

	var patrol := Shipped.rows().by_id("police_patrol")
	var patrol_at := released + Vector2(0.0, -66.0)
	var doors := PackedVector2Array([hut_at])
	t.check(not DoorClearanceRule.clear_of_the_doors(patrol_at, PackedVector2Array(), doors,
			patrol.field_reach()),
			("a police_patrol 66px off the release point is refused at placement: %.0fpx from the " +
			"hut against a gap of %.0f plus its own %.0fpx of field")
			% [patrol_at.distance_to(hut_at), Tuning.CHECKPOINT_EVENT_GAP, patrol.field_reach()])

	var walls := 0.0
	for plan in plans:
		if plan.row() == wall:
			walls += plan.row().emission_at_distance(maxf(0.0,
					plan.placed_at().distance_to(released)
					- (plan.ground_shape().spine_half_length()
					if plan.ground_shape().is_segment() else 0.0)))
	t.check(walls == 0.0,
			"the wall's three roadblocks beside the release cost nothing (%.1f/s)" % walls)

	var peak := _peak_walking_out(plans, released, Vector2.UP)
	t.check(peak < Tuning.METER_MAX,
			("and walking straight out of it from the toll, on the worst ground in the city, the " +
			"meter peaks at %.1f against %.0f") % [peak, Tuning.METER_MAX])

## How far her own outline reaches ahead of her centre while she faces `facing` — her own body's
## radius, or the pram's own body when that is what is between her and whatever she is walking at.
## **Read off the real scene rather than restated here**: where the pram's body sits is another
## milestone's number, and a rig that copied it would go on passing after it moved, which is the
## exact shape of the defect this suite is checking. `Stroller._physics_process()` is the one place
## that positions the pram's shape, so the rig lets one tick of hers pass and measures the result.
func _reach_ahead(t: TestRunner, stroller: Stroller, facing: Vector2) -> float:
	stroller.reset_at(stroller.global_position, facing)
	await PhysicsTicks.pass_ticks(t, 1)
	var reach := Tuning.PLAYER_BODY_RADIUS
	var pram := stroller.get_node_or_null("PramCollisionShape2D") as CollisionShape2D
	t.check(pram != null, "the real stroller scene carries the pram's own collision shape")
	if pram and not pram.disabled:
		var circle := pram.shape as CircleShape2D
		t.check(circle != null, "and it is a circle, so a reach can be read off it")
		if circle:
			reach = maxf(reach, pram.position.dot(facing) + circle.radius)
	return reach

## *(PLAYTEST-57: "the checkpoint should activate when I get close. with the new stroller hitbox I
## cannot reach the checkpoint entrance".)* The hold used to start inside a radius measured from
## the hut's centre, which meant the number had to be larger than whatever she was pushing in front
## of her — so the pram's body stopped her outside a trigger she could then never reach, and the
## door became a wall with no error anywhere.
##
## The assertion is the relationship rather than either number: **wherever she comes to rest
## against the hut's body, that place is inside the trigger.** Both approaches are checked, because
## the pram reaches further ahead of her along a street than across one (`Stroller.OBLIQUE_Y`
## foreshortens the vertical component of everything she is drawn and shaped with).
func _test_a_stroller_stopped_against_the_hut_is_detained(t: TestRunner) -> void:
	var axis := Vector2.RIGHT
	var centre := Vector2(4800.0, 4800.0)
	# North is out of the carriageway and onto the pavement the hut stands on; east is along the
	# street, straight at it.
	var approaches: Array[Vector2] = [Vector2.UP, Vector2.RIGHT]
	for approach in approaches:
		var manager := _manager(t)
		var stroller := _real_stroller(t)
		manager.use_player(stroller)
		var hut := _door_instance(manager, "checkpoint_hut", centre, axis)

		var reach := await _reach_ahead(t, stroller, approach)
		t.check(reach > Tuning.PLAYER_BODY_RADIUS,
				"walking %s she pushes something further ahead of her than her own body "
				% approach + "(%.1f against %.1f) — otherwise this rig checks nothing"
				% [reach, Tuning.PLAYER_BODY_RADIUS])
		var stopped_at := hut.row().obstructs_within() + reach
		t.check(stopped_at < hut.detain_distance(),
				("walking %s, where the hut's body stops her (%.1fpx from its centre) is inside " +
				"the trigger (%.1fpx)") % [approach, stopped_at, hut.detain_distance()])

		stroller.global_position = centre - approach * stopped_at
		await PhysicsTicks.pass_ticks(t, 1)
		t.check(hut.is_chatting(),
				"and stopped there, walking %s, the inspection actually starts" % approach)
		t.check(stroller.is_detained(), "with her input locked")

		stroller.free()
		_free_manager(manager)

## M113, the inspection reads as one — *(2026-09-10, playtest 55: "both the guard and the player
## should disappear during the inspection ... after the inspection the player and the guard should
## reappear".)* Neither `Stroller.visible` nor `EventLook.draw()`'s own early return is
## readable from a test (a headless draw pass makes no pixels — see the **verify** skill), so the
## state each of them reads is asserted directly instead.
##
## **The hut is not the guard, and only the guard goes in** — *(PLAYTEST-57: "the checkpoint house
## disappears ... all this is incorrect".)* A building that blinks out while she is inside it reads
## as the door having been taken away rather than as her having gone through it. An alley post is
## the one row where the two are the same thing: he is all it draws, so when he goes in there is
## nothing left. `is_its_guard_inside()` and `EventFootprints.hidden_by_its_hold()` are the two
## conditions `_draw_checkpoint_hut()`, `_draw()` and `draw_body()` (the halo's own re-draw entry
## point) gate on, so asserting them here is asserting what the halo and the picture actually do
## without a canvas.
func _test_she_and_the_guard_are_gone_during_the_hold(t: TestRunner) -> void:
	var ids: Array[String] = ["checkpoint_hut", "checkpoint_post"]
	for id in ids:
		var manager := _manager(t)
		var stroller := _real_stroller(t)
		manager.use_player(stroller)

		var axis := Vector2.RIGHT
		var centre := Vector2(4200.0, 4200.0)
		var door := _door_instance(manager, id, centre, axis)
		var is_a_guard_alone: bool = id == "checkpoint_post"

		t.check(stroller.visible, "%s: she is visible before the hold starts" % id)
		t.check(not door.is_its_guard_inside(), "%s: and its guard is outside" % id)
		t.check(not EventFootprints.hidden_by_its_hold(door), "%s: and it is drawn" % id)
		stroller.global_position = centre + axis * 60.0
		await PhysicsTicks.pass_ticks(t, 1)
		t.check(door.is_chatting(), "%s: the hold starts" % id)
		t.check(not stroller.visible, "%s: and she is hidden the instant it does" % id)
		t.check(door.is_its_guard_inside(), "%s: with the guard, who takes her in" % id)
		t.check(EventFootprints.hidden_by_its_hold(door) == is_a_guard_alone,
				("%s: and the rest of it stays exactly where it is, unless the guard was the " +
				"whole of it") % id)

		await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
		t.check(not door.is_chatting(), "%s: the hold ends" % id)
		t.check(stroller.visible, "%s: and she is visible again the same frame" % id)
		t.check(not door.is_its_guard_inside(), "%s: with the guard back at his post" % id)
		t.check(not EventFootprints.hidden_by_its_hold(door), "%s: and the whole of it drawn" % id)

		stroller.free()
		_free_manager(manager)

## The whole hold's ticks: the manager steps every live instance's own clock, starts and releases the
## hold, and her tick moves her camera, in the order a real tick runs them. A camera fault is
## visible to a check made after any of them.
func _advance_hold(t: TestRunner, seconds: float, scale := 1.0) -> void:
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(seconds, scale), PhysicsTicks.FASTER, Callable(), scale)

## The whole hold, end to end, against the four faults PLAYTEST-57 reported in it: *"the camera
## makes a huge jump from somewhere to the checkpoint. the checkpoint house disappears. the camera
## doesn't move at all after the 2s. also, if I don't move I get sent back afterwards. all this is
## incorrect."*
##
## It stands a real street door — two huts and the gate between them, a tile apart across the
## street, the geometry `RegionPlanner._add_door_bodies` builds — and walks her into it from where
## her own body actually stops, so the approach, the trigger, the two seconds, the camera and the
## release are all one run rather than four checks of four pieces.
func _test_the_whole_hold_reads_as_one_move(t: TestRunner) -> void:
	var manager := _manager(t, _street_running(Vector2.RIGHT))
	var stroller := _real_stroller(t)
	manager.use_player(stroller)
	# Her camera, by the name the scene gives it.
	var camera := stroller.get_node("Camera2D") as Camera2D
	camera.make_current()

	var axis := Vector2.RIGHT
	var road := Vector2(5600.0, 5600.0)
	var street_door := _stand(manager, [
		_door_plan("checkpoint_hut", road - Vector2(0.0, 64.0), axis),
		_door_plan("checkpoint_gate", road, axis),
		_door_plan("checkpoint_hut", road + Vector2(0.0, 64.0), axis)] as Array[EventPlan])
	var hut := street_door[0]
	var gate := street_door[1]
	var far_hut := street_door[2]

	# Walking east along the northern pavement, stopped where the hut's own body stops her.
	var heading := Vector2.RIGHT
	var reach := await _reach_ahead(t, stroller, heading)
	# Put down as a day puts her down (`Stroller.reset_at()`, which also drops her interpolation).
	stroller.reset_at(hut.global_position - heading * (hut.row().obstructs_within() + reach), heading)
	# A camera that has been following her all morning: she was just put here, so its smoothed
	# position would otherwise still be sitting at the world origin it was born at.
	# `reset_smoothing()` is what "it has already caught up with her" looks like, and
	# `force_update_scroll()` is what asks for the screen centre a drawn frame would have computed.
	camera.reset_smoothing()
	camera.force_update_scroll()
	var drawn_before := Stroller.view_centre_of(stroller)
	t.check(drawn_before.distance_to(stroller.global_position) < Tuning.TILE_SIZE,
			"the rig's camera is looking at her (%s against %s) — otherwise the continuity check "
			% [drawn_before, stroller.global_position] + "below has nothing to be continuous with")

	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting(), "walking up to the hut starts the inspection")
	t.check(not gate.is_chatting() and not far_hut.is_chatting(),
			"and only the nearest of the door's three bodies starts one")
	t.check(not stroller.visible, "she goes inside for it")
	# **The camera jump.** `top_level` hands the camera its own transform and Godot keeps the
	# node's *local* position when it does — `Vector2.ZERO`, a whole city away — so the ease has to
	# put the camera where it was drawing from in the same breath, or every frame before the first
	# `_update_camera()` is drawn from the corner of the map.
	t.check(camera.top_level, "the camera comes off her for the hold")
	t.check(camera.global_position.distance_to(drawn_before) < 1.0,
			"and starts the ease from where it was drawing, not from wherever the switch left it "
			+ "(%s against %s)" % [camera.global_position, drawn_before])
	t.check(not camera.position_smoothing_enabled,
			"with the camera's own smoothing off for the duration, so it is not chasing the ease "
			+ "that is already smoothing the move")

	# **The hut vanishing.** Only the guard goes in with her.
	t.check(not EventFootprints.hidden_by_its_hold(hut), "the hut is still drawn through the hold")
	t.check(hut.is_its_guard_inside(), "and its guard is not")

	# And no second body picks the hold up on the next real tick, which is a different rule from the
	# tie above and the one that was actually charging her twice for one crossing. After the camera
	# checks, which read the tick the hold began on.
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not gate.is_chatting() and not far_hut.is_chatting(),
			"and nothing else takes her in on top of it the tick after")

	await _advance_hold(t, Stroller.CAMERA_EASE_SECONDS)
	var onto := camera.global_position.distance_to(hut.global_position)
	t.check(onto < 1.0, "the camera arrives on the hut (%.1fpx away)" % onto)
	t.check(hut.is_chatting(), "with time left on the hold once it gets there")

	# **The camera not coming back.** The rest of the hold, then the ease home.
	await _advance_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS + Stroller.CAMERA_EASE_SECONDS,
			WAIT_SCALE)
	t.check(not hut.is_chatting(), "the hold ends on its own clock")
	t.check(stroller.visible, "and she comes back out")
	var released := stroller.global_position
	t.check((released - hut.global_position).dot(axis) > 0.0,
			"on the far side of the crossing from where she went in")
	var home := camera.global_position.distance_to(released)
	t.check(home < 1.0, "and the camera comes back onto her, wherever the release put her "
			+ "(%.1fpx away)" % home)
	t.check(not camera.top_level, "handed back to her own transform")
	t.check(camera.position_smoothing_enabled, "with its own smoothing back on")

	# **Sent back without moving.** She is set down just clear of the hut's body, which is well
	# inside the trigger — the far side of a door is a body's width away and the trigger reaches
	# further than that — so what keeps her out of it is the `ReleaseLatch` armed on the way out,
	# not distance. Standing there for several times the length of the hold itself costs nothing.
	t.check(released.distance_to(hut.global_position) < hut.detain_distance(),
			"she is standing inside the trigger she was just let out of (%.1f against %.1f)"
			% [released.distance_to(hut.global_position), hut.detain_distance()])
	await _advance_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS * 4.0, WAIT_SCALE)
	t.check(not hut.is_chatting() and not gate.is_chatting() and not far_hut.is_chatting(),
			"and standing there is not another inspection, however long she stands — and not by "
			+ "the gate beside the hut either: one crossing is one toll")
	t.check(stroller.global_position.is_equal_approx(released),
			"nor is she moved again (%s)" % stroller.global_position)

	# And walking out of the door's reach and back in pays the toll again, which is the whole of
	# what a door is.
	var away := (released - hut.global_position).normalized()
	stroller.global_position = hut.global_position + away * (hut.detain_distance() + 8.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not hut.is_chatting(), "one step outside its reach is not a toll")
	stroller.global_position = released
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting(), "but stepping back in from there is")

	stroller.free()
	_free_manager(manager)

## The crossing walked **across** rather than along it: she comes up to a hut from the frontage
## behind it, so at the moment of capture she is exactly level with the body along the street.
## There is no "other side" in that direction, and the release used to multiply its clearance by
## `signf(0.0)` — which is zero, so it put her back down exactly where it found her, inside the
## trigger, to be held again the next frame for as long as she stood there. Level with the door is
## one of the two sides, picked the same way every time.
##
## Against a whole door — two huts and the gate between them — because the release has to land
## clear of every body of it: **one crossing has to be one toll**.
##
## **And stopped against the gate out on the carriageway, a few pixels off its centre line, nothing
## takes her in at all.** *(2026-09-24: "Boom shouldn't inspect her. It should block her.")* The
## huts' own triggers reach past the kerb into that road, so this is also the check that a hut does
## not reach into the carriageway its own boom spans — see
## `CheckpointController._on_a_booms_carriageway()`.
func _test_crossing_the_street_at_the_door_still_puts_her_through_it(t: TestRunner) -> void:
	var at_the_boom := _door_rig(t)
	var boom_manager: EventManager = at_the_boom["manager"]
	var boom_stroller: Stroller = at_the_boom["stroller"]
	boom_stroller.global_position = Vector2(5200.0, 5200.0) + Vector2(-46.0, -6.0)
	await PhysicsTicks.pass_ticks(t, 1)
	for door: EventInstance in at_the_boom["doors"]:
		t.check(not door.is_chatting(),
				"stopped against the lowered boom on the carriageway, %s does not take her in"
				% door.row_id())
	t.check(not boom_stroller.is_detained(), "and nothing locks her controls there")
	_free_door_rig(at_the_boom)

	var entries: Array[Vector2] = [Vector2(0.0, -110.0)]
	for from_road in entries:
		var manager := _manager(t, _street_running(Vector2.RIGHT))
		var stroller := _real_stroller(t)
		manager.use_player(stroller)

		var axis := Vector2.RIGHT
		var road := Vector2(5200.0, 5200.0)
		var doors := _stand(manager, [
			_door_plan("checkpoint_hut", road - Vector2(0.0, 64.0), axis),
			_door_plan("checkpoint_gate", road, axis),
			_door_plan("checkpoint_hut", road + Vector2(0.0, 64.0), axis)] as Array[EventPlan])
		var caught_by := doors[0]
		var entry := road + from_road

		stroller.global_position = entry
		await PhysicsTicks.pass_ticks(t, 1)
		t.check(caught_by.is_chatting(),
				"crossing the street at %s starts the hold" % caught_by.row_id())

		await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
		var released := stroller.global_position
		var crossed := (released - caught_by.global_position).dot(axis)
		t.check(absf(crossed) > 1.0,
				("%s: the release carries her across the crossing (%.1f along it) rather than " +
				"setting her down exactly where it found her") % [caught_by.row_id(), crossed])

		await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS * 3.0)
		for door in doors:
			t.check(not door.is_chatting(),
					"%s: nothing at the door holds her again where it let her out" % door.row_id())

		stroller.free()
		_free_manager(manager)

## *"It works in both directions with the same cost each time."* Having just been released on the
## far side, **leaving** the post's own reach re-arms it, and walking back in costs her the same
## hold and returns her to the original side. The two halves are the whole of the latch's contract:
## standing where she was let out is free, and the walk out and back is what pays again.
func _test_walking_back_redetains_her(t: TestRunner) -> void:
	var manager := _manager(t)
	var stroller := _real_stroller(t)
	manager.use_player(stroller)

	var axis := Vector2.DOWN
	var centre := Vector2(5000.0, 5000.0)
	var post := _door_instance(manager, "checkpoint_post", centre, axis)

	stroller.global_position = centre + axis * 60.0
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(post.is_chatting(), "the first approach detains her")
	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	var first_release := stroller.global_position
	var out_side := (first_release - centre).normalized()
	t.check((first_release - centre).dot(axis) < 0.0, "released on the far side, first crossing")

	# Standing where she was let out, inside the post's own reach, is free for as long as she likes.
	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS * 3.0)
	t.check(not post.is_chatting(), "and standing there is not a second toll")

	# Walking out of its reach re-arms it, and walking back in pays again.
	stroller.global_position = centre + out_side * (post.detain_distance() + 4.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not post.is_chatting(), "one step outside its reach is not a toll either")
	stroller.global_position = centre + out_side * 60.0
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(post.is_chatting(), "but walking back in from there detains her again — detains_again(), in "
			+ "either direction")
	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	var second_release := stroller.global_position
	t.check((second_release - centre).dot(axis) > 0.0,
			"and returns her to the original side on the way back")

	stroller.free()
	_free_manager(manager)

## `ReleaseLatch` on its own, without a door around it — the one rule the escape scene will reuse
## for its own doors *(2026-09-12: "same mechanism can be reused in the escape scene when going
## through doors")*, so it is checked here as a thing rather than only through the checkpoint that
## first needed it.
func _test_the_release_latch(t: TestRunner) -> void:
	var latch := ReleaseLatch.new()
	t.check(not latch.holds(), "a fresh latch holds nothing")

	var at := Vector2(100.0, 100.0)
	latch.arm(at, 48.0)
	t.check(latch.holds(), "armed, it holds")

	latch.update(at)
	t.check(latch.holds(), "and standing exactly where she was let out keeps holding it")
	latch.update(at + Vector2(47.0, 0.0))
	t.check(latch.holds(), "as does anywhere else inside the circle it was armed with")

	latch.update(at + Vector2(49.0, 0.0))
	t.check(not latch.holds(), "one step outside it clears the latch")
	latch.update(at)
	t.check(not latch.holds(),
			"and walking back in does not re-hold it — that is the door's job, not the latch's")

	latch.arm(at, 48.0)
	t.check(latch.holds(), "which the door does by arming it again")

## The one row that keeps its old, once-only behaviour: `detains_again()` defaults to `false`, and
## `chatting_mother` never sets it, so a second approach to the same instance never starts a
## second conversation — restated here beside the redetaining rows so the new gate in
## `CheckpointController.check_detentions()` (`not instance.detains_again() and
## instance.has_chatted()`) is checked against both branches in the same suite.
func _test_the_chatting_mother_still_detains_once(t: TestRunner) -> void:
	var manager := _manager(t)
	var stroller := _real_stroller(t)
	manager.use_player(stroller)

	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(6000.0, 6000.0)
	var mother := _stand(manager, [_plan_of(def, at, Vector2.RIGHT, null, 0.0,
			PackedVector2Array([at, at + Vector2(256.0, 0.0)]))] as Array[EventPlan])[0]

	stroller.global_position = at
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(mother.is_chatting(), "the first approach starts the one conversation")
	await _pass_the_hold(t, def.detains_for() + 0.5)
	t.check(mother.has_chatted() and not mother.is_chatting(),
			"spent as a detainer once the conversation ends")

	# Back at the same spot: no second conversation, whatever
	# `CheckpointController.check_detentions()` does now.
	stroller.global_position = at
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not mother.is_chatting(), "a second approach to the same instance never re-triggers")

	stroller.free()
	_free_manager(manager)

# ------------------------------------------------------------------------ the gate ---

## A real car, a synthetic `GateState` sited directly ahead of it on its own lane — deterministic
## rather than searching the day's traffic for one that happens to be aligned with a real door, the
## same way a real car still exercises the real `Crowd._stop_for_gates()`/`CarStrategy._give_way()`
## machinery `_test_a_car_can_always_stop_for_a_zebra_it_can_see` trusts for the zebra. Reports the
## stop duration and the pass, per the milestone's own request.
func _test_a_car_stops_at_a_closed_gate_and_passes_once_it_opens(t: TestRunner) -> void:
	var map: CityMap = DrawnStreetMap.drawn(StreetMap.MAIN_ROAD)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("checkpoint-gate-rig:%d" % BASE_SEED)
	RunCity.crowd(city).start_day(1, rng, CrowdLanes.arterial_pavement(map))

	var car: CrowdAgent = null
	for agent in RunCity.crowd(city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			car = agent
			break
	t.check(car != null, "there is a car on the spine to test the gate against")
	if not car:
		city.free()
		return
	RunCity.crowd(city).use_focus(FakeCrowdFocus.new(car.global_position))

	var gate := GateState.new(car.global_position + car.heading() * 150.0)
	var gates: Array[GateState] = [gate]
	RunCity.crowd(city).set_gates(gates)

	var stopped_seconds := 0.0
	var ever_stopped := false
	var passed_at := INF
	var raised_while_passing := false
	var elapsed := 0.0
	while elapsed < 20.0 and passed_at == INF:
		RunCity.crowd(city).step(STEP)
		elapsed += STEP
		var ahead := (gate.ground_point() - car.global_position).dot(car.heading())
		if ahead > 0.0 and ahead < Tuning.CAR_STOP_LINE_SETBACK + 20.0:
			if car.speed() < Tuning.CAR_STOPPED_SPEED:
				ever_stopped = true
				stopped_seconds += STEP
		if ahead <= 0.0:
			passed_at = elapsed
			raised_while_passing = gate.is_boom_up()

	t.check(ever_stopped, "the car comes to a full stop before the gate opens (%.1fs held)"
			% stopped_seconds)
	t.check(stopped_seconds >= Crowd.GATE_STOP_SECONDS - STEP,
			"held for at least Crowd.GATE_STOP_SECONDS before the gate could have opened for it "
			+ "(%.2fs held, %.2fs required)" % [stopped_seconds, Crowd.GATE_STOP_SECONDS])
	t.check(passed_at < INF, "and it eventually passes the gate (at %.1fs)" % passed_at)
	t.check(raised_while_passing, "the gate reads raised while it passes")

	var cleared := false
	elapsed = 0.0
	while elapsed < 5.0 and not cleared:
		RunCity.crowd(city).step(STEP)
		elapsed += STEP
		cleared = not gate.is_boom_up()
	t.check(cleared, "and lowers again once the road either side of it is clear")
	print("[test_checkpoints] gate rig: %.2fs stopped, passed at %.2fs, cleared by %.2fs"
			% [stopped_seconds, passed_at, elapsed])

	city.free()

## **A gate whose boom stays up for the traffic (the main road's) never holds a car**: the same car
## and the same rig as the closed-gate case above, with a gate that does not hold cars
## (`GateState.holds_cars()` false, raised from the start) standing 150px ahead of it. The crowd is
## handed the gate as `main` hands it the day's, and the car drives through at speed: it never
## comes to a stop at the gate's line, and the boom is up the whole way and never lowers. A gate
## that does hold cars is the case above, so the two cannot both pass unless the crowd asks the gate.
##
## **Why a real `City`: this is the crowd's own gate handling** (`Crowd.set_gates()` and
## `_stop_for_gates()`) with the real traffic of the spine, whose cars a hand-built crowd cannot
## stand in for; on drawn streets, whose spine and lanes are the lattice's own, since the gate asks
## nothing of the city but its traffic.
func _test_a_car_is_never_held_at_a_gate_whose_boom_stays_up(t: TestRunner) -> void:
	var map: CityMap = DrawnStreetMap.drawn(StreetMap.MAIN_ROAD)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("checkpoint-gate-rig:%d" % BASE_SEED)
	RunCity.crowd(city).start_day(1, rng, CrowdLanes.arterial_pavement(map))

	var car: CrowdAgent = null
	for agent in RunCity.crowd(city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			car = agent
			break
	t.check(car != null, "there is a car on the spine to test the gate against")
	if not car:
		city.free()
		return
	RunCity.crowd(city).use_focus(FakeCrowdFocus.new(car.global_position))

	var gate := GateState.new(car.global_position + car.heading() * 150.0, false)
	t.check(gate.is_boom_up(), "a gate that does not hold cars starts with its boom up")
	var gates: Array[GateState] = [gate]
	RunCity.crowd(city).set_gates(gates)

	var slowest := INF
	var ever_lowered := false
	var passed := false
	var elapsed := 0.0
	while elapsed < 20.0 and not passed:
		RunCity.crowd(city).step(STEP)
		elapsed += STEP
		var ahead := (gate.ground_point() - car.global_position).dot(car.heading())
		if ahead > -20.0 and ahead < Tuning.CAR_STOP_LINE_SETBACK + 20.0:
			slowest = minf(slowest, car.speed())
		ever_lowered = ever_lowered or not gate.is_boom_up()
		passed = ahead <= -20.0
	t.check(passed, "the car drives past the gate (%.1fs)" % elapsed)
	t.check(slowest >= Tuning.CAR_STOPPED_SPEED,
			"and never comes to a stop on the way (slowest %.1f px/s)" % slowest)
	t.check(not ever_lowered, "and the boom stays up the whole way")

	city.free()

## **The boom never inspects her, raised or lowered; it blocks her while it is down.**
## *(2026-09-24, the player: "Boom shouldn't inspect her. It should block her." · "I didn't say it
## should stay solid when it's open".)* Walked up the carriageway to the boom and stood under it in
## both positions: no hold starts at the gate or at either hut beside it, the body is solid while
## the arm is down and not while it is up — and a hut still takes her in from its own sidewalk, so
## the toll is where the guard is.
func _test_the_boom_never_inspects_her(t: TestRunner) -> void:
	var state := GateState.new(Vector2(5200.0, 5200.0))
	var rig := _door_rig(t, state)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var doors: Array[EventInstance] = []
	doors.assign(rig["doors"])
	var gate := doors[1]

	for raised: bool in [false, true]:
		state.set_boom_up(raised)
		# The arm moves and the body follows it on the instance's next step, the manager's tick.
		await PhysicsTicks.pass_ticks(t, 1)
		t.check(gate.is_solid() == not raised,
				"the boom's body is %s while the arm is %s"
				% ["open" if raised else "solid", "up" if raised else "down"])
		for along: float in [-80.0, -46.0, -20.0, 0.0, 20.0]:
			for across: float in [-16.0, 0.0, 16.0]:
				stroller.global_position = gate.global_position + Vector2(along, across)
				await PhysicsTicks.pass_ticks(t, 1)
				for door in doors:
					t.check(not door.is_chatting(),
							"arm %s, on the carriageway at (%.0f, %.0f) from the boom: %s does not "
							% ["up" if raised else "down", along, across, door.row_id()]
							+ "take her in")
	t.check(not stroller.is_detained(), "and her controls are never locked there")

	stroller.global_position = doors[0].global_position + Vector2(-60.0, 0.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(doors[0].is_chatting(), "while walking up the sidewalk to a hut is still its inspection")
	_free_door_rig(rig)

## **Pressing into the lowered boom off its centre line stops her flat, and the slide never takes her
## round it**: the boom's body is the arm (a capsule across the carriageway, `checkpoint_gate`'s own
## row). Walking up the street into it at lane offsets out to the kerb, sliding along what stops her as
## the game's own `move_and_slide()` does, she stops the same distance from the arm wherever its side is
## flat under her, and wherever she meets its rounded end she does not get past it and comes to rest
## inside the boom's reach of the street's middle, where a gatehouse does not take her in
## (`CheckpointController._on_a_booms_carriageway()`). A disc across the road slid her out to exactly
## that reach on every off-centre walk, the edge of where the gatehouse's hold starts, which is the
## slide the player saw. Walked on a real street's door, on each way a street runs, so the arm lies
## across the street the way the game lays it; and a raised arm stops nobody.
func _test_pressing_into_the_boom_off_its_centre_line_holds_her_flat(t: TestRunner) -> void:
	var tried: Dictionary[Vector2, bool] = {}
	for pair: Array in _sampled_days():
		var map: CityMap = pair[0]
		for gate in _plan_for(map, pair[1]).door_plans():
			if gate.row_id() != "checkpoint_gate" or tried.has(gate.faces()):
				continue
			tried[gate.faces()] = true
			await _press_into_the_boom_of(t, map, gate)
	t.check(tried.size() == 2, "a door on a street running each way was tried (%d)" % tried.size())

## Walks her up the street from 70px short of a street door's boom into it, at lane offsets from one
## kerb to the other, and checks where she stops and where the slide leaves her, then the same walks
## with the arm raised.
func _press_into_the_boom_of(t: TestRunner, map: CityMap, planned: EventPlan) -> void:
	var along := planned.faces()
	var across := Vector2(-along.y, along.x)
	var at := planned.placed_at()
	var state := GateState.new(at)
	var manager := _manager(t, map)
	var stroller := _real_stroller(t)
	manager.use_player(stroller)
	# Her own physics tick is not what is under test, and nothing moves her but the walk below.
	stroller.set_physics_process(false)
	var doors := _stand(manager, [
		_door_plan("checkpoint_hut", at - across * 64.0, along),
		_door_plan("checkpoint_gate", at, along, state),
		_door_plan("checkpoint_hut", at + across * 64.0, along)] as Array[EventPlan])
	var gate := doors[1]
	t.check(_arm_lies_across(gate, along), "the boom lies across the street %s" % along)
	var reach := planned.solid_reach()
	var offsets: Array[float] = [-30.0, -24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0, 30.0]
	var rests: Array[Vector2] = []
	for offset in offsets:
		rests.append(await _walk_up_to_the_boom(t, stroller,
				at + across * offset - along * 70.0, along, at))
	var middle := rests[offsets.find(0.0)]
	for i in offsets.size():
		t.check(rests[i].x < 0.0, ("walking up a street running %s into the lowered boom %.0fpx off its "
				+ "middle, she does not get past it (%.1f)") % [along, offsets[i], rests[i].x])
		t.check(absf(rests[i].y) < reach - 1.0, ("and the slide leaves her %.1fpx off the middle, inside "
				+ "the boom's reach (%.0f) where no gatehouse takes her in") % [rests[i].y, reach])
		if absf(offsets[i]) <= 16.0:
			t.check(absf(rests[i].x - middle.x) <= 1.0,
					"%.0fpx off the middle she stops as far from the arm as at its middle (%.1f against %.1f)"
					% [offsets[i], rests[i].x, middle.x])
	state.set_boom_up(true)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not gate.is_solid(), "the arm is up")
	for offset in offsets:
		var through := await _walk_up_to_the_boom(t, stroller,
				at + across * offset - along * 70.0, along, at)
		t.check(through.x > 20.0, "and walking up the street %.0fpx off its middle under the raised arm "
				% offset + "she goes on past it (%.1f)" % through.x)
	_free_door_rig({"manager": manager, "stroller": stroller})

## Puts her at `from` facing `along` and walks her a pixel at a time, 200 at most, sliding along
## whatever stops her. Answers where she ends up from `boom`: how far along `along` (negative short of
## it) and how far across the street from its middle.
func _walk_up_to_the_boom(t: TestRunner, stroller: Stroller, from: Vector2, along: Vector2,
		boom: Vector2) -> Vector2:
	stroller.reset_at(from, along)
	await PhysicsTicks.pass_ticks(t, 1)
	for step in 200:
		var hit := stroller.move_and_collide(along)
		if hit != null:
			var slide := hit.get_remainder().slide(hit.get_normal())
			if not slide.is_zero_approx():
				stroller.move_and_collide(slide)
	var gone := stroller.global_position - boom
	return Vector2(gone.dot(along), gone.dot(Vector2(-along.y, along.x)))

## **The lowered arm's shadow is its body's band, and a raised arm casts the oval the disc cast**: a
## band across the carriageway under an empty road would be the shadow of nothing. Read through the
## shadow the look puts down (`EventInstance.shadow_outlines()`, what the debug layer draws and what is
## cast), the same ground as the disc of the boom's reach when it is up and a different one when down.
func _test_a_raised_boom_casts_the_oval_and_a_lowered_one_the_band(t: TestRunner) -> void:
	var state := GateState.new(Vector2(5200.0, 5200.0))
	var rig := _door_rig(t, state)
	var gate: EventInstance = (rig["doors"] as Array)[1]
	var disc := _bounds_of(GroundShape.point(gate.solid_reach()).shadow_outline(Vector2.ZERO))
	for raised: bool in [false, true]:
		state.set_boom_up(raised)
		await PhysicsTicks.pass_ticks(t, 1)
		var outlines := gate.shadow_outlines(Vector2.ZERO)
		t.check(outlines.size() == 1, "a boom casts one shadow (%d)" % outlines.size())
		if outlines.size() != 1:
			continue
		var bounds := _bounds_of(outlines[0])
		t.check(bounds.size.is_equal_approx(disc.size) == raised,
				"the arm %s casts %s the disc's ground (%s against %s)"
				% ["up" if raised else "down", "exactly" if raised else "not", bounds.size, disc.size])
	_free_door_rig(rig)

## The box round an outline's points.
func _bounds_of(outline: PackedVector2Array) -> Rect2:
	var box := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		box = box.expand(point)
	return box

## **The arm never comes down on her.** A raised boom's body goes back down with the arm, so an arm
## lowered with her rig beneath it would put a solid body around her. `Crowd._stop_for_gates()`
## keeps a raised gate up while any of her rig is under it, as it does for a car within a length,
## and lowers it the moment the road and she are both clear. Driven by the crowd's own rig tick,
## `Crowd.step()`, which runs it with the rest of the tick's first half.
func _test_the_arm_never_comes_down_on_her(t: TestRunner) -> void:
	var map: CityMap = DrawnStreetMap.drawn(StreetMap.MAIN_ROAD)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var stroller := _real_stroller(t)
	RunCity.crowd(city).use_player(stroller)

	var gate := GateState.new(Vector2(-5000.0, -5000.0))
	gate.set_boom_up(true)
	var gates: Array[GateState] = [gate]
	RunCity.crowd(city).set_gates(gates)

	stroller.global_position = gate.ground_point() + Vector2(40.0, 10.0)
	RunCity.crowd(city).step(STEP)
	t.check(gate.is_boom_up(),
			"with no car anywhere near it, the arm stays up while she is under it")
	stroller.global_position = gate.ground_point() + Vector2(200.0, 0.0)
	RunCity.crowd(city).step(STEP)
	t.check(not gate.is_boom_up(), "and comes down once she is out from under it")

	stroller.free()
	city.free()

## A raised boom opens the carriageway, never the hut: `checkpoint_gate` and `checkpoint_hut` share
## one crossing's `GateState` structurally (`RegionPlanner._add_door_bodies` builds one `GateState`
## per street door and hands it to the gate's own instance), but
## `CheckpointController.check_detentions()` never reads `gate_state` or `raised` at all — the
## hut's hold is `def.detains_for()` and `detain_distance()` alone, so raising the boom for the
## cars must leave it exactly as long. Drives her into the hut along its own sidewalk with the
## door's real gate beside it marked raised and asserts the inspection still starts and still
## runs its full length.
func _test_a_raised_boom_does_not_open_the_checkpoint_for_her(t: TestRunner) -> void:
	var manager := _manager(t, _street_running(Vector2.RIGHT))
	var stroller := _real_stroller(t)
	manager.use_player(stroller)

	var axis := Vector2.RIGHT
	var centre := Vector2(7000.0, 7000.0)
	var gate := GateState.new(centre + Vector2(0.0, 64.0))
	gate.set_boom_up(true)
	var hut := _stand(manager, [_door_plan("checkpoint_hut", centre, axis),
			_door_plan("checkpoint_gate", gate.ground_point(), axis, gate)] as Array[EventPlan])[0]

	stroller.global_position = centre - axis * 60.0
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(stroller.is_detained(),
			"the boom standing raised for the cars does not wave her past the hut")
	t.check(hut.is_chatting(), "she still starts the ordinary inspection")

	await _pass_the_hold(t, EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	t.check(not hut.is_chatting(), "and it runs its full ordinary length regardless of the boom")
	t.check(gate.is_boom_up(),
			"raising the boom for the cars is a fact about the queue, not about her")

	stroller.free()
	_free_manager(manager)

# ------------------------------------------------------------------ under the boom ---

## A street door on drawn streets (`DrawnStreetMap`) — its gate and the two huts on its line, laid
## the way `RegionPlanner._add_door_bodies` lays one (read off a generated city's door: the gate
## on the middle of the carriageway, a hut a tile and a half either side of it across the street,
## all three facing along the street) — stood up live in a real `City`'s manager, with a real
## stroller. A real city because what a walk under the boom sets off is added to it like any
## unplanned event, and asks its map for walkable ground. The door is on an east-west street, or on
## a north-south one where `along` runs up or down.
func _street_door_rig(t: TestRunner, along := Vector2.ZERO) -> Dictionary:
	var map: CityMap = DrawnStreetMap.drawn(StreetMap.MAIN_ROAD)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var north_south := absf(along.y) > absf(along.x)
	var axis := Vector2.DOWN if north_south else Vector2.RIGHT
	var across := Vector2(-axis.y, axis.x)
	var gate_at := STREET_DOOR_ON_A_NORTH_SOUTH_STREET if north_south else STREET_DOOR_ON_AN_EAST_WEST_STREET
	t.check(map.is_walkable(map.world_to_tile(gate_at + across * STREET_DOOR_HUT_OFFSET)),
			"the door's huts stand on the sidewalks either side of its carriageway")
	var state := GateState.new(gate_at)
	var gate_plan := _door_plan("checkpoint_gate", gate_at, axis, state)
	var hut_plans: Array[EventPlan] = [
		_door_plan("checkpoint_hut", gate_at - across * STREET_DOOR_HUT_OFFSET, axis),
		_door_plan("checkpoint_hut", gate_at + across * STREET_DOOR_HUT_OFFSET, axis)]
	var bodies: Array[EventPlan] = [gate_plan]
	bodies.append_array(hut_plans)
	_stand(RunCity.events(city), bodies)
	var gate := RunCity.events(city).event_of(gate_plan)
	var huts: Array[EventInstance] = []
	for body in hut_plans:
		huts.append(RunCity.events(city).event_of(body))
	var stroller := _real_stroller(t)
	# Only the tests move her.
	stroller.set_physics_process(false)
	RunCity.events(city).use_player(stroller)
	RunCity.show_her_to_the_walls_and_the_blackout(city, stroller)
	t.check(gate != null and huts.size() == 2,
			"the rig stood a gate and the two huts on its line (%d huts)" % huts.size())
	return {"city": city, "gate": gate, "huts": huts, "stroller": stroller, "state": state}

## The middle of the carriageway of the east-west street whose rows are 28 to 33, in the span of
## tiles 34 to 41 between two junction boxes, and of the north-south street whose columns are the
## same, in the same span of rows: where `_street_door_rig()` lays a door's gate.
const STREET_DOOR_ON_AN_EAST_WEST_STREET := Vector2(1232.0, 992.0)
const STREET_DOOR_ON_A_NORTH_SOUTH_STREET := Vector2(992.0, 1232.0)
## How far either side of the gate, across its street, a hut of the door stands: a tile and a half
## short of the street's kerbs.
const STREET_DOOR_HUT_OFFSET := 64.0

func _free_street_door_rig(rig: Dictionary) -> void:
	(rig["stroller"] as Stroller).free()
	(rig["city"] as City).free()

## Puts her at `at` and lets one physics tick of the city's manager pass (`_ticks()`), whose
## door steps look at her there.
func _step_her_to(t: TestRunner, rig: Dictionary, at: Vector2) -> void:
	var stroller: Stroller = rig["stroller"]
	stroller.global_position = at
	# The camera is drawn from where she stands, as in play, so the view looks at the huts near her.
	var camera: Camera2D = stroller.get_node("Camera2D")
	camera.enabled = false
	camera.global_position = at
	await _ticks(t, 1)

## `ticks` physics ticks of the manager, each stepping the game by `STEP`
## (`PhysicsTicks.pass_ticks_faster()`).
func _ticks(t: TestRunner, ticks: int) -> void:
	await PhysicsTicks.pass_ticks_faster(t, ticks, PhysicsTicks.FASTER, Callable(),
			STEP * Engine.physics_ticks_per_second)

## How many walks across a door's line the run log told of: the `checkpoint` line
## `CheckpointController.watch_the_door_lines()` writes for each, none for a release through it.
func _walks_under(told: Array[String]) -> int:
	var found := 0
	for line in told:
		if line.contains("walked through, heading"):
			found += 1
	return found

## **Walking under the boom is detected, not guessed.** *(2026-09-24: "The guards should start
## pursuing her in that case".)* She walks across the door's own line on the carriageway, raised
## or not — nothing asks the arm — and each crossing counts; standing short of it does not. The
## hut's own inspection, whose release sets her down across the same line, is a teleport and not a
## walk, so it counts nothing.
func _test_a_walk_under_the_boom_is_seen(t: TestRunner) -> void:
	var rig := _street_door_rig(t)
	var city: City = rig["city"]
	var walks_told: Array[String] = []
	RunCity.events(city).world.surroundings().tracing_to(RecordingTrace.new(walks_told))
	var gate: EventInstance = rig["gate"]
	var huts: Array[EventInstance] = []
	huts.assign(rig["huts"])
	if not gate or huts.size() != 2:
		_free_street_door_rig(rig)
		return
	var axis := gate.facing_now()
	var across := Vector2(-axis.y, axis.x)
	(rig["state"] as GateState).set_boom_up(true)
	var lane := gate.global_position + across * 16.0
	await _step_her_to(t, rig, lane - axis * 20.0)
	await _step_her_to(t, rig, lane - axis * 2.0)
	t.check(_walks_under(walks_told) == 0, "walking up to the line is nothing")
	await _step_her_to(t, rig, lane + axis * 20.0)
	t.check(_walks_under(walks_told) == 1, "walking across it under the boom is one")
	await _step_her_to(t, rig, lane - axis * 20.0)
	t.check(_walks_under(walks_told) == 2, "and walking back under it is another")

	var before := _walks_under(walks_told)
	var hut := huts[0]
	var side := (hut.global_position - gate.global_position).normalized()
	await _step_her_to(t, rig, hut.global_position - axis * 60.0 + side * 8.0)
	t.check(hut.is_chatting(), "walking up the sidewalk to a hut starts its inspection")
	await _ticks(t, int(round(EventCatalogue.CHECKPOINT_DETAIN_SECONDS / STEP)) + 5)
	var released := (rig["stroller"] as Stroller).global_position
	t.check((released - hut.global_position).dot(axis) > 0.0, "the release sets her across the line")
	await _ticks(t, 1)
	t.check(_walks_under(walks_told) == before,
			"and being let through is not a walk under (%d, %d before)"
			% [_walks_under(walks_told), before])
	_free_street_door_rig(rig)

## Ticks until `done` answers true or `at_most` ticks have passed.
func _ticks_until(t: TestRunner, done: Callable, at_most: int) -> void:
	await PhysicsTicks.pass_ticks_faster(t, at_most, PhysicsTicks.FASTER,
			func(_ran: int) -> bool: return done.call() as bool,
			STEP * Engine.physics_ticks_per_second)

## Holds her where she is for `seconds` of ticks at `STEP`, the door's hands raised and its lines
## watched as the manager's tick does.
func _stand_for(t: TestRunner, rig: Dictionary, seconds: float) -> void:
	await _ticks(t, int(round(seconds / STEP)))

## **A walk under the boom warns first, on a clock: going back calls it off, staying across sets
## the guard on her.** *(2026-09-24: "Or guards that pursue her should spawn at the huts" · "One
## guard is enough"; inbox #788 in minty-lemur, the player: "The actual crossing will start the timer and if the
## player goes back no charge happens but if they stay crossed the charge will start. Warning
## starts when the player is crossing".)* Walking up to the raised boom, nobody raises his hand. The
## frame she crosses, the guard at the hut across the road from her raises his
## (`EventInstance.is_its_guard_warning()`), counted once on the page; for
## `ChargerTiming.warning()` nobody comes; back across the line
## before it runs, it is called off and nobody comes after it either. Staying across, once it has
## run a `door_guard` steps out of the wall of that hut, on her side of the line, charging from his
## first frame, while the hut's own guard stays at his post; a second walk under while he is after
## her sets nobody else on her.
func _test_walking_under_the_boom_sets_a_guard_on_her(t: TestRunner) -> void:
	var rig := _street_door_rig(t)
	var city: City = rig["city"]
	var walks_told: Array[String] = []
	RunCity.events(city).world.surroundings().tracing_to(RecordingTrace.new(walks_told))
	var gate: EventInstance = rig["gate"]
	var huts: Array[EventInstance] = []
	huts.assign(rig["huts"])
	if not gate or huts.size() != 2:
		_free_street_door_rig(rig)
		return
	var axis := gate.facing_now()
	var across := Vector2(-axis.y, axis.x)
	(rig["state"] as GateState).set_boom_up(true)
	var lane := gate.global_position + across * 16.0
	var near_hut := huts[0] if huts[0].global_position.distance_to(lane) \
			< huts[1].global_position.distance_to(lane) else huts[1]
	var far_hut := huts[1] if near_hut == huts[0] else huts[0]
	await _step_her_to(t, rig, lane - axis * 20.0)
	await _stand_for(t, rig, 0.5)
	t.check(not near_hut.is_its_guard_warning() and not far_hut.is_its_guard_warning(),
			"walking up to the raised boom, no guard raises his hand")
	var warned: Array[String] = []
	var on_warned := func(id: String) -> void: warned.append(id)
	EventBus.pursuit_warned.connect(on_warned)
	# Across, and back before the warning runs: called off.
	await _step_her_to(t, rig, lane + axis * 20.0)
	await _stand_for(t, rig, Shipped.rows().charger_timing().warning() * 0.5)
	t.check(far_hut.is_its_guard_warning() and not near_hut.is_its_guard_warning(),
			"the frame she crosses, the guard across the road raises his hand")
	t.check(_door_guard_after_her(RunCity.events(city)) == null, "and nobody is after her yet")
	await _step_her_to(t, rig, lane - axis * 20.0)
	await _stand_for(t, rig, Shipped.rows().charger_timing().warning() * 2.0)
	t.check(_door_guard_after_her(RunCity.events(city)) == null and not far_hut.is_its_guard_warning(),
			"back across before it runs, it is called off: nobody comes, and his hand is down")
	# Across, and staying across: the guard comes once it has run.
	await _step_her_to(t, rig, lane + axis * 20.0)
	await _stand_for(t, rig, Shipped.rows().charger_timing().warning() - 0.1)
	t.check(_door_guard_after_her(RunCity.events(city)) == null, "staying across, nobody comes before it runs")
	await _stand_for(t, rig, 0.2)
	EventBus.pursuit_warned.disconnect(on_warned)
	t.check(warned == ["door_guard", "door_guard"],
			"and the page counts each crossing's warning once (%s)" % [warned])
	var guard := _door_guard_after_her(RunCity.events(city))
	t.check(guard != null and guard.row_id() == "door_guard",
			"once it has run, a door_guard is set on her")
	if guard:
		t.check(RunCity.events(city).instances().has(guard), "a live event, like anything else in the day")
		t.check(guard.global_position.distance_to(far_hut.global_position)
				<= far_hut.row().obstructs_within() + 0.5,
				"stepping out of the wall of the hut across the road (%.1fpx from it)"
				% guard.global_position.distance_to(far_hut.global_position))
		t.check((guard.global_position - far_hut.global_position).dot(axis) > 0.0,
				"on the side of the line she crossed to")
		await PhysicsTicks.pass_ticks(t, 1)
		t.check(not guard.is_telegraphing() and not guard.is_waiting(), "and charging at once")
		t.check(not far_hut.is_gone() and not far_hut.is_its_guard_inside(),
				"while the hut and its own guard stay where they are")
	var walks := _walks_under(walks_told)
	await _step_her_to(t, rig, lane - axis * 20.0)
	await _stand_for(t, rig, Shipped.rows().charger_timing().warning() + 0.2)
	t.check(_walks_under(walks_told) == walks + 1 and _door_guard_after_her(RunCity.events(city)) == guard,
			"walking back under it while he is after her sets nobody else on her")
	_free_street_door_rig(rig)

## **A raised hand she cannot see is not the crossing's warning** (feathery-lynx #581: the bottom
## corners the joystick's controls cover are not in sight; bouncy-owl #1774: a charger already in the
## world warns her where she can see him; inbox #788 in minty-lemur: the warning starts at the
## crossing, so it is not held). At a door on a north-south street, whose huts stand west and east
## of the road with their guards posted 22px east of each (`EventFootprints.hut_guard_beside()`),
## she crosses the door's line northward under the raised boom 28px west of the road's middle, so
## the east hut is the far one. Her camera stands up and to the left of her, as her look-ahead
## facing up and to the left and the camera's smoothing trailing a run can put it, with the far
## guard's raised hand (`EventFootprints.raised_hand_rect()` on `EventInstance.its_guards_feet()`)
## inside the camera's view and 4px into the bottom-right corner each way, and the near guard's
## hand all in sight. In the joystick scheme the near hut's guard raises his hand
## (`CheckpointController._hut_that_warns()`); in the tap scheme, under the same view, the far one's
## does. The camera is the one the tick looks through, so it is the camera that is put there.
func _test_a_hand_under_a_covered_corner_is_not_raised(t: TestRunner) -> void:
	for joystick: bool in [true, false]:
		var rig := _street_door_rig(t, Vector2.DOWN)
		var city: City = rig["city"]
		var gate: EventInstance = rig["gate"]
		var huts: Array[EventInstance] = []
		huts.assign(rig["huts"])
		if not gate or huts.size() != 2:
			_free_street_door_rig(rig)
			return
		var scheme := "joystick" if joystick else "tap"
		var axis := gate.facing_now()
		(rig["state"] as GateState).set_boom_up(true)
		var lane := gate.global_position + Vector2.LEFT * 28.0
		var near_hut := huts[0] if huts[0].global_position.x < huts[1].global_position.x \
				else huts[1]
		var far_hut := huts[1] if near_hut == huts[0] else huts[0]
		var cover := TouchCover.joystick()
		RunCity.events(city).use_controls(cover if joystick else null)
		var scale := Tuning.VIEW_HALF_EXTENT * 2.0 / cover.design_box()
		var corner := Rect2(cover.right_corner().position * scale, cover.right_corner().size * scale)
		var hand := EventFootprints.raised_hand_rect(far_hut.its_guards_feet())
		var near_hand := EventFootprints.raised_hand_rect(near_hut.its_guards_feet())
		# The view's top-left corner, with the hand's bottom-right 4px inside the corner each way.
		var view_at := hand.end - corner.position - Vector2(4.0, 4.0)
		var centre := view_at + Tuning.VIEW_HALF_EXTENT
		var seen := VisibleView.around(centre, cover)
		var her := lane - axis * 20.0
		t.check(seen.camera_view().encloses(hand) and not seen.sees_all(hand)
				and seen.sees_all(near_hand) and seen.sees(her),
				"(%s) the far guard's hand is in the camera's view but under a covered corner, " % scheme
				+ "the near guard's all in sight, and she in sight, the camera %s from her"
				% (centre - her))
		# Round to the south side of the line clear of the door, then up to it and across it.
		await _step_her_to(t, rig, lane + axis * 20.0 + Vector2.LEFT * 300.0)
		await _step_her_to(t, rig, lane + axis * 20.0)
		var stroller: Stroller = rig["stroller"]
		stroller.global_position = her
		var camera: Camera2D = stroller.get_node("Camera2D")
		# A camera not being drawn has no screen centre of its own, so the view is read from where it
		# stands (`Stroller.view_centre_of()`), exactly there rather than eased toward it.
		camera.enabled = false
		camera.global_position = centre
		await _ticks(t, 1)
		var looked := RunCity.events(city).visible_view()
		t.check(looked.camera_view().get_center().is_equal_approx(centre)
				and looked.sees_all(hand) != joystick and looked.sees_all(near_hand),
				"(%s) the tick looked through that camera (%s)" % [scheme, looked.camera_view()])
		# The hand goes up on the tick after the crossing is seen.
		await _ticks(t, 1)
		if joystick:
			t.check(near_hut.is_its_guard_warning() and not far_hut.is_its_guard_warning(),
					"(joystick) with the far guard's hand under the corner, the near hut's guard raises his")
		else:
			t.check(far_hut.is_its_guard_warning() and not near_hut.is_its_guard_warning(),
					"(tap) under the same view, the guard across the road raises his")
		_free_street_door_rig(rig)

## **The man who warned her is the man who comes** (review 4 of PR #781). She crosses under the
## raised boom in the near lane, so the guard at the hut across the road raises his hand; through
## the warning she walks on across the street to the far lane, still past the line, which makes the
## other hut the farther one by then. Once the warning has run, the `door_guard` steps out of the
## hut whose guard warned her (`CheckpointController._crossing_hut`), not out of the one now
## farther away.
func _test_the_guard_who_warned_is_the_guard_who_comes(t: TestRunner) -> void:
	var rig := _street_door_rig(t)
	var city: City = rig["city"]
	var gate: EventInstance = rig["gate"]
	var huts: Array[EventInstance] = []
	huts.assign(rig["huts"])
	if not gate or huts.size() != 2:
		_free_street_door_rig(rig)
		return
	var axis := gate.facing_now()
	var across := Vector2(-axis.y, axis.x)
	(rig["state"] as GateState).set_boom_up(true)
	var lane := gate.global_position + across * 16.0
	var near_hut := huts[0] if huts[0].global_position.distance_to(lane) \
			< huts[1].global_position.distance_to(lane) else huts[1]
	var far_hut := huts[1] if near_hut == huts[0] else huts[0]
	await _step_her_to(t, rig, lane - axis * 20.0)
	await _step_her_to(t, rig, lane + axis * 20.0)
	await _stand_for(t, rig, 0.5)
	t.check(far_hut.is_its_guard_warning() and not near_hut.is_its_guard_warning(),
			"crossing in the near lane, the guard across the road raises his hand")
	var far_lane := gate.global_position - across * 8.0 + axis * 20.0
	await _step_her_to(t, rig, far_lane)
	t.check(far_lane.distance_to(near_hut.global_position)
			> far_lane.distance_to(far_hut.global_position),
			"walked on to the far lane, the hut that warned her is now the nearer one")
	# Until the guard is set on her, so that he is read where he steps out, before his first step.
	await _ticks_until(t,
			func() -> bool: return _door_guard_after_her(RunCity.events(city)) != null,
			int(ceil(Shipped.rows().charger_timing().warning() * 2.0 / STEP)))
	var guard := _door_guard_after_her(RunCity.events(city))
	t.check(guard != null and guard.global_position.distance_to(far_hut.global_position)
			<= far_hut.row().obstructs_within() + 0.5,
			"once the warning has run, the guard steps out of the hut that warned her (%s)"
			% ("%.1fpx from it, %.1fpx from the other" % [
					guard.global_position.distance_to(far_hut.global_position),
					guard.global_position.distance_to(near_hut.global_position)]
			if guard else "nobody came"))
	_free_street_door_rig(rig)

## **The answer to a crossing, walked at the door's own geometry**, a street door's and an alley
## door's. Once she has crossed, `ChargerTiming.warning()` runs (the hand across the road, or the
## post's, raised) and then the guard steps out of that hut or post and charges at once; going back
## within it is the answer that brings nobody (`_test_walking_under_the_boom_sets_a_guard_on_her`).
## Staying across, what she does through the warning decides it: walking on is caught, standing is
## caught, and going on at a run — on along the street, or away across it — escapes, and he gives up
## rather than tailing her. From a street door's far hut he steps out 32px along the street from its
## centre, 80px across from the near lane she crossed in; from an alley's post, 32px along, 16px to
## 48px across.
func _test_the_guard_leaves_room_to_answer(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("door_guard")
	t.check(def != null and def.pursues() and def.ends_the_day() and def.starts_by(PursuitSpec.Start.CHARGES_AT_ONCE),
			"door_guard is a lethal pursuer that charges at once once the crossing's warning has run")
	if not def:
		return
	var lines: Array[String] = []
	for guard_at: Vector2 in [Vector2(32.0, 80.0), Vector2(32.0, 16.0), Vector2(32.0, 48.0)]:
		var her_at := Vector2(1.0, 0.0)
		var where := "from %s" % guard_at
		var walked := _guard_rig(def, guard_at, her_at, Vector2.RIGHT, Tuning.WALK_SPEED, 0.0,
				Shipped.rows().charger_timing().warning())
		t.check(walked["caught"], "%s: walking on along the street is caught (at %.2fs)"
				% [where, walked["ended_at"]])
		var stood := _guard_rig(def, guard_at, her_at, Vector2.RIGHT, 0.0, 0.0,
				Shipped.rows().charger_timing().warning())
		t.check(stood["caught"], "%s: and so is standing there (at %.2fs)" % [where, stood["ended_at"]])
		for heading: Vector2 in [Vector2.RIGHT, Vector2(1.0, -1.0).normalized(), Vector2.UP]:
			var ran := _guard_rig(def, guard_at, her_at, heading, Tuning.RUN_SPEED, 0.0,
					Shipped.rows().charger_timing().warning())
			t.check(not ran["caught"] and ran["gave_up"],
					"%s: going on at a run toward %s outpaces him and he gives up (%.1fs)"
					% [where, heading, ran["ended_at"]])
		lines.append("%s: walking on caught at %.2fs, standing at %.2fs" % [where,
				walked["ended_at"], stood["ended_at"]])
	print("[test_checkpoints] door_guard after the %.1fs crossing warning: %s"
			% [Shipped.rows().charger_timing().warning(), "; ".join(lines)])

## Walks her from `her_at` along `heading`, walking until `reaction` seconds and at `speed`
## (accelerating as she really does) after it, against a `door_guard` set off at `guard_at` once
## `head_start` seconds have passed (the crossing's warning, with nobody in the world yet).
func _guard_rig(def: EventDef, guard_at: Vector2, her_at: Vector2, heading: Vector2,
		speed: float, reaction: float, head_start := 0.0) -> Dictionary:
	var her := her_at
	var moving := minf(speed, Tuning.WALK_SPEED)
	var elapsed := 0.0
	while elapsed < head_start:
		var early := speed if elapsed >= reaction else minf(speed, Tuning.WALK_SPEED)
		moving = move_toward(moving, early, Tuning.ACCELERATION * STEP)
		her += heading * moving * STEP
		elapsed += STEP
	var guard_where := WhereSheIs.nowhere()
	var guard := EventInstance.new()
	guard.setup(def, guard_at, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(guard_where))
	var result := {"caught": false, "gave_up": false, "lethal_in_notice": false, "ended_at": INF}
	while elapsed < 12.0 + head_start and not guard.is_gone() and not guard.is_on_its_way_out():
		var wanted := speed if elapsed >= reaction else minf(speed, Tuning.WALK_SPEED)
		moving = move_toward(moving, wanted, Tuning.ACCELERATION * STEP)
		her += heading * moving * STEP
		guard_where.tell(her, Vector2.INF, null, moving > Tuning.WALK_SPEED)
		guard.step(STEP)
		elapsed += STEP
		if guard.is_lethal_at(her):
			result["caught"] = true
			result["lethal_in_notice"] = elapsed < def.telegraphs_for()
			break
	result["gave_up"] = guard.has_given_up()
	result["ended_at"] = elapsed
	guard.free()
	return result

# ---------------------------------------------------------- a hold ends the chase ---
# *(2026-09-24, the player, on whether a checkpoint hut's hold should end the door guard's chase:
# "we can try b. if she voluntarily goes to a hut the whole pursuit has been accomplished".)*
# `CheckpointController._end_the_guard_for_a_hold()` is the code; the design is `docs/EVENTS.md`,
# "Checkpoints".

## The `door_guard` a walked crossing set on her last, among the manager's instances, or null while
## none stands in the world.
static func _door_guard_after_her(manager: EventManager) -> EventInstance:
	var found: EventInstance = null
	for instance in manager.instances():
		if instance.row_id() == "door_guard":
			found = instance
	return found

## A `_door_rig()` (two huts and a gate on an east-west street) with a `door_guard` already after
## her, set on her the way the game sets him: she walks across the gate's line in the southern lane
## and stays across while the crossing's warning runs (`ChargerTiming.warning()`), and
## the guard steps out of the northern hut, `doors[0]`, the one across the road, on the east side
## she crossed to — the shape every test below starts from.
func _guard_after_her_rig(t: TestRunner) -> Dictionary:
	var rig := _door_rig(t)
	var doors: Array[EventInstance] = []
	doors.assign(rig["doors"])
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var axis := doors[0].facing_now()
	var lane := doors[1].global_position + Vector2(-axis.y, axis.x) * 16.0
	stroller.teleport_to(lane - axis * 20.0)
	await _ticks(t, 1)
	stroller.global_position = lane + axis * 20.0
	await _ticks(t, int(ceil(Shipped.rows().charger_timing().warning() / STEP)) + 2)
	var guard := _door_guard_after_her(manager)
	assert(guard != null, "the crossing's guard is in the world")
	rig["doors"] = doors
	rig["guard"] = guard
	return rig

func _free_guard_after_her_rig(rig: Dictionary) -> void:
	(rig["guard"] as EventInstance).free()
	_free_door_rig(rig)

## **The moment a hut starts holding her, a `door_guard` chasing her gives up — no catch can land
## during the hold or after it.** She walks up to the far hut, never the one he stepped out of, and
## his chase ends exactly as it does when she outruns him.
func _test_a_huts_hold_ends_the_door_guards_chase(t: TestRunner) -> void:
	var rig := await _guard_after_her_rig(t)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var doors: Array[EventInstance] = rig["doors"]
	var guard: EventInstance = rig["guard"]
	var far_hut := doors[2]

	stroller.global_position = guard.global_position + Vector2(2000.0, 0.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not guard.has_given_up() and not guard.is_on_its_way_out(), "he is after her before she reaches a hut")

	var axis := far_hut.facing_now()
	stroller.global_position = far_hut.global_position + axis * 40.0 + Vector2(0.0, 16.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(far_hut.is_chatting(), "walking up to the far hut starts its own inspection")
	t.check(guard.has_given_up() and (guard.is_gone() or guard.is_on_its_way_out()),
			"and the door_guard gives up exactly as he does when she outruns him")
	t.check(not guard.is_lethal_at(stroller.global_position),
			"a give-up is the state a catch cannot land from, during the hold or after it")

	_free_guard_after_her_rig(rig)

## **His own hut counts too.** "Any hut counts, the one he came out of included" — walking back into
## the hut he stepped out of is still a voluntary inspection, so it ends his chase the same way.
func _test_a_hold_at_the_guards_own_hut_ends_it_too(t: TestRunner) -> void:
	var rig := await _guard_after_her_rig(t)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var doors: Array[EventInstance] = rig["doors"]
	var guard: EventInstance = rig["guard"]
	var own_hut := doors[0]

	stroller.global_position = guard.global_position + Vector2(2000.0, 0.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not guard.has_given_up(), "he is after her before the hold starts")

	var axis := own_hut.facing_now()
	stroller.global_position = own_hut.global_position - axis * 40.0 + Vector2(0.0, 16.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(own_hut.is_chatting(), "walking back into his own hut still starts a hold")
	t.check(guard.has_given_up() and (guard.is_gone() or guard.is_on_its_way_out()),
			"and gives him up too, the same as any other hut")

	_free_guard_after_her_rig(rig)

## **The roadblock's hunting guard is never `_guard_after_her`, so a hold never reaches it** — it
## keeps chasing through a hut's hold exactly as it does today. (The escape's `masked_pursuer`
## follows a fixed path rather than `EventPursuit` and never carries a `PursuitSpec`,
## so it has no give-up state to reach in the first place.)
func _test_a_hold_does_not_end_the_roadblock_guard(t: TestRunner) -> void:
	var rig := await _guard_after_her_rig(t)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var doors: Array[EventInstance] = rig["doors"]
	var far_hut := doors[2]

	var hot := Shipped.rows().heated(Shipped.rows().by_id("roadblock"),
			EventDef.HEAT_HUNTS_LEVEL)
	t.check(hot.pursues() and hot.ends_the_day(), "the heated roadblock hunts like any other pursuer")
	var axis := far_hut.facing_now()
	var road_guard := manager.spawn_extra(hot, far_hut.global_position + axis * 200.0)

	stroller.global_position = road_guard.global_position + Vector2(0.0, 2000.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not road_guard.has_given_up() and not road_guard.is_on_its_way_out(), "he is hunting her already")

	stroller.global_position = far_hut.global_position + axis * 40.0 + Vector2(0.0, 16.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(far_hut.is_chatting(), "the hold starts as it does for the door_guard")
	t.check(not road_guard.has_given_up() and not road_guard.is_on_its_way_out(),
			"but the roadblock's own hunting guard is untouched — he is not _guard_after_her")

	_free_guard_after_her_rig(rig)

## **A hut is not a hiding place from the robber a done task sends.** *(2026-10-04, the player, on
## going back through the hut when the robber comes: "you shouldn't try to cheat it by going back in
## the hut -- that should be fatal by the robber".)* A hut's hold ends only the door's own guard
## (`CheckpointController._end_the_guard_for_a_hold()`); the `robber_giving_chase` sent after
## her once she is let through day 9's door is never that guard, so stepping back into a hut
## with him 200px behind her starts the hold, and he keeps coming and catches her while she is held.
func _test_a_huts_hold_does_not_end_the_robbers_chase(t: TestRunner) -> void:
	var rig := _door_rig(t)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var doors: Array[EventInstance] = []
	doors.assign(rig["doors"])
	var hut := doors[0]
	var axis := hut.facing_now()
	var her := hut.global_position - axis * 40.0 + Vector2(0.0, 16.0)
	var robber := manager.spawn_extra(Shipped.rows().by_id("robber_giving_chase"),
			her - axis * 200.0)

	stroller.global_position = her
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(hut.is_chatting(), "stepping back into the hut starts its hold")
	t.check(not robber.has_given_up() and not robber.is_gone() and not robber.is_on_its_way_out(),
			"and the robber after her does not give up for it")
	var caught_while_held := false
	var ticks := 0
	while ticks < PhysicsTicks.ticks_for(EventCatalogue.CHECKPOINT_DETAIN_SECONDS) \
			and hut.is_chatting():
		await PhysicsTicks.pass_ticks(t, 1)
		ticks += 1
		if robber.is_lethal_at(stroller.global_position):
			caught_while_held = true
			break
	t.check(caught_while_held and not robber.has_given_up(),
			"he reaches her inside the hut and catches her while she is held (%d ticks into the hold)"
			% ticks)

	_free_door_rig(rig)

## **No hold, no give-up: he still catches her exactly as before.** Regression for
## `_end_the_guard_for_a_hold()` — it fires only from a hold that has actually started, so a chase
## nowhere near a hut catches her as it always did, `CheckpointController.check_detentions()`
## running every frame beside it and finding nothing to hold her for.
func _test_a_chase_with_no_hold_still_catches(t: TestRunner) -> void:
	var rig := await _guard_after_her_rig(t)
	var manager: EventManager = rig["manager"]
	var stroller: Stroller = rig["stroller"]
	var guard: EventInstance = rig["guard"]

	# Far from every hut's own `detain_distance()`, so `CheckpointController.check_detentions()`
	# never starts a hold while his notice runs out.
	guard.global_position = Vector2(9000.0, 9000.0)
	stroller.global_position = guard.global_position + Vector2(250.0, 0.0)
	var caught := false
	for i in PhysicsTicks.ticks_for(6.0):
		await PhysicsTicks.pass_ticks(t, 1)
		if guard.is_lethal_at(stroller.global_position):
			caught = true
			break
	t.check(caught and not guard.has_given_up(),
			"standing near him with no hold anywhere near catches her exactly as before")

	_free_guard_after_her_rig(rig)
