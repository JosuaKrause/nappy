extends RefCounted
## The hints' watchers (`HintWatcher`'s implementations under `src/player/hints/`), each asked what
## the game asks it: a walk begun with the route, then a frame of her position and heading. One
## suite for the family, each case building only the watcher it names over fakes: the map is a
## stand-in answering the tile types laid on it and the holds and closures set on it, the events
## answer the bodies and doors set on them, the view what it is told it sees, and the sources the
## carets they are given. The crossing search is the real `NearestCrossing` over the fake map, a
## plain search the zebra's and the street's watchers share.

## A map whose tiles are the ones laid on it, and a building elsewhere; closures and the streets
## held for a body across them are the tiles set on it.
class _Ground extends CityMap:
	var _ground := {}
	var _closed := {}
	var _barred := {}
	var _fenced := {}

	func _init() -> void:
		super(Lattices.game())

	func lay(tile: Vector2i, type: GameEnums.TileType) -> void:
		_ground[tile] = type

	func close(tile: Vector2i) -> void:
		_closed[tile] = true

	func bar(tile: Vector2i) -> void:
		_barred[tile] = true

	## Closes `tile` as ground of the day's fenced park.
	func fence(tile: Vector2i) -> void:
		close(tile)
		_fenced[tile] = true

	## Overrides CityMap.tile_at.
	func tile_at(tile: Vector2i) -> GameEnums.TileType:
		return _ground.get(tile, GameEnums.TileType.BUILDING)

	## Overrides CityMap.is_closed.
	func is_closed(tile: Vector2i) -> bool:
		return _closed.has(tile)

	## Overrides CityMap.is_in_the_fenced_park.
	func is_in_the_fenced_park(tile: Vector2i) -> bool:
		return _fenced.has(tile)

	## Overrides CityMap.is_barred_at.
	func is_barred_at(tile: Vector2i) -> bool:
		return _barred.has(tile)

## A route that runs over the three tile columns from `x` on, down from row 0 (a street three tiles
## wide, flat across and counting its steps down it), passes `junctions`, has its park at `park`, is
## beside the park on the ground of `beside`, and leads on down the column by `onward`.
class _Route extends TutorialRoute:
	const WIDTH := 3
	var _x := 0
	var _park := Rect2i()
	var _beside := Rect2i()
	var onward := Vector2i.DOWN

	func _init(x: int, park: Rect2i, junctions: Array[Vector2i] = [], park_block := Vector2i.ZERO,
			beside := Rect2i(), remembered_park := Rect2i()) -> void:
		super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true),
				[] as Array[StreetNetwork.Segment], junctions, park_block, Rect2i(), null,
				[] as Array[StreetNetwork.Segment], remembered_park)
		_x = x
		_park = park
		_beside = beside

	## Overrides TutorialRoute.is_beside_its_park.
	func is_beside_its_park(tile: Vector2i) -> bool:
		return _beside.has_point(tile)

	## Overrides TutorialRoute.runs_over.
	func runs_over(tile: Vector2i) -> bool:
		return _x >= 0 and tile.x >= _x and tile.x < _x + WIDTH and tile.y >= 0

	## Overrides TutorialRoute.steps_along.
	func steps_along(tile: Vector2i) -> int:
		return tile.y if runs_over(tile) else -1

	## Overrides TutorialRoute.way_on.
	func way_on(tile: Vector2i) -> Vector2i:
		return onward if runs_over(tile) else Vector2i.ZERO

	## The park's way in from beside it (its last box and end cell): to the right.
	##
	## Overrides TutorialRoute.way_to_park.
	func way_to_park(tile: Vector2i) -> Vector2i:
		var step := way_on(tile)
		return step if step != Vector2i.ZERO else (Vector2i.RIGHT if _beside.has_point(tile) else Vector2i.ZERO)

	## Overrides TutorialRoute.has_in_its_park.
	func has_in_its_park(tile: Vector2i) -> bool:
		return _park.has_point(tile)

## A live solid body as far as the turn-back bubble asks of one: where it stands, how far it
## stops her and the one piece of ground shape it holds her off with.
class _Body extends FakeEvent:
	var _piece: StandingPiece
	var _names: Array[StringName] = []
	var _barrier := false

	func _init(at: Vector2, reach: float, shape: GroundShape, axis: Vector2,
			names: Array[StringName]) -> void:
		body_at = at
		solid_extent = reach
		_piece = StandingPiece.new(at, shape, axis, TileGrid.even())
		_names = names
		solid = true

	## Makes the body a checkpoint's hut she may walk through.
	func be_a_hut() -> void:
		inspecting = true

	## Makes the body a checkpoint's boom.
	func be_a_boom() -> void:
		boom = true

	## Makes the body a roadblock: a piece of a street held, which no hut or boom is.
	func be_a_roadblock() -> void:
		_barrier = true

	## Overrides EventInstance.counts_as_one_barrier.
	func counts_as_one_barrier() -> bool:
		return _barrier or inspecting or boom

	## Overrides FakeEvent.silhouette.
	func silhouette() -> Array[StringName]:
		return _names

	## Overrides EventInstance.standing_pieces.
	func standing_pieces() -> Array[StandingPiece]:
		return [_piece] as Array[StandingPiece]

## A way to the route that answers what the case sets, and keeps what it was asked: the tile and
## heading of its last `toward()`, how many tiles it was asked the distance of, and the route its walk
## began with.
class _WayIn extends WayToRoute:
	var way := Vector2i.LEFT
	var steps := 3
	var from_tile := Vector2i.ZERO
	var facing := Vector2.ZERO
	var asked_steps := 0
	var began_with: TutorialRoute = null

	func _init() -> void:
		super(null)

	## Overrides WayToRoute.begin_walk.
	func begin_walk(route: TutorialRoute) -> void:
		began_with = route

	## Overrides WayToRoute.steps_from.
	func steps_from(_tile: Vector2i) -> int:
		asked_steps += 1
		return steps

	## Overrides WayToRoute.toward.
	func toward(tile: Vector2i, heading: Vector2) -> Vector2i:
		from_tile = tile
		facing = heading
		return way

## The streets shut today as the case sets them: every street or none is shut (`shut`), the tile asked of last
## kept, and a body shuts its street unless its tile is set open.
class _Shut extends ShutStreets:
	var shut := false
	var asked_at := Vector2i.ZERO
	var open_tiles := {}

	func _init(is_shut_now := false) -> void:
		super(null)
		shut = is_shut_now

	## Overrides ShutStreets.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		asked_at = tile
		return shut

	## Overrides ShutStreets.shuts_its_street.
	func shuts_its_street(tile: Vector2i) -> bool:
		return not open_tiles.has(tile)

## A way back that answers what the case sets and keeps what it is told: the tiles she stood on, the
## barriers it was asked the way back from, the walks begun. Every street runs along `axis`.
class _Way extends WayBack:
	var back := Vector2i.ZERO
	var axis := Vector2i.ZERO
	var stood_on: Array[Vector2i] = []
	var asked_for: Array[Vector2i] = []
	var walks := 0

	func _init(along: Vector2i, toward: Vector2i) -> void:
		super(null, null)
		axis = along
		back = toward

	## Overrides WayBack.begin_walk.
	func begin_walk() -> void:
		walks += 1

	## Overrides WayBack.walked.
	func walked(tile: Vector2i) -> void:
		stood_on.append(tile)

	## Overrides WayBack.from.
	func from(barrier: Vector2i) -> Vector2i:
		asked_for.append(barrier)
		return back

	## Overrides WayBack.runs_along.
	func runs_along(_tile: Vector2i) -> Vector2i:
		return axis

## A door in sight, shown small as the names set on it.
class _Door extends FakeEvent:
	var _names: Array[StringName] = []
	## Whether it has held her (`has_chatted()`): she has walked through it.
	var held := false

	func _init(names: Array[StringName], called := &"") -> void:
		_names = names
		if called != &"":
			thought_spec = ThoughtSpec.none().called(called)

	## Overrides FakeEvent.silhouette.
	func silhouette() -> Array[StringName]:
		return _names

	## Overrides EventInstance.has_chatted.
	func has_chatted() -> bool:
		return held

## The names of a skip's silhouette: the picture of a body the suite stands.
const CART: Array[StringName] = [&"events/food_cart"]

## Events whose solid bodies stand at the points set on them, and whose doors in sight are set.
class _Events extends EventManager:
	var _bodies: Array[_Body] = []
	var _doors: Array[EventInstance] = []
	var _in_sight: Array[EventInstance] = []

	## Stands a solid body at `at`: a disc of `reach` radius, or the `shape` given (a long van), lying
	## along `axis`, that stops her within `reach` of its centre.
	func stand_a_body(at: Vector2, reach := 0.0, shape: GroundShape = null, axis := Vector2.RIGHT,
			names: Array[StringName] = CART) -> void:
		var piece_shape := shape if shape != null else GroundShape.point(reach)
		_bodies.append(_Body.new(at, reach, piece_shape, axis, names))

	## Stands a checkpoint's hut at `at`, or its boom.
	func stand_a_hut(at: Vector2, boom := false) -> void:
		stand_a_body(at)
		var door: _Body = _bodies.back()
		if boom:
			door.be_a_boom()
		else:
			door.be_a_hut()

	## Stands a roadblock at `at`, reaching as far as a body that shuts a sidewalk from its curb-side tile
	## (`_shutting_a_sidewalk()`).
	func stand_a_roadblock(at: Vector2) -> void:
		stand_a_body(at, Lattices.px_at(Vector2(1.5, 0.0)).x - 8.0)
		var block: _Body = _bodies.back()
		block.be_a_roadblock()

	## Overrides EventManager._notification.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for body in _bodies:
				body.free()

	func show_doors(doors: Array[EventInstance]) -> void:
		_doors = doors

	## Overrides EventManager.bodies_on.
	func bodies_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in _bodies:
			if stretch.grow(body.solid_reach()).has_point(body.body_position()):
				found.append(body)
		return found

	## Sets the things in sight, each wholly in view.
	func show_things(things: Array[EventInstance]) -> void:
		_in_sight = things

	## Overrides EventManager.rows_in_sight.
	func rows_in_sight() -> Array[EventInstance]:
		return _in_sight

	## Overrides EventManager.sees_plainly.
	func sees_plainly(_instance: EventInstance) -> bool:
		return true

	## Overrides EventManager.sees_half_of.
	func sees_half_of(_instance: EventInstance) -> bool:
		return true

	## Overrides EventManager.bodies_centred_on.
	func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in _bodies:
			if stretch.has_point(body.body_position()):
				found.append(body)
		return found

	## Overrides EventManager.sees.
	func sees(_world_position: Vector2) -> bool:
		return true

	## Overrides EventManager.doors_in_sight.
	func doors_in_sight() -> Array[EventInstance]:
		return _doors

## A view that sees only the points and the rects set on it.
class _View extends VisibleView:
	var _seen: Array[Vector2] = []
	var _seen_rects: Array[Rect2] = []

	func show(point: Vector2) -> void:
		_seen.append(point)

	func show_rect(rect: Rect2) -> void:
		_seen_rects.append(rect)

	func hide_rects() -> void:
		_seen_rects.clear()

	## Overrides VisibleView.sees.
	func sees(point: Vector2) -> bool:
		return point in _seen

	## Overrides VisibleView.sees_any.
	func sees_any(rect: Rect2) -> bool:
		for seen in _seen_rects:
			if seen.intersects(rect):
				return true
		return false

## What answers which doors are on her way: every one but those set off it (`SeenThings.is_a_door_on_her_way()`).
class _OnHerWay extends SeenThings:
	var off_it: Array[EventInstance] = []

	func _init() -> void:
		super(null, null, null)

	## Overrides SeenThings.is_a_door_on_her_way.
	func is_a_door_on_her_way(door: EventInstance, _frame: HintFrame) -> bool:
		return not off_it.has(door)

## The far sidewalk's first tile across a street running up the screen, counted from the street's first: the tile
## past its road.
static func _far() -> int:
	return Lattices.up().road_end()

func run(t: TestRunner) -> void:
	_test_walking_the_route_toward_the_park_asks_nothing(t)
	_test_walking_the_route_backwards_asks_after_back_tiles(t)
	_test_off_the_route_asks_after_a_moment_with_the_ways_direction(t)
	_test_a_bubble_on_a_shut_street_says_so_in_its_case(t)
	_test_it_does_not_ask_while_she_walks_the_arrows_way(t)
	_test_turn_back_points_the_way_back_answers(t)
	_test_turn_back_is_not_over_on_the_tick_it_asks_after_a_slide(t)
	_test_turn_back_states_the_candidate_and_judges_the_press_that_stands(t)
	_test_turn_back_comes_down_once_she_walks_away(t)
	_test_turn_back_from_a_box_comes_down_when_she_walks_across_it_or_along_the_arrow(t)
	_test_turn_back_asks_with_no_arrow_at_a_barrier_on_no_street(t)
	_test_turn_back_hands_her_tile_and_the_walk_to_the_way_back(t)
	_test_one_bubble_a_time_she_goes_wrong(t)
	_test_a_walk_back_that_steps_off_the_start_is_one_time(t)
	_test_the_bubble_is_obsolete_when_she_does_what_it_asks(t)
	_test_the_arrow_she_follows_back_onto_the_route_is_never_untrue(t)
	_test_back_to_the_route_stops_in_the_park_until_the_next_walk(t)
	_test_beside_the_park_nothing_asks(t)
	_test_the_watcher_hands_her_piece_her_tile_and_heading(t)
	_test_no_route_no_bubble(t)
	_test_the_zebra_asks_on_the_road_with_a_crossing_near(t)
	_test_the_zebra_stays_down_off_the_route_before_the_park(t)
	_test_the_zebra_neither_asks_nor_stays_while_she_uses_the_crosswalk(t)
	_test_cross_the_street_neither_asks_nor_stays_while_she_crosses(t)
	_test_cross_the_street_stands_walking_straight_on_through_a_junction_and_is_obsolete_crossing_from_it(t)
	_test_cross_the_street_keeps_the_street_it_went_up_on_while_she_crosses_it_from_the_corner(t)
	_test_the_way_to_the_park_asks_at_the_start_and_when_the_park_comes_into_view(t)
	_test_a_walked_again_route_asks_nothing_at_the_start(t)
	_test_the_way_to_the_park_points_the_routes_next_step_on_day_one_only(t)
	_test_the_park_cloud_takes_the_arrow_of_the_next_step_each_tick_it_stands(t)
	_test_a_walk_beginning_clears_the_park_clouds_note(t)
	_test_the_game_leading_her_out_of_her_door_does_not_silence_the_start(t)
	_test_turn_back_waits_until_she_has_pressed_into_a_closure(t)
	_test_turn_back_is_silent_short_of_a_sealed_side_street(t)
	_test_turn_back_asks_when_she_is_stopped_by_a_seal(t)
	_test_turn_back_counts_the_press_afresh_after_a_break(t)
	_test_turn_back_answers_to_a_closing_body_only(t)
	_test_turn_back_is_not_hidden_by_a_body_that_closes_nothing(t)
	_test_turn_back_asks_nothing_for_a_long_body_beside_her_line(t)
	_test_a_press_names_the_body_that_closes_its_street(t)
	_test_cross_the_street_asks_when_her_sidewalk_is_closed_and_the_far_one_open(t)
	_test_cross_the_street_asks_nothing_when_a_loud_thing_is_on_the_far_stretch(t)
	_test_cross_the_street_looks_only_as_far_as_her_way_goes_on_along_her_street(t)
	_test_cross_the_street_points_across_from_each_of_the_four_sidewalks(t)
	_test_cross_the_street_does_not_answer_a_checkpoint_piece(t)
	_test_cross_the_street_answers_a_roadblock_with_the_far_sidewalk_open(t)
	_test_the_crosswalk_is_laid_the_way_the_street_she_stands_on_runs(t)
	_test_the_chalk_mark_asks_once_a_walk_when_it_comes_into_view(t)
	_test_head_home_asks_while_the_baby_sleeps(t)
	_test_head_home_asks_nothing_on_a_walk_begun_asleep(t)
	_test_head_homes_arrow_is_the_next_step_from_where_she_stands(t)
	_test_head_homes_symbol_stands_alone_for_a_second_at_least(t)
	_test_head_homes_arrow_is_a_turn_where_home_lies_behind_her(t)
	_test_head_homes_standing_arrow_follows_the_way_she_faces(t)
	_test_head_homes_arrow_goes_untrue_once_she_woke_and_walks_elsewhere(t)
	_test_the_hut_asks_for_a_door_she_has_not_met(t)
	_test_the_hut_thought_is_held_to_a_door_on_her_way(t)
	_test_the_hut_watcher_calls_a_hut_a_hut(t)
	_test_the_hut_asks_only_for_a_thing_with_a_picture(t)
	_test_a_hut_that_has_held_her_asks_nothing(t)
	_test_cross_the_street_is_not_for_a_body_she_can_pass_or_one_beside_her_sidewalk(t)
	_test_a_seen_thing_is_asked_by_the_watcher_for_its_cases_and_place(t)
	_test_a_thing_to_cross_for_is_asked_once_she_has_turned_into_its_street(t)
	_test_a_thing_to_cross_for_names_the_way_across_slim_or_back_by_her_heading(t)
	_test_no_other_case_of_a_thing_seen_names_a_way(t)
	_test_the_arrow_of_a_thing_to_cross_for_is_over_when_crossing_is_no_longer_the_answer(t)
	_test_an_arrow_that_came_off_stays_off_for_that_cloud(t)
	_test_the_arrow_of_a_thing_to_cross_for_stays_while_she_follows_it(t)
	_test_the_arrow_stays_on_a_day_with_no_route_as_she_turns_toward_the_far_side(t)
	_test_a_cross_thought_stands_while_she_walks_along_her_street_through_a_junctions_stripes(t)
	_test_a_cross_thought_is_obsolete_while_she_crosses_its_street_on_its_stripes(t)
	_test_the_zebra_stays_down_for_a_crossing_a_thought_sent_her_on(t)
	_test_the_leave_to_cross_ends_past_the_thing_or_after_one_crossing(t)
	_test_a_seen_things_thought_is_counted_named_and_spent(t)
	_test_a_seen_things_thought_is_obsolete_once_it_is_out_of_her_view(t)
	_test_a_seen_things_thought_comes_back_only_for_what_she_sees_ahead(t)
	_test_a_keep_away_thought_ends_once_she_has_crossed(t)
	_test_a_seen_things_thought_is_obsolete_only_when_she_does_it_or_it_is_behind_her(t)
	_test_a_thing_that_goes_away_while_its_thought_stands_is_still_given_back(t)
	_test_each_watcher_names_the_thing_it_is_about(t)

## **How far a body standing in the middle of a sidewalk's curb-side tile reaches when it is to shut that sidewalk**: to 8 px
## short of the sidewalk's frontage (40 px on a sidewalk of 64), so it leaves her less room than her body on either side.
static func _shutting_a_sidewalk() -> float:
	return Lattices.px_at(Vector2(1.5, 0.0)).x - 8.0

