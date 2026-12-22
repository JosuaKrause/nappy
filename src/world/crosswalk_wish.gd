class_name CrosswalkWish
extends RefCounted
## **Whether somebody on foot plainly wants to cross a street at its crosswalk**, worked out once a tick from where she
## stands and how she walks (`follow()`) and asked by everything that gives way there, the crowd's cars and the events'
## alike, for the street it drives along (`over()`). `GiveWay` says which crosswalk and where a car stops for it.
##
## She wants to cross a street:
##
## - **while she is on its road** at a crosswalk, for as long as she is;
## - **standing at the curb** at the end of a crosswalk, on the half of the sidewalk against the road, or walking there in
##   any direction but away from the road: for `HOLDS_SECONDS`, and then not for `GOES_SECONDS`, and so on, so the
##   traffic goes on past somebody who only stands there and she is let across again a few seconds later however long she
##   has stood. **Stepping off the far end of a crosswalk begins at the second half**: she has crossed;
## - **walking toward a crosswalk** near it (`GiveWay.CAR_ZEBRA_WAIT_RADIUS` along the street and its own width across),
##   whatever the two halves say, so a car that can still stop does as soon as she turns to the road.
##
## **A car that goes on past her is told she is there** (`beside()`), and passes no faster than it can stand from before she
## could touch it; and the moment she steps out (`is_stepping_out()`) every car that can stop does.
##
## **At the curb of a main road her light tells her when to walk**, so standing there is no wish, whatever the seconds: only
## walking to the road and being on it are. What is asked it there is a car that turns onto that road on her green
## (`GiveWay.owes_her_way()`).
##
## Being near is not wanting: nobody waits for her standing by a wall, a few steps along the block or going past behind.
## It is asked on both streets at a corner, each for itself.

## How long a car waits for somebody standing at the curb: a car that sees her from `Tuning.CAR_ZEBRA_SIGHT` has come to
## a stand after two seconds and a half, so she has as long again to see it stand and step off. Longer and the queue at a
## corner she stands at is.
const HOLDS_SECONDS := 5.0

## How long the traffic then goes on before it waits for her again: enough for the two or three cars that queued to
## leave. Longer and she waits longer to be let across; shorter and a queue at a corner she stands at never empties.
const GOES_SECONDS := 6.0

## How far past the end of the paint, along the street, the curb still belongs to the crosswalk, in px: about her width.
const CURB_PAST_THE_PAINT := 12.0

## The least cosine between how she walks and the way to a place for her to be walking toward it (or, the other way,
## away from it): within 45 degrees.
const TOWARD := 0.7

## What is known of her on the street of one direction.
class AtAStreet extends RefCounted:
	## Seconds she has stood at the curb, wrapped at the two halves together.
	var stood := 0.0
	## Which side of the road she was last at the curb on, -1 for the low side and 1 for the high one, 0 for neither.
	var curb := 0
	var on_the_road := false
	var wants := false
	## Whether she is on the road at the crosswalk or walks toward it, and whether she stands level with it.
	var steps_out := false
	var beside := false

## How far along a street a crosswalk is looked for as ground she may get to, in px: further than she runs while the
## fastest car comes to a stand.
const NEAR_HER := Tuning.CAR_ZEBRA_SIGHT

var _map: WorldMap
## The lights that tell her when to cross, null where there are none.
var _lights: TrafficSignals
var _at := Vector2.INF
## The crosswalks near her, and the ones she stepped onto with the right, which is hers until she is off that road.
var _near: Array[HerCrossing] = []
var _kept_up := false
var _kept_across := false
var _up := AtAStreet.new()
var _across := AtAStreet.new()

## The wish of nobody yet, on `map`'s streets with `lights`, or none.
func _init(map: WorldMap, lights: TrafficSignals = null) -> void:
	_map = map
	_lights = lights

## One tick, `delta` seconds: she stands at `at` and walks at `velocity`.
func follow(delta: float, at: Vector2, velocity: Vector2) -> void:
	_at = at
	_look(true, _up, delta, velocity)
	_look(false, _across, delta, velocity)
	_near.clear()
	_kept_up = _find_the_crossings(true, _up, _kept_up)
	_kept_across = _find_the_crossings(false, _across, _kept_across)

