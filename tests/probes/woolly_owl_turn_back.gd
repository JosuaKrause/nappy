extends RefCounted
## The turn-back bubble on day 1's generated cities (woolly-owl). Printed, not asserted; not a
## suite, run by name:
##
##     tools/test.sh probes/woolly_owl_turn_back.gd     (prints TURN_BACK lines)
##
## For each seed, day 1 is planned as `tests/test_seals.gd` plans it (the tutorial route handed in,
## `SealPlanner.plan_day()`), and a real `TurnBackWatcher` is asked over the day's seal bodies
## (a stand-in event manager answers `bodies_on()` from the plans: the body at its stance's centre,
## stopping her within `EventPlan.solid_reach()`, with the pieces `WalkGround` holds her off with).
## The counts:
##
## - **route asks**: every tile middle of the route's ground (`TutorialRoute.runs_over()`), facing
##   each of the four ways, a second long. It has to be nought: no tile of the route asks.
## - **asked early**: the watcher asked, with open ground ahead (as below), at positions on the way
##   in to each seal body, from 14 px short of the stop out to twelve tiles; nought: the bubble
##   stays off until she is against a barrier.
## - **open ground**: positions on the route's ground 8 px apart, four headings, where the watcher
##   asks while her circle could walk on more than `SPARE_PIXELS` px; nought as well.
## - **old rule**: the same frames asked of the look-ahead the bubble used to have (a closed or
##   soft-sealed tile within `OLD_LOOK_AHEAD_TILES` tiles along her heading), to show what the
##   complaint was: how many tile-way frames of the route it fired on. It sees soft seals and
##   closures only (the planned bodies are not on the map's obstruction table here).
## - **mouths**: every seal body (a body on a held street or a soft-sealed tile; a spoiler such as
##   scaffolding is none) within `NEAR_TILES` tiles of the route, approached along its
##   street from the route's side. Her centre is walked in from afar to where the body stops her
##   (`WalkGround.Solid.stops_her_at()`); the probe prints how far that point is from the nearest
##   route tile's middle and whether the watcher asks there (it has to, for every mouth: the bubble goes up at every
##   press, with an arrow where one is true), and how far the stopping point is from the body's centre, in px
##   (`solid_reach()` of the row plus her body and the pram's). The probe counts how many of the mouths that ask
##   point toward the route's side, the way she came (the street direction from the body to the nearest route
##   tile), which can fail, and says of each mouth that asks with no arrow why: the body's street axis (none in a
##   junction box) against the axis she was walked in along (`TURN_BACK_PLAIN`, with her distance from the
##   body's middle). It also prints, for the mouths that ask with an arrow, how long she walks from the stop
##   back along the street before her tile is off it (`WALK_SPEED`), the shortest time the bubble
##   can stand if she turns at once and its time is not out: the number the early end is judged by.
## - **ways**: for days `WAYS_DAYS`, each city dawned the way `DayPlanner` does (closures planned and closed, the
##   holds, the day's seals, every seal and wall body on the obstruction table), and the real watcher with the real
##   `WayBack` walked over it, **beside `main`'s watcher, its file's code run as it is** (`_MainWatcher`). **Boxes**:
##   every junction box with a barrier against it (a road closure's fence, a region wall's body on the first row of
##   an arm), every stand at that barrier, every approach: in by each open arm (each arrow is that arm), in by each
##   open arm then into each other shut arm and out again (each arrow is the open arm), out of a shut arm with no
##   open street walked, and the stand with no walk at all (the bubble with no arrow, none being true). **Seals**:
##   every seal and wall body that shuts its street, met in its street from each end: head-on from an end with an
##   open stretch to the box (each arrow points to the box she came from, and in that box the bubble is over),
##   with another barrier before the box, and with a stop within `HEAD_ON_PIXELS` of the body's middle (the
##   bubble with no arrow). **Over all of them**: arrows that point along a shut street, arrows that cannot be
##   followed (her body walked straight that way over the day's solids, or along another lane of the box or of
##   the street, reaches the next junction box without being held off; a body whose hold she already stands in
##   holds her only where a step takes her nearer its centre, so walking away from the body she presses is free) and arrows where none is true, each asserted nought, the shut streets read from what the
##   planners returned, never from `WayBack`.
## - **park fence**: for days `FENCE_DAYS`, presses against the fenced park's closed ground from open ground.
## - **table**: for every case above, the presses, the ones `main`'s watcher asks on, the ones this watcher asks on
##   with an arrow and without one, the ones it does not ask on, and the ones `main` asks on that this one does
##   not, which is asserted nought for each case.

## The days the box and seal counts dawn.
const WAYS_DAYS: Array[int] = [1, 4, 8, 12]
const SEEDS: Array[int] = [67, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
		20, 24757, 71717]
## How far ahead, in tiles, the bubble used to look.
const OLD_LOOK_AHEAD_TILES := 4
## A seal body this close to a tile of the route, in tiles, is a mouth.
const NEAR_TILES := 8
## How much open ground ahead of her, in px, an ask may leave: her circle's reach past where the
## pram stops her, and a little more for the pram's own radius.
## Where, in px short of the stop, the count of asks before it starts: past the 4 px the press
## reaches and the pram's own radius.
const REMAINING := 14.0
const SPARE_PIXELS := 14.0
## The step her centre is walked in at, in px.
const STEP := 1.0

## A planned body as the watcher asks of a live one: where it stands, how far it stops her and
## the solid pieces it holds her off with.
class _PlannedBody extends FakeEvent:
	var _pieces: Array[StandingPiece] = []

	## Overrides EventInstance.standing_pieces.
	func standing_pieces() -> Array[StandingPiece]:
		return _pieces

## Events whose solid bodies are the seal plans' bodies.
class _PlannedBodies extends EventManager:
	var _bodies: Array[_PlannedBody] = []

	func place(centre: Vector2, reach: float, pieces: Array[StandingPiece]) -> void:
		var body := _PlannedBody.new()
		body.body_at = centre
		body.solid_extent = reach
		body._pieces = pieces
		_bodies.append(body)

	## Overrides EventManager.bodies_on.
	func bodies_on(stretch: Rect2) -> Array[EventInstance]:
		var found: Array[EventInstance] = []
		for body in _bodies:
			if stretch.grow(body.solid_reach()).has_point(body.body_position()):
				found.append(body)
		return found

	## Overrides EventManager._notification.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for body in _bodies:
				body.free()

