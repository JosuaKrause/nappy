class_name CityFronts
extends RefCounted
## **The building fronts the run's story changes**: day 3's burnt frontage, day 8's way in behind a
## sidewalk, day 11's market boarded up during the day, the neighbor's boarded window and her sealed
## street door. Built by the city once its buildings and her door stand, and handed to the
## resistance, which is what changes them, in place of the whole city.
##
## *(inbox #1156: "the objects a class depends on are injectable, so a test can mock them".)* It
## holds the city's buildings, which are fixed for the run (only their condition changes), and her
## door, and changes nothing until it is asked. The city's own dawn dressing asks it to burn the
## frontage too, so the burnt building is found the one way either way.
##
## **A fronts with nothing handed changes nothing**: `CityFronts.new()` holds no building and no
## door, so every question answers as a city with no fronts would, and a test hands a fake of its
## own (`tests/fake_city_fronts.gd`) where it needs to see what was asked.

## How wide and how deep the ground before a way in is, in px: a door with its steps.
const _DOORWAY := Vector2(48.0, 24.0)

## Every building the city built, fixed for the run: the city's own list, not a copy.
var _buildings: Array[Building] = []
## Her street door, or null where an authored scene shows no home.
var _home_door: City.HomeDoor = null
## The door's world-space x-span, `[min, max)`, the city's `_door_world_x_range()`: read before the
## door exists, so it is handed as a value rather than read off the door node.
var _door_x_range := Vector2.ZERO
var _map: CityMap = null
## The run whose scars say which front burnt (`attempt_spend().scars()`).
var _run: RunState = null
## Where the boarded window is written down for the run log.
var _trace := RunTrace.new()

## The fronts over the city's `buildings` and her `home_door` (null for none), whose span is
## `door_x_range`, on `map`, in `run`, writing to `trace`.
static func over(buildings: Array[Building], home_door: City.HomeDoor, door_x_range: Vector2,
		map: CityMap, run: RunState, trace: RunTrace) -> CityFronts:
	var fronts := CityFronts.new()
	fronts._buildings = buildings
	fronts._home_door = home_door
	fronts._door_x_range = door_x_range
	fronts._map = map
	fronts._run = run
	fronts._trace = trace
	return fronts

## Forces the one `Building` behind day 3's fire to `Building.Condition.BURNT`, overriding
## whatever its own block's purpose just set above — *"the building is what needs to be burnt, not
## an object next to the building"*. The block's purpose is unmoved (this building's block may still
## be ordinary `RESIDENTIAL`, `COMMERCIAL` ground the arc never touches); only the one frontage the
## fire actually reached shows it, in the look `Building.Condition.BURNT` draws (windows black and
## broken under soot, the door boarded, the parapet charred) for the scheduled `BURNT_OUT` block
## purpose above too — the same look for a different, per-building reason.
##
## **The lookup is the shape of `board_neighbor_window()`/`_home_door_building()`**: a fixed fact
## about the run (`run.attempt_spend().scars()`) answers which `Building` it is, once, rather than a field
## carried on the building itself. `burning_building` only ever catches on a wall the city actually
## draws (`EventDef.Pavement.AT_THE_FRONT`, `EventCatalogue._burning_building()`'s own doc), so the
## tile one step north of the scar (`Vector2i.UP`, the same direction `RowGround.
## _wants_this_side()`'s `AT_THE_FRONT` case checks, on the map and `BUILDING`) is always a real
## lot. `tests/test_acts.gd` checks that over every site the fire can be given.
##
## Idempotent, like every other per-day override of the city's: `Building.show_condition()` is
## a no-op once the building already shows `BURNT`, so the city calling this from every `_dress_blocks()` pass —
## the ordinary day and the finale's own dressing alike — costs nothing once the frontage is found,
## and finds nothing before day 4, when the scar does not exist yet. A run records one `burnt_shell`
## scar, and every one the list holds burns its own building all the same.
##
## **Also called live, once, by day 8's task on a run with no recorded scar**
## (`ResistanceDirector._burn_a_front_for_the_task()`): it records a scar at a front the fire could
## have caught on and asks for the building behind it to be burnt there and then, so *"Take what's
## in the stroller to the burnt building"* leads to a burnt building rather than bare sidewalk.
func mark_the_burnt_frontage() -> void:
	if _run == null:
		return
	for scar_at in _run.attempt_spend().scar_positions(EventCatalogue.BURNT_SHELL_ID):
		var behind := _building_behind(scar_at)
		if behind != null:
			behind.show_condition(Building.Condition.BURNT)