## **The crosswalks near her as ground she may go over** (`HerCrossing`), over both streets at a corner: what a vehicle's
## way is asked against (`WayPastHer`).
func crossings() -> Array[HerCrossing]:
	return _near

## Nobody is there.
func forget() -> void:
	_at = Vector2.INF
	_near.clear()
	_kept_up = false
	_kept_across = false
	_up = AtAStreet.new()
	_across = AtAStreet.new()

## Where she stands, if she wants to cross the street that runs up the screen (`vertical`) or across it, and
## `Vector2.INF` if not.
func over(vertical: bool) -> Vector2:
	return _at if (_up if vertical else _across).wants else Vector2.INF

## Whether she is on that street's road at a crosswalk or walks toward it, as against standing at its curb: then a car
## stops wherever it still can, on the paint too.
func is_stepping_out(vertical: bool) -> bool:
	return (_up if vertical else _across).steps_out

## Where she stands if she is level with a crosswalk over that street, on its road or on either sidewalk, whether she
## wants to cross or not, and `Vector2.INF` if not.
func beside(vertical: bool) -> Vector2:
	return _at if (_up if vertical else _across).beside else Vector2.INF

## Where she stands if she wants to cross that street or is level with a crosswalk over it, and `Vector2.INF` if neither.
func beside_or_over(vertical: bool) -> Vector2:
	var side := _up if vertical else _across
	return _at if side.wants or side.beside else Vector2.INF

func _look(vertical: bool, side: AtAStreet, delta: float, velocity: Vector2) -> void:
	side.wants = false
	side.steps_out = false
	side.beside = false
	var street := _map.lattice().streets(vertical)
	var cross := _at.x if vertical else _at.y
	var along := _at.y if vertical else _at.x
	var into := street.into_px(cross)
	var paint := _paint_near(vertical, street.index_at_px(cross), along) if into <= street.width_px() else Vector2.INF
	if paint == Vector2.INF:
		side.stood = 0.0
		side.curb = 0
		side.on_the_road = false
		return
	var to_the_paint := clampf(along, paint.x, paint.y) - along
	side.beside = absf(to_the_paint) <= CURB_PAST_THE_PAINT
	var low := street.sidewalk_px()
	var high := low + street.road_px()
	if into >= low and into <= high:
		side.on_the_road = true
		side.wants = true
		side.steps_out = true
		return
	var nearer := -1 if into < low else 1
	# The way to the nearest of the paint, across and along the street, and how she walks, measured alike.
	var to_the_road := low - into if nearer < 0 else high - into
	var way := Vector2(to_the_road, to_the_paint)
	var pace := velocity if vertical else Vector2(velocity.y, velocity.x)
	var walks := _map.ground_rule().travel().length(velocity) > Tuning.IDLE_SPEED_THRESHOLD
	var heading := pace.normalized()
	side.steps_out = walks and heading.dot(way.normalized()) >= TOWARD
	side.wants = side.steps_out
	if absf(to_the_road) > street.sidewalk_px() * 0.5 or not side.beside:
		side.stood = 0.0
		side.curb = 0
		side.on_the_road = false
		return
	if side.on_the_road:
		# Off the road where she stepped onto it is a start given up, and she waits as before.
		side.stood = HOLDS_SECONDS if side.curb != nearer else 0.0
		side.on_the_road = false
	side.curb = nearer
	var leaves := walks and heading.x * signf(to_the_road) <= -TOWARD
	var a_light_tells_her := _map.street_kind_at(vertical, _map.world_to_tile(_at)) == GameEnums.StreetKind.MAIN
	side.wants = side.wants or (side.stood < HOLDS_SECONDS and not leaves and not a_light_tells_her)
	side.stood = fposmod(side.stood + delta, HOLDS_SECONDS + GOES_SECONDS)