## **`main`'s turn-back watcher, its file's code as it stands on `main` and run as it is** (the doc comments
## left out): the answer to "does a press that asked on `main` still ask", never a restatement of its rule.
class _MainWatcher extends HintWatcher:
	const PRESS_SECONDS := PosterWalls.PRESS_TO_TEAR
	const DEPTH := PosterWalls.PRESS_REACH
	const SLACK := PosterWalls.PRESS_REACH - (Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)

	var _map: CityMap
	var _events: EventManager
	var _armed := true
	var _pressed := 0.0
	var _subject := ThoughtPicture.new()

	func _init(map: CityMap, events: EventManager) -> void:
		_map = map
		_events = events

	## Overrides HintWatcher.kind.
	func kind() -> HintKind.Kind:
		return HintKind.Kind.TURN_BACK

	## Overrides HintWatcher.begin_walk.
	func begin_walk(_route: TutorialRoute) -> void:
		_armed = true
		_pressed = 0.0
		_subject = ThoughtPicture.new()

	## Overrides HintWatcher.subject.
	func subject() -> ThoughtPicture:
		return _subject

	## Overrides HintWatcher.asks.
	func asks(frame: HintFrame) -> bool:
		if not _pressed_into_a_barrier(frame):
			_pressed = 0.0
			_armed = true
			return false
		_pressed += frame.delta()
		return _armed and _pressed >= PRESS_SECONDS

	## Overrides HintWatcher.shown.
	func shown() -> void:
		_armed = false

	func _pressed_into_a_barrier(frame: HintFrame) -> bool:
		var step := _step_along(frame.heading())
		if step == Vector2i.ZERO:
			return false
		var at := frame.position()
		var ahead := _rect_ahead(at, step)
		if _closed_under(ahead):
			_subject = ThoughtPicture.new()
			return true
		var along := Vector2(step)
		for body in _events.bodies_on(ahead):
			if not _closes_its_street(_map.world_to_tile(body.body_position())):
				continue
			if body.holds_off(at + along * SLACK, Tuning.PLAYER_BODY_RADIUS) \
					or body.holds_off(at + along * (Tuning.PLAYER_BODY_RADIUS + SLACK),
					Stroller.PRAM_BODY_RADIUS):
				_subject = EventPictures.overlaid(body.silhouette())
				return true
		return false

	static func _rect_ahead(at: Vector2, step: Vector2i) -> Rect2:
		var half := Tuning.PLAYER_BODY_RADIUS
		if step.x != 0:
			var x := at.x if step.x > 0 else at.x - DEPTH
			return Rect2(x, at.y - half, DEPTH, half * 2.0)
		var y := at.y if step.y > 0 else at.y - DEPTH
		return Rect2(at.x - half, y, half * 2.0, DEPTH)

	func _closed_under(rect: Rect2) -> bool:
		var first := _map.world_to_tile(rect.position)
		var last := _map.world_to_tile(rect.end - Vector2.ONE * 0.01)
		for x in range(first.x, last.x + 1):
			for y in range(first.y, last.y + 1):
				if _map.is_closed(Vector2i(x, y)):
					return true
		return false

	func _closes_its_street(tile: Vector2i) -> bool:
		if _map.is_barred_at(tile):
			return true
		var soft := _map.soft_sealed_tiles()
		if not soft.has(tile):
			return false
		var inward := _map.pavement_inward(tile)
		if inward == Vector2i.ZERO:
			return false
		var far := tile - inward * (Lattices.game().streets(inward.x != 0).width() - Lattices.game().sidewalk())
		return soft.has(far)

	static func _step_along(heading: Vector2) -> Vector2i:
		if heading.length() < 0.5:
			return Vector2i.ZERO
		if absf(heading.x) >= absf(heading.y):
			return Vector2i(int(signf(heading.x)), 0)
		return Vector2i(0, int(signf(heading.y)))

## One press asked of this build's watcher and of `main`'s at once, fed the same frames.
class _Twin:
	var here: TurnBackWatcher
	var main: _MainWatcher
	var here_asked := false
	var main_asked := false
	## The frame the press was fed: where she stood when it asked.
	var fed: HintFrame = HintFrame.new(Vector2.ZERO, Vector2.ZERO, 0.0)

	func _init(map: CityMap, events: EventManager, route: TutorialRoute) -> void:
		here = TurnBackWatcher.new(map, events, WayBack.new(map))
		main = _MainWatcher.new(map, events)
		here.begin_walk(route)
		main.begin_walk(route)

	## Hands both watchers the frame; true when this build's asks.
	func feed(frame: HintFrame) -> bool:
		fed = frame
		main_asked = main.asks(frame)
		here_asked = here.asks(frame)
		return here_asked

## What one case of presses came to: how many, how many `main`'s watcher asks on, how many this build asks
## on with an arrow and without one, how many it does not ask on, and how many of those `main` asks on.
class _Tally:
	var presses := 0
	var main_asks := 0
	var with_arrow := 0
	var without_arrow := 0
	var none := 0
	var lost := 0
	var ends_at_once := 0

	func record(twin: _Twin) -> void:
		presses += 1
		if twin.main_asked:
			main_asks += 1
		if twin.here_asked:
			if twin.here.is_over(twin.fed):
				ends_at_once += 1
			if twin.here.way().direction() != Vector2i.ZERO:
				with_arrow += 1
			else:
				without_arrow += 1
		else:
			none += 1
			if twin.main_asked:
				lost += 1

## The tally of each case, in the order the cases were first met.
var _tallies: Dictionary = {}

func _tally(case: String) -> _Tally:
	if not _tallies.has(case):
		_tallies[case] = _Tally.new()
	var found: _Tally = _tallies[case]
	return found

## The case of a stand at a box with no open street off it.
const CASE_NO_OPEN_ARM := "box: every other street off the box is shut"

