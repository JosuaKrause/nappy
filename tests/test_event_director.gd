extends RefCounted
## `EventDirector`'s siting of the rows it sends ahead of her (`EventDef.is_sent_ahead()`; inbox
## #1460 in silky-lemur): the dog walker down her own sidewalk toward her, the patrol down the
## carriageway lane that drives toward her, and the convoy in the lane beside her coming toward
## her, its first leg running past her and on by the way on's leg, on a street running
## north-south and on one running east-west, or, where that lane has no room, down the crossing
## street at the next box ahead of her, and for her standing in a junction box; a car's first leg
## sent only where the day's way on says a car may drive it and go on from its end; a sent row
## refused, and asked again, where its first leg starts within `EventScheduler.EVENT_SPACING_ANY`
## of a placed plan or runs through a field a plan keeps clear; and a marble of her route sent ahead of her that has no
## room, which waits for room and lets the marbles behind it through (calm-pelican-6); and its
## looks at what her walk lays (`site_what_is_on_her_way()`), handed a stand-in for the day's
## siting (`FakeWalkSiting`): a look asks each plan owed once, between one `begin_look()` and
## one `end_look()`, no oftener than once a walking second; a placed plan behind her for three
## walking seconds is asked again and one that has been in the world never; the next crew waits
## while one is laid and not yet real; and a place a rig puts on her route (`rig_her_route()`)
## is handed to her walk when its marble is drawn and not before, laid by
## `WalkSiting.lay_just_ahead()` where the rig asked for that and by `lay_ahead()` where it did
## not, joins the day's plan as a place from her route (`is_from_her_route()`), and is not
## rigged under `--force`; and the route a scene rigs (`start_recipe_route()`): it is owed the
## count the scene says, and the marbles it puts in the bag first are drawn first; and, on day 1
## handed a tutorial route (`use_tutorial_route()`, a fake whose answers the test sets), only
## lesson (3)'s dog walker is sent on the route before the park, the second dog walker first after
## it, and an ordinary day 1 is not held; and the schoolchildren are a row of her route's bag on days
## 2 to 7 and on no other; and the street chase is rigged into her route's bag on day 3, behind day
## 3's lesson, and on no other day, nor under `--force`; and lesson (3)'s send going to the park, which asks
## what a further leg is asked (the doors and the fields a plan keeps clear, not the start's spacing from a
## placed plan, so a plan standing beside the place he is created at does not send him late), where walking home
## it asks what every sent row is asked, and whose row stops to look at the pram where the walk home's does not.
## That he is never created inside a solid is held here by two cases of the send: the search for his start skips ground
## a solid body shuts (the siting's open-to-it rule, so his first point is never on a shut tile), and the route he is
## handed is cut by `Navigator.trim()` before a solid on his way (the case that fails with the untrimmed path).
## `Navigator.trim()`'s own cut of a route starting inside a building is `tests/test_world_passability.gd`'s.
##
## The patrol, the convoy and the van are sited on a second and a third lattice as well (`_on_the_lattice()`): streets
## seven tiles wide up the screen and six across it, and the reverse, where the street she is on is not the other
## direction's width.
##
## On a hand-drawn map, one street running the whole length of the map (`_street()`, north-south or
## the same map turned; `_crossroads()` adds a street crossing it at the box ahead of her), with
## plans made by hand: plans and rows are data, built as they are, and the director is handed the
## map alone and moves by the map's navigator, as `tests/test_world_passability.gd` hands it. It is handed a fake way on (`FakeWayOn`), whose
## answers the test sets: on one street no stretch is a through road, and whether a car may drive a
## leg and go on from it is `WayOn`'s own suite's, `tests/test_way_on.gd`. Each siting check owes its row through `force()` (the
## `--force` flag, which `start_day()` takes up and which forces a sent row as the director sends
## it), so a check sees the siting of the one row it asks about; the waiting check rigs her route's
## bag instead, since a forced row is not a marble.

const TILE := Tuning.TILE_SIZE
## The map's length in tiles: six of the lattice's periods, so a street with junction boxes at
## every period's start either side of her.
const LENGTH := 84
## Her row on the street running north-south, on its east sidewalk between two junction boxes
## (`_on_her_sidewalk()`). On the street running east-west, her column, on its south sidewalk (`_her()`).
const HER_ROW := 36
## The day the rows are owed on: one the convoy comes on.
const DAY := 13

## The lattice the cases of one pass stand on (`_on_the_lattice()`), square tiles (`Lattices.square_tiles()`) where none
## is set, since the cases work out their places in tiles of `TILE` px. A class of its own, so that the ways on below
## ask it as the cases do. The rows are the catalogue's fitted to square tiles (`Shipped.square_tile_rows()`).
class _InUse:
	static var chosen: StreetLattice = null

	static func lattice() -> StreetLattice:
		return chosen if chosen else Lattices.square_tiles()

## **A way on whose answers the test sets** (`WayOn`): whether a car may drive a leg
## (`driven()`, the leg as it is handed in or none) and whether it has a next leg from where it stands (`next_leg()`), recording
## what it was asked and the day's rule it was told (`use_the_days_rule()`).
class FakeWayOn extends WayOn:
	var drives := true
	var goes_on := true
	var turns := false
	var asked_to_drive: Array[PackedVector2Array] = []
	var asked_on_from: Array[Array] = []
	var told_rule := Callable()

	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.use_the_days_rule.
	func use_the_days_rule(may_take: Callable) -> void:
		told_rule = may_take

	## Overrides WayOn.driven.
	func driven(_row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
		asked_to_drive.append(path)
		return path if drives else PackedVector2Array()

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, at: Vector2, heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		asked_on_from.append([at, heading])
		return PackedVector2Array([at, at + heading * TILE]) if goes_on else PackedVector2Array()

	## Overrides WayOn.leg_out_by.
	func leg_out_by(_row: EventDef, at: Vector2, heading: Vector2, out: Vector2,
			_her: Vector2) -> PackedVector2Array:
		if not goes_on or not turns:
			return PackedVector2Array()
		return PackedVector2Array([at, at + heading * TILE, at + heading * TILE + out * TILE])

func run(t: TestRunner) -> void:
	_test_the_dog_walker_comes_down_her_sidewalk_toward_her(t)
	_on_the_lattice(t, Lattices.seven_up_six_across(8, 2), true)
	_on_the_lattice(t, Lattices.of(8, 2, 3, 2), false)
	for vertical: bool in [true, false]:
		_test_the_patrol_comes_down_the_lane_that_drives_toward_her(t, vertical)
		_test_the_convoy_comes_in_the_lane_beside_her_toward_her(t, vertical)
		_test_the_van_comes_in_the_lane_beside_her_toward_her(t, vertical)
	_test_a_convoy_is_sited_only_where_the_ground_holds_while_its_badge_is_up(t)
	_test_a_cyclist_is_sited_only_where_a_route_holds_wherever_she_may_stand_under_his_badge(t)
	_test_a_cyclist_is_not_sited_where_turning_into_a_side_street_leaves_no_place(t)
	_test_a_cyclist_asked_again_is_answered_as_one_asked_for_the_first_time(t)
	_test_a_sited_cyclist_comes_wherever_in_its_tile_she_stands(t)
	_test_a_cyclist_is_sited_with_the_sidewalk_over_the_road_shut(t)
	_test_a_cyclist_is_not_sited_where_she_walks_him_into_a_doors_ground(t)
	_test_the_convoys_leg_crosses_the_box_behind_her_from_short_of_it(t)
	_test_the_convoy_sets_off_further_up_its_lane_where_its_place_cannot_be_driven(t)
	_test_the_convoy_comes_down_the_crossing_street_where_her_lane_has_no_room(t)
	_test_the_convoy_turns_round_the_corner_toward_her(t)
	_test_the_convoy_never_comes_down_the_crossing_street_behind_her(t)
	_test_a_crossing_convoy_holds_while_she_crosses_her_street_under_its_badge(t)
	_test_the_convoy_comes_for_her_standing_in_a_box(t)
	_test_a_car_is_sent_only_on_a_leg_it_may_drive_and_go_on_from(t)
	_test_a_sent_row_keeps_out_of_a_field_kept_clear(t)
	_test_a_further_leg_keeps_out_of_a_field_kept_clear_and_a_doors_ground(t)
	_test_a_sent_row_starts_clear_of_a_placed_plan(t)
	_test_a_van_starts_clear_of_a_placed_plan(t)
	_test_the_escapes_van_is_the_one_that_comes_for_her_at_every_run_heat(t)
	_test_vans_that_share_their_errands_are_drawn_one_per_run(t)
	_test_which_of_a_pair_comes_for_her_is_drawn(t)
	_test_the_two_kinds_of_van_differ_only_in_their_errand(t)
	_test_below_the_hunting_heat_every_van_takes_a_passer_by(t)
	_test_every_van_of_the_escape_comes_for_her(t)
	_test_a_sent_row_with_no_room_lets_the_next_marbles_through(t)
	_test_a_look_asks_each_owed_plan_once_between_one_begin_and_one_end(t)
	_test_a_walk_up_the_screen_runs_the_clocks_at_the_least_share_of_speeds(t)
	_test_a_placed_plan_behind_her_is_asked_again_and_one_that_was_live_never(t)
	_test_the_next_crew_waits_while_one_is_laid_and_not_yet_real(t)
	_test_a_place_rigged_just_ahead_is_handed_over_with_its_marble_and_laid_just_ahead(t)
	_test_a_place_rigged_without_the_setting_is_laid_past_the_band(t)
	_test_nothing_is_rigged_under_force(t)
	_test_the_copy_on_her_route_shares_its_rows_body(t)
	_test_the_row_her_route_would_have_is_the_row_the_rigging_keeps(t)
	_test_a_rigged_route_is_owed_its_count_and_pre_bag(t)
	_test_a_walk_that_sends_its_own_trucks_is_owed_the_ones_its_plan_left_unplaced(t)
	_test_a_walk_lets_the_share_of_the_wait_it_names_pass_between_handouts(t)
	_test_a_walk_that_sends_nothing_has_nothing_to_hand_out(t)
	_test_on_the_tutorial_route_only_lesson_threes_dog_walker_comes(t)
	_test_what_the_route_will_send_is_said_before_and_changes_nothing_of_it(t)
	_test_the_hold_reaches_ground_that_touches_the_park_until_she_has_stood_in_it(t)
	_test_after_the_park_the_second_dog_walker_comes_first(t)
	_test_coming_to_lesson_three_the_dog_walker_comes_from_the_streets_far_end(t)
	_test_part_of_the_street_in_view_the_dog_walker_is_created_at_the_edge_of_it(t)
	_test_his_drawing_in_her_view_at_the_far_end_does_not_hold_him_back(t)
	_test_a_runner_does_not_hold_him_back_either(t)
	_test_a_step_toward_the_wall_at_the_mark_does_not_hold_him_back(t)
	_test_the_edge_of_her_view_is_found_to_the_step(t)
	_test_a_route_with_no_corner_past_the_far_end_sends_him_from_the_far_end(t)
	_test_ground_that_stops_the_run_does_not_skip_the_reach(t)
	_test_walking_home_the_dog_walker_is_sent_from_the_far_end_at_the_plain_reach(t)
	_test_going_to_the_park_a_plan_beside_the_place_he_is_created_at_does_not_hold_him_back(t)
	_test_walking_home_the_same_plan_still_holds_him_back(t)
	_test_going_to_the_park_a_field_kept_clear_across_his_way_still_refuses_him(t)
	_test_going_to_the_park_he_is_not_created_on_a_tile_a_solid_body_shuts(t)
	_test_going_to_the_park_his_route_stops_short_of_a_solid_body_on_his_way(t)
	_test_going_to_the_park_the_dog_walker_handed_out_stops_to_look_and_walking_home_he_does_not(t)
	_test_going_to_the_park_the_dog_walker_waits_for_seven_tiles_short_of_the_stalls_street_end(t)
	_test_an_ordinary_day_one_is_not_held(t)
	_test_a_route_with_nothing_rigged_hands_out_nothing_before_the_park(t)
	_test_the_schoolchildren_are_in_her_routes_bag_from_day_2_to_7(t)
	_test_the_street_chase_is_rigged_on_day_3_alone(t)
	_test_on_day_3_nothing_owed_as_itself_comes_between_the_lesson_and_the_chases_bag(t)
	_test_a_sparse_day_3_is_no_denser_for_the_chase(t)

## **The convoy, the patrol and the van sited on streets that are not alike**, each case on the one lattice, where the
## street she is on is the one the siting asks for: the streets up the screen seven tiles wide and across it six, her on
## the one running north-south and the crossing street at the box ahead of her (`_crossroads()`), and the other way round
## with her on the street running east-west, where the lane, the box and the corridor are those of her street and not of
## the other direction. She stands on the street's outermost sidewalk tile, which a street the other direction's width does
## not hold.
func _on_the_lattice(t: TestRunner, lattice: StreetLattice, vertical: bool) -> void:
	_InUse.chosen = lattice
	_test_the_patrol_comes_down_the_lane_that_drives_toward_her(t, vertical)
	_test_the_convoy_comes_in_the_lane_beside_her_toward_her(t, vertical)
	_test_the_van_comes_in_the_lane_beside_her_toward_her(t, vertical)
	if vertical:
		_test_the_convoy_comes_down_the_crossing_street_where_her_lane_has_no_room(t)
		_test_the_convoy_turns_round_the_corner_toward_her(t)
		_test_the_convoy_never_comes_down_the_crossing_street_behind_her(t)
		_test_a_crossing_convoy_holds_while_she_crosses_her_street_under_its_badge(t)
		_test_the_convoy_comes_for_her_standing_in_a_box(t)
		_test_the_convoys_leg_crosses_the_box_behind_her_from_short_of_it(t)
		_test_the_convoy_sets_off_further_up_its_lane_where_its_place_cannot_be_driven(t)
	_InUse.chosen = null

## One street a period wide running north-south: its west sidewalk, its carriageway and its east
## sidewalk (`StreetSection.offset_at()` 0 to 5), and building east of it. Turned where `vertical`
## is false: the same street running east-west, its north sidewalk, carriageway and south sidewalk.
static func _street(vertical := true) -> CityMap:
	var period := _InUse.lattice().streets(vertical).period()
	var map := CityMap.new(_InUse.lattice(), Vector2i(period, LENGTH) if vertical else Vector2i(LENGTH, period))
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i.ZERO, LENGTH, vertical)
	return map

## The tile at `row` along the sidewalk she walks, the outermost tile, against the building: the east sidewalk of the
## street running north-south, and the same turned (`_turned()`) on the one running east-west.
static func _on_her_sidewalk(row: int, vertical := true) -> Vector2i:
	return Vector2i(_InUse.lattice().streets(vertical).width() - 1, row)

static func _her(vertical := true) -> Vector2:
	return _turned(_on_her_sidewalk(HER_ROW, vertical), vertical)

## The middle of `tile` of the street running north-south, or of the same tile turned onto the
## street running east-west.
static func _turned(tile: Vector2i, vertical: bool) -> Vector2:
	var turned := tile if vertical else Vector2i(tile.y, tile.x)
	return (Vector2(turned) + Vector2(0.5, 0.5)) * TILE

## The way along the street she walks: north on the street running north-south, west on the one
## running east-west.
static func _walking(vertical := true) -> Vector2:
	return Vector2.UP if vertical else Vector2.LEFT

