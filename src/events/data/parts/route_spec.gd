class_name RouteSpec
extends RefCounted
## **How a row travels, as one value**: whether it moves along a route of its own, how fast, how the
## route is built and how long it is, whether it paces a beat on it, and whether it stops where it
## arrives. A row holds one (`EventDef.route()`); nothing changes it once it exists (a refinement
## returns a new value), so a row's copies share it by reference, and the code that walks a route
## (`EventRouteWalk`, the car, the departure, the investigation, the notice run) is handed it.
## `none()` is a row that stays where it is placed.
##
## **A route is one thing**: a row that moves has a speed and a kind of route, so a speed on a row
## that does not move, or a stop at the end of a route that does not exist, cannot be written. The
## scheduler builds the path (`PlanBuilder.build()`) from the kind and the tiles.

## **How the scheduler builds a moving row's route.**
enum Kind {
	NONE,
	ALONG_STREET,  ## Down the corridor it starts on.
	## **Across the alley it landed in**, built by the instance itself from the alley it stands in
	## (`EventInstance._alley_crossing_path()`), cut to the ground it fits on: `alley_mouse`, placed
	## on the map with no route of its own (`PlanBuilder.build()`'s default case).
	ACROSS_ITS_ALLEY,
}

## The length of a route along its street when none is written, in tiles.
const DEFAULT_TILES := 24

## Whether it moves along a route of its own.
var _moves := false

## How fast it moves, in px/s. The scheduler builds the path.
var _speed := 0.0

## How its route is built.
var _kind := Kind.NONE

## Route length for `ALONG_STREET`, in tiles, at most: a route a unit draws is also bounded by its
## location's run (`Location.run()`, inbox #1460 in silky-lemur: such as the far side of the
## junction box at its street's end, the box itself for a row drawn in a box, or a square's lot), so
## a long row always stops sooner there. A short beat (the shouting man, the chatting mother, a block's side)
## keeps its length only where the run's edge is that far off: one drawn in a junction box is
## at most 5 tiles, and one on the last tiles of a street before the box it heads for is cut at the box's far side.
var _tiles := DEFAULT_TILES

## The same on a street running up the screen, whose blocks may be deeper than they are wide.
var _tiles_up := DEFAULT_TILES

## **Walks its route and turns round at the ends, for ever.**
##
## The difference between a **journey** and a **beat**. A dog walker is going somewhere: sent
## ahead of her (`EventDef.as_sent_ahead()`), it walks down her sidewalk toward her and past her, it
## is gone at the end of its route, and it costs the stretch of sidewalk it owns while you are
## there. A man shouting is *at* a place, and without this the only way to say so is to make him
## stationary, which reads from the street as "it didn't move". A paced event never reaches the end
## of its path, so it never departs and never expires.
var _paces := false

## **Stops where its route ends and stays there for the rest of the day**, instead of driving on
## out of sight as everything else that runs out of route does. The fire engine and day 10's
## neighbor, who stops at the door, are the rows that carry it.
##
## **It is a decision about cost, not about motion** (PLAYTEST-119 24). A standing 26/s field out to
## 340px beside a fire she was led to is the wall the day puts across the street she is on, and the
## answer it asks for is to turn round or go another way. The pair is why a site is only accepted
## where the home and a calm area she has not used stay reachable outside both fields; see
## `WalkSiting`.
##
## Three things in `EventInstance` read it: `_be_done()` neither finishes nor leaves such a row,
## `EventRouteWalk.advance()` stops adding to the distance it has covered (a gait is driven by
## distance, so a parked engine would bob for ever), and `travel_velocity()` answers zero (the
## exclamation mark over her reads that as a closing speed).
var _parks := false

## **Seconds it stands still to look at her, once, and walks on** (`stopping_to_look()`): 0 for a row
## that never stops. Its field goes on while it stands, so a stop is time given to her, not a quieter
## street. The stop is one setting with `_looks_from_share`, which says when it begins.
var _looks_for := 0.0

## **How much of its drawn box is in her view when the stop begins**, above 0 and at most 1; 0 for a
## row that never stops.
var _looks_from_share := 0.0

## A row that stays where it is placed.
static func none() -> RouteSpec:
	return RouteSpec.new()

## A route walked at `speed` px/s, built as `kind` says (no kind: the instance's own path).
static func at(speed: float, kind := Kind.NONE) -> RouteSpec:
	assert(speed > 0.0, "a route is walked at a speed; a row that stays put is none()")
	var spec := RouteSpec.new()
	spec._moves = true
	spec._speed = speed
	spec._kind = kind
	return spec

## The same route at most `count` tiles long (`ALONG_STREET`), whichever way its street runs.
func up_to_tiles(count: int) -> RouteSpec:
	return up_to_a_side_of(Vector2i(count, count))

## The same route at most as long as the side of `block` its street runs along: its width on a street running
## across the screen, its depth on one running up.
func up_to_a_side_of(block: Vector2i) -> RouteSpec:
	var spec := _copy()
	spec._tiles = block.x
	spec._tiles_up = block.y
	return spec

## The same route walked as a beat: to and fro, for ever.
func pacing() -> RouteSpec:
	assert(_moves, "a beat is walked on a route")
	var spec := _copy()
	spec._paces = true
	return spec

## The same route, stopping where it ends and standing there.
func parking_where_it_arrives() -> RouteSpec:
	assert(_moves, "a row that never moves has no end of a route to stop at")
	var spec := _copy()
	spec._parks = true
	return spec

## **The same route, stood still for `seconds` the first time `share` of the thing that walks it is in
## her view**, and then walked on: a refinement that returns a copy, as `pacing()` and
## `parking_where_it_arrives()` do. The two numbers are one setting.
func stopping_to_look(seconds: float, share: float) -> RouteSpec:
	assert(_moves, "a row that never moves has no walk to stop")
	assert(seconds > 0.0, "a stop is a stretch of time")
	assert(share > 0.0 and share <= 1.0, "a stop begins when some of it, and at most all of it, is in view")
	var spec := _copy()
	spec._looks_for = seconds
	spec._looks_from_share = share
	return spec

## Whether it moves along a route of its own.
func moves() -> bool:
	return _moves

## How fast it moves, in px/s, or 0 for a row that stays where it is placed.
func speed() -> float:
	return _speed

## How its route is built.
func kind() -> Kind:
	return _kind

## The most tiles a route runs along its street, one running up the screen or one across it.
func tiles(running_up: bool) -> int:
	return _tiles_up if running_up else _tiles

## Whether it walks its route to and fro rather than once.
func paces_a_beat() -> bool:
	return _paces

## Whether it stops where its route ends and stands there for the rest of the day.
func parks_where_it_arrives() -> bool:
	return _parks

## Seconds it stands still to look at her the first time `looks_from_share()` of it is in her view, or 0
## for a route that never stops.
func looks_for() -> float:
	return _looks_for

## How much of its drawn box is in her view when its stop begins, or 0 for a route that never stops.
func looks_from_share() -> float:
	return _looks_from_share

func _copy() -> RouteSpec:
	var spec := RouteSpec.new()
	spec._moves = _moves
	spec._speed = _speed
	spec._kind = _kind
	spec._tiles = _tiles
	spec._tiles_up = _tiles_up
	spec._paces = _paces
	spec._parks = _parks
	spec._looks_for = _looks_for
	spec._looks_from_share = _looks_from_share
	return spec