func run(t: TestRunner) -> void:
	var total_route := 0
	var total_old := 0
	var total_early := 0
	var total_spare := 0
	var total_asked := 0
	var total_mouths := 0
	var total_mouths_asking := 0
	var total_toward := 0
	var total_quiet_side := 0
	var total_quiet_box := 0
	var shortest_stand := INF
	var standing_while_walking_back := 0
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var tutorial := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
		if tutorial == null:
			print("TURN_BACK seed %d: no tutorial route" % seed_value)
			continue
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var spec := DaySpec.for_day(1)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("seals:%d:%d" % [map.city_seed(), 1])
		var plans := SealPlanner.plan_day(Shipped.rows(), map, spec, RouteTree.for_day(map, 1, tutorial), rng,
				{}, null, tutorial)
		var ground := WalkGround.new(map, plans)
		for plan in plans:
			map.obstruct_tiles(plan.get_instance_id(), EventSpawner.footprint_of(BodyStance.of_plan(map, plan)))
		var route_tiles := _route_tiles(map, tutorial)
		var events := _PlannedBodies.new(Shipped.rows(), EventSurroundings.new())
		for plan in plans:
			var centre := BodyStance.of_plan(map, plan).center()
			if _route_side(map, route_tiles, centre) == Vector2.ZERO:
				continue
			var pieces: Array[StandingPiece] = []
			for solid in ground.solids_of(plan):
				pieces.append(StandingPiece.new(solid.centre, solid.shape, solid.axis, TileGrid.even()))
			events.place(centre, plan.solid_reach(), pieces)
		var watcher := TurnBackWatcher.new(map, events, WayBack.new(map))
		watcher.begin_walk(tutorial)
		var route_asks := 0
		var old_asks := 0
		var frames := 0
		for tile in route_tiles:
			for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				frames += 1
				if _old_rule_asks(map, tile, heading):
					old_asks += 1
				var frame := HintFrame.new(map.tile_to_world(tile), heading, 1.0)
				if watcher.asks(frame):
					route_asks += 1
					print("TURN_BACK seed %d ASKS on the route at %s facing %s" % [seed_value, tile, heading])
		var early := 0
		var spare := 0
		var sampled := 0
		var all_solids: Array[WalkGround.Solid] = []
		for plan in plans:
			all_solids.append_array(ground.solids_of(plan))
		for tile in route_tiles:
			for dx in 4:
				for dy in 4:
					var cell := map.grid().rect_of(Rect2i(tile, Vector2i.ONE))
					var at := cell.position + cell.size * (Vector2(dx, dy) + Vector2.ONE * 0.5) / 4.0
					for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
						sampled += 1
						var fresh := TurnBackWatcher.new(map, events, WayBack.new(map))
						fresh.begin_walk(tutorial)
						if fresh.asks(HintFrame.new(at, heading, 1.0)) \
								and _open_ground_ahead(at, heading, all_solids) > SPARE_PIXELS:
							spare += 1
		var mouths := 0
		var others := 0
		var asking := 0
		var toward := 0
		var quiet_side := 0
		var quiet_box := 0
		var nearest_stop := INF
		var reach_min := INF
		var reach_max := 0.0
		for plan in plans:
			var centre := BodyStance.of_plan(map, plan).center()
			var came_from := _route_side(map, route_tiles, centre)
			if came_from == Vector2.ZERO:
				continue
			var body_tile := map.world_to_tile(centre)
			if not map.is_barred_at(body_tile) and not map.soft_sealed_tiles().has(body_tile):
				others += 1
				continue
			mouths += 1
			var solids := ground.solids_of(plan)
			var stop := _walk_in(centre, came_from, solids)
			var stopped_by := stop.distance_to(centre)
			reach_min = minf(reach_min, stopped_by)
			reach_max = maxf(reach_max, stopped_by)
			var from_route := INF
			for tile in route_tiles:
				from_route = minf(from_route, map.tile_to_world(tile).distance_to(stop))
			nearest_stop = minf(nearest_stop, from_route)
			early += _asks_before_the_stop(map, events, tutorial, stop, came_from, all_solids)
			var against := _Twin.new(map, events, tutorial)
			against.feed(HintFrame.new(stop, -came_from, 1.0))
			_tally("day-1 mouth: a seal body near the route, met from the route's side").record(against)
			if not against.here_asked:
				print("TURN_BACK_LOST seed %d %s at %s, stop %s, came from %s, main asks: %s" % [seed_value,
						plan.row_id(), body_tile, stop, came_from, against.main_asked])
				continue
			asking += 1
			var arrow := against.here.way().direction()
			if arrow == Vector2i(came_from):
				toward += 1
				shortest_stand = minf(shortest_stand, _seconds_back_to_the_box(map, body_tile, stop,
						came_from))
			elif arrow == Vector2i.ZERO:
				var street := _street_axis(map, body_tile)
				var why := "no street (a junction box or an alley)"
				if street == Vector2i.ZERO:
					quiet_box += 1
				elif street != Vector2i(absi(int(came_from.x)), absi(int(came_from.y))):
					why = "across the street: the street runs %s, she was walked in along %s" % [street,
							came_from]
					quiet_side += 1
				else:
					why = "head-on, yet no arrow (no way back, or she is off the barred street)"
				print(("TURN_BACK_PLAIN seed %d %s at %s, stop %s, %.0f px from the body's middle, came from %s, "
						+ "%s: the bubble asks with no arrow") % [seed_value, plan.row_id(), body_tile, stop,
						stop.distance_to(centre), came_from, why])
			else:
				print("TURN_BACK_DIRECTION seed %d %s at %s: arrow %s, route side %s" % [seed_value,
						plan.row_id(), body_tile, arrow, came_from])
			# Last, since walking her away moves the watcher's own memory of where she stands.
			standing_while_walking_back += _ticks_standing_while_walking_away(against.here, map, events, stop, came_from)
		print(("TURN_BACK seed %d: %d tile-way frames on the route, %d ask; %d seal bodies near it, "
				+ "%d ask when stopped against (stop %.0f..%.0fpx from the body's centre, nearest "
				+ "%.0fpx from a route tile's middle); %d other planned bodies near it are no seal; "
				+ "the old look-ahead would have asked on %d of the frames; asked BEFORE the stop on %d "
				+ "approach positions; of %d positions on the route's ground (8 px apart, four ways) %d "
				+ "asked with more than %d px of open ground ahead")
				% [seed_value, frames, route_asks, mouths, asking, reach_min, reach_max, nearest_stop,
				others, old_asks, early, sampled, spare, int(SPARE_PIXELS)])
		total_early += early
		total_spare += spare
		total_old += old_asks
		total_route += frames
		total_asked += route_asks
		total_mouths += mouths
		total_mouths_asking += asking
		total_toward += toward
		total_quiet_side += quiet_side
		total_quiet_box += quiet_box
		print("TURN_BACK seed %d: of %d mouths asking, %d point toward the route's side; %d ask with no arrow across the street, %d with no arrow in a box"
				% [seed_value, asking, toward, quiet_side, quiet_box])
		events.free()
	print(("TURN_BACK all %d seeds: %d route frames, %d ask (the old look-ahead: %d); %d mouth "
			+ "bodies, %d ask against them; asked before the stop %d; asked with open ground ahead %d; "
			+ "of the mouths that ask, %d point toward the route's side; no arrow: %d across the street, %d in a box; "
			+ "shortest walk back off the barred street %.2f s")
			% [SEEDS.size(), total_route, total_asked, total_old, total_mouths, total_mouths_asking,
			total_early, total_spare, total_toward, total_quiet_side, total_quiet_box, shortest_stand])
	t.check(total_asked == 0, "no tile of the route asks (%d)" % total_asked)
	print("TURN_BACK walking back: %d ticks with the bubble still up after she moved toward the route" % standing_while_walking_back)
	t.check(standing_while_walking_back == 0,
			"no turn-back bubble is up on a tick where she has moved toward the route (%d)" % standing_while_walking_back)
	_count_the_ways(t)
	_count_the_park_fence()
	_print_the_table(t)

## One city on one day as the dawn leaves it (`EventManager.start_day`, `DayPlanner._plan_a_day()`): the
## closures planned and closed, the holds (closures, the region's walls and doors, the home streets,
## the hard seals), the day's seals planned, and every seal and wall body on the obstruction table.
## `shut` is the probe's own reading of what the planners returned, never `WayBack`'s.
class _Day:
	var map: CityMap
	var events: _PlannedBodies
	var ground: WalkGround
	## Segment key -> true: a closure's, a region wall's, a hard seal's.
	var shut := {}
	var seals: Array[EventPlan] = []
	var walls: Array[EventPlan] = []
	## Tile -> true: where a seal's or a wall's body stands, from its own footprint.
	var body_tiles := {}
	## Every solid piece of the day's bodies.
	var solids: Array[WalkGround.Solid] = []
	## The seed and the day this dawn was made for, named by a case the probe prints.
	var seed_value := 0
	var day_number := 0

