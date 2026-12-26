class_name WayHome
extends RefCounted
## **Which way her home lies on foot from a tile, today**, which the arrow of the walk home's thought answers
## (`HeadHomeWatcher`), as `WayToRoute` is to the wrong-way bubble. The way itself is `WayOnFoot`'s, over ground
## `GroundHome` lays out and keeps up with the day. The HUD's arrow at the screen's edge (`HomeArrow`) is the other
## thing: it points straight at the door over the roofs, and holds no way.
##
## **Wherever she can walk home from there is a step, and it keeps out of the streets that are shut to her** (inbox
## #2871, the player: "put a home symbol and an arrow"). There are three grounds she can stand on, and a walk for each:
##
## - **Ground home is walked to from round every barrier**: that walk, which never crosses a row where the turn-back
##   thought would send her back (`ShutStreets.barred_rows()`).
## - **Ground behind barriers**, where every way out is a street that is shut to her with its road open, which is how
##   she came in: the shortest walk out of it, along the road beside the barrier, and the first walk from there.
## - **Ground inside what a body or a catch shuts, on which nothing stands**: the shortest walk off it, and one of the
##   two from there.
##
## Anywhere else no way home exists, and there is no step.
##
## **The step is the way home in the large**: on a street, along it toward where the walk home leaves it, a junction or
## her own door, and only level with that across it; so a body on a sidewalk that the walk goes round, which she sees for
## herself, turns no arrow, and a street shut across its whole width does. **A barrier she has to pass by the road does
## too**: while it stands ahead of her in her own lane the step is across, toward the lane the walk passes it in, so
## that she who follows the arrow is never led against it. Off a street (a junction box, a park) it is
## the walk's next step. *(The builder's pick, open to the player's overturn; the alternative is the next step
## tile by tile, which turns three or four ways in a second beside a body.)*
##
## **The walks are swept once the day is planned** (`get_ready()`), while she still waits inside her home; on a start
## with no such wait (a developer's) when it is first asked. A sweep looks at the whole city.
##
## **They are swept anew where the walk an answer rests on has been shut**, by a unit that draws as she comes near it or by
## whatever comes to stand on a street's other sidewalk, and where a street that was shut has opened. Whether a walk is
## still open is asked of the day each time anything has come or gone, so **no answer rests on ground that is shut by
## then**. Only a question finds it out, and one is asked while the thought is due or stands, so while she walks: **all of
## that work is taken a share a tick** (`carry_on()`), and there is no step from a place whose walk was shut until it is
## done, a fraction of a second; where a street has only opened the old walk answers until then.

## How many tiles of a sweep made anew are walked on from in a tick: the share the red arrow's sweep takes
## (`ResistanceDirector.ARROW_SWEEP_TILES_PER_TICK`), a small part of a frame.
const TILES_A_TICK := 1000
## How many barred rows are looked along in a tick for where the ground behind the barriers opens.
const _ROWS_A_TICK := 40
## How many tiles the walk off a body's ground looks at: more than the widest body's ground holds.
const _MOST_OFF_A_BODY := 150
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
## Takes nothing and answers the walk's `DayReach`, or null where the walk has none.
var _reach: Callable
var _streets: ShutStreets
var _ground: GroundHome
## The reach the walks were swept over, null for none.
var _over: DayReach = null
## The walk home round every barrier, and the walk from behind the barriers to a barred row beside its ground.
var _round: WayOnFoot
var _out: WayOnFoot
## Whether the first is to be swept anew, whether a question waits for the second, and whether the second belongs to the
## first as it is.
var _is_due := false
var _is_out_due := false
var _has_out := false
## What the sweep of the second is begun from: the barred rows still to be looked along (null before the first look), the
## tiles found so far, and its ground.
var _is_finding_openings := false
var _rows_left: Array[Rect2i] = []
var _openings: Array[Vector2i] = []
var _behind := PackedInt32Array()
## Whether a question has been asked since the last tick: with none, nothing is worked on.
var _is_asked := false
## How many sweeps have been finished, what the last answer was for (the day's state, the sweeps, the tile, the standing
## step) and the answer, which stays while none of them changes: asked each tick a thought stands, it is worked out once
## a tile.
var _sweeps := 0
var _asked := []
var _answer := Vector2i.ZERO

