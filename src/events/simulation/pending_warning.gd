class_name PendingWarning
extends RefCounted
## A warning that is up before the thing it warns about exists: the screen-edge badge for a row
## that arrives from off screen, pointing at the place it will come from, with nothing in the world
## yet. *(PLAYTEST-145: "the warning appears by itself with a reasonable position and when the time
## is right the object is spawned in at that location just offscreen.")*
##
## **The badge is up alone for at most a second, then the thing is placed just out of sight where
## it points, and comes into view at once.** *(calm-kestrel, inbox #559: "it should *always* show
## the warning for x seconds (never longer than 2s) without placing anything then place the object
## immediately off screen so it will immediately start coming on the screen turning off the warning.
## the warnings right now are way too long and they jump around wildly"; busy-quail, inbox #569:
## "1s warning should be enough -- there is enough screen space to cross -- let's apply that to the
## others as well".)* How long is the row's own `EventDef.warned_for()`, never more than
## `Tuning.WARNING_ALONE_MAX`. Then the place the row's own ground gives for her where she is now
## (`_where`) is asked once more and the thing is created there (`_arrive`): just off screen, all of
## it outside the camera's whole view (`SpawnSiting.just_out_of_sight()`), so nothing of it is drawn
## on the frame it exists and it comes into view as soon as it moves, and the screen-edge badge goes
## off as it comes into sight.
##
## **A pursuer sent down her heading keeps the sidewalk its badge chose** (`kept_down_her_heading()`): the line down
## her heading is held from the badge on, and only how far along it the thing is created is found when the time is
## up, so turning away moves it nowhere else and the badge does not come down with nothing after it.
##
## **The badge holds still.** Its place is fixed against her when the warning goes up and moves only
## with her own walking (`_offset`): it is never re-planned while it is up, so it neither jumps
## between pieces of ground nor slides along a road as she walks.
##
## **Where its ground has no place for it when its time is up, it is withdrawn** (`was_withdrawn()`): the
## badge goes down and nothing comes. A second is the most it may be up alone, so it does not wait
## for ground the way a longer warning could.
##
## Each kind of place below answers "its ground" differently: a cyclist on a sidewalk
## (`down_her_line()`), a pursuer sent down her heading on anything walkable (`kept_down_her_heading()`),
## the fire engine on the road on its way to the fire (`on_its_route()`), the day-13 column and a
## convoy the director sends in their lane of the road (`in_its_lane()`); a pursuer sent at her from
## out of her sight — a task's trap, the torn poster's man on foot — is placed by a `SpawnSiting`
## search (`WarningBoard.send_from_out_of_sight()`).
## The owner of the warning (`EventManager`) decides what "arrive" does; this class holds the place,
## and its clock is the one every warning runs on (`Warning`), read against the time it has been up.

## The row the badge draws: its silhouette, its colour, and how fast it will close.
var _def: EventDef
## Where the badge points, in world px: her, plus `_offset`. Moves only with her.
var _place := Vector2.INF
## Where the badge points from her, fixed when the warning goes up (`put_up()`).
var _offset := Vector2.INF
## How long the warning has been up, in seconds: the clock `_clock` is read against.
var _shown := 0.0
## The badge's clock, `EventDef.warned_for()` long from the moment it is made.
var _clock := Warning.new()
## Whether it came to nothing: when its time was up its ground had no place for the thing, or the
## thing could not be created there, so the badge went down with nothing in the world.
var _withdrawn := false
## `func(her: Vector2) -> Vector2`: where the thing would be created for her standing at `her` —
## on its own ground, just out of sight — or `Vector2.INF` where there is none.
var _where: Callable
## `func(place: Vector2, her: Vector2) -> bool`: creates the thing at `place`; false when it
## cannot be created there, which withdraws the warning.
var _arrive: Callable
## Called once if the warning is withdrawn, so the caller that put it up can ask again — the fire
## engine's summons, which would otherwise never come. Empty for a caller with nothing to retry.
var _retry := Callable()
## Whether the cyclist this warns of is the pelican, rolled as the warning went up
## (`EventSpawner.rolls_a_pelican()`). Read by the telemetry alone (`logged_name()`): the badge
## draws the row's own silhouette either way.
var _is_pelican := false

