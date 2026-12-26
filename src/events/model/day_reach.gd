class_name DayReach
extends RefCounted
## **Where she can get to from home today**: the ground the walk's plan shuts and the flood from
## home over it, worked out when the walk starts and handed to whoever asks whether a place is one
## she can be sent to — the resistance's marks, contacts,
## masts and roadblocks, and the park cordon's last gap.
##
## *(inbox #1156: "have an object that contains the derived information -- don't rederive over
## and over again -- then pass that object around".)* `EventManager` makes one at every walk's start
## in the city (`EventManager._take()`) and the walk's events hold it (`WalkEvents.reach()`).
##
## **What is shut**: today's closures, the disc of every plan that blocks the way
## (`EventPlan.obstructs()`, as `EventScheduler.blocked_by()` paints it), and the soft
## seals' bands (`Mover.SOFT_SEALS`, the pavement a soft seal shuts to walkers), which the city's own
## guarantee does not ask: the red arrow reads a band as ground she cannot walk, so a place reached
## only through one is no place to send her. A region door's bodies shut nothing: she walks through
## a door.
##
## **Taken when the walk starts, and told only what the units draw** (`shut_more()`): a unit's
## draw follows from the day's seed as the dawn's plan does, and each unit draws as she comes near
## it (`EventsAhead`), so its bodies shut ground as the dawn's do. What is sited from her walk is
## never added: a body put up later (day 11's added mast, day 13's roadblock) must not shut the
## ground its own task stands on, and a body that leaves only gives ground back. **Never saved**: a
## load starts the walk again from the run's saved inputs.
##
## **What a unit's draw costs a question is kept small**, since the questions are asked in the tick
## she reads a mark. Ground only ever gets shut, so what the flood from home reached before a draw
## bounds what it reaches after: a tile the old flood did not reach is not reached, and a tile it
## did is searched for from home (`_search_from_home()`), a few tiles where a way stands, until the
## searches have spent what a flood costs, when the flood is made again and answers from then on.
## The answers are the flood's own, whichever way a question is answered. **A reach the day's task
## will ask is flooded ahead** (`keep_flooded_ahead()`, `flood_ahead()`): a flood is taken a few
## keys at a frame in the time the events' work ahead has over, so the tick that asks finds it made, or
## finishes what is left of it, and the flood lands in no tick of the walk. A draw that shuts more
## ground drops a flood under way, which began over ground that is gone. The ground her paths
## walk over a circle (`paths_within()`) is kept until the next draw shuts more.

## The four steps a walk takes from a tile.
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## What `_search_from_home()` answers when it has spent the searches' allowance before it knew.
const _NOT_KNOWN := -1
const _NO := 0
const _YES := 1
## The circles whose paths `paths_within()` keeps answers for before the memory is emptied.
const _KEPT_CIRCLES := 4

var _map: CityMap
var _grid: ReachabilityGrid
var _shut := {}
## Tile -> true where what is shut leaves her no room (`leaves_room()`), and those tiles in the order they became so
## (`tight_after()`).
var _tight := {}
var _tight_in_order: Array[Vector2i] = []
## How many draws have shut more ground since the walk started (`shut_more()`).
var _times_shut_more := 0
var _reached := {}
## Whether `_shut` grew since `_reached` was flooded (`shut_more()`): `_reached` is then what
## was reached before, a superset of what is reached now.
var _stale := false
## Whether the day's task will ask the reach (`keep_flooded_ahead()`), so a stale reach is flooded
## ahead of the question.
var _kept_flooded := false
## The tile a task will have a way from home confirmed to (`keep_a_way_ahead_to()`), and the way
## found to it over the ground as it stands, current until a draw shuts more (`_way_is_current`).
var _way_tile := Vector2i(-1, -1)
var _way: Array[Vector2i] = []
var _way_is_current := false
## The flood `flood_ahead()` has begun over the ground as it stands, or null: dropped where a draw
## shuts more (`shut_more()`), since it is then over ground that is no longer the day's.
var _flooding: ReachabilityFlood = null
## How many tiles the searches that answer a question while `_stale` may still take up before the
## flood is made again: what the flood that went before them reached, which is about what the
## next one costs.
var _search_left := 0
## The paths `paths_within()` has walked over the ground as it stands: `[seeds, centre, radius]` to
## the dictionary it answered.
var _paths := {}

