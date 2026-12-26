class_name WayHome
extends RefCounted
## **Which way her home lies on foot from where she stands, today, where following it is right**: what the arrow of the
## walk home's thought answers (`HeadHomeWatcher`), as `WayToRoute` is to the wrong-way bubble. The way itself is
## `WayOnFoot`'s, over ground `GroundHome` lays out and keeps up with the day. The HUD's arrow at the screen's edge
## (`HomeArrow`) is the other thing: it points straight at the door over the roofs, and holds no way.
##
## **An arrow says "walk this way", so there is a step only where she can and should** (azure-owl). The walk home keeps to
## the sidewalks, the crosswalks and whatever else is no carriageway, to ground that leaves her room beside what stands
## there, and out of the streets that are shut to her. Where the only way home runs along or across a road away from a
## crosswalk, on the road itself, and right before a body that stands in her lane, there is no step: she sees for herself
## how to get by. *(The orchestrator's pick, open to the player's overturn.)*
##
## **The step is the way home in the large**: on a street, along it toward where the walk home leaves it, a junction or
## her own door, and only level with that across it; so the walk's change from one lane of a sidewalk to the other
## turns no arrow. Off a street (a junction box, a park) it is the walk's next step. *(The builder's pick, open to the
## player's overturn; the alternative is the next step tile by tile, which turns three or four ways in a second beside
## a body.)* **It is right where she can go on that way in her own lane**, as far as she comes before she could answer
## that it has gone or to where the walk turns: no road and no barred row, not even a tile past the turn, where she
## comes before she has turned, and nothing that stops her or the pram (`HerRoom`). An arrow goes up only where the walk's
## next tiles, its turns included, are right for a second longer than that, so that she has the time to read it.
## **Where it may turn sooner or later it turns where being late to turn does no harm**: onto the last
## crosswalk that will do as soon as it lies beside her, off a junction's corner in the row before the last, and before
## the lane at the curb.
##
## **The walk is swept once the day is planned** (`get_ready()`), while she still waits inside her home; on a start
## with no such wait (a developer's) when it is first asked. A sweep looks at the whole city.
##
## **It is swept anew where the walk an answer rests on has been shut**, by a unit that draws as she comes near it or by
## whatever comes to stand on a street's other sidewalk, and where a street that was shut has opened. Whether a walk is
## still open is asked of the day each time anything has come or gone, so **no answer rests on ground that is shut by
## then**. Only a question finds it out, and one is asked while the thought is due or stands, so while she walks: **all of
## that work is taken a share a tick** (`carry_on()`), and there is no step from a place whose walk was shut until it is
## done, about a second at most; where a street has only opened the old walk answers until then.

## How many tiles of a sweep made anew are walked on from in a tick: the share the red arrow's sweep takes
## (`ResistanceDirector.ARROW_SWEEP_TILES_PER_TICK`), a small part of a frame.
const TILES_A_TICK := 1000
## How many tiles straight on a step is right for while an arrow stands: three quarters of a second of her walk, enough
## to answer that it has gone.
const STAYS_RIGHT_FOR := 3
## How many tiles of the walk are right for an arrow to go up: a second of her walk more (`Tuning.WALK_SPEED`).
const GOES_UP_RIGHT_FOR := 7
## How many tiles of the walk are read for where it turns next, past the whole of a street.
const _A_STREET := 20
## How far short of the middle of the tile where the walk turns, in px, the line she walks ends: she is on that tile by
## then, and the pram before her not past it.
const _SHORT_OF_A_TURN := 10.0
## How many tiles further on she is at the most by the time she has answered an arrow that goes up.
const _ANSWERED_WITHIN := 2
## How far from the middle of a tile to that of the last one she is as she comes onto it.
const _AS_SHE_COMES_ON := 0.45
## How near before her or the pram something holds her, in px.
const _HELD_WITHIN := 4.0