func _dawn(seed_value: int, day: int) -> _Day:
	var dawn := _Day.new()
	dawn.seed_value = seed_value
	dawn.day_number = day
	var map := CityGenerator.generate(seed_value, Lattices.game())
	dawn.map = map
	var spec := DaySpec.for_day(day)
	var tutorial: TutorialRoute = TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST) if day == 1 else null
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, tutorial)
	var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region)
	map.close_streets(closures)
	map.clear_day_holds()
	for closure in closures:
		map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
		dawn.shut[closure.street_key()] = true
	var boundary := {}
	for segment in region.wall_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
		dawn.shut[segment.key()] = true
		boundary[segment.key()] = true
	for segment in region.door_segments():
		map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
		boundary[segment.key()] = true
	for rect in region.walled_alleys():
		boundary[rect.position] = true
	for rect in region.door_alleys():
		boundary[rect.position] = true
	if spec.keeps_the_home_streets_clear():
		for segment in map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
			map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
	dawn.seals = SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary, map.held_streets(),
			tutorial)
	for key: Vector3i in map.held_streets().keys():
		if map.held_streets().is_for(key, HeldStreets.Why.SEAL):
			dawn.shut[key] = true
	dawn.walls = region.wall_plans()
	var all: Array[EventPlan] = []
	all.append_array(dawn.seals)
	all.append_array(dawn.walls)
	dawn.ground = WalkGround.new(map, all)
	dawn.events = _PlannedBodies.new(Shipped.rows(), EventSurroundings.new())
	for plan in all:
		var tiles := EventSpawner.footprint_of(BodyStance.of_plan(map, plan))
		map.obstruct_tiles(plan.get_instance_id(), tiles)
		for tile in tiles:
			dawn.body_tiles[tile] = true
		var pieces: Array[StandingPiece] = []
		for solid in dawn.ground.solids_of(plan):
			pieces.append(StandingPiece.new(solid.centre, solid.shape, solid.axis, TileGrid.even()))
			dawn.solids.append(solid)
		dawn.events.place(BodyStance.of_plan(map, plan).center(), plan.solid_reach(), pieces)
	return dawn

## The tile `along` rows out along the arm `step` of the box whose first tile is `origin`, `across` tiles
## in from the arm's first column or row.
func _arm_tile(origin: Vector2i, step: Vector2i, along: int, across: int) -> Vector2i:
	var box := Lattices.game().box_size()
	if step.x != 0:
		return Vector2i(origin.x + box.x + along if step.x > 0 else origin.x - 1 - along, origin.y + across)
	return Vector2i(origin.x + across, origin.y + box.y + along if step.y > 0 else origin.y - 1 - along)

## Whether the probe reads the arm `step` of the box at `origin` as shut: its segment shut by a closure, a
## region wall or a hard seal, a closed tile on it, or a row soft-sealed on both sidewalks.
func _arm_is_shut(day: _Day, origin: Vector2i, step: Vector2i) -> bool:
	var segment := day.map.street_network().segment_containing(_arm_tile(origin, step, 2, 2))
	if segment != null and day.shut.has(segment.key()):
		return true
	for along in Lattices.across().block():
		if _row_is_shut(day, origin, step, along):
			return true
	return false

func _row_is_shut(day: _Day, origin: Vector2i, step: Vector2i, along: int) -> bool:
	var near := false
	var far := false
	var width := Lattices.game().streets(step.y != 0).width()
	for across in width:
		var tile := _arm_tile(origin, step, along, across)
		if day.map.is_closed(tile):
			return true
		if day.map.soft_sealed_tiles().has(tile):
			if across < Lattices.game().sidewalk():
				near = true
			elif across >= width - Lattices.game().sidewalk():
				far = true
	return near and far

## Whether the arm `step` of the box at `origin` is a street she can walk on at all.
func _arm_exists(day: _Day, origin: Vector2i, step: Vector2i) -> bool:
	var last := _arm_tile(origin, step, Lattices.across().block(), 2)
	var size := day.map.size_in_tiles()
	return last.x >= 0 and last.y >= 0 and last.x < size.x and last.y < size.y \
			and day.map.has_street(day.map.street_network().segment_containing(_arm_tile(origin, step, 2, 2)).key())

func _frame(map: CityMap, tile: Vector2i, heading: Vector2i, seconds := 0.0) -> HintFrame:
	return HintFrame.new(map.tile_to_world(tile), Vector2(heading), seconds)

## The day's counts, over the real watcher, the real piece and `main`'s watcher run beside them: every case is
## tallied (`_tally()`), and what is asserted is what can fail.
func _count_the_ways(t: TestRunner) -> void:
	var counts := {"stands": 0, "open_walks": 0, "open_arrow": 0, "detours": 0, "detour_arrow": 0,
			"begun_shut": 0, "unexpected_arrows": 0, "seal_ends": 0, "seal_open": 0, "seal_asks": 0,
			"seal_arrow": 0, "seal_over": 0, "seal_boxed": 0, "shut_arrows": 0, "unfollowable": 0,
			"no_open_arm": 0, "standing_after_walking_away": 0, "into_a_body": 0, "held_into_a_body": 0}
	for day_number in WAYS_DAYS:
		for seed_value in SEEDS:
			var day := _dawn(seed_value, day_number)
			_the_boxes(day, counts)
			_the_seals(day, counts)
			if not day.solids.is_empty():
				counts.into_a_body += 1
				var body := day.solids[0]
				if not _the_hold(day, body.centre + Vector2(Tuning.TILE_SIZE * 2.0, 0.0), Vector2i.LEFT).begins_with("nothing"):
					counts.held_into_a_body += 1
			day.events.free()
	print("TURN_BACK_WAYS %d stands at a box's barrier (%d with no open street off the box); %d bodies stand on the first row of an arm, against the box (counted with the boxes); %d seal and wall ends met in their street"
			% [counts.stands, counts.no_open_arm, counts.seal_boxed, counts.seal_ends])
	print("TURN_BACK_WAYS arrows along a shut street: %d; arrows that cannot be followed to the next junction box: %d; arrows where none is true: %d"
			% [counts.shut_arrows, counts.unfollowable, counts.unexpected_arrows])
	t.check(counts.stands > 0 and counts.seal_ends > 0, "the probe met barriers to press (%d box stands, %d seal ends)" % [counts.stands, counts.seal_ends])
	print("TURN_BACK_WAYS box presses walked out along every open arm: %d ticks with the bubble still up after she moved away" % counts.standing_after_walking_away)
	t.check(counts.standing_after_walking_away == 0,
			"no box press's bubble stands once she has walked out along an open arm (%d ticks)" % counts.standing_after_walking_away)
	t.check(counts.shut_arrows == 0, "no arrow points along a shut street (%d)" % counts.shut_arrows)
	t.check(counts.into_a_body > 0 and counts.held_into_a_body == counts.into_a_body,
			"the walk that follows an arrow is held off by a body it walks straight into (%d of %d)" % [counts.held_into_a_body, counts.into_a_body])
	t.check(counts.unfollowable == 0, "every arrow can be followed to the next junction box without being held off (%d)" % counts.unfollowable)
	t.check(counts.unexpected_arrows == 0, "no arrow stands where no direction is true: a walk begun in a shut street, a stand with no walk, a barrier with another between her and the box, a grazed body (%d)" % counts.unexpected_arrows)
	t.check(counts.open_arrow == counts.open_walks,
			"every approach by an open arm asks and points along that arm (%d of %d)" % [counts.open_arrow, counts.open_walks])
	t.check(counts.detour_arrow == counts.detours,
			"every approach by an open arm through a shut one asks and points along the open arm (%d of %d)" % [counts.detour_arrow, counts.detours])
	t.check(counts.seal_asks == counts.seal_open and counts.seal_arrow == counts.seal_open and counts.seal_over == counts.seal_open,
			"every shut body met head-on from an end with an open stretch asks, points to the box she came from and is over in it (%d, %d, %d of %d)" % [counts.seal_asks, counts.seal_arrow, counts.seal_over, counts.seal_open])