## The way in of the building directly north of the sidewalk point `sidewalk` — the same lot
## `mark_the_burnt_frontage()` burns behind a scar — as a world point half a tile up its ground
## floor, on the door (`Building.way_in_local_point()`, the one nearest `sidewalk` on a front with
## several storefronts). `Vector2.INF` with no building there. Day 8's red arrow and its task's
## contact end here: *"or better to the door"* (sandy-egret).
func way_in_behind(sidewalk: Vector2) -> Vector2:
	var building := _building_behind(sidewalk)
	if building == null:
		return Vector2.INF
	return building.position + building.way_in_local_point(sidewalk.x - building.position.x)

## What shows on the front of the building directly north of the sidewalk point `sidewalk`
## (`Building.facade()`), the one `mark_the_burnt_frontage()` burns behind a scar left there: what day
## 3's fire burns on. Null with no building there, and for the power station, which never burns.
func facade_behind(sidewalk: Vector2) -> BuildingFacade:
	var building := _building_behind(sidewalk)
	return building.facade() if building != null else null

## The windows a dumpster's chute can hang from, over every front of the city (`Building.windows_to_hang_from()`).
func upper_windows() -> FrontPlaces:
	var found := FrontPlaces.new()
	for building in _buildings:
		for x in building.windows_to_hang_from():
			found.add(Vector2(x, building.position.y))
	return found

## The doors people go in by, over every front of the city that shows one (`Building.house_door()`).
func house_doors() -> FrontPlaces:
	var found := FrontPlaces.new()
	for building in _buildings:
		if building.has_a_house_door():
			found.add(Vector2(building.house_door(), building.position.y))
	return found

## How far the middle of a heap stays from the crossings at the ends of its street, in px, and how far apart the places are that are
## asked of a wall that is no front.
const _FROM_A_CROSSING := 80.0
const _STEP_ALONG_A_WALL := 16.0

## **Every wall that could fall into a street today** (`WallFall`), over every house that stands, by the street it would lie in: none
## of a house whose wall already lies in a street that is closed for it.
func falls() -> FallPlaces:
	var found := FallPlaces.new()
	if _map == null:
		return found
	var by_row: Dictionary[int, Array] = {}
	var by_column: Dictionary[int, Array] = {}
	for building in _buildings:
		if building.has_lost(FallenWall.Kind.WALL):
			continue
		var lot := _map.tile_rect_to_world(building.lot_rect())
		for line: float in [lot.position.y, lot.end.y]:
			var on_the_row: Array = by_row.get_or_add(roundi(line), [])
			on_the_row.append(building)
		for line: float in [lot.position.x, lot.end.x]:
			var on_the_column: Array = by_column.get_or_add(roundi(line), [])
			on_the_column.append(building)
	for segment in _map.street_network().segments():
		if not _map.has_street(segment.key()):
			continue
		var street := _map.tile_rect_to_world(segment.tile_rect())
		var inner := street.grow_individual(-_FROM_A_CROSSING, 0.0, -_FROM_A_CROSSING, 0.0) if segment.horizontal \
				else street.grow_individual(0.0, -_FROM_A_CROSSING, 0.0, -_FROM_A_CROSSING)
		var near: Array = (by_row if segment.horizontal else by_column).get(roundi(street.position.y if segment.horizontal else street.position.x), [])
		var far: Array = (by_row if segment.horizontal else by_column).get(roundi(street.end.y if segment.horizontal else street.end.x), [])
		for building: Building in near:
			_add_the_falls_of(building, WallFall.Wall.SOUTH if segment.horizontal else WallFall.Wall.EAST, inner, segment.key(), found)
		for building: Building in far:
			_add_the_falls_of(building, WallFall.Wall.NORTH if segment.horizontal else WallFall.Wall.WEST, inner, segment.key(), found)
	return found

