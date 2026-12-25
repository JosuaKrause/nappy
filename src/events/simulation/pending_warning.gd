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
## **What comes at her in a straight line keeps the street and the sidewalk its badge chose**: the cyclist
## (`kept_down_her_line()`) and a pursuer sent down her heading (`kept_down_her_heading()`). The line is held from the
## badge on, and only how far along it the thing is created is found when the time is up, so turning away moves it
## nowhere else and the badge does not come down with nothing after it. *("the placement shouldn't jump around because
## she chose a different direction", inbox #2481 in cozy-puffin.)*
##
## **The badge holds still.** Its place is fixed against her when the warning goes up and moves only
## with her own walking (`_offset`): it is never re-planned while it is up, so it neither jumps
## between pieces of ground nor slides along a road as she walks. **One whose thing keeps its line stays on that line**
## (`keep_to_the_line()`): it moves along it with her, and not sideways off the street the thing will come down.
##
## **Where its ground has no place for it when its time is up, the place is asked again as she walks, for at most as
## long once more** (`tick()`), and then it is withdrawn (`was_withdrawn()`): the badge goes down and nothing comes. So a
## badge is up alone for two of the row's `warned_for()` at the very most, "never longer than 2s".
##
## Each kind of place below answers "its ground" differently: a cyclist on a sidewalk
## (`kept_down_her_line()`), a pursuer sent down her heading on anything walkable (`kept_down_her_heading()`),
## the fire engine on the road on its way to the fire (`on_its_route()`), the day-13 column and a
## convoy the director sends in their lane of the road (`in_its_lane()`); a pursuer sent at her from
## out of her sight — a task's trap, the torn poster's man on foot — is placed by a `SpawnSiting`
## search (`WarningBoard.send_from_out_of_sight()`).
## The owner of the warning (`EventManager`) decides what "arrive" does; this class holds the place,
## and its clock is the one every warning runs on (`Warning`), read against the time it has been up.

## The row the badge draws: its silhouette, its colour, and how fast it will close.
var _def: EventDef
## Where the badge points, in world px. Moves only with her: by all of her walking, or, for one whose thing keeps a line
## (`keep_to_the_line()`), by her walking along that line.
var _place := Vector2.INF
## The way (unit) of the line the thing keeps to, or zero for one that keeps to none (`keep_to_the_line()`), and where
## she stood when the warning went up, which is what her going sideways off that line is told from.
var _line := Vector2.ZERO
var _warned_at := Vector2.INF
## Where the badge points from her as the warning goes up (`put_up()`).
var _offset := Vector2.INF
## How long the warning has been up, in seconds: the clock `_clock` is read against.
var _shown := 0.0
## The badge's clock, `EventDef.warned_for()` long from the moment it is made.
var _clock := Warning.new()
## When the place is asked again once its time is up and there was none: each tile she walks, no wait besides, since the
## badge is up meanwhile.
var _again := AskedAgain.new(0.0)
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
## now, and keeps that offset from her from here on, or, for a thing that keeps its line
## (`keep_to_the_line()`), moves along that line only. False, and nothing is up, where its ground has
## no place for it — only ever asked by `EventManager.warn_first()`.
func put_up(her: Vector2) -> bool:
	var at: Vector2 = _where.call(her)
	if at == Vector2.INF:
		return false
	_offset = at - her
	_place = at
	_warned_at = her
	return true

## Tells it that its thing comes down the line along `direction` (unit) through the place the badge chose, wherever she
## goes: the badge then stays on that line.
func keep_to_the_line(direction: Vector2) -> void:
	_line = direction

