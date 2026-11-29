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

	func lay(tile: Vector2i, type: GameEnums.TileType) -> void:
		_ground[tile] = type

	func close(tile: Vector2i) -> void:
		_closed[tile] = true

	func bar(tile: Vector2i) -> void:
		_barred[tile] = true

	## Overrides CityMap.tile_at.
	func tile_at(tile: Vector2i) -> GameEnums.TileType:
		return _ground.get(tile, GameEnums.TileType.BUILDING)

	## Overrides CityMap.is_closed.
	func is_closed(tile: Vector2i) -> bool:
		return _closed.has(tile)

	## Overrides CityMap.is_barred_at.
	func is_barred_at(tile: Vector2i) -> bool:
		return _barred.has(tile)

## A route that runs over the one tile column `x`, passes `junctions` and has its park at `park`.
class _Route extends TutorialRoute:
	var _x := 0
	var _park := Rect2i()

	func _init(x: int, park: Rect2i, junctions: Array[Vector2i] = [], park_block := Vector2i.ZERO) -> void:
		super(null, StreetNetwork.Segment.new(Vector2i(0, 0), true),
				[] as Array[StreetNetwork.Segment], junctions, park_block, Rect2i())
		_x = x
		_park = park

	## Overrides TutorialRoute.runs_over.
	func runs_over(tile: Vector2i) -> bool:
		return tile.x == _x

	## Overrides TutorialRoute.has_in_its_park.
	func has_in_its_park(tile: Vector2i) -> bool:
		return _park.has_point(tile)

## A live solid body as far as the turn-back bubble asks of one: where it stands, how far it
## stops her and the one piece of ground shape it holds her off with.
class _Body extends FakeEvent:
	var _piece: StandingPiece
	var _names: Array[StringName] = []

	func _init(at: Vector2, reach: float, shape: GroundShape, axis: Vector2,
			names: Array[StringName]) -> void:
		body_at = at
		solid_extent = reach
		_piece = StandingPiece.new(at, shape, axis)
		_names = names

	## Overrides EventInstance.silhouette.
	func silhouette() -> Array[StringName]:
		return _names

	## Overrides EventInstance.standing_pieces.
	func standing_pieces() -> Array[StandingPiece]:
		return [_piece] as Array[StandingPiece]

## A straight walk that answers the direction set on it, and keeps the tile, the place and the heading
## it was last asked with.
class _Walk extends StraightWalk:
	var way := Vector2i.LEFT
	var from_tile := Vector2i.ZERO
	var place := Callable()
	var facing := Vector2.ZERO

	func _init() -> void:
		super(null)

	## Overrides StraightWalk.toward.
	func toward(tile: Vector2i, reaches: Callable, heading: Vector2) -> Vector2i:
		from_tile = tile
		place = reaches
		facing = heading
		return way

## A door in sight, shown small as the names set on it.
class _Door extends FakeEvent:
	var _names: Array[StringName] = []

	func _init(names: Array[StringName]) -> void:
		_names = names

	## Overrides EventInstance.silhouette.
	func silhouette() -> Array[StringName]:
		return _names

## The names of a skip's silhouette: the picture of a body the suite stands.
const SKIP: Array[StringName] = [&"events/skip"]

## Events whose solid bodies stand at the points set on them, and whose doors in sight are set.
class _Events extends EventManager:
	var _bodies: Array[_Body] = []
	var _doors: Array[EventInstance] = []

	## Stands a solid body at `at`: a disc of `reach` radius, or the `shape` given (a long van), lying
	## along `axis`, that stops her within `reach` of its centre.
	func stand_a_body(at: Vector2, reach := 0.0, shape: GroundShape = null, axis := Vector2.RIGHT,
			names: Array[StringName] = SKIP) -> void:
		var piece_shape := shape if shape != null else GroundShape.point(reach)
		_bodies.append(_Body.new(at, reach, piece_shape, axis, names))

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

## A source whose caret is the one set on it, shown small as the names set on it (a stall's, unless
## told otherwise).
class _Source extends ExcitementSource:
	var _given := 0
	var _names: Array[StringName] = [&"events/stall"]
	var _colours: Array[Color] = []

	func _init(body: Node2D, caret: int, names: Array[StringName] = [&"events/stall"],
			colours: Array[Color] = []) -> void:
		super(body)
		_given = caret
		_names = names
		_colours = colours

	## Overrides ExcitementSource.silhouette_tints.
	func silhouette_tints() -> Array[Color]:
		return _colours

	## Overrides ExcitementSource.silhouette.
	func silhouette() -> Array[StringName]:
		return _names

	## Overrides ExcitementSource.caret_strength.
	func caret_strength() -> int:
		return _given

## A set of sources that is the sources handed it.
class _Sources extends ExcitementSources:
	var _sources: Array[ExcitementSource] = []

	func _init(sources: Array[ExcitementSource]) -> void:
		_sources = sources

	## Overrides ExcitementSources.every_source.
	func every_source(into: Array) -> void:
		into.append_array(_sources)