## What the run log calls the thing this warns of — `EventInstance.logged_name()` before there is
## an instance to ask.
func logged_name() -> String:
	return EventInstance.named_for_the_log(_def.id(), _is_pelican)

func _init(row: EventDef, where: Callable, arrive: Callable) -> void:
	_def = row
	_clock.start(0.0, row.warned_for())
	_where = where
	_arrive = arrive

## Puts the warning up for her standing at `her`: the badge points where the thing would be created
## now, and keeps that offset from her from here on. False, and nothing is up, where its ground has
## no place for it — only ever asked by `EventManager.warn_first()`.
func put_up(her: Vector2) -> bool:
	var at: Vector2 = _where.call(her)
	if at == Vector2.INF:
		return false
	_offset = at - her
	_place = at
	return true

## Runs the clock with her standing at `her`, the place moving with her, and once its time is up
## creates the thing where its ground now has a place for it, or withdraws the warning. True once it
## is over, either way.
func tick(delta: float, her: Vector2) -> bool:
	_place = her + _offset
	_shown += delta
	if not _clock.has_run(_shown):
		return false
	var at: Vector2 = _where.call(her)
	if at == Vector2.INF or not bool(_arrive.call(at, her)):
		_withdrawn = true
	return true

## How far down her line, past just out of sight, a place may be moved to reach its ground or a
## walkable tile, in tiles — two streets' widths, which carries it across the carriageway of a
## cross street and the junction it makes, on the widest street of the city.
static func _further_tiles(map: CityMap) -> int:
	return map.lattice().widest_street() * 2

## **How far her view can come while `row`'s badge is up alone**, in px: her running the whole of its
## `warned_for()` (`Tuning.RUN_SPEED`), and the camera's lead ahead of her
## (`Stroller.CAMERA_LOOK_AHEAD`, 46px) swinging from one side of her to the other as she turns,
## twice that. The place a thing is created at moves with the camera, so every check that asks
## whether a place holds *once the badge has run* sweeps her positions to this far: the director's
## sitings (`EventDirector`) and the set-off watch (`SetOffWatch`). A tile for the lead, or the
## lead on one side only, undercounts the swing.
static func reach_during_the_badge(row: EventDef) -> float:
	return Tuning.RUN_SPEED * row.warned_for() + Stroller.CAMERA_LOOK_AHEAD * 2.0

# ------------------------------------------------------------ down her line ---

## How far to either side of her line a place down it may be moved to reach its ground, in tiles —
## the widest street's width, which reaches from any lane of a corridor to both of its sidewalks.
static func _lateral_tiles(map: CityMap) -> int:
	return map.lattice().widest_street()

## Where a row that comes down her own line (`cyclist`, `loose_dog`) is created: just out of sight in
## `direction` from her (`SpawnSiting.just_out_of_sight()`), on the nearest ground
## `def.ground_kinds()` names — a sidewalk or a square — still out of sight there, **and from which its
## way to her is open** (`SpawnSiting.comes_to_her()`): "when placing something ahead of the player it should take
## possible paths into account" (inbox #2481 in cozy-puffin), so nothing behind a closure or a body is a place.
## Moved sideways first, within `_lateral_tiles()`, and where there is none level
## with that point — the carriageway of a cross street is ahead — further down her line, within
## `_further_tiles()`, never nearer. `Vector2.INF` where there is none.
##
## **It comes down her side of the road**, and only a place on her side is taken as soon as it is met
## (`_is_on_her_side()`). Every other one, the carriageway and the far sidewalk alike, is kept aside while the search goes
## on, further down her own side than the first of them, and is the place only where her side had no ground for it at
## all, as far as the search reaches; so where a side street opens on her side alone he comes down her sidewalk past it.
## Once her side has ground that is taken, or that he cannot ride to her from, there is no place and he waits. "Also
## biker should be on the same side of the road not the other side" (PLAYTEST-34 4). **Her side is the sidewalk she was
## on when the badge went up**, at `warned_at` (where she stands, unless one is given), **or the one she stands on**:
## having crossed, she sees him come down the sidewalk she crossed to, and where that one is shut, down the one she
## left, where the badge said he would.
##
## `direction` is fixed when the warning goes up and is not re-read from her heading, so a badge
## that said *from there* keeps saying it: she answers it by crossing the street or turning, and a
## place that swung round with her would take the answer away.
##
## `map` null is open ground, where every point is ground — the probe and the tests that measure
## the timing rather than the city.
static func down_her_line(map: CityMap, row: EventDef, her: Vector2, direction: Vector2,
		in_view: VisibleView = null, warned_at := Vector2.INF) -> Vector2:
	return _down_her_line(_siting_in_sight(map, in_view), map, row, EventFootprints.footprint_of(row),
			EventInstance.mover_for(row), her, direction, her if warned_at == Vector2.INF else warned_at)