## Adds the crosswalks near her over the streets that run up the screen (`vertical`) or across it, and answers whether she
## is on that road with the right to it, `kept` from before or hers now.
##
## **She has the right to a crosswalk over an ordinary street always**, a light there or not, and over the main road from
## her green (`TrafficSignals.seconds_until_green()` of the arm that crosses it), never with the power out: what drives
## along the main road then owes her its horn alone (the **crowd-traffic** skill).
func _find_the_crossings(vertical: bool, side: AtAStreet, kept: bool) -> bool:
	var street := _map.lattice().streets(vertical)
	var cross := _at.x if vertical else _at.y
	var along := _at.y if vertical else _at.x
	var into := street.into_px(cross)
	if into > street.width_px():
		return false
	var on_the_road := into >= street.sidewalk_px() and into <= street.sidewalk_px() + street.road_px()
	var index := street.index_at_px(cross)
	var low := street.start_px(index) + street.sidewalk_px()
	var is_main := _map.street_kind_at(vertical, _map.world_to_tile(_at)) == GameEnums.StreetKind.MAIN
	var crossing := _map.lattice().cross_streets(vertical)
	var axis := _map.grid().axis(vertical)
	var keeps := false
	for paint in _paints_near(vertical, index, along, NEAR_HER):
		var box := GiveWay.junction_at(crossing.index_at(axis.index_at((paint.x + paint.y) * 0.5)), index, vertical)
		var is_lit := _lights != null and _lights.is_signalled(box)
		var hers_in := 0.0
		if is_main and not (on_the_road and kept):
			hers_in = _lights.seconds_until_green(box, not vertical) if is_lit else INF
		var gap := absf(clampf(along, paint.x, paint.y) - along)
		var is_at_it := gap <= GiveWay.CAR_ZEBRA_WAIT_RADIUS
		keeps = keeps or (on_the_road and is_at_it and hers_in == 0.0)
		# While she walks it she is waited for beside the paint too, the corner she cuts included.
		var ends := Vector2(minf(paint.x, along), maxf(paint.y, along)) if on_the_road and is_at_it else paint
		var steps_out := side.steps_out and is_at_it
		# Where a light decides, it tells her when, and standing there is no wish.
		var wants := steps_out or (side.wants and side.beside and gap <= CURB_PAST_THE_PAINT and not is_lit and not is_main)
		var at := Vector2(low, ends.x) if vertical else Vector2(ends.x, low)
		var size := Vector2(street.road_px(), ends.y - ends.x)
		_near.append(HerCrossing.new(Rect2(at, size if vertical else Vector2(size.y, size.x)), vertical, hers_in, wants, steps_out))
	return on_the_road and (kept or keeps)

## The low and the high end, along the street, of the nearest crosswalk over street `index` within
## `GiveWay.CAR_ZEBRA_WAIT_RADIUS` of `along`, or `Vector2.INF` for none.
func _paint_near(vertical: bool, index: int, along: float) -> Vector2:
	var best := Vector2.INF
	var nearest := INF
	for ends in _paints_near(vertical, index, along, GiveWay.CAR_ZEBRA_WAIT_RADIUS):
		var gap := absf(clampf(along, ends.x, ends.y) - along)
		if gap <= nearest:
			nearest = gap
			best = ends
	return best

## The low and the high end, along the street, of every crosswalk over street `index` within `within` px of `along`.
func _paints_near(vertical: bool, index: int, along: float, within: float) -> Array[Vector2]:
	var axis := _map.grid().axis(vertical)
	var road := _map.lattice().streets(vertical).start_of(index) + _map.lattice().streets(vertical).road_start()
	var found: Array[Vector2] = []
	var tile := axis.index_at(along - within)
	var last := axis.index_at(along + within)
	while tile <= last:
		if not _is_painted(vertical, road, tile):
			tile += 1
			continue
		var first := tile
		while _is_painted(vertical, road, first - 1):
			first -= 1
		while _is_painted(vertical, road, tile):
			tile += 1
		var ends := Vector2(axis.start_of(first), axis.start_of(tile))
		if absf(clampf(along, ends.x, ends.y) - along) <= within:
			found.append(ends)
	return found

func _is_painted(vertical: bool, road: int, along_tile: int) -> bool:
	return _map.is_crossing(Vector2i(road, along_tile) if vertical else Vector2i(along_tile, road))