## **The reach of `plans` on `map`**, read as `map` stands now: its closures and its soft seals.
## `grid` is the map's tile graph (`ReachabilityGrid.build()`): a seam for a test to hand in a
## stand-in that counts the floods it is asked; no caller in the game passes one, and it is built
## here.
static func of(map: CityMap, plans: Array[EventPlan], grid: ReachabilityGrid = null) -> DayReach:
	var reach := DayReach.new()
	reach._map = map
	reach._grid = grid if grid else ReachabilityGrid.build(map)
	reach._shut = shut_by(map, plans)
	reach._leave_no_room_on(EventScheduler.blocked_by(map, _blockers_of(plans), Tuning.PLAYER_BODY_RADIUS))
	reach._leave_no_room_on(map.tiles_shut_to(Mover.SOFT_SEALS))
	reach._flood()
	return reach

## **The ground `plans` shut on `map`** (`tile -> true`), as `map` stands now: the disc of every plan
## that blocks the way, today's closures and the soft seals' bands. What a reach is flooded over, for
## a caller that needs only the ground: dawn, placing day 13's roadblocks before the walk is planned
## (`DawnRoadblocks`).
static func shut_by(map: CityMap, plans: Array[EventPlan]) -> Dictionary:
	var shut := EventScheduler.blocked_by(map, _blockers_of(plans))
	shut.merge(map.tiles_shut_to(Mover.SOFT_SEALS))
	return shut

## Those of `plans` that block the way.
static func _blockers_of(plans: Array[EventPlan]) -> Array[EventPlan]:
	var blockers: Array[EventPlan] = []
	for plan in plans:
		if plan.obstructs():
			blockers.append(plan)
	return blockers

func _leave_no_room_on(tiles: Dictionary) -> void:
	for tile: Vector2i in tiles:
		if not _tight.has(tile):
			_tight[tile] = true
			_tight_in_order.append(tile)

## Whether `tile` is reached from home over the ground left open.
func reaches(tile: Vector2i) -> bool:
	if _stale:
		# A flood begun ahead is finished rather than searched round: what is left of it costs less
		# than the flood does, and it ends every search after it.
		if _flooding:
			_flooding.finish()
			_adopt_the_flood()
		else:
			var known := _answer_without_the_flood(tile)
			if known != _NOT_KNOWN:
				return known == _YES
			_flood()
	return _grid.reaches(tile, _shut, _reached)

## Floods from home over the ground left open, which `_reached` is then the answer of.
func _flood() -> void:
	_reached = _grid.flood([_map.home_tile()], _shut)
	_stale = false

## **Says the day's task will ask this reach where she is**, so a flood it owes is made ahead
## (`flood_ahead()`) rather than in the tick that asks. The director says it at the dawn of a day
## with a mark and a task. **It stays said once the task is placed**: a draw after it that shuts more
## ground has the reach flooded ahead again, which no tick waits on, in the time the events' work
## ahead has over.
func keep_flooded_ahead() -> void:
	_kept_flooded = true

## **Takes steps of the flood a stale reach owes**, until `spent` (`func() -> bool`) says the time
## given is: the events' work ahead hands it what its own work leaves of a frame, asked before a
## flood is begun as well as between its steps, so a frame with no time left begins nothing. The flood is the
## one a question would make (`_flood()`), over the ground as it stands, so the answers after it
## are what a flood made in the tick that asked would have given; a draw that shuts more ground
## drops it and the next step begins again. Nothing for a reach that is current or that no task
## will ask (`keep_flooded_ahead()`).
func flood_ahead(spent: Callable) -> void:
	if not _stale or not _kept_flooded:
		return
	if not _flooding:
		if spent.call():
			return
		_flooding = _grid.begin_flood([_map.home_tile()], _shut)
	while not _flooding.is_done() and not spent.call():
		_flooding.advance()
	if _flooding.is_done():
		_adopt_the_flood()

## **Says the day's task will have a way from home to `tile` confirmed** (`WayConfirmation`), the units
## along it drawn in the tick that places the task: the events' work ahead asks for the way
## (`way_kept_ahead()`) and works those units' draws out before then. The director says it at the dawn
## of a day whose task has one place it can be sent to.
func keep_a_way_ahead_to(tile: Vector2i) -> void:
	_way_tile = tile
	_way = []
	_way_is_current = false