const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
## Takes nothing and answers the walk's `DayReach`, or null where the walk has none.
var _reach: Callable
var _room: HerRoom
var _ground: GroundHome
## The reach the walk was swept over, null for none.
var _over: DayReach = null
var _way: WayOnFoot
## Whether the walk is to be swept anew.
var _is_due := false
## Whether a question has been asked since the last tick: with none, nothing is worked on.
var _is_asked := false
## How many sweeps have been finished, what the last leg was for (the day's state, the sweeps, the tile, the standing
## step) and the leg, zero where it is not right, which stays while none of them changes: asked each tick a thought
## stands, it is worked out once a tile.
var _sweeps := 0
var _asked := []
var _leg := Vector2i.ZERO

func _init(map: CityMap, reach: Callable, streets: ShutStreets, room: HerRoom) -> void:
	_map = map
	_reach = reach
	_room = room
	_ground = GroundHome.new(map, streets)
	_way = WayOnFoot.new(map)

## Starts a walk: the last one's is forgotten.
func begin_walk() -> void:
	_way.forget()
	_over = null
	_is_asked = false
	_asked = []

## Takes a share of the work that is owed, if a question was asked since the last tick; once a tick.
func carry_on() -> void:
	if not _is_asked:
		return
	_is_asked = false
	_take_a_share()

## Sweeps the walk now, so that the first question finds it.
func get_ready() -> void:
	var reach: DayReach = _reach.call()
	if reach != null:
		_sweep(reach)

## The screen step from `at`, where she stands, toward her home; zero at her door, wherever walking on that way is not
## right, and while the walk from here has been shut and the sweep that goes round it is under way. Of equally short
## walks it takes the one that starts along `standing`, the step an arrow already points (zero for none), so that an
## arrow does not go back and forth between two that are both true; with none, `WayOnFoot.toward()`'s for `heading`.
## **None goes up for her as she walks (`walks`) that would be gone before she could follow it**: where she goes against
## something that holds her, which her next thought is about, and where a tile further on none is right.
func toward(at: Vector2, heading: Vector2, standing := Vector2i.ZERO, walks := false) -> Vector2i:
	var reach: DayReach = _reach.call()
	if reach == null:
		return Vector2i.ZERO
	if reach != _over:
		_sweep(reach)
	_is_asked = true
	var tile := _map.world_to_tile(at)
	var goes := Vector2i(HerWay.axis_of(heading)) if walks and standing == Vector2i.ZERO else Vector2i.ZERO
	var asked := [_ground.version(), _sweeps, tile, standing, goes]
	if asked != _asked:
		_asked = asked
		_leg = _right_leg_from(tile, heading, standing, GOES_UP_RIGHT_FOR if standing == Vector2i.ZERO else STAYS_RIGHT_FOR)
		if _leg != Vector2i.ZERO and goes != Vector2i.ZERO and not _has_one_as_she_goes_on(tile, goes, heading):
			_leg = Vector2i.ZERO
	var tiles := GOES_UP_RIGHT_FOR if standing == Vector2i.ZERO else STAYS_RIGHT_FOR
	if _leg == Vector2i.ZERO or not _has_room(at, tile, _leg, tiles) \
			or (goes != Vector2i.ZERO and not _room.is_clear(at, goes, _HELD_WITHIN, at)):
		return Vector2i.ZERO
	return _leg.sign()

# --------------------------------------------------------------------- the walk ---

## How far she goes one way from `tile` before the walk home turns, a screen step as many times as there are tiles;
## zero where that is not right: on a road, at her door, where there is no walk, where it has been shut, which then has
## it swept anew, and where her own lane is not open for `tiles` tiles: past a turn too, for more than an arrow that
## stands needs.
func _right_leg_from(tile: Vector2i, heading: Vector2, standing: Vector2i, tiles: int) -> Vector2i:
	if _map.tile_at(tile) == GameEnums.TileType.ROAD or _way.steps_from(tile) <= 0:
		return Vector2i.ZERO
	var first := standing if standing != Vector2i.ZERO else _way.toward(tile, heading)
	var walk := _way.walk_from(tile, _next_step(tile, first))
	if not _ground.is_open(walk):
		_is_due = true
		return Vector2i.ZERO
	var leg := _in_the_large(walk, tile)
	if leg == Vector2i.ZERO or not _is_open_ahead(tile, leg, tiles):
		return Vector2i.ZERO
	return leg if tiles == STAYS_RIGHT_FOR or _is_right_past(tile, leg, tiles) else Vector2i.ZERO

