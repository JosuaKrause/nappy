extends RefCounted
## **The turn-here thought** (`TurnHereWatcher`): on either far corner of the junction the route turns at, with a barrier
## seen on both sidewalks ahead; silent before the crossing street and on its crosswalk, with one sidewalk open or out of
## the picture, once she heads the way on, on her walk home after the turn or the park, and on a walk with no bend; over where the way on cannot be walked. The map is
## the hand-drawn street map, the bend a value laid on its lattice, the events a fake that holds the bodies it is given.

## The junction she turns at: she comes to it walking left, and the route goes up.
const TURN := Vector2i(4, 4)

func run(t: TestRunner) -> void:
	_test_it_asks_on_either_far_corner_and_nowhere_before(t)
	_test_both_sidewalks_must_be_blocked_in_her_sight(t)
	_test_it_is_silent_and_obsolete_once_she_heads_the_way_on(t)
	_test_its_arrow_is_over_where_the_way_on_cannot_be_walked(t)
	_test_it_asks_once_a_walk_and_only_on_a_route_with_a_bend(t)
	_test_it_belongs_to_the_way_out_alone(t)

## A route that answers the bend it was given.
class _Route extends FakeLineRoute:
	var _given: TutorialRoute.Bend

	func _init(given: TutorialRoute.Bend) -> void:
		super()
		_given = given

	## Overrides TutorialRoute.bend.
	func bend() -> TutorialRoute.Bend:
		return _given

## Solid bodies, each in her sight unless it was stood out of it.
class _Events extends EventManager:
	var _bodies: Array[FakeEvent] = []
	var _unseen: Array[EventInstance] = []

	func stand(at: Vector2, picture: StringName, seen := true) -> void:
		var body := _Barrier.new(at, picture)
		_bodies.append(body)
		if not seen:
			_unseen.append(body)

	## Overrides EventManager._notification.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for body in _bodies:
				body.free()

	## Overrides EventManager.bodies_centred_on.
	func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in _bodies:
			if stretch.has_point(body.body_position()):
				found.append(body)
		return found

	## Overrides EventManager.sees_half_of.
	func sees_half_of(instance: EventInstance) -> bool:
		return not _unseen.has(instance)

## A body as wide as a sidewalk, with a picture of its own.
class _Barrier extends FakeEvent:
	var _picture: StringName

	func _init(at: Vector2, picture: StringName) -> void:
		body_at = at
		solid = true
		solid_extent = Tuning.TILE_SIZE
		_picture = picture

	## Overrides FakeEvent.silhouette.
	func silhouette() -> Array[StringName]:
		return [_picture] as Array[StringName]

## The junction, its bend, and the middles of what she stands on.
class _Junction:
	var map := StreetMap.full()
	var events := _Events.new(Shipped.rows(), EventSurroundings.new())
	var corners: Array[Rect2i] = []
	var ahead: Array[Rect2i] = []
	var park := Lattices.game().block_rect(TURN + Vector2i(0, -2))
	var watcher: TurnHereWatcher

	func _init(barriers := true) -> void:
		var lattice := map.lattice()
		for side in 2:
			corners.append(lattice.corner_rect(TURN, Vector2i(0, side)))
		ahead = lattice.sidewalk_bands(lattice.street_rect(TURN + Vector2i.LEFT, true), true)
		if barriers:
			events.stand(middle(ahead[0]), &"upper")
			events.stand(middle(ahead[1]), &"lower")
		watcher = TurnHereWatcher.new(map, events)
		watcher.begin_walk(_Route.new(bend()))

	func bend() -> TutorialRoute.Bend:
		return TutorialRoute.Bend.new(Vector2i.LEFT, Vector2i.UP, corners, ahead,
				[map.lattice().box_rect(TURN), map.lattice().street_rect(TURN + Vector2i.UP, false)],
				[park, map.lattice().street_rect(TURN + Vector2i.UP, false)])

	func middle(rect: Rect2i) -> Vector2:
		return map.tile_rect_to_world(rect).get_center()

	func asks_at(at: Vector2, heading := Vector2.LEFT) -> bool:
		return watcher.asks(HintFrame.new(at, heading, 0.1, true))

