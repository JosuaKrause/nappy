class_name WayHome
extends RefCounted
## **Which way her home lies on foot from a tile, today**, which the arrow of the walk home's thought answers
## (`HeadHomeWatcher`), as `WayToRoute` is to the wrong-way bubble. The way itself is `WayOnFoot`'s, led to the notch
## of her front door; the ground that is shut is the day's own answer (`DayReach.shut()`: closures, soft seals and
## every planned body that blocks the way), the one the resistance's places are asked against, and across a street that is
## shut to her (`ShutStreets`: both its sidewalks are blocked, though a way between may be open on the road), the whole
## width where what shuts it stands. So no arrow leads into a house or down a street the day has shut, and the thought
## that turns her back at a barrier never follows one that sent her to it. The HUD's arrow at the screen's edge (`HomeArrow`) is the other thing: it points
## straight at the door over the roofs, and holds no way.
##
## **The step is the way home in the large**: on a street, along it toward where the walk home leaves it, a junction or
## her own door, and only level with that across it; so a body on a sidewalk that the walk goes round, which she sees for
## herself, turns no arrow, and a street shut across its whole width does. Off a street (a junction box, a park) it is
## the walk's next step. *(The builder's pick, open to the player's overturn; the alternative is the next step
## tile by tile, which turns three or four ways in a second beside a body.)*
##
## **The field is swept once the day is planned** (`get_ready()`), while she still waits inside her home, or on a start
## with no such wait when it is first asked, never on the tick the baby falls asleep: a sweep looks at the whole city.
## The walk's units shut more ground as she comes near them (`DayReach.shut_more()`), and the field is swept again only
## where the walk it answers with is shut by one: ground is only ever shut more, which makes no other walk shorter.

var _map: CityMap
## Takes nothing and answers the walk's `DayReach`, or null where the walk has none.
var _reach: Callable
var _streets: ShutStreets
var _on_foot: WayOnFoot
## The reach the field was swept over, and how often it had been shut more by then.
var _swept_over: DayReach = null
var _swept_at := 0
## Whether each street asked about is shut to her today, by its key: what shuts one is written at dawn and stands all
## day (`ShutStreets`), so a street is asked once a walk.
var _shut_streets := {}
## What the last answer was for (the reach, how often it had been shut more, the tile, the standing step) and the
## answer, which stays while none of them changes: asked each tick a thought stands, it is worked out once a tile.
var _asked := []
var _answer := Vector2i.ZERO

func _init(map: CityMap, reach: Callable, streets: ShutStreets) -> void:
	_map = map
	_streets = streets
	_reach = reach
	_on_foot = WayOnFoot.new(map)

## Starts a walk: the last one's field is forgotten.
func begin_walk() -> void:
	_on_foot.forget()
	_swept_over = null
	_shut_streets = {}
	_asked = []

## Sweeps the field now, so that the walk's first question finds it.
func get_ready() -> void:
	var reach: DayReach = _reach.call()
	if reach != null:
		_sweep(reach)

## The screen step from `tile` toward her home; zero at her door and where no walk home exists. Of equally short walks
## it takes the one that starts along `standing`, the step an arrow already points (zero for none), so that an arrow
## does not go back and forth between two that are both true; with none, `WayOnFoot.toward()`'s for `heading`.
func toward(tile: Vector2i, heading: Vector2, standing := Vector2i.ZERO) -> Vector2i:
	var reach: DayReach = _reach.call()
	if reach == null:
		return Vector2i.ZERO
	var asked := [reach, reach.times_shut_more(), tile, standing]
	if asked == _asked:
		return _answer
	if reach != _swept_over:
		_sweep(reach)
	var walk := _walk_from(tile, heading, standing)
	if reach.times_shut_more() != _swept_at and walk.any(reach.is_shut):
		_sweep(reach)
		walk = _walk_from(tile, heading, standing)
	_asked = asked
	_answer = _in_the_large(walk, tile)
	return _answer

func _walk_from(tile: Vector2i, heading: Vector2, standing: Vector2i) -> Array[Vector2i]:
	return _on_foot.walk_from(tile, standing if standing != Vector2i.ZERO else _on_foot.toward(tile, heading))

## The one screen step that `walk` from `tile` comes to: on a street, along it toward the tile the walk leaves it by
## (its last where it does not), across it where that is level with `tile`; elsewhere the walk's first.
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
	var ahead := there * along
	return ahead.sign() if ahead != Vector2i.ZERO else there.sign()

func _sweep(reach: DayReach) -> void:
	_swept_over = reach
	_swept_at = reach.times_shut_more()
	_on_foot.lead_to(_map.rect_tiles(_map.home_tile_rect()), _shut_to_her(reach.shut()))

## `shut` with every row across a street that holds a tile of it, where that street is shut to her.
func _shut_to_her(shut: Dictionary) -> Dictionary:
	var rows := {}
	for tile: Vector2i in shut:
		var along := _map.street_runs_along(tile)
		if along == Vector2i.ZERO:
			continue
		var street := _map.street_network().segment_containing(tile)
		if street == null:
			continue
		var key := street.key()
		if not _shut_streets.has(key):
			_shut_streets[key] = _streets.is_shut(tile)
		if _shut_streets[key]:
			var ground := street.tile_rect()
			var row := Rect2i(tile.x, ground.position.y, 1, ground.size.y) if along == Vector2i.RIGHT \
					else Rect2i(ground.position.x, tile.y, ground.size.x, 1)
			rows[row] = true
	for row: Rect2i in rows:
		for tile in _map.rect_tiles(row):
			shut[tile] = true
	return shut