## `down_her_line()` for her standing at a spot of its asker's choosing, no camera's view given: a
## `func(her: Vector2) -> Vector2` that answers the place for her standing at `her`, the badge put up with her at
## `warned_at`, `Vector2.INF` where there is none. What a check over many places asks, one at a time and so
## stopped at the first that refuses, the row's footprint and mover and the siting made once
## rather than at every spot.
static func down_her_line_from_each_spot(map: CityMap, row: EventDef, direction: Vector2,
		warned_at: Vector2) -> Callable:
	var siting := _siting_in_sight(map, null)
	var footprint := EventFootprints.footprint_of(row)
	var mover := EventInstance.mover_for(row)
	return func(her: Vector2) -> Vector2:
		return _down_her_line(siting, map, row, footprint, mover, her, direction, warned_at)

## The siting a place whose way to her is asked is asked of: over `map` against `in_view`, with a navigator of that map,
## which that way is asked of (`SpawnSiting.comes_to_her()`).
static func _siting_in_sight(map: CityMap, in_view: VisibleView) -> SpawnSiting:
	return SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return in_view)

static func _down_her_line(siting: SpawnSiting, map: CityMap, row: EventDef, footprint: Rect2,
		mover: Mover, her: Vector2, direction: Vector2, warned_at: Vector2) -> Vector2:
	var asked := siting.ask_in_sight(footprint, mover, her)
	var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, her, direction)
	if not map:
		return ahead
	var grid := map.grid()
	var across := Vector2(-direction.y, direction.x)
	var street := map.lattice().streets(absf(direction.y) > absf(direction.x))
	var warned := _across_the_streets(street, warned_at)
	var standing := _across_the_streets(street, her)
	# The lines down her street, by how far to her side each is, the nearest first. Each is looked at level with
	# `ahead`, then further down until it shows ground of the row's, and is dropped there, taken or not: a place
	# further down it comes back along the same way.
	var lines := PackedFloat64Array([0.0])
	for step in range(1, _lateral_tiles(map) + 1):
		for side: float in [1.0, -1.0]:
			lines.append(side * _tiles_on(grid, ahead, across * side, step))
	var aside := Vector2.INF
	var her_side_is_shut := false
	for further in _further_tiles(map) + 1:
		var level := ahead + direction * _tiles_on(grid, ahead, direction, further)
		var i := 0
		while i < lines.size():
			var at := level + across * lines[i]
			if not _is_a_place(siting, asked, map, row, at):
				i += 1
				continue
			if _is_on_her_side(map, street, warned, standing, at, her, direction):
				if _comes_from(siting, asked, at, direction):
					return at
				her_side_is_shut = true
			elif aside == Vector2.INF and not her_side_is_shut and _comes_from(siting, asked, at, direction):
				aside = at
			lines.remove_at(i)
		if lines.is_empty():
			break
	return Vector2.INF if her_side_is_shut else aside

## **Whether the place `at`, `direction` from her, is on her side**: on the sidewalk she was warned on or on the one she
## stands on, `warned` and `standing` being her coordinates across the streets then and now; or in her street's road
## where his way down to her runs over no carriageway, a square laid over the street being none. Where she was and is on
## no street's sidewalk (a road, a square, a park, open ground) there are no sides, and every place is.
static func _is_on_her_side(map: CityMap, street: StreetSection, warned: int, standing: int, at: Vector2,
		her: Vector2, direction: Vector2) -> bool:
	if not street.is_on_the_sidewalk_of(warned, warned) and not street.is_on_the_sidewalk_of(standing, standing):
		return true
	var column := _across_the_streets(street, at)
	if street.is_on_the_sidewalk_of(warned, column) or street.is_on_the_sidewalk_of(standing, column):
		return true
	var offset := street.offset_at(column)
	return offset >= 0 and street.is_road(offset) and not _runs_over_the_carriageway(map, at, her, direction)

