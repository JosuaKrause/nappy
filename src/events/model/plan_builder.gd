class_name PlanBuilder
extends RefCounted
## Builds one event's plan (`EventPlan`) at one tile on the map it is handed: a standing row faced
## out of the wall it backs against, a parked vehicle headed with the lane beside it, a man facing the ground his leaves lie on, a moving row given its route down the street it
## stands on, a plan sited only where the plans already standing leave it room, and where a built
## plan's body stands.
##
## **It is handed everything it asks**, so a test builds one over a hand-drawn map with stand-ins
## and no scene tree: the map, and two questions another class answers, each as a function. Whoever
## makes a builder names them (the game's are `EventInstance.mover_for` and
## `StreetInvalidation.room_around`, `tests/game_plan_builder.gd` for a suite); this file names
## neither of them. The row, the tile, the stream and the plans to keep room from are the question,
## handed per call. Every method is a function of what it is handed and the map, the one thing a
## call changes being the stream's position. Model: no node, and nothing held but what it is handed.

var _map: CityMap
## `(row: EventDef) -> Mover`: what stops the row as it moves.
var _walks_as: Callable
## `(candidate: EventPlan, already: Array[EventPlan]) -> float`: the candidate's room among the
## placed plans, `-INF` for none.
var _room_among: Callable
## Whether a route passes today's bodies (`without_todays_bodies()`).
var _passes_todays_bodies := false

## A builder over `map` that asks `walks_as` what stops a moving row and `room_among` the room a
## candidate has among placed plans.
func _init(map: CityMap, walks_as: Callable, room_among: Callable) -> void:
	_map = map
	_walks_as = walks_as
	_room_among = room_among

## **A builder like this one whose routes are not stopped by today's bodies** (`Mover.BODIES`
## cleared from what stops a row, its body's reach kept): a route laid on the map as the dawn left
## it. At dawn no body is on the map, so it builds what this one does; while she walks it keeps
## what was sited or is live from changing a unit's draw (`DawnDraw`).
func without_todays_bodies() -> PlanBuilder:
	var builder := PlanBuilder.new(_map, _walks_as, _room_among)
	builder._passes_todays_bodies = true
	return builder

## One candidate placement on a given tile, with its route built if it moves. `within`, where it
## has area, bounds a route along the street: it stops at the last tile inside it, as at a closure.
func build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator,
		within := Rect2i()) -> EventPlan:
	var at := _map.tile_to_world(tile)
	if not def.moves():
		var placed := EventPlan.new(def, at)
		if def.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
			# Backing in, so it faces *out* of the wall it is against: the box is the end that is
			# coming towards you and it has to be the end that is in the yard.
			placed.face(-Vector2(_map.pavement_inward(tile)))
		park_along(_map, placed)
		return placed
	match def.route().kind():
		RouteSpec.Kind.ALONG_STREET:
			var route := _along_street_path(tile, def, rng, within)
			# Nowhere to go from here; a "mobile" event that stands still is worse than
			# another roll of the dice.
			return null if route.is_empty() else EventPlan.new(def, at, route)
		_:
			return EventPlan.new(def, at)

## **Turns `plan` the way a parked vehicle stands on its street** (`parked_heading()`), for what
## `build()` sites and for the seals' vans, which `SealPlanner` places by itself.
static func park_along(map: WorldMap, plan: EventPlan) -> void:
	plan.face(parked_heading(map, plan.row(), plan.placed_at(), plan.faces()))

## **The heading of `row` standing at `at`**: where the row is a parked vehicle
## (`EventDef.is_parked_along_its_street()`), the way the traffic of the lane beside its sidewalk
## goes (`CrowdLanes.way_beside()`); `otherwise` for any other row, and for a vehicle standing where
## there is no one curb. A row with something lying on the ground ahead of it (`LookSpec.with_ground_ahead()`)
## is headed the way that has ground for it (`_way_with_ground_ahead()`). The one rule either heading is decided by, asked for a plan
## (`park_along()`) and for an event placed with none (`EventSpawner.spawn()`, day 7's task van and
## the raid's vans at her door); it draws nothing, so a seed's day is the same day.
static func parked_heading(map: WorldMap, row: EventDef, at: Vector2, otherwise: Vector2) -> Vector2:
	if row.body().fills_as() != &"" and SidewalkFilling.of(row.body().fills_as()).turns():
		return _toward_the_nearer_junction(map, at, otherwise)
	if row.look().has_ground_ahead():
		return _way_with_ground_ahead(map, row, at)
	if not row.is_parked_along_its_street():
		return otherwise
	var way := CrowdLanes.way_beside(map, map.world_to_tile(at))
	return way if way != Vector2.ZERO else otherwise

