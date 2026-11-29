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
##   route tile's middle and whether the watcher asks there (it has to, for every mouth that is
##   approached along its street; a body pressed from its side, level with its centre, gives the
##   arrow no side to point to and the bubble does not ask), and
##   how far the stopping point is from the body's centre, in px (`solid_reach()` of the row plus
##   her body and the pram's). A mouth is asked only head-on: the bubble asks when she walks into the
##   body along its street, and not from the side or from inside a junction box. The probe counts how
##   many of the mouths that ask point toward the route's side, the way she came (the street
##   direction from the body to the nearest route tile), which can fail, and says of each mouth that
##   stays quiet why: the body's street axis (none in a junction box) against the axis she was
##   walked in along (`TURN_BACK_QUIET`: "across the street" for a press from the side, "no street"
##   for a body in a box). It also prints, for the mouths that ask, how long she walks from the stop
##   back along the street before her tile is off it (`WALK_SPEED`), the shortest time the bubble
##   can stand if she turns at once and its time is not out: the number the early end is judged by.
## - **closures**: for days `CLOSURE_DAYS`, each road closure's barriers (`ClosurePlanner.plan_day()`,
##   `CityMap.close_streets()`), which stand on a street's first tile row against the junction box.
##   Her real watcher is walked in along the street through the box (a tile of the arm, then the box)
##   and stood 20 px short of each sidewalk barrier from the box, facing it, for two ticks; the count
##   is how many stands ask and how many of those point back along the arm she came in by
##   (`TURN_BACK_CLOSURES`, with a line for each stand that stays quiet).

## The days whose road closures the closure count plans.
const CLOSURE_DAYS: Array[int] = [1, 4, 8, 12]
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

	func stand(centre: Vector2, reach: float, pieces: Array[StandingPiece]) -> void:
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
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var tutorial := TutorialRoute.for_city(Shipped.rows(), map)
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
		var route_tiles := _route_tiles(map, tutorial)
		var events := _PlannedBodies.new(Shipped.rows(), EventSurroundings.new())
		for plan in plans:
			var centre := BodyStance.of_plan(map, plan).center()
			if _route_side(map, route_tiles, centre) == Vector2.ZERO:
				continue
			var pieces: Array[StandingPiece] = []
			for solid in ground.solids_of(plan):
				pieces.append(StandingPiece.new(solid.centre, solid.shape, solid.axis))
			events.stand(centre, plan.solid_reach(), pieces)
		var watcher := TurnBackWatcher.new(map, events)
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
					var at := Vector2(tile * Tuning.TILE_SIZE) + Vector2(dx, dy) * 8.0 + Vector2.ONE * 4.0
					for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
						sampled += 1
						var fresh := TurnBackWatcher.new(map, events)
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
			var against := TurnBackWatcher.new(map, events)
			against.begin_walk(tutorial)
			if against.asks(HintFrame.new(stop, -came_from, 1.0)):
				asking += 1
				shortest_stand = minf(shortest_stand, _seconds_back_to_the_box(map, body_tile, stop,
						came_from))
				if against.direction() == Vector2i(came_from):
					toward += 1
				else:
					print("TURN_BACK_DIRECTION seed %d %s at %s: arrow %s, route side %s" % [seed_value,
							plan.row_id(), body_tile, against.direction(), came_from])
			else:
				var street := _street_axis(map, body_tile)
				var why := "no street (a junction box or an alley)"
				if street == Vector2i.ZERO:
					quiet_box += 1
				elif street != Vector2i(absi(int(came_from.x)), absi(int(came_from.y))):
					why = "across the street: the street runs %s, she was walked in along %s" % [street,
							came_from]
					quiet_side += 1
				else:
					why = "head-on, yet quiet (the far sidewalk is open, or she is off the barred street)"
				print(("TURN_BACK_QUIET seed %d %s at %s, stop %s, came from %s, %s; barred %s, soft %s, "
						+ "far sidewalk soft %s (a pair thinned to one body leaves it open)") % [seed_value,
						plan.row_id(), body_tile, stop, came_from, why, map.is_barred_at(body_tile),
						map.soft_sealed_tiles().has(body_tile), map.soft_sealed_tiles().has(
						body_tile - map.pavement_inward(body_tile) * (Tuning.STREET_WIDTH
						- Tuning.SIDEWALK_WIDTH))])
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
		print("TURN_BACK seed %d: of %d mouths asking, %d point toward the route's side; %d quiet across the street, %d quiet in a box"
				% [seed_value, asking, toward, quiet_side, quiet_box])
		events.free()
	print(("TURN_BACK all %d seeds: %d route frames, %d ask (the old look-ahead: %d); %d mouth "
			+ "bodies, %d ask against them; asked before the stop %d; asked with open ground ahead %d; "
			+ "of the mouths that ask, %d point toward the route's side; quiet: %d across the street, %d in a box; "
			+ "shortest walk back off the barred street %.2f s")
			% [SEEDS.size(), total_route, total_asked, total_old, total_mouths, total_mouths_asking,
			total_early, total_spare, total_toward, total_quiet_side, total_quiet_box, shortest_stand])
	_count_the_closures(SEEDS)
	t.check(true, "woolly_owl_turn_back probe ran")