## Whether an arrow that went up on `from` would stand on every tile the way she `goes` that she may come to before she
## has answered it, for as long as it had to be right, pointing one way or another.
func _has_one_as_she_goes_on(from: Vector2i, goes: Vector2i, heading: Vector2) -> bool:
	for i in range(1, _ANSWERED_WITHIN + 1):
		var tile := from + goes * i
		if not _map.is_walkable(tile) or _way.steps_from(tile) == 0:
			return true
		var leg := _right_leg_from(tile, heading, _leg.sign(), GOES_UP_RIGHT_FOR - i)
		if leg == Vector2i.ZERO or not _has_room_coming_from(tile - goes, tile, leg, GOES_UP_RIGHT_FOR - i):
			return false
	return true

## The next step of the walk home from `tile`: of those on a shortest one the step onto a crosswalk that lies beside it
## where none further on will do, else the one she can be late to answer with the least harm (`_harm_of()`), `first`
## where that is level. Zero at her door.
func _next_step(tile: Vector2i, first: Vector2i) -> Vector2i:
	if _way.steps_from(tile) <= 0:
		return Vector2i.ZERO
	var step := _way.walk_from(tile, first, 1)[0] - tile
	if _map.is_crossing(tile) or not _way.reaches(tile):
		return step
	var least := _harm_of(tile, step)
	for other in _STEPS:
		if not _is_nearer(tile + other, tile):
			continue
		if _map.is_crossing(tile + other) and not _is_as_near_past_it(tile, step, other):
			return other
		if _harm_of(tile, other) < least:
			step = other
			least = _harm_of(tile, other)
	return step

## Whether the walk along `step` from `tile` is as short past the crosswalk that lies beside it to the side of
## `across`, so that a later one leads home too: an arrow along the street does not turn at each it passes.
func _is_as_near_past_it(tile: Vector2i, step: Vector2i, across: Vector2i) -> bool:
	var at := tile
	while _map.is_crossing(at + across):
		if step == across or not _is_nearer(at + step, at):
			return false
		at += step
	return true

## What comes of answering the next arrow a tile late after `step` from `tile`: 2 where the walk turns on the tile it
## leads to, past which she is off it, 1 where a road or a crosswalk lies behind that tile, else 0.
func _harm_of(tile: Vector2i, step: Vector2i) -> int:
	if _map.is_crossing(tile + step) or _way.steps_from(tile + step) == 0:
		return 0
	if not _is_nearer(tile + step * 2, tile + step):
		return 2
	return 1 if _map.is_carriageway(tile + step * 2) else 0

func _is_nearer(tile: Vector2i, than: Vector2i) -> bool:
	return _way.reaches(tile) and _way.steps_from(tile) < _way.steps_from(than)

## Whether the walk goes on being right after `leg` from `tile`, each turn of it taken where it comes, until `tiles` tiles
## are walked or she is home.
func _is_right_past(tile: Vector2i, leg: Vector2i, tiles: int) -> bool:
	var at := tile
	var next := leg
	var left := tiles - _tiles_in(leg)
	while left > 0:
		at += next
		var before := at - next.sign()
		if _way.steps_from(at) <= 0:
			return _way.reaches(at)
		var walk := _way.walk_from(at, _next_step(at, next.sign()), _A_STREET)
		next = _in_the_large(walk, at)
		if next == Vector2i.ZERO or not _is_open_ahead(at, next, left) or not _has_room_coming_from(before, at, next, left):
			return false
		left -= _tiles_in(next)
	return true