func _frame_at(tile: Vector2i, seconds := 0.1, heading := Vector2.RIGHT) -> HintFrame:
	return HintFrame.new(Lattices.px_at(Vector2(tile) + Vector2(0.5, 0.5)), heading, seconds)

func _back_to(route: TutorialRoute, way: WayToRoute = null, streets: ShutStreets = null) -> BackToRouteWatcher:
	var watcher := BackToRouteWatcher.new(_Ground.new(), way if way != null else _WayIn.new(),
			streets if streets != null else _Shut.new())
	watcher.begin_walk(route)
	return watcher

## A tick at `tile` of `seconds`, facing `heading`: the order `HintWatch` runs a watcher in, `asks()`
## then `is_over()`, the answer `asks()` gave.
func _tick(watcher: BackToRouteWatcher, tile: Vector2i, seconds := 0.1, heading := Vector2.RIGHT) -> bool:
	var frame := _frame_at(tile, seconds, heading)
	var asked := watcher.asks(frame)
	watcher.is_over(frame)
	return asked

## **Walking the route toward the park asks nothing** (speckled-elk #1811, for the watcher's own
## rule): every row of the route in order, each facing the four ways for a long tick, and stepping
## sideways across the street and back. Fails if any state on the route asks without being behind.
func _test_walking_the_route_toward_the_park_asks_nothing(t: TestRunner) -> void:
	var watcher := _back_to(_Route.new(10, Rect2i()))
	var asked := 0
	var silent := true
	for y in range(0, 40):
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			silent = silent and not _tick(watcher, Vector2i(11, y), 1.0, heading)
			asked += 1
		for x: int in [10, 12, 10]:
			silent = silent and not _tick(watcher, Vector2i(x, y), 1.0, Vector2.LEFT)
			asked += 1
	t.check(asked > 100 and silent, "walking the route toward the park, turning, waiting and crossing, nothing asks (%d ticks)" % asked)

## **Walking the route backwards is `BACK_TILES` behind her furthest point**: one step short asks
## nothing, held a long tick facing back; the step that completes it asks, with the route's way on.
func _test_walking_the_route_backwards_asks_after_back_tiles(t: TestRunner) -> void:
	var watcher := _back_to(_Route.new(10, Rect2i()))
	for y in range(0, 21):
		_tick(watcher, Vector2i(11, y))
	var short := 20 - (BackToRouteWatcher.BACK_TILES - 1)
	t.check(not _tick(watcher, Vector2i(11, short), 1.0, Vector2.UP),
			"BACK_TILES less one steps behind her furthest point asks nothing, however long she stands")
	t.check(_tick(watcher, Vector2i(11, short - 1), 0.1, Vector2.UP)
			and watcher.way().direction() == Vector2i.DOWN and watcher.way().manner() == ThoughtWay.Manner.BACK,
			"one step more asks, the arrow the route's way on, a way back")

## **Off the route**: nothing before `OFF_ROUTE_SECONDS`, then it asks with the way's direction, read
## each tick, and nothing while the way answers none.
func _test_off_the_route_asks_after_a_moment_with_the_ways_direction(t: TestRunner) -> void:
	var way := _WayIn.new()
	var watcher := _back_to(_Route.new(10, Rect2i()), way)
	t.check(not _tick(watcher, Vector2i(11, 4)), "on the route it does not ask")
	t.check(not _tick(watcher, Vector2i(14, 4), 0.2, Vector2.UP), "a step off the route is no leaving")
	t.check(_tick(watcher, Vector2i(14, 4), 1.0, Vector2.UP) and watcher.way().direction() == Vector2i.LEFT,
			"off it for a moment, it asks with the way's direction")
	t.check(watcher.every_time(), "it is the hint that shows every time")
	way.way = Vector2i.UP
	_tick(watcher, Vector2i(14, 4), 0.1, Vector2.DOWN)
	t.check(watcher.way().direction() == Vector2i.UP, "a way that changes is the watcher's answer at once (the cloud reads it once)")
	way.way = Vector2i.ZERO
	t.check(not _tick(watcher, Vector2i(14, 4), 1.0, Vector2.DOWN) and watcher.way().direction() == Vector2i.ZERO,
			"with no way back there is no arrow and nothing asks, the arrow being true or not there")
	t.check(watcher.is_over(_frame_at(Vector2i(14, 4))), "and a bubble that was up comes down")

## **The case says whether the street she has gone onto is shut**, read as the bubble goes up, of her tile,
## and held while it stands: `SHUT_WAY` off the route on a shut street, none on an open one, none for a walk
## back along the route itself, and none once a new walk begins.
func _test_a_bubble_on_a_shut_street_says_so_in_its_case(t: TestRunner) -> void:
	var streets := _Shut.new(true)
	var watcher := _back_to(_Route.new(10, Rect2i()), null, streets)
	_tick(watcher, Vector2i(14, 4), 1.0, Vector2.UP)
	t.check(watcher.about() == &"", "before the bubble goes up there is no case")
	watcher.shown()
	t.check(watcher.about() == BackToRouteWatcher.SHUT_WAY and streets.asked_at == Vector2i(14, 4),
			"off the route on a shut street the bubble's case says so, asked of her tile")
	streets.shut = false
	_tick(watcher, Vector2i(11, 4))
	t.check(watcher.about() == BackToRouteWatcher.SHUT_WAY, "and holds while the bubble stands")
	_tick(watcher, Vector2i(14, 4), 1.0, Vector2.UP)
	watcher.shown()
	t.check(watcher.about() == &"", "off the route on an open way there is no case")
	streets.shut = true
	var behind := _back_to(_Route.new(10, Rect2i()), null, streets)
	for y in range(0, 21):
		_tick(behind, Vector2i(11, y))
	_tick(behind, Vector2i(11, 14), 0.1, Vector2.UP)
	behind.shown()
	t.check(behind.about() == &"", "walking the route backwards is never a shut way")
	watcher.begin_walk(_Route.new(10, Rect2i()))
	t.check(watcher.about() == &"", "a walk afresh forgets the case")

## **Not while she already walks the arrow's way** (`ALONG_COSINE`): off the route heading back, and
## behind on it heading on; the tick she turns away again it asks.
func _test_it_does_not_ask_while_she_walks_the_arrows_way(t: TestRunner) -> void:
	var off := _back_to(_Route.new(10, Rect2i()))
	t.check(not _tick(off, Vector2i(14, 4), 1.0, Vector2.LEFT), "off the route heading back, it does not ask")
	t.check(_tick(off, Vector2i(14, 4), 0.1, Vector2.UP), "the tick she turns away, it asks")
	var behind := _back_to(_Route.new(10, Rect2i()))
	for y in range(0, 21):
		_tick(behind, Vector2i(11, y))
	t.check(not _tick(behind, Vector2i(11, 10), 1.0, Vector2.DOWN),
			"behind on the route heading on, toward the park, it does not ask")
	t.check(_tick(behind, Vector2i(11, 10), 0.1, Vector2.UP), "and heading back it does")

## **One bubble a time she goes wrong**: after `shown()` further off and further back ask nothing;
## stepping back onto the route where she left it arms it at once; behind on the route, one step on
## arms it and the next wrong turn is measured from there.
func _test_one_bubble_a_time_she_goes_wrong(t: TestRunner) -> void:
	var watcher := _back_to(_Route.new(10, Rect2i()))
	_tick(watcher, Vector2i(11, 4))
	_tick(watcher, Vector2i(14, 4), 1.0, Vector2.UP)
	watcher.shown()
	t.check(not _tick(watcher, Vector2i(17, 4), 1.0, Vector2.UP), "once shown, further off asks nothing")
	_tick(watcher, Vector2i(11, 4))
	t.check(_tick(watcher, Vector2i(14, 4), 1.0, Vector2.UP), "back on the route where she left it, it is armed")
	var behind := _back_to(_Route.new(10, Rect2i()))
	for y in range(0, 21):
		_tick(behind, Vector2i(11, y))
	_tick(behind, Vector2i(11, 14), 0.1, Vector2.UP)
	behind.shown()
	t.check(not _tick(behind, Vector2i(11, 10), 1.0, Vector2.UP), "once shown, further back asks nothing")
	t.check(not _tick(behind, Vector2i(11, 10), 1.0, Vector2.UP), "and stood there, nothing")
	_tick(behind, Vector2i(11, 11))
	t.check(not _tick(behind, Vector2i(11, 11 - (BackToRouteWatcher.BACK_TILES - 1)), 1.0, Vector2.UP),
			"one step the right way arms it, and the next wrong turn needs BACK_TILES from there")
	t.check(_tick(behind, Vector2i(11, 11 - BackToRouteWatcher.BACK_TILES), 0.1, Vector2.UP),
			"and asks when she is that far behind")

## **A walk back that then steps off the route's start is one time**, not two: the bubble that went up
## walking backwards stands on, with the same direction, and nothing asks again.
func _test_a_walk_back_that_steps_off_the_start_is_one_time(t: TestRunner) -> void:
	var way := _WayIn.new()
	way.way = Vector2i.DOWN
	var watcher := _back_to(_Route.new(10, Rect2i()), way)
	for y in range(0, 21):
		_tick(watcher, Vector2i(11, y))
	_tick(watcher, Vector2i(11, 14), 0.1, Vector2.UP)
	watcher.shown()
	for y in range(13, -1, -1):
		_tick(watcher, Vector2i(11, y), 0.1, Vector2.UP)
	var frame := _frame_at(Vector2i(11, -1), 1.0, Vector2.UP)
	var asked := watcher.asks(frame)
	t.check(not asked and not watcher.is_over(frame) and watcher.way().direction() == Vector2i.DOWN,
			"stepping off the start of the route keeps the bubble, the same way, and asks no more")

## **An arrow she is following stays true to the end**: walking the arrow's way back onto the route, the
## bubble is obsolete (she does it) and its arrow is never untrue, on the route's ground included, where the
## way back has no direction left to give.
func _test_the_arrow_she_follows_back_onto_the_route_is_never_untrue(t: TestRunner) -> void:
	var way := _WayIn.new()
	var watcher := _back_to(_Route.new(10, Rect2i()), way)
	var at := Lattices.px_at(Vector2(14.5, 4.5))
	_over_tick(watcher, at, 1.0, Vector2.LEFT)
	watcher.shown()
	var untrue := 0
	var obsolete := false
	var x := at.x
	while x > tile_px(10):
		x -= 9.0
		var frame := HintFrame.new(Vector2(x, at.y), Vector2.LEFT, 0.1)
		watcher.asks(frame)
		if watcher.is_over(frame):
			untrue += 1
		obsolete = obsolete or watcher.is_obsolete(frame)
	t.check(untrue == 0 and obsolete,
			"walking the arrow's way back onto the route, it is obsolete and its arrow never untrue (%d ticks were)" % untrue)
	way.way = Vector2i.ZERO
	var off := _back_to(_Route.new(10, Rect2i()), way)
	var lost := HintFrame.new(at, Vector2.UP, 1.0)
	off.asks(lost)
	way.way = Vector2i.LEFT
	off.asks(lost)
	off.shown()
	way.way = Vector2i.ZERO
	off.asks(lost)
	t.check(off.is_over(lost), "off the route with no walk back left, the arrow is untrue")

## **The bubble is obsolete** when she has walked `WALKED_BACK_PIXELS` the arrow's way from the
## point furthest against it, not a pixel short, and beside the park; its arrow is untrue (`is_over()`)
## when its direction is no longer the one it went up with. Not while she stands or walks on the wrong way.
func _test_the_bubble_is_obsolete_when_she_does_what_it_asks(t: TestRunner) -> void:
	var way := _WayIn.new()
	var watcher := _back_to(_Route.new(10, Rect2i(), [] as Array[Vector2i], Vector2i.ZERO, Rect2i(0, 40, 4, 4)), way)
	var at := Lattices.px_at(Vector2(14.5, 4.5))
	_over_tick(watcher, at, 1.0, Vector2.UP)
	watcher.shown()
	t.check(not _over_tick(watcher, at, 0.1, Vector2.UP)[1], "standing, it stays up")
	t.check(not _over_tick(watcher, at + Vector2(40.0, 0.0), 0.1, Vector2.UP)[1],
			"walking further the wrong way, it stays up")
	var against := at + Vector2(40.0, 0.0)
	t.check(not _over_tick(watcher, against + Vector2(-(BackToRouteWatcher.WALKED_BACK_PIXELS - 1.0), 0.0),
			0.1, Vector2.UP)[1], "a pixel short of WALKED_BACK_PIXELS the arrow's way from there, it stays up")
	t.check(_over_tick(watcher, against + Vector2(-BackToRouteWatcher.WALKED_BACK_PIXELS, 0.0), 0.1, Vector2.UP)[1],
			"WALKED_BACK_PIXELS the arrow's way, it is obsolete")
	var turned := _back_to(_Route.new(10, Rect2i()), way)
	_over_tick(turned, at, 1.0, Vector2.UP)
	turned.shown()
	way.way = Vector2i.UP
	var changed := HintFrame.new(at, Vector2.UP, 0.1)
	turned.asks(changed)
	t.check(turned.is_over(changed) and not turned.is_obsolete(changed),
			"a direction other than the one it went up with makes the arrow untrue")
	way.way = Vector2i.ZERO
	turned.asks(changed)
	t.check(turned.is_over(changed), "and none at all does too")
	way.way = Vector2i.LEFT
	var park := _back_to(_Route.new(10, Rect2i(), [] as Array[Vector2i], Vector2i.ZERO, Rect2i(15, 0, 6, 8)), way)
	_over_tick(park, at, 1.0, Vector2.UP)
	park.shown()
	t.check(not _over_tick(park, at, 0.1, Vector2.UP)[1] and _over_tick(park, at + Vector2(64.0, 0.0), 0.1, Vector2.UP)[1],
			"stepping from off the route onto ground beside the park, the bubble is obsolete")

## The middle of column `tile` of the game's grid, in px.
static func tile_px(tile: int) -> float:
	return _x(tile + 0.5)

## A tick at the pixel position `at`: what `asks()` answered and whether `is_obsolete()` then said so.
func _over_tick(watcher: BackToRouteWatcher, at: Vector2, seconds: float, heading: Vector2) -> Array[bool]:
	var frame := HintFrame.new(at, heading, seconds)
	var asked := watcher.asks(frame)
	return [asked, watcher.is_obsolete(frame)] as Array[bool]

## **Beside the park nothing asks**, off the route or behind on it, and nothing a bubble of its own
## that is up; in the park it stops (the next walk starts it again).
func _test_beside_the_park_nothing_asks(t: TestRunner) -> void:
	var beside := Rect2i(13, 0, 8, 8)
	var off := _back_to(_Route.new(10, Rect2i(), [] as Array[Vector2i], Vector2i.ZERO, beside))
	t.check(not _tick(off, Vector2i(14, 4), 5.0, Vector2.UP), "off the route beside the park nothing asks")
	var behind := _back_to(_Route.new(10, Rect2i(), [] as Array[Vector2i], Vector2i.ZERO, Rect2i(10, 0, 3, 8)))
	for y in range(8, 30):
		_tick(behind, Vector2i(11, y))
	t.check(not _tick(behind, Vector2i(11, 5), 1.0, Vector2.UP), "behind on the route beside the park nothing asks")
	var out := _back_to(_Route.new(10, Rect2i(), [] as Array[Vector2i], Vector2i.ZERO, beside))
	t.check(_tick(out, Vector2i(22, 4), 1.0, Vector2.UP), "a step beyond the park's ground, off the route, it asks as before")

## The watcher hands its piece her tile and her heading, and passes `begin_walk()` on with the route;
## and asks the distance every tick, on the route as off it, so the one sweep falls on the first tick.
func _test_the_watcher_hands_her_piece_her_tile_and_heading(t: TestRunner) -> void:
	var way := _WayIn.new()
	var route := _Route.new(10, Rect2i())
	var watcher := _back_to(route, way)
	t.check(way.began_with == route, "the walk's route goes on to the way")
	_tick(watcher, Vector2i(11, 4))
	t.check(way.asked_steps == 1, "the distance is asked on the route's first tick too")
	_tick(watcher, Vector2i(14, 6), 1.0, Vector2.UP)
	t.check(way.from_tile == Vector2i(14, 6) and way.facing == Vector2.UP,
			"the way is asked from her own tile, with the way she faces to break a tie")

func _test_back_to_the_route_stops_in_the_park_until_the_next_walk(t: TestRunner) -> void:
	var route := _Route.new(10, Rect2i(20, 0, 5, 5))
	var watcher := _back_to(route)
	watcher.asks(_frame_at(Vector2i(21, 2)))
	t.check(not watcher.asks(_frame_at(Vector2i(14, 4), 1.0)),
			"once she has reached the park the walk home is hers")
	watcher.begin_walk(route)
	t.check(watcher.asks(_frame_at(Vector2i(14, 4), 1.0)),
			"and a retried day 1 asks again from its start")

func _test_no_route_no_bubble(t: TestRunner) -> void:
	var watcher := _back_to(null)
	t.check(not watcher.asks(_frame_at(Vector2i(14, 4), 5.0)), "a walk with no tutorial route asks nothing")
	var park := WayToParkWatcher.new(_Ground.new(), _View.new())
	park.begin_walk(null)
	t.check(not park.asks(_frame_at(Vector2i(14, 4))), "nor does the way to the park")

func _test_the_zebra_asks_on_the_road_with_a_crossing_near(t: TestRunner) -> void:
	var map := _Ground.new()
	for y in range(0, 6):
		map.lay(Vector2i(5, y), GameEnums.TileType.ROAD)
	map.lay(Vector2i(5, 5), GameEnums.TileType.CROSSING)
	var watcher := UseZebraWatcher.new(map, NearestCrossing.new(map))
	t.check(not watcher.asks(_frame_at(Vector2i(4, 1))), "off the road it does not ask")
	t.check(watcher.asks(_frame_at(Vector2i(5, 2))), "on the carriageway away from a crossing it asks")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3))), "once shown it waits until she is off the road")
	watcher.asks(_frame_at(Vector2i(4, 3)))
	t.check(watcher.asks(_frame_at(Vector2i(5, 3))), "and asks again on the next step onto it")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 5))), "on the crossing it never asks")
	var far := _Ground.new()
	for y in range(0, 16):
		far.lay(Vector2i(5, y), GameEnums.TileType.ROAD)
	far.lay(Vector2i(5, 15), GameEnums.TileType.CROSSING)
	var distant := UseZebraWatcher.new(far, NearestCrossing.new(far))
	t.check(not distant.asks(_frame_at(Vector2i(5, 4))), "a crossing eleven tiles off is no answer: nothing")
	t.check(distant.asks(_frame_at(Vector2i(5, 5))), "ten tiles off it is, and she asks")