## The barriers standing against a junction box (a road closure's fence, a region wall's body on the first
## row of an arm), each pressed from the box by every approach.
func _the_boxes(day: _Day, counts: Dictionary) -> void:
	var map := day.map
	var by_tile := {}
	for plan in day.walls:
		by_tile[map.world_to_tile(BodyStance.of_plan(map, plan).center())] = plan
	for ix in range(Tuning.CITY_BLOCKS.x + 1):
		for iy in range(Tuning.CITY_BLOCKS.y + 1):
			var origin := Lattices.game().box_origin(Vector2i(ix, iy))
			for pressed: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
				if not _arm_exists(day, origin, pressed) or not _arm_is_shut(day, origin, pressed):
					continue
				for across in Lattices.game().streets(pressed.y != 0).width():
					var barrier := _arm_tile(origin, pressed, 0, across)
					var stand := Vector2.ZERO
					if map.is_closed(barrier):
						stand = map.tile_to_world(barrier) - Vector2(pressed) \
								* (absf(Vector2(pressed).dot(map.grid().size_of(barrier))) * 0.5 + 20.0)
					elif by_tile.has(barrier):
						var plan: EventPlan = by_tile[barrier]
						var centre := BodyStance.of_plan(map, plan).center()
						stand = _walk_in(centre, -Vector2(pressed), day.ground.solids_of(plan))
					else:
						continue
					counts.stands += 1
					_press_by_every_approach(day, counts, origin, pressed, stand)

func _press_by_every_approach(day: _Day, counts: Dictionary, origin: Vector2i, pressed: Vector2i, stand: Vector2) -> void:
	var map := day.map
	var open: Array[Vector2i] = []
	var shut: Array[Vector2i] = []
	for arm: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		if arm == pressed or not _arm_exists(day, origin, arm):
			continue
		if _arm_is_shut(day, origin, arm):
			shut.append(arm)
		else:
			open.append(arm)
	var no_open := open.is_empty()
	if no_open:
		counts.no_open_arm += 1
	var middle := origin + Lattices.game().box_size() / 2
	var alone := _Twin.new(map, day.events, null)
	_press(alone, counts, day, stand, pressed, Vector2i.ZERO, "box: the stand, no street walked before it", "")
	if no_open:
		var alone_shut := _Twin.new(map, day.events, null)
		_press(alone_shut, counts, day, stand, pressed, Vector2i.ZERO, CASE_NO_OPEN_ARM, "")
	for arm in open:
		counts.open_walks += 1
		var walk := _Twin.new(map, day.events, null)
		walk.feed(_frame(map, _arm_tile(origin, arm, 3, 2), -arm))
		walk.feed(_frame(map, middle, -arm))
		_press(walk, counts, day, stand, pressed, arm, "box: in by an open street", "open_arrow")
		counts.standing_after_walking_away += _walked_out_along_every_open_arm(day, origin, arm, Vector2i.ZERO, pressed, stand, open)
		for other in shut:
			counts.detours += 1
			var detour := _Twin.new(map, day.events, null)
			detour.feed(_frame(map, _arm_tile(origin, arm, 3, 2), -arm))
			detour.feed(_frame(map, middle, -other))
			detour.feed(_frame(map, _arm_tile(origin, other, 2, 2), other))
			detour.feed(_frame(map, middle, -other))
			_press(detour, counts, day, stand, pressed, arm, "box: in by an open street, into a shut one and out again", "detour_arrow")
			counts.standing_after_walking_away += _walked_out_along_every_open_arm(day, origin, arm, other, pressed, stand, open)
	for other in shut:
		counts.begun_shut += 1
		var begun := _Twin.new(map, day.events, null)
		begun.feed(_frame(map, _arm_tile(origin, other, 2, 2), other))
		begun.feed(_frame(map, middle, -other))
		_press(begun, counts, day, stand, pressed, Vector2i.ZERO, "box: out of a shut street, nothing open walked", "")
		if no_open:
			var begun_shut := _Twin.new(map, day.events, null)
			begun_shut.feed(_frame(map, _arm_tile(origin, other, 2, 2), other))
			begun_shut.feed(_frame(map, middle, -other))
			_press(begun_shut, counts, day, stand, pressed, Vector2i.ZERO, CASE_NO_OPEN_ARM, "")

## Presses the stand for two ticks and tallies the outcome under `case`; where an arrow stands, reads it
## against the probe's own shut arms, walks it to the next junction box, and counts it in `arrow_key` when it
## is `arm` (an `arm` of zero says no direction is true here, so any arrow is one too many).
func _press(twin: _Twin, counts: Dictionary, day: _Day, stand: Vector2, pressed: Vector2i,
		arm: Vector2i, case: String, arrow_key: String) -> void:
	twin.feed(HintFrame.new(stand, Vector2(pressed), 0.25))
	twin.feed(HintFrame.new(stand, Vector2(pressed), 0.25))
	_tally(case).record(twin)
	var arrow := twin.here.way().direction() if twin.here_asked else Vector2i.ZERO
	if arrow == Vector2i.ZERO:
		return
	if arm == Vector2i.ZERO:
		counts.unexpected_arrows += 1
		return
	if arrow == arm:
		counts[arrow_key] += 1
	var tile := day.map.world_to_tile(stand)
	var origin := Lattices.game().box_origin(
			Vector2i(Lattices.up().index_at(tile.x), Lattices.across().index_at(tile.y)))
	if _arm_is_shut(day, origin, arrow):
		counts.shut_arrows += 1
	if not _walks_to_the_next_box(day, stand, arrow, origin):
		counts.unfollowable += 1
		print("TURN_BACK_UNFOLLOWABLE seed %d day %d box %s stand %s tile %s pressed %s arrow %s case '%s': %s" % [day.seed_value, day.day_number, origin, stand, tile, pressed, arrow, case, _the_hold(day, stand, arrow)])

## Whether her body, from the box at `origin`, can walk straight along `arrow` on the line through `stand` or on the
## line of any other lane of the box, out onto the arm and on to the next junction box without a solid piece or
## a closed tile holding her off: a body standing on one sidewalk of an open arm leaves the other lanes to walk.
func _walks_to_the_next_box(day: _Day, stand: Vector2, arrow: Vector2i, origin: Vector2i) -> bool:
	if _walks_the_line(day, stand, arrow):
		return true
	for across in Lattices.game().streets(arrow.y != 0).width():
		var lane := day.map.tile_to_world(origin + Vector2i.ONE * across)
		var start := Vector2(stand.x, lane.y) if arrow.x != 0 else Vector2(lane.x, stand.y)
		if _walks_the_line(day, start, arrow):
			return true
	return false

func _walks_the_line(day: _Day, stand: Vector2, arrow: Vector2i) -> bool:
	var at := stand
	var left := false
	var free := _pieces_she_stands_in(day, stand)
	for i in int(2.0 * Lattices.game().longest_period_px()):
		at += Vector2(arrow)
		var tile := day.map.world_to_tile(at)
		if day.map.is_closed(tile) or _held_off_at(day, at, arrow, free) != null:
			return false
		if not _in_a_box(day.map, tile):
			left = true
		elif left:
			return true
	return false