## Whether the way from the place `at`, `direction` from her, back to level with her has road or crosswalk under it,
## looked at every half tile.
static func _runs_over_the_carriageway(map: CityMap, at: Vector2, her: Vector2, direction: Vector2) -> bool:
	var length := maxf((at - her).dot(direction), 0.0)
	var walked := 0.0
	while walked < length:
		if map.is_carriageway(map.world_to_tile(at - direction * walked)):
			return true
		walked += Tuning.TILE_SIZE * 0.5
	return map.is_carriageway(map.world_to_tile(at - direction * length))

## The coordinate across the streets `street` is a section of that the place `at` lies in.
static func _across_the_streets(street: StreetSection, at: Vector2) -> int:
	return street.coordinate_at(at.x if street.runs_up() else at.y)

## Ground of `row`'s own kind, wholly out of her sight there: whether it is open is `_comes_from()`'s.
static func _is_a_place(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap, row: EventDef, at: Vector2) -> bool:
	return row.stands_on(map.tile_at(map.world_to_tile(at))) and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at)

## Whether the place `at`, `direction` from her, is open to the row and its way back to her is.
static func _comes_from(siting: SpawnSiting, asked: SpawnSiting.Ask, at: Vector2, direction: Vector2) -> bool:
	return siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) and siting.comes_to_her(asked, at, -direction)

## **How far from `from` the same part of the tile `tiles` on is, the way `way` goes**, in px: tiles across a street
## are not all one size, so a place as far into each of them is not a step of one length (`TileGrid`). Counted
## along the axis `way` mostly goes.
static func _tiles_on(grid: TileGrid, from: Vector2, way: Vector2, tiles: int) -> float:
	var along_y := absf(way.y) > absf(way.x)
	var axis := grid.axis(along_y)
	var place := from.y if along_y else from.x
	var here := axis.index_at(place)
	var there := here + tiles * (1 if (way.y if along_y else way.x) > 0.0 else -1)
	return absf(axis.start_of(there) - axis.start_of(here)
			+ (place - axis.start_of(here)) * (axis.size_of(there) / axis.size_of(here) - 1.0))

## **How far along the way from `from` to `to` `row` may be created with every point of the way before it
## out of her sight too**: the point nearest `to` that the run of places out of her sight, which starts
## at `from`, reaches (lesson (3)'s dog walker on the line sidewalk of its street, `EventDirector`), so
## that it is created at the edge of her view and walks into it. `Vector2.INF` where `from` itself is
## not such a place; `to` where the run goes all the way. Looked at every `step` px.
static func furthest_out_of_sight_along(map: CityMap, row: EventDef, her: Vector2, from: Vector2,
		to: Vector2, in_view: VisibleView = null, step := Tuning.TILE_SIZE * 0.5) -> Vector2:
	var siting := SpawnSiting.over(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row),
			EventInstance.mover_for(row), her)
	if not _may_stand(siting, asked, map, row, from):
		return Vector2.INF
	var length := from.distance_to(to)
	var direction := from.direction_to(to)
	var last := from
	var walked := step
	while walked < length:
		var at := from + direction * walked
		if not _may_stand(siting, asked, map, row, at):
			return last
		last = at
		walked += step
	return to if _may_stand(siting, asked, map, row, to) else last

## Ground `row` stands on today, open to it, and wholly out of her sight there.
static func _may_stand(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap, row: EventDef,
		at: Vector2) -> bool:
	return siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) \
			and row.stands_on(map.tile_at(map.world_to_tile(at))) \
			and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at)