## The way along its street from `at` to the junction that is nearer, which is where the market stall's front looks; on open
## ground the way to the nearer side of its block, and `otherwise` in a junction box.
static func _toward_the_nearer_junction(map: WorldMap, at: Vector2, otherwise: Vector2) -> Vector2:
	var offsets := map.corridor_offsets(map.world_to_tile(at))
	if offsets.x >= 0 and offsets.y >= 0:
		return otherwise
	var vertical := offsets.x >= 0
	var crossing := map.lattice().cross_streets(vertical)
	var along := at.y if vertical else at.x
	var before := crossing.index_at_px(along)
	var is_nearer_the_one_before := along - crossing.end_px(before) < crossing.start_px(before + 1) - along
	if vertical:
		return Vector2.UP if is_nearer_the_one_before else Vector2.DOWN
	return Vector2.LEFT if is_nearer_the_one_before else Vector2.RIGHT

## **The way along its street that has ground for what lies ahead of it** (`BodyStance.ground_ahead()`), so that it
## never lies on the road, in a wall or round a tree: the way the traffic of the lane beside it goes, or the other. Where
## there is no one curb, on a corner or in a park, the first of the four ways that has. The first way asked where none has.
static func _way_with_ground_ahead(map: WorldMap, row: EventDef, at: Vector2) -> Vector2:
	var beside := CrowdLanes.way_beside(map, map.world_to_tile(at))
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	if beside != Vector2.ZERO:
		ways = [beside, -beside]
	for way in ways:
		if has_ground_ahead(map, BodyStance.of(map, row, at, way)):
			return way
	return ways[0]

## Whether what lies ahead of a body standing as `stance` has the ground it needs: every tile under it can be walked, is
## no road and lies on a street as the body does, or off one as it does, and nothing of the city's own stands there, a
## street's tree or a park's among it (`WorldMap.has_something_of_its_own_on()`).
static func has_ground_ahead(map: WorldMap, stance: BodyStance) -> bool:
	var ground := stance.ground_ahead()
	var on_a_street := map.is_street(map.world_to_tile(stance.center()))
	var first := map.world_to_tile(ground.position)
	var last := map.world_to_tile(ground.end - Vector2.ONE)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			var tile := Vector2i(x, y)
			if not map.is_walkable(tile) or map.is_street(tile) != on_a_street \
					or map.is_carriageway(tile) or map.is_crossing(tile):
				return false
	return not map.has_something_of_its_own_on(ground)

## **The heading of `row` stood at `at` with no plan**: `parked_heading()` with the way a body faces
## when nothing sited it, to the right. The one answer for an event placed by hand
## (`EventSpawner.spawn()`) and for whoever asks where such a body will stand before it is placed
## (`ResistanceDirector`'s task van).
static func unplanned_heading(map: WorldMap, row: EventDef, at: Vector2) -> Vector2:
	return parked_heading(map, row, at, Vector2.RIGHT)

## The placement a recipe or a planner puts at one site, or null: the candidate `build()` sites on
## `tile` that the handed room among placed plans (the game's `StreetInvalidation.room_around()`)
## leaves room for among `already`. The one entry point a
## planner and `SceneRecipeRuntime` share: an authored scene's row keeps the day's spacing. The
## scheduler's own loop and her walk's siting (`WalkSiting`) do not call it: a day asks the day's rules
## (`StreetInvalidation`), which ask `StreetInvalidation.room_around()` among many more rules and set the candidate's
## role, so routing the loop through this would change what the day places.
func place_at(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator,
		already: Array[EventPlan]) -> EventPlan:
	var candidate := build(def, tile, rng)
	if not candidate or float(_room_among.call(candidate, already)) == -INF:
		return null
	return candidate

## Where a placement's body stands once it is built (`BodyStance.of_plan()`), which is where
## a waiting guard's band stands and where he notices her from (`OneNoticeRule`).
func body_stands_at(plan: EventPlan) -> Vector2:
	return BodyStance.of_plan(_map, plan).center()

## Distance in tiles from a tile to the edge of the map along a direction, less a
## one-block margin so a route always ends inside the city rather than against the wall.
func room_along(tile: Vector2i, direction: Vector2i) -> int:
	var margin := _map.lattice().cross_streets(direction.y != 0).period()
	var room := 0
	if direction.x > 0:
		room = _map.size_in_tiles().x - 1 - tile.x
	elif direction.x < 0:
		room = tile.x
	elif direction.y > 0:
		room = _map.size_in_tiles().y - 1 - tile.y
	else:
		room = tile.y
	return maxi(0, room - margin)