func _init(map: CityMap, reach: Callable, streets: ShutStreets) -> void:
	_map = map
	_streets = streets
	_reach = reach
	_ground = GroundHome.new(map, streets)
	_round = WayOnFoot.new(map)
	_out = WayOnFoot.new(map)

## Starts a walk: the last one's walks are forgotten.
func begin_walk() -> void:
	_round.forget()
	_out.forget()
	_over = null
	_is_asked = false
	_asked = []

## Takes a share of the work that is owed, if a question was asked since the last tick; once a tick.
func carry_on() -> void:
	if not _is_asked:
		return
	_is_asked = false
	_take_a_share()

## Sweeps both walks now, so that the walk's first question finds them.
func get_ready() -> void:
	var reach: DayReach = _reach.call()
	if reach != null:
		_sweep(reach)

## The screen step from `tile` toward her home; zero at her door, where no walk home exists and while the walk from
## here has been shut and the sweep that goes round it is under way. Of equally short walks it takes the one that
## starts along `standing`, the step an arrow already points (zero for none), so that an arrow does not go back and
## forth between two that are both true; with none, `WayOnFoot.toward()`'s for `heading`.
func toward(tile: Vector2i, heading: Vector2, standing := Vector2i.ZERO) -> Vector2i:
	var reach: DayReach = _reach.call()
	if reach == null:
		return Vector2i.ZERO
	if reach != _over:
		_sweep(reach)
	_is_asked = true
	var asked := [_ground.version(), _sweeps, tile, standing]
	if asked != _asked:
		_asked = asked
		_answer = _in_the_large(_walk_from(tile, heading, standing), tile)
	return _answer

# --------------------------------------------------------------------- the walk ---

## The walk home from `tile`, tile by tile; empty at her door, where there is none, and where it has been shut, which
## then has it swept anew.
func _walk_from(tile: Vector2i, heading: Vector2, standing: Vector2i) -> Array[Vector2i]:
	if _round.steps_from(tile) >= 0:
		return _still_open(_on(_round, tile, heading, standing), true)
	if not _has_out:
		_is_out_due = true
		return []
	if _out.steps_from(tile) < 0:
		return _walk_off_a_body(tile, heading, standing)
	var out := _on(_out, tile, heading, standing)
	var opening: Vector2i = tile if out.is_empty() else out.back()
	return _joined(_still_open(out, false), _still_open(_on(_round, opening, heading, standing), true),
			not out.is_empty())

func _on(way: WayOnFoot, tile: Vector2i, heading: Vector2, standing: Vector2i) -> Array[Vector2i]:
	return way.walk_from(tile, standing if standing != Vector2i.ZERO else way.toward(tile, heading))

## `walk` where the day leaves it open, the barriers' rows shut to it where `keeps_out`; else none, and a sweep is due.
func _still_open(walk: Array[Vector2i], keeps_out: bool) -> Array[Vector2i]:
	if _ground.is_open(walk, keeps_out):
		return walk
	_is_due = true
	return []

## `first` and `then` as one walk; none where a part of it is missing.
func _joined(first: Array[Vector2i], then: Array[Vector2i], has_first: bool) -> Array[Vector2i]:
	if then.is_empty() or (has_first and first.is_empty()):
		return []
	return first + then

## The walk from `tile`, which lies on ground a body or a catch shuts, over what nothing stands on to the nearest ground
## with a walk home, and that walk; none from any other tile.
func _walk_off_a_body(tile: Vector2i, heading: Vector2, standing: Vector2i) -> Array[Vector2i]:
	if not _ground.is_shut(tile):
		return []
	var came_from := {tile: tile}
	var queue: Array[Vector2i] = [tile]
	var on_foot := Mover.on_foot()
	var head := 0
	while head < queue.size() and head < _MOST_OFF_A_BODY:
		var here := queue[head]
		head += 1
		if _round.steps_from(here) >= 0 or _out.steps_from(here) >= 0:
			var off: Array[Vector2i] = []
			var at := here
			while at != tile:
				off.append(at)
				at = came_from[at]
			off.reverse()
			return _joined(off, _walk_from(here, heading, standing), true)
		for step in _STEPS:
			if not came_from.has(here + step) and _map.passable(here + step, on_foot):
				came_from[here + step] = here
				queue.append(here + step)
	return []