## The route a row that came down her line is created on: from its place along `direction` back
## toward her and on past her by the same distance, so it is still going somewhere when it reaches
## her — `EventInstance` reads the end of a path as *arrived* and leaves from there. Shortened to
## stay on the map where the far end would leave it, never to short of her: along the line, never for a line that itself
## runs within half a tile of the map's side, down which the far end is as near the edge as the place is.
static func route_down_her_line(map: CityMap, place: Vector2, her: Vector2,
		direction: Vector2) -> PackedVector2Array:
	var ahead := maxf((place - her).dot(direction), 0.0)
	var behind := place - direction * ahead * 2.0
	if map:
		# Grown a hair past the place, since a rect holds no point of its own far edges.
		var bounds := Rect2(Vector2.ZERO, map.world_size()).grow(-Tuning.TILE_SIZE * 0.5) \
				.expand(place).grow(0.01)
		while not bounds.has_point(behind) and behind.distance_to(place) > Tuning.TILE_SIZE:
			behind += direction * Tuning.TILE_SIZE
		if (behind - her).dot(direction) > 0.0:
			behind = place - direction * ahead
	return PackedVector2Array([place, behind])

# ---------------------------------------------------------- along her heading ---

## **The `_where` of a pursuer's warning down her heading**, `func(her: Vector2) -> Vector2`: the first answer it gives
## is `_along_her_heading()`'s, and the line down `direction` through that place is held from then on, so every later
## ask is `further_along_the_line()` of it from wherever she then stands. `in_view` is `func() -> VisibleView`, the
## view as it is at each ask.
static func kept_down_her_heading(map: CityMap, row: EventDef, direction: Vector2, in_view: Callable) -> Callable:
	var chosen := [Vector2.INF]
	return func(her: Vector2) -> Vector2:
		if chosen[0] == Vector2.INF:
			chosen[0] = _along_her_heading(map, row, her, direction, in_view.call())
			return chosen[0]
		return further_along_the_line(map, row, chosen[0], her, direction, in_view.call())

## Where a pursuer the director sends at her down her heading (`charging_dog`, on the day it teaches
## the run) is warned of: just out of sight along `direction` from her, or further out along it up to
## `_further_tiles()` to the first point it may stand on (`CityMap.passable()`, as the row walks) still
## out of sight, **and from which its way to her is open** (`SpawnSiting.comes_to_her()`, what a place down her line is
## asked): it comes at her in a straight line from there, stopped by what stops her, so from behind a closure or a
## body it would run against that. *("I saw a dog stuck behind a barrier trying to run to me", inbox #2666 in
## fluffy-panda.)* **And the line runs on open for as far as her view can come down it while the badge is up**
## (`_how_far_her_view_can_come()`), so that wherever she goes meanwhile there is a place on it to create the thing
## from (`further_along_the_line()`) and the badge does not come down with nothing. The first place it may stand
## on answers for every one further out, whose way comes back through it. `Vector2.INF` where there is none; `map` null
## is open ground.
static func _along_her_heading(map: CityMap, row: EventDef, her: Vector2, direction: Vector2,
		in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row),
			EventInstance.mover_for(row), her)
	var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, her, direction)
	if not map:
		return ahead
	var step := direction * (Tuning.TILE_SIZE * 0.5)
	for further in _further_tiles(map) * 2 + 1:
		var at := ahead + step * float(further)
		if siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) \
				and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
			var furthest := maxf((at - her).dot(direction),
					(ahead - her).dot(direction) + _how_far_her_view_can_come(row, asked, direction))
			return at if siting.comes_to_her(asked, at, -direction) \
					and siting.is_open_way(asked, at, her + direction * furthest) else Vector2.INF
	return Vector2.INF

## How much further off along `direction` the point just out of her sight can be once `row`'s badge has run, in px:
## her running that way for the whole of it, the camera's lead ahead of her swinging from where `asked`'s view has it
## now to all of `Stroller.CAMERA_LOOK_AHEAD` that way, and a tile. What `reach_during_the_badge()` answers for any
## way she may turn, asked for one.
static func _how_far_her_view_can_come(row: EventDef, asked: SpawnSiting.Ask, direction: Vector2) -> float:
	var lead := (asked.view.camera_view().get_center() - asked.her).dot(direction)
	return Tuning.RUN_SPEED * row.warned_for() + maxf(Stroller.CAMERA_LOOK_AHEAD - lead, 0.0) + Tuning.TILE_SIZE