## **Not while she already crosses on the crosswalk** (inbox #2042 and #2043 in dappled-hawk): the carriageway
## tiles that lead onto the stripes ask nothing, the ones that do not still do; and the bubble that is up is
## obsolete on the stripes, on the sidewalk beyond and on the road headed onto them, never on the road
## with no stripes ahead.
func _test_the_zebra_neither_asks_nor_stays_while_she_uses_the_crosswalk(t: TestRunner) -> void:
	var map := _Ground.new()
	for y in range(0, 9):
		map.lay(Vector2i(5, y), GameEnums.TileType.ROAD)
		map.lay(Vector2i(4, y), GameEnums.TileType.SIDEWALK)
	map.lay(Vector2i(5, 6), GameEnums.TileType.CROSSING)
	var tiles := NearestCrossing.new(map)
	var watcher := UseZebraWatcher.new(map, tiles)
	var reach := UseZebraWatcher.TOWARD_STRIPES_TILES
	var short := Vector2i(5, 6 - reach - 1)
	t.check(watcher.asks(_frame_at(short, 0.1, Vector2.DOWN)),
			"on the road, the stripes one tile out of the look ahead, it asks")
	t.check(not watcher.asks(_frame_at(short + Vector2i.DOWN, 0.1, Vector2.DOWN)),
			"on the road with the stripes within the look ahead, faced, it asks nothing")
	t.check(watcher.asks(_frame_at(short + Vector2i.DOWN, 0.1, Vector2.UP)),
			"the same tile faced away from the stripes asks")
	t.check(watcher.is_obsolete(_frame_at(short + Vector2i.DOWN, 0.1, Vector2.DOWN)),
			"a bubble up on the road headed onto the stripes is obsolete")
	t.check(not watcher.is_obsolete(_frame_at(short + Vector2i.DOWN, 0.1, Vector2.UP)),
			"and is not on the road faced away from them")
	t.check(not watcher.is_obsolete(_frame_at(short, 0.1, Vector2.DOWN)),
			"nor on the road with no stripes within the look ahead")
	t.check(watcher.is_obsolete(_frame_at(Vector2i(5, 6), 0.1, Vector2.DOWN)), "on the stripes it is obsolete")
	t.check(watcher.is_obsolete(_frame_at(Vector2i(4, 7), 0.1, Vector2.DOWN)),
			"and on the sidewalk beyond, where it used to stand four seconds")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 6), 0.1, Vector2.DOWN)), "on the stripes it asks nothing")

## **Not while she already crosses the street** (inbox #2042 and #2043 in dappled-hawk): cross the street is obsolete on
## the carriageway and the stripes and stepping toward it, never walking along her sidewalk, and asks none of them.
func _test_cross_the_street_neither_asks_nor_stays_while_she_crosses(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	var x0 := corner.x
	var y0 := corner.y + 6
	for y in range(y0 - 12, y0 + 12):
		for offset in range(Lattices.up().width()):
			var type := GameEnums.TileType.ROAD if Lattices.up().is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(x0 + offset, y), type)
	map.lay(Vector2i(x0 + 2, y0 - 8), GameEnums.TileType.CROSSING)
	map.lay(Vector2i(x0 + 2, y0 + 1), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_rect_to_world(Rect2i(Vector2i(x0 + 1, y0 + 2), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	var watcher := CrossStreetWatcher.new(map, events, NearestCrossing.new(map))
	var her := Vector2i(x0, y0)
	t.check(watcher.asks(_frame_at(her, 0.1, Vector2.DOWN)), "walking along her closed sidewalk it asks")
	t.check(not watcher.is_obsolete(_frame_at(her, 0.1, Vector2.DOWN)), "and a bubble up is not obsolete")
	t.check(watcher.is_obsolete(_frame_at(her, 0.1, Vector2.RIGHT)),
			"stepping toward the carriageway, the way the arrow points, it is obsolete")
	t.check(not watcher.is_obsolete(_frame_at(her, 0.1, Vector2.LEFT)),
			"stepping the other way, along no street's carriageway, it is not")
	t.check(watcher.is_obsolete(_frame_at(her + Vector2i(2, 0), 0.1, Vector2.DOWN)), "on the carriageway it is obsolete")
	t.check(watcher.is_obsolete(_frame_at(her + Vector2i(2, 1), 0.1, Vector2.RIGHT)), "on the stripes it is obsolete")
	t.check(not watcher.asks(_frame_at(her + Vector2i(2, 0), 0.1, Vector2.DOWN)),
			"and on the carriageway or the stripes it asks nothing")
	watcher.asks(_frame_at(her, 0.1, Vector2.DOWN))
	watcher.shown()
	t.check(not watcher.is_over(_frame_at(her + Vector2i(2, 1), 0.1, Vector2.RIGHT)),
			"the arrow she is following stays true on the stripes")
	events.free()

## **Walking straight on along her own street through a junction, the thought stands the whole way**: the junction's corner
## square and the side street's crosswalk stripes laid across her sidewalk band are tiles with no one way off the carriageway, and
## they are her side, not her own street's carriageway. Stepping off them across her street, straight or on a diagonal, or
## onto her own street's carriageway, she crosses and the thought is obsolete.
func _test_cross_the_street_stands_walking_straight_on_through_a_junction_and_is_obsolete_crossing_from_it(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	var x0 := corner.x
	var second_row := Lattices.across().start_of(2)
	# Her in the block's last row before the junction, so her way straight on (`HerWay.LOOK_PX`) reaches the body just past
	# the box however wide the side street is.
	var y0 := second_row - 1
	for y in range(y0 - 12, y0 + 12):
		for offset in range(Lattices.up().width()):
			var type := GameEnums.TileType.ROAD if Lattices.up().is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(x0 + offset, y), type)
	# The side street's carriageway crosses at rows 2 and 3 of the junction box: its crosswalk stripes lie across her band.
	for row: int in [second_row + 2, second_row + 3]:
		for column in range(Lattices.up().width()):
			map.lay(Vector2i(x0 + column, row), GameEnums.TileType.CROSSING)
	map.lay(Vector2i(x0 + 2, y0 - 8), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_rect_to_world(Rect2i(Vector2i(x0 + 1, second_row + 6), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	var watcher := CrossStreetWatcher.new(map, events, NearestCrossing.new(map))
	t.check(map.pavement_inward(Vector2i(x0, second_row)) == Vector2i.ZERO, "the corner square has no one way off the carriageway")
	t.check(watcher.asks(_frame_at(Vector2i(x0, y0), 0.1, Vector2.DOWN)),
			"walking down her sidewalk with a body beyond the junction it asks")
	for column: int in [x0, x0 + 1]:
		for row in range(y0, second_row + 6):
			t.check(not watcher.is_obsolete(_frame_at(Vector2i(column, row), 0.1, Vector2.DOWN)),
					"straight on at column %d row %d it stands" % [column - x0, row - second_row])
	var on_the_stripes := Vector2i(x0, second_row + 2)
	t.check(watcher.is_obsolete(_frame_at(on_the_stripes, 0.1, Vector2.RIGHT)), "stepping off the side street's stripes across her street it is obsolete")
	t.check(watcher.is_obsolete(_frame_at(on_the_stripes, 0.1, Vector2(1.0, 1.0).normalized())), "also on a diagonal across her street")
	t.check(not watcher.is_obsolete(_frame_at(on_the_stripes, 0.1, Vector2.LEFT)), "and not headed back away from the street")
	t.check(watcher.is_obsolete(_frame_at(Vector2i(x0 + 2, second_row + 2), 0.1, Vector2.DOWN)),
			"on her own street's carriageway or stripes it is obsolete whatever her heading")
	events.free()

## **The thought that went up on a corner square is about the street ahead of her there, and stays about it**: crossing it as
## the arrow says turns her along the side street's sidewalk, which is no longer the street the thought is about, and she
## is crossing on every tick of it, asked again or not.
func _test_cross_the_street_keeps_the_street_it_went_up_on_while_she_crosses_it_from_the_corner(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	var box := Lattices.game().box_size()
	_lay_a_street(map, corner, false)
	_lay_a_street(map, corner + Vector2i(0, box.y), true)
	var her := corner + Vector2i(0, Lattices.across().road_end())
	map.lay(her + Vector2i(Lattices.up().road_end() - 1, 0), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_rect_to_world(Rect2i(corner + Vector2i(1, box.y + 1), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	var watcher := CrossStreetWatcher.new(map, events, NearestCrossing.new(map))
	t.check(map.pavement_inward(her) == Vector2i.ZERO, "she stands on the corner square")
	t.check(watcher.asks(_frame_at(her, 0.1, Vector2.DOWN)), "facing the street a body shuts, on the corner before it, it asks")
	watcher.shown()
	for tick in 3:
		watcher.asks(_frame_at(her, 0.1, Vector2.RIGHT))
		t.check(watcher.is_obsolete(_frame_at(her, 0.1, Vector2.RIGHT)), "crossing it as the arrow says, she does what it asks (tick %d)" % tick)
	watcher.cloud_down()
	watcher.asks(_frame_at(her, 0.1, Vector2.RIGHT))
	t.check(not watcher.is_obsolete(_frame_at(her, 0.1, Vector2.RIGHT)), "with no cloud up, the street she faces is hers again")
	events.free()

## **Going the wrong way is answered with the turn-around and never with the crosswalk**
## (inbox #1951 in mossy-hare): on a day-1 walk the crosswalk's bubble does not ask on a road off the route until
## she has stood in the park, so no flash comes before the wrong-way bubble and none after it, and
## it asks on the route's own road, after the park and on every day that has no route.
func _test_the_zebra_stays_down_off_the_route_before_the_park(t: TestRunner) -> void:
	var map := _Ground.new()
	for y in range(0, 6):
		map.lay(Vector2i(5, y), GameEnums.TileType.ROAD)
		map.lay(Vector2i(21, y), GameEnums.TileType.ROAD)
	map.lay(Vector2i(5, 5), GameEnums.TileType.CROSSING)
	map.lay(Vector2i(21, 5), GameEnums.TileType.CROSSING)
	var park := Rect2i(30, 0, 2, 2)
	var route := _Route.new(20, park)
	var watcher := UseZebraWatcher.new(map, NearestCrossing.new(map))
	watcher.begin_walk(route)
	t.check(not watcher.asks(_frame_at(Vector2i(5, 2))),
			"on a road off the route before the park the crosswalk does not ask")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3))), "nor on the next tick, nor ever while she is wrong")
	t.check(watcher.asks(_frame_at(Vector2i(21, 2))),
			"on the route's own road it asks, the crossing lesson as before")
	watcher.shown()
	watcher.asks(_frame_at(Vector2i(4, 3)))
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3))),
			"the route's show did not use up a wrong-way one: off the route it still does not ask")
	watcher.asks(_frame_at(Vector2i(30, 0)))
	watcher.asks(_frame_at(Vector2i(4, 3)))
	t.check(watcher.asks(_frame_at(Vector2i(5, 2))), "once she has stood in the park it asks anywhere")
	watcher.begin_walk(route)
	t.check(not watcher.asks(_frame_at(Vector2i(5, 2))), "a new walk starts again before the park")
	watcher.begin_walk(null)
	t.check(watcher.asks(_frame_at(Vector2i(5, 2))), "a day with no route has the crosswalk as ever")

## **The start's thought waits for her doorstep** (`WayToParkWatcher.ON_THE_DOORSTEP_SECONDS`): it asks only
## once she has had control that long without leaving, never for a walk the route's way or any other (inbox
## #2043 in dappled-hawk), and it is obsolete once she has left the doorstep. The park coming into her view
## asks as it did.
func _test_the_way_to_the_park_asks_at_the_start_and_when_the_park_comes_into_view(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var park_block := Vector2i(1, 1)
	var route := _Route.new(-1, Lattices.game().block_rect(park_block), [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	var start := Vector2i(2, 2)
	var park := map.tile_rect_to_world(Lattices.game().block_rect(park_block))
	var eight := WayToParkWatcher.ON_THE_DOORSTEP_SECONDS
	t.check(not watcher.asks(_frame_at(start, eight - 1.0)), "it does not ask as play starts: she may be walking the route's way")
	t.check(not watcher.asks(_frame_at(start, 0.5)), "nor a moment short of the eight seconds")
	t.check(watcher.asks(_frame_at(start, 0.5)), "it asks once she has stood on her doorstep that long")
	t.check(watcher.asks(_frame_at(start)), "and keeps asking until it is shown")
	watcher.shown()
	t.check(not watcher.is_obsolete(_frame_at(start)), "its thought stands while she stays on the doorstep")
	t.check(watcher.is_obsolete(_frame_at(Vector2i(start.x + 2, start.y))),
			"and is obsolete once she has left it")
	watcher.cloud_down()
	t.check(not watcher.asks(_frame_at(Vector2i(corner.x + 2, 2))),
			"once shown it does not ask again at a junction the route turns at")
	t.check(not watcher.asks(_frame_at(start)), "nor while the park is out of her view")
	view.show_rect(park)
	t.check(watcher.asks(_frame_at(start)), "the park coming into her view asks")
	watcher.shown()
	t.check(not watcher.is_obsolete(_frame_at(Vector2i(start.x + 2, start.y))),
			"the thought of the park in view is not obsolete for a step: it asks no move of her")
	watcher.cloud_down()
	view.hide_rects()
	view.show_rect(park)
	t.check(not watcher.asks(_frame_at(start)), "and only that once: the park still in view asks no more")
	var in_the_park := Lattices.game().block_rect(park_block).get_center()
	var late := WayToParkWatcher.new(map, view)
	late.begin_walk(route)
	t.check(not late.asks(_frame_at(in_the_park, eight)), "in the park it stops")
	t.check(not late.asks(_frame_at(start, eight)), "and stays stopped for the rest of the walk")
	late.begin_walk(route)
	late.asks(_frame_at(start, eight))
	t.check(late.asks(_frame_at(start)), "a retried day 1 counts its doorstep seconds from the start again")
	var walked_off := WayToParkWatcher.new(map, _View.new())
	walked_off.begin_walk(route)
	walked_off.asks(_frame_at(start, 1.0))
	walked_off.asks(_frame_at(Vector2i(start.x + 2, start.y), 1.0))
	t.check(not walked_off.asks(_frame_at(start, eight)), "a walk off the doorstep never asks the start's thought")
	var seen_at_the_start := WayToParkWatcher.new(map, view)
	seen_at_the_start.begin_walk(route)
	seen_at_the_start.shown()
	seen_at_the_start.cloud_down()
	t.check(not seen_at_the_start.asks(_frame_at(start, eight)),
			"a park already in view when the start's bubble goes up is not shown a second time")

## **The game's walk out of her door does not silence the start's thought** (`DoorStepOut`, days 1 and 2): the
## ticks she is led through are not counted and do not leave the doorstep, which is where she stands once
## control is hers, so the eight seconds count from the hand-back.
func _test_the_game_leading_her_out_of_her_door_does_not_silence_the_start(t: TestRunner) -> void:
	var park_block := Vector2i(1, 1)
	var route := _Route.new(-1, Lattices.game().block_rect(park_block), [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var watcher := WayToParkWatcher.new(_Ground.new(), _View.new())
	watcher.begin_walk(route)
	var door := Vector2i(2, 2)
	var sidewalk := Vector2i(2, 4)
	var eight := WayToParkWatcher.ON_THE_DOORSTEP_SECONDS
	watcher.asks(_led_frame_at(door, 1.0))
	watcher.asks(_led_frame_at(sidewalk, 1.0))
	t.check(not watcher.asks(_frame_at(sidewalk, eight - 1.0)),
			"the seconds she is led do not count toward the eight")
	t.check(watcher.asks(_frame_at(sidewalk, 1.5)),
			"it asks eight seconds after control, two tiles from where the walk began")
	watcher.shown()
	t.check(not watcher.is_obsolete(_frame_at(sidewalk)),
			"and its thought stands, the walk not having counted as leaving the doorstep")

func _led_frame_at(tile: Vector2i, seconds: float) -> HintFrame:
	return HintFrame.new(Lattices.px_at(Vector2(tile) + Vector2(0.5, 0.5)), Vector2.DOWN, seconds,
			false, true)

## **On a route she has walked before the start asks nothing** (`TutorialRoute.is_walked_again()`,
## day 2's): she is heading for a park she remembers, so the bubble waits for the new park to come
## into view, and asks then as it does on day 1.
func _test_a_walked_again_route_asks_nothing_at_the_start(t: TestRunner) -> void:
	var park_block := Vector2i(1, 1)
	var route := _Route.new(-1, Lattices.game().block_rect(park_block), [Vector2i(1, 0)] as Array[Vector2i],
			park_block, Rect2i(), Lattices.game().block_rect(Vector2i(0, 0)))
	t.check(route.is_walked_again(), "a route handed a remembered park is walked again")
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	var start := Vector2i(2, 2)
	t.check(not watcher.asks(_frame_at(start, WayToParkWatcher.ON_THE_DOORSTEP_SECONDS + 1.0)),
			"a walked-again route asks nothing at the start, however long she stands")
	view.show_rect(map.tile_rect_to_world(Lattices.game().block_rect(park_block)))
	t.check(watcher.asks(_frame_at(start)), "and asks when the park comes into view")

## **On day 1 the park's thought names the route's next step, at both its moments, and on day 2 it names none**
## (inbox #2417 in golden-raven): the slim arrow's way is `TutorialRoute.way_to_park()` from where she stands at
## each tick, another where the next step is another and none where there is none.
func _test_the_way_to_the_park_points_the_routes_next_step_on_day_one_only(t: TestRunner) -> void:
	var park_block := Vector2i(1, 1)
	var park := Lattices.game().block_rect(park_block)
	var route := _Route.new(0, park, [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	var start := Vector2i(1, 2)
	var eight := WayToParkWatcher.ON_THE_DOORSTEP_SECONDS
	t.check(watcher.asks(_frame_at(start, eight)), "the start's thought asks on the doorstep")
	t.check(watcher.way().manner() == ThoughtWay.Manner.WALK and watcher.way().direction() == Vector2i.DOWN,
			"on day 1 its way is the slim arrow along the route's next step")
	watcher.shown()
	watcher.asks(_frame_at(Vector2i(1, 3)))
	t.check(watcher.way().direction() == Vector2i.DOWN, "it stays while she walks the arrow's way along the street")
	route.onward = Vector2i.RIGHT
	watcher.asks(_frame_at(Vector2i(1, 4)))
	t.check(watcher.way().direction() == Vector2i.RIGHT, "it is the other step where the route's next step is another")
	route.onward = Vector2i.DOWN
	watcher.asks(_frame_at(Vector2i(6, 4)))
	t.check(watcher.way().is_none(), "and none where she is off the route, with no next step to name")
	var sighted := WayToParkWatcher.new(map, view)
	sighted.begin_walk(route)
	view.show_rect(map.tile_rect_to_world(park))
	t.check(sighted.asks(_frame_at(start)) and sighted.way().direction() == Vector2i.DOWN,
			"the park coming into her view carries the arrow too")
	var beside := _Route.new(-1, park, [Vector2i(1, 0)] as Array[Vector2i], park_block, Rect2i(10, 10, 3, 3))
	var at_the_park := WayToParkWatcher.new(map, view)
	at_the_park.begin_walk(beside)
	t.check(at_the_park.asks(_frame_at(Vector2i(11, 11))) and at_the_park.way().direction() == Vector2i.RIGHT,
			"the park coming into her view in the last box carries the step toward the park")
	var day_two := _Route.new(0, park, [Vector2i(1, 0)] as Array[Vector2i], park_block, Rect2i(),
			Lattices.game().block_rect(Vector2i(0, 0)))
	var again := WayToParkWatcher.new(map, view)
	again.begin_walk(day_two)
	t.check(again.asks(_frame_at(start)) and again.way().is_none(), "on day 2 the tree stands alone")

## **The park's cloud takes the arrow of the route's next step from where she stands, each tick it stands** (inbox #2417
## in golden-raven, the arrow true or not there): the watcher asks again for its own cloud (it is told it stands, by `shown()`
## and `cloud_down()`), the cloud takes the way it states (`stands_again()`),
## and the way it states is none where the route has no step. So the arrow turns with the route, is off while there
## is no step and is back where there is one; a cloud that went up with no arrow takes one when a step is there; and
## a cloud that has come down asks nothing again.
func _test_the_park_cloud_takes_the_arrow_of_the_next_step_each_tick_it_stands(t: TestRunner) -> void:
	var park_block := Vector2i(1, 1)
	var park := Lattices.game().block_rect(park_block)
	var route := _Route.new(0, park, [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	view.show_rect(map.tile_rect_to_world(park))
	t.check(watcher.asks(_frame_at(Vector2i(1, 2))) and watcher.way().direction() == Vector2i.DOWN, "it goes up with the arrow down")
	watcher.shown()
	var frame := _frame_at(Vector2i(1, 3))
	t.check(watcher.asks(frame) and watcher.stands_again() and watcher.way().direction() == Vector2i.DOWN,
			"the next tick it asks again for its cloud, which keeps the arrow down")
	route.onward = Vector2i.RIGHT
	frame = _frame_at(Vector2i(1, 4))
	t.check(watcher.asks(frame) and watcher.stands_again() and watcher.way().direction() == Vector2i.RIGHT,
			"where the route turns the cloud takes the arrow right, and does not lose it")
	frame = _frame_at(Vector2i(6, 4))
	t.check(watcher.asks(frame) and watcher.stands_again() and watcher.way().is_none(),
			"with no step from where she stands it is the tree alone")
	route.onward = Vector2i.DOWN
	frame = _frame_at(Vector2i(1, 5))
	t.check(watcher.asks(frame) and watcher.stands_again() and watcher.way().direction() == Vector2i.DOWN,
			"and it takes the arrow again where there is a step")
	watcher.cloud_down()
	t.check(not watcher.asks(_frame_at(Vector2i(1, 6))),
			"once told its cloud is down the watcher asks nothing again")
	var inside := WayToParkWatcher.new(map, view)
	inside.begin_walk(route)
	inside.asks(_frame_at(Vector2i(1, 4)))
	inside.shown()
	var in_the_park := _frame_at(park.get_center())
	t.check(inside.asks(in_the_park) and inside.stands_again() and inside.way().is_none(),
			"in the park the standing cloud takes none")
	t.check(inside.asks(in_the_park), "it asks again while the cloud stands")
	inside.cloud_down()
	t.check(not inside.asks(in_the_park), "and, told the cloud is down, nothing")
	var off := WayToParkWatcher.new(map, view)
	off.begin_walk(route)
	t.check(off.asks(_frame_at(Vector2i(6, 4))) and off.way().is_none(), "a cloud that goes up off the route has no arrow")
	off.shown()
	var onto := _frame_at(Vector2i(1, 4))
	t.check(off.asks(onto) and off.stands_again() and off.way().direction() == Vector2i.DOWN,
			"and takes one when she steps onto the route")

## **A walk's start clears what the watcher knew of its cloud** (`begin_walk()`): that it stands. A day begun again
## under the cloud then does not ask for it.
func _test_a_walk_beginning_clears_the_park_clouds_note(t: TestRunner) -> void:
	var park_block := Vector2i(1, 1)
	var park := Lattices.game().block_rect(park_block)
	var route := _Route.new(0, park, [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	view.show_rect(map.tile_rect_to_world(park))
	t.check(watcher.asks(_frame_at(Vector2i(1, 2))), "fixture: the park in view asks")
	watcher.shown()
	t.check(watcher.asks(_frame_at(Vector2i(6, 4))), "fixture: the cloud that stands asks again, off the route")
	view.hide_rects()
	watcher.begin_walk(route)
	var off := _frame_at(Vector2i(6, 4))
	t.check(not watcher.asks(off), "a walk begun again under the cloud does not ask for it")

func _street_row(map: _Ground, y: int, from: int, to: int) -> void:
	for x in range(from, to + 1):
		map.lay(Vector2i(x, y), GameEnums.TileType.SIDEWALK)

## A turn-back watcher over the way back set on `way`, on a walk with a tutorial route (day 1) or none
## (a later day): the press applies on both.
func _turn_back(map: CityMap, events: EventManager, way: WayBack, day_one := true,
		streets: ShutStreets = null) -> TurnBackWatcher:
	var watcher := TurnBackWatcher.new(map, events, way, streets if streets != null else _Shut.new())
	watcher.begin_walk(_Route.new(-1, Rect2i()) if day_one else null)
	return watcher

func _day_one_turn_back(map: CityMap, events: EventManager, way: WayBack,
		streets: ShutStreets = null) -> TurnBackWatcher:
	return _turn_back(map, events, way, true, streets)

## A street across the screen, whose way back is left.
func _eastbound() -> _Way:
	return _Way.new(Vector2i.RIGHT, Vector2i.LEFT)

## A street up the screen, whose way back is up.
func _southbound() -> _Way:
	return _Way.new(Vector2i.DOWN, Vector2i.UP)

func _frame_over(at: Vector2, heading: Vector2, seconds := 0.2) -> HintFrame:
	return HintFrame.new(at, heading, seconds)

## **A closure ahead asks once she has pressed into it, not when it comes near**, on a walk with a route
## and on one without: the rectangle in front of her body reaches a closed tile only from the last
## tile before it, and the press takes `TurnBackWatcher.PRESS_SECONDS`. The closure is no body, so it
## names none.
func _test_turn_back_waits_until_she_has_pressed_into_a_closure(t: TestRunner) -> void:
	for day_one: bool in [true, false]:
		var map := _Ground.new()
		_street_row(map, 3, 0, 20)
		map.close(Vector2i(6, 3))
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		var watcher := _turn_back(map, events, _eastbound(), day_one)
		t.check(not watcher.asks(_frame_at(Vector2i(2, 3), 5.0)), "a closure four tiles off asks nothing, however long she waits")
		t.check(not watcher.asks(_frame_at(Vector2i(4, 3), 5.0)), "nor two tiles off")
		t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 0.2)), "against it, the first moment asks nothing")
		t.check(watcher.asks(_frame_at(Vector2i(5, 3), 0.2)), "pressed from the box for the press time, it asks")
		t.check(watcher.subject().is_empty(), "a closure is no body: its barrier is the fixed picture")
		t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 0.2, Vector2.LEFT)), "walking away from it, nothing")
		watcher.shown()
		t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 5.0)), "once shown it waits for the way to open")
		t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 5.0, Vector2.LEFT)), "turned away, it is armed again")
		t.check(watcher.asks(_frame_at(Vector2i(5, 3), 5.0)), "and asks at the closure once more")
		events.free()

## **A press names what closes the street, and only that**: the body that closes its street, never a
## body beside it that closes nothing; a closure, whose barrier is the fixed picture, names none; and a
## soft-sealed tile with no live body on it is no barrier, so pressing against it asks nothing.
func _test_a_press_names_the_body_that_closes_its_street(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	var sealed: Vector2i = mouth.map.world_to_tile(body)
	var decoy: Array[StringName] = [&"events/food_cart_end"]
	mouth.events.stand_a_body(mouth.map.tile_to_world(sealed + Vector2i.LEFT), 20.0, null, Vector2.RIGHT, decoy)
	var streets := _Shut.new()
	streets.open_tiles[sealed + Vector2i.LEFT] = true
	var watcher := _turn_back(mouth.map, mouth.events, _southbound(), false, streets)
	watcher.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)) and watcher.subject().names() == CART,
			"a sealed body she is pressed against is named by its own silhouette, not the one beside it that closes nothing (%s)"
			% [watcher.subject().names()])
	mouth.free_all()
	var closure_map := _Ground.new()
	_street_row(closure_map, 3, 0, 20)
	closure_map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var at_a_closure := _turn_back(closure_map, events, _eastbound(), false)
	at_a_closure.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(at_a_closure.asks(_frame_at(Vector2i(5, 3), 0.2)) and at_a_closure.subject().is_empty(),
			"a closure she is pressed against names no body: its barrier is the fixed picture")
	events.free()
	var empty := _SealedMouth.new(true, false)
	var no_body := _turn_back(empty.map, empty.events, _southbound(), false)
	no_body.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(not no_body.asks(_frame_over(stopped, Vector2.DOWN, 5.0)),
			"a soft-sealed tile with no live body on it asks nothing")
	empty.free_all()

