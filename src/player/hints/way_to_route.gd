class_name WayToRoute
extends RefCounted
## **Which way day 1's tutorial route lies from a tile off it, and how far**, which the wrong-way
## bubble's arrow answers (`BackToRouteWatcher`), as `WayBack` is to the turn-back bubble, and whether the
## street she is on is shut (`is_on_a_shut_street()`), which its words are chosen by: testable with no
## watcher. The arrow's table is one of walking distances in tiles from every tile to the route's ground
## (**the field**), one sweep of the city's own flood (`CityMap.walk_field_from()`) begun from every tile
## of the route (`TutorialRoute.ground()`), with today's closed tiles and soft-sealed tiles shut. Both are
## written at dawn and never during a walk, so the field cannot go stale. A carriageway is ground like any
## other in it: she is standing on one.
##
## **The field is swept once the day is planned** (`get_ready()`, which is asked while she still waits inside her
## home), not in `begin_walk()`, since the day's seals are written after the walk begins; or, on a start with no
## such wait, on the first question of the walk, its first tick, since the watcher asks `steps_from()`
## of her tile every tick, on the route as off it. Never at the moment she steps off the route. A walk with no route sweeps
## nothing.
##
## **An arrow is true or it is not there** (inbox #1830 in jolly-llama): `toward()` answers one of the
## four screen steps, read from the field and never from her heading, and one step that way always
## lands on a tile exactly one nearer the route's ground, so an arrow followed tile by tile reaches the
## route in as many steps as the field says. Where no walk back exists it answers none.
##
## *Proposed, not asked for*, open to the player's overturn: **on a street the arrow runs along the
## street**, whichever lane she stands in (the carriageway's included), and not across it toward the
## route's bearing, which is what a walk round a corner needs; elsewhere (a junction box, an alley,
## open ground) it is the step along which the distance falls for the most tiles in a row, of two
## equal the one more against her heading. The field knows the day's closures and seals and no
## other body, which stands on a sidewalk she already passed on her way out.

## Where the field does not reach: no walk back.
const NO_WAY := -1
## The four screen steps.
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
var _route: TutorialRoute = null
var _field := PackedInt32Array()
var _swept := false

func _init(map: CityMap) -> void:
	_map = map

## Starts a walk with `route` (null for none): the last walk's field is forgotten.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_field = PackedInt32Array()
	_swept = false

## Sweeps the field now, so that the walk's first question finds it.
func get_ready() -> void:
	if _route != null:
		_sweep()

## How many tiles she walks from `tile` to the route's ground: 0 on it; through its nearest reached
## neighbor, one more, for a tile the sweep did not reach (a soft-sealed or closed tile she stands on);
## below zero where there is no walk or no route.
func steps_from(tile: Vector2i) -> int:
	if _route == null:
		return NO_WAY
	_sweep()
	if _route.runs_over(tile):
		return 0
	var here := _map.distance_at(_field, tile)
	if here >= 0:
		return here
	var best := NO_WAY
	for step in _STEPS:
		var there := _map.distance_at(_field, tile + step)
		if there >= 0 and (best == NO_WAY or there + 1 < best):
			best = there + 1
	return best

## The screen step from `tile` toward the route, one step nearer by the field; zero on the route and
## where no walk back exists. On a street it runs along the street; elsewhere it is the step that
## keeps bringing her nearer for the most tiles in a row, of two equal the one more against
## `heading`; from a tile the sweep did not reach it is the step to its nearest reached neighbor.
func toward(tile: Vector2i, heading: Vector2) -> Vector2i:
	var distance := steps_from(tile)
	if distance <= 0:
		return Vector2i.ZERO
	if _map.distance_at(_field, tile) < 0:
		return _best_step(tile, distance - 1, heading, false)
	var along := _map.street_runs_along(tile)
	if along != Vector2i.ZERO:
		var both: Array[Vector2i] = [along, -along]
		var step := _best_of(both, tile, distance - 1, heading, false)
		if step != Vector2i.ZERO:
			return step
	return _best_step(tile, distance - 1, heading, true)

## **Whether the street `tile` is on is shut today**: neither of its sidewalks can be walked from one end of
## it to the other by a figure on foot (`Mover.on_foot()`: today's closures, soft seals and bodies), as on a
## street a seal or a closure stands on. The road is not counted, since a seal that leaves it open still shuts
## the street to her. False off a street (a junction box, an alley, open ground) and on a street with one
## sidewalk open. Read when it is asked, from the ground as it stands then.
func is_on_a_shut_street(tile: Vector2i) -> bool:
	var street := _map.street_network().segment_containing(tile)
	if street == null or not _map.has_street(street.key()):
		return false
	for band in _map.lattice().sidewalk_bands(street.tile_rect(), street.horizontal):
		if _walks_through(band, street.horizontal):
			return false
	return true

## Whether `band`, one sidewalk of a street running across the screen where `horizontal`, can be walked
## from its first row to its last without leaving it.
func _walks_through(band: Rect2i, horizontal: bool) -> bool:
	var mover := Mover.on_foot()
	var reached := {}
	var queue: Array[Vector2i] = []
	for tile in _map.rect_tiles(band):
		var at_the_start := tile.x == band.position.x if horizontal else tile.y == band.position.y
		if at_the_start and _map.passable(tile, mover):
			reached[tile] = true
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		if (here.x == band.end.x - 1) if horizontal else (here.y == band.end.y - 1):
			return true
		for step in _STEPS:
			var next := here + step
			if band.has_point(next) and not reached.has(next) and _map.passable(next, mover):
				reached[next] = true
				queue.append(next)
	return false

func _best_step(tile: Vector2i, lands_at: int, heading: Vector2, by_run: bool) -> Vector2i:
	return _best_of(_STEPS, tile, lands_at, heading, by_run)

## Of `steps`, those that land on a tile `lands_at` steps from the route: the one with the longest
## run of falling distances when `by_run`, and of two equal the one more against `heading`.
func _best_of(steps: Array[Vector2i], tile: Vector2i, lands_at: int, heading: Vector2,
		by_run: bool) -> Vector2i:
	var best := Vector2i.ZERO
	var best_run := 0
	for step in steps:
		if _map.distance_at(_field, tile + step) != lands_at:
			continue
		var run := _run_of(tile, step, lands_at) if by_run else 1
		if run > best_run or (run == best_run and Vector2(step).dot(heading) < Vector2(best).dot(heading)):
			best = step
			best_run = run
	return best

## How many tiles in a row along `step` from `tile` fall by one each, the first at `lands_at`.
func _run_of(tile: Vector2i, step: Vector2i, lands_at: int) -> int:
	var run := 0
	var at := tile + step
	var expected := lands_at
	while expected >= 0 and _map.distance_at(_field, at) == expected:
		run += 1
		at += step
		expected -= 1
	return run

func _sweep() -> void:
	if _swept:
		return
	_swept = true
	var shut := _map.tiles_shut_to(Mover.CLOSED | Mover.SOFT_SEALS)
	_field = _map.walk_field_from(_route.ground().keys(), shut)