## Runs the clock with her standing at `her`, the place moving with her, and once its time is up
## creates the thing where its ground now has a place for it. **Where there is none the badge stays up and the place is
## asked again, each tile she walks, for at most as long once more**; then the warning is withdrawn. True once it
## is over, either way.
func tick(delta: float, her: Vector2) -> bool:
	var gone := her - _warned_at
	_place = _warned_at + _offset + (gone if _line == Vector2.ZERO else gone.project(_line))
	_shown += delta
	if not _clock.has_run(_shown):
		return false
	if _again.is_due(delta, her):
		var at: Vector2 = _where.call(her)
		if at != Vector2.INF:
			_withdrawn = not bool(_arrive.call(at, her))
			return true
		_again.refuse(her)
	_withdrawn = _shown >= _def.warned_for() * 2.0
	return _withdrawn

## How far down her line, past just out of sight, a place may be moved to reach its ground or a
## walkable tile, in tiles — two streets' widths, which carries it across the carriageway of a
## cross street and the junction it makes, on the widest street of the city.
static func _further_tiles(map: CityMap) -> int:
	return map.lattice().widest_street() * 2

## **How far her view can come while `row`'s badge is up alone**, in px: her running the whole of its
## `warned_for()` (`Tuning.RUN_SPEED`), and the camera's lead (`Stroller.lead_for()`) swinging from one
## side of her to the other as she turns, on whichever axis it swings further: across the screen, or
## from a lead down it to the longer one up it. The place a thing is created at moves with the camera,
## so every check that asks whether a place holds *once the badge has run* sweeps her positions to
## this far: the director's sitings (`EventDirector`) and the set-off watch (`SetOffWatch`). A tile for
## the lead, or the lead on one side only, undercounts the swing. The part of the lead that grows comes on
## top: `growth_during_the_badge()`, or `reach_with_the_growth()` for both.
static func reach_during_the_badge(row: EventDef) -> float:
	var across := Stroller.lead_for(Vector2.RIGHT).x * 2.0
	var up_and_down := Stroller.lead_for(Vector2.DOWN).y - Stroller.lead_for(Vector2.UP).y
	return Tuning.RUN_SPEED * row.warned_for() + maxf(across, up_and_down)

## **How far her view can come or go along `direction` (unit) while a badge is up alone by the part of its lead that
## grows** (`LeadGrowth`), in px: the whole of it that way, once, since a badge is alone for less time than it
## takes to drain one way and build the other (`Tuning.WARNING_ALONE_MAX`). What stands across `direction`
## changes nothing about where a thing coming down it is created.
static func growth_during_the_badge(direction: Vector2) -> float:
	return maxf(absf(LeadGrowth.furthest_for(direction).dot(direction)),
			absf(LeadGrowth.furthest_for(-direction).dot(direction)))

## `reach_during_the_badge()` and what the lead grows by, whichever way that is.
static func reach_with_the_growth(row: EventDef) -> float:
	return reach_during_the_badge(row) + growth_during_the_badge(Vector2.RIGHT)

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
## biker should be on the same side of the road not the other side" (PLAYTEST-34 4).
##
## **For a row warned of first, the place is the one its badge chooses and its line is kept** (`kept_down_her_line()`),
## so the line has to have a place wherever she goes along it meanwhile (`_has_a_start_wherever_she_goes()`).
##
## `map` null is open ground, where every point is ground — the probe and the tests that measure
## the timing rather than the city.
static func down_her_line(map: CityMap, row: EventDef, her: Vector2, direction: Vector2,
		in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row), EventInstance.mover_for(row), her)
	var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, her, direction)
	if not map:
		return ahead
	var grid := map.grid()
	var across := Vector2(-direction.y, direction.x)
	var street := map.lattice().streets(absf(direction.y) > absf(direction.x))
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
			if not _may_start_on(map, row, at) or not siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
				i += 1
				continue
			if _is_on_her_side(map, street, at, her, direction):
				if _comes_from(siting, asked, map, row, at, direction):
					return at
				her_side_is_shut = true
			elif aside == Vector2.INF and not her_side_is_shut and _comes_from(siting, asked, map, row, at, direction):
				aside = at
			lines.remove_at(i)
		if lines.is_empty():
			break
	return Vector2.INF if her_side_is_shut else aside