## The lattice a hand-drawn lesson street stands on: a horizontal street (its
## sidewalks the two outer rows each side), a junction box at its east end of the box and a side
## street running south from the box, whose two sidewalks are soft-sealed `SEAL_ROWS_PAST` tiles
## past the box with a body on each.
class _SealedMouth:
	var map := _Ground.new()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var origin := Vector2i(Lattices.up().period(), Lattices.across().period())
	## Where each body stands (the centre of its tile) and how far round it it stops her.
	var bodies: Array[Vector2] = []
	const BODY_REACH := 16.0
	const SEAL_ROWS_PAST := 2
	var _with_bodies := true

	func _init(seal_both_sidewalks := true, with_bodies := true) -> void:
		_with_bodies = with_bodies
		var box := Lattices.game().box_size()
		for x in range(origin.x - 12, origin.x + box.x + 12):
			for offset in box.y:
				map.lay(origin + Vector2i(x - origin.x, offset), _type_at(offset, Lattices.across()))
		for y in range(origin.y + box.y, origin.y + box.y + 10):
			for offset in box.x:
				map.lay(Vector2i(origin.x + offset, y), _type_at(offset, Lattices.up()))
		var row := origin.y + box.y + SEAL_ROWS_PAST
		var left := Vector2i(origin.x, row)
		var right := Vector2i(origin.x + Lattices.up().road_end(), row)
		_seal(left)
		if seal_both_sidewalks:
			_seal(right)

	func _type_at(offset: int, street: StreetSection) -> GameEnums.TileType:
		return GameEnums.TileType.ROAD if street.is_road(offset) else GameEnums.TileType.SIDEWALK

	func _seal(tile: Vector2i) -> void:
		for i in Lattices.game().sidewalk():
			map.seal_soft_tile(tile + Vector2i(i, 0))
		var at := map.tile_to_world(tile)
		if _with_bodies:
			events.stand_a_body(at, BODY_REACH)
		bodies.append(at)

	func free_all() -> void:
		events.free()

## **Walking the ground the walk runs over shows nothing**, on a walk with a route and on one without:
## every tile of the junction box and of the side street short of the seal, facing the seal for a
## second, asks nothing.
func _test_turn_back_is_silent_short_of_a_sealed_side_street(t: TestRunner) -> void:
	for day_one: bool in [true, false]:
		var mouth := _SealedMouth.new()
		var watcher := _turn_back(mouth.map, mouth.events, _southbound(), day_one)
		var asked := 0
		var frames := 0
		for y in range(mouth.origin.y, mouth.origin.y + Lattices.across().width() + _SealedMouth.SEAL_ROWS_PAST - 1):
			for x in range(mouth.origin.x, mouth.origin.x + Lattices.up().width()):
				for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					frames += 1
					if watcher.asks(_frame_at(Vector2i(x, y), 1.0, heading)):
						asked += 1
		t.check(frames > 100 and asked == 0,
				"no tile short of the seal asks, facing any way for a second (%d of %d)" % [asked, frames])
		mouth.free_all()

## **Walking into the sealed street shows the bubble**, only once she is stopped against the body.
func _test_turn_back_asks_when_she_is_stopped_by_a_seal(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _day_one_turn_back(mouth.map, mouth.events, _southbound())
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(not watcher.asks(_frame_over(stopped + Vector2.UP * 96.0, Vector2.DOWN, 5.0)),
			"three tiles short of the body, for as long as she likes, nothing")
	t.check(not watcher.asks(_frame_over(stopped, Vector2.DOWN)), "stopped against it, not yet")
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)), "stopped against it for the press time, it asks")
	watcher.shown()
	t.check(not watcher.asks(_frame_over(stopped, Vector2.DOWN, 5.0)), "once shown, it waits")
	t.check(not watcher.asks(_frame_over(stopped + Vector2.UP * 96.0, Vector2.DOWN, 5.0)),
			"until nothing bars her way ahead")
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN, 5.0)), "and then asks at the seal again")
	mouth.free_all()

## **The press is counted without a break**: a moment against the barrier, then away, then against
## it again starts the count over.
func _test_turn_back_counts_the_press_afresh_after_a_break(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _day_one_turn_back(mouth.map, mouth.events, _southbound())
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(not watcher.asks(_frame_over(stopped, Vector2.DOWN, 0.3)), "a moment against it")
	t.check(not watcher.asks(_frame_over(stopped, Vector2.UP, 0.3)), "turned away")
	t.check(not watcher.asks(_frame_over(stopped, Vector2.DOWN, 0.3)), "against it again: the count starts over")
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN, 0.3)), "and asks once the press is whole")
	mouth.free_all()

## The eastbound spot a body of reach `reach` at `body` stops her: pram's and her radius short of it.
func _stopped_west_of(body: Vector2, reach: float) -> Vector2:
	return body + Vector2.LEFT * (reach + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)

## **Which bodies close a street is `ShutStreets`' to say**: a body on a tile it says shuts nothing (a
## café, a district door's hut, one of a pair thinned to one body) asks nothing; one it says shuts its
## street asks.
func _test_turn_back_answers_to_a_closing_body_only(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_to_world(Vector2i(5, 3)), 16.0)
	events.stand_a_body(map.tile_to_world(Vector2i(11, 3)), 16.0)
	var way := _eastbound()
	var streets := _Shut.new()
	streets.open_tiles[Vector2i(5, 3)] = true
	var hard := _day_one_turn_back(map, events, way, streets)
	var at_the_cafe := _stopped_west_of(map.tile_to_world(Vector2i(5, 3)), 16.0)
	t.check(not hard.asks(_frame_over(at_the_cafe, Vector2.RIGHT, 5.0)),
			"pressed against a body on a tile that shuts no street (a café, a door's hut, a thinned pair): nothing")
	var against := _stopped_west_of(map.tile_to_world(Vector2i(11, 3)), 16.0)
	t.check(hard.asks(_frame_over(against, Vector2.RIGHT, 5.0)), "a body that shuts its street asks")
	t.check(not _day_one_turn_back(map, events, way, streets).asks(_frame_over(against, Vector2.UP, 5.0)),
			"nor does a building beside her")
	events.free()

## **A body that closes nothing does not hide one that does**: both stand on the stretch ahead of
## her, the one that closes nothing first in the world's order, and she is pressed against both.
func _test_turn_back_is_not_hidden_by_a_body_that_closes_nothing(t: TestRunner) -> void:
	var map := _Ground.new()
	for y in range(2, 6):
		_street_row(map, y, 0, 20)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var cafe := Lattices.px_at(Vector2(9.5, 4.0)) - Vector2(0.0, 2.0)
	var seal := Lattices.px_at(Vector2(9.5, 4.0)) + Vector2(0.0, 2.0)
	events.stand_a_body(cafe, 16.0)
	var way := _eastbound()
	var streets := _Shut.new()
	streets.open_tiles[map.world_to_tile(cafe)] = true
	t.check(not _day_one_turn_back(map, events, way, streets).asks(_frame_over(_stopped_west_of(cafe, 16.0), Vector2.RIGHT, 5.0)),
			"pressed against a body that closes nothing: nothing")
	events.stand_a_body(seal, 16.0)
	t.check(_day_one_turn_back(map, events, way, streets).asks(_frame_over(_stopped_west_of(cafe, 16.0), Vector2.RIGHT, 5.0)),
			"with a seal's body beside it on the same stretch, it asks, whichever the world lists first")
	events.free()

## **A long body beside her line is not in front of her**: a van lying along the street, its
## middle 39 px to her side and 51 px ahead, leaves her ground to walk on; its reach grown as a
## square would have caught it. Pressed against it, she is asked.
func _test_turn_back_asks_nothing_for_a_long_body_beside_her_line(t: TestRunner) -> void:
	var map := _Ground.new()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var her := Lattices.px_at(Vector2(3.5, 9.5))
	var van := her + Vector2(39.0, -51.0)
	events.stand_a_body(van, 40.0, GroundShape.segment(28.0, 12.0), Vector2.RIGHT)
	var watcher := _day_one_turn_back(map, events, _southbound())
	t.check(not watcher.asks(_frame_over(her, Vector2.UP, 5.0)),
			"a van beside her line, with open ground ahead of her: nothing")
	t.check(watcher.asks(_frame_over(her + Vector2(35.0, -17.0), Vector2.UP, 5.0)),
			"the same van, in front of her and pressed against: it asks")
	events.free()
func _test_cross_the_street_asks_when_her_sidewalk_is_closed_and_the_far_one_open(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	var x0 := corner.x
	var y0 := corner.y + 6
	for y in range(y0 - 12, y0 + 12):
		for offset in range(Lattices.up().width()):
			var type := GameEnums.TileType.ROAD if Lattices.up().is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(x0 + offset, y), type)
	map.lay(Vector2i(x0 + 2, y0 - 8), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var crossings := NearestCrossing.new(map)
	var her := Vector2i(x0, y0)
	var south := Vector2.DOWN
	var watcher := CrossStreetWatcher.new(map, events, crossings)
	t.check(not watcher.asks(_frame_at(her, 0.1, south)), "an open sidewalk asks nothing")
	events.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	t.check(watcher.asks(_frame_at(her, 0.1, south)), "a body on her sidewalk ahead, the far one open, asks")
	t.check(not watcher.asks(_frame_at(her, 0.1, Vector2.UP)), "walking away from the body, nothing")
	t.check(not watcher.asks(_frame_at(her + Vector2i(0, 2), 0.1, south)), "nor with the body beside her and not ahead")
	t.check(not watcher.asks(_frame_at(her, 0.1, Vector2.RIGHT)), "nor across the street")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(her, 0.1, south)), "once shown it waits for the moment to pass")
	var both := _Events.new(Shipped.rows(), EventSurroundings.new())
	both.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	both.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(_far(), 2), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	t.check(not CrossStreetWatcher.new(map, both, crossings).asks(_frame_at(her, 0.1, south)),
			"with the far sidewalk closed too, crossing is no answer")
	var bare := NearestCrossing.new(_Ground.new())
	t.check(not CrossStreetWatcher.new(map, events, bare).asks(_frame_at(her, 0.1, south)),
			"with no crossing within reach, there is nothing to cross by: nothing")
	events.free()
	both.free()