func _test_it_asks_on_either_far_corner_and_nowhere_before(t: TestRunner) -> void:
	var junction := _Junction.new()
	var lattice := junction.map.lattice()
	for side in 2:
		var near := junction.middle(lattice.corner_rect(TURN, Vector2i(1, side)))
		var far := junction.middle(junction.corners[side])
		t.check(not junction.asks_at(near), "side %d: nothing before she has crossed the crossing street" % side)
		t.check(not junction.asks_at((near + far) * 0.5), "side %d: nothing on its crosswalk" % side)
		t.check(junction.asks_at(far), "side %d: she thinks of turning on the far corner" % side)
		t.check(junction.watcher.way().direction() == Vector2i.UP, "side %d: the arrow is the route's way" % side)
		var own: StringName = [&"upper", &"lower"][side]
		t.check(junction.watcher.subject().names() == EventPictures.overlaid([own] as Array[StringName]).names(),
				"side %d: the picture is the barrier on the sidewalk before her" % side)
	junction.events.free()

func _test_both_sidewalks_must_be_blocked_in_her_sight(t: TestRunner) -> void:
	for open in 2:
		var junction := _Junction.new(false)
		junction.events.stand(junction.middle(junction.ahead[1 - open]), &"one")
		t.check(not junction.asks_at(junction.middle(junction.corners[0])),
				"with sidewalk %d open she does not say that both are blocked" % open)
		junction.events.stand(junction.middle(junction.ahead[open]), &"other", false)
		t.check(not junction.asks_at(junction.middle(junction.corners[0])),
				"nor with the barrier on sidewalk %d out of the picture" % open)
		junction.events.free()

func _test_it_is_silent_and_obsolete_once_she_heads_the_way_on(t: TestRunner) -> void:
	var junction := _Junction.new()
	var corner := junction.middle(junction.corners[0])
	t.check(not junction.asks_at(corner, Vector2.UP), "she already turns: nothing to say")
	t.check(junction.asks_at(corner), "she walks straight on: the thought")
	junction.watcher.shown()
	t.check(not junction.watcher.is_obsolete(HintFrame.new(corner, Vector2.LEFT, 0.1, true)),
			"it stands while she has not turned")
	t.check(junction.watcher.is_obsolete(HintFrame.new(corner, Vector2.UP, 0.1, true)),
			"and is obsolete once she has")
	junction.events.free()

func _test_its_arrow_is_over_where_the_way_on_cannot_be_walked(t: TestRunner) -> void:
	var junction := _Junction.new()
	var lattice := junction.map.lattice()
	t.check(junction.asks_at(junction.middle(junction.corners[0])), "the thought is up")
	junction.watcher.shown()
	var up_the_street := junction.middle(lattice.street_rect(TURN + Vector2i.UP, false))
	t.check(not junction.watcher.is_over(HintFrame.new(up_the_street, Vector2.UP, 0.1)),
			"the arrow is true on the street it points down")
	t.check(junction.watcher.is_over(HintFrame.new(junction.middle(junction.ahead[0]), Vector2.LEFT, 0.1)),
			"and not on the blocked sidewalk past the corner")
	junction.events.free()

func _test_it_asks_once_a_walk_and_only_on_a_route_with_a_bend(t: TestRunner) -> void:
	var junction := _Junction.new()
	var corner := junction.middle(junction.corners[1])
	t.check(junction.asks_at(corner), "the first time")
	junction.watcher.shown()
	t.check(not junction.asks_at(corner), "not again on the same walk")
	junction.watcher.begin_walk(_Route.new(junction.bend()))
	t.check(junction.asks_at(corner), "a retried day teaches it again")
	junction.watcher.begin_walk(_Route.new(null))
	t.check(not junction.asks_at(corner), "a route with no bend says nothing")
	junction.watcher.begin_walk(null)
	t.check(not junction.asks_at(corner), "nor a walk with no route")
	junction.events.free()

## A player who turned at the near corner by herself has the thought unspent, and comes home down the far sidewalk of
## the street the route took: on that corner, heading against the way on, nothing says to turn back up it.
func _test_it_belongs_to_the_way_out_alone(t: TestRunner) -> void:
	for past in 2:
		var junction := _Junction.new()
		var lattice := junction.map.lattice()
		var been: Vector2 = [junction.middle(lattice.street_rect(TURN + Vector2i.UP, false)),
				junction.middle(junction.park)][past]
		var where: String = ["on the street past the turn", "in the park"][past]
		var corner := junction.middle(junction.corners[0])
		t.check(not junction.asks_at(been, Vector2.UP), "she is %s: nothing to say there" % where)
		t.check(not junction.asks_at(corner, Vector2.DOWN), "%s and coming home: no thought" % where)
		t.check(not junction.asks_at(corner), "nor heading straight on, once she has been %s" % where)
		junction.watcher.begin_walk(_Route.new(junction.bend()))
		t.check(junction.asks_at(corner), "the next walk says it again")
		junction.events.free()