## The siting a place whose way to her is asked is asked of: over `map` against `in_view`, with a navigator of that map,
## which that way is asked of (`SpawnSiting.comes_to_her()`).
static func _siting_in_sight(map: CityMap, in_view: VisibleView) -> SpawnSiting:
	return SpawnSiting.new(map, Navigator.new(map), func() -> VisibleView: return in_view)

## **Whether the place `at`, `direction` from her, is on her side**: on the sidewalk she stands on, or from her street's
## road the nearer one, since she has mostly stepped off it for a moment, past what stands on it; or in that road
## where his way down to her runs over no carriageway, a square laid over the street being none. Where she is in
## no street (a square, a park, open ground) there are no sides, and every place is.
static func _is_on_her_side(map: CityMap, street: StreetSection, at: Vector2, her: Vector2, direction: Vector2) -> bool:
	var across := her.x if street.runs_up() else her.y
	var hers := street.coordinate_at(across)
	if street.offset_at(hers) < 0:
		return true
	if street.is_road(street.offset_at(hers)):
		var index := street.index_at(hers)
		hers = street.start_of(index) if across < street.middle_px(index) else street.end_of(index) - 1
	var column := street.coordinate_at(at.x if street.runs_up() else at.y)
	if street.is_on_the_sidewalk_of(hers, column):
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

## Whether the place `at`, `direction` from her, is open to the row and its way back to her is, and, for a row warned of
## first, whether its line holds while the badge is up.
static func _comes_from(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap, row: EventDef, at: Vector2,
		direction: Vector2) -> bool:
	return siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) and siting.comes_to_her(asked, at, -direction) \
			and (not row.warns_before_it_exists() or _has_a_start_wherever_she_goes(siting, asked, map, row, at, direction))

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

## **Whether `row` may be created at `at` with her at `her`**: ground it stands on today, open to it, and wholly out of her
## sight there (lesson (3)'s dog walker at the far end of his street, `EventDirector`).
static func may_stand_out_of_sight(map: CityMap, row: EventDef, her: Vector2, at: Vector2,
		in_view: VisibleView = null) -> bool:
	var siting := SpawnSiting.over(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row),
			EventInstance.mover_for(row), her)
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

# ------------------------------------------------- a line kept from the badge on ---

## **The `_where` of the cyclist's warning** (`_kept()`): his street and sidewalk are the ones `down_her_line()` answers
## as the badge goes up. *("the general location / direction should be locked in", inbox #2481 in cozy-puffin.)*
static func kept_down_her_line(map: CityMap, row: EventDef, direction: Vector2, in_view: Callable) -> Callable:
	return _kept(map, row, direction, in_view, down_her_line)

## **The `_where` of a pursuer's warning down her heading** (`_kept()`): the line is the one through
## `_along_her_heading()`'s place.
static func kept_down_her_heading(map: CityMap, row: EventDef, direction: Vector2, in_view: Callable) -> Callable:
	return _kept(map, row, direction, in_view, _along_her_heading)

## `func(her: Vector2) -> Vector2`: the first answer it gives is that of `chooses`, a search taking what
## `down_her_line()` takes, and the line down `direction` through that place is held from then on, so every later
## ask is `further_along_the_line()` of it from wherever she then stands. `in_view` is `func() -> VisibleView`, the
## view as it is at each ask.
static func _kept(map: CityMap, row: EventDef, direction: Vector2, in_view: Callable, chooses: Callable) -> Callable:
	# The place chosen, and where she stood as it was.
	var chosen := PackedVector2Array([Vector2.INF, Vector2.INF])
	return func(her: Vector2) -> Vector2:
		if chosen[0] == Vector2.INF:
			chosen[0] = chooses.call(map, row, her, direction, in_view.call())
			chosen[1] = her
			return chosen[0]
		return further_along_the_line(map, row, chosen[0], chosen[1], her, direction, in_view.call())