## A street of sidewalk, road and sidewalk running down the screen from `first` for twenty-four rows, with a crosswalk
## eight rows above its second.
func _street_with_a_crosswalk(first: Vector2i) -> _Ground:
	var map := _Ground.new()
	for y in range(first.y - 12, first.y + 12):
		for offset in range(Lattices.up().width()):
			var type := GameEnums.TileType.ROAD if Lattices.up().is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(first.x + offset, y), type)
	map.lay(Vector2i(first.x + 2, first.y - 8), GameEnums.TileType.CROSSING)
	return map

## Whether the cross-the-street thought asks with a body shutting her sidewalk `rows` below her, `route` being the walk's
## tutorial route (null for none), her way being straight down her street and her heading `heading`.
func _asks_with_a_body_below(route: TutorialRoute, rows: int, heading := Vector2.DOWN) -> bool:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var her := Vector2i(corner.x, corner.y + 6)
	var map := _street_with_a_crosswalk(her)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, rows), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
	var crossings := NearestCrossing.new(map)
	var things := SeenThings.new(events, map, crossings)
	things.begin_walk(route)
	var asks := CrossStreetWatcher.new(map, events, crossings, things).asks(_frame_at(her, 0.1, heading))
	events.free()
	return asks

## **The sidewalk-is-blocked thought looks only as far as her way goes on along her street**: a body shutting the sidewalk
## straight on past the corner where the route's line turns onto a crossing street is not on her way, so nothing asks, and
## the same body before the turn asks; where the line only changes side across a junction and goes on, the body past it
## is on her way and asks (lesson (4)'s delivery van).
func _test_cross_the_street_looks_only_as_far_as_her_way_goes_on_along_her_street(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var x := corner.x
	var y := corner.y + 6
	var turning := FakeLineRoute.new()
	turning.lay(Rect2i(x, y - 2, 2, 7), 0, Vector2i.DOWN, true)
	turning.lay(Rect2i(x - 2, y + 5, 6, 6), 7, Vector2i.RIGHT, false)
	turning.lay(Rect2i(x + 4, y + 7, 10, 2), 8, Vector2i.RIGHT, true)
	t.check(_asks_with_a_body_below(turning, 2),
			"a body on her sidewalk before the corner the line turns at asks")
	t.check(not _asks_with_a_body_below(turning, 12),
			"the same body past the corner, on the street she turns off, asks nothing")
	var changing_side := FakeLineRoute.new()
	changing_side.lay(Rect2i(x, y - 2, 2, 6), 0, Vector2i.DOWN, true)
	changing_side.lay(Rect2i(x, y + 4, 6, 6), 6, Vector2i.DOWN, false)
	changing_side.lay(Rect2i(x + 4, y + 10, 2, 6), 7, Vector2i.DOWN, true)
	t.check(_asks_with_a_body_below(changing_side, 8),
			"where the line only changes side and goes on, a body past the junction is on her way and asks")
	t.check(_asks_with_a_body_below(null, 9), "with no route nothing cuts her way")
	t.check(not _asks_with_a_body_below(null, 9, Vector2.DOWN.rotated(-deg_to_rad(20.0))),
			"and as she already slants over the street, away from the body, nothing asks")

## **A shut sidewalk whose far stretch a loud thing's field reaches asks no thought**: crossing would land her in
## the noise (a dog walker's field over the far sidewalk), so the sidewalk-is-blocked thought stays down; with the
## noise out of reach of that stretch it asks.
func _test_cross_the_street_asks_nothing_when_a_loud_thing_is_on_the_far_stretch(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	var x0 := corner.x
	var y0 := corner.y + 6
	for y in range(y0 - 12, y0 + 12):
		for offset in range(Lattices.up().width()):
			var type := GameEnums.TileType.ROAD if Lattices.up().is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(x0 + offset, y), type)
	map.lay(Vector2i(x0 + 2, y0 - 8), GameEnums.TileType.CROSSING)
	var her := Vector2i(x0, y0)
	var crossings := NearestCrossing.new(map)
	var on_the_far_stretch := map.tile_rect_to_world(Rect2i(her + Vector2i(_far(), 3), Vector2i.ONE)).get_center()
	for reach: float in [10.0, 120.0]:
		var events := _Events.new(Shipped.rows(), EventSurroundings.new())
		events.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center(), _shutting_a_sidewalk())
		var dog := FakeEvent.new()
		dog.body_at = on_the_far_stretch
		dog.loudest_rate = Tuning.EXCITEMENT_DECAY_WALKING + 4.0
		dog.loudest_reach = reach
		var things: Array[EventInstance] = [dog]
		events.show_things(things)
		var asks := CrossStreetWatcher.new(map, events, crossings).asks(_frame_at(her, 0.1, Vector2.DOWN))
		t.check(asks == (reach < 100.0),
				"a body shuts her sidewalk ahead and a dog walker's noise %s the far stretch: the thought %s" % [
				"stays off" if reach < 100.0 else "covers", "asks" if reach < 100.0 else "is not asked"])
		events.free()
		dog.free()

## A corridor of the lattice laid as sidewalk, road and sidewalk across it, running up the screen
## from `first` when `up` is true and across the screen otherwise.
func _lay_a_street(map: _Ground, first: Vector2i, up: bool) -> void:
	var street := Lattices.game().streets(up)
	for along in range(0, 12):
		for offset in range(street.width()):
			var type := GameEnums.TileType.ROAD if street.is_road(offset) else GameEnums.TileType.SIDEWALK
			map.lay(first + (Vector2i(offset, along) if up else Vector2i(along, offset)), type)

## **Cross the street points from her sidewalk to the far one, read from the street**: right from the
## sidewalk on the left of a street that runs up the screen, left from the one on its right, down from
## the one above a street that runs across the screen and up from the one below, from either tile of
## the sidewalk band, and never from the way she faces. The bubble comes down (`is_over()`) once the
## way across is no longer the one it went up with: on the far sidewalk, on the road, round a corner.
func _test_cross_the_street_points_across_from_each_of_the_four_sidewalks(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var up := _Ground.new()
	_lay_a_street(up, Vector2i(corner.x, corner.y + 6), true)
	var across := _Ground.new()
	_lay_a_street(across, Vector2i(corner.x + 6, corner.y), false)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var cases: Array = [
		[up, Vector2i(corner.x, corner.y + 8), Vector2i.RIGHT],
		[up, Vector2i(corner.x + 1, corner.y + 8), Vector2i.RIGHT],
		[up, Vector2i(corner.x + _far(), corner.y + 8), Vector2i.LEFT],
		[up, Vector2i(corner.x + _far() + 1, corner.y + 8), Vector2i.LEFT],
		[across, Vector2i(corner.x + 8, corner.y), Vector2i.DOWN],
		[across, Vector2i(corner.x + 8, corner.y + 1), Vector2i.DOWN],
		[across, Vector2i(corner.x + 8, corner.y + 4), Vector2i.UP],
		[across, Vector2i(corner.x + 8, corner.y + 5), Vector2i.UP],
	]
	for entry: Array in cases:
		var map: _Ground = entry[0]
		var tile: Vector2i = entry[1]
		var watcher := CrossStreetWatcher.new(map, events, NearestCrossing.new(map))
		for heading: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
			watcher.asks(_frame_at(tile, 0.1, heading))
			t.check(watcher.way().direction() == entry[2],
					"from %s the way across is %s whichever way she faces (%s)" % [tile, entry[2], watcher.way().direction()])
			t.check(watcher.across_the_street() == entry[2],
					"and the step across the street its crosswalk is laid by is the same (%s)" % [watcher.across_the_street()])
	var map: _Ground = up
	var her := Vector2i(corner.x, corner.y + 8)
	var watcher := CrossStreetWatcher.new(map, events, NearestCrossing.new(map))
	watcher.asks(_frame_at(her))
	watcher.shown()
	t.check(not watcher.is_over(_frame_at(her)), "on the sidewalk it went up on, the arrow is still true")
	watcher.asks(_frame_at(her + Vector2i(1, 0)))
	t.check(not watcher.is_over(_frame_at(her)), "and from the sidewalk's other tile")
	# Every crosswalk begins on a corner square of a junction's box, a tile of both corridors that has no
	# one way off the carriageway; the stripes and the road read none either. The arrow is still true there.
	var in_the_box := corner + Vector2i(0, 2)
	map.lay(in_the_box, GameEnums.TileType.SIDEWALK)
	watcher.asks(_frame_at(in_the_box))
	t.check(watcher.way().direction() == Vector2i.RIGHT and not watcher.is_over(_frame_at(in_the_box)),
			"on the box's corner square, where the crosswalk begins, the arrow is still true: it stays up")
	t.check(watcher.way().manner() == ThoughtWay.Manner.WALK,
			"the way across the street is one she walks on: the slim arrow's")
	watcher.asks(_frame_at(her + Vector2i(2, 0)))
	t.check(watcher.way().direction() == Vector2i.RIGHT and not watcher.is_over(_frame_at(her)),
			"on the road or the stripes it stays up too")
	watcher.asks(_frame_at(her + Vector2i(_far(), 0)))
	t.check(watcher.way().direction() == Vector2i.LEFT and watcher.is_over(_frame_at(her)),
			"on the far sidewalk the arrow would point back: it is over")
	watcher.begin_walk(null)
	watcher.asks(_frame_at(her))
	watcher.shown()
	_lay_a_street(map, Vector2i(corner.x + 6, corner.y), false)
	watcher.asks(_frame_at(Vector2i(corner.x + 8, corner.y)))
	t.check(watcher.way().direction() == Vector2i.DOWN and watcher.is_over(_frame_at(her)),
			"on another street's sidewalk the arrow points another way: it is over")
	events.free()

## **A checkpoint's hut or boom closes no sidewalk for crossing**: the hut she may walk through is
## answered by its own bubble, so cross the street asks nothing of one on her sidewalk, and still asks
## of a body that closes beside it; a hut on the far sidewalk keeps that one from being open.
func _test_cross_the_street_does_not_answer_a_checkpoint_piece(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	_lay_a_street(map, Vector2i(corner.x, corner.y + 6), true)
	map.lay(Vector2i(corner.x + 2, corner.y + 4), GameEnums.TileType.CROSSING)
	var her := Vector2i(corner.x, corner.y + 8)
	var ahead := map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center()
	var far_ahead := map.tile_rect_to_world(Rect2i(her + Vector2i(_far(), 2), Vector2i.ONE)).get_center()
	var south := Vector2.DOWN
	for boom: bool in [false, true]:
		var checkpoint := _Events.new(Shipped.rows(), EventSurroundings.new())
		checkpoint.stand_a_hut(ahead, boom)
		var watcher := CrossStreetWatcher.new(map, checkpoint, NearestCrossing.new(map))
		t.check(not watcher.asks(_frame_at(her, 0.1, south)),
				"a checkpoint's %s on her sidewalk ahead closes nothing: nothing" % ("boom" if boom else "hut"))
		checkpoint.free()
	var beside := _Events.new(Shipped.rows(), EventSurroundings.new())
	beside.stand_a_hut(ahead)
	beside.stand_a_body(ahead + Vector2(0.0, 32.0), _shutting_a_sidewalk())
	t.check(CrossStreetWatcher.new(map, beside, NearestCrossing.new(map)).asks(_frame_at(her, 0.1, south)),
			"a body that closes it beside the hut still asks")
	var far := _Events.new(Shipped.rows(), EventSurroundings.new())
	far.stand_a_body(ahead, _shutting_a_sidewalk())
	far.stand_a_hut(far_ahead)
	t.check(not CrossStreetWatcher.new(map, far, NearestCrossing.new(map)).asks(_frame_at(her, 0.1, south)),
			"a hut on the far sidewalk keeps the far one from being open: nothing")
	beside.free()
	far.free()

## **A roadblock closes her sidewalk, and with the far one open crossing is the true move**: a solid body
## that is neither a checkpoint's hut nor boom on her sidewalk ahead raises cross the street with the
## arrow across to the open side, and with the far sidewalk shut too it raises nothing.
func _test_cross_the_street_answers_a_roadblock_with_the_far_sidewalk_open(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	_lay_a_street(map, Vector2i(corner.x, corner.y + 6), true)
	map.lay(Vector2i(corner.x + 2, corner.y + 4), GameEnums.TileType.CROSSING)
	var her := Vector2i(corner.x, corner.y + 8)
	var ahead := map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center()
	var far_ahead := map.tile_rect_to_world(Rect2i(her + Vector2i(_far(), 2), Vector2i.ONE)).get_center()
	var south := Vector2.DOWN
	var open := _Events.new(Shipped.rows(), EventSurroundings.new())
	open.stand_a_roadblock(ahead)
	var watcher := CrossStreetWatcher.new(map, open, NearestCrossing.new(map))
	t.check(watcher.asks(_frame_at(her, 0.1, south)) and watcher.way().direction() == Vector2i.RIGHT,
			"a roadblock on her sidewalk, the far one open: it asks, the arrow across to the open side")
	var shut := _Events.new(Shipped.rows(), EventSurroundings.new())
	shut.stand_a_roadblock(ahead)
	shut.stand_a_roadblock(far_ahead)
	t.check(not CrossStreetWatcher.new(map, shut, NearestCrossing.new(map)).asks(_frame_at(her, 0.1, south)),
			"with both sidewalks shut it asks nothing: it never says to cross toward a blocked one")
	open.free()
	shut.free()

## **The crosswalk is laid the way the street she stands on runs**, read from the street's corridor
## and not from her heading: across a street that runs up the screen (right), across the screen (down),
## and none where the road tile is in a junction's box or she is not on the road.
func _test_the_crosswalk_is_laid_the_way_the_street_she_stands_on_runs(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var up := _Ground.new()
	_lay_a_street(up, Vector2i(corner.x, corner.y + 6), true)
	var across := _Ground.new()
	_lay_a_street(across, Vector2i(corner.x + 6, corner.y), false)
	var box := _Ground.new()
	box.lay(Vector2i(corner.x + 2, corner.y + 2), GameEnums.TileType.ROAD)
	var on_up := UseZebraWatcher.new(up, NearestCrossing.new(up))
	for heading: Vector2 in [Vector2.UP, Vector2.LEFT]:
		on_up.asks(_frame_at(Vector2i(corner.x + 2, corner.y + 8), 0.1, heading))
		t.check(on_up.across_the_street() == Vector2i.RIGHT,
				"on the road of a street running up the screen it is laid for crossing left or right")
	var on_across := UseZebraWatcher.new(across, NearestCrossing.new(across))
	on_across.asks(_frame_at(Vector2i(corner.x + 8, corner.y + 2)))
	t.check(on_across.across_the_street() == Vector2i.DOWN,
			"on the road of a street running across the screen, for crossing up or down")
	var in_box := UseZebraWatcher.new(box, NearestCrossing.new(box))
	in_box.asks(_frame_at(Vector2i(corner.x + 2, corner.y + 2)))
	t.check(in_box.across_the_street() == Vector2i.ZERO, "in a junction's box the street has no one way: none")
	on_up.asks(_frame_at(Vector2i(corner.x, corner.y + 8)))
	t.check(on_up.across_the_street() == Vector2i.ZERO, "off the road there is none")
	t.check(on_up.way().is_none() and on_across.way().is_none(),
			"and it names no way whatever its street: the crosswalk is how-to, with no arrow")

func _test_the_chalk_mark_asks_once_a_walk_when_it_comes_into_view(t: TestRunner) -> void:
	var view := _View.new()
	var mark := Vector2(300.0, 40.0)
	var on_offer := [Vector2.INF]
	var watcher := ChalkMarkWatcher.new(view, func() -> Vector2: return on_offer[0])
	watcher.begin_walk(null)
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "no mark on offer, nothing")
	on_offer[0] = mark
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "a mark out of her view, nothing")
	view.show(mark)
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)), "the mark coming into her view asks")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "only the first time in the walk")
	watcher.begin_walk(null)
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)), "a retried day asks again")

func _test_the_hut_asks_for_a_door_she_has_not_met(t: TestRunner) -> void:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut := _Door.new(CART)
	var other := _Door.new(CART)
	var watcher := WalkThroughHutWatcher.new(events, _OnHerWay.new())
	watcher.begin_walk(null)
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "no door in sight, nothing")
	events.show_doors([hut] as Array[EventInstance])
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)), "a hut she may walk through, in sight, asks")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "the hut she has met asks no more")
	events.show_doors([hut, other] as Array[EventInstance])
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)), "a hut she has not met asks")
	watcher.begin_walk(null)
	events.show_doors([hut] as Array[EventInstance])
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)), "a new walk has met none")
	hut.free()
	other.free()
	events.free()

## **The hut's thought is held to what every thought about a thing is** (inbox #2587 in tiny-pelican): it asks for no door that is
## not on her way however well in sight, names the door it is about, is obsolete once nothing of the door is in her view or the door
## has held her, and comes back from under the exclamation mark only for a door still on her way.
func _test_the_hut_thought_is_held_to_a_door_on_her_way(t: TestRunner) -> void:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut := _Door.new(CART)
	var things := _OnHerWay.new()
	var watcher := WalkThroughHutWatcher.new(events, things)
	watcher.begin_walk(null)
	events.show_doors([hut] as Array[EventInstance])
	events.show_things([hut] as Array[EventInstance])
	var here := _frame_at(Vector2i.ZERO)
	things.off_it = [hut]
	t.check(not watcher.asks(here), "a door in sight and not on her way asks nothing")
	things.off_it = []
	t.check(watcher.asks(here), "and asks once it is on her way: it was not met by being seen")
	watcher.shown()
	t.check(watcher.thing() == hut.get_instance_id(), "the thought names its door")
	t.check(not watcher.is_obsolete(here) and watcher.comes_back(here), "in sight and on her way it stands, and comes back")
	things.off_it = [hut]
	t.check(not watcher.is_obsolete(here), "turned round with the door in sight, a cloud that stands stays")
	t.check(not watcher.comes_back(here), "but one that waited does not come back")
	things.off_it = []
	events.show_things([] as Array[EventInstance])
	t.check(watcher.is_obsolete(here), "out of her view it is obsolete")
	events.show_things([hut] as Array[EventInstance])
	hut.held = true
	t.check(watcher.is_obsolete(here), "and once she has walked through it")
	hut.free()
	t.check(watcher.thing() == 0 and watcher.is_obsolete(here), "a door that is gone is no thing, and obsolete")
	events.free()

## **The hut watcher says what she calls the door, as the door's row says it** (`ThoughtSpec.called()` on
## `checkpoint_hut`).
func _test_the_hut_watcher_calls_a_hut_a_hut(t: TestRunner) -> void:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut := _Door.new(EventPictures.silhouette_of(EventDef.Look.CHECKPOINT_HUT), Shipped.rows().by_id("checkpoint_hut").thought().called_as())
	var watcher := WalkThroughHutWatcher.new(events, _OnHerWay.new())
	watcher.begin_walk(null)
	t.check(watcher.called() == &"", "before a door is met she calls nothing")
	events.show_doors([hut] as Array[EventInstance])
	t.check(watcher.asks(_frame_at(Vector2i.ZERO)) and watcher.called() == WalkThroughHutWatcher.HUT,
			"a checkpoint's hut is called a hut")
	hut.free()
	events.free()