## Says no way is kept ahead any longer: the task is placed.
func keep_no_way_ahead() -> void:
	_way_tile = Vector2i(-1, -1)
	_way = []
	_way_is_current = false

## **The way from home to the tile a way is kept ahead for** (`keep_a_way_ahead_to()`), as
## `way_from_home()` finds it over the ground as it stands: made here where a draw has shut more
## since it was, unless `spent` (`func() -> bool`) says the time given is. Empty where no way is kept
## ahead or the reach is stale and a flood is owed first (`flood_ahead()`): a search over a stale
## reach would make the flood here. The way before the last draw stands where `spent` leaves no time
## to make it again, and the way found stands in for `way_from_home()`'s own until a draw shuts
## more, so the tick that confirms it does not search again.
func way_kept_ahead(spent: Callable) -> Array[Vector2i]:
	if _way_tile == Vector2i(-1, -1) or _stale:
		return []
	if not _way_is_current and not spent.call():
		_way = _search_the_way(_way_tile)
		_way_is_current = true
	return _way

## Takes the flood that is done as the reach's own.
func _adopt_the_flood() -> void:
	_reached = _flooding.reached()
	_flooding = null
	_stale = false

## **What the flood would answer for `tile` while `_reached` is from before ground was shut**, or
## `_NOT_KNOWN` where only the flood can say within the searches' allowance. Shut ground is not
## reached, and neither is any tile the earlier flood did not reach or one the flood from a shut
## home leaves out; for the rest, a search from home answers.
func _answer_without_the_flood(tile: Vector2i) -> int:
	var home := _map.home_tile()
	if _shut.has(tile) or _shut.has(home) or not _grid.reaches(tile, _shut, _reached):
		return _NO
	return _search_from_home(tile, home)

## **Whether a walk from `home` reaches `tile` over the ground left open**, over the same ground
## the flood walks (the tile graph's walkable tiles, less what is shut), searched towards the tile
## as `way_from_home()` is: the tile with the fewest steps taken plus steps a straight walk would
## still take first, the nearest to the tile of those last. `_NOT_KNOWN` when the allowance
## (`_search_left`) runs out before the tile is found or the ground it can be walked to from is
## all searched.
func _search_from_home(tile: Vector2i, home: Vector2i) -> int:
	if tile == home:
		return _YES
	var seen := {home: true}
	var front: Array[Vector2i] = [home]
	var beyond: Array[Vector2i] = []
	while not front.is_empty() or not beyond.is_empty():
		if front.is_empty():
			front = beyond
			beyond = []
		var at: Vector2i = front.pop_back()
		_search_left -= 1
		if _search_left < 0:
			return _NOT_KNOWN
		var left := absi(tile.x - at.x) + absi(tile.y - at.y)
		for step in _STEPS:
			var next := at + step
			if seen.has(next) or _shut.has(next) or _grid.node_at(next) < 0:
				continue
			if next == tile:
				return _YES
			seen[next] = true
			if absi(tile.x - next.x) + absi(tile.y - next.y) < left:
				front.append(next)
			else:
				beyond.append(next)
	return _NO

## **Shuts what the obstructing plans among `plans` stand on as well** (`EventPlan.obstructs()`,
## their discs as `of()` paints them), the next question flooding again: what a unit's draw placed
## as she walks (`EventsAhead`), which follows from the day's seed as the dawn's plan does. What is
## sited from her walk is never added.
func shut_more(plans: Array[EventPlan]) -> void:
	var blockers := _blockers_of(plans)
	if blockers.is_empty():
		return
	_flooding = null
	_times_shut_more += 1
	_shut.merge(EventScheduler.blocked_by(_map, blockers))
	_leave_no_room_on(EventScheduler.blocked_by(_map, blockers, Tuning.PLAYER_BODY_RADIUS))
	if not _stale:
		_stale = true
		_search_left = _reached.size()
	_paths.clear()
	_way_is_current = false