func run(t: TestRunner) -> void:
	_test_back_to_the_route_asks_after_a_moment_off_it(t)
	_test_back_to_the_route_asks_only_with_a_straight_way_back(t)
	_test_turn_back_points_back_along_the_barred_street(t)
	_test_back_to_the_route_is_armed_again_once_she_is_on_it(t)
	_test_back_to_the_route_stops_in_the_park_until_the_next_walk(t)
	_test_no_route_no_bubble(t)
	_test_the_zebra_asks_on_the_road_with_a_crossing_near(t)
	_test_the_way_to_the_park_asks_at_the_start_and_when_the_park_comes_into_view(t)
	_test_walk_wide_asks_for_an_amber_caret_ahead(t)
	_test_turn_back_waits_until_she_has_pressed_into_a_closure(t)
	_test_turn_back_is_silent_walking_the_route_past_a_sealed_side_street(t)
	_test_turn_back_asks_when_she_is_stopped_by_a_seal(t)
	_test_turn_back_counts_the_press_afresh_after_a_break(t)
	_test_turn_back_answers_to_a_closing_body_only(t)
	_test_turn_back_is_not_hidden_by_a_body_that_closes_nothing(t)
	_test_turn_back_asks_nothing_for_a_long_body_beside_her_line(t)
	_test_turn_back_waits_for_the_press_on_a_later_day(t)
	_test_turn_back_is_silent_approaching_a_sealed_side_street_on_a_later_day(t)
	_test_a_later_day_press_names_the_body_that_closes_its_street(t)
	_test_cross_the_street_asks_when_her_sidewalk_is_closed_and_the_far_one_open(t)
	_test_the_chalk_mark_asks_once_a_walk_when_it_comes_into_view(t)
	_test_the_hut_asks_for_a_door_she_has_not_met(t)
	_test_walk_wide_and_the_hut_ask_only_for_a_thing_with_a_picture(t)
	_test_each_watcher_names_the_thing_it_is_about(t)

func _frame_at(tile: Vector2i, seconds := 0.1, heading := Vector2.RIGHT) -> HintFrame:
	return HintFrame.new(Vector2(tile * Tuning.TILE_SIZE) + Vector2.ONE * 16.0, heading, seconds)

func _back_to(route: TutorialRoute, walk: StraightWalk = null) -> BackToRouteWatcher:
	var watcher := BackToRouteWatcher.new(_Ground.new(), walk if walk != null else _Walk.new())
	watcher.begin_walk(route)
	return watcher

## **Back to the route carries a straight arrow, true or none**: it asks only with a straight walk to
## the route's ground, points the way the walk goes, is asked for her own tile, the route's ground and
## her heading, and is over when she is back on the route or no straight walk remains.
func _test_back_to_the_route_asks_only_with_a_straight_way_back(t: TestRunner) -> void:
	var walk := _Walk.new()
	var watcher := _back_to(_Route.new(10, Rect2i()), walk)
	t.check(watcher.asks(_frame_at(Vector2i(13, 4), 1.0, Vector2.UP)), "off the route with a way back, it asks")
	t.check(watcher.direction() == Vector2i.LEFT, "the arrow points the way the straight walk goes")
	t.check(walk.from_tile == Vector2i(13, 4) and walk.facing == Vector2.UP,
			"the walk is asked from her own tile, with the way she faces to break a tie")
	t.check(walk.place.call(Vector2i(10, 9)) and not walk.place.call(Vector2i(11, 9)),
			"and for the route's own ground")
	t.check(not watcher.is_over(_frame_at(Vector2i(13, 4))), "while the way remains the bubble stays")
	walk.way = Vector2i.UP
	watcher.asks(_frame_at(Vector2i(13, 4)))
	t.check(watcher.direction() == Vector2i.UP, "a way back that changes is followed, read each tick")
	walk.way = Vector2i.ZERO
	t.check(not watcher.asks(_frame_at(Vector2i(13, 4), 1.0)) and watcher.is_over(_frame_at(Vector2i(13, 4))),
			"with no straight walk left she has turned a corner: no ask, and a bubble up comes down")
	t.check(watcher.direction() == Vector2i.ZERO, "and there is no arrow")
	walk.way = Vector2i.LEFT
	t.check(watcher.is_over(_frame_at(Vector2i(10, 4))), "back on the route the moment is over")
	watcher.asks(_frame_at(Vector2i(10, 4)))
	t.check(watcher.direction() == Vector2i.ZERO, "and on the route it points nowhere")
	var stuck := _Walk.new()
	stuck.way = Vector2i.ZERO
	var lost := _back_to(_Route.new(10, Rect2i()), stuck)
	t.check(not lost.asks(_frame_at(Vector2i(13, 4), 5.0)),
			"with no straight walk from the start, however long she is off the route, nothing asks")

func _test_back_to_the_route_asks_after_a_moment_off_it(t: TestRunner) -> void:
	var watcher := _back_to(_Route.new(10, Rect2i()))
	t.check(not watcher.asks(_frame_at(Vector2i(10, 4))), "on the route it does not ask")
	t.check(not watcher.asks(_frame_at(Vector2i(13, 4), 0.2)), "a step off the route is no leaving")
	t.check(watcher.asks(_frame_at(Vector2i(13, 4), 1.0)), "off it for a moment, it asks")
	t.check(watcher.every_time(), "it is the hint that shows every time")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i(13, 4), 1.0)), "once shown it waits to be re-armed")