## A door that has held her asks nothing, since she has already walked through it.
func _test_a_hut_that_has_held_her_asks_nothing(t: TestRunner) -> void:
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut := _Door.new(EventPictures.silhouette_of(EventDef.Look.CHECKPOINT_HUT), Shipped.rows().by_id("checkpoint_hut").thought().called_as())
	var watcher := WalkThroughHutWatcher.new(events, _OnHerWay.new())
	watcher.begin_walk(null)
	hut.held = true
	events.show_doors([hut] as Array[EventInstance])
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "a hut that has held her asks nothing")
	hut.free()
	events.free()

## **A thing with no silhouette puts no bubble up**: a door that is shown as nothing asks nothing.
func _test_the_hut_asks_only_for_a_thing_with_a_picture(t: TestRunner) -> void:
	var no_names: Array[StringName] = []
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var nameless := _Door.new(no_names)
	events.show_doors([nameless] as Array[EventInstance])
	var watcher := WalkThroughHutWatcher.new(events, _OnHerWay.new())
	watcher.begin_walk(null)
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "a door with no picture asks nothing")
	nameless.free()
	events.free()

## **Each watcher that has a thing in front of her names it**, for the picture the bubble shows: the
## body she is stopped against, the thing she has seen ahead, the door in sight. A hint without one names
## nothing.
func _test_each_watcher_names_the_thing_it_is_about(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var turn_back := _day_one_turn_back(mouth.map, mouth.events, _southbound())
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	turn_back.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(turn_back.asks(_frame_over(stopped, Vector2.DOWN)) and turn_back.subject().names() == CART,
			"turn back names the body she is stopped against")
	turn_back.begin_walk(null)
	t.check(turn_back.subject().is_empty(), "and nothing once the walk begins afresh")
	mouth.free_all()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut: Array[StringName] = [&"a_door"]
	var door := _Door.new(hut)
	events.show_doors([door] as Array[EventInstance])
	var through := WalkThroughHutWatcher.new(events, _OnHerWay.new())
	through.begin_walk(null)
	t.check(through.asks(_frame_at(Vector2i.ZERO)) and through.subject().names() == hut,
			"walk through the hut names the door in sight")
	door.free()
	events.free()
	var park := WayToParkWatcher.new(_Ground.new(), _View.new())
	var street_events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var cross := CrossStreetWatcher.new(_Ground.new(), street_events, NearestCrossing.new(_Ground.new()))
	t.check(park.subject().is_empty() and cross.subject().is_empty(),
			"a hint with no single thing in front of her names none")
	street_events.free()

## **Turn back's arrow is the way back's answer for the barrier she is pressed against, and only for a
## head-on press**: it asks only when the way back answers a way, hands that answer on unchanged
## when she turns round, and is over when the answer changes or goes. A press from the side of a body
## (across the street into it, off its middle or level with it) asks nothing whatever the way back
## answers: it has no side of the barrier she came by. Her tile is handed on every tick, pressed or
## not, and a new walk is passed on.
func _test_turn_back_points_the_way_back_answers(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var way := _southbound()
	var watcher := _day_one_turn_back(mouth.map, mouth.events, way)
	var body: Vector2 = mouth.bodies[0]
	var sealed: Vector2i = mouth.map.world_to_tile(body)
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(watcher.way().direction() == Vector2i.ZERO and not watcher.is_over(_frame_over(stopped, Vector2.DOWN)),
			"before any press there is no arrow and nothing to end")
	watcher.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)) and watcher.way().direction() == Vector2i.UP
			and watcher.way().manner() == ThoughtWay.Manner.BACK,
			"pressed head-on into a seal, the arrow is the way back's answer, a way back")
	t.check(way.asked_for.back() == sealed, "which it is asked for the barrier she is pressed against")
	watcher.shown()
	watcher.asks(_frame_over(stopped, Vector2.UP))
	t.check(watcher.way().direction() == Vector2i.UP and not watcher.is_over(_frame_over(stopped, Vector2.UP)),
			"turned round, the arrow is unchanged and the bubble stands")
	way.back = Vector2i.DOWN
	t.check(watcher.is_over(_frame_over(stopped, Vector2.UP)), "the answer changed: the moment is over")
	way.back = Vector2i.ZERO
	t.check(watcher.is_over(_frame_over(stopped, Vector2.UP)), "the answer gone: the moment is over")
	way.back = Vector2i.UP
	t.check(not watcher.is_over(_frame_over(stopped, Vector2.UP)), "and the same answer again: it stands")
	var none := _Way.new(Vector2i.DOWN, Vector2i.ZERO)
	var no_way := _day_one_turn_back(mouth.map, mouth.events, none)
	no_way.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(no_way.asks(_frame_over(stopped, Vector2.DOWN, 5.0)) and no_way.way().direction() == Vector2i.ZERO,
			"pressed head-on with no way back, the bubble asks with no arrow: no direction is true")
	none.back = Vector2i.UP
	t.check(no_way.way().direction() == Vector2i.ZERO and not no_way.is_over(_frame_over(stopped, Vector2.DOWN)),
			"a way that appears while that bubble stands gives it no arrow, and does not end it")
	var stop_at := _SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
	var beside := body + Vector2.RIGHT * stop_at + Vector2.DOWN * 3.0
	var side_on := _day_one_turn_back(mouth.map, mouth.events, _southbound())
	var asked := false
	for i in 30:
		asked = side_on.asks(_frame_over(beside, Vector2.LEFT, 0.2)) or asked
	t.check(asked and side_on.way().direction() == Vector2i.ZERO and not side_on.is_over(_frame_over(beside, Vector2.LEFT)),
			"pressed into the body from its side, level with its middle, the bubble asks with no arrow")
	var long_body := _SealedMouth.new(true, false)
	var long_at: Vector2 = long_body.bodies[0]
	long_body.events.stand_a_body(long_at, 40.0, GroundShape.segment(28.0, 12.0), Vector2.DOWN)
	var grazed := false
	var grazing := _day_one_turn_back(long_body.map, long_body.events, _southbound())
	for i in 30:
		grazed = grazing.asks(_frame_over(long_at + Vector2.RIGHT * 22.0 + Vector2.DOWN * 13.0, Vector2.UP, 0.2)) or grazed
	t.check(grazed and grazing.way().direction() == Vector2i.ZERO,
			"walking up the street beside a long body, her circle touching its side 13 px short of its middle, the bubble asks with no arrow")
	long_body.free_all()
	mouth.free_all()

## **A press whose answer changes while it is held is judged where it ends**: she stops head-on with a way back, slides
## along the body, and when the press completes the answer is another; the bubble that goes up is not over on the tick it
## goes up (it would be a flash that spends a show). Its arrow is the answer of that tick.
func _test_turn_back_is_not_over_on_the_tick_it_asks_after_a_slide(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var way := _southbound()
	var watcher := _day_one_turn_back(mouth.map, mouth.events, way)
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	watcher.asks(_frame_over(stopped, Vector2.DOWN, 0.2))
	way.back = Vector2i.DOWN
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN, 0.2)), "the press completes after the answer changed: it asks")
	watcher.shown()
	t.check(not watcher.is_over(_frame_over(stopped, Vector2.DOWN)),
			"and its bubble is not over on the tick it goes up")
	t.check(watcher.way().direction() == Vector2i.DOWN, "its arrow is the answer of the tick it went up")
	way.back = Vector2i.UP
	t.check(watcher.is_over(_frame_over(stopped, Vector2.DOWN)), "a later change still ends it")
	mouth.free_all()

## **`way()` answers for the press asked last and `is_over()` for the press the cloud stands with**: a second press
## under the standing cloud (a head-on press after one from the side, or the other way round) states its own way at
## once, and judges nothing until `stands_again()` says the cloud carries it, so a watch that has not taken it up does
## not see the standing arrow over for the sake of a way it does not carry.
func _test_turn_back_states_the_candidate_and_judges_the_press_that_stands(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var way := _southbound()
	var watcher := _day_one_turn_back(mouth.map, mouth.events, way)
	var body: Vector2 = mouth.bodies[0]
	var stop_at := _SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
	var head_on := body + Vector2.UP * stop_at
	var beside := body + Vector2.RIGHT * stop_at + Vector2.DOWN * 3.0
	watcher.asks(_frame_over(head_on, Vector2.DOWN))
	watcher.asks(_frame_over(head_on, Vector2.DOWN))
	watcher.shown()
	t.check(watcher.way().direction() == Vector2i.UP and not watcher.is_over(_frame_over(head_on, Vector2.DOWN)),
			"the first press, head-on, stands with the way back")
	watcher.asks(_frame_over(head_on + Vector2.UP * 60.0, Vector2.DOWN))
	watcher.asks(_frame_over(beside, Vector2.LEFT, 0.2))
	t.check(watcher.asks(_frame_over(beside, Vector2.LEFT, 0.2)), "she is pressed into the body's side: it asks again")
	t.check(watcher.way().direction() == Vector2i.ZERO,
			"a second press from the side states no way: the candidate has none")
	t.check(not watcher.is_over(_frame_over(beside, Vector2.LEFT)),
			"and the cloud that stands is not over for it: the way back is still the first press's")
	watcher.stands_again()
	t.check(watcher.way().direction() == Vector2i.ZERO and not watcher.is_over(_frame_over(beside, Vector2.LEFT)),
			"once the cloud carries the second press it stands with no arrow and has none to lose")
	way.back = Vector2i.DOWN
	t.check(not watcher.is_over(_frame_over(beside, Vector2.LEFT)), "a way back that appears does not give it one")
	mouth.free_all()

## **The turn-back bubble comes down once she walks away and stands while she is held at the barrier**
## (inbox #1860 in speckled-ibis): pressed head-on into a seal, with an arrow or without one, the bubble stands
## while she is held there, turned to face the way back or not, and is over once she is no longer pressed into the
## barrier and has moved `TurnBackWatcher.WALKED_AWAY_PIXELS` from where she was pressed, in any direction;
## a bubble that came down for walking away stays down. The watcher is asked each tick first, as `HintWatch` does.
func _test_turn_back_comes_down_once_she_walks_away(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	var away := TurnBackWatcher.WALKED_AWAY_PIXELS
	for has_arrow: bool in [true, false]:
		var way := _southbound() if has_arrow else _Way.new(Vector2i.DOWN, Vector2i.ZERO)
		var watcher := _day_one_turn_back(mouth.map, mouth.events, way)
		watcher.asks(_frame_over(stopped, Vector2.DOWN))
		t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)),
				"pressed into the seal the bubble asks (arrow: %s)" % has_arrow)
		watcher.shown()
		watcher.asks(_frame_over(stopped, Vector2.DOWN))
		t.check(not watcher.is_obsolete(_frame_over(stopped, Vector2.DOWN)),
				"held at the seal it stands (arrow: %s)" % has_arrow)
		watcher.asks(_frame_over(stopped, Vector2.UP))
		t.check(not watcher.is_obsolete(_frame_over(stopped, Vector2.UP)),
				"turned to face the way back, still held, it stands (arrow: %s)" % has_arrow)
		var short := _frame_over(stopped + Vector2.UP * (away - 1.0), Vector2.UP)
		watcher.asks(short)
		t.check(not watcher.is_obsolete(short), "a step short of walking away it stands")
		var gone := _frame_over(stopped + Vector2.UP * away, Vector2.UP)
		watcher.asks(gone)
		t.check(watcher.is_obsolete(gone), "once she has walked away it is over (arrow: %s)" % has_arrow)
		var further := _frame_over(stopped + Vector2.UP * 60.0, Vector2.UP)
		watcher.asks(further)
		t.check(watcher.is_obsolete(further), "and stays over as she goes on")
	mouth.free_all()

## **A press from a junction box ends when she walks away in any direction**: the fence stands against the box
## on one arm, the arrow points along another (here left, at a right angle to the press), and the bubble stands
## while she is held at the fence, comes down once she walks across the box (toward the park, away from the
## arrow) or along the arrow, and never on a step short of it.
func _test_turn_back_from_a_box_comes_down_when_she_walks_across_it_or_along_the_arrow(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var from := Lattices.px_at(Vector2(5.5, 3.5))
	var away := TurnBackWatcher.WALKED_AWAY_PIXELS
	var walks := {"across the box, toward the park": Vector2.DOWN, "along the arrow": Vector2.UP,
			"back the way she pressed from": Vector2.LEFT}
	for what: String in walks:
		var way := _Way.new(Vector2i.RIGHT, Vector2i.LEFT)
		var watcher := _day_one_turn_back(map, events, way)
		var press := _frame_over(from, Vector2.RIGHT, 0.4)
		watcher.asks(press)
		t.check(watcher.asks(press) and watcher.way().direction() == Vector2i.LEFT,
				"pressed into the fence from the box, the arrow is the arm she last walked")
		watcher.shown()
		watcher.asks(press)
		t.check(not watcher.is_obsolete(press), "held at the fence it stands")
		var heading: Vector2 = walks[what]
		var step := _frame_over(from + heading * (away - 1.0), heading)
		watcher.asks(step)
		t.check(not watcher.is_obsolete(step), "a step short of walking away it stands (%s)" % what)
		var gone := _frame_over(from + heading * away, heading)
		watcher.asks(gone)
		t.check(watcher.is_obsolete(gone), "walking %s it is over, the arrow unchanged (%s)" % [what, watcher.way().direction()])
	var held := _day_one_turn_back(map, events, _Way.new(Vector2i.RIGHT, Vector2i.LEFT))
	var pressing := _frame_over(from, Vector2.RIGHT, 0.4)
	held.asks(pressing)
	held.asks(pressing)
	held.shown()
	var ended := false
	for i in 30:
		held.asks(pressing)
		ended = ended or held.is_obsolete(pressing)
	t.check(not ended, "pressing on into the fence, it never ends")
	events.free()

## **A barrier on no street raises the bubble with no arrow**: the fenced park's closed ground has no street to be head-on
## along, so there is no direction to be true, and the bubble stands its time rather than coming down.
func _test_turn_back_asks_with_no_arrow_at_a_barrier_on_no_street(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	map.fence(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var way := _Way.new(Vector2i.ZERO, Vector2i.LEFT)
	var watcher := _day_one_turn_back(map, events, way)
	watcher.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(watcher.asks(_frame_at(Vector2i(5, 3), 0.2)) and watcher.way().direction() == Vector2i.ZERO,
			"pressed against a closed tile on no street, the bubble asks with no arrow")
	t.check(watcher.subject().names() == HintPictures.the_parks_fence().names(), "and shows the park's own fence")
	t.check(not watcher.is_obsolete(_frame_at(Vector2i(5, 3), 0.2)), "and stands its time")
	events.free()

## **Her tile is handed to the way back on every tick, pressed or not, and a new walk is passed on.**
func _test_turn_back_hands_her_tile_and_the_walk_to_the_way_back(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var way := _eastbound()
	var watcher := _day_one_turn_back(map, events, way)
	watcher.asks(_frame_at(Vector2i(0, 3), 0.2))
	watcher.asks(_frame_at(Vector2i(5, 3), 0.2))
	watcher.asks(_frame_at(Vector2i(4, 3), 0.2, Vector2.UP))
	var expected: Array[Vector2i] = [Vector2i(0, 3), Vector2i(5, 3), Vector2i(4, 3)]
	t.check(way.stood_on == expected,
			"each tick's tile, pressed or not, is handed on (%s)" % [way.stood_on])
	t.check(way.walks == 1, "the walk begun is passed on")
	watcher.begin_walk(null)
	t.check(way.walks == 2, "and so is each new one")
	events.free()

## A street laid for the watchers of the things she has seen: her sidewalk is the left one, ten tiles down.
func _seen_street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4), 24, true)
	return map

## The middle of her two lanes, `tiles` down the street from its first row.
func _her_at(tiles: float) -> Vector2:
	return Lattices.px_at(Vector2(Lattices.up().period() + 1, Lattices.across().period() + 4 + tiles))

## The middle of her left lane, `tiles` down the street, level with `_her_at()`.
func _on_her_lane(tiles: int) -> Vector2:
	return Vector2(_x(Lattices.up().period() + 0.5), _her_at(tiles).y)

## Where the line `tile` tiles across the map lies, in px (`Lattices.px_at()`).
static func _x(tile: float) -> float:
	return Lattices.px_at(Vector2(tile, 0.0)).x

## A door-like thing at `at` that is loud at `rate` within a long reach, named `row`.
func _seen_thing(at: Vector2, rate: float, row: String) -> _Door:
	var names: Array[StringName] = [StringName("events/%s" % row)]
	var thing := _Door.new(names)
	thing.thought_drawn = ThoughtPicture.overlaid(names, Vector2(32.0, 32.0))
	thing.position = at
	thing.body_at = at
	thing.box = Rect2(Vector2(-16.0, -16.0), Vector2(32.0, 32.0))
	thing.field_peak = 5.0 if rate > 0.0 else 0.0
	thing.loudest_rate = rate
	thing.loudest_reach = 1000.0
	thing.row_name = row
	return thing

## A watcher over a walk she has begun at `her`, with the thing in sight.
class _Seen:
	var map: FakeStreetMap
	var events: _Events
	var things: SeenThings
	var thing: _Door

	func free_all() -> void:
		events.free()
		thing.free()

func _seeing(thing: _Door, her: Vector2) -> _Seen:
	var seen := _Seen.new()
	seen.map = _seen_street()
	seen.events = _Events.new(Shipped.rows(), EventSurroundings.new())
	seen.events.show_things([thing] as Array[EventInstance])
	seen.things = SeenThings.new(seen.events, seen.map, NearestCrossing.new(seen.map))
	seen.thing = thing
	return seen

func _avoid(seen: _Seen) -> SeenThingWatcher:
	var watcher := SeenThingWatcher.new(seen.things)
	watcher.begin_walk(null)
	return watcher

## Asks `watcher` on the walk's first frame at `her` and on its second, a step on, and answers the second.
func _asked_after_a_step(watcher: SeenThingWatcher, her: Vector2) -> bool:
	watcher.asks(HintFrame.new(her, Vector2.DOWN, 0.1, true))
	return watcher.asks(HintFrame.new(her + Vector2(0.0, 4.0), Vector2.DOWN, 0.1, true))

## **Only a thing to avoid on her sidewalk is asked for**: one across the street asks nothing of her (inbox #2578), and no
## thought says that a thing is harmless.
func _test_a_seen_thing_is_asked_by_the_watcher_for_its_cases_and_place(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var here := _avoid(seen)
	t.check(_asked_after_a_step(here, her), "a thing to avoid on her sidewalk is asked for")
	t.check(here.subject() == loud.thought_picture(), "the thought is shown with the picture of the thing")
	seen.free_all()
	var far := _seen_thing(Vector2(_x(Lattices.up().period() + _far() + 0.5), _her_at(5).y), 10.0, "dog_walker")
	var across := _seeing(far, her)
	t.check(not _asked_after_a_step(_avoid(across), her), "a loud thing across the street is not")
	across.free_all()
	var quiet := _seen_thing(_on_her_lane(7), 0.0, "scaffold")
	var plain := _seeing(quiet, her)
	t.check(not _asked_after_a_step(_avoid(plain), her), "nor is a quiet one on her sidewalk")
	plain.free_all()

## **The crosswalk's thought does not scold her for a crossing a thought about a thing sent her on** ("I'll cross the
## street", then "I shouldn't walk in the road", would each undo the other): on the road headed for the far sidewalk it
## stays down, and the same step off the curb with no such thought, or down the road, brings it as ever.
func _test_the_zebra_stays_down_for_a_crossing_a_thought_sent_her_on(t: TestRunner) -> void:
	var made := _crossed_for(Vector2.DOWN)
	var told: SeenThingWatcher = made[0]
	var seen: _Seen = made[1]
	t.check(not told.way().is_none(), "she is told to cross")
	var zebra := UseZebraWatcher.new(seen.map, NearestCrossing.new(seen.map), told)
	t.check(zebra.asks(_over_the_road(seen.map, 6)), "before the thought is up, a step onto the road is answered with the crosswalk")
	told.shown()
	t.check(not zebra.asks(_over_the_road(seen.map, 6)), "sent across, it is not")
	t.check(zebra.asks(HintFrame.new(_on_the_road_beside(seen.map, _her_at(6)), Vector2.DOWN, 0.1, true)),
			"walking down the road, it is")
	seen.free_all()

## **The leave to cross is for that one crossing**: it ends once she is past the thing, once she has crossed, and once she
## has walked farther from where she was told than a crosswalk is looked for. A crossing begun on it keeps it while the thing walks past her, and a step off the curb and back does not use it up.
func _test_the_leave_to_cross_ends_past_the_thing_or_after_one_crossing(t: TestRunner) -> void:
	for case: String in ["past", "crossed", "walked away", "passed halfway over", "half a step"]:
		var made := _crossed_for(Vector2.DOWN)
		var told: SeenThingWatcher = made[0]
		var seen: _Seen = made[1]
		told.shown()
		var zebra := UseZebraWatcher.new(seen.map, NearestCrossing.new(seen.map), told)
		match case:
			"past":
				var past := HintFrame.new(_her_at(14), Vector2.DOWN, 0.1, true)
				_tick_both(told, zebra, past)
				t.check(_tick_both(told, zebra, _over_the_road(seen.map, 14)),
						"walked past it, a step onto the road is her own: the crosswalk is asked")
			"crossed":
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, 6)), "crossing as told, it is not asked")
				var over := Vector2(_x(Lattices.up().period() + _far() + 0.5), _her_at(6).y)
				_tick_both(told, zebra, HintFrame.new(over, Vector2.RIGHT, 0.1, true))
				_tick_both(told, zebra, HintFrame.new(_her_at(7), Vector2.LEFT, 0.1, true))
				t.check(_tick_both(told, zebra, _over_the_road(seen.map, 7)),
						"crossed once and back on her side, the next step onto the road is asked")
			"walked away":
				# Told at row 4, she turns back up her street and its crosswalk, the thing still ahead of her way.
				seen.map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4 - 12), 12, true)
				seen.map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 - 6),
						GameEnums.TileType.CROSSING)
				_tick_both(told, zebra, HintFrame.new(_her_at(-4), Vector2.UP, 0.1, true))
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, -4)),
						"eight tiles back, within a crosswalk's reach, crossing as told is not asked")
				_tick_both(told, zebra, HintFrame.new(_her_at(-4), Vector2.UP, 0.1, true))
				_tick_both(told, zebra, HintFrame.new(_her_at(-8), Vector2.UP, 0.1, true))
				t.check(_tick_both(told, zebra, _over_the_road(seen.map, -8)),
						"twelve tiles back, a step onto the road is her own: the crosswalk is asked")
			"passed halfway over":
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, 6)), "she steps off the curb as told")
				seen.thing.position = _on_her_lane(2)
				seen.thing.body_at = _on_her_lane(2)
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, 6)),
						"it walking past her halfway over does not bring the crosswalk up")
			"half a step":
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, 6)), "she steps off the curb as told")
				_tick_both(told, zebra, HintFrame.new(_her_at(6), Vector2.LEFT, 0.1, true))
				t.check(not _tick_both(told, zebra, _over_the_road(seen.map, 7)),
						"back and off again, she still has not crossed")
		seen.free_all()