## The one screen step that `walk` from `tile` comes to: on a street, along it toward the tile the walk leaves it by
## (its last where it does not), across it where that is level with `tile` or a barrier stands in her lane before it;
## elsewhere the walk's first.
func _in_the_large(walk: Array[Vector2i], tile: Vector2i) -> Vector2i:
	if walk.is_empty():
		return Vector2i.ZERO
	var along := _map.street_runs_along(tile)
	if along == Vector2i.ZERO:
		return walk[0] - tile
	var leaves: Vector2i = walk.back()
	for next in walk:
		if _map.street_runs_along(next) != along:
			leaves = next
			break
	var there := leaves - tile
	var ahead := (there * along).sign()
	if ahead == Vector2i.ZERO:
		return there.sign()
	var aside := _past_a_barrier(walk, tile, ahead, absi((there * along).x + (there * along).y))
	return aside if aside != Vector2i.ZERO else ahead

## The step across the street toward the lane `walk` passes a barrier in, where one stands in the lane of `tile` within
## `length` tiles along `ahead`; zero for none.
func _past_a_barrier(walk: Array[Vector2i], tile: Vector2i, ahead: Vector2i, length: int) -> Vector2i:
	var rows := _streets.barred_rows(tile)
	if rows.is_empty():
		return Vector2i.ZERO
	for i in range(1, length + 1):
		var lane := tile + ahead * i
		if not _ground.is_shut(lane):
			continue
		for row in rows:
			if not row.has_point(lane):
				continue
			for at in walk:
				if row.has_point(at):
					return (at - lane).sign()
	return Vector2i.ZERO

# ------------------------------------------------------------------- the sweeps ---

## Sweeps both walks over `reach` at once.
func _sweep(reach: DayReach) -> void:
	_over = reach
	_ground.begin(reach)
	_is_due = true
	_is_out_due = true
	_has_out = false
	while _is_due or _is_out_due or _round.is_being_led_anew() or _out.is_being_led_anew():
		_take_a_share()

## Does the next piece of what is owed: the sweep under way, the ground that is behind, the sweep that is due, and with
## none of those a look at the streets that were shut.
func _take_a_share() -> void:
	if _round.is_being_led_anew():
		if _round.carry_on(TILES_A_TICK):
			_sweeps += 1
			_has_out = false
			_out.forget()
	elif _out.is_being_led_anew():
		if _out.carry_on(TILES_A_TICK):
			_sweeps += 1
			_has_out = true
	elif _ground.is_behind():
		_ground.catch_up()
	elif _is_due:
		_is_due = false
		_is_finding_openings = false
		_round.begin_leading_to(_map.rect_tiles(_map.home_tile_rect()), _ground.round_the_barriers())
	elif _is_out_due:
		_find_the_openings()
	elif _ground.look_again():
		_is_due = true

## Looks along a share of the barred rows for the tiles beside ground with a walk home, and begins the sweep of the way
## out from them once every row is looked along. That ground's own tiles beside them are shut to it, so that it runs
## over the ground behind the barriers alone.
func _find_the_openings() -> void:
	if not _is_finding_openings:
		_is_finding_openings = true
		_rows_left = _ground.rows()
		_openings = []
		_behind = _ground.over_what_is_open().duplicate()
		return
	var width := _map.size_in_tiles().x
	for i in mini(_ROWS_A_TICK, _rows_left.size()):
		var row: Rect2i = _rows_left.pop_back()
		var along := Vector2i.RIGHT if row.size.x == 1 else Vector2i.DOWN
		for tile in _map.rect_tiles(row):
			if _ground.is_shut(tile):
				continue
			for beside: Vector2i in [tile - along, tile + along]:
				if _round.reaches(beside):
					_openings.append(tile)
					_behind[beside.y * width + beside.x] = WalkField.BLOCKED
	if _rows_left.is_empty():
		_is_finding_openings = false
		_is_out_due = false
		_out.begin_leading_to(_openings, _behind)