## Walks the real watcher into the junction box against every sidewalk barrier of each day's road
## closures on `seeds`, and prints how many stand asks and how many of those point back along the arm.
func _count_the_closures(seeds: Array[int]) -> void:
	var total_stands := 0
	var total_asking := 0
	var total_back := 0
	for day in CLOSURE_DAYS:
		var stands := 0
		var asking := 0
		var back := 0
		for seed_value in seeds:
			var map := CityGenerator.generate(seed_value)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), rng,
					RouteTree.for_day(map, day, null))
			map.close_streets(closures)
			var events := _PlannedBodies.new(Shipped.rows(), EventSurroundings.new())
			var size := map.size_in_tiles()
			for x in size.x:
				for y in size.y:
					var barrier := Vector2i(x, y)
					var axis := _street_axis(map, barrier)
					if axis == Vector2i.ZERO or not map.is_closed(barrier) or map.tile_type_at_world(
							map.tile_to_world(barrier)) != GameEnums.TileType.SIDEWALK:
						continue
					for step: Vector2i in [axis, -axis]:
						var box := barrier - step
						if not _in_a_box(map, box) or map.is_closed(box):
							continue
						stands += 1
						var arm_tile := box - step * Tuning.STREET_WIDTH
						var watcher := TurnBackWatcher.new(map, events)
						watcher.begin_walk(null)
						var heading := Vector2(step)
						watcher.asks(HintFrame.new(map.tile_to_world(arm_tile), heading, 0.0))
						watcher.asks(HintFrame.new(map.tile_to_world(box - step * (Tuning.STREET_WIDTH - 1)),
								heading, 0.0))
						var stand := map.tile_to_world(barrier) - Vector2(step) * (Tuning.TILE_SIZE * 0.5 + 20.0)
						watcher.asks(HintFrame.new(stand, heading, 0.25))
						if watcher.asks(HintFrame.new(stand, heading, 0.25)):
							asking += 1
							if watcher.direction() == -step:
								back += 1
						else:
							print("TURN_BACK_CLOSURE_QUIET seed %d day %d barrier %s from the box at %s facing %s" % [
									seed_value, day, barrier, box, step])
			events.free()
		print("TURN_BACK_CLOSURES day %d: %d sidewalk stands from the box, %d ask, %d point back along the arm"
				% [day, stands, asking, back])
		total_stands += stands
		total_asking += asking
		total_back += back
	print("TURN_BACK_CLOSURES all: %d stands from the box, %d ask, %d point back along the arm"
			% [total_stands, total_asking, total_back])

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
		var watcher := TurnBackWatcher.new(map, events)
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