## Where a pursuer the director sends at her down her heading (`charging_dog`, on the day it teaches
## the run) is warned of: just out of sight along `direction` from her, or further out along it up to
## `_further_tiles()` to the first point it may stand on (`CityMap.passable()`, as the row walks) still
## out of sight, **and from which its way to her is open** (`SpawnSiting.comes_to_her()`, what a place down her line is
## asked): it comes at her in a straight line from there, stopped by what stops her, so from behind a closure or a
## body it would run against that. *("I saw a dog stuck behind a barrier trying to run to me", inbox #2666 in
## fluffy-panda.)* **And the line has a place wherever she goes along it while the badge is up**
## (`_has_a_start_wherever_she_goes()`). The first place it may stand
## on answers for every one further out, whose way comes back through it. `Vector2.INF` where there is none; `map` null
## is open ground.
static func _along_her_heading(map: CityMap, row: EventDef, her: Vector2, direction: Vector2,
		in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row),
			EventInstance.mover_for(row), her)
	var ahead := SpawnSiting.just_out_of_sight(asked.view, asked.box, her, direction)
	if not map:
		return ahead
	var at := _first_start(siting, asked, map, row, ahead, direction)
	return at if at != Vector2.INF and siting.comes_to_her(asked, at, -direction) \
			and _has_a_start_wherever_she_goes(siting, asked, map, row, at, direction) else Vector2.INF

## Whether `row` may be created on the ground at `at`: ground of its own kind for one that comes down her line, any for
## another. Whether it is open there is `SpawnSiting.Rule.OPEN_TO_IT`'s.
static func _may_start_on(map: CityMap, row: EventDef, at: Vector2) -> bool:
	return not row.comes_down_her_line() or row.stands_on(map.tile_at(map.world_to_tile(at)))

## The first point from `from` on along `direction`, looked at every half tile for `_further_tiles()`, or as far as
## `to_there` where that is further, that `row` may start on, open to it and out of her sight; `Vector2.INF` for none.
static func _first_start(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap, row: EventDef, from: Vector2,
		direction: Vector2, to_there := 0.0) -> Vector2:
	var step := Tuning.TILE_SIZE * 0.5
	for further in maxi(_further_tiles(map) * 2, ceili(to_there / step)) + 1:
		var at := from + direction * (step * float(further))
		if _may_start_on(map, row, at) and siting.allows(SpawnSiting.Rule.OPEN_TO_IT, asked, at) \
				and siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
			return at
	return Vector2.INF

## **Whether the line down `direction` through `at`, a place its way to her is open from, has a place to create `row` at
## wherever she goes while its badge is up**: there is one past the furthest her view can come down the line
## meanwhile (`_how_far_her_view_can_come()`), and the way from there to `at` is open. Every nearer place the line then
## needs comes before it, and `at` itself is one if she goes back. What she does across the line takes none of them away,
## so nothing off it is asked, and the badge does not come down with nothing (`further_along_the_line()`).
static func _has_a_start_wherever_she_goes(siting: SpawnSiting, asked: SpawnSiting.Ask, map: CityMap, row: EventDef,
		at: Vector2, direction: Vector2) -> bool:
	var level := at + direction * (asked.her - at).dot(direction)
	var furthest := maxf((at - level).dot(direction), _out_of_sight_along(asked, level, direction)
			+ _how_far_her_view_can_come(row, asked, direction))
	var beyond := _first_start(siting, asked, map, row, level + direction * furthest, direction)
	return beyond != Vector2.INF and siting.is_open_way(asked, at, beyond)

## How far from `level`, a point level with her, along `direction` a thing is out of her sight.
static func _out_of_sight_along(asked: SpawnSiting.Ask, level: Vector2, direction: Vector2) -> float:
	return asked.view.clear_of_sight(level, direction, asked.box, Offscreen.min_boundary())