## A director over `map` owing `row` and nothing else, its day started over `plans` on a stream of
## `seed_value`, handed `way_on` (a fake that lets every leg go on unless one is handed).
static func _director(map: CityMap, row: String, plans: Array[EventPlan],
		seed_value := 1, way_on: WayOn = null) -> EventDirector:
	var director := EventDirector.new(Shipped.square_tile_rows(), map)
	director.use_way_on(way_on if way_on else FakeWayOn.new())
	director.force(row, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	director.start_day(DAY, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	return director

## What the director hands out once its wait has passed, with her at her tile walking along the
## street (`_walking()`).
static func _due(director: EventDirector, vertical := true) -> Array:
	return _due_at(director, _her(vertical), vertical)

## The same with her at `her`.
static func _due_at(director: EventDirector, her: Vector2, vertical := true) -> Array:
	return director.due(10.0, her, _walking(vertical) * Tuning.WALK_SPEED)

## How far `point` lies along the street from her, the way she walks.
static func _ahead_of_her(point: Vector2, vertical := true) -> float:
	return (point - _her(vertical)).dot(_walking(vertical))

static func _no_plans() -> Array[EventPlan]:
	var none: Array[EventPlan] = []
	return none

## The dog walker is sent as the loose dog is: created at once (no warning first) just out of sight
## down her own sidewalk, walking toward her and past her.
func _test_the_dog_walker_comes_down_her_sidewalk_toward_her(t: TestRunner) -> void:
	var map := _street()
	var due := _due(_director(map, "dog_walker", _no_plans()))
	t.check(due.size() >= 2, "the dog walker is handed out (%d)" % due.size())
	if due.size() < 2:
		return
	var def := due[0] as EventDef
	var path := due[1] as PackedVector2Array
	t.check(def.id() == "dog_walker" and def.comes_down_her_line() and not def.warns_before_it_exists(),
			"as the copy sent down her line, created at once with no warning first")
	t.check(map.tile_at(map.world_to_tile(path[0])) == GameEnums.TileType.SIDEWALK
			and path[0].y < _her().y - Tuning.VIEW_HALF_EXTENT.y,
			"it starts on a sidewalk ahead of her, out of her sight (%v)" % path[0])
	t.check(path[path.size() - 1].y > _her().y,
			"and walks toward her and past her (%v)" % path[path.size() - 1])

## The patrol is sent down the carriageway lane that drives toward her, never from behind her: its
## route runs from up the road ahead of her, out of sight, past her, in the lane driving toward her.
func _test_the_patrol_comes_down_the_lane_that_drives_toward_her(t: TestRunner,
		vertical: bool) -> void:
	var map := _street(vertical)
	var toward_her := -_walking(vertical)
	var lane := CrowdLanes.lane_centre(_InUse.lattice().streets(vertical), 0, CrowdLanes.road_lane(_InUse.lattice().streets(vertical),
			toward_her.y if vertical else toward_her.x))
	var half := Tuning.VIEW_HALF_EXTENT.y if vertical else Tuning.VIEW_HALF_EXTENT.x
	var sited := 0
	var toward := 0
	for seed_value in range(1, 9):
		var due := _due(_director(map, "police_patrol", _no_plans(), seed_value),
				vertical)
		if due.size() < 2:
			continue
		sited += 1
		var path := due[1] as PackedVector2Array
		var across := path[0].x if vertical else path[0].y
		if _ahead_of_her(path[0], vertical) > half \
				and _ahead_of_her(path[path.size() - 1], vertical) < 0.0 \
				and is_equal_approx(across, lane):
			toward += 1
	t.check(sited > 0 and toward == sited,
			"on a street running %s, every patrol sent comes down the lane driving toward her from "
			% ("north-south" if vertical else "east-west")
			+ "out of sight up the road (%d of %d)" % [toward, sited])

## The convoy is warned of first in the lane beside her: its place is up the road out of sight,
## level with the lane its way drives in; its first leg runs down the lane to the point level with
## her and on by the way on's leg from there (`WayOn.next_leg()`, which carries it through the next
## junction box); and over the director's streams it always comes toward her, never from behind
## ("just ahead of the player", inbox #1460 in silky-lemur).
func _test_the_convoy_comes_in_the_lane_beside_her_toward_her(t: TestRunner,
		vertical: bool) -> void:
	var map := _street(vertical)
	var half := Tuning.VIEW_HALF_EXTENT.y if vertical else Tuning.VIEW_HALF_EXTENT.x
	var name := "north-south" if vertical else "east-west"
	var with_her := 0
	var at_her := 0
	var wrong: Array[String] = []
	for seed_value in range(1, 13):
		var due := _due(_director(map, "military_convoy", _no_plans(), seed_value),
				vertical)
		if due.size() < 2:
			wrong.append("seed %d: none sited" % seed_value)
			continue
		var def := due[0] as EventDef
		var path := due[1] as PackedVector2Array
		var last := path[path.size() - 1]
		var going := (last - path[0]).normalized()
		var lane := CrowdLanes.lane_centre(_InUse.lattice().streets(vertical), 0, CrowdLanes.road_lane(_InUse.lattice().streets(vertical),
				going.y if vertical else going.x))
		var across := path[0].x if vertical else path[0].y
		var up_the_road := (path[0] - _her(vertical)).dot(going)
		var past_her := (last - _her(vertical)).dot(going)
		var level := Vector2(path[0].x, _her(vertical).y) if vertical \
				else Vector2(_her(vertical).x, path[0].y)
		var fine := def.is_warned_in_its_lane() and def.warns_before_it_exists() \
				and is_equal_approx(across, lane) and up_the_road < -half and past_her > 0.0 \
				and path.size() == 3 and path[1].is_equal_approx(level) \
				and last.is_equal_approx(level + going * TILE)
		if not fine:
			wrong.append("seed %d: %s" % [seed_value, path])
		if going.dot(_walking(vertical)) > 0.0:
			with_her += 1
		else:
			at_her += 1
	t.check(wrong.is_empty(), "on a street running %s, every convoy is warned of in its lane up "
			% name + "the road, out of sight, its leg to level with her and on by the way on's leg%s" % (
				"" if wrong.is_empty() else ": " + "; ".join(wrong)))
	t.check(with_her == 0 and at_her > 0,
			"and it comes toward her (%d toward her, %d from behind her)" % [at_her, with_her])

## **The unmarked van is sent as the convoy is**: warned of first in the lane beside her, its place up
## the road out of sight, over the director's streams always on the way toward her and never from
## behind (inbox #2013 in downy-owl: the van drives up and stops for her).
func _test_the_van_comes_in_the_lane_beside_her_toward_her(t: TestRunner, vertical: bool) -> void:
	var map := _street(vertical)
	var half := Tuning.VIEW_HALF_EXTENT.y if vertical else Tuning.VIEW_HALF_EXTENT.x
	var name := "north-south" if vertical else "east-west"
	var with_her := 0
	var at_her := 0
	var wrong: Array[String] = []
	for seed_value in range(1, 13):
		var due := _due(_director(map, "abduction", _no_plans(), seed_value), vertical)
		if due.size() < 2:
			wrong.append("seed %d: none sited" % seed_value)
			continue
		var def := due[0] as EventDef
		var path := due[1] as PackedVector2Array
		var going := (path[path.size() - 1] - path[0]).normalized()
		var lane := CrowdLanes.lane_centre(_InUse.lattice().streets(vertical), 0, CrowdLanes.road_lane(_InUse.lattice().streets(vertical),
				going.y if vertical else going.x))
		var across := path[0].x if vertical else path[0].y
		var up_the_road := (path[0] - _her(vertical)).dot(going)
		if not (def.is_warned_in_its_lane() and def.warns_before_it_exists()
				and is_equal_approx(across, lane) and up_the_road < -half):
			wrong.append("seed %d: %s" % [seed_value, path])
		if going.dot(_walking(vertical)) > 0.0:
			with_her += 1
		else:
			at_her += 1
	t.check(wrong.is_empty(), "on a street running %s, every van is warned of in its lane up the road, "
			% name + "out of sight%s" % ("" if wrong.is_empty() else ": " + "; ".join(wrong)))
	t.check(with_her == 0 and at_her > 0,
			"and comes toward her (%d toward her, %d from behind her)" % [at_her, with_her])

## **A convoy is sited only where it could be created from wherever the camera is once its badge
## has been up** (`EventDirector._holds_while_its_badge_is_up()`): its badge is up alone for
## `warned_for()` and the thing is created just out of sight of the camera then, a place that
## has moved along the road with her, so a start that is ground now and a break in the
## carriageway a second of her running on would take the badge down with nothing behind it. It
## may set off up to `EventDirector.SETS_OFF_BACK` tiles further up its lane than that place. A
## way on that lets a car start only up to a cutoff down the road sites the convoy when the
## cutoff is further than she can run in that time, less those tiles, and refuses it when it is
## nearer.
func _test_a_convoy_is_sited_only_where_the_ground_holds_while_its_badge_is_up(
		t: TestRunner) -> void:
	var map := _street()
	var plain := _due(_director(map, "military_convoy", _no_plans()))
	if plain.size() < 2:
		t.check(false, "the convoy is sited on the plain street")
		return
	var wanted := (plain[1] as PackedVector2Array)[0]
	var def := plain[0] as EventDef
	var reach := PendingWarning.reach_during_the_badge(def)
	var back := float(EventDirector.SETS_OFF_BACK * TILE)
	for margin: float in [-TILE * 0.25, TILE * 0.5]:
		var way := _StartsAboveWayOn.new(wanted.y + reach + margin - back)
		var sited := _due(_director(map, "military_convoy", _no_plans(), 1, way)).size() >= 2
		t.check(sited == (margin > 0.0),
				("with ground to set off from %.0fpx %s than she runs in the badge's time, "
				+ "less the tiles it may set off further up, the convoy is %s")
				% [absf(margin), "further" if margin > 0.0 else "nearer",
				"sited" if margin > 0.0 else "refused"])

## **A cyclist is sited only where a route holds wherever she may stand while his badge is up**
## (`EventDirector._has_a_route_while_its_badge_is_up()`): his badge is up alone for `warned_for()`
## and he is created just out of sight of where she is then, a place that moves with her, so a start
## whose place would be off the map's edge, or where she turned into the crossing street and there is
## no sidewalk down her line, would take the badge down with nothing behind it (minty-dolphin #852).
## Walking north on the street of `_crossroads()` toward its end and its crossing street, from every
## tile of it: where he is sited, every walkable tile whose centre lies within four fifths of the
## badge's reach of her has a place and a route (the oracle is the arrival's own calls over a square
## of tiles, not the guard's flood); the sweep has tiles where he is sited, and tiles where he is
## refused although he would have a route from her own spot, which only the sideways flood refuses.
func _test_a_cyclist_is_sited_only_where_a_route_holds_wherever_she_may_stand_under_his_badge(
		t: TestRunner) -> void:
	var map := _crossroads()
	var navigator := Navigator.new(map)
	var she_walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var sited := 0
	var refused_from_beside := 0
	var without_a_route := 0
	for row in range(2, LENGTH - 2):
		var her := _turned(_on_her_sidewalk(row), true)
		var due := _due_at(_director(map, "cyclist", _no_plans()), her)
		if due.size() < 2:
			var place := PendingWarning.down_her_line(map, Shipped.square_tile_rows().by_id("cyclist"), her,
					Vector2.UP)
			if place != Vector2.INF:
				refused_from_beside += 1
			continue
		sited += 1
		var def := due[0] as EventDef
		var near := int(ceil(PendingWarning.reach_during_the_badge(def) / TILE))
		for dy in range(-near, near + 1):
			for dx in range(-near, near + 1):
				var tile := map.world_to_tile(her) + Vector2i(dx, dy)
				var later := map.tile_to_world(tile)
				if not map.in_bounds(tile) or not map.passable(tile, she_walks) \
						or later.distance_to(her) > PendingWarning.reach_during_the_badge(def) * 0.8:
					continue
				var spot := PendingWarning.down_her_line(map, def, later, Vector2.UP)
				var path := PackedVector2Array()
				if spot != Vector2.INF:
					path = navigator.trim(PendingWarning.route_down_her_line(map, spot, later,
							Vector2.UP), EventInstance.mover_for(def))
				if path.size() < 2:
					without_a_route += 1
	t.check(sited > 0 and refused_from_beside > 0,
			"the streets have tiles where the cyclist is sited (%d) and where he is refused for a place "
			% sited + "she could walk to, not her own (%d)" % refused_from_beside)
	t.check(without_a_route == 0,
			"wherever he is sited, a route holds for every tile she may walk to under his badge (%d without)"
			% without_a_route)

## **A cyclist is not sited where turning into a side street under his badge leaves no place down her
## line** (`EventDirector._has_a_route_while_its_badge_is_up()`): her street runs east, and a side
## street leaves it to the south between buildings. Down the side street the ground east of her is
## building further than the place search reaches sideways (`PendingWarning._lateral_tiles()`), so a
## badge raised while she walks along her street comes down with nothing behind it if she turns
## into the side street under it. Walking east on her south sidewalk past the side street, from every
## tile: where he is sited, every walkable tile within nine tenths of the badge's reach of her has a
## place and a route (the arrival's own calls over a square of tiles, not the guard's selection);
## and the street has tiles where he is refused although a place stands for her own spot, which only
## the ground off her line can cause.
func _test_a_cyclist_is_not_sited_where_turning_into_a_side_street_leaves_no_place(
		t: TestRunner) -> void:
	var map := _side_street()
	var navigator := Navigator.new(map)
	var she_walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var cyclist := Shipped.square_tile_rows().by_id("cyclist")
	var sited := 0
	var refused_beside := 0
	var without_a_route := 0
	for column in range(6, LENGTH - 24):
		var her := (Vector2(column, _side_street_row()) + Vector2(0.5, 0.5)) * TILE
		var director := _director(map, "cyclist", _no_plans())
		var due := director.due(10.0, her, Vector2.RIGHT * Tuning.WALK_SPEED)
		if due.size() < 2:
			if PendingWarning.down_her_line(map, cyclist, her, Vector2.RIGHT) != Vector2.INF:
				refused_beside += 1
			continue
		sited += 1
		var def := due[0] as EventDef
		var reach := PendingWarning.reach_during_the_badge(def) * 0.9
		var near := int(ceil(reach / TILE))
		for dy in range(-near, near + 1):
			for dx in range(-near, near + 1):
				var tile := map.world_to_tile(her) + Vector2i(dx, dy)
				var later := map.tile_to_world(tile)
				if not map.in_bounds(tile) or not map.passable(tile, she_walks) \
						or later.distance_to(her) > reach:
					continue
				var spot := PendingWarning.down_her_line(map, def, later, Vector2.RIGHT)
				var path := PackedVector2Array()
				if spot != Vector2.INF:
					path = navigator.trim(PendingWarning.route_down_her_line(map, spot, later,
							Vector2.RIGHT), EventInstance.mover_for(def))
				if path.size() < 2:
					without_a_route += 1
	t.check(sited > 0 and refused_beside > 0,
			"he is sited on her street (%d) and refused beside the side street though her own spot "
			% sited + "has a place (%d)" % refused_beside)
	t.check(without_a_route == 0,
			"wherever he is sited, a route holds for every tile she may walk to, the side street's "
			+ "included (%d without)" % without_a_route)

## **A cyclist refused where she stood is answered where she stands now as a director asked for the
## first time answers** (`EventDirector._has_a_route_while_its_badge_is_up()` asks first the spot
## that refused him the ask before, which is among this ask's spots only where her tile has moved by
## an even sum of tiles and the spot is still within the badge's reach): one director kept across her
## walk east past the side street, two tiles at a time (the stride that keeps the spots' chessboard
## colour), and a fresh one asked at the same tile with the same heading, agree on every ask. Each tile
## is asked three times, heading east, west and east again: a spot that refused her heading one way
## has a place and a route heading the other, so a kept answer read from the remembered spot (or the
## remembered spot dropped unasked) is answered differently from a fresh ask, the ask at the same
## tile and at the tile two on alike. The walk has tiles where only the heading turns a refusal into
## a siting and tiles where it turns a siting into a refusal. (Only the cyclist reaches the ground
## check: the loose dog's badge is never up, so no other row asks it.)
func _test_a_cyclist_asked_again_is_answered_as_one_asked_for_the_first_time(t: TestRunner) -> void:
	var map := _side_street()
	var kept := _director(map, "cyclist", _no_plans())
	var sited := 0
	var refused := 0
	var turned_the_answer := 0
	var disagreed := 0
	for column in range(6, LENGTH - 24, 2):
		var her := (Vector2(column, _side_street_row()) + Vector2(0.5, 0.5)) * TILE
		var answers: Array[bool] = []
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT]:
			var again := _due_at_heading(_restarted(kept), her, heading).size() >= 2
			var first := _due_at_heading(_director(map, "cyclist", _no_plans()), her, heading).size() >= 2
			if again != first:
				disagreed += 1
			answers.append(first)
			if first:
				sited += 1
			else:
				refused += 1
		if answers[0] != answers[1]:
			turned_the_answer += 1
	t.check(sited > 0 and refused > 0,
			"the walk has asks where he is sited (%d) and asks where he is refused (%d)"
			% [sited, refused])
	t.check(turned_the_answer > 0,
			"the walk has tiles where turning her heading turns the answer round (%d)"
			% turned_the_answer)
	t.check(disagreed == 0,
			"asked again, he is answered as at a first ask on every tile and heading (%d differ)"
			% disagreed)

## **A cyclist who is sited comes, wherever in its tile she stands once his badge has been up**
## (`EventDirector._has_a_route_while_its_badge_is_up()` asks the middles of the tiles): a body the size of the man
## with a leaf blower stands on her sidewalk ahead, so that from the middle of every tile he would be created with
## room before it, and from some places between the middles just behind it. Walking north on `_street()`, from her
## tile and the ones on: where he is sited, from every second pixel she may walk to straight on, back and to the
## road under his badge, the arrival's own calls give a route that brings him as far as her.
func _test_a_sited_cyclist_comes_wherever_in_its_tile_she_stands(t: TestRunner) -> void:
	var map := _street()
	var body := _on_her_sidewalk(HER_ROW - 10)
	map.obstruct_tiles(1, [body])
	var navigator := Navigator.new(map)
	var sited := 0
	var asked := 0
	var never_came := 0
	for row in range(HER_ROW - 6, HER_ROW + 3):
		var her := _turned(_on_her_sidewalk(row), true)
		var due := _due_at(_director(map, "cyclist", _no_plans()), her)
		if due.size() < 2:
			continue
		sited += 1
		var def := due[0] as EventDef
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT]:
			for on in range(0, int(Tuning.WALK_SPEED * def.warned_for()), 2):
				var later := her + way * float(on)
				if not navigator.is_open_way(her, later, Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)):
					break
				asked += 1
				var place := PendingWarning.down_her_line(map, def, later, Vector2.UP, null, her)
				var path := PackedVector2Array()
				if place != Vector2.INF:
					path = navigator.trim(PendingWarning.route_down_her_line(map, place, later, Vector2.UP),
							EventInstance.mover_for(def))
				if path.size() < 2 or path[1].y < later.y:
					never_came += 1
	t.check(sited > 0 and asked > 0, "he is sited with the body ahead (%d tiles, %d places asked)" % [sited, asked])
	t.check(never_came == 0, "and comes as far as her at every one of them (%d without)" % never_came)

## **The sidewalk over the road being shut does not hold him back**, although she could cross to it under his badge:
## he then comes down the one she left, the side of the road being the one she was on when his badge went up
## (`PendingWarning.down_her_line()`). With her own sidewalk shut in the same place he is refused.
func _test_a_cyclist_is_sited_with_the_sidewalk_over_the_road_shut(t: TestRunner) -> void:
	for own: bool in [false, true]:
		var map := _street()
		var hers := _on_her_sidewalk(HER_ROW - 4)
		map.obstruct_tiles(1, [hers if own else Vector2i(0, hers.y), hers + Vector2i.LEFT if own else Vector2i(1, hers.y)])
		var due := _due(_director(map, "cyclist", _no_plans()))
		t.check((due.size() >= 2) != own, "%s sidewalk shut, he is %s" % ["her" if own else "the other",
				"sited" if due.size() >= 2 else "refused"])

