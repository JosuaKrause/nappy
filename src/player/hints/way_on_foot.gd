class_name WayOnFoot
extends RefCounted
## **Which way some ground lies from a tile on foot, and how far**: what the arrow of a thought about going
## back somewhere points, for the route (`WayToRoute`) and for her home (`WayHome`), which say what the ground is
## and which tiles are shut. It holds a table of walking distances in tiles from every tile to that ground (**the
## field**), one sweep of the city's own flood (`CityMap.walk_field_from()`), so a way never leads through a house.
##
## **An arrow is true or it is not there** (inbox #1830 in jolly-llama): `toward()` answers one of the
## four screen steps, read from the field and never from her heading, and one step that way always
## lands on a tile exactly one nearer the ground, so an arrow followed tile by tile reaches it in as many
## steps as the field says. Where no walk exists it answers none.
##
## *Proposed, not asked for*, open to the player's overturn: **on a street the arrow runs along the
## street**, whichever lane she stands in (the carriageway's included), and not across it toward the
## ground's bearing, which is what a walk round a corner needs; elsewhere (a junction box, an alley,
## open ground) it is the step along which the distance falls for the most tiles in a row, of two
## equal the one more against her heading.

## Where the field does not reach: no walk.
const NO_WAY := -1
## The four screen steps.
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
var _field := PackedInt32Array()

func _init(map: CityMap) -> void:
	_map = map

## Sweeps the field from the tiles of `ground`, walking on no tile of `shut` (`tile -> true`).
func lead_to(ground: Array, shut: Dictionary) -> void:
	_field = _map.walk_field_from(ground, shut)

## Forgets the ground: no tile has a way until the next `lead_to()`.
func forget() -> void:
	_field = PackedInt32Array()

## How many tiles she walks from `tile` to the ground: 0 on it; through its nearest reached
## neighbor, one more, for a tile the sweep did not reach (a shut tile she stands on);
## below zero where there is no walk or no ground.
func steps_from(tile: Vector2i) -> int:
	if _field.is_empty():
		return NO_WAY
	var here := _map.distance_at(_field, tile)
	if here >= 0:
		return here
	var best := NO_WAY
	for step in _STEPS:
		var there := _map.distance_at(_field, tile + step)
		if there >= 0 and (best == NO_WAY or there + 1 < best):
			best = there + 1
	return best

## The screen step from `tile` toward the ground, one step nearer by the field; zero on the ground and
## where no walk exists. On a street it runs along the street; elsewhere it is the step that
## keeps bringing her nearer for the most tiles in a row, of two equal the one more against
## `heading`; from a tile the sweep did not reach it is the step to its nearest reached neighbor.
func toward(tile: Vector2i, heading: Vector2) -> Vector2i:
	var distance := steps_from(tile)
	if distance <= 0:
		return Vector2i.ZERO
	if _map.distance_at(_field, tile) < 0:
		return _best_of(_STEPS, tile, distance - 1, heading, false)
	var step := _along_the_street(tile, distance - 1, heading)
	return step if step != Vector2i.ZERO else _best_of(_STEPS, tile, distance - 1, heading, true)

## Whether `step` is a true answer at `tile` as well, whichever of several `toward()` picks there: it lands one
## tile nearer and, on a street that leads there, runs along it. For an arrow that stands while she walks, so
## that two equally short ways over open ground do not take turns in it.
func still_leads(tile: Vector2i, step: Vector2i) -> bool:
	var distance := steps_from(tile)
	if distance <= 0 or _map.distance_at(_field, tile + step) != distance - 1:
		return false
	var along := _map.street_runs_along(tile)
	return along == Vector2i.ZERO or step == along or step == -along \
			or _along_the_street(tile, distance - 1, Vector2.ZERO) == Vector2i.ZERO

## Whether a walk of `steps_from(tile)` steps from `tile` to the ground crosses no tile `is_shut` names
## (`func(tile: Vector2i) -> bool`), for ground that may have been shut since the sweep: shutting ground makes no walk
## shorter, so where one as short still stands, the way from `tile` is what a new sweep would say. It tries one
## nearer tile at each step and never turns back, so a false answer says only that it found none.
func still_stands(tile: Vector2i, is_shut: Callable) -> bool:
	var at := tile
	var left := steps_from(tile)
	while left > 0:
		left -= 1
		var next := at
		for step in _STEPS:
			if _map.distance_at(_field, at + step) == left and not is_shut.call(at + step):
				next = at + step
				break
		if next == at:
			return false
		at = next
	return left == 0

## The step along the street `tile` is on that lands `lands_at` steps from the ground, zero off a street and where
## neither does.
func _along_the_street(tile: Vector2i, lands_at: int, heading: Vector2) -> Vector2i:
	var along := _map.street_runs_along(tile)
	if along == Vector2i.ZERO:
		return Vector2i.ZERO
	var both: Array[Vector2i] = [along, -along]
	return _best_of(both, tile, lands_at, heading, false)

## Of `steps`, those that land on a tile `lands_at` steps from the ground: the one with the longest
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