func _test_back_to_the_route_is_armed_again_once_she_is_on_it(t: TestRunner) -> void:
	var watcher := _back_to(_Route.new(10, Rect2i()))
	watcher.asks(_frame_at(Vector2i(14, 4), 1.0))
	watcher.shown()
	watcher.asks(_frame_at(Vector2i(10, 4)))
	t.check(watcher.asks(_frame_at(Vector2i(14, 4), 1.0)), "leaving again asks again")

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

func _test_the_way_to_the_park_asks_at_the_start_and_when_the_park_comes_into_view(t: TestRunner) -> void:
	var period := CityMap.period()
	var park_block := Vector2i(1, 1)
	var route := _Route.new(-1, CityMap.block_rect(park_block), [Vector2i(1, 0)] as Array[Vector2i], park_block)
	var map := _Ground.new()
	var view := _View.new()
	var watcher := WayToParkWatcher.new(map, view)
	watcher.begin_walk(route)
	var start := Vector2i(2, 2)
	var park := map.tile_rect_to_world(CityMap.block_rect(park_block))
	t.check(watcher.asks(_frame_at(start)), "it asks as play starts")
	t.check(watcher.asks(_frame_at(start)), "and keeps asking until it is shown")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i(period + 2, 2))),
			"once shown it does not ask again at a junction the route turns at")
	t.check(not watcher.asks(_frame_at(start)), "nor while the park is out of her view")
	view.show_rect(park)
	t.check(watcher.asks(_frame_at(start)), "the park coming into her view asks")
	watcher.shown()
	view.hide_rects()
	view.show_rect(park)
	t.check(not watcher.asks(_frame_at(start)), "and only that once: the park still in view asks no more")
	var in_the_park := CityMap.block_rect(park_block).get_center()
	var late := WayToParkWatcher.new(map, view)
	late.begin_walk(route)
	t.check(not late.asks(_frame_at(in_the_park)), "in the park it stops")
	t.check(not late.asks(_frame_at(start)), "and stays stopped for the rest of the walk")
	late.begin_walk(route)
	t.check(late.asks(_frame_at(start)), "a retried day 1 starts it again")
	var seen_at_the_start := WayToParkWatcher.new(map, view)
	seen_at_the_start.begin_walk(route)
	seen_at_the_start.shown()
	t.check(not seen_at_the_start.asks(_frame_at(start)),
			"a park already in view when the start's bubble goes up is not shown a second time")

func _test_walk_wide_asks_for_an_amber_caret_ahead(t: TestRunner) -> void:
	var ahead := Node2D.new()
	ahead.position = Vector2(100.0, 0.0)
	var behind := Node2D.new()
	behind.position = Vector2(-100.0, 0.0)
	t.add_child(ahead)
	t.add_child(behind)
	var amber := _Source.new(ahead, WalkWideWatcher.AMBER)
	var sets: Array[ExcitementSources] = [_Sources.new([amber] as Array[ExcitementSource])]
	var watcher := WalkWideWatcher.new(sets)
	var facing_east := HintFrame.new(Vector2.ZERO, Vector2.RIGHT, 0.1)
	t.check(watcher.asks(facing_east), "an amber caret ahead of her asks")
	watcher.shown()
	t.check(not watcher.asks(facing_east), "once shown it waits for the way ahead to clear")
	t.check(not watcher.asks(HintFrame.new(Vector2.ZERO, Vector2.LEFT, 0.1)), "behind her it asks nothing")
	t.check(watcher.asks(facing_east), "and once it has cleared, asks again")
	var red := WalkWideWatcher.new([_Sources.new([_Source.new(ahead, 2)] as Array[ExcitementSource])]
			as Array[ExcitementSources])
	t.check(not red.asks(facing_east), "the doubled red caret is not a noise to walk wide of")
	var far_behind := WalkWideWatcher.new([_Sources.new([_Source.new(behind, WalkWideWatcher.AMBER)]
			as Array[ExcitementSource])] as Array[ExcitementSources])
	t.check(not far_behind.asks(facing_east), "an amber caret behind her asks nothing")
	ahead.free()
	behind.free()

func _street_row(map: _Ground, y: int, from: int, to: int) -> void:
	for x in range(from, to + 1):
		map.lay(Vector2i(x, y), GameEnums.TileType.SIDEWALK)

## A turn-back watcher on a day-1 walk (a walk with a tutorial route).
func _day_one_turn_back(map: CityMap, events: EventManager) -> TurnBackWatcher:
	var watcher := TurnBackWatcher.new(map, events)
	watcher.begin_walk(_Route.new(-1, Rect2i()))
	return watcher

## A turn-back watcher on a later day's walk (no tutorial route), where the press applies as well.
func _later_day_turn_back(map: CityMap, events: EventManager) -> TurnBackWatcher:
	var watcher := TurnBackWatcher.new(map, events)
	watcher.begin_walk(null)
	return watcher

## She comes along the street west of the hand-drawn lattice's first junction box (x 0 to 5 on row 3)
## and into the box, the way the game puts her against a closure's barrier on the box's far mouth.
func _come_into_the_box_from_the_west(watcher: TurnBackWatcher) -> void:
	watcher.asks(_frame_at(Vector2i(-1, 3), 0.0))
	watcher.asks(_frame_at(Vector2i(0, 3), 0.0))