## **A cyclist is not sited where her walking on under his badge brings his route into a region door's clear
## ground**, which the arrival refuses as the siting does (`EventDirector.clear_to_send()`): a door stands across
## her street to the north and she walks toward it. From every tile where he is sited, each half tile she walks
## on under his badge leaves his route clear of the door; and there are tiles where he is refused although his
## route from her own spot is clear.
func _test_a_cyclist_is_not_sited_where_she_walks_him_into_a_doors_ground(t: TestRunner) -> void:
	var map := _street()
	var door := EventPlan.new(Shipped.square_tile_rows().by_id("checkpoint_hut"), _turned(_on_her_sidewalk(8), true))
	door.stand_as_a_door()
	var plans: Array[EventPlan] = [door]
	var cyclist := Shipped.square_tile_rows().by_id("cyclist")
	var route_from := func(her: Vector2) -> PackedVector2Array:
		return PendingWarning.route_down_her_line(map,
				PendingWarning.down_her_line(map, cyclist, her, Vector2.UP), her, Vector2.UP)
	var sited := 0
	var refused_ahead_of_it := 0
	var refused_on_arrival := 0
	for row in range(16, 50):
		var her := _turned(_on_her_sidewalk(row), true)
		var director := _director(map, "cyclist", plans)
		if _due_at(director, her).size() < 2:
			refused_ahead_of_it += int(director.clear_to_send(route_from.call(her), cyclist))
			continue
		sited += 1
		for on in range(0, int(Tuning.WALK_SPEED * cyclist.warned_for()), TILE / 2):
			refused_on_arrival += int(not director.clear_to_send(
					route_from.call(her + Vector2.UP * float(on)), cyclist))
	t.check(sited > 0 and refused_ahead_of_it > 0,
			"he is sited on tiles far from the door (%d) and refused on tiles she would walk from into its ground (%d)"
			% [sited, refused_ahead_of_it])
	t.check(refused_on_arrival == 0, "where he is sited no door refuses him as he comes (%d)" % refused_on_arrival)