## One tick as `HintWatch` runs it, the crosswalk's watcher asked before the thing's; answers whether the crosswalk is asked.
func _tick_both(told: SeenThingWatcher, zebra: UseZebraWatcher, frame: HintFrame) -> bool:
	var asked := zebra.asks(frame)
	told.asks(frame)
	return asked

## A frame of her stepping onto the road `tiles` down her street, headed for the far sidewalk.
func _over_the_road(map: CityMap, tiles: float) -> HintFrame:
	return HintFrame.new(_on_the_road_beside(map, _her_at(tiles)), Vector2.RIGHT, 0.1, true)

## The first point of the carriageway east of `her`.
static func _on_the_road_beside(map: CityMap, her: Vector2) -> Vector2:
	var at := her
	while map.tile_at(map.world_to_tile(at)) != GameEnums.TileType.ROAD:
		at.x += 4.0
	return at

## **A thought is counted under the hint and the thing's row, once a run; the shown thought names its case and its thing and is not asked again; given back
## it is offered again**.
func _test_a_seen_things_thought_is_counted_named_and_spent(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	t.check(_asked_after_a_step(watcher, her), "the thing is asked for")
	t.check(watcher.counted_as() == &"walk_wide/dog_walker", "and counted under the hint and its row")
	t.check(watcher.shows_a_run() == 1, "once a run")
	watcher.shown()
	t.check(watcher.about() == &"keep_away" and watcher.thing() == loud.get_instance_id(),
			"the shown thought names its case and the thing it is about")
	t.check(not watcher.asks(HintFrame.new(her + Vector2(0.0, 8.0), Vector2.DOWN, 0.1, true)), "and is not asked for again")
	watcher.show_given_back()
	t.check(watcher.asks(HintFrame.new(her + Vector2(0.0, 12.0), Vector2.DOWN, 0.1, true)),
			"a thought given back is offered again")
	watcher.begin_walk(null)
	t.check(watcher.about() == &"" and watcher.thing() == 0, "a walk afresh forgets what it was about")
	seen.free_all()

## A route that runs down her street and turns off it at the fourth row (rows p+7 and p+8 are in no junction box, so the corner's one
## tile is what the box test reads), out of reach of a thing 40 px loud eight rows down, the way `test_seen_things.gd` lays one.
func _route_that_turns_off() -> FakeLineRoute:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x, p.y + 4, 2, 3), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(p.x, p.y + 7, 12, 2), 3, Vector2i.RIGHT, true)
	return route