## The leg `walk` from `tile` begins with: on a street, along it as far as the tile the walk leaves it by (its last where
## it does not), across it where that is level with `tile`; elsewhere, and from a tile that leaves her no room, on for as
## long as the walk's next step is the same, `GOES_UP_RIGHT_FOR` tiles at the most, past which nobody asks.
func _in_the_large(walk: Array[Vector2i], tile: Vector2i) -> Vector2i:
	if walk.is_empty():
		return Vector2i.ZERO
	var along := _street_along(tile)
	if along == Vector2i.ZERO or not _way.reaches(tile):
		var step := walk[0] - tile
		var tiles := 1
		while tiles < mini(walk.size(), GOES_UP_RIGHT_FOR) and _next_step(tile + step * tiles, step) == step:
			tiles += 1
		return step * tiles
	var leaves: Vector2i = walk.back()
	for next in walk:
		if _street_along(next) != along:
			leaves = next
			break
	var there := leaves - tile
	return there * along if there * along != Vector2i.ZERO else there

## The way the street `tile` is on runs; zero off one, on calm ground a street was given up for too.
func _street_along(tile: Vector2i) -> Vector2i:
	return _map.street_runs_along(tile) if _map.is_street(tile) else Vector2i.ZERO

## Whether her own lane is open from `tile` along `leg`, for `tiles` tiles or to where it ends, with no road right behind
## the turn.
func _is_open_ahead(tile: Vector2i, leg: Vector2i, tiles: int) -> bool:
	var step := leg.sign()
	var lane: Array[Vector2i] = []
	for i in range(1, mini(tiles, _tiles_in(leg)) + 1):
		if not _map.is_walkable(tile + step * i):
			return false
		lane.append(tile + step * i)
	var past := tile + leg + step
	if tiles > lane.size() and (_map.tile_at(past) == GameEnums.TileType.ROAD or _ground.is_barred(past)):
		return false
	return _ground.is_open(lane)

## Whether nothing solid stops her or the pram from `at`, on `tile`, as far along `leg`, or only what she steps clear of
## in the middle of her lane.
func _has_room(at: Vector2, tile: Vector2i, leg: Vector2i, tiles: int) -> bool:
	var step := leg.sign()
	var until := mini(tiles, _tiles_in(leg))
	var there := _map.tile_to_world(tile + step * until) - at
	var px := absf(there.x if step.x != 0 else there.y)
	var in_the_middle := at + (there - Vector2(step) * there.dot(step))
	return _room.is_clear(at, step, px if until < _tiles_in(leg) else maxf(px - _SHORT_OF_A_TURN, 0.0), in_the_middle)

## Whether there is room along `leg` from `tile` wherever she turns on it as she comes from the tile `before`: as she
## comes onto it, and at its middle.
func _has_room_coming_from(before: Vector2i, tile: Vector2i, leg: Vector2i, tiles: int) -> bool:
	var middle := _map.tile_to_world(tile)
	return _has_room(middle, tile, leg, tiles) \
			and _has_room(middle.lerp(_map.tile_to_world(before), _AS_SHE_COMES_ON), tile, leg, tiles)

static func _tiles_in(leg: Vector2i) -> int:
	return absi(leg.x) + absi(leg.y)

# -------------------------------------------------------------------- the sweep ---

## Sweeps the walk over `reach` at once.
func _sweep(reach: DayReach) -> void:
	_over = reach
	_ground.begin(reach)
	_is_due = true
	while _is_due or _way.is_being_led_anew():
		_take_a_share()

## Does the next piece of what is owed: the sweep under way, the ground that is behind, the sweep that is due, and with
## none of those a look at the streets that were shut.
func _take_a_share() -> void:
	if _way.is_being_led_anew():
		if _way.carry_on(TILES_A_TICK):
			_sweeps += 1
	elif _ground.is_behind():
		_ground.catch_up()
	elif _is_due:
		_is_due = false
		_way.begin_leading_to(_map.rect_tiles(_map.home_tile_rect()), _ground.laid_out())
	elif _ground.look_again():
		_is_due = true