## Adds the places at which the `side` of `building` could fall into the street `key`, their heaps' middles within `inner`.
func _add_the_falls_of(building: Building, side: WallFall.Wall, inner: Rect2, key: Vector3i, found: FallPlaces) -> void:
	var lot := _map.tile_rect_to_world(building.lot_rect())
	var middle := inner.get_center()
	var places: Array[Vector2] = []
	match side:
		WallFall.Wall.SOUTH:
			if is_equal_approx(lot.end.y, inner.position.y):
				places.append(Vector2(building.where_its_front_may_fall(), middle.y))
		WallFall.Wall.NORTH:
			if is_equal_approx(lot.position.y, inner.end.y):
				var x := maxf(lot.position.x, inner.position.x)
				while x < minf(lot.end.x, inner.end.x):
					places.append(Vector2(x, middle.y))
					x += _STEP_ALONG_A_WALL
		_:
			if is_equal_approx(lot.end.x if side == WallFall.Wall.EAST else lot.position.x, inner.position.x if side == WallFall.Wall.EAST else inner.end.x):
				var y := minf(lot.end.y - 58.0, inner.end.y)
				while y > maxf(lot.position.y, inner.position.y):
					places.append(Vector2(middle.x, y))
					y -= _STEP_ALONG_A_WALL
	for place in places:
		if inner.has_point(place) and (side == WallFall.Wall.SOUTH or building.can_lose(side, place)):
			found.add(key, WallFall.new(building.lot_rect(), side, place, building.floors(), building.bricks()))

## **Shows the houses whose walls of the kind `kind` lie in the streets today, broken open**, and every house that lost one before
## whole again: `fallen` are those walls (`falls()`). Asked at every dawn, with none on a day that has none.
func show_the_fallen(fallen: Array[WallFall], kind: FallenWall.Kind) -> void:
	for building in _buildings:
		if building.has_lost(kind):
			building.stand_whole()
	for fall in fallen:
		for building in _buildings:
			if building.lot_rect() == fall.lot_of_the_house():
				building.lose_a_wall(fall, kind)

## **The ground before every way into a house**, world rects as wide as a door and its steps: what nothing that is put
## down for looks stands on (`TakenGround`).
func doorways() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for building in _buildings:
		for x in building.ways_in():
			found.append(Rect2(x - _DOORWAY.x * 0.5, building.position.y, _DOORWAY.x, _DOORWAY.y))
	return found

## **Where she stands to tear a sheet that hangs today**, world rects: a strip up the middle of the sidewalk tile in front of
## each (`PosterWalls`), since with that free, half the tile and all of the next are hers to stand on. Asked once the dawn has
## pasted. A place with no sheet on it, or a torn one, is not among them: who pastes one later keeps off a wall that something
## stands before (`SitedGround.takes()`, `PosterWalls._job_for()`).
func sheet_ground() -> Array[Rect2]:
	var found: Array[Rect2] = []
	if _run == null:
		return found
	for building in _buildings:
		for place in building.sheet_places():
			var tile := front_tile(_map, building, place)
			if is_a_front(_map, tile) and _run.posters().has_intact_sheet(tile):
				var ground := _map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
				found.append(ground.grow_individual(1.0 - ground.size.x * 0.5, 0.0, 1.0 - ground.size.x * 0.5, 0.0))
	return found

## The sidewalk tile `place` on the front of `building` hangs over, which names the sheet's cell (`PosterWalls`); no front where
## `is_a_front()` says so.
static func front_tile(map: CityMap, building: Building, place: Building.SheetPlace) -> Vector2i:
	return map.world_to_tile(Vector2(building.front_x(place.at().x), building.position.y + Building.TILE * 0.5))