## **A thing that goes away while its thought stands** (freed, as a unit torn down is) leaves the thought's
## counting, its subject and its give-back safe: they read what was taken when the thing was sorted, so
## a higher hint that replaces the thought within its first second gives it back without a freed object.
func _test_a_thing_that_goes_away_while_its_thought_stands_is_still_given_back(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	var counted := watcher.counted_as()
	var silhouette := watcher.subject()
	watcher.shown()
	seen.events.show_things([] as Array[EventInstance])
	loud.free()
	t.check(watcher.thing() == 0, "a thing gone is no thing the thought is about")
	t.check(watcher.is_obsolete(HintFrame.new(her, Vector2.DOWN, 0.1, true)), "and its thought is obsolete")
	t.check(counted == &"walk_wide/dog_walker" and not silhouette.is_empty(),
			"what was read of it before it went is kept")
	watcher.show_given_back()
	t.check(watcher.about() == &"keep_away", "giving its thought back reads no freed object")
	seen.events.free()

## **A thought about a thing is obsolete once she sees nothing of it**, so it never stands for what is not in the picture.
func _test_a_seen_things_thought_is_obsolete_once_it_is_out_of_her_view(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	var on := HintFrame.new(her, Vector2.DOWN, 0.1, true)
	t.check(not watcher.is_obsolete(on), "with the thing in view it is not")
	seen.events.show_things([] as Array[EventInstance])
	t.check(watcher.is_obsolete(on), "with the thing out of her view it is")
	seen.free_all()

## **From under the exclamation mark a thought comes back only for what she sees whole and ahead of her then**, as it had to be
## to go up at all.
func _test_a_seen_things_thought_comes_back_only_for_what_she_sees_ahead(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	var on := HintFrame.new(her, Vector2.DOWN, 0.1, true)
	watcher.asks(on)
	t.check(watcher.comes_back(on), "still ahead of her and in view, it comes back")
	var away := HintFrame.new(her, Vector2.UP, 0.1, true)
	watcher.asks(away)
	t.check(not watcher.is_obsolete(away), "turned round, a cloud that stands would stay")
	t.check(not watcher.comes_back(away), "but one that waited does not come back")
	seen.free_all()

## **A thought to keep away does not come back once she has crossed to the other side**: the thing is still ahead of her and in view,
## and asks nothing of her any more; and one that stands is obsolete there.
func _test_a_keep_away_thought_ends_once_she_has_crossed(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "loose_dog")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	t.check(watcher.about() == SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), "fixture: the thought is to keep away")
	var over := her + Vector2(Lattices.px_at(Vector2(_far(), 0.0)).x, 0.0)
	var across := HintFrame.new(over, Vector2.DOWN, 0.1, true)
	watcher.asks(across)
	t.check(not watcher.comes_back(across), "across the street one that waited does not come back")
	t.check(watcher.is_obsolete(across), "and one that stands is obsolete")
	seen.free_all()

## **A thought to avoid is obsolete once the thing is behind her**.
func _test_a_seen_things_thought_is_obsolete_only_when_she_does_it_or_it_is_behind_her(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	t.check(not watcher.is_obsolete(HintFrame.new(her, Vector2.DOWN, 0.1, true)), "with the thing ahead of her it is not")
	t.check(not watcher.is_obsolete(HintFrame.new(her, Vector2.RIGHT, 0.1, true)),
			"nor when she turns to face another way: behind her is read from her way, not her heading")
	t.check(watcher.is_obsolete(HintFrame.new(_her_at(10), Vector2.DOWN, 0.1, true)), "with the thing behind her it is")
	seen.free_all()

## **Cross the street is for a body that leaves her no room, on her sidewalk**: one she can pass (it leaves her
## her own width beside it) asks nothing, and nor does one in the alley beside the sidewalk, whatever its
## reach (inbox #2045 in teal-gecko).
func _test_cross_the_street_is_not_for_a_body_she_can_pass_or_one_beside_her_sidewalk(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _Ground.new()
	_lay_a_street(map, Vector2i(corner.x, corner.y + 6), true)
	map.lay(Vector2i(corner.x + 2, corner.y + 4), GameEnums.TileType.CROSSING)
	var her := Vector2i(corner.x, corner.y + 8)
	var ahead := map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center()
	var passable := _Events.new(Shipped.rows(), EventSurroundings.new())
	passable.stand_a_body(ahead, 4.0)
	t.check(not CrossStreetWatcher.new(map, passable, NearestCrossing.new(map)).asks(_frame_at(her, 0.1, Vector2.DOWN)),
			"a body she can pass on her sidewalk asks nothing")
	var beside := _Events.new(Shipped.rows(), EventSurroundings.new())
	beside.stand_a_body(ahead + Vector2(-96.0, 0.0), 80.0)
	t.check(not CrossStreetWatcher.new(map, beside, NearestCrossing.new(map)).asks(_frame_at(her, 0.1, Vector2.DOWN)),
			"nor a body beside the sidewalk, however far its reach")
	passable.free()
	beside.free()

## **A thing on the street she has still to turn into is asked for once she has turned** (inbox #2578), and not from the
## street before: there it is not on her way yet. It is obsolete once she is on its street's far sidewalk.
func _test_a_thing_to_cross_for_is_asked_once_she_has_turned_into_its_street(t: TestRunner) -> void:
	var p := Lattices.game().box_origin(Vector2i.ONE)
	var dog := _seen_thing(_on_her_lane(5), 10.0, "dog_walker")
	dog.loudest_reach = 100.0
	dog.heard = 100.0
	var her := Lattices.px_at(Vector2(p.x - 3, p.y + 5))
	var seen := _seeing(dog, her)
	seen.map.lay_a_street(Vector2i(p.x - 12, p.y + 4), 12, false)
	seen.map.lay(Vector2i(p.x + 2, p.y + 10), GameEnums.TileType.CROSSING)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(p.x - 12, p.y + 4, 14, 2), 0, Vector2i.RIGHT, true)
	route.lay(Rect2i(p.x, p.y + 6, 2, 18), 14, Vector2i.DOWN, true)
	var watcher := _avoid(seen)
	watcher.begin_walk(route)
	watcher.asks(HintFrame.new(her, Vector2.RIGHT, 0.1, true))
	t.check(not watcher.asks(HintFrame.new(her + Vector2(4.0, 0.0), Vector2.RIGHT, 0.1, true)),
			"from the street before the turn, with the thing in view, nothing is asked")
	var turned := _her_at(1)
	t.check(watcher.asks(HintFrame.new(turned, Vector2.DOWN, 0.1, true)), "once she has turned onto its street it is")
	watcher.shown()
	t.check(watcher.about() == &"cross", "it is the cross case")
	t.check(not watcher.is_obsolete(HintFrame.new(turned, Vector2.DOWN, 0.1, true)), "and not obsolete there")
	t.check(watcher.is_obsolete(HintFrame.new(Vector2(_x(p.x + 5), _her_at(5).y), Vector2.DOWN, 0.1, true)),
			"it is obsolete on the far sidewalk of its street")
	seen.free_all()

## **A cross thought stands while she walks along her own street through a junction's stripes**: they cross a side
## street's carriageway and not the thing's, so she is not crossing it.
func _test_a_cross_thought_stands_while_she_walks_along_her_street_through_a_junctions_stripes(t: TestRunner) -> void:
	var dog := _seen_thing(_on_her_lane(12), 10.0, "dog_walker")
	dog.loudest_reach = 100.0
	dog.heard = 100.0
	var her := _her_at(4)
	var seen := _seeing(dog, her)
	seen.map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	for x: int in [Lattices.up().period(), Lattices.up().period() + 1]:
		for row: int in [Lattices.across().period() + 4 + 8, Lattices.across().period() + 4 + 9]:
			seen.map.lay(Vector2i(x, row), GameEnums.TileType.CROSSING)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	t.check(watcher.about() == &"cross", "it is the cross thought")
	for tiles: float in [6.0, 8.0, 8.5, 9.0, 9.5, 10.0]:
		t.check(not watcher.is_obsolete(HintFrame.new(_her_at(tiles),
				Vector2.DOWN, 0.1, true)),
				"it stands %.1f tiles down her street, over the side street's stripes" % tiles)
	seen.free_all()

## **A cross thought is obsolete while she crosses its street on its stripes**, headed across.
func _test_a_cross_thought_is_obsolete_while_she_crosses_its_street_on_its_stripes(t: TestRunner) -> void:
	var dog := _seen_thing(_on_her_lane(12), 10.0, "dog_walker")
	dog.loudest_reach = 100.0
	dog.heard = 100.0
	var her := _her_at(4)
	var seen := _seeing(dog, her)
	seen.map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	seen.map.lay(Vector2i(Lattices.up().period() + 3, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var watcher := _avoid(seen)
	_asked_after_a_step(watcher, her)
	watcher.shown()
	var on_stripes := Vector2(_x(Lattices.up().period() + 2.5), _her_at(6).y)
	t.check(watcher.is_obsolete(HintFrame.new(on_stripes, Vector2.RIGHT, 0.1, true)),
			"on its stripes, headed across, it is obsolete")
	t.check(not watcher.is_obsolete(HintFrame.new(on_stripes, Vector2.DOWN, 0.1, true)),
			"on its stripes, walking along the street, it is not")
	seen.free_all()

## A dog walker to cross for, standing on her sidewalk ten rows down, a crosswalk across the street, and the watcher of
## things to avoid on her sidewalk, asked on its first frame and a step on with her heading `heading`. The walk has a route
## down her street (`with_route`), so that the thing is sorted against the route's line whichever way she faces.
func _crossed_for(heading: Vector2, with_route := true) -> Array:
	var dog := _seen_thing(_on_her_lane(12), 10.0, "dog_walker")
	dog.loudest_reach = 100.0
	dog.heard = 100.0
	var her := _her_at(4)
	var seen := _seeing(dog, her)
	seen.map.lay(Vector2i(Lattices.up().period() + 2, Lattices.across().period() + 4 + 6), GameEnums.TileType.CROSSING)
	var watcher := _avoid(seen)
	if with_route:
		var p := Lattices.game().box_origin(Vector2i.ONE)
		var route := FakeLineRoute.new()
		route.lay(Rect2i(p.x, p.y + 4, 2, 24), 0, Vector2i.DOWN, true)
		watcher.begin_walk(route)
	watcher.asks(HintFrame.new(her, Vector2.DOWN, 0.1, true))
	watcher.asks(HintFrame.new(her + Vector2(0.0, 4.0), Vector2.DOWN, 0.1, true))
	# Turned to `heading` between two looks: the thing seen along her street stands, and her heading is this tick's.
	watcher.asks(HintFrame.new(her + Vector2(0.0, 4.0), heading, 0.01, true))
	return [watcher, seen]

## Her street runs down the screen and its far sidewalk lies to the right: the heading `degrees` off straight down, toward
## the far sidewalk or away from it.
func _off_the_street_line(degrees: float, toward_the_far_side: bool) -> Vector2:
	var lean := sin(deg_to_rad(degrees))
	return Vector2(lean if toward_the_far_side else -lean, cos(deg_to_rad(degrees)))

## **A thing to cross for names the way across the street**: the screen step to the far sidewalk, a way she walks (the slim
## arrow) where the far sidewalk is not behind the way she walks, and a way back (the U-turn arrow) where it is. Her heading
## picks the manner and never the direction. Slanting over the street toward the far sidewalk she already does it, and is told nothing.
func _test_a_thing_to_cross_for_names_the_way_across_slim_or_back_by_her_heading(t: TestRunner) -> void:
	for one: Array in [[Vector2.DOWN, ThoughtWay.Manner.WALK, "walking along her street"],
			[Vector2(-1.0, 1.0).normalized(), ThoughtWay.Manner.BACK, "walking diagonally away from it"],
			[_off_the_street_line(1.0, false), ThoughtWay.Manner.WALK, "a finger a degree off straight along, away from it"],
			[_off_the_street_line(1.0, true), ThoughtWay.Manner.WALK, "a finger a degree off straight along, toward it"],
			[_off_the_street_line(44.0, false), ThoughtWay.Manner.WALK, "44 degrees off the street's line, away from it"],
			[_off_the_street_line(46.0, false), ThoughtWay.Manner.BACK, "46 degrees off the street's line, away from it"]]:
		var made := _crossed_for(one[0])
		var watcher: SeenThingWatcher = made[0]
		var way := watcher.way()
		t.check(way.manner() == one[1] and way.direction() == Vector2i.RIGHT,
				"%s: the way across is to the right, as a %s (%s)" % [one[2],
				"way she walks" if one[1] == ThoughtWay.Manner.WALK else "way back", way.manner()])
		var seen: _Seen = made[1]
		seen.free_all()
	for degrees: float in [20.0, 45.0]:
		var made := _crossed_for(_off_the_street_line(degrees, true))
		var watcher: SeenThingWatcher = made[0]
		t.check(watcher.subject().is_empty() and watcher.way().is_none(),
				"%.0f degrees off the street's line, toward the far sidewalk: nothing is named" % degrees)
		var seen: _Seen = made[1]
		seen.free_all()

## **No other case names a way**: a thing to keep away from keeps the sound lines, and the watcher with nothing to name
## states none.
func _test_no_other_case_of_a_thing_seen_names_a_way(t: TestRunner) -> void:
	var her := _her_at(2)
	var loud := _seen_thing(_on_her_lane(7), 10.0, "dog_walker")
	var seen := _seeing(loud, her)
	var keep_away := _avoid(seen)
	t.check(keep_away.way().is_none(), "with nothing asked yet it names no way")
	t.check(_asked_after_a_step(keep_away, her) and keep_away.way().is_none(),
			"a thing to keep away from names none (no crosswalk to cross by)")
	keep_away.shown()
	t.check(not keep_away.is_over(HintFrame.new(her, Vector2.DOWN, 0.1, true)), "and its arrow is never over")
	seen.free_all()

## **The arrow is over where crossing is no longer the answer**: the thing's noise has fallen under the walking decay
## on her sidewalk, or the far sidewalk has been shut abreast of it, or it has gone over to the far sidewalk. The thing that
## stands is judged and not the candidate the watcher asks about next.
func _test_the_arrow_of_a_thing_to_cross_for_is_over_when_crossing_is_no_longer_the_answer(t: TestRunner) -> void:
	var made := _crossed_for(Vector2.DOWN)
	var watcher: SeenThingWatcher = made[0]
	var seen: _Seen = made[1]
	watcher.shown()
	t.check(watcher.about() == &"cross", "the thing stands as a thing to cross for")
	var frame := HintFrame.new(_her_at(4) + Vector2(0.0, 8.0), Vector2.DOWN, 0.1, true)
	t.check(not watcher.is_over(frame), "as it went up, the arrow is not over")
	# Asked again after the show, the watcher's candidate is none (the thing is spent): the thing that stands is judged.
	watcher.asks(frame)
	seen.thing.loudest_rate = Tuning.EXCITEMENT_DECAY_WALKING - 1.0
	t.check(watcher.is_over(frame), "the thing's noise fallen under the walking decay, the arrow is over (the standing thing judged)")
	seen.free_all()
	made = _crossed_for(Vector2.DOWN)
	watcher = made[0]
	seen = made[1]
	watcher.shown()
	seen.map.close(Vector2i(Lattices.up().period() + _far(), Lattices.across().period() + 4 + 12))
	t.check(watcher.is_over(frame), "a tile of the far sidewalk shut abreast of it, the arrow is over")
	seen.free_all()

## **An arrow that came off stays off for that cloud**: when crossing stops answering and she then steps onto the stripes
## headed across, and turns round on her own sidewalk, the arrow does not come back (an arrow that came off is not one she
## follows); the next cloud's arrow is judged afresh. The walk is a day with no route, the cafe tables' arrow of seed 23.
func _test_an_arrow_that_came_off_stays_off_for_that_cloud(t: TestRunner) -> void:
	var made := _crossed_for(Vector2.DOWN, false)
	var watcher: SeenThingWatcher = made[0]
	var seen: _Seen = made[1]
	watcher.shown()
	var own_side := HintFrame.new(_her_at(5), Vector2.DOWN, 0.1, true)
	t.check(not watcher.is_over(own_side), "the arrow stands true as it goes up")
	seen.thing.loudest_rate = Tuning.EXCITEMENT_DECAY_WALKING - 1.0
	t.check(watcher.is_over(own_side), "its noise fallen under the walking decay, it comes off")
	seen.thing.loudest_rate = 10.0
	var on_stripes := Vector2(_x(Lattices.up().period() + 2.5), _her_at(6).y)
	t.check(watcher.is_over(HintFrame.new(on_stripes, Vector2.RIGHT, 0.1, true)),
			"on the stripes, headed across, it stays off: it is not one she follows")
	t.check(watcher.is_over(HintFrame.new(_her_at(5), Vector2.LEFT, 0.1, true)),
			"and on her own side again, turned round, with the thing loud as it was")
	watcher.shown()
	t.check(not watcher.is_over(own_side), "the next cloud's arrow is judged afresh")
	seen.free_all()

## **An arrow she is following stays**: crossing that street toward the far sidewalk, on its carriageway or stripes, and
## across it on the far sidewalk, the arrow is not over though crossing is no longer the answer.
func _test_the_arrow_of_a_thing_to_cross_for_stays_while_she_follows_it(t: TestRunner) -> void:
	var made := _crossed_for(Vector2.DOWN)
	var watcher: SeenThingWatcher = made[0]
	var seen: _Seen = made[1]
	watcher.shown()
	t.check(watcher.about() == &"cross", "the thing stands as a thing to cross for")
	seen.thing.loudest_rate = Tuning.EXCITEMENT_DECAY_WALKING - 1.0
	var on_stripes := Vector2(_x(Lattices.up().period() + 2.5), _her_at(6).y)
	t.check(not watcher.is_over(HintFrame.new(on_stripes, Vector2.RIGHT, 0.1, true)),
			"on its stripes, headed across, she follows the arrow")
	var across := Vector2(_x(Lattices.up().period() + _far() + 1), _her_at(8).y)
	t.check(not watcher.is_over(HintFrame.new(across, Vector2.DOWN, 0.1, true)), "and across the street, on its far sidewalk")
	t.check(watcher.is_over(HintFrame.new(_her_at(5), Vector2.DOWN, 0.1, true)),
			"back on her own side, with the noise fallen, it is over")
	seen.free_all()

## **On a day with no route she turns toward the far side and the arrow stays**: a heading is no part of whether the arrow
## is true, so turning diagonally to cross, which re-sorts the thing as no case for a watcher that read her way again, takes
## nothing off the cloud.
func _test_the_arrow_stays_on_a_day_with_no_route_as_she_turns_toward_the_far_side(t: TestRunner) -> void:
	var made := _crossed_for(Vector2.DOWN, false)
	var watcher: SeenThingWatcher = made[0]
	var seen: _Seen = made[1]
	watcher.shown()
	t.check(watcher.about() == &"cross", "the thing stands as a thing to cross for")
	for heading: Vector2 in [Vector2(1.0, 1.0).normalized(), Vector2(1.0, 0.3).normalized(), Vector2.RIGHT]:
		t.check(not watcher.is_over(HintFrame.new(_her_at(5), heading, 0.1, true)),
				"turned to %s on her sidewalk, the arrow is not over" % [heading])
	seen.free_all()

## A baby as far as the walk home's watcher asks of one: asleep or not, as the case sets it.
class _Sleeper extends RefCounted:
	var _asleep := false

	func set_asleep(asleep: bool) -> void:
		_asleep = asleep

	func is_asleep() -> bool:
		return _asleep

## A way home that answers the step set for a tile, none for any other, and keeps the step an arrow points where the
## case says it is still true there.
class _HomeIn extends WayHome:
	var steps := {}
	var still_true: Array[Vector2i] = []
	var walks := 0
	var made_ready := 0
	var carried_on := 0
	var walked := []

	func _init() -> void:
		super(null, func() -> DayReach: return null, null, null)

	## Overrides WayHome.begin_walk.
	func begin_walk() -> void:
		walks += 1

	## Overrides WayHome.get_ready.
	func get_ready() -> void:
		made_ready += 1

	## Overrides WayHome.carry_on.
	func carry_on() -> void:
		carried_on += 1

	## Overrides WayHome.toward.
	func toward(at: Vector2, _heading: Vector2, standing := Vector2i.ZERO, walks := false) -> Vector2i:
		walked.append(walks)
		var tile := Lattices.game().grid().tile_at(at)
		if standing != Vector2i.ZERO and still_true.has(tile):
			return standing
		return steps.get(tile, Vector2i.ZERO)

## Her own doorstep, a tile of the map laid as home, and a sidewalk tile away from it.
func _a_home_and_a_walk() -> _Ground:
	var map := _Ground.new()
	map.lay(Vector2i(2, 2), GameEnums.TileType.HOME)
	map.lay(Vector2i(2, 8), GameEnums.TileType.SIDEWALK)
	return map

## **The walk home's thought asks while the baby sleeps**, on every tick, one show a run that stays counted
## through a lost day, obsolete once she wakes, and never on the doorstep, where the day is won.
func _test_head_home_asks_while_the_baby_sleeps(t: TestRunner) -> void:
	var baby := _Sleeper.new()
	var watcher := HeadHomeWatcher.new(_a_home_and_a_walk(), baby.is_asleep, _HomeIn.new())
	watcher.begin_walk(null)
	var away := _frame_at(Vector2i(2, 8))
	t.check(watcher.shows_a_run() == 1 and watcher.stays_through_a_lost_day(),
			"once in a run, and a lost day does not give it back")
	t.check(not watcher.asks(away), "nothing while she is awake")
	baby.set_asleep(true)
	t.check(watcher.asks(away), "asked as she falls asleep")
	watcher.shown()
	t.check(watcher.asks(away), "and on every tick she sleeps: only the watch knows whether it was seen")
	t.check(not watcher.asks(_frame_at(Vector2i(2, 2))), "nothing on her own doorstep")
	t.check(not watcher.is_obsolete(away), "true while the baby sleeps")
	baby.set_asleep(false)
	t.check(watcher.is_obsolete(away) and not watcher.asks(away), "obsolete and silent once she wakes")

## **A walk that begins with the baby asleep asks nothing**, the escape's sections and retries, even where she
## wakes and falls asleep on it; the next walk that begins awake is asked about again.
func _test_head_home_asks_nothing_on_a_walk_begun_asleep(t: TestRunner) -> void:
	var baby := _Sleeper.new()
	var watcher := HeadHomeWatcher.new(_a_home_and_a_walk(), baby.is_asleep, _HomeIn.new())
	var away := _frame_at(Vector2i(2, 8))
	baby.set_asleep(true)
	watcher.begin_walk(null)
	t.check(not watcher.asks(away) and not watcher.asks(away), "asleep from the start: nothing")
	baby.set_asleep(false)
	t.check(not watcher.asks(away), "awake again: nothing")
	baby.set_asleep(true)
	t.check(not watcher.asks(away), "and nothing when she falls asleep again on that walk")
	baby.set_asleep(false)
	watcher.begin_walk(null)
	t.check(not watcher.asks(away), "a walk begun awake")
	baby.set_asleep(true)
	t.check(watcher.asks(away), "asks when she falls asleep")

## The walk home's watcher on a walk begun awake, over `home`, with the baby then asleep.
func _heading_home(baby: _Sleeper, home: _HomeIn) -> HeadHomeWatcher:
	var watcher := HeadHomeWatcher.new(_a_home_and_a_walk(), baby.is_asleep, home)
	watcher.begin_walk(null)
	watcher.get_ready()
	watcher.asks(_frame_at(Vector2i(2, 8)))
	baby.set_asleep(true)
	return watcher

## **The arrow is the next step from where she stands**, each tick the cloud stands: it goes up with the first, keeps it
## while it is true, takes another where the way turns and none where there is no way, the thought standing on alone.
func _test_head_homes_arrow_is_the_next_step_from_where_she_stands(t: TestRunner) -> void:
	var home := _HomeIn.new()
	home.steps = {Vector2i(2, 8): Vector2i.LEFT, Vector2i(3, 8): Vector2i.UP, Vector2i(4, 8): Vector2i.UP}
	home.still_true = [Vector2i(3, 8)]
	var baby := _Sleeper.new()
	var watcher := _heading_home(baby, home)
	t.check(home.walks == 1 and home.made_ready == 1, "a walk begun and made ready has its way home worked out")
	t.check(home.carried_on == 1, "and each tick asked takes one share of a sweep under way (%d)" % home.carried_on)
	t.check(watcher.asks(_frame_at(Vector2i(2, 8), 0.1, Vector2.LEFT))
			and watcher.way().direction() == Vector2i.LEFT and watcher.way().manner() == ThoughtWay.Manner.WALK,
			"it goes up though she already walks the arrow's way, which then points ahead")
	watcher.shown()
	t.check(watcher.stands_again(), "the standing cloud takes each tick's way")
	var pointed: Array[Vector2i] = []
	for tile: Vector2i in [Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8)]:
		var frame := _frame_at(tile, 0.1, Vector2.LEFT)
		t.check(watcher.asks(frame), "asked while it stands, at %s" % tile)
		pointed.append(watcher.way().direction())
		t.check(not watcher.is_over(frame) and not watcher.is_obsolete(frame), "and never untrue while she sleeps")
	t.check(pointed == ([Vector2i.LEFT, Vector2i.LEFT, Vector2i.UP, Vector2i.ZERO] as Array[Vector2i]),
			"kept while true, turned with the way, off where none is right (%s)" % [pointed])
	watcher.cloud_down()
	watcher.asks(_frame_at(Vector2i(3, 8)))
	t.check(watcher.way().direction() == Vector2i.UP, "a cloud that came down leaves no step to keep")
	home.walked.clear()
	for walks: bool in [true, false]:
		watcher.asks(HintFrame.new(_frame_at(Vector2i(3, 8)).position(), Vector2.LEFT, 0.1, walks))
		watcher.way()
	t.check(home.walked == [true, false], "and the way is told whether she walks (%s)" % [home.walked])

## **The symbol and the arrow do not flicker**: an arrow goes the tick there is none, whether it has stood long or not, and
## the symbol then stands alone for a second before another comes, however often one was right in between; as it does
## where the cloud went up without one.
func _test_head_homes_symbol_stands_alone_for_a_second_at_least(t: TestRunner) -> void:
	var home := _HomeIn.new()
	var here := Vector2i(2, 8)
	var baby := _Sleeper.new()
	var watcher := _heading_home(baby, home)
	watcher.asks(_frame_at(here))
	watcher.shown()
	var stood: Array[float] = []
	for time in 2:
		home.steps = {here: Vector2i.LEFT}
		var seconds := 0.0
		while seconds < 5.0:
			watcher.asks(_frame_at(here, 0.1))
			seconds += 0.1
			if not watcher.way().is_none():
				break
			# Right and not right by turns, which is what would flicker.
			home.steps = {} if home.steps.has(here) and seconds < HintWatch.STAND_SECONDS * 0.8 else {here: Vector2i.LEFT}
		stood.append(seconds)
		home.steps = {}
		watcher.asks(_frame_at(here, 0.1))
		t.check(watcher.way().is_none(), "an arrow that is no longer right goes at once")
	t.check(stood.all(func(seconds: float) -> bool: return absf(seconds - HintWatch.STAND_SECONDS) < 0.15),
			"and comes back when the symbol has stood alone for %.1f s (%s)" % [HintWatch.STAND_SECONDS, stood])

func _test_head_homes_arrow_is_a_turn_where_home_lies_behind_her(t: TestRunner) -> void:
	var home := _HomeIn.new()
	home.steps = {Vector2i(2, 8): Vector2i.LEFT}
	var baby := _Sleeper.new()
	var watcher := _heading_home(baby, home)
	watcher.asks(_frame_at(Vector2i(2, 8), 0.1, Vector2.RIGHT))
	t.check(watcher.way().manner() == ThoughtWay.Manner.BACK and watcher.way().direction() == Vector2i.LEFT,
			"home behind her: the way back, pointing where home is")
	watcher.asks(_frame_at(Vector2i(2, 8), 0.1, Vector2.UP))
	t.check(watcher.way().manner() == ThoughtWay.Manner.WALK, "home to her side: the slim arrow")

## **The standing arrow says what to do from where she faces now**: the turn-around while home is behind her, the slim
## one once she has turned to it, holding on the line between them; and once she has woken, an arrow she turns away
## from is untrue.
func _test_head_homes_standing_arrow_follows_the_way_she_faces(t: TestRunner) -> void:
	var baby := _Sleeper.new()
	var home := _HomeIn.new()
	home.steps = {Vector2i(2, 8): Vector2i.LEFT}
	var watcher := _heading_home(baby, home)
	var line := Vector2(Vector2i.LEFT).rotated(deg_to_rad(135.0))
	watcher.asks(_frame_at(Vector2i(2, 8), 0.1, Vector2.RIGHT))
	watcher.shown()
	var drawn: Array[ThoughtWay.Manner] = []
	for heading: Vector2 in [Vector2.RIGHT, line.rotated(deg_to_rad(-2.0)), Vector2.UP, line.rotated(deg_to_rad(2.0)),
			Vector2.LEFT, Vector2.RIGHT]:
		watcher.asks(_frame_at(Vector2i(2, 8), 0.1, heading))
		var way := watcher.way()
		drawn.append(way.manner())
		t.check(way.direction() == Vector2i.LEFT, "the step is the same, headed %s" % heading)
	var turn := ThoughtWay.Manner.BACK
	var on := ThoughtWay.Manner.WALK
	t.check(drawn == ([turn, turn, on, on, on, turn] as Array[ThoughtWay.Manner]),
			"turn-around behind her, slim once she faces home, held on the line (%s)" % [drawn])
	baby.set_asleep(false)
	var here := _frame_at(Vector2i(2, 8), 0.1, Vector2.LEFT)
	watcher.asks(here)
	t.check(watcher.is_over(here), "woken and turned toward home, the turn-around is untrue")

## Once she has woken the cloud has a second left and is asked nothing more: its arrow stays where it is still the way
## home and is untrue where it is not.
func _test_head_homes_arrow_goes_untrue_once_she_woke_and_walks_elsewhere(t: TestRunner) -> void:
	var baby := _Sleeper.new()
	var home := _HomeIn.new()
	home.steps = {Vector2i(2, 8): Vector2i.LEFT, Vector2i(3, 8): Vector2i.UP}
	var watcher := _heading_home(baby, home)
	watcher.asks(_frame_at(Vector2i(2, 8)))
	watcher.shown()
	baby.set_asleep(false)
	var here := _frame_at(Vector2i(2, 8))
	watcher.asks(here)
	t.check(not watcher.is_over(here) and watcher.is_obsolete(here), "still the way home where she woke")
	var there := _frame_at(Vector2i(3, 8))
	watcher.asks(there)
	t.check(watcher.is_over(there), "and not where the way is another")
