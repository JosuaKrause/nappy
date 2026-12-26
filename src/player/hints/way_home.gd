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
## her own door, and only level with that across it; so the walk's change from one lane of a sidewalk to the other turns
## no arrow. Off a street (a junction box, a park) it is the walk's next step. *(The builder's pick, open to the player's
## overturn; the alternative is the next step tile by tile, which turns three or four ways in a second beside a body.)*
## **It is right for as far as she goes before she can answer another arrow**: straight on in her own lane, a tile past
## where the walk turns, there is no road, no barred row and nothing that stops her or the pram (`HerRoom`). An arrow
## goes up only where that holds for a second longer than one that stands, so that she has the time to read it.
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
## The same for an arrow to go up: a second of her walk more (`Tuning.WALK_SPEED`).
const GOES_UP_RIGHT_FOR := 7
## How many tiles past a turn of the walk she comes before she has answered the arrow that turned.
const PAST_A_TURN := 1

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
## step) and the leg, which stays while none of them changes: asked each tick a thought stands, it is worked out once
## a tile.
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
func toward(at: Vector2, heading: Vector2, standing := Vector2i.ZERO) -> Vector2i:
	var reach: DayReach = _reach.call()
	if reach == null:
		return Vector2i.ZERO
	if reach != _over:
		_sweep(reach)
	_is_asked = true
	var tile := _map.world_to_tile(at)
	var asked := [_ground.version(), _sweeps, tile, standing]
	if asked != _asked:
		_asked = asked
		_leg = _leg_from(tile, heading, standing)
	var tiles := GOES_UP_RIGHT_FOR if standing == Vector2i.ZERO else STAYS_RIGHT_FOR
	return _leg.sign() if _leg != Vector2i.ZERO and _is_right(at, tile, tiles) else Vector2i.ZERO

# --------------------------------------------------------------------- the walk ---

## How far she goes one way from `tile` before the walk home turns: a screen step as many times as there are tiles; zero
## on a road, at her door, where there is no walk, and where it has been shut, which then has it swept anew.
func _leg_from(tile: Vector2i, heading: Vector2, standing: Vector2i) -> Vector2i:
	if _map.tile_at(tile) == GameEnums.TileType.ROAD or _way.steps_from(tile) < 0:
		return Vector2i.ZERO
	var walk := _way.walk_from(tile, standing if standing != Vector2i.ZERO else _way.toward(tile, heading))
	if not _ground.is_open(walk):
		_is_due = true
		return Vector2i.ZERO
	return _in_the_large(walk, tile)

## The leg `walk` from `tile` begins with: on a street, along it as far as the tile the walk leaves it by (its last where
## it does not), across it where that is level with `tile`; elsewhere, and from a tile that leaves her no room, the
## walk's first tiles that lie in one line.
func _in_the_large(walk: Array[Vector2i], tile: Vector2i) -> Vector2i:
	if walk.is_empty():
		return Vector2i.ZERO
	var along := _map.street_runs_along(tile)
	if along == Vector2i.ZERO or not _way.reaches(tile):
		var step := walk[0] - tile
		var tiles := 1
		while tiles < walk.size() and walk[tiles] - walk[tiles - 1] == step:
			tiles += 1
		return step * tiles
	var leaves: Vector2i = walk.back()
	for next in walk:
		if _map.street_runs_along(next) != along:
			leaves = next
			break
	var there := leaves - tile
	return there * along if there * along != Vector2i.ZERO else there

## Whether she can and should go on the leg's way from `at`, on `tile`, for `tiles` tiles, or for as many as she comes
## before she answers the arrow that turns where the leg ends.
func _is_right(at: Vector2, tile: Vector2i, tiles: int) -> bool:
	var step := _leg.sign()
	var leg := absi(_leg.x) + absi(_leg.y)
	var lane: Array[Vector2i] = []
	for i in range(1, mini(tiles, leg + PAST_A_TURN) + 1):
		if not _map.is_walkable(tile + step * i):
			# A wall past the turn stops her where she should turn.
			if i > leg:
				break
			return false
		lane.append(tile + step * i)
	if not _ground.is_open(lane):
		return false
	var there := _map.tile_to_world(lane.back() as Vector2i) - at
	return _room.is_clear(at, step, absf(there.x if step.x != 0 else there.y))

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