## Where the thing is created once its badge has run, on the line down `direction` through `chosen`, the place the
## badge chose: the first point from just out of her sight, level with where she now stands, that is open to it, out of
## her sight, and from which its way down the line to `chosen` is open. `chosen`'s own way to where she stood was open
## as the badge went up, so that is its way to her, however she has turned since. `Vector2.INF` where there is none,
## which `_along_her_heading()` asks enough of the line to rule out; `map` null is open ground.
static func further_along_the_line(map: CityMap, row: EventDef, chosen: Vector2, her: Vector2, direction: Vector2,
		in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row),
			EventInstance.mover_for(row), her)
	var level := chosen + direction * (her - chosen).dot(direction)
	var ahead := level + direction * asked.view.clear_of_sight(level, direction, asked.box, Offscreen.min_boundary())
	if not map:
		return ahead
	var step := direction * (Tuning.TILE_SIZE * 0.5)
	for further in _further_tiles(map) * 2 + 1:
		var at := ahead + step * float(further)
		if siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) \
				and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at) and siting.is_open_way(asked, at, chosen):
			return at
	return Vector2.INF

# ------------------------------------------------------- sent from out of sight ---

## Where a pursuer sent from out of her sight is created once his badge has run, `chosen` being the start the badge
## chose, open to her then, and `bearing` the way it lay from her: **there, while that is still out of her sight**,
## whatever has shut since (his chase then takes its own short way round, `EventPursuit`), so turning away moves him
## nowhere else. Where she has walked so far that it is not: on the line through it along `bearing`, just out of sight
## and with the way to it open (`further_along_the_line()`); else where `search` finds him a start now
## (`func(standing: Vector2, prefer: Vector2) -> SpawnSiting.Start`); else on the nearest legal ground just out of
## sight, along `bearing` first and then round from it, no way asked. **A badge once up never comes down with
## nobody** (minty-dolphin #852), and nothing of him is drawn on the frame he exists. `map` null is open ground.
static func held_start(map: CityMap, row: EventDef, chosen: Vector2, her: Vector2, bearing: Vector2,
		search: Callable, in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row), EventInstance.mover_for(row), her)
	if siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, chosen):
		return chosen
	var on := further_along_the_line(map, row, chosen, her, bearing, in_view)
	if on != Vector2.INF:
		return on
	var fresh: SpawnSiting.Start = search.call(her, bearing)
	if fresh.at != Vector2.INF:
		return fresh.at
	return _any_ground_out_of_sight(siting, asked, map, bearing)

## How many ways round from his bearing `_any_ground_out_of_sight()` looks.
const WAYS_ROUND := 8

## The first legal ground out of her sight, stepping out from just out of sight along `bearing` and then round from it.
static func _any_ground_out_of_sight(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap,
		bearing: Vector2) -> Vector2:
	for turn in WAYS_ROUND:
		var way := bearing.rotated(TAU * float(turn) / WAYS_ROUND)
		var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, asked.her, way)
		var step := way * (Tuning.TILE_SIZE * 0.5)
		for further in map.grid().most_tiles_in(map.world_size().length()) * 2:
			var at := ahead + step * float(further)
			if siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, at) \
					and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
				return at
	return Vector2.INF

# -------------------------------------------------------------- on its route ---

## Where a row that drives a fixed route to a place of its own is created — the fire engine, on the
## fire's street, coming to the kerb at `stop`: on the road up from `stop`, against the way it travels
## (`travel`, unit), **level with her or further up it**, the nearest such point that is out of sight
## (`SpawnSiting.is_out_of_sight()`). No further up the road than `reach`, which is as far as the
## road runs inside the map.
##
## So the engine is always on its way to the fire and never past it, and never between her and the
## fire unless she is past the fire herself: walking up the street toward where it comes from keeps it
## just out of sight ahead of her, and walking away past the fire leaves it on the first stretch of its
## road she cannot see — a tile up from the fire, once the fire itself is out of view, where it
## arrives and parks unseen. `Vector2.INF` when no point of the road up from her is out of sight,
## which is only ever her standing at its far end. With `asks_the_way`, `Vector2.INF` as well **where its way to
## `stop` is shut** (`SpawnSiting.is_open_way()`), asked from `runs_on` further up the road than the point, and where the
## map holds no such length: it would stop at what stands there and the fire would have no engine, and every point
## further up comes back through the same ground. `map` null is open ground.
static func on_its_route(map: CityMap, row: EventDef, her: Vector2, stop: Vector2, travel: Vector2,
		reach: float, in_view: VisibleView = null, runs_on := 0.0, asks_the_way := true) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row), EventInstance.mover_for(row), her)
	var up := maxf(float(Tuning.TILE_SIZE), (stop - her).dot(travel))
	while up <= reach:
		var at := stop - travel * up
		if siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
			if not asks_the_way:
				return at
			var far := up + runs_on
			return at if far <= reach and siting.is_open_way(asked, stop - travel * far, stop) else Vector2.INF
		up += ROUTE_STEP
	return Vector2.INF