## How much further off along `direction` the point just out of her sight can be once `row`'s badge has run, in px:
## her running that way for the whole of it, the camera's lead ahead of her swinging from where `asked`'s view has it
## now to the furthest it leads her that way (`Stroller.longest_lead_for()`), and a tile. What `reach_during_the_badge()` answers for any way she may turn, asked for one.
static func _how_far_her_view_can_come(row: EventDef, asked: SpawnSiting.Ask, direction: Vector2) -> float:
	var lead := (asked.view.camera_view().get_center() - asked.her).dot(direction)
	var furthest := maxf(Tuning.CAMERA_LOOK_AHEAD, Stroller.longest_lead_for(direction).dot(direction))
	return Tuning.RUN_SPEED * row.warned_for() + maxf(furthest - lead, 0.0) + Tuning.TILE_SIZE

## Where the thing is created once its badge has run, on the line down `direction` through `chosen`, the place the
## badge chose with her standing at `warned_at`: the first place on it from just out of her sight, level with where she
## now stands. `Vector2.INF` where there is none, which the choice asks enough of the line to rule out, **or where
## something has shut the line since**: nobody is created behind a closure or a body, nor on another line instead. The way
## is asked as far as level with her, or with `warned_at` where she has gone back from there, which is as far as the choice
## asked it. `map` null is open ground.
static func further_along_the_line(map: CityMap, row: EventDef, chosen: Vector2, warned_at: Vector2, her: Vector2,
		direction: Vector2, in_view: VisibleView = null) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row),
			EventInstance.mover_for(row), her)
	var level := chosen + direction * (her - chosen).dot(direction)
	var ahead := level + direction * _out_of_sight_along(asked, level, direction)
	if not map:
		return ahead
	var at := _first_start(siting, asked, map, row, ahead, direction, (chosen - ahead).dot(direction))
	if at == Vector2.INF:
		return at
	var gone_back := clampf((warned_at - her).dot(direction), 0.0, (at - level).dot(direction))
	return at if siting.is_open_way(asked, at, level + direction * gone_back) else Vector2.INF

# -------------------------------------------------------------- on its route ---

## Where a row that drives a fixed route to a place of its own is created — the fire engine, coming to the kerb at the
## fire by `road` (`RoadToAStop`): on that road, **level with her or further up it**, the nearest such point that is out
## of sight (`SpawnSiting.is_out_of_sight()`).
##
## So the engine is always on its way to the fire and never past it, and never between her and the
## fire unless she is past the fire herself: walking up the street toward where it comes from keeps it
## just out of sight ahead of her, and walking away past the fire leaves it on the first stretch of its
## road she cannot see — a tile up from the fire, once the fire itself is out of view, where it
## arrives and parks unseen. `Vector2.INF` when no point of the road up from her is out of sight,
## which is only ever her standing at its far end. With `asks_the_way`, `Vector2.INF` as well **where its way to
## the stop is shut** (`SpawnSiting.is_open_way()`, each leg of the road), asked from `runs_on` further up the road than the
## point, and where the road is no such length: it would stop at what stands there and the fire would have no engine, and
## every point further up comes back through the same ground. `map` null is open ground.
static func on_its_route(map: CityMap, row: EventDef, her: Vector2, road: RoadToAStop,
		in_view: VisibleView = null, runs_on := 0.0, asks_the_way := true) -> Vector2:
	var siting := _siting_in_sight(map, in_view)
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row), EventInstance.mover_for(row), her)
	var up := maxf(float(Tuning.TILE_SIZE), road.level_with(her))
	var reach := road.length()
	while up <= reach:
		var at := road.at(up)
		if siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at):
			if not asks_the_way:
				return at
			return at if up + runs_on <= reach and _is_open_down(siting, asked, road.way_down(up + runs_on)) else Vector2.INF
		up += ROUTE_STEP
	return Vector2.INF

static func _is_open_down(siting: SpawnSiting, asked: SpawnSiting.Ask, way: PackedVector2Array) -> bool:
	for i in range(1, way.size()):
		if not siting.is_open_way(asked, way[i - 1], way[i]):
			return false
	return true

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
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row), null, her)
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