func _frame_over(at: Vector2, heading: Vector2, seconds := 0.2) -> HintFrame:
	return HintFrame.new(at, heading, seconds)

## **A closure ahead asks once she has pressed into it, not when it comes near**: the rectangle in
## front of her body reaches a closed tile only from the last tile before it, and the press takes
## `TurnBackWatcher.PRESS_SECONDS`.
func _test_turn_back_waits_until_she_has_pressed_into_a_closure(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var watcher := _day_one_turn_back(map, events)
	_come_into_the_box_from_the_west(watcher)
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

## **On a later day the press names what closes the street, and only that**: the body that
## closes its street, never a body beside it that closes nothing; a closure, whose barrier is the
## fixed picture, names none; and a soft-sealed tile with no live body on it is no barrier, so
## pressing against it asks nothing.
func _test_a_later_day_press_names_the_body_that_closes_its_street(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	var sealed: Vector2i = mouth.map.world_to_tile(body)
	var decoy: Array[StringName] = [&"events/stall"]
	mouth.events.stand_a_body(mouth.map.tile_to_world(sealed + Vector2i.LEFT), 20.0, null, Vector2.RIGHT, decoy)
	var watcher := _later_day_turn_back(mouth.map, mouth.events)
	watcher.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)) and watcher.subject() == SKIP,
			"a sealed body she is pressed against is named by its own silhouette, not the one beside it that closes nothing (%s)"
			% [watcher.subject()])
	mouth.free_all()
	var closure_map := _Ground.new()
	_street_row(closure_map, 3, 0, 20)
	closure_map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var at_a_closure := _later_day_turn_back(closure_map, events)
	_come_into_the_box_from_the_west(at_a_closure)
	at_a_closure.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(at_a_closure.asks(_frame_at(Vector2i(5, 3), 0.2)) and at_a_closure.subject().is_empty(),
			"a closure she is pressed against names no body: its barrier is the fixed picture")
	events.free()
	var empty := _SealedMouth.new(true, false)
	var no_body := _later_day_turn_back(empty.map, empty.events)
	no_body.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(not no_body.asks(_frame_over(stopped, Vector2.DOWN, 5.0)),
			"a soft-sealed tile with no live body on it asks nothing")
	empty.free_all()

## The lattice a hand-drawn lesson street stands on: a horizontal street of six tiles across (its
## sidewalks the two outer rows each side), a junction box at its east end of the box and a side
## street running south from the box, whose two sidewalks are soft-sealed `SEAL_ROWS_PAST` tiles
## past the box with a body on each.
class _SealedMouth:
	var map := _Ground.new()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var origin := Vector2i(CityMap.period(), CityMap.period())
	## Where each body stands (the centre of its tile) and how far round it it stops her.
	var bodies: Array[Vector2] = []
	const BODY_REACH := 16.0
	const SEAL_ROWS_PAST := 2
	var _with_bodies := true

	func _init(seal_both_sidewalks := true, with_bodies := true) -> void:
		_with_bodies = with_bodies
		var width := Tuning.STREET_WIDTH
		for x in range(origin.x - 12, origin.x + width + 12):
			for offset in width:
				map.lay(origin + Vector2i(x - origin.x, offset), _type_at(offset))
		for y in range(origin.y + width, origin.y + width + 10):
			for offset in width:
				map.lay(Vector2i(origin.x + offset, y), _type_at(offset))
		var row := origin.y + width + SEAL_ROWS_PAST
		var left := Vector2i(origin.x, row)
		var right := Vector2i(origin.x + width - Tuning.SIDEWALK_WIDTH, row)
		_seal(left)
		if seal_both_sidewalks:
			_seal(right)

	func _type_at(offset: int) -> GameEnums.TileType:
		if offset < Tuning.SIDEWALK_WIDTH or offset >= Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH:
			return GameEnums.TileType.SIDEWALK
		return GameEnums.TileType.ROAD

	func _seal(tile: Vector2i) -> void:
		for i in Tuning.SIDEWALK_WIDTH:
			map.seal_soft_tile(tile + Vector2i(i, 0))
		var at := map.tile_to_world(tile)
		if _with_bodies:
			events.stand_a_body(at, BODY_REACH)
		bodies.append(at)

	func free_all() -> void:
		events.free()

