class_name CrosswalkWish
extends RefCounted
## **Whether somebody on foot plainly wants to cross a street at its crosswalk**, worked out once a tick from where she
## stands and how she walks (`follow()`) and asked by everything that gives way there, the crowd's cars and the events'
## alike, as ground she may go over (`crossings()`). What it means to a car is `WayPastHer`'s, asked of the car's own way.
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
## **At the curb of a main road her light tells her when to walk**, so standing there is no wish, whatever the seconds: only
## walking to the road and being on it are. The right to that crosswalk is
## hers from her green, and at once against a car that turns onto it (`HerCrossing.seconds_until_hers()`).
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

## How far past the end of the paint the ground she comes to next is hers, in px: a third of a second of her run, so that a
## car has as long to stop for a corner she cuts at whatever pace she goes. Standing there she is not at the crosswalk
## (`GiveWay.CAR_ZEBRA_WAIT_RADIUS`).
const CUTS_THE_CORNER_BY := Tuning.RUN_SPEED / 3.0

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
	## The crosswalks along this street within reach of `paints_of`, the street's index and her tile along it: looked for
	## again only once she is on another tile.
	var paints: Array[Vector2] = []
	var paints_of := Vector2i(-1, -1)

## How far along a street a crosswalk is looked for as ground she may get to, in px: further than she runs while the
## fastest car comes to a stand.
const NEAR_HER := Tuning.CAR_ZEBRA_SIGHT

## How far off a street's sidewalk she counts as coming to its crosswalks, in px: as far as she runs while the fastest car
## comes to a stand. **She comes along the other street's sidewalk at a corner**, and is on this one's a third of a second
## before its curb at a run, sooner than a car can stop.
const COMES_TO_IT := Tuning.RUN_SPEED * (WayPastHer.NOTICES_WITHIN + Tuning.CAR_SPEED.y / Tuning.CAR_BRAKE)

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
	_kept_up = _find_the_crossings(true, _up, velocity.y, _kept_up)
	_kept_across = _find_the_crossings(false, _across, velocity.x, _kept_across)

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

func _look(vertical: bool, side: AtAStreet, delta: float, velocity: Vector2) -> void:
	side.wants = false
	side.steps_out = false
	side.beside = false
	var street := _map.lattice().streets(vertical)
	var cross := _at.x if vertical else _at.y
	var along := _at.y if vertical else _at.x
	var into := street.into_px(cross)
	var paint := _paint_near(vertical, side, street.index_at_px(cross), along) if into <= street.width_px() else Vector2.INF
	if paint == Vector2.INF:
		side.stood = 0.0
		side.curb = 0
		side.on_the_road = false
		return
	var to_the_paint := clampf(along, paint.x, paint.y) - along
	side.beside = absf(to_the_paint) <= CURB_PAST_THE_PAINT
	var low := street.sidewalk_px()
	var high := low + street.road_px()
	if into > low and into < high:
		side.on_the_road = true
		side.wants = true
		side.steps_out = true
		return
	var nearer := -1 if into <= low else 1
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
## is on that road with the right to it, `kept` from before or hers now. She `goes_along` the street at so many px/s.
##
## **She has the right to a crosswalk over an ordinary street always**, a light there or not, and over the main road from
## her green (`TrafficSignals.seconds_until_green()` of the arm that crosses it), never with the power out: what drives
## along the main road then owes her its horn alone (the **crowd-traffic** skill).
func _find_the_crossings(vertical: bool, side: AtAStreet, goes_along: float, kept: bool) -> bool:
	var street := _map.lattice().streets(vertical)
	var cross := _at.x if vertical else _at.y
	var along := _at.y if vertical else _at.x
	var index := street.index_at_px(cross)
	var into := street.into_px(cross)
	if into - street.width_px() > COMES_TO_IT:
		# Beside a block, and no nearer to the street on this side of it: the next one's.
		index += 1
		into = cross - street.start_px(index)
		if into < -COMES_TO_IT:
			return false
	var on_the_road := into > street.sidewalk_px() and into < street.sidewalk_px() + street.road_px()
	var low := street.start_px(index) + street.sidewalk_px()
	var is_main := _map.street_kind_at(vertical, _map.world_to_tile(Vector2(low, along) if vertical else Vector2(along, low))) \
			== GameEnums.StreetKind.MAIN
	var crossing := _map.lattice().cross_streets(vertical)
	var axis := _map.grid().axis(vertical)
	var keeps := false
	for paint in _paints_along(vertical, side, index, along):
		var gap := absf(clampf(along, paint.x, paint.y) - along)
		if gap > NEAR_HER:
			continue
		var box := GiveWay.junction_at(crossing.index_at(axis.index_at((paint.x + paint.y) * 0.5)), index, vertical)
		var is_lit := _lights != null and _lights.is_signalled(box)
		var hers_in := 0.0
		if is_main and not (on_the_road and kept):
			hers_in = _lights.seconds_until_green(box, not vertical) if is_lit else INF
		var is_at_it := gap <= GiveWay.CAR_ZEBRA_WAIT_RADIUS
		keeps = keeps or (on_the_road and is_at_it and hers_in == 0.0)
		# While she walks it she is waited for beside the paint too, the corner she cuts included, as far as she is and
		# comes to next: a car's side beside her is in her way before she is level with it.
		# So is somebody who walks to the road at the paint and will leave it: a car has no time to spare for her step.
		var ends := paint
		var steps_out := side.steps_out and is_at_it
		if (on_the_road and is_at_it) or (steps_out and gap == 0.0):
			var next := clampf(along + goes_along * VehicleTouch.SEES_HER_COME, paint.x - CUTS_THE_CORNER_BY,
					paint.y + CUTS_THE_CORNER_BY)
			ends = Vector2(minf(paint.x, minf(along, next)), maxf(paint.y, maxf(along, next)))
		# Where a light decides, it tells her when, and standing there is no wish.
		var wants := steps_out or (side.wants and side.beside and gap <= CURB_PAST_THE_PAINT and not is_lit and not is_main)
		var over := Vector2(low, low + street.road_px())
		_near.append(HerCrossing.new(_road_between(vertical, over, paint), _road_between(vertical, over, ends), vertical, hers_in, wants,
				steps_out))
	return on_the_road and (kept or keeps)