## **A shortest walk from home to `tile`** over the ground left open, home first and `tile` last, a
## tile a step; empty where none reaches it. It walks the ground the flood floods (what the
## lattice's walker may cross, `CityMap.passable()` with `Mover.lattice()`, less what is shut), so a
## tile `reaches()` answers for has a way, and while home is open `reaches()` says a tile has none
## before any search is made. **A shut home is the difference**: the flood walks nothing out of it
## (and `reaches()` answers no for every tile), the search walks out of it, so it is searched and may
## find a way `reaches()` denies. What a place fixed from her walk is confirmed along (`WayConfirmation`).
##
## **Searched towards the tile, not flooded out from home**: a tile is taken up in the order of
## the steps walked to it plus the steps a straight walk from it to `tile` would still take, the
## least first, and of those the one found last, so the search runs at `tile` and widens only where
## that way is shut. That sum never falls along a walk and grows by two with a step away from
## `tile`, so the tiles wait in two lists, the least sum's (`front`) and the next's (`beyond`); a
## tile found again by a shorter walk takes the shorter, and by the time it is taken up from
## `front` its steps are its fewest. On the lattice it looks at the streets between home and the
## tile where a flood looks at the city as far out as the tile: the search is asked on the tick
## she reads a mark.
func way_from_home(tile: Vector2i) -> Array[Vector2i]:
	if tile == _way_tile and _way_is_current:
		return _way.duplicate()
	return _search_the_way(tile)

## The search `way_from_home()` describes.
func _search_the_way(tile: Vector2i) -> Array[Vector2i]:
	var way: Array[Vector2i] = []
	var home := _map.home_tile()
	# **A tile no walk reaches is answered by `reaches()`, not by a search that walks every tile that is
	# reached before it knows**: the flood it reads is kept, and a search for a tile nothing leads to
	# has seen all the open ground when it says so. Home walked from where it is shut is the one case
	# `reaches()` does not answer for, so there the search is made.
	if not _shut.has(home) and not reaches(tile):
		return way
	var ground := Mover.lattice()
	var bounds := Rect2i(Vector2i.ZERO, _map.size_in_tiles())
	var came_from := {home: home}
	var steps_to := {home: 0}
	var front: Array[Vector2i] = [home]
	var beyond: Array[Vector2i] = []
	while not front.is_empty() or not beyond.is_empty():
		if front.is_empty():
			front = beyond
			beyond = []
		var at: Vector2i = front.pop_back()
		if at == tile:
			break
		var steps: int = int(steps_to[at]) + 1
		var left := absi(tile.x - at.x) + absi(tile.y - at.y)
		for step in _STEPS:
			var next := at + step
			if int(steps_to.get(next, steps + 1)) <= steps or _shut.has(next) \
					or not bounds.has_point(next) or not _map.passable(next, ground):
				continue
			steps_to[next] = steps
			came_from[next] = at
			if absi(tile.x - next.x) + absi(tile.y - next.y) < left:
				front.append(next)
			else:
				beyond.append(next)
	if not came_from.has(tile):
		return way
	var back := tile
	while back != home:
		way.append(back)
		var previous: Vector2i = came_from[back]
		back = previous
	way.append(home)
	way.reverse()
	return way

## Whether `tile` is shut.
func is_shut(tile: Vector2i) -> bool:
	return _shut.has(tile)

## How many draws have shut more ground since the walk started: the shut ground (`shut()`) is what it
## was when this answers the same, since ground is only ever shut more. For a caller that keeps an
## answer made over the shut ground and makes it again only when this has moved.
func times_shut_more() -> int:
	return _times_shut_more

## The shut tiles (`tile -> true`), a copy: for a caller that shuts more on top of them and checks
## again (the park cordon's last gap).
func shut() -> Dictionary:
	return _shut.duplicate()

## **Whether what is shut leaves her room on `tile`**: standing in its middle, her own width (`Tuning.PLAYER_BODY_RADIUS`)
## is clear of every body and catch. No shut tile does, nor a sidewalk's lane beside a body that takes some of it. For a
## way she is told to walk, which has to be one she fits through (`GroundHome`).
func leaves_room(tile: Vector2i) -> bool:
	return not _tight.has(tile)

## The tiles that leave her no room after the first `count` of them, in the order they became so, `most` at most: for a
## caller that keeps something laid over them up with the draws, a share at a time.
func tight_after(count: int, most: int) -> Array[Vector2i]:
	var after: Array[Vector2i] = []
	after.assign(_tight_in_order.slice(count, count + most))
	return after

## How many tiles leave her no room.
func tight_count() -> int:
	return _tight_in_order.size()