## **Walking the route past a sealed side street shows nothing**: every tile middle of the
## junction box and of the street's last four tiles before it, facing each of the four ways, for a
## second, asks nothing.
func _test_turn_back_is_silent_walking_the_route_past_a_sealed_side_street(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _day_one_turn_back(mouth.map, mouth.events)
	var asked := 0
	var frames := 0
	var width := Tuning.STREET_WIDTH
	for x in range(mouth.origin.x - 4, mouth.origin.x + width):
		for y in range(mouth.origin.y, mouth.origin.y + width):
			for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				frames += 1
				if watcher.asks(_frame_at(Vector2i(x, y), 1.0, heading)):
					asked += 1
	t.check(frames > 100 and asked == 0,
			"no tile of the route's ground asks, facing any way (%d of %d)" % [asked, frames])
	mouth.free_all()

## **Walking into the sealed street shows the bubble**, only once she is stopped against the body.
func _test_turn_back_asks_when_she_is_stopped_by_a_seal(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _day_one_turn_back(mouth.map, mouth.events)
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
	var watcher := _day_one_turn_back(mouth.map, mouth.events)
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

## **Which bodies close a street**: a pair thinned to one body leaves the far sidewalk open (the
## cross-the-street bubble's case); a hard seal on a barred street asks; a body on a street held
## for the catalogue only (a café, a district door's hut) does not.
func _test_turn_back_answers_to_a_closing_body_only(t: TestRunner) -> void:
	var thinned := _SealedMouth.new(false)
	var watcher := _day_one_turn_back(thinned.map, thinned.events)
	var body: Vector2 = thinned.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(not watcher.asks(_frame_over(stopped, Vector2.DOWN, 5.0)),
			"a pair thinned to one body leaves the far sidewalk open: nothing")
	thinned.free_all()
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	events.stand_a_body(map.tile_to_world(Vector2i(5, 3)), 16.0)
	events.stand_a_body(map.tile_to_world(Vector2i(11, 3)), 16.0)
	map.bar(Vector2i(11, 3))
	var hard := _day_one_turn_back(map, events)
	var at_the_cafe := map.tile_to_world(Vector2i(5, 3)) + Vector2.LEFT * (16.0 + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(not hard.asks(_frame_over(at_the_cafe, Vector2.RIGHT, 5.0)),
			"pressed against a body on a street held for no body across it (a café, a door's hut): nothing")
	var against := map.tile_to_world(Vector2i(11, 3)) + Vector2.LEFT * (16.0 + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	t.check(hard.asks(_frame_over(against, Vector2.RIGHT, 5.0)), "a hard seal's body on a barred street asks")
	t.check(not _day_one_turn_back(map, events).asks(_frame_over(against, Vector2.UP, 5.0)),
			"nor does a building beside her")
	events.free()

## **A body that closes nothing does not hide one that does**: both stand on the stretch ahead of
## her, the one that closes nothing first in the world's order, and she is pressed against both.
func _test_turn_back_is_not_hidden_by_a_body_that_closes_nothing(t: TestRunner) -> void:
	var map := _Ground.new()
	for y in range(2, 6):
		_street_row(map, y, 0, 20)
	map.bar(Vector2i(9, 4))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var cafe := Vector2(9.0 * 32.0 + 16.0, 3.0 * 32.0 + 30.0)
	var seal := Vector2(9.0 * 32.0 + 16.0, 4.0 * 32.0 + 2.0)
	events.stand_a_body(cafe, 16.0)
	t.check(not _day_one_turn_back(map, events).asks(_frame_over(_stopped_west_of(cafe, 16.0), Vector2.RIGHT, 5.0)),
			"pressed against a body that closes nothing: nothing")
	events.stand_a_body(seal, 16.0)
	t.check(_day_one_turn_back(map, events).asks(_frame_over(_stopped_west_of(cafe, 16.0), Vector2.RIGHT, 5.0)),
			"with a seal's body beside it on the same stretch, it asks, whichever the world lists first")
	events.free()

## **A long body beside her line is not in front of her**: a van lying along the street, its
## middle 39 px to her side and 51 px ahead, leaves her ground to walk on; its reach grown as a
## square would have caught it. Pressed against it, she is asked.
func _test_turn_back_asks_nothing_for_a_long_body_beside_her_line(t: TestRunner) -> void:
	var map := _Ground.new()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var her := Vector2(3.0 * 32.0 + 16.0, 9.0 * 32.0 + 16.0)
	var van := her + Vector2(39.0, -51.0)
	map.bar(map.world_to_tile(van))
	events.stand_a_body(van, 40.0, GroundShape.segment(28.0, 12.0), Vector2.RIGHT)
	var watcher := _day_one_turn_back(map, events)
	t.check(not watcher.asks(_frame_over(her, Vector2.UP, 5.0)),
			"a van beside her line, with open ground ahead of her: nothing")
	t.check(watcher.asks(_frame_over(her + Vector2(35.0, -17.0), Vector2.UP, 5.0)),
			"the same van, in front of her and pressed against: it asks")
	events.free()

## **A later day waits for the press too**: a walk with no tutorial route asks neither four tiles
## off nor right up to the barrier at the first moment, only once she has pressed against it.
func _test_turn_back_waits_for_the_press_on_a_later_day(t: TestRunner) -> void:
	var map := _Ground.new()
	_street_row(map, 3, 0, 20)
	map.close(Vector2i(6, 3))
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var watcher := _later_day_turn_back(map, events)
	_come_into_the_box_from_the_west(watcher)
	t.check(not watcher.asks(_frame_at(Vector2i(0, 3), 5.0)), "a closure far off asks nothing, however long she waits")
	t.check(not watcher.asks(_frame_at(Vector2i(3, 3), 5.0)), "nor a few tiles along her heading")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 0.2)), "against it, the first moment asks nothing")
	t.check(watcher.asks(_frame_at(Vector2i(5, 3), 0.2)), "pressed for the press time, it asks")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 0.2, Vector2.LEFT)), "walking away from it, nothing")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 5.0)), "once shown it waits for the way to open")
	t.check(not watcher.asks(_frame_at(Vector2i(5, 3), 5.0, Vector2.LEFT)), "turned away, it is armed again")
	t.check(watcher.asks(_frame_at(Vector2i(5, 3), 5.0)), "and asks at the closure once more")
	events.free()