## `director`'s day started over on the same stream, as the next day's start does it for the one
## director the game keeps: the cyclist owed again, and the spot that refused last kept, since the
## day's start does not reset it, which is what lets this case catch the memory read as an answer.
static func _restarted(director: EventDirector) -> EventDirector:
	director.force("cyclist", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	director.start_day(DAY, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	return director

## What `director` hands out with her at `her` walking along `heading`.
static func _due_at_heading(director: EventDirector, her: Vector2, heading: Vector2) -> Array:
	return director.due(10.0, her, heading * Tuning.WALK_SPEED)

## Her street running east on a square map, and a side street leaving it to the
## south at `SIDE_STREET_COLUMN`, buildings elsewhere.
static func _side_street() -> CityMap:
	var map := CityMap.new(_InUse.lattice(), Vector2i(LENGTH, LENGTH))
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i.ZERO, LENGTH, false)
	Lattices.lay_a_street(map, Vector2i(SIDE_STREET_COLUMN, 0), LENGTH, true)
	return map

## Her tile row on `_side_street()`: the south sidewalk's outer row.
static func _side_street_row() -> int:
	return _InUse.lattice().across().width() - 1

## The side street's first column.
const SIDE_STREET_COLUMN := 30

## **The convoy's leg past her crosses the box behind her from short of it** where the point level
## with her lies in that box or past it (`EventDirector.leg_in_the_lane()`): she may have walked back
## that far while its badge was up, and a walk that turned at that box has nothing straight on past
## it but a sealed street, so the way on is asked for the leg out of that box from just short of it,
## where it may turn, rather than from inside it or past it, where it can only drive straight on.
## With her where she was sited, the leg is asked from the point level with her.
func _test_the_convoys_leg_crosses_the_box_behind_her_from_short_of_it(t: TestRunner) -> void:
	var map := _street()
	var plain := _due(_director(map, "military_convoy", _no_plans()))
	if plain.size() < 2:
		t.check(false, "the convoy is sited on the plain street")
		return
	var def := plain[0] as EventDef
	var place := (plain[1] as PackedVector2Array)[0]
	var entry := float(3 * _InUse.lattice().across().period() * TILE)
	for case: Array in [[HER_ROW, _her().y], [3 * _InUse.lattice().across().period() + 2, entry - 1.0],
			[3 * _InUse.lattice().across().period() + _InUse.lattice().across().width() + 2, entry - 1.0]]:
		var way := FakeWayOn.new()
		var director := _director(map, "military_convoy", _no_plans(), 1, way)
		var her := _turned(_on_her_sidewalk(int(case[0])), true)
		way.asked_on_from.clear()
		var leg := director.leg_in_the_lane(def, place, her, Vector2.DOWN, _her())
		var from: Vector2 = way.asked_on_from[0][0] if not way.asked_on_from.is_empty() \
				else Vector2.INF
		t.check(not leg.is_empty() and from.is_equal_approx(Vector2(place.x, float(case[1]))),
				"with her on tile row %d, the leg out of the box is asked from y %.0f (%s)"
				% [int(case[0]), float(case[1]), from])

## **The convoy sets off further up its lane where its leg from its place cannot be driven**
## (`EventDirector.leg_in_the_lane()`): an explosion's crater at the place, or within a tile of
## it, leaves a truck no room to pull out round it, so its leg starts a tile further up, or two
## (`EventDirector.SETS_OFF_BACK`), still in her street driving at her; with nothing to drive
## from even there, it has no leg.
func _test_the_convoy_sets_off_further_up_its_lane_where_its_place_cannot_be_driven(
		t: TestRunner) -> void:
	var map := _street()
	var plain := _due(_director(map, "military_convoy", _no_plans()))
	if plain.size() < 2:
		t.check(false, "the convoy is sited on the plain street")
		return
	var def := plain[0] as EventDef
	var place := (plain[1] as PackedVector2Array)[0]
	for tiles: int in [1, EventDirector.SETS_OFF_BACK, EventDirector.SETS_OFF_BACK + 1]:
		var way := _StartsAboveWayOn.new(place.y - float(tiles * TILE))
		var director := _director(map, "military_convoy", _no_plans(), 1, way)
		var leg := director.leg_in_the_lane(def, place, _her(), Vector2.DOWN, _her())
		if tiles > EventDirector.SETS_OFF_BACK:
			t.check(leg.is_empty(), "with no ground to set off from within %d tiles up its lane, "
					% EventDirector.SETS_OFF_BACK + "the convoy has no leg")
			continue
		t.check(not leg.is_empty()
				and leg[0].is_equal_approx(place + Vector2.UP * float(tiles * TILE)),
				"with ground to set off from only %d tile(s) up its lane, its leg starts there (%s)"
				% [tiles, leg[0] if not leg.is_empty() else "none"])

## A way on that lets a car start only at or north of `cutoff` (up the road, away from her) and
## drive from there, as on a plain street.
class _StartsAboveWayOn extends FakeWayOn:
	var _cutoff := 0.0

	func _init(cutoff: float) -> void:
		super()
		_cutoff = cutoff

	## Overrides test_event_director.FakeWayOn.driven.
	func driven(_row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
		return path if path.size() >= 2 and path[0].y <= _cutoff else PackedVector2Array()

## **Where the lane beside her has no room, the convoy comes down the crossing street at the next
## junction box ahead of her** (`EventDirector._across_the_next_box()`): on a street running
## north-south and its crossing street at the box north of her (`_crossroads()`), a way on that
## refuses every leg setting off in her own street (a crater or a seal there) sites it in the
## crossing street's lane out of sight up it, its leg driving to the edge of the box ahead of her,
## where the way on is asked for the leg out of it; with the box ahead further than her view reaches
## along her street none is sited, and none where the way on lets it leave that box by no turn
## toward her (a truck down the crossing street only turns the corner toward her,
## `EventDirector.leg_in_the_lane()`).
func _test_the_convoy_comes_down_the_crossing_street_where_her_lane_has_no_room(
		t: TestRunner) -> void:
	var map := _crossroads()
	var turning := _OffHerStreetWayOn.new()
	turning.turns = true
	var due := _due(_director(map, "military_convoy", _no_plans(), 1, turning))
	t.check(due.size() >= 2, "with her street refused, the convoy is sited (%d)" % due.size())
	if due.size() >= 2:
		var path := due[1] as PackedVector2Array
		var going := (path[1] - path[0]).normalized()
		var lane := CrowdLanes.lane_centre(_InUse.lattice().across(), CROSSING, CrowdLanes.road_lane(_InUse.lattice().across(), going.x))
		var out_of_sight := absf(path[0].x - _her().x) > Tuning.VIEW_HALF_EXTENT.x
		var box_edge := float(_InUse.lattice().up().width() * TILE) + 1.0 if going.x < 0.0 else -1.0
		t.check(is_equal_approx(absf(going.x), 1.0) and is_equal_approx(path[0].y, lane) and out_of_sight
				and path[1].is_equal_approx(Vector2(box_edge, lane)),
				"down the crossing street's lane from out of sight, its leg crossing her street in "
				+ "the box ahead of her (%s)" % path)
	var far := _turned(_on_her_sidewalk(HER_ROW + 4), true)
	var far_way := _OffHerStreetWayOn.new()
	far_way.turns = true
	var refused := _due_at(_director(map, "military_convoy", _no_plans(), 1, far_way), far)
	t.check(refused.is_empty(),
			"and none where the box ahead lies further than her view along her street")
	var straight := _due(_director(map, "military_convoy", _no_plans(), 1,
			_OffHerStreetWayOn.new()))
	t.check(straight.is_empty(),
			"and none where the way on lets it turn toward her nowhere at that box")

## **Down the crossing street, it turns at the box ahead of her into her street, toward her**
## (`EventDirector._round_the_corner_toward()`), where the way on lets it leave the box that way
## (`WayOn.leg_out_by()`): its leg runs down the crossing street's lane to just short of the box, is
## the way on's leg out of the box turning toward her, and goes on south down her street toward her
## by the way on's next leg. It is how a truck comes at her where her walk turns into that street.
func _test_the_convoy_turns_round_the_corner_toward_her(t: TestRunner) -> void:
	var way := _OffHerStreetWayOn.new()
	way.turns = true
	var due := _due(_director(_crossroads(), "military_convoy", _no_plans(), 1, way))
	t.check(due.size() >= 2, "with turns allowed, the convoy is sited (%d)" % due.size())
	if due.size() < 2:
		return
	var path := due[1] as PackedVector2Array
	var going := (path[1] - path[0]).normalized()
	var lane := CrowdLanes.lane_centre(_InUse.lattice().across(), CROSSING, CrowdLanes.road_lane(_InUse.lattice().across(), going.x))
	var box_edge := float(_InUse.lattice().up().width() * TILE) + 1.0
	var last := path.size() - 1
	t.check(path.size() == 5 and is_equal_approx(path[0].y, lane)
			and path[1].is_equal_approx(Vector2(box_edge, lane))
			and (path[last] - path[last - 1]).normalized().is_equal_approx(Vector2.DOWN),
			"down the crossing street's lane to the box, round the corner, and on toward her (%s)"
			% path)

## **A truck down the crossing street never comes up behind her** (inbox #1460 in silky-lemur):
## her on the street running east-west of `_crossroads()`, walking west toward the box where the
## street running north-south crosses it, her own street refused (`_OffTheCrossingWayOn`).
## Standing in that box, no convoy is sited down the street running north-south: one crossing the
## box would go on down its far arm, where she may have stepped by the time it exists, and come up
## it behind her. Short of the box with the way on letting it turn nowhere toward her, none is
## sited either, since the leg straight across the box is the same leg. With turns allowed it is
## sited, and with her stepped into the box and on into the far arm at creation, its leg
## (`EventDirector.leg_in_the_lane()`, from its place level with her then,
## `PendingWarning.in_its_lane()`) turns out of that street toward where she was sited and never
## goes down the far arm.
func _test_the_convoy_never_comes_down_the_crossing_street_behind_her(t: TestRunner) -> void:
	var map := _crossroads()
	var in_box := _turned(Vector2i(_InUse.lattice().up().width() - 3, CROSSING * _InUse.lattice().across().period()
			+ _InUse.lattice().across().width() - 2), true)
	var boxed := _due_west(_director(map, "military_convoy", _no_plans(), 1,
			_OffTheCrossingWayOn.new()), in_box)
	t.check(boxed.is_empty(), "with her standing in the box, no convoy is sited down the crossing "
			+ "street (%s)" % [boxed])
	var straight := _due_west(_director(map, "military_convoy", _no_plans(), 1,
			_OffTheCrossingWayOn.new()), _short_of_the_box())
	t.check(straight.is_empty(), "short of the box with no turn toward her, none is sited (%s)"
			% [straight])
	var way := _OffTheCrossingWayOn.new()
	way.turns = true
	var director := _director(map, "military_convoy", _no_plans(), 1, way)
	var sited := _due_west(director, _short_of_the_box())
	t.check(sited.size() >= 2, "with turns allowed, it is sited (%d)" % sited.size())
	if sited.size() < 2:
		return
	var def := sited[0] as EventDef
	var path := sited[1] as PackedVector2Array
	var going := (path[1] - path[0]).normalized()
	var far_edge := JunctionBoxes.exit(_InUse.lattice().across(), CROSSING, going.y > 0.0)
	var ends := PendingWarning.lane_ends(map, going)
	for her: Vector2 in [in_box, Vector2(in_box.x, far_edge + going.y * TILE * 2.0)]:
		var place := PendingWarning.in_its_lane(def, her, path[0], going, ends.x, ends.y)
		var leg := director.leg_in_the_lane(def, place, her, going, _short_of_the_box())
		var down_the_far_arm := false
		for point in leg:
			down_the_far_arm = down_the_far_arm or (point.y - far_edge) * going.y > 0.0
		var last := leg.size() - 1
		t.check(not leg.is_empty() and not down_the_far_arm
				and (leg[last] - leg[last - 1]).normalized().is_equal_approx(Vector2.RIGHT),
				"with her at %s as it is created, its leg turns east out of the crossing street "
				% [her] + "and never goes down its far arm (%s)" % [leg])

## **A convoy down the crossing street is sited only where it holds wherever she crosses her own
## street while its badge is up** (`EventDirector._holds_while_its_badge_is_up()`): its place is
## level with her along its lane, so as she crosses her street toward it, or walks up its street, the
## place moves up the lane with her. A way on that lets a car set off only up to a cutoff up the
## crossing street sites the convoy where the cutoff is further than she can run in the badge's time
## and refuses it where it is nearer. With her on the far side of her street the place just out of
## sight lies in the box, and the truck sets off a tile short of it (`_round_the_corner_toward()`).
func _test_a_crossing_convoy_holds_while_she_crosses_her_street_under_its_badge(
		t: TestRunner) -> void:
	var map := _crossroads()
	var plain_way := _OffTheCrossingWayOn.new()
	plain_way.turns = true
	var plain := _due_west(_director(map, "military_convoy", _no_plans(), 1, plain_way),
			_short_of_the_box())
	if plain.size() < 2:
		t.check(false, "the convoy is sited down the crossing street")
		return
	var def := plain[0] as EventDef
	var path := plain[1] as PackedVector2Array
	var going := (path[1] - path[0]).normalized()
	var reach := PendingWarning.reach_during_the_badge(def)
	for margin: float in [-TILE * 0.25, TILE * 0.5]:
		var way := _OffTheCrossingWayOn.new()
		way.turns = true
		way.up_to = path[0].dot(going) - reach - margin
		way.going = going
		var sited := _due_west(_director(map, "military_convoy", _no_plans(), 1, way),
				_short_of_the_box()).size() >= 2
		t.check(sited == (margin > 0.0),
				("with ground to set off from %.0fpx %s up the crossing street than she runs in "
				+ "the badge's time, the convoy is %s")
				% [absf(margin), "further" if margin > 0.0 else "nearer",
				"sited" if margin > 0.0 else "refused"])
	var director := _director(map, "military_convoy", _no_plans(), 1, plain_way)
	var short := JunctionBoxes.short_of(_InUse.lattice().across(), CROSSING, going.y > 0.0)
	var into_the_box := Vector2(path[0].x, short + going.y * TILE)
	var leg := director.leg_in_the_lane(def, into_the_box, _short_of_the_box() + going * reach,
			going, _short_of_the_box())
	t.check(not leg.is_empty() and leg[0].is_equal_approx(Vector2(path[0].x, short - going.y * TILE)),
			"and with its place in the box, it sets off a tile short of the box (%s)" % [leg])

## Her tile on the street running east-west of `_crossroads()`, on its south sidewalk east of the
## box where the street running north-south crosses it, a few tiles short of that box.
static func _short_of_the_box() -> Vector2:
	return _turned(Vector2i(_InUse.lattice().across().end_of(CROSSING) - 2, _InUse.lattice().up().width() + 2), false)

## What the director hands out once its wait has passed, with her at `her` walking west.
static func _due_west(director: EventDirector, her: Vector2) -> Array:
	return director.due(10.0, her, Vector2.LEFT * Tuning.WALK_SPEED)

## A way on that refuses every leg setting off in the street running east-west of `_crossroads()`,
## as a crater or a seal in her street refuses it there, and, where `going` is set, every leg
## setting off further up the street running north-south than `up_to` along `going` and every leg
## setting off in its other arm, past the box that way.
class _OffTheCrossingWayOn extends FakeWayOn:
	var up_to := -INF
	var going := Vector2.ZERO

	## Overrides test_event_director.FakeWayOn.driven.
	func driven(_row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
		if path.size() < 2 or path[0].dot(going) < up_to:
			return PackedVector2Array()
		if going != Vector2.ZERO and path[0].dot(going) \
				> JunctionBoxes.exit(_InUse.lattice().across(), CROSSING, going.y > 0.0) * going.y:
			return PackedVector2Array()
		var across := path[0].y - float(CROSSING * _InUse.lattice().across().period() * TILE)
		var in_it := across >= 0.0 and across < float(_InUse.lattice().across().width() * TILE)
		return PackedVector2Array() if in_it else path

## **A convoy is sited for her standing in a junction box** (`EventDirector._stands_in_a_box()`), on
## a sidewalk corner of it where no single kerb says which street she is beside: in the lane of the
## street along her heading, coming toward her.
func _test_the_convoy_comes_for_her_standing_in_a_box(t: TestRunner) -> void:
	var map := _crossroads()
	var corner := _turned(Vector2i(_InUse.lattice().up().width() - 1,
			CROSSING * _InUse.lattice().across().period() + _InUse.lattice().across().width() - 1), true)
	var due := _due_at(_director(map, "military_convoy", _no_plans()), corner)
	t.check(due.size() >= 2, "with her on a box's corner, the convoy is sited (%d)" % due.size())
	if due.size() < 2:
		return
	var path := due[1] as PackedVector2Array
	var lane := CrowdLanes.lane_centre(_InUse.lattice().up(), 0, CrowdLanes.road_lane(_InUse.lattice().up(), 1.0))
	t.check(is_equal_approx(path[0].x, lane) and path[0].y < corner.y - Tuning.VIEW_HALF_EXTENT.y,
			"in her street's lane driving south toward her, from out of sight up it (%s)" % path)

## The crossing street's corridor on `_crossroads()`: the box at its crossing is the next one north
## of her tile.
const CROSSING := 2

## The street of `_street()` running north-south on a square map, and a street
## crossing it east-west at corridor `CROSSING`, its box the next one north of her.
static func _crossroads() -> CityMap:
	var map := CityMap.new(_InUse.lattice(), Vector2i(LENGTH, LENGTH))
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i.ZERO, LENGTH, true)
	Lattices.lay_a_street(map, Vector2i(0, _InUse.lattice().across().start_of(CROSSING)), LENGTH, false)
	return map

## A way on that refuses every leg setting off in the street running north-south, as a crater or a
## seal in her street refuses it, and lets a car drive and go on from anywhere else.
class _OffHerStreetWayOn extends FakeWayOn:
	## Overrides test_event_director.FakeWayOn.driven.
	func driven(_row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
		return path if path.size() >= 2 and path[0].x >= _InUse.lattice().up().width() * TILE \
				else PackedVector2Array()

## **A car's first leg is sent only where the day's way on says a car may drive it and go on from its
## end** (`EventDirector.leg_in_the_lane()`): for the patrol and the convoy, a way on that refuses
## every leg (`driven()` empty) sites none, one with no next leg from any leg's end
## (`next_leg()` empty) sites none, and one that answers both sites one; and what it was asked is the
## leg handed out, and a next leg from that leg's end, going the way the leg goes.
func _test_a_car_is_sent_only_on_a_leg_it_may_drive_and_go_on_from(t: TestRunner) -> void:
	var map := _street()
	for row: String in ["police_patrol", "military_convoy"]:
		var undriven := 0
		var no_way_on := 0
		var sited := 0
		var asked_right := 0
		for seed_value in range(1, 9):
			var refuses := FakeWayOn.new()
			refuses.drives = false
			if _due(_director(map, row, _no_plans(), seed_value, refuses)).size() >= 2:
				undriven += 1
			var stub := FakeWayOn.new()
			stub.goes_on = false
			if _due(_director(map, row, _no_plans(), seed_value, stub)).size() >= 2:
				no_way_on += 1
			var both := FakeWayOn.new()
			var due := _due(_director(map, row, _no_plans(), seed_value, both))
			if due.size() < 2:
				continue
			sited += 1
			var leg := due[1] as PackedVector2Array
			var going := (leg[leg.size() - 1] - leg[0]).normalized()
			if both.asked_on_from.is_empty():
				continue
			var last_asked: Array = both.asked_on_from[both.asked_on_from.size() - 1]
			if both.asked_to_drive.has(leg) and (last_asked[0] as Vector2).is_equal_approx(
					leg[leg.size() - 1]) and (last_asked[1] as Vector2).is_equal_approx(going):
				asked_right += 1
		t.check(undriven == 0 and no_way_on == 0,
				"no %s is sited on a leg a car may not drive (%d of 8) or go on from (%d of 8)"
				% [row, undriven, no_way_on])
		t.check(sited > 0 and asked_right == sited,
				"and %d of 8 are where both answer, each asked of its own leg and a way on from its "
				% sited + "end (%d)" % asked_right)

## A row that ends the day at its core, its field holding to 30px and reaching `reach`, on a bare
## row's field otherwise.
func _lethal_by_hand(reach: float) -> EventDef:
	var bare := EventDraft.new("lethal_by_hand", _InUse.lattice()).build()
	var draft := bare.redraft()
	draft.lethal(LethalSpec.at_its_core())
	draft.field(bare.field().holding_to(30.0).reaching(reach))
	return draft.build()

## A lethal row standing on the dog walker's way keeps its field clear: the dog walker is refused
## while the plan stands, and handed out at the next ask once it is spent.
func _test_a_sent_row_keeps_out_of_a_field_kept_clear(t: TestRunner) -> void:
	var map := _street()
	var lethal := _lethal_by_hand(120.0)
	var plan := EventPlan.new(lethal, _her() + Vector2(TILE, -3.0 * TILE))
	t.check(plan.keeps_its_field_clear(), "a lethal row that is no wall keeps its field clear")
	var plans: Array[EventPlan] = [plan]
	var director := _director(map, "dog_walker", plans)
	t.check(_due(director).is_empty(),
			"the dog walker, whose way runs through that field, is refused")
	plan.spend()
	t.check(not _due(director).is_empty(), "and handed out once the plan is spent")

## **A further leg keeps out of a field a placed plan keeps clear and out of a region door's ground**
## (`EventDirector.clear_to_go_on()`), the day's rule the director tells the walk's way on as it is
## handed it (`use_way_on()`), asked here through the rule the fake way on was told, as `WayOn` asks
## it of every leg: a leg past a lethal row's field is refused while the plan stands and taken once it
## is spent, one clear of it is taken, and the same for a leg past a door and one clear of it. A placed
## plan that keeps no field clear (a café) refuses no leg, however near: the start's spacing is not
## this rule's.
func _test_a_further_leg_keeps_out_of_a_field_kept_clear_and_a_doors_ground(t: TestRunner) -> void:
	var map := _street()
	var lethal := _lethal_by_hand(120.0)
	# North of her is up the street; every place and leg below is in tiles north of her.
	var north := func(tiles: float, across := 0.0) -> Vector2:
		return _her() + Vector2(across, -tiles * TILE)
	var field := EventPlan.new(lethal, north.call(20.0, TILE))
	var cafe := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), north.call(31.0,
			TILE))
	var door := EventPlan.new(Shipped.square_tile_rows().by_id("checkpoint_hut"),
			north.call(-40.0, TILE))
	door.stand_as_a_door()
	var plans: Array[EventPlan] = [field, cafe, door]
	var way_on := FakeWayOn.new()
	var director := _director(map, "police_patrol", plans, 1, way_on)
	t.check(director != null and way_on.told_rule.is_valid(), "the director tells the way on it is handed the day's rule")
	if not way_on.told_rule.is_valid():
		return
	var patrol := Shipped.square_tile_rows().by_id("police_patrol").as_sent_ahead()
	var lane := -2.0 * TILE
	var takes := func(from_tiles: float, to_tiles: float) -> bool:
		var path := PackedVector2Array([north.call(from_tiles, lane), north.call(to_tiles, lane)])
		return bool(way_on.told_rule.call(path, patrol))
	t.check(not takes.call(14.0, 26.0) and takes.call(0.0, 10.0),
			"a leg past a lethal row's field is refused, and one clear of it taken")
	t.check(not takes.call(-34.0, -46.0) and takes.call(-4.0, -20.0),
			"a leg past a region door is refused, and one clear of its ground taken")
	t.check(takes.call(28.0, 34.0),
			"a leg past a café is taken: a plan that keeps no field clear refuses no further leg")
	field.spend()
	t.check(takes.call(14.0, 26.0), "and the leg past the lethal row's is taken once it is spent")

## A sent row starts no nearer a placed plan than `EventScheduler.EVENT_SPACING_ANY`: a café right
## by the place the dog walker starts refuses it, and one further off does not.
func _test_a_sent_row_starts_clear_of_a_placed_plan(t: TestRunner) -> void:
	var map := _street()
	var open := _due(_director(map, "dog_walker", _no_plans()))
	if open.size() < 2:
		t.check(false, "the dog walker is handed out with nothing standing")
		return
	var start := (open[1] as PackedVector2Array)[0]
	var cafe := Shipped.square_tile_rows().by_id("cafe_tables")
	var near: Array[EventPlan] = [EventPlan.new(cafe, start + Vector2(0.0, -TILE))]
	t.check(_due(_director(map, "dog_walker", near)).is_empty(),
			"a café a tile from where it starts refuses it")
	var far: Array[EventPlan] = [EventPlan.new(cafe,
			start + Vector2(0.0, -EventScheduler.EVENT_SPACING_ANY - 2.0 * TILE))]
	t.check(not _due(_director(map, "dog_walker", far)).is_empty(),
			"and one beyond both their fields does not")

## **A van, like any row sent ahead, waits for room**: a café right by the place it would be sited
## refuses it, and one beyond the two rows' fields does not.
func _test_a_van_starts_clear_of_a_placed_plan(t: TestRunner) -> void:
	var map := _street()
	var open := _due(_director(map, "abduction", _no_plans()))
	if open.size() < 2:
		t.check(false, "the van is handed out with nothing standing")
		return
	var start := (open[1] as PackedVector2Array)[0]
	var cafe := Shipped.square_tile_rows().by_id("cafe_tables")
	var near: Array[EventPlan] = [EventPlan.new(cafe, start + Vector2(0.0, -TILE))]
	t.check(_due(_director(map, "abduction", near)).is_empty(),
			"a café a tile from where it would be sited refuses the van")
	var apart := Shipped.square_tile_rows().by_id("abduction").heard_within() + cafe.heard_within() + 2.0 * TILE
	var far: Array[EventPlan] = [EventPlan.new(cafe, start + Vector2(0.0, -apart))]
	t.check(not _due(_director(map, "abduction", far)).is_empty(),
			"and one further off than the spacing does not")

## **The escape's van comes for her at every heat of the run**: the plan's unplaced van is the row as it
## comes for her whatever the heat the director is started at, after the heat cache has been filled
## with the cold van's heated copies (the cache is keyed on a row's id and a level, which the escape's
## van shares with the cold row).
func _test_the_escapes_van_is_the_one_that_comes_for_her_at_every_run_heat(t: TestRunner) -> void:
	var escape := Shipped.square_tile_rows().escape_van()
	for level in EventCatalogue.heat_levels():
		Shipped.square_tile_rows().heated(Shipped.square_tile_rows().by_id("abduction"), level)
	for level in range(0, EventCatalogue.heat_levels()):
		var plans: Array[EventPlan] = [EventPlan.new(escape, Vector2.INF)]
		var director := EventDirector.new(Shipped.square_tile_rows(), _street())
		director.use_way_on(FakeWayOn.new())
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		director.start_day(DAY, FakeWalkEvents.new().set_plans(plans), rng,
				DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN, null, level)
		var sent: EventDef = null
		for _tick in 12:
			var due := director.due(10.0, _her(), Vector2.UP * Tuning.WALK_SPEED)
			if not due.is_empty():
				sent = due[0]
				break
		t.check(sent != null and sent.id() == escape.id() and sent.takes_a_passer_by_by() == null
				and Shipped.square_tile_rows().man_out_of(sent, DaySpec.for_day(DAY)).ends_the_day(),
				"heat %d: the van she is sent is the escape's, whose man comes for her" % level)

## **The vans a day sends are handed out, `count` of them, by a walk whose plan leaves that many unplaced**
## (`DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN`), the row of its plan `row`, at `level` of the
## resistance and on the stream of `seed_value`: what each was handed out as, in order.
func _vans_sent(row: EventDef, count: int, level: int, seed_value: int) -> Array[EventDef]:
	var plans: Array[EventPlan] = []
	for _i in count:
		plans.append(EventPlan.new(row, Vector2.INF))
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	director.start_day(DAY, FakeWalkEvents.new().set_plans(plans), rng,
			DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN, null, level)
	var sent: Array[EventDef] = []
	for _tick in 8 * count:
		if sent.size() == count:
			break
		var due := director.due(10.0, _her(), Vector2.UP * Tuning.WALK_SPEED)
		if not due.is_empty():
			sent.append(due[0])
	return sent

## The unmarked van as a day at the hunting heat sends it, redrafted to answer to no heat and to come
## for her on one vehicle in `share`: the director's draw is held over the share this row carries,
## whatever number the catalogue's own rung says.
static func _van_sharing(share: int) -> EventDef:
	var hot := Shipped.square_tile_rows().heated(Shipped.square_tile_rows().by_id("abduction"), EventDef.HEAT_HUNTS_LEVEL)
	var draft := hot.redraft()
	draft.hunt(null)
	draft.hunting(draft.drafted_hunting().one_in(share))
	var row := draft.build()
	row.validate()
	return row

## How many of `vans` come for her.
static func _coming_for_her(vans: Array[EventDef]) -> int:
	var count := 0
	for van in vans:
		if van.takes_a_passer_by_by() == null:
			count += 1
	return count

## **A van that shares its vehicles between the two errands is handed out as the bag draws it**: each
## run of `share` vans drawn in turn (the first, the next, ...) holds exactly one that comes for her,
## over several streams and two shares, so both kinds are met, and each van is the van row sent ahead
## as it is. A run that straddles a refill is not held: the bag refills when it runs empty.
func _test_vans_that_share_their_errands_are_drawn_one_per_run(t: TestRunner) -> void:
	var cold := Shipped.square_tile_rows().by_id("abduction")
	for share: int in [2, 3]:
		var row := _van_sharing(share)
		for seed_value: int in [1, 2, 3, 5, 8]:
			var vans := _vans_sent(row, 4 * share, EventDef.HEAT_HUNTS_LEVEL, seed_value)
			t.check(vans.size() == 4 * share, "share %d, seed %d: every van is handed out (%d)"
					% [share, seed_value, vans.size()])
			for first in range(0, vans.size() - share + 1, share):
				var run: Array[EventDef] = vans.slice(first, first + share)
				t.check(_coming_for_her(run) == 1, ("share %d, seed %d: of the %d vans from van %d "
						+ "one comes for her (%d)") % [share, seed_value, share, first + 1,
						_coming_for_her(run)])
			t.check(_coming_for_her(vans) == 4 and vans.size() - _coming_for_her(vans) == 4 * (share - 1),
					"share %d, seed %d: both kinds are met" % [share, seed_value])
			for van in vans:
				t.check(van.id() == cold.id() and van.is_sent_ahead(),
						"share %d, seed %d: each is the van row, sent ahead as the van is"
						% [share, seed_value])

## **Which of a pair comes for her is drawn**, not fixed: with four pairs of vans sent on each of the
## streams 1 to 12, on some stream two of its pairs differ in which van of the pair comes for her. A
## director that always sent the van that comes for her first, or second, or strictly alternated the
## kinds from either start, gives every pair of every stream the same order and fails; so does a
## stream-wide pick of the starting kind. Each pair holds one of each kind by the bag, which the case
## above holds.
func _test_which_of_a_pair_comes_for_her_is_drawn(t: TestRunner) -> void:
	var row := _van_sharing(2)
	var streams_that_differ := 0
	for seed_value in range(1, 13):
		var vans := _vans_sent(row, 8, EventDef.HEAT_HUNTS_LEVEL, seed_value)
		if vans.size() != 8:
			t.check(false, "stream %d: every van is handed out (%d)" % [seed_value, vans.size()])
			continue
		var firsts: Array[bool] = []
		for pair in 4:
			firsts.append(vans[2 * pair].takes_a_passer_by_by() == null)
		if firsts.has(true) and firsts.has(false):
			streams_that_differ += 1
	t.check(streams_that_differ > 0,
			"on some stream two pairs differ in which van comes for her (%d of 12)" % streams_that_differ)

## **The two kinds of van the hunting heat sends differ in nothing but the errand**: the director sites
## the leg with the hot copy and hands out either, so their speed, body, field, warning, ground,
## notice and look are the same and only `takes_a_passer_by_by()` differs, and the van she meets
## costs her the same whichever it is (inbox #2016 in downy-owl: "indistinguishable ... to imply the
## same risk").
func _test_the_two_kinds_of_van_differ_only_in_their_errand(t: TestRunner) -> void:
	var cold := Shipped.square_tile_rows().by_id("abduction")
	var vans := _vans_sent(cold, 4, EventDef.HEAT_HUNTS_LEVEL, 1)
	var for_her: EventDef = null
	var taking: EventDef = null
	for van in vans:
		if van.takes_a_passer_by_by() == null:
			for_her = van
		else:
			taking = van
	if for_her == null or taking == null:
		t.check(false, "both kinds of van are handed out")
		return
	t.check(for_her.speed() == taking.speed() and for_her.ground_kinds() == taking.ground_kinds()
			and for_her.out_of_sight_beyond() == taking.out_of_sight_beyond(),
			"the two kinds drive at one speed over one ground")
	t.check(for_her.body() == taking.body() and for_her.obstructs_within() == taking.obstructs_within(),
			"the two kinds have one body")
	t.check(for_her.field() == taking.field() and for_her.peak() == taking.peak()
			and for_her.heard_within() == taking.heard_within(),
			"the two kinds have one field")
	t.check(for_her.warned_for() == taking.warned_for()
			and for_her.telegraphs_for() == taking.telegraphs_for()
			and for_her.warns_before_it_exists() == taking.warns_before_it_exists(),
			"the two kinds give one warning")
	t.check(for_her.notice_within() == taking.notice_within(), "the two kinds notice her from one distance")
	t.check(for_her.look() == taking.look() and for_her.picture() == taking.picture(),
			"the two kinds are one picture")

## **Below the hunting heat every van takes a passer-by**, whatever the share the rung has.
func _test_below_the_hunting_heat_every_van_takes_a_passer_by(t: TestRunner) -> void:
	var cold := Shipped.square_tile_rows().by_id("abduction")
	for level in range(0, EventDef.HEAT_HUNTS_LEVEL):
		var vans := _vans_sent(cold, 6, level, 4)
		var taking := 0
		for van in vans:
			if van.takes_a_passer_by_by() != null:
				taking += 1
		t.check(vans.size() == 6 and taking == 6,
				"heat %d: all %d vans take a passer-by (%d)" % [level, vans.size(), taking])

## **In the escape every van comes for her**, at the heat the hunting rung is at and past it, where a
## share the escape's van did not leave behind would send some of them to take a passer-by the
## escape does not have.
func _test_every_van_of_the_escape_comes_for_her(t: TestRunner) -> void:
	var escape := Shipped.square_tile_rows().escape_van()
	for level in range(EventDef.HEAT_HUNTS_LEVEL, EventCatalogue.heat_levels()):
		var vans := _vans_sent(escape, 6, level, 4)
		var for_her := 0
		for van in vans:
			if van.takes_a_passer_by_by() == null:
				for_her += 1
		t.check(vans.size() == 6 and for_her == 6,
				"heat %d: all %d of the escape's vans come for her (%d)" % [level, vans.size(), for_her])

## **A marble of her route sent ahead of her that has no room does not hold the route**
## (calm-pelican-6): with a lethal row's kept-clear field over the street round her, her bag rigged
## so its next two marbles are patrols, the patrols wait and the marbles behind them are handed out;
## once the lethal row is spent the waiting patrols come. **And what waited takes the clock's turn**
## (board question sent-ahead-pace: in place of, at the same clock): nothing is handed out closer to
## the last than the clock's shortest wait (`EventDirector.AHEAD_INTERVAL`), before the lethal row is
## spent or after. **And a patrol with no room does not spend the turn it was drawn on**: the turn is
## asked again a second later (`EventDirector.SENT_RETRY`), so the first marble behind the two patrols
## comes before three of the clock's shortest waits have passed, where three whole waits, the first and
## one for each patrol, would come no sooner.
func _test_a_sent_row_with_no_room_lets_the_next_marbles_through(t: TestRunner) -> void:
	var map := _street()
	var lethal := _lethal_by_hand(600.0)
	var blocking := EventPlan.new(lethal, _her() + Vector2(-1.5 * TILE, 0.0))
	var plans: Array[EventPlan] = [blocking]
	for _i in 12:
		plans.append(EventPlan.new(Shipped.square_tile_rows().by_id("cat_dash"), Vector2.INF))
	var director := EventDirector.new(Shipped.square_tile_rows(), map)
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	director.start_day(DAY, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var patrols: Array[String] = ["police_patrol", "police_patrol"]
	director.rig_her_route(patrols, 2)
	var step := 0.1
	var walked := 0.0
	var last_at := -INF
	var closest := INF
	var through := 0
	var sent_while_blocked := 0
	var first_at := INF
	for _step in 1200:
		walked += step
		var due := director.due(step, _her(), Vector2.UP * Tuning.WALK_SPEED)
		if due.is_empty():
			continue
		first_at = minf(first_at, walked)
		closest = minf(closest, walked - last_at)
		last_at = walked
		if (due[0] as EventDef).is_sent_ahead():
			sent_while_blocked += 1
		else:
			through += 1
	t.check(through > 0 and sent_while_blocked == 0,
			"with no room for the two patrols at the front of her bag, %d marbles behind them are "
			% through + "handed out and no sent row (%d)" % sent_while_blocked)
	t.check(first_at < 3.0 * EventDirector.AHEAD_INTERVAL.x,
			"and the first of them comes %.1fs into her walk, before three of the clock's shortest "
			% first_at + "waits (%.1fs): a patrol with no room does not spend its turn"
			% (3.0 * EventDirector.AHEAD_INTERVAL.x))
	blocking.spend()
	var patrols_came := 0
	for _step in 800:
		walked += step
		var due := director.due(step, _her(), Vector2.UP * Tuning.WALK_SPEED)
		if due.is_empty():
			continue
		closest = minf(closest, walked - last_at)
		last_at = walked
		if (due[0] as EventDef).id() == "police_patrol":
			patrols_came += 1
	t.check(patrols_came >= 2, "and once there is room the patrols that waited come (%d)" % patrols_came)
	t.check(closest >= EventDirector.AHEAD_INTERVAL.x - step,
			"and nothing is handed out closer to the last than the clock's shortest wait, %.1fs "
			% EventDirector.AHEAD_INTERVAL.x + "(the closest two %.1fs apart)" % closest)

## What `site_what_is_on_her_way()` hands the siting while she walks north from her tile for `seconds`
## of walking, one tenth of a second a tick; answers every plan it moved, in order.
static func _walk_for(director: EventDirector, seconds: float) -> Array[EventPlan]:
	var moved: Array[EventPlan] = []
	for _tick in int(seconds / 0.1):
		moved.append_array(director.site_what_is_on_her_way(0.1, _her(),
				Vector2.UP * Tuning.WALK_SPEED))
	return moved

## A director over the street owing `plans` to her walk, handed `siting`.
static func _director_with_a_siting(plans: Array[EventPlan], siting: FakeWalkSiting) -> EventDirector:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(DAY, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS, siting)
	return director

## **A look asks each plan owed once**, between one `begin_look()` and one `end_look()`, and no oftener
## than once a walking second (`EventDirector.ON_HER_WAY_LOOK`): none before she has walked
## `ON_HER_WAY_AFTER` seconds, then one look a second, each told where she is and her heading.
func _test_a_look_asks_each_owed_plan_once_between_one_begin_and_one_end(t: TestRunner) -> void:
	var fire := EventPlan.new(Shipped.square_tile_rows().by_id("burning_building"), Vector2.INF)
	var crew := EventPlan.new(Shipped.square_tile_rows().by_id("poster_crew"), Vector2.INF)
	var siting := FakeWalkSiting.new()
	var director := _director_with_a_siting([fire, crew] as Array[EventPlan], siting)
	_walk_for(director, EventDirector.ON_HER_WAY_AFTER - 1.0)
	t.check(siting.looks.is_empty(), "no look is made before she has walked %.0fs"
			% EventDirector.ON_HER_WAY_AFTER)
	var walked := 10.0
	_walk_for(director, 1.0 + walked)
	var looks := siting.looks.size()
	t.check(looks >= 1 and looks <= int(walked / EventDirector.ON_HER_WAY_LOOK) + 1,
			"after that, no more than one look a walking second (%d looks in %.0fs)" % [looks, walked])
	var shape := true
	var index := 0
	while index < siting.calls.size():
		var group: Array[String] = []
		var at := index
		while at < siting.calls.size() and (at == index or siting.calls[at] != "begin_look"):
			group.append(siting.calls[at])
			at += 1
		shape = shape and group.size() == 4 and group[0] == "begin_look" and group[3] == "end_look" \
				and group[1] == "lay_ahead" and group[2] == "lay_ahead"
		index = at
	t.check(shape, "each look begins once, asks each of the two plans owed once and ends once")
	t.check(siting.asked.count(fire) == looks and siting.asked.count(crew) == looks,
			"so each plan owed is asked once a look (%d, %d asks in %d looks)"
			% [siting.asked.count(fire), siting.asked.count(crew), looks])
	t.check((siting.looks[0][1] as Vector2).is_equal_approx(Vector2.UP)
			and (siting.looks[0][0] as Vector2).is_equal_approx(_her()),
			"and a look is told where she stands and the way she heads")

## **Up the screen she is going somewhere whatever the share of speeds** (`EventDirector.is_under_way()`): at the least
## one, where her walk is seen to go slower than `Tuning.AHEAD_MIN_SPEED`, a row owed is handed out and her walk's plans
## are laid as they are with the share at 1, and slowed to under that speed over the ground she is owed neither.
func _test_a_walk_up_the_screen_runs_the_clocks_at_the_least_share_of_speeds(t: TestRunner) -> void:
	for share: float in [1.0, GroundRule.LEAST]:
		var rule := GroundRule.new(share, 1.0)
		_InUse.chosen = Lattices.under(rule, Lattices.of(8, 2, 2, 2))
		var walk := rule.travel().step(Vector2.UP, Tuning.WALK_SPEED)
		var slow := rule.travel().step(Vector2.UP, Tuning.AHEAD_MIN_SPEED - 1.0)
		var no_plans: Array[EventPlan] = []
		var director := _director(_street(), "dog_walker", no_plans)
		t.check(director.due(10.0, _her(), slow).is_empty(),
				"under %s nothing is handed out to her at %.0f px a second as seen" % [rule.words(), -slow.y])
		t.check(not director.due(10.0, _her(), walk).is_empty(),
				"and walking, at %.0f as seen, she is sent the dog walker" % -walk.y)
		var fire := EventPlan.new(Shipped.square_tile_rows().by_id("burning_building"), Vector2.INF)
		var siting := FakeWalkSiting.new()
		var sites := _director_with_a_siting([fire] as Array[EventPlan], siting)
		for _tick in 2:
			sites.site_what_is_on_her_way(EventDirector.ON_HER_WAY_AFTER, _her(), slow)
		t.check(siting.asked.is_empty(), "nor is anything laid on her way so slowly")
		sites.site_what_is_on_her_way(EventDirector.ON_HER_WAY_AFTER, _her(), walk)
		t.check(siting.asked.has(fire), "and walking, the fire is")
	_InUse.chosen = null

## A plan placed and still ahead of her is left alone; one the siting says is no longer ahead, for
## `ON_HER_WAY_TURNED_AWAY` seconds of walking, is asked again; one that has been in the world is
## never asked again.
func _test_a_placed_plan_behind_her_is_asked_again_and_one_that_was_live_never(t: TestRunner) -> void:
	var fire := EventPlan.new(Shipped.square_tile_rows().by_id("burning_building"), Vector2.INF)
	var siting := FakeWalkSiting.new().set_place(fire.row_id(), _her() + Vector2.UP * 1500.0)
	var director := _director_with_a_siting([fire] as Array[EventPlan], siting)
	var moved := _walk_for(director, EventDirector.ON_HER_WAY_AFTER + 3.0)
	t.check(fire.is_placed() and moved.has(fire), "the fire is laid at its first look")
	var asks := siting.asked.size()
	_walk_for(director, 6.0)
	t.check(siting.asked.size() == asks,
			"while the siting says it is still ahead of her it is not asked again (%d asks)" % siting.asked.size())
	siting.set_still_ahead(false).set_place(fire.row_id(), _her() + Vector2.UP * 1800.0)
	_walk_for(director, EventDirector.ON_HER_WAY_TURNED_AWAY - 1.0)
	t.check(siting.asked.size() == asks,
			"nor before it has been behind her for %.0f walking seconds" % EventDirector.ON_HER_WAY_TURNED_AWAY)
	var again := _walk_for(director, 3.0)
	t.check(siting.asked.size() > asks and again.has(fire),
			"and after that it is asked again and moved (%d asks)" % siting.asked.size())
	fire.enter_the_world(WhereItStands.nowhere())
	asks = siting.asked.size()
	siting.set_place(fire.row_id(), _her() + Vector2.UP * 2100.0)
	_walk_for(director, 10.0)
	t.check(siting.asked.size() == asks, "one that has been in the world is never asked again")

## The next of a recurring row's copies waits while one is laid and not yet in the world, so the
## day's crews are spread along the walk.
func _test_the_next_crew_waits_while_one_is_laid_and_not_yet_real(t: TestRunner) -> void:
	var first := EventPlan.new(Shipped.square_tile_rows().by_id("poster_crew"), Vector2.INF)
	var second := EventPlan.new(Shipped.square_tile_rows().by_id("poster_crew"), Vector2.INF)
	var siting := FakeWalkSiting.new().set_place(first.row_id(), _her() + Vector2.UP * 1500.0)
	var director := _director_with_a_siting([first, second] as Array[EventPlan], siting)
	_walk_for(director, EventDirector.ON_HER_WAY_AFTER + 3.0)
	t.check(first.is_placed() and not second.is_placed() and not siting.asked.has(second),
			"the first crew is laid and the second is not even asked while it stands unreal")
	first.enter_the_world(WhereItStands.nowhere())
	_walk_for(director, 3.0)
	t.check(siting.asked.has(second) and second.is_placed(),
			"once the first is in the world the next is asked and laid")

## **A place a rig puts on her route is handed to her walk when its marble is drawn, not before,
## and laid just ahead where the rig asked for that** (`EventDirector.rig_her_route()` with
## `just_ahead`): rigged once she has walked past `EventDirector.ON_HER_WAY_AFTER`, the man shouting's
## marble is the next one handed out on her route, so the siting is asked nothing for the shortest
## wait the clock has (`EventDirector.AHEAD_INTERVAL`), and once it is drawn it is asked of
## `lay_just_ahead()` and never of `lay_ahead()`, is laid within a look, and is a place from her
## route, which joins the day's plan when first laid.
func _test_a_place_rigged_just_ahead_is_handed_over_with_its_marble_and_laid_just_ahead(
		t: TestRunner) -> void:
	var rig := _rigged_walk(true)
	t.check(rig["asked_before"] == 0,
			"the man's place is not asked of the siting before his marble is drawn (%d asks in %.0fs)"
			% [rig["asked_before"], EventDirector.AHEAD_INTERVAL.x - 1.0])
	var siting: FakeWalkSiting = rig["siting"]
	var moved: Array[EventPlan] = rig["moved"]
	t.check(moved.size() == 1 and moved[0].row_id() == "homeless_yeller" and moved[0].is_placed(),
			"once it is drawn he is laid within a look (%d moved)" % moved.size())
	t.check(siting.calls.has("lay_just_ahead") and not siting.calls.has("lay_ahead"),
			"by lay_just_ahead() and never lay_ahead() (%s)" % [siting.calls])
	var director: EventDirector = rig["director"]
	t.check(not moved.is_empty() and director.is_from_her_route(moved[0]),
			"and he joins the day's plan as a place from her route")

## **Without the setting the same place is laid by `lay_ahead()`**, past the streaming band.
func _test_a_place_rigged_without_the_setting_is_laid_past_the_band(t: TestRunner) -> void:
	var rig := _rigged_walk(false)
	var siting: FakeWalkSiting = rig["siting"]
	var moved: Array[EventPlan] = rig["moved"]
	t.check(moved.size() == 1 and moved[0].is_placed(), "it is laid (%d moved)" % moved.size())
	t.check(siting.calls.has("lay_ahead") and not siting.calls.has("lay_just_ahead"),
			"by lay_ahead() and never lay_just_ahead() (%s)" % [siting.calls])

## **Under `--force` nothing is rigged**: the queue is the forced row's alone, so the rig answers no
## marbles and her walk is handed no place to lay.
func _test_nothing_is_rigged_under_force(t: TestRunner) -> void:
	var siting := FakeWalkSiting.new().set_place("homeless_yeller", _her() + Vector2.UP * 500.0)
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	director.force("dog_walker", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(DAY, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS, siting)
	var rigged := director.rig_her_route(["homeless_yeller"] as Array[String], 1, 0, siting, true)
	t.check(rigged.is_empty(), "a forced day rigs no marbles (%s)" % [rigged])
	for _tick in int((EventDirector.ON_HER_WAY_AFTER + 2.0 * EventDirector.AHEAD_INTERVAL.y) / 0.1):
		director.due(0.1, _her(), Vector2.UP * Tuning.WALK_SPEED)
		director.site_what_is_on_her_way(0.1, _her(), Vector2.UP * Tuning.WALK_SPEED)
	t.check(not siting.asked.any(func(plan: EventPlan) -> bool: return plan.row_id() == "homeless_yeller"),
			"and the siting is never asked to lay the man")

## **The copy the director hands out on her route shares its row's body**: a row with no ground of
## its own is offered the sidewalk and the square (`EventDirector._with_ground()`), a copy of the heated
## row, and the copy lies as the row does and stands on its shape. A copy that lost the body (a deep
## copy does, `BodySpec` holding a `GroundShape` no resource can store) has no shape. Rigged on a route here: the loudspeaker mast, whose row names no
## ground, and the car accident.
func _test_the_copy_on_her_route_shares_its_rows_body(t: TestRunner) -> void:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(DAY, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var ids: Array[String] = [Shipped.square_tile_rows().mast().id(), "car_accident"]
	director.rig_her_route(ids, 2)
	for id in ids:
		var routed := director.route_row(id)
		t.check(routed != null, "'%s' is a row of her route's bag" % id)
		if routed == null:
			continue
		t.check(routed.body() == Shipped.square_tile_rows().by_id(id).body(),
				"the copy of '%s' on her route is the row's own body" % id)
		t.check(routed.ground_shape() == Shipped.square_tile_rows().by_id(id).ground_shape(),
				"and it stands on the row's own shape")

## **The row her route's bag would make is handed out ahead and is the row the rigging then keeps**
## (`EventDirector.routed_row()`, asked by the dawn to prepare the ground the touch reads): one object
## for a row at a heat however often it is asked, the very one `rig_her_route()` puts in the bag, and
## not kept in the bag by being asked. A mast's copy has the ground its row names none of
## (`_with_ground()`).
func _test_the_row_her_route_would_have_is_the_row_the_rigging_keeps(t: TestRunner) -> void:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(DAY, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var mast := Shipped.square_tile_rows().mast()
	var next: Variant = director.route_bag().peek()
	var left := director.route_bag().left()
	var made := director.route_bag().draws_made()
	var ahead := director.routed_row(mast.id(), 0)
	t.check(ahead != null and ahead != mast and ahead.id() == mast.id(),
			"a mast's row for her route is a copy of its own")
	t.check(director.route_bag().peek() == next and director.route_bag().left() == left
			and director.route_bag().draws_made() == made,
			"and asking for it leaves the bag as it was: the same next marble, none drawn or spent")
	t.check(ahead.ground_kinds().size() == 2, "offered the sidewalk and the square")
	t.check(director.route_row(mast.id()) == null, "and asking for it keeps nothing in the bag")
	t.check(director.routed_row(mast.id(), 0) == ahead, "asked again, it is the same object")
	t.check(director.routed_row("no_such_row", 0) == null, "an id the catalogue has no row for has none")
	var ids: Array[String] = [mast.id()]
	director.rig_her_route(ids, 1)
	t.check(director.route_row(mast.id()) == ahead,
			"and the rigging keeps that very object, which is what was prepared")

## **A scene rigs her route's bag** (`start_recipe_route()`, as a task scene's `setup.route_bag`
## does): she is owed the count the scene gives, whatever the bag holds, and the marble the
## scene put in the pre-bag is the first one drawn, before the ordinary marbles.
func _test_a_rigged_route_is_owed_its_count_and_pre_bag(t: TestRunner) -> void:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	director.start_day(7, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	director.start_recipe_route(["cyclist", "cyclist"], ["cat_dash"], 3, 2.0, 0)
	t.check(director.owed() == 3, "the route is owed what the recipe says")
	t.check(director.route_bag().peek() == "cat_dash", "and the pre-bag is drawn first")

## **A walk that sends its own trucks** (`DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN`,
## the escape city's) is owed one marble for each sent-ahead row its plan left unplaced, and
## none for a truck its plan placed or for a row it does not send: what she meets is the plan's
## trucks sent just ahead of her, and nothing else, whatever the day's number. The walk that
## sends nothing is owed none of the same plans, so the count is the setting's and not the
## plans'.
func _test_a_walk_that_sends_its_own_trucks_is_owed_the_ones_its_plan_left_unplaced(
		t: TestRunner) -> void:
	var truck := Shipped.square_tile_rows().by_id("military_convoy")
	var plans: Array[EventPlan] = [EventPlan.new(truck, Vector2.INF),
			EventPlan.new(truck, Vector2.INF), EventPlan.new(truck, _her() + Vector2.UP * 900.0),
			EventPlan.new(Shipped.square_tile_rows().by_id("cat_dash"), Vector2.INF)]
	for day: int in [1, Tuning.RUN_LENGTH_DAYS]:
		var sends := _started(day, plans, DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN)
		t.check(sends.owed() == 2,
				"day %d: she is owed the two trucks left unplaced (%d)" % [day, sends.owed()])
		var handed: Array[String] = []
		for _tick in 12:
			var due := sends.due(10.0, _her(), Vector2.UP * Tuning.WALK_SPEED)
			if not due.is_empty():
				var def: EventDef = due[0]
				handed.append(def.id())
		var expected: Array[String] = ["military_convoy", "military_convoy"]
		t.check(handed == expected,
				"day %d: what is sent ahead of her is those trucks and nothing else (%s)"
				% [day, handed])
		var nothing := _started(day, plans, DaySpec.DirectorSends.NOTHING)
		t.check(nothing.owed() == 0, "day %d: a walk that sends nothing is owed none of them" % day)

## A director on the street over `plans`, its day `day` started on a stream of its own as
## `sends` says what it may send.
static func _started(day: int, plans: Array[EventPlan], sends: DaySpec.DirectorSends,
		share := 1.0) -> EventDirector:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(day, FakeWalkEvents.new().set_plans(plans), rng, sends, null, 0, share)
	return director

## **The share of the usual wait a walk names is the share of it that passes before the first
## handout** (`DaySpec.handout_wait_share()`, `EventDirector.start_day()`): on one stream, the
## wait a director is handed half of is half the wait of one handed all of it, to a tick.
func _test_a_walk_lets_the_share_of_the_wait_it_names_pass_between_handouts(t: TestRunner) -> void:
	var truck := Shipped.square_tile_rows().by_id("military_convoy")
	var plans: Array[EventPlan] = [EventPlan.new(truck, Vector2.INF)]
	var waits: Array[float] = []
	for share: float in [1.0, 0.5]:
		var director := _started(DAY, plans, DaySpec.DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN,
				share)
		var waited := 0.0
		while waited < EventDirector.AHEAD_INTERVAL.y + 1.0 \
				and director.due(0.25, _her(), Vector2.UP * Tuning.WALK_SPEED).is_empty():
			waited += 0.25
		waits.append(waited)
	t.check(waits[0] >= EventDirector.AHEAD_INTERVAL.x - 0.25,
			"with all of the usual wait the first handout waits it out (%.2fs)" % waits[0])
	t.check(absf(waits[1] - waits[0] * 0.5) <= 0.5,
			"and with half of it half as long (%.2fs against %.2fs)" % [waits[1], waits[0]])

## **A walk whose spec sends nothing** (`DaySpec.director_sends()`, the escape city's) hands the
## director no route bag, owes nothing, rigs nothing and rolls no sprinkled dog, **whatever its day
## number is**: day 1 is the direct boot's, whose ordinary day rigs two dog walkers among her first
## three handouts, and day 14 is a run's, whose ordinary day can owe the charging dog. The same days
## handed the ordinary setting do owe, so the check is not vacuous.
func _test_a_walk_that_sends_nothing_has_nothing_to_hand_out(t: TestRunner) -> void:
	var escape := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)
	var ordinary_owed := {}
	for day: int in [1, Tuning.RUN_LENGTH_DAYS]:
		ordinary_owed[day] = 0
		for seed_value in 12:
			var ordinary := _walked_director(day, seed_value, DaySpec.for_day(day))
			var sends_nothing := _walked_director(day, seed_value, escape)
			ordinary_owed[day] += 1 if ordinary.owed() > 0 else 0
			t.check(sends_nothing.owed() == 0,
					"the escape city owes the director nothing on day %d (seed %d)" % [day, seed_value])
			t.check(sends_nothing.rig_her_route(["dog_walker"] as Array[String], 3).is_empty(),
					"and has no route bag to rig on day %d" % day)
			var handed: Array = []
			for _tick in 30:
				handed.append_array(sends_nothing.due(10.0, _her(),
						Vector2.UP * Tuning.WALK_SPEED))
			t.check(handed.is_empty(),
					"and sends nothing in a long walk on day %d (seed %d)" % [day, seed_value])
	for day: int in ordinary_owed:
		t.check(int(ordinary_owed[day]) > 0,
				"an ordinary day %d owes her something on some seed, so there was one to refuse (%d)"
				% [day, ordinary_owed[day]])

## **Nothing owed as itself comes between day 3's lesson and the street chase's bag**
## (`EventDirector._teach_the_run()`'s `behind`): the lesson's bag of one goes in front of the chase's
## bag of `CHASE_WITHIN`, so the next `1 + CHASE_WITHIN` events handed out must all be the route bag's
## draws, or the chase's marble can fall past them. A day 3 owing the lesson's dog, a row owed as
## itself (the convoy, which is no row of day 3's route bag) and route marbles after it, in that
## order: walking north from her tile, none of the first `1 + CHASE_WITHIN` handed out is the convoy.
## **No real day 3 reaches this today**: nothing on it is owed as itself (the sprinkled dog is owed only
## after the lesson's day, and every director-sent day-3 row is owed as a marble), and the convoy is no
## day-3 row. It guards `behind` for the day something on day 3 is owed as itself.
func _test_on_day_3_nothing_owed_as_itself_comes_between_the_lesson_and_the_chases_bag(
		t: TestRunner) -> void:
	var plans: Array[EventPlan] = [EventPlan.new(Shipped.square_tile_rows().by_id("charging_dog"), Vector2.INF),
			EventPlan.new(Shipped.square_tile_rows().by_id("military_convoy"), Vector2.INF)]
	for _i in 8:
		plans.append(EventPlan.new(Shipped.square_tile_rows().by_id("dog_walker"), Vector2.INF))
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	director.start_day(3, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var handed: Array[String] = []
	var walked := 0.0
	while handed.size() < 1 + EventDirector.CHASE_WITHIN and walked < 400.0:
		var due := director.due(0.1, _her(), Vector2.UP * Tuning.WALK_SPEED)
		if not due.is_empty():
			handed.append((due[0] as EventDef).id())
		walked += 0.1
	t.check(handed.size() == 1 + EventDirector.CHASE_WITHIN and handed[0] == "charging_dog_tutorial"
			and not handed.has("military_convoy"),
			"the lesson's dog first, and the %d after it all drawn from her route's bag (%s)"
			% [EventDirector.CHASE_WITHIN, handed])

## **A day 3 owing few moments is no denser for the street chase** (`EventDirector._rig_the_chase()`):
## its rig is as large as what the day owes beyond the lesson's marble, so a day 3 owing `n` moments
## (the lesson's dog and `n - 1` dog walkers, all marbles of her route's bag) owes `n` once started,
## and walking north from her tile hands out `n`: the lesson's dog first and, where any is left, the
## chase among the rest. A rig of `CHASE_WITHIN` would top the day up to five.
func _test_a_sparse_day_3_is_no_denser_for_the_chase(t: TestRunner) -> void:
	for n: int in [1, 2, 3]:
		var plans: Array[EventPlan] = [EventPlan.new(Shipped.square_tile_rows().by_id("charging_dog"), Vector2.INF)]
		for _i in n - 1:
			plans.append(EventPlan.new(Shipped.square_tile_rows().by_id("dog_walker"), Vector2.INF))
		var director := EventDirector.new(Shipped.square_tile_rows(), _street())
		director.use_way_on(FakeWayOn.new())
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		director.start_day(3, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
		t.check(director.owed() == n, "a day 3 owing %d moments owes %d once started (%d)"
				% [n, n, director.owed()])
		var handed: Array[String] = []
		var walked := 0.0
		while walked < 400.0:
			var due := director.due(0.1, _her(), Vector2.UP * Tuning.WALK_SPEED)
			if not due.is_empty():
				handed.append((due[0] as EventDef).id())
			walked += 0.1
		t.check(handed.size() == n and handed[0] == "charging_dog_tutorial"
				and (n == 1 or handed.has("street_chase")),
				"and hands out %d: the lesson's dog first, the chase among the rest (%s)" % [n, handed])

## **Moments a day `day` owes her route, as marbles of its bag**: the charging dog, which day 3 teaches
## the run with, and six plans of the first of a few common rows that day's bag holds, found by
## starting a director's day with no plans and asking its bag. A day starting with no plans owes
## nothing, and a rig that owes nothing more is not made.
static func _a_days_moments(day: int) -> Array[EventPlan]:
	var asked := EventDirector.new(Shipped.square_tile_rows(), _street())
	asked.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	asked.start_day(day, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var plans: Array[EventPlan] = [EventPlan.new(Shipped.square_tile_rows().by_id("charging_dog"), Vector2.INF)]
	for id: String in ["dog_walker", "cat_dash", "cyclist", "loose_dog"]:
		if asked.route_row(id) != null:
			for _i in 6:
				plans.append(EventPlan.new(Shipped.square_tile_rows().by_id(id), Vector2.INF))
			break
	return plans

## A director on the street with no plans, its day `day` started on a stream of `seed_value`, as
## `spec` says what it may send.
static func _walked_director(day: int, seed_value: int, spec: DaySpec) -> EventDirector:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	director.start_day(day, FakeWalkEvents.new().set_plans(_no_plans()), rng,
			spec.director_sends())
	return director

## Walks her on the street past `ON_HER_WAY_AFTER`, rigs the man shouting as the next marble on her
## route (`just_ahead` as given), and walks on, the clock and her walk's looks ticking together a
## tenth of a second a tick, until his place is laid. Answers `siting`, `director`, the plans her walk
## laid (`moved`) and how many asks the siting had in the first `AHEAD_INTERVAL.x - 1` seconds after the
## rig (`asked_before`).
static func _rigged_walk(just_ahead: bool) -> Dictionary:
	var siting := FakeWalkSiting.new().set_place("homeless_yeller", _her() + Vector2.UP * 500.0)
	var director := _director_with_a_siting(_no_plans(), siting)
	_walk_for(director, EventDirector.ON_HER_WAY_AFTER + 1.0)
	director.rig_her_route(["homeless_yeller"] as Array[String], 1, 0, siting, just_ahead)
	var moved: Array[EventPlan] = []
	var asked_before := 0
	var ticks := int(EventDirector.AHEAD_INTERVAL.x - 1.0) * 10
	for tick in int((EventDirector.AHEAD_INTERVAL.y + 3.0) * 10.0):
		director.due(0.1, _her(), Vector2.UP * Tuning.WALK_SPEED)
		moved.append_array(director.site_what_is_on_her_way(0.1, _her(),
				Vector2.UP * Tuning.WALK_SPEED))
		if tick == ticks - 1:
			asked_before = siting.asked.size()
	return {"siting": siting, "director": director, "moved": moved, "asked_before": asked_before}

# ------------------------------------------------------------ the tutorial route ---

## **A tutorial route whose answers the test sets** (`TutorialRoute`): the whole street is the
## route, the tiles north of `PARK_ROW` are its park, and lesson (3)'s street is the stretch from
## `LESSON_ROWS.x` to `LESSON_ROWS.y`, which she comes to on that stretch alone either way she
## walks, and past which, north, the route runs on toward the park. It has no way along the street
## (`way_toward_her_along()` answers empty), so the dog walker is sent down her line, unless a test
## hands it one (`way`), from the street's far end to its near end; then she comes to the street
## from anywhere south of it on her way to the park.
class FakeTutorialRoute extends TutorialRoute:
	var way := PackedVector2Array()
	## The rows the route does not run over, where the ground touches the park instead: `x` to `y`.
	var beside := Vector2i.ZERO
	## The row of lesson (2)'s street she leaves it by walking north, its last; -1 for a route with no lesson (2).
	var stalls_street_end := -1
	## The point his way is searched from (`the_ground_his_way_may_be_searched_from()`); none for a route whose ground
	## gives no corner past the far end.
	var searched_from := Vector2.INF

	func _init() -> void:
		super(null, null, [] as Array[StreetNetwork.Segment], [] as Array[Vector2i],
				Vector2i(-1, -1), Rect2i())
	## Overrides TutorialRoute.runs_over.
	func runs_over(tile: Vector2i) -> bool:
		return not (tile.y >= beside.x and tile.y < beside.y)
	## Overrides TutorialRoute.touches_its_park.
	func touches_its_park(tile: Vector2i) -> bool:
		return tile.y >= beside.x and tile.y < beside.y
	## Overrides TutorialRoute.has_in_its_park.
	func has_in_its_park(tile: Vector2i) -> bool:
		return tile.y < PARK_ROW
	## Overrides TutorialRoute.is_on_lesson.
	func is_on_lesson(lesson: TutorialLessons.Lesson, tile: Vector2i) -> bool:
		return lesson == TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM \
				and tile.y >= LESSON_ROWS.x and tile.y < LESSON_ROWS.y
	## Overrides TutorialRoute.is_coming_to_lesson.
	func is_coming_to_lesson(lesson: TutorialLessons.Lesson, tile: Vector2i,
			homeward := false) -> bool:
		return is_on_lesson(lesson, tile) or (not way.is_empty()
				and lesson == TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM
				and (tile.y < LESSON_ROWS.x if homeward else tile.y >= LESSON_ROWS.y))
	## Overrides TutorialRoute.steps_short_of.
	func steps_short_of(lesson: TutorialLessons.Lesson, tile: Vector2i) -> int:
		if lesson != TutorialLessons.Lesson.NOISE_PASSED_WIDE or stalls_street_end < 0 \
				or tile.y < stalls_street_end:
			return -1
		return tile.y - stalls_street_end + 1
	## Overrides TutorialRoute.lies_toward_the_park.
	func lies_toward_the_park(lesson: TutorialLessons.Lesson, tile: Vector2i) -> bool:
		return lesson == TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM and tile.y < LESSON_ROWS.y
	## Overrides TutorialRoute.the_ground_his_way_may_be_searched_from.
	func the_ground_his_way_may_be_searched_from(_lesson: TutorialLessons.Lesson) -> Vector2:
		return searched_from
	## Overrides TutorialRoute.way_toward_her_along.
	func way_toward_her_along(_lesson: TutorialLessons.Lesson,
			homeward := false) -> PackedVector2Array:
		if not homeward or way.size() < 2:
			return way
		return PackedVector2Array([way[way.size() - 1], way[0]])

## The row north of which the fake route's park lies.
const PARK_ROW := 6
## The rows of lesson (3)'s street on the fake route: her tile lies in it.
const LESSON_ROWS := Vector2i(30, 40)

## A director on day 1 owing three moments from her route's bag, handed `route` (none for an
## ordinary day 1) before its day starts, as `EventsAhead.start_day()` hands it.
static func _day_one(map: CityMap, route: TutorialRoute, placed: Array[EventPlan] = []) -> EventDirector:
	var director := EventDirector.new(Shipped.square_tile_rows(), map)
	director.use_way_on(FakeWayOn.new())
	director.use_tutorial_route(route)
	var plans: Array[EventPlan] = []
	for _i in 3:
		plans.append(EventPlan.new(Shipped.square_tile_rows().by_id("cat_dash"), Vector2.INF))
	plans.append_array(placed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	director.start_day(1, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	return director

## What the director hands out with her at `tile` walking `way` (north unless given), after
## `seconds` of walking.
static func _handed_at(director: EventDirector, tile: Vector2i, seconds := 30.0,
		way := Vector2.UP) -> String:
	var due := director.due(seconds, _turned(tile, true), way * Tuning.WALK_SPEED)
	return (due[0] as EventDef).id() if due.size() >= 2 else ""

## **On the tutorial route before the park, the director sends lesson (3)'s dog walker and nothing
## else**, however long she walks: nothing on the route short of lesson (3)'s street, the dog walker
## the moment she is on it, and nothing after it while she is still on the route.
func _test_on_the_tutorial_route_only_lesson_threes_dog_walker_comes(t: TestRunner) -> void:
	var director := _day_one(_street(), FakeTutorialRoute.new())
	var before := ""
	for _i in 5:
		before += _handed_at(director, _on_her_sidewalk(70))
	t.check(before == "", "nothing is handed out on the route before lesson (3)'s street (%s)"
			% before)
	t.check(_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1) == "dog_walker",
			"the dog walker is sent the moment she is on lesson (3)'s street")
	var after := ""
	for _i in 5:
		after += _handed_at(director, _on_her_sidewalk(20))
	t.check(after == "", "and nothing else on the route before the park (%s)" % after)

## **What the director will send on her way to the park is said before she walks it** (the opening shot shows
## him, `what_the_route_will_send()`): lesson (3)'s dog walker from his street's far end toward her, on a plan in
## no walk. A director asked and one not asked send him alike, and once he is sent there is none left to say,
## nor on a day with no tutorial route.
func _test_what_the_route_will_send_is_said_before_and_changes_nothing_of_it(t: TestRunner) -> void:
	var route := FakeTutorialRoute.new()
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	route.way = PackedVector2Array([far, _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)])
	var asked := _day_one(_street(), route)
	var said := asked.what_the_route_will_send()
	t.check(said.size() == 1 and said[0].row_id() == "dog_walker" and said[0].placed_at().distance_to(far) < TILE
			and said[0].walks()[said[0].walks().size() - 1].y > far.y,
			"it says the dog walker, coming from the far end of his street")
	asked.what_the_route_will_send()
	var unasked := _day_one(_street(), route)
	var here := _turned(_on_her_sidewalk(HER_ROW), true)
	var one := asked.due(0.1, here, Vector2.UP * Tuning.WALK_SPEED)
	var other := unasked.due(0.1, here, Vector2.UP * Tuning.WALK_SPEED)
	t.check(one.size() >= 2 and other.size() >= 2 and (one[0] as EventDef).id() == (other[0] as EventDef).id()
			and one[1] == other[1] and asked.owed() == unasked.owed(),
			"he is sent as by a director that was not asked")
	t.check(asked.what_the_route_will_send().is_empty(), "and once sent he is not said again")
	t.check(_day_one(_street(), null).what_the_route_will_send().is_empty(), "nor on a day with no such route")

## **The hold reaches the ground that touches the park**, where the route no longer runs: her last
## steps to the grass get no cat and no loose dog while she has not stood in the park, and once she
## has, the same ground runs on the clock like any off the route.
func _test_the_hold_reaches_ground_that_touches_the_park_until_she_has_stood_in_it(
		t: TestRunner) -> void:
	var route := FakeTutorialRoute.new()
	route.beside = Vector2i(PARK_ROW + 2, PARK_ROW + 6)
	var director := _day_one(_street(), route)
	var touching := ""
	for _i in 5:
		touching += _handed_at(director, _on_her_sidewalk(PARK_ROW + 3))
	t.check(touching == "", "nothing is handed out on the sidewalk along the park before she has "
			+ "stood in the park (%s)" % touching)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	t.check(_handed_at(director, _on_her_sidewalk(PARK_ROW + 3), 30.0, Vector2.DOWN) != "",
			"once she has stood in the park the same ground runs on the clock")

## **Once she has stood in the tutorial park, the first handout on her walk home is the rig's
## second dog walker, on lesson (3)'s street**: the route between the park and that street is still
## held, so nothing comes before it, and homeward of it the hold is over. Day one's two dog walkers
## (PLAYTEST-05 6) are lesson (3)'s and that one.
func _test_after_the_park_the_second_dog_walker_comes_first(t: TestRunner) -> void:
	var director := _day_one(_street(), FakeTutorialRoute.new())
	_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	var between := ""
	for _i in 5:
		between += _handed_at(director, _on_her_sidewalk(20), 30.0, Vector2.DOWN)
	t.check(between == "", "nothing is handed out between the park and lesson (3)'s street (%s)"
			% between)
	t.check(_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1, Vector2.DOWN) == "dog_walker",
			"the first handout on the walk home is the second dog walker, on lesson (3)'s street")
	t.check(_handed_at(director, _on_her_sidewalk(60), 30.0, Vector2.DOWN) != "",
			"and homeward of that street the bag runs on the clock")

## **Coming to lesson (3)'s street, its dog walker comes down the line's sidewalk from the street's
## far end** (`EventDirector._down_the_lessons_street()`): sent the moment that end is out of her
## sight and within reach of the centre of her view, so with her view leading her by a tile, as her
## camera leads her in play, it is sent a tile sooner than with the view on her. Created at the far
## end, it walks toward her and on past the street's near end.
func _test_coming_to_lesson_three_the_dog_walker_comes_from_the_streets_far_end(
		t: TestRunner) -> void:
	var on_her := _first_sent_from_the_far_end(0.0)
	var leading := _first_sent_from_the_far_end(float(Tuning.TILE_SIZE))
	t.check(on_her[0] >= LESSON_ROWS.y and leading[0] == on_her[0] + 1,
			"with her view a tile ahead of her it is sent a tile sooner (rows %d, %d)"
			% [on_her[0], leading[0]])
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var near := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	for sent: Array in [on_her, leading]:
		var due: Array = sent[1]
		if due.size() < 2:
			continue
		var path := due[1] as PackedVector2Array
		t.check((due[0] as EventDef).id() == "dog_walker" and path[0].distance_to(far) < TILE,
				"it is the dog walker, created at the street's far end (%v)" % path[0])
		t.check(path[path.size() - 1].y > near.y,
				"and it walks toward her, on past the street's near end (%v)" % path[path.size() - 1])

## **Where part of lesson (3)'s street is already in her view, its dog walker is created at the edge of
## her view, on that street, and not at the far end**, so that he walks into her view and is not a
## street's length of walking from it (`PendingWarning.furthest_out_of_sight_along()`): with her view on
## her and the near end of his street in it, what he is created at is out of that view, further along
## his way than the far end and nearer her than the far end.
func _test_part_of_the_street_in_view_the_dog_walker_is_created_at_the_edge_of_it(
		t: TestRunner) -> void:
	var route := FakeTutorialRoute.new()
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var near := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	route.way = PackedVector2Array([far, near])
	var director := _day_one(_street(), route)
	var her := _turned(_on_her_sidewalk(LESSON_ROWS.y + 3), true)
	var view := VisibleView.around(her, null)
	t.check(view.sees_any(Rect2(near, Vector2.ONE)) and not view.sees_any(Rect2(far, Vector2.ONE)),
			"the near end of his street is in her view and the far end is not")
	var due := director.due(30.0, her, Vector2.UP * Tuning.WALK_SPEED, view)
	t.check(due.size() >= 2, "the dog walker is sent")
	if due.size() < 2:
		return
	var path := due[1] as PackedVector2Array
	var def := due[0] as EventDef
	var footprint := EventFootprints.footprint_of(def)
	t.check(not view.sees_any(Rect2(path[0] + footprint.position, footprint.size)),
			"everything it draws is out of her view where it is created (%v)" % path[0])
	t.check(path[0].y > far.y + TILE and path[0].y < near.y,
			"on his street, nearer her than the far end (%v, the far end %v)" % [path[0], far])

## The dog walker's drawn box relative to his feet, and the footprint his creation is judged by.
static func _his_drawing() -> Rect2:
	return EventFootprints.footprint_of(Shipped.square_tile_rows().by_id("dog_walker"))

## **How far her view stands from lesson (3)'s street's far end when his dog walker is sent**: the placement view's
## near edge (`VisibleView.placement_view()`, the camera's view grown by `margin`) set so that his drawing at the
## far end lies `in_view` px inside it (negative: clear of it), and what the director hands out on its first ask
## with her south of the street, walking north toward it: `{"due", "view"}`. `searched_from` is the route's corner
## past the far end, two tiles on, or none.
static func _sent_with_his_drawing_at_the_far_end_in_view_by(in_view: float, margin := 0.0,
		searched_from := true) -> Dictionary:
	var route := FakeTutorialRoute.new()
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var near := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	route.way = PackedVector2Array([far, near])
	if searched_from:
		route.searched_from = far + Vector2.UP * (TILE * 2.0)
	var director := _day_one(_street(), route)
	var her := _turned(_on_her_sidewalk(LESSON_ROWS.y + 4), true)
	var view := VisibleView.new()
	var edge := far.y + _his_drawing().end.y - in_view
	view.look(Rect2(Vector2(her.x - Tuning.VIEW_HALF_EXTENT.x, edge + margin),
			Tuning.VIEW_HALF_EXTENT * 2.0), null, margin)
	return {"due": director.due(30.0, her, Vector2.UP * Tuning.WALK_SPEED, view), "view": view}

## Whether everything he draws, created at `at`, is out of the placement view.
static func _he_is_out_of_sight_at(view: VisibleView, at: Vector2) -> bool:
	var drawing := _his_drawing()
	return not view.placement_view().intersects(Rect2(at + drawing.position, drawing.size))

## **His drawing at the far end a few px in her view does not hold him back**: the corner past the far end, two tiles
## on, is out of her sight, so he is sent on the first ask there and created on the last point before her view, at its
## edge, with everything he draws out of it, and not refused until she has turned onto his street. Searched from the
## far end, where his drawing is in her view, nothing is sent.
func _test_his_drawing_in_her_view_at_the_far_end_does_not_hold_him_back(t: TestRunner) -> void:
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var sent := _sent_with_his_drawing_at_the_far_end_in_view_by(3.0)
	var due: Array = sent["due"]
	t.check(due.size() >= 2, "with his drawing 3 px in her view at the far end he is sent on the first ask")
	if due.size() < 2:
		return
	var at := (due[1] as PackedVector2Array)[0]
	t.check(_he_is_out_of_sight_at(sent["view"], at),
			"everything he draws is out of her view where he is created (%v)" % at)
	t.check(at.y < far.y,
			"on the corner side of the far end, since the far end itself is in view (%v, the far end %v)" % [at, far])

## **A runner does not hold him back either**: her view's margin grows with her speed
## (`VisibleView.margin_after()`, at `Tuning.RUN_SPEED` a tick's travel), so the margin her placement view stands off
## her camera's view by is wider at a run than at a walk, and his drawing a few px in it at the far end is sent as
## it is at a walk.
func _test_a_runner_does_not_hold_him_back_either(t: TestRunner) -> void:
	var run_margin := VisibleView.margin_after(Tuning.RUN_SPEED / float(Engine.physics_ticks_per_second))
	var sent := _sent_with_his_drawing_at_the_far_end_in_view_by(3.0, run_margin)
	var due: Array = sent["due"]
	t.check(due.size() >= 2, "with the margin of a run (%.1f px) and his drawing 3 px in her placement view he is sent on the first ask"
			% run_margin)
	if due.size() >= 2:
		t.check(_he_is_out_of_sight_at(sent["view"], (due[1] as PackedVector2Array)[0]),
				"everything he draws is out of her view where he is created")

## **A step toward the wall at the mark does not hold him back**: her place across her sidewalk gives her 18 px either
## way (`StreetLattice.sidewalk()` tiles wide, her body `Tuning.PLAYER_BODY_RADIUS` either side), and the look-ahead of
## her camera (`Stroller.CAMERA_LOOK_AHEAD` along her new facing, eased at `Stroller.CAMERA_LOOK_AHEAD_EASE` a second
## over the 0.2 s she takes to cross to the wall) has moved her view by what it eases to in that time, so her view
## stands that far and her room further toward his street than where his drawing at the far end just clears it.
func _test_a_step_toward_the_wall_at_the_mark_does_not_hold_him_back(t: TestRunner) -> void:
	var room := float(_InUse.lattice().sidewalk() * Tuning.TILE_SIZE) * 0.5 - Tuning.PLAYER_BODY_RADIUS
	var eased := 0.0
	for _tick in int(0.2 * float(Engine.physics_ticks_per_second)):
		eased = lerpf(eased, Stroller.CAMERA_LOOK_AHEAD * Stroller.OBLIQUE_Y,
				Stroller.CAMERA_LOOK_AHEAD_EASE / float(Engine.physics_ticks_per_second))
	var sent := _sent_with_his_drawing_at_the_far_end_in_view_by(eased + room)
	var due: Array = sent["due"]
	t.check(due.size() >= 2, "with her view %.0f px nearer his street than where his drawing at the far end clears it, he is sent on the first ask"
			% (eased + room))
	if due.size() >= 2:
		t.check(_he_is_out_of_sight_at(sent["view"], (due[1] as PackedVector2Array)[0]),
				"everything he draws is out of her view where he is created")

## **The edge of her view is found to the step**: with her view moved a px at a time across her 36 px of room
## (18 px either way of where his drawing at the far end just clears it), he is created with everything he draws out of
## her view and no further from its edge than 4 px and the px the siting keeps clear of it
## (`VisibleView.CLEAR_MARGIN`): 4 px of his start is a tenth of a second of his walk, so his thought goes up as late
## on every place she stands at, where a half tile (16 px) puts it a few tenths either way.
func _test_the_edge_of_her_view_is_found_to_the_step(t: TestRunner) -> void:
	var worst := 0.0
	var wrong: Array[float] = []
	var drawing := _his_drawing()
	for in_view in range(-18, 19):
		var sent := _sent_with_his_drawing_at_the_far_end_in_view_by(float(in_view))
		var due: Array = sent["due"]
		if due.size() < 2:
			wrong.append(float(in_view))
			continue
		var view: VisibleView = sent["view"]
		var at := (due[1] as PackedVector2Array)[0]
		var gap := view.placement_view().position.y - (at.y + drawing.end.y)
		worst = maxf(worst, gap)
		if gap < 0.0:
			wrong.append(float(in_view))
	t.check(wrong.is_empty(), "he is sent, out of her view, with her view at every px of her room (wrong at %s)" % [wrong])
	t.check(worst <= 4.0 + VisibleView.CLEAR_MARGIN,
			"and no further from the edge of her view than 4 px and the siting's margin (%.1f px)" % worst)

## **Where the route gives no corner past the far end, he is sent from the far end where it is out of her sight**: the
## search runs from the far end as it does walking home, with the street's near end in her view.
func _test_a_route_with_no_corner_past_the_far_end_sends_him_from_the_far_end(t: TestRunner) -> void:
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var sent := _sent_with_his_drawing_at_the_far_end_in_view_by(-40.0, 0.0, false)
	var due: Array = sent["due"]
	t.check(due.size() >= 2, "with his drawing clear of her view at the far end and no corner past it he is sent")
	if due.size() >= 2:
		var at := (due[1] as PackedVector2Array)[0]
		t.check(at.y >= far.y and _he_is_out_of_sight_at(sent["view"], at),
				"from the far end or his way past it, out of her view (%v, the far end %v)" % [at, far])

## **A run of places out of her sight that the ground stops, not her view, is held to the reach as the
## far end is**: with ground he may not stand on (a stretch of road) two tiles in from the far end of his
## street and all of it out of her sight, he is not sent on the first ask, 650 px or more from his street,
## but once the place the run stops at is within reach of the centre of her view, as without it.
func _test_ground_that_stops_the_run_does_not_skip_the_reach(t: TestRunner) -> void:
	var far := _turned(_on_her_sidewalk(LESSON_ROWS.x), true)
	var near := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	var rows: Array[int] = []
	for blocked: bool in [false, true]:
		var map := _street()
		if blocked:
			map.fill_rect(Rect2i(4, LESSON_ROWS.x + 2, 1, 1), GameEnums.TileType.ROAD)
		var route := FakeTutorialRoute.new()
		route.way = PackedVector2Array([far, near])
		var director := _day_one(map, route)
		var sent_at := -1
		for row in range(LENGTH - 10, LESSON_ROWS.y - 1, -1):
			var her := _turned(_on_her_sidewalk(row), true)
			var due := director.due(30.0, her, Vector2.UP * Tuning.WALK_SPEED,
					VisibleView.around(her, null))
			if due.size() >= 2:
				sent_at = row
				break
		rows.append(sent_at)
	t.check(rows[0] > LESSON_ROWS.y and rows[1] > LESSON_ROWS.y and rows[1] < LENGTH - 10
			and rows[1] >= rows[0] and rows[1] <= rows[0] + 3,
			"with ground he may not stand on two tiles in from the far end he is sent within a few rows of where he is without it, nearer the run's end, and not on the first ask (rows %s)" % [rows])

## **Walking home, the second dog walker is created at the street's far end once it is within the view's
## half diagonal and two tiles of the centre of her view**, with no head start and not at the edge of her
## view where part of the street is in it: the walk home is sent as it was before the first walker's
## head start.
func _test_walking_home_the_dog_walker_is_sent_from_the_far_end_at_the_plain_reach(
		t: TestRunner) -> void:
	var route := FakeTutorialRoute.new()
	route.way = PackedVector2Array([_turned(_on_her_sidewalk(LESSON_ROWS.x), true),
			_turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)])
	var director := _day_one(_street(), route)
	_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	var plain := Tuning.VIEW_HALF_EXTENT.length() + Tuning.TILE_SIZE * 2.0
	var far_end := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	var sent_at := -1
	var path := PackedVector2Array()
	for row in range(PARK_ROW + 2, LESSON_ROWS.x):
		var her := _turned(_on_her_sidewalk(row), true)
		var due := director.due(30.0, her, Vector2.DOWN * Tuning.WALK_SPEED,
				VisibleView.around(her, null))
		if due.size() >= 2:
			sent_at = row
			path = due[1]
			break
	t.check(sent_at >= 0, "the second dog walker is sent walking home")
	if sent_at < 0:
		return
	var her_at := _turned(_on_her_sidewalk(sent_at), true)
	t.check(path[0].distance_to(far_end) < TILE,
			"created at the street's far end (%v, the far end %v)" % [path[0], far_end])
	t.check(far_end.distance_to(her_at) <= plain
			and far_end.distance_to(her_at + Vector2.UP * TILE) > plain,
			"on the first row its far end is within the plain reach (row %d)" % sent_at)

## **Going to the park, lesson (3)'s dog walker is not sent until she is seven tiles short of the end of lesson (2)'s
## street** (`EventDirector.LESSON_WALKER_SEND_TILES`), the stall's, so that his thought goes up as the stall's comes
## down and not in the middle of it: with the stall's street ending ten rows short of where he is sent without the
## rule, he is sent on the row seven short and not the row eight short; walking home the rule is not asked.
func _test_going_to_the_park_the_dog_walker_waits_for_seven_tiles_short_of_the_stalls_street_end(
		t: TestRunner) -> void:
	var free := _first_sent_from_the_far_end(0.0)[0] as int
	var ruled := _first_sent_from_the_far_end(0.0, free - 10)[0] as int
	t.check(free > LESSON_ROWS.y and ruled == free - 4,
			"with the stall's street ending ten rows short of where he is sent unruled (row %d) he is sent on the row seven short of its end (row %d)"
			% [free, ruled])
	var route := FakeTutorialRoute.new()
	route.stalls_street_end = 0
	route.way = PackedVector2Array([_turned(_on_her_sidewalk(LESSON_ROWS.x), true),
			_turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)])
	var director := _day_one(_street(), route)
	_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	var home_sent := false
	for row in range(PARK_ROW + 2, LESSON_ROWS.x):
		var her := _turned(_on_her_sidewalk(row), true)
		home_sent = director.due(30.0, her, Vector2.DOWN * Tuning.WALK_SPEED,
				VisibleView.around(her, null)).size() >= 2
		if home_sent:
			break
	t.check(home_sent, "walking home the second dog walker is sent far more than seven tiles short of that street's end")

## The row she is on, walking north toward lesson (3)'s street on a route with a way along it, when
## its dog walker is first sent, with her view centred `lead` px ahead of her, and what was handed
## then: `[row, due]`, or `[-1, []]` where it is never sent short of the street.
static func _first_sent_from_the_far_end(lead: float, stalls_street_end := -1,
		placed: Array[EventPlan] = [], map: CityMap = null) -> Array:
	var route := FakeTutorialRoute.new()
	route.stalls_street_end = stalls_street_end
	route.way = PackedVector2Array([_turned(_on_her_sidewalk(LESSON_ROWS.x), true),
			_turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)])
	var director := _day_one(map if map != null else _street(), route, placed)
	for row in range(LENGTH - 10, LESSON_ROWS.y - 1, -1):
		var her := _turned(_on_her_sidewalk(row), true)
		var due := director.due(30.0, her, Vector2.UP * Tuning.WALK_SPEED,
				VisibleView.around(her + Vector2.UP * lead, null))
		if due.size() >= 2:
			return [row, due]
	return [-1, []]

## **Going to the park, a plan beside the place he is created at does not hold lesson (3)'s dog walker back.** A
## café that keeps no field clear stands closer than `EventScheduler.EVENT_SPACING_ANY` to where he is created
## without it: he is sent on the same row, at the same first point, as with nothing standing, and not three seconds
## late once she is on his street (`clear_to_go_on()` asks the doors and the kept fields, not the start's spacing).
func _test_going_to_the_park_a_plan_beside_the_place_he_is_created_at_does_not_hold_him_back(
		t: TestRunner) -> void:
	var open := _first_sent_from_the_far_end(0.0)
	var open_due := open[1] as Array
	if open_due.size() < 2:
		t.check(false, "he is sent with nothing standing")
		return
	var start := (open_due[1] as PackedVector2Array)[0]
	var beside := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), start + Vector2(0.75 * TILE, 0.0))
	t.check(beside.distance_from(start) < EventScheduler.EVENT_SPACING_ANY and not beside.keeps_its_field_clear(),
			"the café stands within the start's spacing and keeps no field clear")
	var placed: Array[EventPlan] = [beside]
	var sent := _first_sent_from_the_far_end(0.0, -1, placed)
	var due := sent[1] as Array
	t.check(sent[0] == open[0] and due.size() >= 2
			and ((due[1] as PackedVector2Array)[0]).is_equal_approx(start),
			"he is sent on the same row at the same first point (row %s, %s)" % [sent[0], open[0]])

## **Walking home, the same plan still holds him back**: the walk home keeps what every sent row keeps, since he is
## created at the far end with the whole street between them and asked again every `LESSON_SEND_RETRY`.
func _test_walking_home_the_same_plan_still_holds_him_back(t: TestRunner) -> void:
	# Walking home he is created at the end of his street she comes to last, the south end.
	var far_end := _turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)
	var beside := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), far_end + Vector2(0.75 * TILE, 0.0))
	var placed: Array[EventPlan] = [beside]
	t.check(_sent_walking_home(placed).is_empty() and not _sent_walking_home([]).is_empty(),
			"walking home he is sent with nothing standing, and not with a café beside the far end")