## What holds her body off on the line from `stand` along `arrow`, for the probe's printout: the first closed tile
## or solid piece (and the plan whose body it is), with the px walked to it, or that nothing does.
func _the_hold(day: _Day, stand: Vector2, arrow: Vector2i) -> String:
	var at := stand
	var free := _pieces_she_stands_in(day, stand)
	for i in 12 * Tuning.TILE_SIZE:
		at += Vector2(arrow)
		var tile := day.map.world_to_tile(at)
		if day.map.is_closed(tile):
			return "closed tile %s after %d px" % [tile, i + 1]
		var solid := _held_off_at(day, at, arrow, free)
		if solid != null:
			return "%s's solid at %s after %d px, at tile %s" % [_owner_of(day, solid), solid.centre, i + 1, tile]
	return "nothing holds her within 12 tiles"

## The pieces whose hold her centre at `at` already stands in: the walk starts inside them, as a stand pressed
## against a body does, and they hold her off only where a step takes her deeper in.
func _pieces_she_stands_in(day: _Day, at: Vector2) -> Array[WalkGround.Solid]:
	var inside: Array[WalkGround.Solid] = []
	for solid in day.solids:
		if solid.stops_her_at(at):
			inside.append(solid)
	return inside

## The piece that holds her centre off at `at`, the step before it having been one along `arrow`, or null. A piece
## in `free` (the ones she began inside, `_pieces_she_stands_in()`) holds her only while the step takes her nearer its
## centre; walking out of its reach frees her of it for good, so `free` is read and shortened.
func _held_off_at(day: _Day, at: Vector2, arrow: Vector2i, free: Array[WalkGround.Solid]) -> WalkGround.Solid:
	for solid in day.solids:
		if not solid.stops_her_at(at):
			free.erase(solid)
			continue
		if free.has(solid) and at.distance_to(solid.centre) > (at - Vector2(arrow)).distance_to(solid.centre):
			continue
		return solid
	return null

## Whether her body, held off on the line through `stop` along `arrow` in the street holding `tile`, can walk
## the line of another lane of that street to the next junction box: a body standing against a barrier on one lane
## leaves the other lanes to walk, as `_walks_to_the_next_box()` reads a box's arms.
func _walks_a_lane_of_the_street(day: _Day, tile: Vector2i, stop: Vector2, arrow: Vector2i) -> bool:
	var offsets := day.map.corridor_offsets(tile)
	for across in Lattices.game().streets(arrow.y != 0).width():
		var start := stop
		if arrow.x != 0:
			start.y = day.map.grid().rows().middle_of(tile.y - offsets.y + across)
		else:
			start.x = day.map.grid().columns().middle_of(tile.x - offsets.x + across)
		if _walks_to_the_box(day, start, arrow):
			return true
	return false

## The row and tile of the plan whose body `solid` is a piece of.
func _owner_of(day: _Day, solid: WalkGround.Solid) -> String:
	var plans: Array[EventPlan] = []
	plans.append_array(day.seals)
	plans.append_array(day.walls)
	for plan in plans:
		for candidate in day.ground.solids_of(plan):
			if candidate.centre != solid.centre:
				continue
			return "%s at %s" % [plan.row_id(), day.map.world_to_tile(BodyStance.of_plan(day.map, plan).center())]
	return "no plan"

## Whether her body walked straight along `arrow` from `stand`, on a street, reaches a junction box
## without a solid piece or a closed tile holding her off.
func _walks_to_the_box(day: _Day, stand: Vector2, arrow: Vector2i) -> bool:
	var at := stand
	var free := _pieces_she_stands_in(day, stand)
	for i in 12 * Tuning.TILE_SIZE:
		at += Vector2(arrow)
		var tile := day.map.world_to_tile(at)
		if _in_a_box(day.map, tile):
			return true
		if day.map.is_closed(tile) or _held_off_at(day, at, arrow, free) != null:
			return false
	return false

## Every seal and wall body that shuts its street, met head-on in its street from each end.
func _the_seals(day: _Day, counts: Dictionary) -> void:
	var map := day.map
	var plans: Array[EventPlan] = []
	plans.append_array(day.seals)
	plans.append_array(day.walls)
	for plan in plans:
		var centre := BodyStance.of_plan(map, plan).center()
		var tile := map.world_to_tile(centre)
		var axis := _street_axis(map, tile)
		if axis == Vector2i.ZERO or not _shuts_its_street(day, tile, axis):
			continue
		if _in_a_box(map, tile + axis) or _in_a_box(map, tile - axis):
			counts.seal_boxed += 1
			continue
		for came_from: Vector2i in [axis, -axis]:
			counts.seal_ends += 1
			var solids := day.ground.solids_of(plan)
			var stop := _walk_in(centre, Vector2(came_from), solids)
			var blocked := _barrier_before_the_box(day, tile, came_from, plan)
			var apart := (stop - centre).dot(Vector2(came_from))
			var twin := _Twin.new(map, day.events, null)
			twin.feed(HintFrame.new(stop + Vector2(came_from) * 96.0, -Vector2(came_from), 0.0))
			twin.feed(HintFrame.new(stop, -Vector2(came_from), 0.25))
			twin.feed(HintFrame.new(stop, -Vector2(came_from), 0.25))
			var arrow := twin.here.way().direction() if twin.here_asked else Vector2i.ZERO
			if blocked or apart < TurnBackWatcher.HEAD_ON_PIXELS:
				_tally("seal or wall end: another barrier stands between it and the box" if blocked
						else "seal or wall end: the stop is within %d px of the body's middle" % int(TurnBackWatcher.HEAD_ON_PIXELS)).record(twin)
				if arrow != Vector2i.ZERO:
					counts.unexpected_arrows += 1
					print("TURN_BACK_UNEXPECTED_ARROW %s tile %s came_from %s stop %s arrow %s" % [plan.row_id(), tile, came_from, stop, arrow])
				continue
			_tally("seal or wall end: head-on, an open stretch to the box").record(twin)
			var slid := _Twin.new(map, day.events, null)
			var aside := Vector2(came_from.y, came_from.x) * 10.0
			slid.feed(HintFrame.new(stop + Vector2(came_from) * 96.0, -Vector2(came_from), 0.0))
			slid.feed(HintFrame.new(stop, -Vector2(came_from), 0.25))
			slid.feed(HintFrame.new(stop + aside, -Vector2(came_from), 0.25))
			slid.feed(HintFrame.new(stop + aside, -Vector2(came_from), 0.25))
			_tally("seal or wall end: head-on, then slid 10 px along the body during the press").record(slid)
			counts.seal_open += 1
			if not twin.here_asked:
				continue
			counts.seal_asks += 1
			twin.here.shown()
			if arrow == came_from:
				counts.seal_arrow += 1
			if not _walks_to_the_box(day, stop, arrow) and not _walks_a_lane_of_the_street(day, tile, stop, arrow):
				counts.unfollowable += 1
				print("TURN_BACK_UNFOLLOWABLE seed %d day %d seal %s at %s stop %s arrow %s: %s" % [day.seed_value, day.day_number, plan.row_id(), tile, stop, arrow, _the_hold(day, stop, arrow)])
			var box := tile
			while _street_axis(map, box) != Vector2i.ZERO:
				box += came_from
			twin.here.asks(HintFrame.new(map.tile_to_world(box), -Vector2(came_from), 0.0))
			if twin.here.is_over(HintFrame.new(map.tile_to_world(box), -Vector2(came_from), 0.0)):
				counts.seal_over += 1