## How finely `on_its_route()` walks the road looking for its place, in px. A quarter of a tile: the
## place is then at most that much further out of sight than it has to be.
const ROUTE_STEP := Tuning.TILE_SIZE * 0.25

# -------------------------------------------------------------- in its lane ---

## Where a row in one lane of a road is created (day 13's column on the main road, a convoy the
## director sends ahead of her, `EventDirector`): `lane` is a point of the lane and `going` the unit
## way it drives along the road, north-south or east-west. Level with her along the road, just out
## of sight up it — the lane's own column or row of the view, whatever street she is on, and never
## nearer her than the row is ever created (`EventDef.nearest_it_is_created()`). Held on the
## map between `low` and `high` along the road (`lane_ends()`), since a road may leave the map (the
## main road by a tunnel and a bridge) and a place the map cannot hold starts at its edge — and
## where holding it there would bring the front of it into view, `Vector2.INF`: she is too near the
## road's end for it to come from there unseen, so the warning has no place (or is withdrawn)
## rather than a truck appearing on screen.
static func in_its_lane(row: EventDef, her: Vector2, lane: Vector2, going: Vector2, low: float,
		high: float, in_view: VisibleView = null) -> Vector2:
	var siting := SpawnSiting.over(null, in_view)
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row), null, her)
	var vertical := absf(going.y) > absf(going.x)
	var toward_her := Vector2(0.0, -signf(going.y)) if vertical else Vector2(-signf(going.x), 0.0)
	var level := Vector2(lane.x, her.y) if vertical else Vector2(her.x, lane.y)
	var out := asked.view.clear_of_sight(level, toward_her, asked.box,
			row.nearest_it_is_created())
	var along := her.y if vertical else her.x
	var wanted := along + (toward_her.y if vertical else toward_her.x) * out
	var held := clampf(wanted, low, high)
	var at := Vector2(lane.x, held) if vertical else Vector2(held, lane.y)
	if held != wanted and not siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
		return Vector2.INF
	return at

## **The ends of a lane on `map`** driving along `going`, as the low and the high coordinate along
## it: half a tile in from the map's edges, where `in_its_lane()` holds a place.
static func lane_ends(map: CityMap, going: Vector2) -> Vector2:
	var vertical := absf(going.y) > absf(going.x)
	var extent := map.world_size().y if vertical else map.world_size().x
	return Vector2(Tuning.TILE_SIZE * 0.5, extent - Tuning.TILE_SIZE * 0.5)

# ------------------------------------------------------- what a caller asks ---

## The row it warns of: what the badge draws and what it asks how fast it will close.
func row() -> EventDef:
	return _def

## Where the badge points, in world px (`_place`), or `Vector2.INF` before it is put up.
func points_at() -> Vector2:
	return _place

## Seconds of the badge alone still to run.
func seconds_left() -> float:
	return _clock.left(_shown)

## How long the warning has been up, in seconds.
func shown_for() -> float:
	return _shown

## Whether it came to nothing: when its time was up its ground had no place for the thing, or the
## thing could not be created there, so the badge went down with nothing in the world.
func was_withdrawn() -> bool:
	return _withdrawn

## Hands it the call that asks again if the warning is withdrawn (`ask_again()`), so the caller that
## put it up is not left without the thing: the fire engine's summons, which would otherwise never
## come. A warning never handed one has nothing to retry.
func when_withdrawn(retry: Callable) -> void:
	_retry = retry

## Calls the retry it was handed (`when_withdrawn()`); nothing for a warning with none.
func ask_again() -> void:
	if _retry.is_valid():
		_retry.call()

## Tells it that the cyclist it warns of is the pelican, which only changes the name the run log
## gives it (`logged_name()`): the badge draws the row's own silhouette either way.
func be_logged_as_the_pelican() -> void:
	_is_pelican = true