## What the director hands out for lesson (3)'s dog walker on her walk home, with `placed` standing: the first
## due that sends him, walking south from the park, or empty.
static func _sent_walking_home(placed: Array[EventPlan]) -> Array:
	var route := FakeTutorialRoute.new()
	route.way = PackedVector2Array([_turned(_on_her_sidewalk(LESSON_ROWS.x), true),
			_turned(_on_her_sidewalk(LESSON_ROWS.y - 1), true)])
	var director := _day_one(_street(), route, placed)
	_handed_at(director, _on_her_sidewalk(HER_ROW), 0.1)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	for row in range(PARK_ROW + 2, LESSON_ROWS.x):
		var her := _turned(_on_her_sidewalk(row), true)
		var due := director.due(30.0, her, Vector2.DOWN * Tuning.WALK_SPEED, VisibleView.around(her, null))
		if due.size() >= 2:
			return due
	return []

## **Going to the park, the send still asks the day's rule: a field kept clear across his way refuses him.** What
## stays asked of the send once the start's spacing is not: a lethal row's field across his street.
func _test_going_to_the_park_a_field_kept_clear_across_his_way_still_refuses_him(t: TestRunner) -> void:
	var middle := _turned(_on_her_sidewalk((LESSON_ROWS.x + LESSON_ROWS.y) / 2), true)
	var field := EventPlan.new(_lethal_by_hand(120.0), middle + Vector2(TILE, 0.0))
	t.check(field.keeps_its_field_clear(), "a lethal row that is no wall keeps its field clear")
	var placed: Array[EventPlan] = [field]
	var sent := _first_sent_from_the_far_end(0.0, -1, placed)
	t.check((sent[1] as Array).is_empty() and not (_first_sent_from_the_far_end(0.0)[1] as Array).is_empty(),
			"he is sent with nothing standing and not with a field kept clear across his street")