## A route down the corridor the tile sits on, for traffic and for anyone walking a dog.
##
## Direction is a coin flip *between the directions that have room*, and the length is
## clamped to what actually fits. Clamping the endpoint to the map bounds instead — the
## first version — parked every long route hard against the city wall, which put the fire
## the engine leaves behind out on the boundary every single time.
func _along_street_path(tile: Vector2i, def: EventDef,
		rng: RandomNumberGenerator, within := Rect2i()) -> PackedVector2Array:
	var vertical_corridor := _map.corridor_offsets(tile).x >= 0
	var forward := Vector2i.DOWN if vertical_corridor else Vector2i.RIGHT
	var backward := -forward

	var most := def.route().tiles(vertical_corridor)
	var forward_room := room_along(tile, forward)
	var backward_room := room_along(tile, backward)
	var along := forward
	var room := forward_room
	# Prefer whichever way fits the whole route; if both do, or neither, flip a coin.
	if backward_room > forward_room and backward_room >= most:
		along = backward
		room = backward_room
	elif forward_room >= most and backward_room >= most:
		if rng.randf() < 0.5:
			along = backward
			room = backward_room
	elif backward_room > forward_room:
		along = backward
		room = backward_room
	# A car at its real size has no choice of its way: it drives the way of the lane it stands in. The others take theirs by
	# the draw until theirs is installed, since every day's and the escape's plan follows from which ways are refused.
	var lane := _lane_it_drives_in(tile, vertical_corridor) if def.drives_at_its_real_size() else -1
	if lane >= 0:
		along = forward if CrowdLanes.road_direction(_map.lattice().streets(vertical_corridor), lane) > 0.0 \
				else backward
		room = room_along(tile, along)

	var length := mini(most, room)
	# Stop short of anything that stops the row (`CityMap.passable()`, as it moves: a closure's
	# barrier, a seal, a body standing today) rather than walking or driving through it — and short
	# of a calm zone's absorbed corridor as well. A corridor that ends in a park is not a corridor a
	# delivery van can drive down, and unlike a closure there is nothing there to hit: the route
	# would simply cross the grass. And short of the edge of `within`, where one is handed.
	var from_a_street := _map.is_street(tile)
	var walks_as: Mover = _walks_as.call(def)
	var mover := _as_it_stops(walks_as)
	var bounded := within.has_area()
	for step in range(1, length + 1):
		var next := tile + along * step
		if not _map.passable(next, mover) or (from_a_street and not _map.is_street(next)) \
				or (bounded and not within.has_point(next)):
			length = step - 1
			break
	if length <= 0:
		return PackedVector2Array()

	# And never *finish* jammed against the city wall. `room_along` keeps a period's margin from
	# the boundary, which is enough on its own — but the truncation above can cut a route down to
	# almost nothing, and a route that starts near the edge and is cut short finishes there. What
	# that costs is stated on the loop below: a fire engine leaves its fire wherever it stops, and
	# a fire on the boundary was the bug that put this margin here in the first place. Refusing is
	# a re-roll; `tests/test_events_scheduler.gd`'s `_test_along_street_paths_stay_in_bounds`
	# checks it over all fourteen days.
	var finish := tile + along * length
	var edge := _map.lattice().cross_streets(along.y != 0).period()
	var at_end: int = finish.x if along.x != 0 else finish.y
	var limit: int = _map.size_in_tiles().x if along.x != 0 else _map.size_in_tiles().y
	if at_end < edge or at_end > limit - edge:
		return PackedVector2Array()

	var from := _map.tile_to_world(tile)
	var to := _map.tile_to_world(finish)
	if lane >= 0:
		var street := _map.lattice().streets(vertical_corridor)
		var axis := Vector2.AXIS_X if vertical_corridor else Vector2.AXIS_Y
		var line := CrowdLanes.lane_centre(street, CrowdLanes.corridor_at(street, from[axis]), lane)
		from[axis] = line
		to[axis] = line
	return PackedVector2Array([from, to])

## The lane of the carriageway `tile` names in the street it lies on, for a car that drives down it: -1 on the middle tile
## of a road of three, on a sidewalk and off the streets.
func _lane_it_drives_in(tile: Vector2i, vertical_corridor: bool) -> int:
	var offsets := _map.corridor_offsets(tile)
	var offset := offsets.x if vertical_corridor else offsets.y
	return offset if offset in _map.lattice().streets(vertical_corridor).road_lanes() else -1

## `mover` as this builder's routes are stopped: as it is, or with today's bodies left out where
## the builder passes them (`without_todays_bodies()`).
func _as_it_stops(mover: Mover) -> Mover:
	if not _passes_todays_bodies or not mover.is_blocked_by(Mover.BODIES):
		return mover
	var layers := mover.layers_blocked() & ~Mover.BODIES
	if is_zero_approx(mover.body_reach()):
		return Mover.of(layers)
	return Mover.new(layers, mover.body_reach())