## The ground between two lines across a street and two along it, the one from `over.x` to `over.y`, the other from
## `along.x` to `along.y`.
static func _road_between(vertical: bool, over: Vector2, along: Vector2) -> Rect2:
	var at := Vector2(over.x, along.x)
	var size := Vector2(over.y - over.x, along.y - along.x)
	return Rect2(at, size) if vertical else Rect2(Vector2(at.y, at.x), Vector2(size.y, size.x))

## The low and the high end, along the street, of the nearest crosswalk over street `index` within
## `GiveWay.CAR_ZEBRA_WAIT_RADIUS` of `along`, or `Vector2.INF` for none.
func _paint_near(vertical: bool, side: AtAStreet, index: int, along: float) -> Vector2:
	var best := Vector2.INF
	var nearest := GiveWay.CAR_ZEBRA_WAIT_RADIUS
	for ends in _paints_along(vertical, side, index, along):
		var gap := absf(clampf(along, ends.x, ends.y) - along)
		if gap <= nearest:
			nearest = gap
			best = ends
	return best

## The low and the high end, along the street, of every crosswalk over street `index` within `NEAR_HER` of `along`, and of
## one a tile further off at the most.
func _paints_along(vertical: bool, side: AtAStreet, index: int, along: float) -> Array[Vector2]:
	var here := Vector2i(index, _map.grid().axis(vertical).index_at(along))
	if side.paints_of != here:
		side.paints_of = here
		side.paints = _paints_from(vertical, index, here.y)
	return side.paints

## The same looked for from anywhere on the tile `here` along the street.
func _paints_from(vertical: bool, index: int, here: int) -> Array[Vector2]:
	var axis := _map.grid().axis(vertical)
	var road := _map.lattice().streets(vertical).start_of(index) + _map.lattice().streets(vertical).road_start()
	var found: Array[Vector2] = []
	var tile := axis.index_at(axis.start_of(here) - NEAR_HER)
	var last := axis.index_at(axis.start_of(here + 1) + NEAR_HER)
	while tile <= last:
		if not _is_painted(vertical, road, tile):
			tile += 1
			continue
		var first := tile
		while _is_painted(vertical, road, first - 1):
			first -= 1
		while _is_painted(vertical, road, tile):
			tile += 1
		found.append(Vector2(axis.start_of(first), axis.start_of(tile)))
	return found

func _is_painted(vertical: bool, road: int, along_tile: int) -> bool:
	return _map.is_crossing(Vector2i(road, along_tile) if vertical else Vector2i(along_tile, road))