## **A later day's ground holds no tile that asks without a press**: every tile of the junction and
## of the side street short of the seal, facing the seal for a second, asks nothing.
func _test_turn_back_is_silent_approaching_a_sealed_side_street_on_a_later_day(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _later_day_turn_back(mouth.map, mouth.events)
	var asked := 0
	var frames := 0
	for y in range(mouth.origin.y, mouth.origin.y + Tuning.STREET_WIDTH + _SealedMouth.SEAL_ROWS_PAST - 1):
		for x in range(mouth.origin.x, mouth.origin.x + Tuning.STREET_WIDTH):
			frames += 1
			if watcher.asks(_frame_at(Vector2i(x, y), 1.0, Vector2.DOWN)):
				asked += 1
	t.check(frames > 20 and asked == 0,
			"no tile short of the seal asks, facing it for a second (%d of %d)" % [asked, frames])
	mouth.free_all()

func _test_cross_the_street_asks_when_her_sidewalk_is_closed_and_the_far_one_open(t: TestRunner) -> void:
	var period := CityMap.period()
	var map := _Ground.new()
	var x0 := period
	var y0 := period + 6
	for y in range(y0 - 12, y0 + 12):
		for offset in range(Tuning.STREET_WIDTH):
			var type := GameEnums.TileType.ROAD
			if offset < Tuning.SIDEWALK_WIDTH or offset >= Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH:
				type = GameEnums.TileType.SIDEWALK
			map.lay(Vector2i(x0 + offset, y), type)
	map.lay(Vector2i(x0 + 2, y0 - 8), GameEnums.TileType.CROSSING)
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var crossings := NearestCrossing.new(map)
	var her := Vector2i(x0, y0)
	var south := Vector2.DOWN
	var watcher := CrossStreetWatcher.new(map, events, crossings)
	t.check(not watcher.asks(_frame_at(her, 0.1, south)), "an open sidewalk asks nothing")
	events.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center())
	t.check(watcher.asks(_frame_at(her, 0.1, south)), "a body on her sidewalk ahead, the far one open, asks")
	t.check(not watcher.asks(_frame_at(her, 0.1, Vector2.UP)), "walking away from the body, nothing")
	t.check(not watcher.asks(_frame_at(her, 0.1, Vector2.RIGHT)), "nor across the street")
	watcher.shown()
	t.check(not watcher.asks(_frame_at(her, 0.1, south)), "once shown it waits for the moment to pass")
	var both := _Events.new(Shipped.rows(), EventSurroundings.new())
	both.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(1, 2), Vector2i.ONE)).get_center())
	both.stand_a_body(map.tile_rect_to_world(Rect2i(her + Vector2i(4, 2), Vector2i.ONE)).get_center())
	t.check(not CrossStreetWatcher.new(map, both, crossings).asks(_frame_at(her, 0.1, south)),
			"with the far sidewalk closed too, crossing is no answer")
	var bare := NearestCrossing.new(_Ground.new())
	t.check(not CrossStreetWatcher.new(map, events, bare).asks(_frame_at(her, 0.1, south)),
			"with no crossing within reach, there is nothing to cross by: nothing")
	events.free()
	both.free()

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
	var hut := _Door.new(SKIP)
	var other := _Door.new(SKIP)
	var watcher := WalkThroughHutWatcher.new(events)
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

## **A thing with no silhouette puts no bubble up**: the amber caret over a source that is shown as
## nothing, and a door that is shown as nothing, ask nothing.
func _test_walk_wide_and_the_hut_ask_only_for_a_thing_with_a_picture(t: TestRunner) -> void:
	var ahead := Node2D.new()
	ahead.position = Vector2(100.0, 0.0)
	t.add_child(ahead)
	var no_names: Array[StringName] = []
	var bare := WalkWideWatcher.new([_Sources.new([_Source.new(ahead, WalkWideWatcher.AMBER, no_names)]
			as Array[ExcitementSource])] as Array[ExcitementSources])
	t.check(not bare.asks(HintFrame.new(Vector2.ZERO, Vector2.RIGHT, 0.1)),
			"an amber caret over a thing with no picture asks nothing")
	ahead.free()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var nameless := _Door.new(no_names)
	events.show_doors([nameless] as Array[EventInstance])
	var watcher := WalkThroughHutWatcher.new(events)
	watcher.begin_walk(null)
	t.check(not watcher.asks(_frame_at(Vector2i.ZERO)), "a door with no picture asks nothing")
	nameless.free()
	events.free()