## Whether the probe reads the body at `tile` as shutting its street: the street's segment shut, or the
## row soft-sealed on both sidewalks.
func _shuts_its_street(day: _Day, tile: Vector2i, axis: Vector2i) -> bool:
	var segment := day.map.street_network().segment_containing(tile)
	if segment != null and day.shut.has(segment.key()):
		return true
	var offsets := day.map.corridor_offsets(tile)
	var first := tile.x - offsets.x if axis == Vector2i.DOWN else tile.y - offsets.y
	var near := false
	var far := false
	var width := Lattices.game().streets(axis == Vector2i.DOWN).width()
	for across in width:
		var at := Vector2i(first + across, tile.y) if axis == Vector2i.DOWN else Vector2i(tile.x, first + across)
		if day.map.soft_sealed_tiles().has(at):
			if across < Lattices.game().sidewalk():
				near = true
			elif across >= width - Lattices.game().sidewalk():
				far = true
	return near and far

## Whether another barrier (a closed tile, another body of the day's, a row soft-sealed on both sidewalks)
## stands between the body at `tile` and the junction box along `came_from`.
func _barrier_before_the_box(day: _Day, tile: Vector2i, came_from: Vector2i, own: EventPlan) -> bool:
	var own_tiles := {}
	for covered in EventSpawner.footprint_of(BodyStance.of_plan(day.map, own)):
		own_tiles[covered] = true
	var axis := Vector2i(absi(came_from.x), absi(came_from.y))
	var at := tile
	for i in Lattices.up().period():
		at += came_from
		if _street_axis(day.map, at) == Vector2i.ZERO:
			return false
		var offsets := day.map.corridor_offsets(at)
		var first := at.x - offsets.x if axis == Vector2i.DOWN else at.y - offsets.y
		for across in Lattices.game().streets(axis == Vector2i.DOWN).width():
			var there := Vector2i(first + across, at.y) if axis == Vector2i.DOWN else Vector2i(at.x, first + across)
			if day.map.is_closed(there) or (day.body_tiles.has(there) and not own_tiles.has(there)):
				return true
		if _shuts_its_street(day, at, axis) and not _street_is_shut_by_segment_only(day, at):
			return true
	return false

## Whether `tile`'s street is shut only because its segment is (a seal's own street), not by a row.
func _street_is_shut_by_segment_only(day: _Day, tile: Vector2i) -> bool:
	var segment := day.map.street_network().segment_containing(tile)
	return segment != null and day.shut.has(segment.key())


## The days the fenced park stands (act III on).
const FENCE_DAYS: Array[int] = [8, 12]

## **Presses against the fenced park's ground**: `CityMap.close_streets()` keeps the park's walkable ground
## closed. Every closed tile of block interior with an open walkable tile beside it, pressed from there at the
## stand 20 px short of its face, asked of this build's watcher and of `main`'s, tallied.
func _count_the_park_fence() -> void:
	var cities := 0
	var fenced := 0
	for day_number in FENCE_DAYS:
		for seed_value in SEEDS:
			var map := CityGenerator.generate(seed_value, Lattices.game())
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day_number)
			map.repaint(state)
			var calm := map.calm_blocks_now().duplicate()
			map.set_spent_calm(calm)
			map.set_fenced_park_state(Vector2i(-1, -1), 0, Tuning.act_for_day(day_number))
			state = CityState.new()
			state.begin_day(map.plans_by_block(), day_number)
			map.repaint(state)
			cities += 1
			if map.fenced_park_block() == Vector2i(-1, -1):
				continue
			fenced += 1
			var events := _PlannedBodies.new(Shipped.rows(), EventSurroundings.new())
			for tile: Vector2i in map.closed_tile_set().keys():
				if map.corridor_offsets(tile).x >= 0 or map.corridor_offsets(tile).y >= 0:
					continue
				for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
					var beside := tile - step
					if map.is_closed(beside) or not map.is_walkable(beside):
						continue
					var stand := map.tile_to_world(tile) - Vector2(step) \
							* (absf(Vector2(step).dot(map.grid().size_of(tile))) * 0.5 + 20.0)
					var twin := _Twin.new(map, events, null)
					twin.feed(HintFrame.new(stand, Vector2(step), 0.25))
					twin.feed(HintFrame.new(stand, Vector2(step), 0.25))
					_tally("park fence: a press against the fenced park's ground").record(twin)
			events.free()
	print("TURN_BACK_PARK_FENCE %d cities on days %s, %d with a fenced park" % [cities, FENCE_DAYS, fenced])

## The table: for each case, the presses, those `main`'s watcher asks on, those this build asks on with an arrow and
## without one, those it does not ask on, and those `main` asks on that this build does not (asserted nought).
func _print_the_table(t: TestRunner) -> void:
	var all := _Tally.new()
	print("TURN_BACK_TABLE | case | presses | main asks | arrow | no arrow | none | main asks, this does not | ends on the tick it goes up")
	for case: String in _tallies.keys():
		var tally := _tallies[case] as _Tally
		print("TURN_BACK_TABLE | %s | %d | %d | %d | %d | %d | %d | %d" % [case, tally.presses, tally.main_asks,
				tally.with_arrow, tally.without_arrow, tally.none, tally.lost, tally.ends_at_once])
		all.presses += tally.presses
		all.main_asks += tally.main_asks
		all.with_arrow += tally.with_arrow
		all.without_arrow += tally.without_arrow
		all.none += tally.none
		all.lost += tally.lost
		all.ends_at_once += tally.ends_at_once
		t.check(tally.ends_at_once == 0, "no bubble ends on the tick it goes up: %s (%d)" % [case, tally.ends_at_once])
		t.check(tally.lost == 0, "every press `main` asks on asks here: %s (%d lost)" % [case, tally.lost])
	print("TURN_BACK_TABLE | all | %d | %d | %d | %d | %d | %d | %d" % [all.presses, all.main_asks, all.with_arrow,
			all.without_arrow, all.none, all.lost, all.ends_at_once])

## Whether `tile` is in both corridors: a junction box.
func _in_a_box(map: CityMap, tile: Vector2i) -> bool:
	var offsets := map.corridor_offsets(tile)
	return offsets.x >= 0 and offsets.y >= 0

## The way the street whose corridor holds `tile` alone runs on the screen, as a unit step (right or
## down), or zero for a tile in a junction box or no street.
func _street_axis(map: CityMap, tile: Vector2i) -> Vector2i:
	var offsets := map.corridor_offsets(tile)
	if offsets.x >= 0 and offsets.y < 0:
		return Vector2i.DOWN
	if offsets.y >= 0 and offsets.x < 0:
		return Vector2i.RIGHT
	return Vector2i.ZERO