## **Going to the park he is never created inside a thing.** The point he is created at with nothing standing
## has the tiles round it shut as a solid body shuts them (`WorldMap.obstruct_tiles()`): no route he is handed starts
## on a shut tile, whatever row she is on. The start's spacing from a placed plan no longer guards this for him
## (`clear_to_go_on()` does not ask it); the search for his start does, by skipping ground a body shuts, so this case
## holds the search and not `Navigator.trim()` (the next case holds the trim).
func _test_going_to_the_park_he_is_not_created_on_a_tile_a_solid_body_shuts(t: TestRunner) -> void:
	var open_due := _first_sent_from_the_far_end(0.0)[1] as Array
	if open_due.size() < 2:
		t.check(false, "he is sent with nothing standing")
		return
	var start := (open_due[1] as PackedVector2Array)[0]
	var map := _street()
	var tile := map.world_to_tile(start)
	var body: Array[Vector2i] = []
	for across in range(-1, 2):
		for along in range(-1, 2):
			body.append(tile + Vector2i(across, along))
	map.obstruct_tiles(1, body)
	t.check(map.is_obstructed(tile), "the tile he is created at is shut")
	var due := _first_sent_from_the_far_end(0.0, -1, [], map)[1] as Array
	t.check(due.size() < 2 or not map.is_obstructed(map.world_to_tile((due[1] as PackedVector2Array)[0])),
			"no route he is handed starts on a shut tile")