## Whether `tile` is the sidewalk directly in front of a building's front: the frontage lane of an
## east-west street's north sidewalk, with the building's lot just north of it. A lot's south edge
## can face an alley, a park or a courtyard instead, and nobody pastes or tears from there.
static func is_a_front(map: CityMap, tile: Vector2i) -> bool:
	return map.pavement_inward(tile) == Vector2i.UP \
			and map.tile_at(tile + Vector2i.UP) == GameEnums.TileType.BUILDING

## The building whose lot holds the tile directly north of the sidewalk point `sidewalk`, or null.
func _building_behind(sidewalk: Vector2) -> Building:
	if _map == null:
		return null
	var wall_tile := _map.world_to_tile(sidewalk) + Vector2i.UP
	for building in _buildings:
		if building.lot_rect().has_point(wall_tile):
			return building
	return null

## **One block's buildings, shown as what the block is now**, during the day rather than at dawn —
## day 11's market, boarded up ahead of her while she cannot see it (`ResistanceHappenings`). The
## same `City.condition_for()` the city's dawn dressing reads, for the buildings of `block` alone,
## and the same `mark_the_burnt_frontage()` after it, so a block boarded up around the building day
## 3's fire burned never boards up the burnt building itself.
func present_block(block: Vector2i, state: CityState) -> void:
	if _map == null:
		return
	var condition := City.condition_for(state.purpose_of(_map.plans_by_block(), block))
	for building in _buildings:
		if _map.lattice().block_of(building.lot_rect().position) == block:
			building.show_condition(condition)
	mark_the_burnt_frontage()

## Boards the neighbor's window for the rest of the run: the top floor's window
## (`Building.neighbor_window_floor()`) nearest above her own door (her building draws a window in every bay
## of an upper floor, so the bay nearest her door), on the one home-block `Building` the
## door notch actually stands in front of (`_home_door_building()`). Her own floor, the one the escape
## begins on, down the hall from her own door. Idempotent, so
## `ResistanceHappenings.start_day()` calling it every day from day 11 on costs nothing once it is
## set. That building's floors are fixed rather than rolled (`City.HOME_BUILDING_FLOORS`).
func board_neighbor_window() -> void:
	var building := _home_door_building()
	if not building or building.neighbor_window_bay() >= 0:
		return
	var door_centre_x := (_door_x_range.x + _door_x_range.y) * 0.5
	var best_bay := 0
	var best_distance := INF
	for bay in building.bays():
		if not building.has_window_at(building.neighbor_window_floor(), bay):
			continue
		var distance := absf(building.bay_centre_x(bay) - door_centre_x)
		if distance < best_distance:
			best_distance = distance
			best_bay = bay
	building.board_neighbor_window_at(best_bay)
	_trace.note("contact",
			"the neighbor's window is boarded at column %d, row %d (the top floor)"
			% [best_bay, building.neighbor_window_floor()])

## The one `Building` the door stands in front of, her own, as the city told it
## (`Building.is_her_building()`).
func _home_door_building() -> Building:
	for building in _buildings:
		if building.is_her_building():
			return building
	return null

## Swaps her street door to the sealed picture, live, the moment day 10's raid actually arrives
## (`ResistanceHappenings._maybe_raid()`, while she is out of sight of it) — the one day the city's
## own dawn read of the scars (`City._sync_home_door()`) is too early for, since the raid has not
## happened yet when it runs.
func seal_home_door() -> void:
	if _home_door:
		_home_door.picture = City.SEALED_DOOR_TEXTURE

## Puts every light in the city's houses out, or back on: the windows, doors and shops of each building and her
## own street door, which is a sprite of its own.
func switch_power(on: bool) -> void:
	for building in _buildings:
		building.switch_power(on)
	if _home_door:
		_home_door.switch_power(on)