## How many ticks, walking from `stop` along `came_from` (toward the route) at `WALK_SPEED`, the bubble `watcher`
## put up at the stop is still up once she has moved `TurnBackWatcher.WALKED_AWAY_PIXELS` plus one tick's step (it
## is up until `is_obsolete()`, that she has walked away; `is_over()` is only that its arrow has stopped being true),
## the watcher asked each tick first as `HintWatch` does: nought, whether its press had an arrow or not, and
## for a walk along any open arm of the junction box a press stood in. A tick at which she is pressed into
## another barrier on the way (a fresh watcher asks on it) is held, not walking, and does not count.
func _ticks_standing_while_walking_away(watcher: TurnBackWatcher, map: CityMap, events: EventManager, stop: Vector2,
		came_from: Vector2) -> int:
	var tick := 1.0 / 60.0
	var step := Tuning.WALK_SPEED * tick
	var standing := 0
	var walked := 0.0
	while walked < TurnBackWatcher.WALKED_AWAY_PIXELS * 4.0:
		walked += step
		var frame := HintFrame.new(stop + came_from * walked, came_from, tick)
		watcher.asks(frame)
		if walked >= TurnBackWatcher.WALKED_AWAY_PIXELS + step and not watcher.is_obsolete(frame) \
				and not _pressed_here(map, events, frame):
			standing += 1
	return standing

## Whether a fresh watcher asks on `frame`: she is pressed into a barrier there.
func _pressed_here(map: CityMap, events: EventManager, frame: HintFrame) -> bool:
	var fresh := TurnBackWatcher.new(map, events, WayBack.new(map))
	fresh.begin_walk(null)
	return fresh.asks(HintFrame.new(frame.position(), frame.heading(), 1.0))

## The ticks the bubble of a box press stands after she has walked out of the box along each of its open arms
## (`_ticks_standing_while_walking_away()`): the press is made again for each arm, since walking her moves the
## watcher's memory of where she stands. She came in by `arm` (and, when `shut` is not zero, went into that shut
## arm and out again), then pressed `pressed` at `stand`.
func _walked_out_along_every_open_arm(day: _Day, origin: Vector2i, arm: Vector2i, shut: Vector2i,
		pressed: Vector2i, stand: Vector2, arms: Array[Vector2i]) -> int:
	var map := day.map
	var middle := origin + Lattices.game().box_size() / 2
	var standing := 0
	for out in arms:
		var again := _Twin.new(map, day.events, null)
		again.feed(_frame(map, _arm_tile(origin, arm, 3, 2), -arm))
		if shut != Vector2i.ZERO:
			again.feed(_frame(map, middle, -shut))
			again.feed(_frame(map, _arm_tile(origin, shut, 2, 2), shut))
		again.feed(_frame(map, middle, -(shut if shut != Vector2i.ZERO else arm)))
		again.feed(HintFrame.new(stand, Vector2(pressed), 0.25))
		again.feed(HintFrame.new(stand, Vector2(pressed), 0.25))
		if again.here_asked:
			standing += _ticks_standing_while_walking_away(again.here, map, day.events, stand, Vector2(out))
	return standing

## How long, in seconds at `WALK_SPEED`, she walks from `stop` along `came_from` before her tile is
## off the street the body at `body_tile` shuts.
func _seconds_back_to_the_box(map: CityMap, body_tile: Vector2i, stop: Vector2, came_from: Vector2) -> float:
	var axis := _street_axis(map, body_tile)
	var barred := map.corridor_offsets(body_tile)
	var walked := 0.0
	while walked < 12.0 * Tuning.TILE_SIZE:
		var tile := map.world_to_tile(stop + came_from * walked)
		var here := map.corridor_offsets(tile)
		var on_it := _street_axis(map, tile) == axis and ((axis.x != 0 and tile.y - here.y == body_tile.y - barred.y) \
				or (axis.y != 0 and tile.x - here.x == body_tile.x - barred.x))
		if not on_it:
			return walked / Tuning.WALK_SPEED
		walked += 1.0
	return walked / Tuning.WALK_SPEED

## Whether the look-ahead the bubble used to have asks from `tile` facing `heading`: a closed or
## soft-sealed tile within `OLD_LOOK_AHEAD_TILES` tiles along the larger axis of the heading.
func _old_rule_asks(map: CityMap, tile: Vector2i, heading: Vector2) -> bool:
	var step := Vector2i(int(signf(heading.x)), 0) if absf(heading.x) >= absf(heading.y) \
			else Vector2i(0, int(signf(heading.y)))
	for i in range(1, OLD_LOOK_AHEAD_TILES + 1):
		var ahead := tile + step * i
		if map.is_closed(ahead) or map.soft_sealed_tiles().has(ahead):
			return true
		if not map.is_walkable(ahead):
			return false
	return false

## The tiles of the route's ground a body can stand on: every walkable tile `runs_over()` holds, in
## the box of the tiles the route's junctions and streets span.
func _route_tiles(map: CityMap, route: TutorialRoute) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var size := map.size_in_tiles()
	for x in size.x:
		for y in size.y:
			var tile := Vector2i(x, y)
			if route.runs_over(tile) and map.is_walkable(tile):
				found.append(tile)
	return found

## The unit vector from `centre` toward the nearest route tile within `NEAR_TILES`, axis-aligned
## (the street's own line), or zero for a body no route tile is near.
func _route_side(map: CityMap, route_tiles: Array[Vector2i], centre: Vector2) -> Vector2:
	var tile := map.world_to_tile(centre)
	var best := INF
	var side := Vector2.ZERO
	for route_tile in route_tiles:
		var d := Vector2(route_tile - tile)
		if maxi(absi(int(d.x)), absi(int(d.y))) > NEAR_TILES:
			continue
		if d.length() < best and d != Vector2.ZERO:
			best = d.length()
			side = Vector2(signf(d.x), 0.0) if absf(d.x) >= absf(d.y) else Vector2(0.0, signf(d.y))
	return side

## Where her centre comes to rest walking in from `came_from` (a unit vector from the body toward
## where she starts) along the line through `centre`.
func _walk_in(centre: Vector2, came_from: Vector2, solids: Array[WalkGround.Solid]) -> Vector2:
	var at := centre + came_from * 12.0 * Tuning.TILE_SIZE
	var last := at
	while at.distance_to(centre) > 1.0:
		for solid in solids:
			if solid.stops_her_at(at):
				return last
		last = at
		at -= came_from * STEP
	return centre

## How many positions on the way in, from `REMAINING` px before the stop out to twelve tiles away,
## the watcher asks at (a fresh watcher, a second of press, facing the body) while her circle
## could walk on more than `SPARE_PIXELS` px (another body on the way in may hold her sooner than
## the one approached): the bubble has to stay off until she is against a barrier.
func _asks_before_the_stop(map: CityMap, events: EventManager, route: TutorialRoute,
		stop: Vector2, came_from: Vector2, solids: Array[WalkGround.Solid]) -> int:
	var asked := 0
	var distance := REMAINING
	while distance < 12.0 * Tuning.TILE_SIZE:
		var watcher := TurnBackWatcher.new(map, events, WayBack.new(map))
		watcher.begin_walk(route)
		var at := stop + came_from * distance
		if watcher.asks(HintFrame.new(at, -came_from, 1.0)) \
				and _open_ground_ahead(at, -came_from, solids) > SPARE_PIXELS:
			asked += 1
		distance += 2.0
	return asked

## How far her centre can go from `at` along `heading` before a solid piece holds it off, up to
## 64 px (her own circle only, as `WalkGround.Solid.stops_her_at()` asks).
func _open_ground_ahead(at: Vector2, heading: Vector2, solids: Array[WalkGround.Solid]) -> float:
	var distance := 0.0
	while distance < 64.0:
		for solid in solids:
			if solid.stops_her_at(at + heading * distance):
				return distance
		distance += 1.0
	return distance