## **Going to the park the route he is handed stops short of a solid body on his way**: the tiles round a point six
## tiles along his street from where he is created are shut: he is not sent, or his route ends before them. It is
## `Navigator.trim()`'s cut (the send hands it the route it builds); the search for his start skips shut ground too, so
## this is the case in which the trim is the only guard.
func _test_going_to_the_park_his_route_stops_short_of_a_solid_body_on_his_way(t: TestRunner) -> void:
	var open_due := _first_sent_from_the_far_end(0.0)[1] as Array
	if open_due.size() < 2:
		t.check(false, "he is sent with nothing standing")
		return
	var open_path := open_due[1] as PackedVector2Array
	var start := open_path[0]
	var along := start.direction_to(open_path[open_path.size() - 1])
	var ahead := start + along * float(TILE) * 6.0
	var map := _street()
	var tile := map.world_to_tile(ahead)
	var body: Array[Vector2i] = []
	for across in range(-1, 2):
		for further in range(-1, 2):
			body.append(tile + Vector2i(across, further))
	map.obstruct_tiles(1, body)
	var due := _first_sent_from_the_far_end(0.0, -1, [], map)[1] as Array
	if due.size() < 2:
		t.check(true, "he is not sent with a solid body in his way")
		return
	var path := due[1] as PackedVector2Array
	var reaches := start.distance_to(path[path.size() - 1])
	t.check(reaches < float(TILE) * 6.0,
			"a route he is handed is cut before the solid (%.0f px of the %.0f to it)" % [reaches, float(TILE) * 6.0])