## **The ground her paths reach from `seeds` without leaving the circle of `radius` round `centre`**,
## walked tile by tile over walkable ground the reach leaves open, going on only from a tile inside
## the circle: `tile -> its distance from centre`, the seeds among them. How close by is measured for
## day 13's task (`ResistanceDirector._place_the_roadblock_near()`), from where she read the mark.
##
## **Kept until a unit's draw shuts more ground** (`shut_more()`): the task's place and the door's
## frontage ask for the same circle one after the other, and the answer is the same. The dictionary
## is the one kept, and read-only.
func paths_within(map: CityMap, seeds: Array[Vector2i], centre: Vector2, radius: float) -> Dictionary:
	var asked := [map, seeds, centre, radius]
	if _paths.has(asked):
		return _paths[asked]
	if _paths.size() >= _KEPT_CIRCLES:
		_paths.clear()
	var found := paths_over(map, _shut, seeds, centre, radius)
	found.make_read_only()
	_paths[asked] = found
	return found

## **Whether her paths from `seeds` reach `tile` without leaving the circle of `radius` round
## `centre`**: what `paths_within()`'s answer has `tile` among its keys, asked without walking the
## whole circle. Where the answer is kept already it is read from it. Otherwise the tiles are taken up
## towards `tile`, a tile that brings the walk nearer to it before one that does not (the order
## `way_from_home()` takes them in), so a place she can walk straight to is found after a few
## tiles where the circle holds thousands, and the answer is the one the whole walk gives, a tile
## found having a walk to it over the ground `paths_over()` walks. A walk that finds nothing has
## seen the whole circle, which is then walked as `paths_within()` walks it and kept, so a tile asked
## again, or another, is read from it.
func path_reaches_within(map: CityMap, seeds: Array[Vector2i], centre: Vector2, radius: float,
		tile: Vector2i) -> bool:
	if _paths.has([map, seeds, centre, radius]):
		return paths_within(map, seeds, centre, radius).has(tile)
	var seen := {}
	var front: Array[Vector2i] = []
	var beyond: Array[Vector2i] = []
	for seed in seeds:
		# A seed is walked from even where the ground is shut, as `paths_over()` has it.
		if seen.has(seed) or not map.is_walkable(seed) \
				or map.tile_to_world(seed).distance_to(centre) >= radius:
			continue
		if seed == tile:
			return true
		seen[seed] = true
		front.append(seed)
	while not front.is_empty() or not beyond.is_empty():
		if front.is_empty():
			front = beyond
			beyond = []
		var at: Vector2i = front.pop_back()
		var left := absi(tile.x - at.x) + absi(tile.y - at.y)
		for step in _STEPS:
			var next := at + step
			if seen.has(next) or not map.is_walkable(next) or _shut.has(next) \
					or map.tile_to_world(next).distance_to(centre) >= radius:
				continue
			if next == tile:
				return true
			seen[next] = true
			if absi(tile.x - next.x) + absi(tile.y - next.y) < left:
				front.append(next)
			else:
				beyond.append(next)
	# Nothing was found, so the whole circle was walked: it is walked again as `paths_within()` walks
	# it, and kept, so the answers after this one are read from it.
	paths_within(map, seeds, centre, radius)
	return false

## `paths_within()` over `shut` rather than a reach's own: the one walk both the task's measure and
## dawn's (`DawnRoadblocks`) take, so the two measure close by alike.
## They measure it over different ground: dawn over what stood when its pass ran, the task over the
## walk's whole plan, which the passes after dawn's shut more of (`DawnRoadblockCount`
## counts the route tiles that leaves without a roadblock).
static func paths_over(map: CityMap, shut: Dictionary, seeds: Array[Vector2i], centre: Vector2,
		radius: float) -> Dictionary:
	var found := {}
	var queue: Array[Vector2i] = []
	for tile in seeds:
		# A seed is walked from even where the ground is shut: she may stand inside a body's disc.
		if found.has(tile) or not map.is_walkable(tile):
			continue
		var distance := map.tile_to_world(tile).distance_to(centre)
		if distance >= radius:
			continue
		found[tile] = distance
		queue.append(tile)
	var head := 0
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		for step in _STEPS:
			var next := tile + step
			if found.has(next) or not map.is_walkable(next) or shut.has(next):
				continue
			var distance := map.tile_to_world(next).distance_to(centre)
			if distance >= radius:
				continue
			found[next] = distance
			queue.append(next)
	return found