## **Each watcher that has a thing in front of her names it**, for the picture the bubble shows: the
## body she is stopped against, the source under the amber caret, the door in sight. A hint without
## one names nothing.
func _test_each_watcher_names_the_thing_it_is_about(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var turn_back := _day_one_turn_back(mouth.map, mouth.events)
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	turn_back.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(turn_back.asks(_frame_over(stopped, Vector2.DOWN)) and turn_back.subject() == SKIP,
			"turn back names the body she is stopped against")
	turn_back.begin_walk(null)
	t.check(turn_back.subject().is_empty(), "and nothing once the walk begins afresh")
	mouth.free_all()
	var ahead := Node2D.new()
	ahead.position = Vector2(100.0, 0.0)
	t.add_child(ahead)
	var noise: Array[StringName] = [&"events/leaf_blower"]
	var wide := WalkWideWatcher.new([_Sources.new([_Source.new(ahead, WalkWideWatcher.AMBER, noise)]
			as Array[ExcitementSource])] as Array[ExcitementSources])
	t.check(wide.asks(HintFrame.new(Vector2.ZERO, Vector2.RIGHT, 0.1)) and wide.subject() == noise,
			"walk wide names the source under the amber caret")
	var coat: Array[Color] = [Color.CRIMSON, Color.WHITE]
	var walker: Array[StringName] = [&"crowd/walker_front_body", &"crowd/walker_front_trim"]
	var by_walker := WalkWideWatcher.new([_Sources.new([_Source.new(ahead, WalkWideWatcher.AMBER, walker, coat)]
			as Array[ExcitementSource])] as Array[ExcitementSources])
	t.check(by_walker.asks(HintFrame.new(Vector2.ZERO, Vector2.RIGHT, 0.1)) and by_walker.subject_tints() == coat,
			"and the colours the street draws it in, a walker's coat among them")
	by_walker.begin_walk(null)
	t.check(by_walker.subject_tints().is_empty(), "none once the walk begins afresh")
	ahead.free()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var hut: Array[StringName] = [&"events/hut_south"]
	var door := _Door.new(hut)
	events.show_doors([door] as Array[EventInstance])
	var through := WalkThroughHutWatcher.new(events)
	through.begin_walk(null)
	t.check(through.asks(_frame_at(Vector2i.ZERO)) and through.subject() == hut,
			"walk through the hut names the door in sight")
	door.free()
	events.free()
	var park := WayToParkWatcher.new(_Ground.new(), _View.new())
	var street_events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var cross := CrossStreetWatcher.new(_Ground.new(), street_events, NearestCrossing.new(_Ground.new()))
	t.check(park.subject().is_empty() and cross.subject().is_empty(),
			"a hint with no single thing in front of her names none")
	street_events.free()

## **Turn back points back along the barred street, and only for a head-on press**: she is on the
## street itself, walking along it into the barrier. The arrow points away from the barrier toward
## the side she stands on, along the street's axis (down a street running up the screen, either way
## along one running across it), unchanged when she turns, over once her tile is off the street or
## she is on the barrier's other side. A press from the side of a body (across the street into it,
## off its middle or level with it) asks nothing: it has no side of the barrier she came by. A closure's
## barrier stands against the junction box, so it is pressed from the box and points back along the arm
## she came into the box by.
func _test_turn_back_points_back_along_the_barred_street(t: TestRunner) -> void:
	var mouth := _SealedMouth.new()
	var watcher := _day_one_turn_back(mouth.map, mouth.events)
	var body: Vector2 = mouth.bodies[0]
	var stopped := body + Vector2.UP * (_SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS
			+ Stroller.PRAM_BODY_RADIUS)
	watcher.asks(_frame_over(stopped, Vector2.DOWN))
	t.check(watcher.asks(_frame_over(stopped, Vector2.DOWN)) and watcher.direction() == Vector2i.UP,
			"pressed head-on into a seal on a street running up the screen from the north, back is up")
	watcher.shown()
	watcher.asks(_frame_over(stopped, Vector2.UP))
	t.check(watcher.direction() == Vector2i.UP and not watcher.is_over(_frame_over(stopped, Vector2.UP)),
			"turned round, the arrow is unchanged and the bubble stands")
	watcher.asks(_frame_over(stopped, Vector2.LEFT))
	t.check(watcher.direction() == Vector2i.UP, "and turned across the street, unchanged still")
	var past_it := body + Vector2.DOWN * 96.0
	watcher.asks(_frame_over(past_it, Vector2.DOWN))
	t.check(watcher.direction() == Vector2i.DOWN and watcher.is_over(_frame_over(past_it, Vector2.DOWN)),
			"got round to the barrier's other side, back would point the way she goes: the moment is over")
	var in_the_box := mouth.map.tile_to_world(mouth.origin + Vector2i(2, 3))
	var walked_back := _day_one_turn_back(mouth.map, mouth.events)
	walked_back.asks(_frame_over(stopped, Vector2.DOWN))
	walked_back.asks(_frame_over(stopped, Vector2.DOWN))
	walked_back.asks(_frame_over(in_the_box, Vector2.UP))
	t.check(walked_back.is_over(_frame_over(in_the_box, Vector2.UP)),
			"in the junction box the street opens from, the moment is over")
	var stop_at := _SealedMouth.BODY_REACH + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
	for off_the_middle: float in [3.0, 14.0, -14.0, 30.0]:
		var beside := body + Vector2.RIGHT * stop_at + Vector2.DOWN * off_the_middle
		var side_on := _day_one_turn_back(mouth.map, mouth.events)
		var asked := false
		for i in 30:
			asked = side_on.asks(_frame_over(beside, Vector2.LEFT, 0.2)) or asked
		t.check(not asked, "pressed into the body from its side, %.0f px along it from its middle, nothing asks" % off_the_middle)
	var long_body := _SealedMouth.new(true, false)
	var long_at: Vector2 = long_body.bodies[0]
	long_body.events.stand_a_body(long_at, 40.0, GroundShape.segment(28.0, 12.0), Vector2.DOWN)
	var grazed := false
	var grazing := _day_one_turn_back(long_body.map, long_body.events)
	for i in 30:
		grazed = grazing.asks(_frame_over(long_at + Vector2.RIGHT * 22.0 + Vector2.DOWN * 13.0, Vector2.UP, 0.2)) or grazed
	t.check(not grazed, "walking up the street beside a long body, her circle touching its side 13 px short of its middle, nothing asks")
	long_body.free_all()
	mouth.free_all()
	var map := _Ground.new()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	_street_row(map, 3, 0, 20)
	map.close(Vector2i(6, 3))
	map.close(Vector2i(13, 3))
	# A closure's barrier stands on the street's first tile row, against the junction box, so she
	# presses it from the box: the arrow points back along the arm she came into the box by.
	var from_the_west := _day_one_turn_back(map, events)
	_come_into_the_box_from_the_west(from_the_west)
	from_the_west.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(from_the_west.asks(_frame_at(Vector2i(5, 3), 0.2)) and from_the_west.direction() == Vector2i.LEFT,
			"pressed into a closure from the junction box she came into from the west, back is left")
	from_the_west.shown()
	from_the_west.asks(_frame_at(Vector2i(5, 3), 0.2, Vector2.LEFT))
	t.check(from_the_west.direction() == Vector2i.LEFT and not from_the_west.is_over(_frame_at(Vector2i(5, 3), 0.2, Vector2.LEFT)),
			"turned round, the arrow is unchanged: it comes from where she has been, not from her heading")
	from_the_west.asks(_frame_at(Vector2i(0, 3), 0.2, Vector2.LEFT))
	t.check(not from_the_west.is_over(_frame_at(Vector2i(0, 3), 0.2, Vector2.LEFT)),
			"and stands as she walks back across the box")
	from_the_west.asks(_frame_at(Vector2i(-1, 3), 0.2, Vector2.LEFT))
	t.check(not from_the_west.is_over(_frame_at(Vector2i(-1, 3), 0.2, Vector2.LEFT)),
			"and out along the arm she came by")
	from_the_west.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(from_the_west.asks(_frame_at(Vector2i(5, 3), 0.2)) and not from_the_west.is_over(_frame_at(Vector2i(5, 3), 0.2)),
			"pressed again after walking back, it asks and stands: nothing of the first press is left over")
	var from_the_east := _day_one_turn_back(map, events)
	from_the_east.asks(_frame_at(Vector2i(20, 3), 0.0, Vector2.LEFT))
	from_the_east.asks(_frame_at(Vector2i(19, 3), 0.0, Vector2.LEFT))
	from_the_east.asks(_frame_at(Vector2i(14, 3), 0.2, Vector2.LEFT))
	t.check(from_the_east.asks(_frame_at(Vector2i(14, 3), 0.2, Vector2.LEFT)) and from_the_east.direction() == Vector2i.RIGHT,
			"and from the box she came into from the east, right")
	for column in range(0, 21):
		map.lay(Vector2i(3, column), GameEnums.TileType.SIDEWALK)
	var from_the_south := _day_one_turn_back(map, events)
	from_the_south.asks(_frame_at(Vector2i(3, 6), 0.0, Vector2.UP))
	from_the_south.asks(_frame_at(Vector2i(3, 5), 0.0, Vector2.UP))
	from_the_south.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(from_the_south.asks(_frame_at(Vector2i(5, 3), 0.2)) and from_the_south.direction() == Vector2i.DOWN,
			"came into the box up its south arm and turned east into the closure, back is down the south arm, the way she came")
	from_the_south.asks(_frame_at(Vector2i(3, 6), 0.2, Vector2.DOWN))
	t.check(from_the_south.is_over(_frame_at(Vector2i(3, 6), 0.2, Vector2.DOWN)),
			"and the arrow is over once she is out along that arm, which is not the barred street")
	var never_on_a_street := _day_one_turn_back(map, events)
	never_on_a_street.asks(_frame_at(Vector2i(5, 3), 0.2))
	t.check(not never_on_a_street.asks(_frame_at(Vector2i(5, 3), 5.0)) and never_on_a_street.direction() == Vector2i.ZERO,
			"in a box she did not come into from a street (no arm is known), nothing asks")
	map.close(Vector2i(3, 9))
	var along_the_street := _day_one_turn_back(map, events)
	along_the_street.asks(_frame_at(Vector2i(3, 10), 0.2, Vector2.UP))
	t.check(along_the_street.asks(_frame_at(Vector2i(3, 10), 0.2, Vector2.UP))
			and along_the_street.direction() == Vector2i.DOWN,
			"on a street running up the screen, pressed from the south on the street itself, back is down")
	var in_a_box := _day_one_turn_back(map, events)
	map.close(Vector2i(3, 3))
	in_a_box.asks(_frame_at(Vector2i(2, 3), 0.2))
	t.check(not in_a_box.asks(_frame_at(Vector2i(2, 3), 0.2)) and in_a_box.direction() == Vector2i.ZERO,
			"a barrier in a junction box answers no direction, and the bubble does not ask")
	events.free()