## **Going to the park the dog walker handed out stops to look at the pram, and walking home he does not.** The
## scope of the stop: the row the director hands out for lesson (3) on the way out answers a stop and the one handed
## out after the park answers none, so the catalogue's row and every other dog walker walk as they did.
func _test_going_to_the_park_the_dog_walker_handed_out_stops_to_look_and_walking_home_he_does_not(
		t: TestRunner) -> void:
	var out := _first_sent_from_the_far_end(0.0)[1] as Array
	var home := _sent_walking_home([])
	t.check(out.size() >= 2 and home.size() >= 2, "he is sent both ways")
	if out.size() < 2 or home.size() < 2:
		return
	t.check((out[0] as EventDef).route().looks_for() > 0.0 and (home[0] as EventDef).route().looks_for() == 0.0
			and Shipped.square_tile_rows().by_id("dog_walker").route().looks_for() == 0.0,
			"going to the park his row stops to look; walking home it does not, nor does the catalogue's")


## **A route with nothing rigged hands out nothing while she is on it before the park, and runs its
## bag from the park on** (day 2's, which teaches no lesson (3)): handed a route whose lesson answers
## are all false, the director sends no dog walker anywhere, holds the bag on the route and on the
## ground that touches the park until she has stood in the park, and then runs it on the clock on her
## walk home as on any ground.
func _test_a_route_with_nothing_rigged_hands_out_nothing_before_the_park(t: TestRunner) -> void:
	var director := EventDirector.new(Shipped.square_tile_rows(), _street())
	director.use_way_on(FakeWayOn.new())
	director.use_tutorial_route(_BareRoute.new())
	var plans: Array[EventPlan] = []
	for _i in 3:
		plans.append(EventPlan.new(Shipped.square_tile_rows().by_id("cat_dash"), Vector2.INF))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	director.start_day(2, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var before := ""
	for _i in 5:
		before += _handed_at(director, _on_her_sidewalk(70))
		before += _handed_at(director, _on_her_sidewalk(HER_ROW), 0.1)
	t.check(before == "", "nothing is handed out on the route before the park, lesson (3)'s "
			+ "street included (%s)" % before)
	director.due(0.1, _turned(_on_her_sidewalk(PARK_ROW - 2), true), Vector2.ZERO)
	t.check(_handed_at(director, _on_her_sidewalk(20), 30.0, Vector2.DOWN) != "",
			"once she has stood in the park the bag runs on the clock on the way home")

## A fake route that teaches no lesson: every answer about a lesson's street is false.
class _BareRoute extends FakeTutorialRoute:
	## Overrides test_event_director.FakeTutorialRoute.is_on_lesson.
	func is_on_lesson(_lesson: TutorialLessons.Lesson, _tile: Vector2i) -> bool:
		return false
	## Overrides test_event_director.FakeTutorialRoute.is_coming_to_lesson.
	func is_coming_to_lesson(_lesson: TutorialLessons.Lesson, _tile: Vector2i,
			_homeward := false) -> bool:
		return false
	## Overrides test_event_director.FakeTutorialRoute.lies_toward_the_park.
	func lies_toward_the_park(_lesson: TutorialLessons.Lesson, _tile: Vector2i) -> bool:
		return false

## **An ordinary day 1, with no tutorial route, is not held**: the first handout comes on the
## clock's turn wherever she walks.
func _test_an_ordinary_day_one_is_not_held(t: TestRunner) -> void:
	var director := _day_one(_street(), null)
	t.check(_handed_at(director, _on_her_sidewalk(70)) != "",
			"a handout comes on the clock with no tutorial route")

## **The schoolchildren run down her sidewalk from day 2 to day 7** *(minty-hedgehog 13)*: a row of
## her route's bag on each of those days, and on neither side of them, day 1, when the streets have
## only the first lessons, nor day 8, when the streets keep a fifth of their people.
func _test_the_schoolchildren_are_in_her_routes_bag_from_day_2_to_7(t: TestRunner) -> void:
	var wrong: Array[int] = []
	for day in range(1, 9):
		var director := EventDirector.new(Shipped.square_tile_rows(), _street())
		director.use_way_on(FakeWayOn.new())
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		director.start_day(day, FakeWalkEvents.new().set_plans(_no_plans()), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
		var held := director.route_row("schoolchildren") != null
		if held != (day >= 2 and day <= 7):
			wrong.append(day)
	t.check(wrong.is_empty(), "her route's bag holds the schoolchildren on days 2 to 7 and no other"
			+ ("" if wrong.is_empty() else " (wrong on days %s)" % str(wrong)))

## **The street chase is rigged on day 3 alone** *(minty-hedgehog 13; `EventDirector._rig_the_chase()`)*:
## each day owing the moments `_a_days_moments()` gives it, on day 3 the bag behind the lesson's bag
## of one is the street chase's, `CHASE_WITHIN` marbles holding it; on every other day of the run no
## bag holds it, and under `--force`, which hands out the forced row and nothing else, nothing is
## rigged on day 3 either.
func _test_the_street_chase_is_rigged_on_day_3_alone(t: TestRunner) -> void:
	var wrong: Array[String] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var director := EventDirector.new(Shipped.square_tile_rows(), _street())
		director.use_way_on(FakeWayOn.new())
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		director.start_day(day, FakeWalkEvents.new().set_plans(_a_days_moments(day)), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
		var bag := director.route_bag()
		if bag.left() > 0 and bag.bag_in_front() == ["charging_dog"]:
			bag.skip(1)
		var behind := bag.bag_in_front() if bag.left() > 0 else []
		# The rig may also take the ordinary bag's own street chase marble among its others.
		var rigged := behind.count("street_chase") >= 1 \
				and behind.size() == EventDirector.CHASE_WITHIN
		if rigged != (day == 3):
			wrong.append("day %d: %s" % [day, behind])
	t.check(wrong.is_empty(), "the street chase's bag stands behind the lesson on day 3 and nowhere "
			+ "else" + ("" if wrong.is_empty() else " (%s)" % "; ".join(wrong)))
	var forced := _director(_street(), "cyclist", _no_plans())
	var forced_three := EventDirector.new(Shipped.square_tile_rows(), _street())
	forced_three.use_way_on(FakeWayOn.new())
	forced_three.force("cyclist", 1.0)
	var rng_three := RandomNumberGenerator.new()
	rng_three.seed = 5
	forced_three.start_day(3, FakeWalkEvents.new().set_plans(_no_plans()), rng_three, DaySpec.DirectorSends.THE_DAYS_ROWS)
	t.check(forced_three.route_bag().left() == 0 and forced.route_bag().left() == 0,
			"under --force nothing is rigged into her route's bag, day 3 included")
