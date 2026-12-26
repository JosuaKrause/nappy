class_name LaneMover
extends Node2D
## The lane movement a walker and a car share, with none of what makes it a member of the crowd.
##
## Movement is lane-following, not pathfinding. A mover belongs to one corridor lane at a time,
## advances along it, and steers toward the lane's centre rather than being pinned to it — which is
## what lets a walker round a corner without teleporting a half-tile sideways when it changes lane.
##
## **A walker and a car are one mover with two strategies.** What both kinds share — the lane state,
## the look-ahead, the held step, placement and recycling, the junction and queue questions, the
## heading and the velocity — is here, and never asks which kind it is; what only one kind does is
## its `_strategy`, a `WalkerStrategy` or a `CarStrategy` that `_take_kind()` installs
## (`LaneStrategy` says what it is asked). The per-frame inputs `Crowd` works out for the cars
## and for the walkers at a door it tells the mover through its lane (`Lane`'s events), which
## keeps them as fields.
##
## **The mover has no picture, no excitement and no halo.** `CrowdAgent` is the crowd member built on
## it: it adds the field it contributes to the baby's meter, the halo and caret that warn of it, and
## the drawing, and answers six hooks that do nothing here: `_entry_picture_clearance()`, beside the
## placement code that asks it, and at the foot of this file `_kind_installed()`,
## `restart_the_picture()`, `advance_the_picture()`, `_dress()` and `end_the_frame()`.

enum Kind { WALKER, CAR }

## How fast an agent closes on its lane centre. Slow enough that a corner reads as a turn.
const STEER_SPEED := 90.0
## How far ahead an agent looks for a street it cannot travel, and how far down a street it
## checks before turning into one, in tiles — the widest street's width plus a tile, so a probe
## fired from *anywhere* inside any junction clears it and lands on the street beyond. For the scans
## that walk tile by tile; see `_look_ahead()`.
##
## **A probe that only just clears the obstruction turns at the far edge of the junction**, and a
## turn takes the coordinate the agent had *along* its old corridor and makes it the one it has
## *across* the new one — so turning at the far edge drops a car onto the pavement band and it
## spends the next three tiles steering back to its lane. Rare with a handful of closures a day;
## constant once every calm zone has four dead-end arms on it. Seeing it a street early and turning
## in the middle of the junction is what `WalkerStrategy._can_turn_here` is for.
static func _tiles_looked_ahead(lattice: StreetLattice) -> int:
	return lattice.widest_street() + 1

## The same distance in px, for the probes: the widest street and a tile of the block beyond it.
static func lookahead(lattice: StreetLattice) -> float:
	return maxf(lattice.up().width_px(), lattice.across().width_px()) + Tuning.TILE_SIZE

## What `Lane.blocked_in()` answers where nothing within the look-ahead is in the way: more tiles
## than any look-ahead reaches.
const NOTHING_AHEAD := 1 << 20

## Which kind of agent this is, asked through `is_car()` and `Lane.kind()`. A walker until
## `_take_kind()` is told another: by `CrowdAgent`'s constructor, and by `setup()` and
## `setup_at()`.
var _kind := Kind.WALKER

## Takes up `value` as this agent's kind and installs that kind's `_strategy`, so the agent has
## that kind's rules from then on. Taking the kind it already has changes nothing: a fresh
## strategy would drop a walker's hold on a hut without letting go of it.
func _take_kind(value: Kind) -> void:
	if value == _kind and _strategy:
		return
	_kind = value
	_install(CarStrategy.new(self) if value == Kind.CAR else WalkerStrategy.new(self))
	_kind_installed()

## Whether this agent is a car rather than a walker: the one question about its kind that anything
## outside the crowd asks of it (the day director's tally, the developer's rigs and readouts).
func is_car() -> bool:
	return _kind == Kind.CAR

## What only this agent's kind does on the lanes — `WalkerStrategy` or `CarStrategy`, installed by
## `_take_kind()`. Everything here that differs between a walker and a car asks it. See
## `LaneStrategy`.
var _strategy: LaneStrategy

## This agent's own ground shape, a point for a walker, and for a car the ground it stands on as its street
## shows it (`CarStrategy.ground_shape()`). Read for the room the agent takes beside
## others and the tiles it stands on, and for the ovals that are its shadow under `--polygon-shadows`;
## the long shadow it casts otherwise is rendered from its model (`AgentLook.cast_on()`) and reads no
## shape. There is no body for either. It is the ground a car takes up, not what it hits:
## `will_be_lethal()`'s strike box (the front half of that ground) is the lethal rectangle, since lethal is not noise (M61).
var _shape: GroundShape

## This agent's own ground shape (`GroundShape`): the live one it took at its setup, not a copy,
## for the room it takes and its ovals under `--polygon-shadows`. Null before a setup.
func shape() -> GroundShape:
	return _shape

## The box this agent lives in, held by reference and moved by `Crowd`. Leaving the box is what
## recycles an agent — not leaving the map. See `CrowdField`.
var _field: CrowdField

## What the screen shows, held by reference and handed in by `Crowd` — the camera the stretch's
## recycling keeps out of sight of, and the box `CrowdAgent` draws within. Null for an agent built by
## hand, which then has no camera to be out of view of and no screen to be off. See `CrowdView`.
var _view: CrowdView = null

## Where the other cars are, by lane, so a turn can look before it commits. Held by reference and
## refilled once a frame by `Crowd`; null for an agent built by hand in a test, which then turns
## the way it always did. See `TrafficIndex`.
var _traffic: TrafficIndex

## Where today's seals have left ground this agent could get into and not out of, or `null` for an
## agent built by hand in a test, which then treats every street as somewhere it can leave. Held by
## reference and shared with the rest of the crowd, since it is a fact about the day's map rather
## than about anybody standing on it — see `CrowdPockets`.
var _pockets: CrowdPockets = null

## Which tiles nothing stops a crowd body on, shared with the rest of the crowd: what a look-ahead
## asks before it asks its kind about each tile it scans. Null for an agent built by hand in a test,
## which then asks its kind about every tile. See `ClearGround`.
var _ground: ClearGround = null

## Whether the crowd holds new cars (`CarEntryHold`), shared with the rest of the crowd. Null for an
## agent built by hand in a test, which then re-enters as it always did.
var _entry_hold: CarEntryHold = null

## Whether this car met the hold when it would have been recycled and waits for the crowd to park
## it (`Crowd._park_the_held_cars()`).
var _held_back := false

## Clear road to the back of the car in front, in px, or INF when there is nobody ahead.
## Written once per physics frame by `Crowd`: the
## neighbour search is one pass over the whole crowd, not one per agent.
var _gap_ahead := INF

## How fast the car that gap is measured to is going, or 0.0 when there is nobody ahead. Written
## beside `_gap_ahead` and by the same pass, because the two are only ever asked together: a gap is
## a distance and *do not block the box* is a question about whether that distance is opening.
var leader_speed := 0.0

## Distance to the stop line of a junction this car has to give way at, or `INF` when it has
## right of way. Written once per physics frame by `Crowd._give_way_at_junctions()`, because
## whose turn it is at a box is a question about the pair of them and not about either one.
var junction_hold := INF

## Distance to the stop line of a checkpoint gate this car has to give way at, or `INF` when there
## is none ahead or it is raised. Written once per physics frame by `Crowd._stop_for_gates()`,
## the same shape `junction_hold` already is — see `CarStrategy._give_way()` for why the two, and the zebra's
## own stop line, all compose by taking the lowest speed rather than each owning a brake.
var gate_hold := INF

## The checkpoint hut standing in front of this walker right now, or `null` for none — written once
## per frame by `Crowd._hold_walkers_at_doors()`, which owns the geometry, the same shape
## `gate_hold` already is for a car. Null for a car, for an agent built by hand in a test, and on
## every day before the region wall stands.
var door_ahead: WalkerDoorHold = null

## And how far along this walker's own line of travel that hut is, or `INF` for none. Written
## beside `door_ahead` and only ever read together with it.
var door_ahead_along := INF

var _map: CityMap
## The map's own (`CityMap.lattice()`), kept beside it since every mover asks its street each tick.
var _lattice: StreetLattice
## How far it looks ahead, in tiles and px (`_tiles_looked_ahead()`), worked out once where it is handed
## its map since every strategy asks it each tick.
var _lookahead_tiles := 0
## The sections of the streets its lane runs along and of the ones that cross it, for its direction.
var _street_now: StreetSection
var _crossing_now: StreetSection
var _lookahead_px := 0.0
## **The tile it last asked its map's grid about and the ground that tile covers, in px** (`_hold_the_tile_of()`): a body is in
## one tile for many ticks, and whether a place is still in it is one look at a rect, where the grid is asked
## several times a tick for every agent otherwise. No ground at all until it asks, and after it is handed a map.
var _tile := Vector2i.ZERO
var _tile_ground := Rect2()
## The corridor its lane is crossing, `-1` in the block between two, and the stretch of its lane that is true of, from
## the first px to the one past the last (`Lane.corridor_crossed()`). An empty stretch until it is asked, and after it
## turns onto the other axis (`_face()`).
var _crossed := -1
var _crossed_from := INF
var _crossed_to := -INF
## The box ahead (`_box_ahead()`), the ground along the street it holds for and the way it was asked for.
var _box := -1
var _box_from := INF
var _box_to := -INF
var _box_direction := 0.0
## Its own RNG, seeded from the day and its own index. Per-agent rather than shared so a
## turn taken at a junction cannot depend on the order agents happen to reach junctions in
## — which frame timing would otherwise decide.
var _rng := RandomNumberGenerator.new()

## True when travelling along a vertical corridor, i.e. moving in Y.
var _vertical := false
var _corridor := 0
var _lane := 0
var _direction := 1.0
var _speed := 60.0
var _lane_centre := 0.0
## The junction the agent is currently inside, so a turn is rolled once per junction and
## not once per frame for as long as it takes to cross one.
var _junction := -1

## The turn this car has committed to, or null. Cars only; a walker still swaps its axis where it
## stands, because a person turning a corner *is* a body that can change direction in a stride and
## has no lane, no queue and no length to swing round. See `CarTurn`.
##
## Committed to before the arc begins rather than when it does: the whole of it — the ground it
## sweeps and the room in the lane it lands in — is checked once, up front, and nothing revisits the
## decision afterwards. A turn that cannot be made is never started.
var _turn: CarTurn = null
## How much straight lane is left before the arc begins, in px. The car drives its own lane for
## this much and then curves, so the approach is ordinary travel with every ordinary rule on it.
var _turn_run_up := 0.0
## The junction box it turned in off another street, for as long as some of it is still inside; `(-1, -1)` for none.
var _turned_in := Vector2i(-1, -1)

## The speed this agent wants to be doing. A car brakes toward 0 for a crossing somebody is
## waiting at and accelerates back to `_cruise` afterwards; walkers never use it.
var _cruise := 60.0
## A sidestep held for a moment after being walked into: how far across its own corridor, and how
## long is left on it. See `step_aside()`.
## The way ahead, and the state it was worked out for. See `_look_ahead`.
var _scan_at := Vector2i(-9999, -9999)
var _scan_vertical := false
var _scan_direction := 0.0
## The bodies that way was worked out over (`WorldMap.obstruction_version()`), and whether one holds this agent where it
## stands on this tick (`_keep_out_of_a_body()`).
var _scan_bodies := -1
var _held_by_a_body := false
## Tiles to the first thing this agent cannot pass, or `NOTHING_AHEAD` for a clear road.
var _blocked_in := NOTHING_AHEAD

var _detour := 0.0

## Seconds this agent has left of the stride it owes its last about-face. See `_turn_round()`.
var _turn_back_hold := 0.0

## For how many ticks nothing has to be decided for it, and whether it lays such plans at all (`Crowd.use_plans()`).
## See `step()`.
var _plan := LanePlan.new()
var _uses_plans := true

## **What a lane strategy and the crowd may ask of a lane mover, and tell it.** The mover's lane state
## (its axis, corridor, lane, direction, speed, turn and the rest) is its own; this is the narrow view
## it builds over it (`LaneMover.lane()`) and hands each strategy. The strategies, which are the
## mover's two halves by kind, ask it questions and report what happened to it as events (joining a
## lane, a turn landing, a detour taken) and never write its fields one at a time. An inner class,
## because it is the mover's own view of itself.
class Lane:
	extends RefCounted
	var _of: LaneMover

	func _init(mover: LaneMover) -> void:
		_of = mover

	# ------------------------------------------------------------------ questions ---

	func is_vertical() -> bool:
		return _of._vertical

	func corridor_index() -> int:
		return _of._corridor

	func lane_index() -> int:
		return _of._lane

	func direction() -> float:
		return _of._direction

	func lane_centre() -> float:
		return _of._lane_centre

	func junction_index() -> int:
		return _of._junction

	func detour() -> float:
		return _of._detour

	func turn() -> CarTurn:
		return _of._turn

	## Whether it is on a turn's arc, past the run-up that comes first.
	func is_in_the_arc() -> bool:
		return _of._is_in_the_arc()

	func turn_run_up() -> float:
		return _of._turn_run_up

	## Whether it turned into its street in the junction it is still coming out of.
	func has_just_turned_in() -> bool:
		return _of._turned_in.x >= 0

	func cruise_speed() -> float:
		return _of._cruise

	func blocked_in() -> int:
		return _of._blocked_in

	func shape() -> GroundShape:
		return _of._shape

	func map() -> CityMap:
		return _of._map

	## How far it looks ahead, in px (`LaneMover.lookahead()`).
	func lookahead() -> float:
		return _of._lookahead_px

	## `LaneMover._tiles_looked_ahead()` for its lane's lattice.
	func lookahead_tiles() -> int:
		return _of._lookahead_tiles

	## How the streets of its lane's direction are laid out.
	func street() -> StreetSection:
		return _of._street_now

	## How the streets that cross its lane are laid out: where the junctions lie along it.
	func crossing_street() -> StreetSection:
		return _of._crossing_now

	## Which of the streets that cross its lane it is on the road of or comes to next (`GiveWay.box_index()`).
	func box_ahead() -> int:
		return _of._box_ahead()

	## The corridor it stands in of the streets that cross its lane, or `-1` in the block between two:
	## `CrowdLanes.corridor_at()` where it stands, asked of every walker every tick, so the street is asked only when
	## it leaves the corridor or the block it was in.
	func corridor_crossed() -> int:
		var along := _of.position.y if _of._vertical else _of.position.x
		if along < _of._crossed_from or along >= _of._crossed_to:
			_of._cross_at(along)
		return _of._crossed

	## How many ticks of `covered` px along its lane, more than none, leave it in the tile its look-ahead was worked out in and
	## in the corridor or the block it is in, a hair short of the edge: on so many nothing on its way has it decide anything,
	## and the tick that takes it over the edge is a whole one. None for one who has not looked ahead from where it stands.
	func ticks_on_this_ground(covered: float) -> int:
		if not _of._tile_ground.has_point(_of.position) or _of._scan_at != _of._tile \
				or _of._scan_vertical != _of._vertical or _of._scan_direction != _of._direction:
			return 0
		var along := position_along()
		var ground := _of._tile_ground
		var room := 0.0
		if _of._direction > 0.0:
			room = minf(ground.end.y if _of._vertical else ground.end.x, _of._crossed_to) - along
		else:
			room = along - maxf(ground.position.y if _of._vertical else ground.position.x, _of._crossed_from)
		return maxi(0, floori((room - SeparationPass.A_HAIR) / covered))

	func kind() -> Kind:
		return _of._kind

	func strategy() -> LaneStrategy:
		return _of._strategy

	## The distance to the thing ahead that holds it, or `INF`; and how fast that leader goes.
	func gap_ahead() -> float:
		return _of._gap_ahead

	func leader_speed() -> float:
		return _of.leader_speed

	func junction_hold() -> float:
		return _of.junction_hold

	func gate_hold() -> float:
		return _of.gate_hold

	## The checkpoint hut in front of this walker and how far along its line it stands.
	func door_ahead() -> WalkerDoorHold:
		return _of.door_ahead

	func door_ahead_along() -> float:
		return _of.door_ahead_along

	## Where it stands along its axis, and across it, in px. Written out rather than asking the
	## mover's own `_along()` and `_cross()`, since the strategies ask them many times a tick for
	## every agent and a member read is cheaper than a second call.
	func position_along() -> float:
		return _of.position.y if _of._vertical else _of.position.x

	func position_across() -> float:
		return _of.position.x if _of._vertical else _of.position.y

	## The tile `distance` away along an axis that is vertical or not, the way `direction_along`
	## points, from where it stands or, when `from` is not `Vector2.INF`, from `from`.
	func tile_ahead(vertical: bool, direction_along: float, distance: float,
			from: Vector2) -> Vector2i:
		var origin := _of.position if from == Vector2.INF else from
		var offset := Vector2(0.0, direction_along * distance) if vertical \
				else Vector2(direction_along * distance, 0.0)
		return _of._map.world_to_tile(origin + offset)

	## Whether the street segment `tile` is on is shut to it today, the way a hard blocker is.
	func street_is_shut_at(tile: Vector2i) -> bool:
		return _of._segment_is_shut(tile)

	## How many tiles on from `from`, a `step` each and `limit` at the most, `ClearGround` answers clear for this agent's kind:
	## none without one to ask.
	func clear_tiles(from: Vector2i, step: Vector2i, limit: int) -> int:
		if _of._ground == null:
			return 0
		return _of._ground.clear_run(_of._strategy.clear_ground_kind(_of._vertical), from, step, limit)

	## Whether it stands somewhere it could have got to on its own.
	func stands_on_a_street() -> bool:
		return _of._stands_on_a_street()

	## Whether it is far enough from the camera that taking it away cannot be seen.
	func is_out_of_view() -> bool:
		return _of._out_of_view()

	## Whether it has walked out of the patch of city that is being simulated.
	func has_left_the_field() -> bool:
		return _of._has_left_the_field()

	# --------------------------------------------------------------------- events ---

	## It starts in a lane: travelling `direction_along` an axis that is vertical or not, in the lane
	## `lane` of corridor `corridor`, at `pace`. A morning's choice.
	func start_in_a_lane(vertical: bool, corridor: int, lane: int, direction_along: float,
			pace: float) -> void:
		_of._face(vertical)
		_of._corridor = corridor
		_of._lane = lane
		_of._direction = direction_along
		_of._speed = pace

	## It enters lane `lane` of the corridor it is in, at `pace`: a recycled body at a stretch's end.
	func enter_a_lane(lane: int, pace: float) -> void:
		_of._lane = lane
		_of._speed = pace
		_of.end_the_plan()

	## It has turned round and now keeps to `lane`, with that lane's centre line.
	func turn_round_into(lane: int) -> void:
		_of._lane = lane
		_of._lane_centre = _of._lane_centre_here()
		_of.end_the_plan()

	## It keeps to `lane` of its street from here on, whose line is at `line` across it, and steers over to
	## it: a walker at a precinct's end. The line is handed in, since it is the one the lane has further
	## on and not where the mover stands.
	func step_over_to(lane: int, line: float) -> void:
		_of._lane = lane
		_of._lane_centre = line
		_of.end_the_plan()

	## **It turns into a corridor**: a walker's corner or a car's landing. It now travels along an axis
	## that is vertical or not, `direction_along` corridor `corridor`, in lane `lane` (a negative one
	## is the pavement nearest where it stands once turned), on that lane's centre line, and is inside
	## the junction of corridor `from_corridor`, so it rolls no second turn before clearing the first;
	## any sidestep it was making is dropped, since a detour means nothing in another corridor. One
	## call, so the order of the parts cannot drift.
	func turn_into(vertical: bool, corridor: int, direction_along: float, lane: int,
			from_corridor: int) -> void:
		_of._face(vertical)
		_of._corridor = corridor
		_of._direction = direction_along
		_of._lane = lane if lane >= 0 else CrowdLanes.nearest_sidewalk(_of._street_now, corridor,
				_of._cross())
		_of._lane_centre = _of._lane_centre_here()
		_of._forget_the_detour()
		_of._junction = from_corridor

	## It has turned into its street in the junction `box`.
	func come_round_a_corner_in(box: Vector2i) -> void:
		_of._turned_in = box

	## It is inside the junction of corridor `corridor`.
	func be_in_junction(corridor: int) -> void:
		_of._junction = corridor

	## It has left the junction it was in.
	func leave_the_junction() -> void:
		_of._junction = -1

	## It eases its speed toward `wanted` by at most `step`.
	func ease_speed_toward(wanted: float, step: float) -> void:
		_of._speed = move_toward(_of._speed, wanted, step)

	## It goes no faster than `limit`.
	func limit_speed_to(limit: float) -> void:
		_of._speed = minf(_of._speed, limit)

	## It drives `distance` straight on down its lane, the way it points.
	func drive_on(distance: float) -> void:
		_of._set_along(_of._along() + distance * _of._direction)

	## It drives `travel` of its straight run-up before a turn's arc begins and answers how much of
	## `travel` is left: along its lane, steering across toward the lane's centre line and any detour off it.
	func drive_the_run_up(travel: float, delta: float) -> float:
		var straight := minf(travel, _of._turn_run_up)
		drive_on(straight)
		_of._set_cross(move_toward(_of._cross(), _of._lane_centre + _of._detour, STEER_SPEED * delta))
		_of._turn_run_up -= straight
		return travel - straight

	## The straight run-up left before its arc is `by` px longer, or shorter for less than nothing.
	func lengthen_the_run_up(by: float) -> void:
		_of._turn_run_up += by

	## It walks across its lane to `target`, kept within `band`.
	func detour_to_within(target: float, band: Vector2) -> void:
		_of._keep_off_its_line(clampf(target, band.x, band.y) - _of._lane_centre)

	## It keeps `by` px off its lane's centre line, less than nothing toward the low side of its street.
	func keep_off_its_line(by: float) -> void:
		_of._keep_off_its_line(by)

	## It walks straight again.
	func end_the_detour() -> void:
		_of._keep_off_its_line(0.0)

	## What it looked at ahead is stale, so the next look-ahead scans afresh.
	func look_ahead_afresh() -> void:
		_of._scan_at = Vector2i(-9999, -9999)
		_of.end_the_plan()

	## A hut stands `along` its line ahead of it.
	func see_a_door_ahead(hut: WalkerDoorHold, along: float) -> void:
		_of.door_ahead = hut
		_of.door_ahead_along = along
		_of.end_the_plan()

	## No hut stands ahead of it.
	func clear_the_door_ahead() -> void:
		_of.door_ahead = null
		_of.door_ahead_along = INF

	## It is held `gap` behind a leader going `leader_pace`.
	func follow_at_a_gap(gap: float, leader_pace: float) -> void:
		_of._gap_ahead = gap
		_of.leader_speed = leader_pace

	## Nothing is ahead of it: no gap, no leader's speed.
	func clear_what_is_ahead() -> void:
		_of._gap_ahead = INF
		_of.leader_speed = 0.0

	## It is placed `at` along its axis, where it stands across unchanged: a jump outside its own
	## step, so its move stands there too.
	func be_placed_along(at: float) -> void:
		_of._set_along(at)

	## It is placed at `point`: a jump outside its own step, so its move stands there too.
	func be_placed_at(point: Vector2) -> void:
		_of.position = point
		_of.place_its_move()

	## It is placed `along` its axis on its lane's centre line: a jump outside its own step, so its
	## move stands there too.
	func be_placed_on_its_lane_at(along: float) -> void:
		_of._set_along(along)
		_of._set_cross(_of._lane_centre)

	## It turns round where it stands, unless it is still walking off the stride its last
	## about-face costs (`LaneMover._turn_round()`).
	func turn_round_where_it_stands() -> void:
		_of._turn_round()

	## It leaves the field and comes back in elsewhere (`LaneMover._recycle()`), or, on a stretch
	## where she can see it, turns round instead.
	func be_recycled() -> void:
		_of._recycle()

	# ------------------------------------------------------- what the crowd finds ---
	# What `Crowd` works out once a tick over the pair of them or over the street, and tells the car:
	# whose turn it is at a box, a gate down ahead, somebody near its road.

	## The crowd found a junction box ahead that it has to give way at, with the stop line
	## `distance` ahead of it (`Crowd._give_way_at_junctions()`).
	func find_a_junction_to_hold_at(distance: float) -> void:
		_of.junction_hold = distance

	## The crowd found no junction box ahead that it has to give way at: it has the right of way,
	## or is near none.
	func find_no_junction_to_hold_at() -> void:
		_of.junction_hold = INF

	## The crowd found a lowered checkpoint gate ahead that it has to stop for, with the stop line
	## `distance` ahead of it (`Crowd._stop_for_gates()`).
	func find_a_gate_to_hold_at(distance: float) -> void:
		_of.gate_hold = distance

	## The crowd found no gate ahead that it has to stop for.
	func find_no_gate_to_hold_at() -> void:
		_of.gate_hold = INF

## Stepped on the physics tick, inside the crowd's own (`step()`), so it is drawn interpolated
## between two ticks as she and the events are, and moves as smoothly as they do on a screen drawing
## faster than thirty frames a second. It inherits the setting from `City`'s shared, y-sorted
## `Entities` node it is added under (`City.add_entity()`). Placed before it enters the tree, so the
## first frame draws it where it stands rather than gliding in from the origin; every later jump is
## reset where it is made (`_recycle()`, `WalkerStrategy._emerge_from_the_hut()`).
func _ready() -> void:
	reset_physics_interpolation()

## On its map's list of moves (`WorldMap.list_move()`) while it is in the world, so a pass over
## every mover's proposal sees it.
func _enter_tree() -> void:
	if _map:
		_map.list_move(_move, position)

func _exit_tree() -> void:
	if _map:
		_map.unlist_move(_move)

func _init() -> void:
	_install(WalkerStrategy.new(self))

## Half the length of the body along its line of travel, which enters a junction box first and
## leaves it last.
func nose() -> float:
	return _nose

## Hands the mover what the crowd gives every agent it makes: the day's traffic, its pockets, what
## the screen shows and what it charges its time to, and the strategy what it works with.
func use_crowd_parts(day_traffic: TrafficIndex, day_pockets: CrowdPockets, screen: CrowdView,
		charge_to: CrowdTiming, clear_ground: ClearGround = null) -> void:
	_traffic = day_traffic
	_pockets = day_pockets
	_ground = clear_ground
	_view = screen
	frame_timing = charge_to
	_hand_the_strategy_its_parts()

## Says whether it goes on by plans while nobody sees it (`step()`). It walks and drives the same either way.
func use_plans(now: bool) -> void:
	_uses_plans = now

## Hands the mover the crowd's hold on new cars, which a recycle asks of it.
func use_entry_hold(hold: CarEntryHold) -> void:
	_entry_hold = hold

## Whether this car was recycled while the crowd held new cars, so it stands where it left the
## crowd's box and is to be parked.
func is_held_back() -> bool:
	return _held_back

## Whether nobody can see this agent now: what a car is parked on (`Crowd.hold_new_cars()`).
func is_out_of_sight() -> bool:
	return _out_of_view()

## Re-enters this car at the edge of the crowd's box, out of view, once it is back in the world:
## the recycle that parking put off.
func re_enter() -> void:
	_held_back = false
	_recycle()

## **Leaves the crowd because an event took it** (`Crowd.give_up_the_walker_at()`), through the one
## recycle path every way a body leaves goes through (`_recycle()`), so the slot and the door hold it had
## are given back by the function that always gives them back (`LaneStrategy.on_recycled()`), and it
## comes back in at the field's edge **in a new coat** (`_dress()`, as a fresh placement rolls one), so
## the person taken does not walk back in. The crowd's count stays the day's.
func be_given_up() -> void:
	_recycle()
	_dress()

## Whether this body is held inside a checkpoint hut and not drawn (`LaneStrategy.is_held_at_a_door()`).
func is_held_at_a_door() -> bool:
	return _strategy.is_held_at_a_door()

## Hands the strategy the collaborators its lane work uses every frame and that never change under it
## (the map, the crowd's field, the day's traffic and pockets, its own random stream and held move),
## so it holds them rather than asking for each one again every time it needs it.
func _hand_the_strategy_its_parts() -> void:
	_strategy.take_parts(_map, _field, _traffic, _pockets, _rng, _move)

## The narrow interface over this mover's lane state, which its strategies, the crowd and its look ask
## through (`Lane`).
func lane() -> Lane:
	return _lane_view

var _lane_view := Lane.new(self)

## Takes up a kind's strategy, and the three fixed facts of it the crowd reads every frame of every
## agent — the nose, the distance a barrier is acted on at and where the look-ahead is asked from —
## as plain members of this node, since a member read is several times cheaper than asking another
## object.
func _install(rules: LaneStrategy) -> void:
	_strategy = rules
	_hand_the_strategy_its_parts()
	_nose = rules.body_nose()
	_acts_within = rules.acts_within_tiles()
	_scans_from_its_lane = rules.scans_from_its_lane_centre()

## `_strategy.nose`, `_strategy.acts_within` and `_strategy.scans_from_its_lane`, kept here by
## `_install()`, the nose again whenever it turns to run the other way (`_face()`).
var _nose := 0.0
var _acts_within := 1
var _scans_from_its_lane := false

## Takes its kind's ground shape (`shape()`), and the reach round its centre its move carries
## for whoever gives way or is given way to (`MoveProposal.body_radius()`): at either
## setup, a rolled morning's or a pinned actor's, and whenever it turns to run the other way.
func _take_the_shape() -> void:
	_shape = _strategy.ground_shape()
	_move.use_body_radius(_shape.reach())

## Takes the map it moves on, at either setup: its streets, how far it looks ahead on them, and nothing held of a tile
## it stood in before.
func _take_the_map(map: CityMap) -> void:
	_map = map
	_lattice = map.lattice()
	_lookahead_tiles = _tiles_looked_ahead(_lattice)
	_lookahead_px = lookahead(_lattice)
	_tile_ground = Rect2()

## **Makes this mover a surveyor of the ground its kind may be put down on** (`LanePlaces`): it takes the map, the box
## and its kind's own questions, is asked about lanes from then on (`may_be_put_down_on()`), and joins no crowd.
func take_a_survey(agent_kind: Kind, map: CityMap, crowd_field: CrowdField) -> void:
	_take_kind(agent_kind)
	_take_the_shape()
	_take_the_map(map)
	_field = crowd_field
	_hand_the_strategy_its_parts()

## Whether one of its kind may be put down on the tile `along_tile` along `lane`: everything a placement asks of the
## ground, which stands still, and nothing of what moves on it. The same for every px of the tile. It leaves this mover
## standing there, so it is asked of a surveyor (`take_a_survey()`).
func may_be_put_down_on(lane: LaneRun, along_tile: int) -> bool:
	_face(lane.is_vertical())
	_corridor = lane.corridor()
	_lane = lane.offset()
	_direction = lane.direction()
	_set_along(_crossing_now.axis().middle_of(along_tile))
	_lane_centre = _lane_centre_here()
	_set_cross(_lane_centre)
	return _stands_on_a_street() and not _strategy.is_in_a_pocket() and _strategy.can_go_on_from_here()

## The first and the last px along a street that runs up the screen, or across it, where the whole picture of one of its
## kind is on the map.
func room_for_its_picture(vertical: bool) -> Vector2:
	if vertical != _vertical:
		_face(vertical)
	return _room_for_its_picture()

## Constructs a pinned actor through the same initial lane eligibility as a rolled morning.
## The cross coordinate must already be the lane center; authoring never snaps a placement.
func setup_at(agent_kind: int, map: CityMap, crowd_field: CrowdField, seed_value: int,
		at: Vector2, direction: Vector2, speed: float) -> String:
	_take_kind(agent_kind as Kind)
	_take_the_shape()
	_take_the_map(map)
	_field = crowd_field
	_hand_the_strategy_its_parts()
	_rng.seed = seed_value
	_strategy.draw_the_door_answer()
	_face(direction.x == 0.0)
	_direction = direction.y if _vertical else direction.x
	position = at
	_corridor = CrowdLanes.corridor_at(_street_now, _cross())
	if _corridor < 0:
		return "actor is outside a street corridor"
	_lane = _street_now.offset_at(_street_now.coordinate_at(_cross()))
	var offsets := _strategy.lane_offsets_at(_crossing_now.coordinate_at(_along()))
	if not _lane in offsets:
		return "actor lane is not available to its kind"
	var problem := _strategy.placement_problem()
	if not problem.is_empty():
		return problem
	_lane_centre = _lane_centre_here()
	if not is_equal_approx(_cross(), _lane_centre):
		return "actor must start exactly at lane center %.3f" % _lane_centre
	var range_of_speed := _strategy.speed_range()
	_speed = speed if speed >= 0.0 else _rng.randf_range(range_of_speed.x, range_of_speed.y)
	if _speed < range_of_speed.x or _speed > range_of_speed.y:
		return "actor speed is outside its ordinary generation range"
	_cruise = _speed
	if not _may_stand_here() or not _within_the_map_with_room_for_its_picture():
		return "actor placement fails ordinary street/body clearance"
	if _strategy.is_in_a_pocket():
		return "car placement is in a closed traffic pocket"
	_settle_junction()
	_dress()
	return ""

func setup(agent_kind: Kind, map: CityMap, crowd_field: CrowdField, seed_value: int,
		axis_roll: float) -> void:
	_take_kind(agent_kind)
	_take_the_shape()
	_take_the_map(map)
	_field = crowd_field
	_hand_the_strategy_its_parts()
	_rng.seed = seed_value
	# A placement starts the picture's own state afresh (a walker's stride at rest), which keeps a
	# placement deterministic for a given seed, as `Stroller.reset_at()` puts her at the start of a
	# step for a new day.
	restart_the_picture()
	_strategy.draw_the_door_answer()
	_roll_a_place(axis_roll)
	_dress()

## **Puts this agent somewhere in the crowd's box as a morning places it**, wherever it stood: for a cut of
## the view, which hides the jump (`Crowd.place_the_walkers_anew()`). It keeps its coat.
func place_anew(axis_roll: float) -> void:
	end_the_plan()
	_scan_at = Vector2i(-9999, -9999)
	_strategy.on_recycled()
	_roll_a_place(axis_roll)
	_gap_ahead = INF
	reset_physics_interpolation()

## **Seats this walker on one street**, somewhere between `along`'s two ends, px along it, in a lane and at a
## pace of its own, and says whether it could: a walker the crowd's box owes a street it comes to
## (`StreetsComingIn`), never where anybody can see it come unless a cut of the view hides it (`under_a_cut`).
## One it could not seat stands where it stood.
func seat_on(vertical: bool, corridor: int, along: Vector2, under_a_cut := false) -> bool:
	var stood := _placement_taken()
	for _attempt in SEAT_ROLLS:
		_face(vertical)
		_set_along(_rng.randf_range(along.x, along.y))
		_strategy.choose_lane_of(vertical, corridor)
		_settle_in_the_lane()
		_set_cross(_lane_centre)
		if not _stands_on_a_street() or not _within_the_map_with_room_for_its_picture() \
				or not (under_a_cut or _out_of_view()):
			continue
		_scan_at = Vector2i(-9999, -9999)
		_strategy.on_recycled()
		_settle_junction()
		reset_physics_interpolation()
		return true
	_take_the_placement(stood)
	_settle_junction()
	return false

## Rolls this agent a street in the crowd's box, a lane of it and a spot along it, and puts it there.
func _roll_a_place(axis_roll: float) -> void:
	# Start somewhere along the field rather than at its edge, or the whole crowd arrives from
	# one side in a wave on the first morning. Re-rolled if it lands somewhere it could not have
	# walked to: behind a barrier, which reads as the barrier being fake, or in the middle of a
	# four-block calm zone, where the corridor it belongs to has been park since generation — or
	# somewhere it could have walked to and could never leave again, which is a pocket.
	#
	# **And if the whole street is wrong, it picks another street.** Re-rolling only the position
	# along a corridor cannot help a car that was given a corridor with nowhere drivable in view — a
	# precinct is three blocks of an otherwise ordinary street, so the corridor keeps its car weight
	# and the *stretch in the field* may be entirely pedestrianised. The position re-rolls below then
	# land among the bollards every time and the last one places it there anyway: a car standing in a
	# precinct, which `tests/crowd_rig.gd` asks about by name. **A retry is not a guarantee** — when
	# re-rolling the small decision keeps failing, re-take the big one.
	# The best spot the rolls below have refused so far: open street the agent could never leave
	# again. Preferred over nothing at all, and given back only if no roll finds a street with a way
	# out of it, so that refusing a pocket can never end with somebody standing in a café instead —
	# the fallback that takes whatever the last roll was is the one place a placement can still land
	# inside a body. See `_placement_taken()`.
	var pocketed: Array = []
	# The first roll refused only for a box a crossing car holds: open street it can leave, so it is
	# preferred over a pocket when no roll is clear (a brief overlap against a car that stands where
	# it can never leave).
	var boxed: Array = []
	var placed := false
	for _street in 4:
		_choose_lane(axis_roll)
		var bounds := _field.along_bounds(_vertical)
		# **A held segment can swallow most of a corridor's visible stretch** — a region wall or a
		# hard seal is kept off `held` by the tile, not by a fraction of it, so a field
		# centred close to one narrows the open ground a random draw can land on far more than a
		# precinct's own bollards ever do. More draws is the same "retry is not a guarantee" trade
		# as above, carried far enough that the small decision keeps up with how narrow it can get.
		for _attempt in 24:
			_set_along(_rng.randf_range(bounds.x, bounds.y))
			_set_cross(_lane_centre)
			if not _stands_on_a_street():
				continue
			# `bounds` is already clamped flush to the true edge near one, and this roll asks no
			# room question the way `_recycle()`'s own entry band does — so beside a wall a walker
			# or a car can roll close enough that its picture, not just its centre, sits past the
			# true edge on the very first morning. See `_entry_picture_clearance()`.
			if not _within_the_map_with_room_for_its_picture():
				continue
			# **A morning's car looks at the box too**: the draw does not consult the cars already
			# placed, and two cars put into one box from crossing arms are inside each other from the
			# first frame (`CarStrategy.is_clear_of_crossing_traffic()`), and at the road before it, which may be
			# shut too close to turn round in (`CarStrategy.can_go_on_from_here()`). A roll refused for either is
			# kept as the fallback the way a pocket is.
			var in_a_pocket := _strategy.is_in_a_pocket()
			if not in_a_pocket and _strategy.is_clear_of_crossing_traffic() and _strategy.can_go_on_from_here():
				placed = true
				break
			if in_a_pocket:
				if pocketed.is_empty():
					pocketed = _placement_taken()
			elif boxed.is_empty():
				boxed = _placement_taken()
		if placed:
			break
		# A fresh axis roll, or the second attempt at a car is the first attempt again: the roll
		# the caller passed is a *fixed* alternation for walkers, so re-using it re-picks the same
		# axis and, in a field with one drivable corridor, very often the same corridor.
		axis_roll = _rng.randf()
	if not placed and not boxed.is_empty():
		_take_the_placement(boxed)
	elif not placed and not pocketed.is_empty():
		_take_the_placement(pocketed)
	_settle_junction()
	_strategy.hold_the_box_here()

## Marks the junction this agent is standing in, if it is standing in one, so that it does not
## roll a turn on its very first frame.
##
## A turn swaps the axes and takes the *along* coordinate as the new *cross* one — which is the
## lane it steers away from. Entering a junction that coordinate is at the junction's edge, so
## the walker cuts the corner onto the nearest pavement and is never on the carriageway. Being
## dropped into the middle of one is different: the coordinate is wherever it was placed, which
## can be the road band, and the walker then strolls out of the junction and up the middle of
## the street while it steers back to a pavement. Rare enough that only a reshuffled crowd shows it.
func _settle_junction() -> void:
	_junction = CrowdLanes.corridor_at(_crossing_now, _along())

## Whether this agent is standing somewhere it could have got to on its own: an open street, or
## — for a car on the spine, leaving by the tunnel or the bridge — the one place an entry band may
## legitimately begin outside the map. Everywhere else outside the map is refused, the same
## exception `cannot_go_on()` makes: a walker placed out there would find every direction blocked
## and go nowhere, which is worse than the retry `_recycle` already has to make anyway.
func _may_stand_here() -> bool:
	var tile := _map.world_to_tile(position)
	if _segment_is_shut(tile):
		return false
	# Nothing today has put down here, for this kind: no closure, no soft seal for a walker, and
	# nobody starts the day inside a solid body, whichever kind they are and whichever lane of a
	# footway it happens to be on: an agent placed inside one is a body standing in a café, and the
	# sidestep that carries a walker round a body it is *approaching* has nothing to open a gap it
	# is already in — separation between bodies is positional and never a force.
	if not _map.passable(tile, _strategy.ground_stopped_today()):
		return false
	if not _map.in_bounds(tile):
		return _strategy.may_stand_off_the_map(tile)
	# And this kind's own clause: no precinct paving for a car, no carriageway for a walker.
	if not _strategy.may_be_placed_on(tile):
		return false
	return _map.is_street(tile)

## Whether it stands where a roll may leave it: somewhere it may stand, and no ground its kind is never rolled onto.
func _stands_on_a_street() -> bool:
	return _may_stand_here() and _strategy.may_be_rolled_onto(_map.world_to_tile(position))

## **Recycles this agent (`_recycle()`) where nobody can see it go** (`_out_of_view()`, or no part of it in the camera's
## own view, `beyond_every_view()`: a body stands where it was at once, so the camera moving on finds nothing missing): what
## `Crowd.recycle_cars_on()` asks of a car a body has landed on. An agent in her view is left as it
## is. No rule holds it there: a car on a body's tile is in no pocket (`CarStrategy.begin_frame()`
## holds only a car in a sealed junction), so it drives out of the body, as a walker walks out.
func leave_if_unseen() -> void:
	if _out_of_view() or beyond_every_view(position):
		_recycle()

## Whether this agent is far enough from the camera that taking it away cannot be seen.
##
## **`CrowdField.centre_point()` is the camera.** The crowd puts it on its focus source
## (`CrowdFocus`, her in the game) every tick and a rig hands one standing wherever it is looking,
## so the distance from it is the distance from the
## middle of the screen — and `Tuning.OUT_OF_SIGHT` is past the viewport's own far corner at this
## zoom with the camera's leads, which is what *nothing vanishes while you are looking at
## it* is measured against.
##
## The field's own edge is nowhere near this: it is 800px out, so an agent recycled for leaving the
## box is out of sight several hundred pixels over. This is for the recycles that can happen
## somewhere the player may well be standing, and it is the whole of what makes them legal: a
## pocket, and a car a body has landed on (`leave_if_unseen()`). A unit's draw lands about 870px or
## more from her, so on a played day every car it reaches is out of view anyway; the check matters
## for a body put down near her, as day 13's swapped roadblock is, and for a focus that is not
## where the draw measured from.
func _out_of_view() -> bool:
	if not _field:
		return true
	if _field.has_stretch():
		return beyond_every_view(position)
	return position.distance_to(_field.looking_at()) > Tuning.OUT_OF_SIGHT + _nose

## **On a stretch, the camera's own view, in both presentations, with a body's room round it.** A
## stretch's ends are often in the picture — the street runs into the void a few tiles from her — so
## the radius a played day recycles beyond is not enough: nothing may appear or vanish where she can
## see it *(the player's rule, PR #597)*. True when no part of a body standing at `at` (`room`
## either side, a car's length and more by default, `ENTRY_PICTURE_ROOM`) is inside the square
## `CrowdView.beyond_every_view()` describes. The camera is the screen the crowd hands in
## (`use_crowd_parts()`); with none, or with the agent out of the tree — a rig that steps agents by
## hand — the played day's radius answers.
func beyond_every_view(at: Vector2, room := ENTRY_PICTURE_ROOM) -> bool:
	if _view == null or not is_inside_tree():
		return at.distance_to(_field.looking_at()) > Tuning.OUT_OF_SIGHT + _nose
	return _view.beyond_every_view(at, room, _field.looking_at())

## How far past a body's centre its picture may reach, for `beyond_every_view()`: two tiles,
## more than a car's half length and its shadow.
const ENTRY_PICTURE_ROOM := 2.0 * Tuning.TILE_SIZE

## Whether a tile's own street segment is shut to this agent the way a hard blocker is: held for
## today (`CityMap.is_held_at` — a hard seal's segment, a region wall, a closure, or the streets
## around the home block) and neither of the two carve-outs the day's holds name (`HeldStreets`).
## A region door is a crossing anybody may still enter — a car brakes and queues for the gate
## rather than turning away, and so does a walker unless its own answer is to turn back. The home
## block's own bordering streets are held only so no catalogue row lands there, not because a body
## stands across one — she walks out onto one of them every morning, and the home is a notch with
## one exit, so sealing it would seal her in. A closure, a wall or a hard seal that also stands on
## one shuts it like any other street (`HeldStreets.is_crossable()`). Nothing is held outside a
## real day (a rig with no city, or before the wall itself stands), which is a harmless no-op.
##
## Whether a hold shuts the street is the kind's (`LaneStrategy.shut_by_a_hold`): a car is turned
## away a junction before the body that stands across it, a walker walks up to the body itself. A
## door's carve-out is per walker (`WalkerStrategy.door_is_shut()`).
func _segment_is_shut(tile: Vector2i) -> bool:
	if not _map.is_held_at(tile):
		return false
	var segment := _map.street_network().segment_containing(tile)
	if segment == null:
		return _strategy.is_shut_by_a_hold()
	var key := segment.key()
	if _map.held_streets().is_crossable(key):
		if _map.held_streets().is_for(key, HeldStreets.Why.DOOR):
			return _strategy.door_is_shut(key)
		return false
	return _strategy.is_shut_by_a_hold()

## What this agent counts its draws to (`CrowdAgent._draw()`), handed in by the `Crowd` that makes
## it; none for an agent built by hand. Its step times nothing of its own: it runs inside the
## crowd's physics tick, which is timed once (see `CrowdTiming`).
var frame_timing: CrowdTiming = null

## One physics tick of this agent's motion: its clocks, steering, look-ahead, turning, gait and
## recycling, and the crowd member's own end of the tick. `Crowd` runs it for every agent at the end
## of its own physics tick (`Crowd._step_the_agents()`), after the traffic is spaced out and she is
## met (the order a drawn frame ran them in before), so the motion and every rule about it run one to one on every machine, at 30Hz with a 1/30s
## `delta`, and every clock here (the about-face's stride, a walker's sidestep, yield and hut, a
## car's give-way, turn wait and bob, the excitement's jolt) ends on a tick (minty-dolphin #866).
## The node is drawn interpolated between two ticks (see `_ready()`). A rig steps the whole crowd
## with `Crowd.step()`; a suite may step one agent by hand.
##
## **Somebody nobody sees goes on by a plan** (`LanePlan`), laid at the end of a whole step by its kind
## (`LaneStrategy.lay_a_plan()`): for as many ticks as every question below can only get the answer it got, nothing is left of
## a tick but the kind's own start of it, the step, the field's edge and the picture's end (`_go_on_by_the_plan()`). A figure
## that stands was counted when the plan was laid; only one that changed since the last tick is given way to anew. Whatever
## could change an answer ends the plan (`end_the_plan()`), and the tick it ends on is whole from there on. So it stands
## where it would without plans on every tick, which `tests/test_crowd_plans_unchanged.gd` holds.
func step(delta: float) -> void:
	_catch_up()
	# The stride an about-face owes its new heading, run down here rather than where it is spent, so
	# that a body held at a gate or stopped behind a queue works it off too. See `_turn_round()`.
	_turn_back_hold = maxf(0.0, _turn_back_hold - delta)
	# The kind's own start of the frame: a walker's sidestep and yield clocks; a car's bob, its
	# give-way, and the arc it may be following, which is the whole of its frame while it is on one.
	# It also ends the frame for a body held where it stands — a walker inside a checkpoint hut, a
	# car a pocket has caught — recycled, if it has to be, by the kind's own rule.
	if _strategy.begin_frame(delta):
		end_the_frame(delta)
		return
	# **Proposed, checked, then committed** (`MoveProposal`, the world's shape for every mover's
	# step): the along and cross step proposed from where it stands, given way to the movers that
	# keep their course (`LaneStrategy.give_way_on_the_step()`, the map's `SeparationPass`), held out
	# of a tile its body may not stand on, and only then is it where it stands, so everything after —
	# the look-ahead, the recycling, the kind's own end of the step — acts on the committed pose.
	# **The strategy is asked only while some keeper stands** (`SeparationPass.has_any()`). In the
	# game one always does (about 44 stand on every tick of day 1), so the gate saves nothing there;
	# it saves each agent's call into its strategy in a world with no figure at all, as in the crowd
	# probes and the rigs.
	var covered := _strategy.paced(_speed) * delta
	_propose_the_step(covered, delta)
	if _plan.is_laid() and not _plan.is_for(covered):
		end_the_plan()
	var keepers := _map.course_keepers()
	if _plan.is_laid() and not keepers.has_a_changed_one_near(position):
		_go_on_by_the_plan(delta)
		return
	if keepers.has_any():
		_strategy.give_way_on_the_step(delta)
	if _plan.is_laid():
		# A figure near it changed, or is under way, and left it its step: what it may touch is counted anew.
		_go_on_by_the_plan(delta)
		_plan.cut_to(keepers.steps_before_a_touch(position, heading() * covered, _move.body_radius(), NOTHING_AHEAD))
		return
	_take_the_step()
	_look_ahead()
	_meet_what_is_ahead(delta)
	end_the_frame(delta)
	_lay_a_plan(delta)

## **A whole tick of somebody on a plan while nobody has to be asked anything** (`LanePlan.go_quietly()`): one who walks on, whose
## curb only counts the ticks until it looks at him again. Whether it took the tick; `step()` does otherwise, and does the same
## for a tick as long as the ones the plan was laid for. A quiet tick does not check that (`LanePlan.is_for()` is not asked):
## `delta` runs the clocks here, and the step is the one laid.
## `keepers`, `inside` (`CrowdField.well_inside()`) and `drawn` (`CrowdView.drawn_box()`) are the same for everybody on
## a tick, so the crowd asks for them once. Everything here is in one function and not in named parts, since it runs for most of
## the crowd on every tick and each call costs as much as what it does.
func goes_on_quietly(delta: float, keepers: SeparationPass, inside: Rect2, drawn: Rect2) -> bool:
	var to := _plan.go_quietly(position)
	if to == Vector2.INF:
		return false
	if keepers.has_a_changed_one_near(position):
		_plan.give_the_tick_back()
		return false
	if _turn_back_hold > 0.0:
		_turn_back_hold = maxf(0.0, _turn_back_hold - delta)
	position = to
	_move.place(to)
	if not inside.has_point(to) and _has_left_the_field():
		_recycle()
		end_the_frame(delta)
	elif not _ends_the_frame_unseen(delta, drawn):
		end_the_frame(0.0)
	return true

## Tells whoever counts ticks of the ones that went by with nobody asked: the kind's own count, and the picture, which has
## taken the same step on each of them.
func _catch_up() -> void:
	var gone := _plan.take_the_quiet_ticks()
	if gone > 0:
		_strategy.let_ticks_pass(gone)
		advance_the_picture(_plan.step())

## The rest of a tick gone by the plan, once its step is proposed.
func _go_on_by_the_plan(delta: float) -> void:
	var stood_at := position
	position = _move.commit()
	advance_the_picture(position - stood_at)
	_plan.pass_a_tick()
	_plan.be_quiet_for(_strategy.is_quiet_for())
	if not _field.is_well_inside(position) and _has_left_the_field():
		_recycle()
	end_the_frame(delta)

## Has its kind lay a plan where nobody sees it and it holds itself back for nothing: no body it is held at, nothing ahead
## that it acts on, and no stretch, whose ends are asked about on every tick. The stride an about-face owes runs down on a
## plan as off it: only another about-face asks for it, and what would have it turn ends the plan.
func _lay_a_plan(delta: float) -> void:
	if not _uses_plans or not _is_unseen() or _held_by_a_body or _blocked_in <= _acts_within \
			or _field.has_stretch():
		return
	_strategy.lay_a_plan(_plan, delta)
	_plan.be_quiet_for(_strategy.is_quiet_for())

## **It takes its whole step on the next tick**: the one way a plan ends before its time, for everything that could have it
## decide something. Safe at any time, twice, and with no plan laid.
func end_the_plan() -> void:
	_catch_up()
	_plan.end()

## Whether its next tick is gone by a plan.
func is_on_a_plan() -> bool:
	return _plan.is_laid()

## **The step proposed, checked against the ground and taken**, with what follows from where it has come to.
func _take_the_step() -> void:
	if not _tile_ground.has_point(position):
		_hold_the_tile_of(position)
	# A step that stays on the tile it started on is in no body it was not in already, so the check is
	# asked only of one that leaves the held ground: few do, and it is every agent's every tick.
	_held_by_a_body = false
	if not _tile_ground.has_point(_move.steps_to()):
		_keep_out_of_a_body(_tile)
	var stood_at := position
	position = _move.commit()
	_strategy.after_the_step(position - stood_at)
	if _turned_in.x >= 0 and junction_occupied() != _turned_in:
		_turned_in = Vector2i(-1, -1)

## **What it does about the way ahead and about where it has come to**: it leaves a stretch at its end, turns round or
## off before what it cannot pass, and is recycled once it has left the field.
func _meet_what_is_ahead(delta: float) -> void:
	if _field.has_stretch() and _walks_off_the_stretch() and _out_of_view():
		_recycle()
		return
	# A closed tile within reach, or for a car a parked figure in its lane (inbox #909 in freckled-moose): the same
	# turn round either way. Only a car is asked about figures, since a walker turns round at none
	# (`LaneStrategy.blocked_by_a_figure()`) and there are several walkers to each car.
	if _blocked_in <= _acts_within or (_kind == Kind.CAR and _strategy.blocked_by_a_figure()):
		_strategy.divert(delta)
	# A car with no road either way goes when nobody is looking, which is the rule a body a pocket
	# has caught already follows. It is the same situation read off the lane instead of off the
	# junction — see `LaneStrategy.nowhere_to_turn`, which only a car's strategy ever sets.
	# Almost everybody is well inside the field, and that one look says they have not left it
	# (`CrowdField.is_well_inside()`), so the whole question is asked of the rest alone.
	if (not _field.is_well_inside(position) and _has_left_the_field()) \
			or (_kind == Kind.CAR and _strategy.has_nowhere_to_turn() and _out_of_view()):
		_recycle()

## Its move this tick (`MoveProposal`), its own, on its map's list of moves
## (`WorldMap.list_move()`) while it is in the world: a crowd body's, the one kind that gives
## way (`MoveProposal.gives_way()`), reaching as far round its centre as its ground shape does
## (set in `setup_at()`).
var _move := MoveProposal.new(true)

## **Puts its move where it stands, after something outside its step has moved it**: a car carried
## along a turn (`CarStrategy._follow_the_turn()`), a walker pushed by her bump (`Crowd._bump()`), a
## walker put into a checkpoint hut (`Lane.be_placed_at()`).
## Its own setters (`_set_along()`, `_set_cross()`) and a placement taken back already do, so outside
## a step its move is always where it stands.
func place_its_move() -> void:
	_move.place(position)
	end_the_plan()

## Proposes the tick's step from where it stands (`_move`): `covered` px along its lane, its kind's pace
## for the tick, and across toward its lane's centre and any detour at `STEER_SPEED`.
func _propose_the_step(covered: float, delta: float) -> void:
	var along := (position.y if _vertical else position.x) + covered * _direction
	var cross := move_toward(position.x if _vertical else position.y, _lane_centre + _detour,
			STEER_SPEED * delta)
	_move.propose_to(position, Vector2(cross, along) if _vertical else Vector2(along, cross))

## **The check on its proposed step**: keeps an agent's own centre out of a tile it may not stand on,
## when the step proposed (`_move.steps_to()`) would carry it in. `stood_on` is the tile it was
## on before that step. Asked only of a step that leaves the held ground (`step()`), which is also
## where `_held_by_a_body` is taken down.
##
## **A brake and a sidestep are both approaches, and an approach arrives late.** A car easing toward
## a blockage overshoots by whatever the last frame's speed bought it, and a walker crossing to the
## other lane of its footway is still half way over when it draws level with a café's first table —
## so neither can *promise* that nothing ever stands inside a body, however well it is tuned.
## Holding the step is the promise, and it is the same shape `nudge_back()` already has for the
## backward direction: separation between bodies is positional, never a force.
##
## **The cross step is given up first and that ordering is load-bearing.** Giving up both at once
## wedges a walker crossing a pavement beside a body for good: its steering target does not move, so
## the same step is refused on every frame after. Undoing only the sideways half leaves it walking
## along the street beside the body and crossing once it is past — which is what a person does. The
## along half is given up only when there is nowhere legal left at all, and an agent already
## standing somewhere it may not be is left alone, since there is nothing there to preserve.
##
## Asked before anything holds another tile, so the ground held (`_tile_ground`) is still the ground of `stood_on`.
func _keep_out_of_a_body(stood_on: Vector2i) -> void:
	if _strategy.may_stand_on(_map.world_to_tile(_move.steps_to())) or not _strategy.may_stand_on(stood_on):
		return
	_hold_inside_the_tile(false)
	if _strategy.may_stand_on(_map.world_to_tile(_move.steps_to())):
		return
	_hold_inside_the_tile(true)
	_held_by_a_body = true

## Pulls one axis of the proposed step back inside the tile this agent started the step in (`_tile_ground`). A
## pixel short of the far edge, the same fencepost `_recycle` gives up so a clamp cannot land exactly
## on the line and read as the next tile along.
func _hold_inside_the_tile(along_axis: bool) -> void:
	var held_to := _move.steps_to()
	if _vertical == along_axis:
		held_to.y = clampf(held_to.y, _tile_ground.position.y, _tile_ground.end.y - 1.0)
	else:
		held_to.x = clampf(held_to.x, _tile_ground.position.x, _tile_ground.end.x - 1.0)
	_move.step_to(held_to)

## Holds the tile `place` is in and its ground (`_tile_ground`), asked of the map's grid. What needs the tile of a
## place looks first whether the ground held has it, where it stands and not in here: it is every agent's every tick,
## and the call would cost more than the look.
func _hold_the_tile_of(place: Vector2) -> void:
	_tile = _map.world_to_tile(place)
	_tile_ground = _map.tile_rect_to_world(Rect2i(_tile, Vector2i.ONE))

## How fast it is actually going, for the strike test. A car that has stopped for a crossing
## cannot run anybody over.
func speed() -> float:
	return _speed

## How fast and which way it is actually travelling, for anything predicting where it will be.
##
## **A walker held at a checkpoint is travelling at nothing**, which is what makes the stopped pose
## come out right for free: they have no velocity and, once they have reached their place across the
## lane, no steering either, so their heading (`WalkerLook.heading_at()`) is nothing and they stand,
## holding their last facing with both feet down, and their own field stops being stretched forward
## by `Field.scale()`. The stride does not read this: it takes the ground covered (`step()`).
##
## **A body a pocket has caught reads the same way**, through `CarStrategy._pocket_factor()`: it is not going
## anywhere either, so its field is a plain falloff rather than one stretched forward, and its
## projected impact and expected approach both answer "nowhere" the way a stopped body's should.
##
## **In a turn it is the speed it is seen at**: the car's wheels keep their pace along an arc that the camera
## shortens as it runs up the screen (`CarTurn.seen_pace_at()`), and at its whole pace again the frame the arc
## ends, so the speed seen steps there where the arc meets a street running up the screen.
func velocity() -> Vector2:
	if _turn == null:
		return _strategy.paced_velocity((Vector2(0.0, _direction) if _vertical else Vector2(_direction, 0.0)) * _speed)
	var pace := _turn.seen_pace_at(_turn.distance_travelled()) if _is_in_the_arc() else 1.0
	return _strategy.paced_velocity(heading() * _speed * pace)

## True while travelling along a vertical corridor. What decides whether two cars at the same
## junction are crossing each other's path or merely queueing behind one another.
##
## **Read off the heading rather than off the lane while a car is in a turn**, because mid-turn
## there is no lane to read and the question is about the path: a car that has swung past the
## diagonal is across the traffic it was queueing with. It ties to the axis it came in on,
## which is the half of the turn it has not yet finished.
func travelling_vertically() -> bool:
	if _turn != null and _is_in_the_arc():
		var forward := heading()
		return absf(forward.y) >= absf(forward.x)
	return _vertical

# -------------------------------------------------------------- junctions ---
# A lane is a queue and a junction is a **box**, and modelling only the queue is not enough. Two
# cars on crossing arms each see a clear lane ahead, both enter, and the positional resolve then
# does the only thing it can — move a body. Measured that way over ninety seconds of the arterial:
# 3,776 overlapping crossing-axis pairs, one in half of all frames, the deepest 39px into a 40px
# footprint — two cars passing through each other's centres in plain sight, with every lane legal on
# every frame, which is why a suite full of "no two cars are inside each other" assertions cannot
# see it. **Look before committing.**

## The junction this agent's **body** is standing in, or `(-1, -1)`. Nose and tail, not the
## centre: a car is 57 or 89px long against a box 240 or 288px across, so half a length of it is still in the way
## after its middle has left.
##
## The end nearer the lattice's origin is asked first and the other second, each written out
## rather than looped over, since `Crowd._give_way_at_junctions()` asks every car this once a
## physics tick and a loop over the pair would build an array to walk every time.
func junction_occupied() -> Vector2i:
	var half := _nose
	var along := _along()
	var crossing := _crossing_now
	var tile_along := crossing.coordinate_at(along - half)
	if crossing.offset_at(tile_along) < 0:
		tile_along = crossing.coordinate_at(along + half)
		if crossing.offset_at(tile_along) < 0:
			return Vector2i(-1, -1)
	return GiveWay.junction_at(crossing.index_at(tile_along), _corridor, _vertical)

## The junction this agent is coming to, whether or not it is in it yet.
func junction_ahead() -> Vector2i:
	return GiveWay.junction_at(_box_ahead(), _corridor, _vertical)

## Distance from this agent's nose to the near edge of that box. Negative once it is inside.
func distance_to_junction() -> float:
	return (GiveWay.box_near_edge(_crossing_now, _box_ahead(), _direction) - _along()) * _direction - _nose

## Which road's box it is in or comes to next (`GiveWay.box_index()`), kept for as long as it is on the same tile and goes the
## same way: the crowd, the lane and the brake ask it several times a tick.
func _box_ahead() -> int:
	var along := _along()
	if along <= _box_from or along >= _box_to or _direction != _box_direction:
		var tile := _crossing_now.coordinate_at(along)
		_box_from = _crossing_now.px_of(tile)
		_box_to = _crossing_now.px_of(tile + 1)
		_box_direction = _direction
		_box = GiveWay.box_index(_crossing_now, along, _direction)
	return _box

## Which way it is pointing, in world space: a unit vector along its actual line of travel,
## **continuous through a turn**.
##
## Cardinal while an agent is following a lane, and the tangent of its own arc while a car is in a
## turn — so it sweeps through the diagonals over the length of the manoeuvre rather than switching
## from one axis to the other between two frames. Everything that asks which way a car is pointing
## goes through this one answer: the lethal strike box and the horn (`Crowd._strike`, `Crowd._horn`),
## right of way at a box, the gate's own along/across projection, the shadow and the picture. A turn
## that changed the axis without changing this would point every one of them at a car that is not
## there.
func heading() -> Vector2:
	if _turn != null and _is_in_the_arc():
		return _turn.heading_at(_turn.distance_travelled())
	return Vector2(0.0, _direction) if _vertical else Vector2(_direction, 0.0)

## Commits this car to `turn`: straight on for `run_up` more pixels, then round the arc, with
## `heading()` following the arc's tangent from then on. `CarStrategy` calls it once a turn has been
## planned and checked (`CarStrategy._commit_to_a_turn()` once the turn fits), and a suite that wants a car on an
## arc hands it the arc.
func take_the_turn(turn: CarTurn, run_up: float) -> void:
	_turn = turn
	_turn_run_up = run_up
	end_the_plan()

## Gives up the turn it was committed to, if any: back to travelling its lane, `heading()` cardinal.
func drop_the_turn() -> void:
	_turn = null
	_turn_run_up = 0.0
	end_the_plan()

## Everything about where this agent is travelling that decides whether another agent is *in
## front of it* — the axis, the corridor, the lane and the way it is pointing. Two agents share
## a queue exactly when they share this. `Crowd` buckets on it once per frame rather than
## comparing every car against every other one.
func lane_key() -> int:
	return make_lane_key(_vertical, _corridor, _lane, _direction)

## The same key for a lane this agent is not in yet, which is what a car needs to ask whether the
## arm it is about to turn into has anybody in it.
##
## **An integer, packed from the four parts** (`_LANE_KEY_SLOTS` values each for the corridor and the
## lane, one bit for the axis and two for the direction), because the key is built several times
## for every car every tick and a formatted string was the largest single cost of the queue resolve.
## Two lanes share a key exactly when the string version of it matched: the parts are offset so
## that a corridor or lane of -1 (none) packs without colliding with a real one.
static func make_lane_key(vertical: bool, corridor: int, lane: int, direction: float) -> int:
	return (((corridor + 1) * _LANE_KEY_SLOTS + lane + 1) * 2 + (1 if vertical else 0)) * 4 \
			+ signi(int(direction)) + 1

## How many lanes (and so how many corridors) the packed key tells apart; both are far fewer.
const _LANE_KEY_SLOTS := 64

## How far along its own corridor it is, signed so that "ahead" is always *larger*. Only ever
## compared between two agents with the same `lane_key()`, where the direction is shared.
func queue_position() -> float:
	return _along() * _direction

## Slides this agent back down its own lane. `Crowd` uses it to open a gap that the brake could
## not: a car that is recycled into a lane can materialise inside one that is already there, and
## from inside there is no speed either of them can choose that separates them.
##
## **Never past ground it could not have driven onto itself.** This is pure spacing arithmetic with
## no notion of the map underneath it, so unguarded it can shove the rearmost car of a queue back
## across a junction and into whatever borders it on the far side — measured as a car grazing a big
## building's own footprint by one tile. `cannot_go_on` is the same predicate `_look_ahead` already
## trusts for the *forward* direction, asked here for the backward one, tile by tile from the car's
## own — **walked rather than sampled at the target**, since a nudge of a car's length is two tiles
## and a probe at its end looks straight past a one-tile barrier between.
##
## **A nudge that meets blocked ground goes as far as the ground allows and stops there**, a pixel
## short of the blocked tile, rather than being refused whole. A refusal is not a smaller correction,
## it is a deferred one: the pair stays inside each other, and the overlap is paid in a single jump
## on whichever later frame the leader has pulled far enough ahead for the full target to be legal.
## That frame is chosen by nobody, so it can be in front of her, and on the morning it is the one
## thing the resolve in `Crowd.start_day()` exists to prevent: a car placed in a stub of road with a
## barrier behind it unpacked on the second frame instead of before the first. Going as far as the
## ground allows leaves the same pair as close as it can legally be, on the frame the overlap arose,
## and nothing is left over to settle later.
func nudge_back(distance: float) -> void:
	# **Never a car in a turn.** Sliding one back down its entry lane takes it off the arc it is
	# following, which is the separation pass repairing a manoeuvre — and a manoeuvre that needs
	# repairing is one that should not have been started. The room a turn lands in is checked and
	# held before the car commits; whoever ended up too close to it is nudged instead.
	if _turn or distance <= 0.0:
		return
	_set_along(_furthest_back_towards(_along() - distance * _direction))

## How far back down its own lane toward `target` this car may slide without its centre crossing
## onto a tile `cannot_go_on` refuses — `target` itself when every tile on the way is road, a
## pixel short of the first blocked one otherwise, and where it already stands when the tile it is
## on is refused too, since an agent already standing somewhere it may not be is left alone rather
## than dragged further through it.
func _furthest_back_towards(target: float) -> float:
	var here := _map.world_to_tile(position)
	if _strategy.cannot_go_on(_vertical, here):
		return _along()
	var probe := Vector2(_cross(), target) if _vertical else Vector2(target, _cross())
	var goal := _map.world_to_tile(probe)
	var step := Vector2i(0, -signi(int(_direction))) if _vertical \
			else Vector2i(-signi(int(_direction)), 0)
	var tile := here
	while tile != goal:
		var next := tile + step
		if _strategy.cannot_go_on(_vertical, next):
			# The edge of the last good tile on the side the car is sliding toward.
			var band := tile.y if _vertical else tile.x
			return _crossing_now.px_of(band) if _direction > 0.0 else _crossing_now.px_of(band + 1) - 1.0
		tile = next
	return target

## Somebody she walked into gets out of her way — a walker's answer (`WalkerStrategy.step_aside()`);
## a car does not get out of anybody's way, since the carriageway is hers to stay off.
func step_aside(away: Vector2, distance: float, seconds: float) -> void:
	_strategy.step_aside(away, distance, seconds)

## Keeps it `by` px off its lane's line from here on. The same line asked for again, as a curb does on every tick, is
## nothing that happened.
func _keep_off_its_line(by: float) -> void:
	if by == _detour:
		return
	_detour = by
	end_the_plan()

## Drops any sidestep. A detour is a distance across *this* corridor, so it means nothing once the
## agent has changed corridor, changed lane, or swapped its axes at a junction.
func _forget_the_detour() -> void:
	_detour = 0.0
	_strategy.forget_the_detour()

# ------------------------------------------------------------------ lanes ---

func _along() -> float:
	return position.y if _vertical else position.x

func _cross() -> float:
	return position.x if _vertical else position.y

## Stands it at `value` along its lane, outside the step's own move, so its move stands there too
## (`place_its_move()`).
func _set_along(value: float) -> void:
	if _vertical:
		position.y = value
	else:
		position.x = value
	_move.place(position)
	end_the_plan()

## Stands it at `value` across its lane, outside the step's own move, so its move stands there too
## (`place_its_move()`).
func _set_cross(value: float) -> void:
	if _vertical:
		position.x = value
	else:
		position.y = value
	_move.place(position)
	end_the_plan()

## Picks a corridor, a lane in it, a direction and a speed — the kind's own roll
## (`LaneStrategy.choose_lane()`: a car picks its axis by weight, a walker splits it evenly, and
## `roll` decides the axis for the even split, so a caller can spread a crowd evenly across both).
## Only the corridors the field actually reaches: picking from the whole city and then discarding
## what is out of view is the same crowd spread over ten thousand tiles, which is the density
## falling to a third of what the numbers say.
func _choose_lane(roll: float) -> void:
	_strategy.choose_lane(roll)
	_settle_in_the_lane()

## What follows from the lane just chosen: its line, its pace, and nothing left of the one before it.
func _settle_in_the_lane() -> void:
	_cruise = _speed
	_lane_centre = _lane_centre_here()
	_junction = -1
	# A planned turn is about a junction on a corridor this agent is no longer on, and so is the
	# stride an about-face there was still owed.
	drop_the_turn()
	_turned_in = Vector2i(-1, -1)
	_turn_back_hold = 0.0
	_forget_the_detour()

## Turns it to run along `vertical`: its direction, and with it the two sections it asks every tick
## (`Lane.street()`, `Lane.crossing_street()`), which are held rather than asked of the lattice each
## time.
func _face(vertical: bool) -> void:
	_vertical = vertical
	_street_now = _lattice.streets(vertical)
	_crossing_now = _lattice.cross_streets(vertical)
	_strategy.run_along(vertical)
	_nose = _strategy.body_nose()
	if _shape != null:
		_take_the_shape()
	_crossed_to = -INF
	_box_to = -INF
	end_the_plan()

## Takes the corridor its lane crosses at `along`, or the block between two, and the stretch of the lane it is.
func _cross_at(along: float) -> void:
	var index := _crossing_now.index_at_px(along)
	if along < _crossing_now.end_px(index):
		_crossed = index
		_crossed_from = _crossing_now.start_px(index)
		_crossed_to = _crossing_now.end_px(index)
		return
	_crossed = -1
	_crossed_from = _crossing_now.end_px(index)
	_crossed_to = _crossing_now.start_px(index + 1)

## Where this agent travels in its lane. A car sits on its lane's line; a walker is pushed toward
## the outer edge of its own footway, which is what leaves a gap between the two lanes of a
## pavement worth aiming at. See `CrowdLanes.SIDEWALK_LANE_SPREAD`.
func _lane_centre_here() -> float:
	return _strategy.lane_centre_here()

## How far the way ahead is clear, in tiles, worked out **once per tile** rather than once per
## frame, and once more for one held by a body put down since. `NOTHING_AHEAD` means nothing within reach (`_lookahead_tiles`).
##
## **Sampling a tile grid by stepping world points aliases, and it aliases where it matters.** A
## single probe fired seven tiles out answers *is there something coming up* and cannot answer *is
## the next tile a wall* — it looks straight **past** a cul-de-sac's two-tile plug into the open
## road behind it, so an agent entering a dead-end street from the junction beside the wall never
## sees the wall and walks into the building. Measured with the probe: eight agents inside one at
## once, and something in one on 87% of frames.
##
## **Caching it by tile is what pays for the walk**, and it is exact rather than an approximation:
## the answer depends on the agent's tile, its axis and its direction, and on a map that changes under a crowd
## only by a body put down or taken away. Whoever walks on meets that change in the next tile's look. **One held at
## the edge of a body (`_keep_out_of_a_body()`) comes to no next tile**, so it looks again where it stands if a body
## has changed since it looked, or it would stand there for as long as the body does. Everybody looking again on
## the tick a body changes would be a hitch. An agent covers a tile in about twenty frames at walking pace, so seven lookups per
## tile is cheaper than the one probe per frame it replaces — and the probe was the version that
## could not see a wall.
##
## **Where it is asked from is the kind's** (`LaneStrategy.scans_from_its_lane`): a car asks from its
## lane centre and a walker from its body.
func _look_ahead() -> void:
	var from := CarTurn.world(_vertical, _along(), _lane_centre) if _scans_from_its_lane else position
	if not _tile_ground.has_point(from):
		_hold_the_tile_of(from)
	var here := _tile
	if here == _scan_at and _vertical == _scan_vertical and _direction == _scan_direction \
			and not (_held_by_a_body and _scan_bodies != _map.obstruction_version()):
		return
	_scan_at = here
	_scan_bodies = _map.obstruction_version()
	_scan_vertical = _vertical
	_scan_direction = _direction
	_strategy.on_new_scan(here)
	_blocked_in = NOTHING_AHEAD
	var reach := _lookahead_tiles
	var step := (Vector2i.DOWN if _vertical else Vector2i.RIGHT) * int(signf(_direction))
	# The tiles `ClearGround` answers clear need no question: not cut off and not shut, as the walk
	# below would find. It walks on from the first one it does not.
	var clear := 0
	if _ground != null:
		clear = _ground.clear_run(_strategy.clear_ground_kind(_vertical), here, step,
				reach)
		if clear == reach:
			_strategy.on_the_road_clear()
			return
	for i in range(clear + 1, reach + 1):
		# A stretch's street goes on into the void as far as anybody on it knows: out of her view the
		# agent walks to its end and leaves the scene there (`_walks_off_the_stretch()`). In her view
		# the end is a wall like any other — a walker turns round at it and a car turns off before
		# it or waits — since nothing may vanish where she can see it.
		var ahead := here + step * i
		if _map.is_cut_off(ahead) and beyond_every_view(_map.tile_to_world(ahead)):
			break
		if _strategy.cannot_go_on(_vertical, here + step * i):
			_blocked_in = i
			return
	_strategy.on_the_road_clear()

## Turns an agent round where it stands: a dead end, a barrier at a mouth, a precinct's paving.
##
## **A car changes lane with it** (`CarStrategy.on_turned_round()`): a lane is one side of a
## carriageway, and which side depends on the way it is pointing.
##
## **And it costs a stride.** The decision that calls this is taken again on the very next frame
## from the very next scan, so an agent with a seal at each end of the ground it is on reverses on
## *every* frame: `_look_ahead()` re-scans the moment
## the direction changes, finds the other seal, and `divert()` turns it round again. At sixty
## frames a second that is not pacing, it is a body facing two ways at once — the flicker playtest
## 66 reported, and it is a defect whether or not the agent has anywhere to go. So a reversal is
## refused while the last one is still being walked off (`_stride_seconds()`), and what the agent
## does instead is keep walking the way it has just turned; the step that would carry it into the
## seal is held by `_keep_out_of_a_body()` the way any illegal step is.
func _turn_round() -> void:
	if _turn_back_hold > 0.0:
		return
	end_the_plan()
	_turn_back_hold = _stride_seconds()
	_direction = -_direction
	_forget_the_detour()
	_strategy.on_turned_round()

## How long one stride of this body takes at the speed it cruises at, in seconds — the unit an
## about-face commits its new heading for.
##
## **A stride is a distance, and each kind already has one.** A walker's is
## `WalkerStrategy.STRIDE`, about 35px, and at `Tuning.PEDESTRIAN_SPEED` (46–74px/s) that is half a
## second or so. A car has no gait and its stride is its own length as seen, 88.5px across the
## screen and 57 up it (`VehicleFootprint`), which at `Tuning.CAR_SPEED` (130–185px/s) is a third to two thirds of a second.
##
## Stated in seconds rather than as a distance travelled, because the agent this exists for is
## usually **stopped** — nose to a seal, or braked behind one — and a hold measured in pixels covered
## would never expire at all for a body that is not covering any.
func _stride_seconds() -> float:
	return _strategy.stride_length() / maxf(_cruise, 1.0)

# ----------------------------------------------------- the arc it follows ---
# A car's turn is an arc it has planned and found room for before it starts (`CarStrategy`); the
# arc lives here, on the mover, because the heading, the queue and the junction box all read it.

## True while this car is following a planned turn, run-up included. What tells `Crowd` to hold the
## junction box shut on both axes until the car is out of it.
func is_turning() -> bool:
	return _turn != null

## `along`, a velocity along its lane, plus what its steering does across the lane right now: the
## cross term is the steering target (`_lane_centre + _detour`) minus where it is, signed and capped
## at `STEER_SPEED`, the rate it steers at while it has not arrived. `along` itself once it has
## arrived with no detour running.
func steering_added_to(along: Vector2) -> Vector2:
	var cross_gap := _lane_centre + _detour - (position.x if _vertical else position.y)
	if is_zero_approx(cross_gap):
		return along
	var cross_speed := signf(cross_gap) * STEER_SPEED
	return along + (Vector2(cross_speed, 0.0) if _vertical else Vector2(0.0, cross_speed))

## Whether it is on a turn's arc, past the run-up that comes first.
func _is_in_the_arc() -> bool:
	return _turn != null and _turn_run_up <= 0.0

## The junction box a turning car is claiming, or `(-1, -1)`.
##
## **Only once the arc has actually begun**, never during the run-up: a car that has committed to a
## turn from a junction's sight distance away is still queueing for the box like anybody else, and
## holding it shut for the length of its approach would empty the crossing street for a second and a
## half. What it claims is the box it is *in*.
func turning_in() -> Vector2i:
	return _turn.junction_box() if _is_in_the_arc() else Vector2i(-1, -1)

## The axes a car holds a junction box on, as `box_held()` states them and `TrafficIndex` counts them:
## 1 for the north-south arm, 2 for the east-west one, both for a car in a turn. Bit 4 is not an axis:
## it says the car is standing in the box rather than only too close to stop short of it.
const HOLDS_NORTH_SOUTH := RoadShare.HELD_UP
const HOLDS_EAST_WEST := RoadShare.HELD_ACROSS
const STANDS_IN_THE_BOX := 4

## **The one answer to which junction box this car holds, and on which axes**, as
## `Vector3i(box.x, box.y, axes)`; `axes` is 0 when it holds none. Asked by
## `Crowd._give_way_at_junctions()` for its tally of occupied boxes and by a placement
## (`CarStrategy.is_clear_of_crossing_traffic()`), so what a placement keeps clear is exactly what the
## negotiation keeps cars out of. A car holds a box when
## - it is in a turn's arc: the whole box, both axes (see `turning_in()`);
## - its body is inside it: its own axis;
## - or it is within sight of it and too close to stop short of it (the commit rule: counted as
##   already in, never asked to brake): its own axis.
## `STANDS_IN_THE_BOX` is set on the first two.
func box_held() -> Vector3i:
	var turning := turning_in()
	if turning.x >= 0:
		return Vector3i(turning.x, turning.y, HOLDS_NORTH_SOUTH | HOLDS_EAST_WEST | STANDS_IN_THE_BOX)
	var axis := HOLDS_NORTH_SOUTH if travelling_vertically() else HOLDS_EAST_WEST
	var inside := junction_occupied()
	if inside.x >= 0:
		return Vector3i(inside.x, inside.y, axis | STANDS_IN_THE_BOX)
	var distance := distance_to_junction()
	if distance <= Tuning.CAR_JUNCTION_SIGHT and distance < CarStrategy.braking_distance(_speed):
		var ahead := junction_ahead()
		return Vector3i(ahead.x, ahead.y, axis)
	return Vector3i(-1, -1, 0)

## The lane a turning car has reserved a place in, and where in it — `Crowd` puts the pair into the
## index it rebuilds, so the reservation is visible to every car for the whole frame rather than
## only to the ones that happen to look after this one has moved.
func turn_lane_key() -> int:
	if not _turn:
		return -1
	return make_lane_key(_turn.exits_vertically(), _turn.exit_corridor_index(),
			_turn.exit_lane_index(), _turn.exit_heading())

func turn_landing() -> float:
	return _turn.landing() if _turn else 0.0

## How far behind its landing a turning car keeps the lane free, beyond the usual gap (`CarTurn.room_behind_landing()`).
func turn_room_behind_landing() -> float:
	return _turn.room_behind_landing() if _turn else 0.0

## Whether a turning car has the box it turns in (`box_held()`), so that nothing stands between it and its landing
## but its own arc: from when it is too close to stop short of the box, and from the start for a half turn in the
## street, which waits for no box.
func has_the_box_it_turns_in() -> bool:
	if not _turn:
		return false
	var box := _turn.junction_box()
	var held := box_held()
	return box.x < 0 or (held.z != 0 and Vector2i(held.x, held.y) == box)

## Whether this agent has walked out of the patch of city that is being simulated — either off
## the map entirely, or out of the box that travels with the player.
##
## Deliberately asymmetric along the axis of travel: an agent is done as soon as it passes the
## edge it is *heading for*, and gets the depth of the entry band behind the edge it came in at.
## The obvious symmetric version — "outside the box" — makes the approach lane uninhabitable,
## because anything recycled just outside it qualifies again on the very next frame.
##
## **It answers no for everybody `CrowdField.is_well_inside()`**, which `step()` asks first, since that
## one look settles nearly everybody on nearly every tick. The other callers, a walker held at a hut and
## a recycle on a stretch, are few and ask only this.
func _has_left_the_field() -> bool:
	var extent := _map.world_size()
	var limit: float = extent.y if _vertical else extent.x
	var at := _along()
	# Past the room beyond the map: a tile for everybody but a car on the spine, whose tunnel and
	# bridge carry the road on (`has_left_the_map()`).
	if _strategy.has_left_the_map(at, limit):
		return true

	# Across the axis first: a street the box has stopped reaching at all. This is not the rare
	# case it looks like — a player walking north leaves behind everybody on every east-west
	# street she has passed, and they are travelling *along* those streets perfectly happily.
	# Checking it after the along-axis test means never checking it, because an agent always has
	# a direction and the along-axis test always answers.
	var centre := _field.centre_point()
	var half_extent := _field.half_extent()
	var lateral: float = centre.x if _vertical else centre.y
	# A street's width of tolerance, so a corridor half in view keeps the people on it rather
	# than emptying the pavement the player is about to turn onto.
	if absf((position.x if _vertical else position.y) - lateral) \
			> half_extent + _street_now.width_px():
		return true

	# Then along it: past the edge it is heading for, or further behind the edge it came in at
	# than the entry band is deep. The second half is not symmetry for its own sake — the player
	# walks faster than a pedestrian, so anybody going her way is steadily left behind, and
	# without it the pavement in front of her drains into a crowd standing two streets back.
	# Past the edge of the map and still inside its allowance: it is *leaving the city*, which is
	# what the tunnel and the bridge are for. The box's own bounds are clamped to the map, so
	# asking them here would recycle a car on the deck of the bridge, which is wrong.
	if at < 0.0 or at > limit:
		return false

	# `field.along_bounds(_vertical)` built inline from the world size already held: `field.map` is
	# the map every agent is set up with (`Crowd` makes the one field and hands it to all of them).
	var here: float = centre.y if _vertical else centre.x
	var bounds := Vector2(maxf(0.0, here - half_extent), minf(limit, here + half_extent))
	if _direction > 0.0:
		return at > bounds.y or at < bounds.x - ENTRY_SPREAD
	return at < bounds.x or at > bounds.y + ENTRY_SPREAD

## How far this mover's drawn picture reaches past `_along()`, along its axis, which a placement must
## leave inside the map. A mover with no picture needs none; `CrowdAgent` answers for what it draws.
func _entry_picture_clearance() -> float:
	return 0.0

## Whether this agent's own coordinate leaves its picture entirely inside the map — the question
## `_entry_band_fits()` and `_keep_within_the_room_beyond_the_map()` both ask once `entry_room()`
## grants no room past the edge at all, and the one `setup()`'s own placement loop asks too: a
## morning roll lands anywhere in the field's box with no room question asked otherwise, and that
## box is already clamped flush to the true edge near one.
func _within_the_map_with_room_for_its_picture() -> bool:
	var room := _room_for_its_picture()
	var at := _along()
	return at >= room.x and at <= room.y

func _room_for_its_picture() -> Vector2:
	var extent := _map.world_size()
	var limit: float = extent.y if _vertical else extent.x
	var clearance := _entry_picture_clearance()
	return Vector2(clearance, limit - clearance)

## How far outside the box an agent may enter, in px.
##
## **It has to be a band and not a point.** Recycling everybody onto the exact edge coordinate puts
## every car that re-enters a lane on the same pixel — and once cars keep a headway, a pile that
## would sort itself out by driving through itself becomes a permanent stationary queue against the
## boundary. Measured that way: eight overlapping pairs a frame, on a road nobody can see.
const ENTRY_SPREAD := 420.0

## How many rolls a recycle makes for a place to come in at before it settles for one that stood on a
## street though it had no room or was in a pocket.
const ENTRY_ROLLS := 6

## How many it makes at the most, for one of two reasons. When none of those stood on a street at all, its
## last roll is where it comes in, and that can be inside a body (a walker keeps whatever it is placed in
## until it walks out). When every one that did put a car in a junction somebody is in, it would come down
## on them. Rolls are cheap and an agent that cannot be placed on a street in this many has only
## the fallback after the loop.
const ENTRY_ROLLS_AT_MOST := 24

## How many spots on a stretch of street a walker is rolled before it is left out of it (`seat_on()`): a
## stretch may be a park's, or under a body.
const SEAT_ROLLS := 6

## Out of the field at one edge and back in at the other. The population is fixed for the day,
## so the streets around the player never quietly empty out over five minutes.
##
## It enters somewhere in the band outside whichever edge its new direction carries it inward
## from, which is the whole trick: the field is bigger than the screen, so an agent is always
## off-camera when it appears and has walked a few hundred pixels of pavement by the time it
## is visible.
##
## The band itself is kept inside this kind's own room (`entry_room()`) rather than rolled the
## full `ENTRY_SPREAD` and hoped over: near the city wall the box hangs into nothing, and an agent
## rolled into that overhang would walk visibly through the boundary before it reaches the street —
## a walker or an off-spine car has no room out there at all, so its roll never leaves the map, and
## a spine car keeps the same reach it is allowed on the way out. A lane running the other way, or
## on the other axis, is not narrowed at all, so a handful of rolls still settles which one lands
## on a real street.
##
## The entry *point* is rolled inside the same loop and checked too, because a corridor may be park
## for two blocks of its length: a car re-entering there would be standing on grass and would divert
## on the first frame, which is a car appearing in a park and driving out of it.
##
## And it has to be a piece of road **nobody is on**. A recycled car that cannot see the lane it
## lands in leaves the positional resolve to sort it out, which is the resolve doing a placement's
## job. It is only a preference: after `ENTRY_ROLLS` rolls it takes a roll that stood on a street and
## put no car in a junction somebody is in. When none did it rolls on, up to `ENTRY_ROLLS_AT_MOST`: the
## last roll is what it keeps if none stood on a street, and may be inside a body, and a car that keeps
## one in such a junction comes down on whoever is there. An entry band with nothing free in it must
## still put the car somewhere.
##
## **And it has to be somewhere with a way out of it.** A spot inside a pocket — a junction whose
## four arms are all held — is refused exactly the way a spot with no room is, because an agent put
## there walks to one seal, turns, walks to the next and does that until the day ends. That is the
## whole of *"or never spawn in the first place"*; `is_in_a_pocket()` is the question and
## `CrowdPockets` is what answers it without a search per roll.
func _recycle() -> void:
	# A box that outruns its walkers seats them on the streets it comes to: one it has left waits for
	# that where it is, out of everybody's view.
	if _kind == Kind.WALKER and _field.outruns_its_walkers() and _has_left_the_field():
		return
	# While the crowd holds new cars a car does not come back in: it stays where it left the box
	# until the crowd parks it, which is out of everybody's view (the box's edge).
	if _kind == Kind.CAR and _entry_hold != null and _entry_hold.holds() \
			and not _field.has_stretch():
		_held_back = true
		return
	end_the_plan()
	# The look-ahead is a cached answer about where this agent was standing, and a recycle puts it
	# somewhere else; then the kind's own fresh start (a walker's stride, door and answer).
	_scan_at = Vector2i(-9999, -9999)
	_strategy.on_recycled()
	if _field.has_stretch():
		# Whatever asked for the recycle — the end of a street, the edge of the field, a pocket —
		# nothing vanishes in her view: in it the agent turns round where it is instead.
		if not _out_of_view():
			_turn_round()
			return
		_enter_at_a_stretch_end()
		reset_physics_interpolation()
		return
	var legal: Array = []
	var is_clear := false
	for attempt in ENTRY_ROLLS_AT_MOST:
		# `ENTRY_ROLLS` are the preference; the rest are only for an agent none of those stood on a
		# street for, since the last roll is what it keeps then, and that one may be inside a body, and for a car
		# they all put in a junction somebody is in: it would come down on them.
		if attempt >= ENTRY_ROLLS and is_clear:
			break
		_choose_lane(_rng.randf())
		var bounds := _field.along_bounds(_vertical)
		# The roll itself is kept inside this kind's own room rather than rolled the full
		# `ENTRY_SPREAD` and rejected afterwards — see `entry_room()`. Beside a plain edge
		# `bounds.x`/`bounds.y` is already the field's own clamped edge, so a `reach` capped at
		# `bounds.x + entry_room()` (or the mirror on the other side) can never carry `back` past
		# what this kind may stand on, and the near-`ENTRY_SPREAD` band mid-map is untouched because
		# there the cap is never the smaller number.
		var reach := ENTRY_SPREAD
		var beyond := _strategy.entry_room(_direction < 0.0)
		if _direction > 0.0:
			reach = minf(reach, bounds.x + beyond)
		else:
			var extent := _map.world_size()
			var limit: float = extent.y if _vertical else extent.x
			reach = minf(reach, limit + beyond - bounds.y)
		var back := _rng.randf() * maxf(reach, 0.0)
		_set_along(bounds.x - back if _direction > 0.0 else bounds.y + back)
		_strategy.hide_the_spine_entry()
		_set_cross(_lane_centre)
		if not _entry_band_fits() or not _stands_on_a_street():
			continue
		if not _strategy.is_in_a_pocket() and _strategy.has_room_here() \
				and _strategy.is_clear_of_crossing_traffic() and _strategy.can_go_on_from_here():
			legal = []
			break
		if not is_clear:
			is_clear = _strategy.is_clear_of_crossing_traffic()
			if legal.is_empty() or is_clear:
				legal = _placement_taken()
	if not legal.is_empty():
		_take_the_placement(legal)
	_strategy.join_the_back_of_the_queue()
	_settle_junction()
	_strategy.claim_the_road_here()
	_strategy.hold_the_box_here()
	_gap_ahead = INF
	junction_hold = INF
	gate_hold = INF
	_keep_within_the_room_beyond_the_map()
	# The loop above only ever *tries* for `_stands_on_a_street`; six misses in a row near a true
	# edge leave whatever the best roll was. `_keep_within_the_room_beyond_the_map` holds that to
	# `entry_room()` — nothing at all for anybody but the spine's own car, which is already
	# standing somewhere real — so this branch is for a miss `_stands_on_a_street` refuses for a
	# reason the room does not reach: a closed segment, a soft seal, a body already standing there.
	# Pulled onto the map's own last row or column here, the one lane still guaranteed to exist,
	# because `cannot_go_on` refuses the very step that would drift it back onto the street on its
	# own.
	if not _stands_on_a_street():
		var extent := _map.world_size()
		var limit: float = extent.y if _vertical else extent.x
		# `limit` itself is one past the last tile's own far edge, the same fencepost
		# `world_to_tile` always floors away — so the clamp's own top has to give up a whole
		# pixel or it can land exactly on the line and read as out of bounds again.
		_set_along(clampf(_along(), 0.0, limit - 1.0))
	_come_in_anew()
	# A recycle is a jump, so the drawing starts again from where it landed rather than being
	# interpolated across the map from where it left (see `_ready()`).
	reset_physics_interpolation()

## Whether this agent is about to step off the end of a stretch's street into the void: the tile
## half a tile ahead of it, along its lane, is ground the stretch cut off (`CityMap.is_cut_off()`).
## A wall is not this — a street that ends at a building is turned at as everywhere else. It leaves
## there only out of her view (`_out_of_view()`); in it the end is a wall.
func _walks_off_the_stretch() -> bool:
	var ahead := Vector2(_lane_centre, _along()) if _vertical else Vector2(_along(), _lane_centre)
	ahead += (Vector2.DOWN if _vertical else Vector2.RIGHT) * signf(_direction) * (0.5 * Tuning.TILE_SIZE)
	return _map.is_cut_off(_map.world_to_tile(ahead))

## **A recycle on a stretch: in at one of its ends, out of her view.** *(azure-beaver, proposed and
## built: "walkers and cars recycled at the stretch's ends".)* The scene's crowd is the street she
## walks and nothing beyond it exists, so an agent that walks off one end comes back in at an end,
## rolled from the field's own ends (`CrowdField.stretch_ends`) that are out of every view
## (`beyond_every_view()`), heading in: a car on the lane that drives that way, a walker on any
## lane its footway has there, each at its ordinary speed. The same ground and room a recycle
## anywhere asks for are asked here, for a handful of rolls, including the final queue position.
## With no accepted entry, or every end in view, it turns
## round where it is, at the end it left by, which is out of view or it would not have left.
func _enter_at_a_stretch_end() -> void:
	var before := _placement_taken()
	var ends: Array[Dictionary] = []
	for end in _field.ends_of_the_stretch():
		var along := _lattice.cross_streets(end.vertical).axis().middle_of(end.along)
		var across := _lattice.streets(end.vertical).middle_px(end.corridor)
		if beyond_every_view(Vector2(across, along) if end.vertical else Vector2(along, across)):
			ends.append(end)
	if ends.is_empty():
		_turn_round()
		return
	for _attempt in 8:
		var end: Dictionary = ends[_rng.randi_range(0, ends.size() - 1)]
		_face(end.vertical)
		_corridor = end.corridor
		_direction = end.direction
		var along_tile: int = end.along
		if not _strategy.enter_at_an_end(along_tile):
			continue
		_cruise = _speed
		_set_along(_crossing_now.axis().middle_of(along_tile))
		_lane_centre = _lane_centre_here()
		_set_cross(_lane_centre)
		_junction = -1
		drop_the_turn()
		_turned_in = Vector2i(-1, -1)
		_turn_back_hold = 0.0
		_forget_the_detour()
		if not _stands_on_a_street() or _strategy.is_in_a_pocket() or not _strategy.has_room_here():
			continue
		_strategy.join_the_back_of_the_queue()
		_settle_junction()
		# The lane can lie nearer the picture than the street's middle, and joining a queue can
		# move it again. Check the final placement, not merely the candidate street end.
		if not beyond_every_view(position) or not _stands_on_a_street():
			continue
		_strategy.claim_the_road_here()
		_gap_ahead = INF
		junction_hold = INF
		gate_hold = INF
		_come_in_anew()
		return
	# No accepted entry is no teleport. The original point was already off camera; turn there.
	_take_the_placement(before)
	_turn_round()
	_strategy.claim_the_road_here()

## The lane and the spot one placement roll settled on, kept so that a later roll which turns out
## worse can be given the earlier one back.
##
## **A roll cannot be replayed, which is why this exists.** `_choose_lane()` draws from `_rng`
## itself — the corridor, the lane within it, the direction and the speed — so calling it again with
## the same argument picks a different lane and moves the stream on. The state it wrote is the only
## copy of that decision there is.
##
## It carries everything `_choose_lane()` writes that a placement depends on. The rest of what that
## function clears — the junction it is standing in, a planned turn, a detour — is the same after
## every roll of one loop, so there is nothing there to put back.
func _placement_taken() -> Array:
	return [_vertical, _corridor, _lane, _direction, _speed, _lane_centre, position]

## Puts back a placement `_placement_taken()` kept. See that function.
func _take_the_placement(taken: Array) -> void:
	_face(bool(taken[0]))
	_corridor = int(taken[1])
	_lane = int(taken[2])
	_direction = float(taken[3])
	_speed = float(taken[4])
	_cruise = _speed
	_lane_centre = float(taken[5])
	var at: Vector2 = taken[6]
	position = at
	_move.place(at)
	end_the_plan()

## However the rolls above landed, an entry point may not sit further past the map's true edge
## than `entry_room()` allows this kind to arrive at — zero for everybody but a car on the spine —
## and where that is zero, it may not sit closer to the true edge than its own picture needs either.
##
## **`ENTRY_SPREAD` is a car's-length band and every kind shares it**, because the *normal* job of
## a spread is an off-screen buffer inside the box, which every kind wants the same amount of. The
## fallback below it is the trap: the roll above is already kept inside this kind's own room, but a
## `join_the_back_of_the_queue()` retreat or a stale `_placement_taken()` from an earlier attempt
## this frame is not, so this stays the one place that holds the final answer to it regardless of
## how it got there. Without this a walker can appear already standing on the crossing, which is
## the one thing only a car may do.
##
## **A centre sitting exactly on the true edge is not far enough in**, whatever `entry_room()`
## says: the picture is what a player actually sees, and `_entry_picture_clearance()` is how far
## past the coordinate this kind's own picture reaches. So wherever `entry_room()` grants nothing
## past the edge, this clamps inward to that clearance instead of out to the true edge itself.
func _keep_within_the_room_beyond_the_map() -> void:
	var extent := _map.world_size()
	var limit: float = extent.y if _vertical else extent.x
	var north := _strategy.entry_room(false)
	if north <= 0.0:
		var clearance := _entry_picture_clearance()
		_set_along(clampf(_along(), clearance, limit - clearance))
		return
	_set_along(clampf(_along(), -north, limit + _strategy.entry_room(true)))

## Whether the entry point the roll above landed on is ground this kind's own room reaches.
##
## **A check on the landed point, not a prediction of the band**: the roll itself is kept inside
## `entry_room()` — see the `reach` computed in `_recycle()`'s loop, capped at
## `bounds.x + entry_room()` (or the mirror) rather than rolled the full `ENTRY_SPREAD` and
## rejected afterwards. That makes this trivially true for anything the clip already reached, which
## is the point: it is a stated invariant rather than a silent assumption, and it is what
## lets a car on the spine in through the tunnel or off the bridge — `entry_room()` grants that
## kind the tunnel's roof depth in the north and the bridge deck's length in the south, so the
## same roll that would refuse anybody else still lands a southbound spine lane beside the north
## edge inside the tunnel.
##
## **Zero room past the edge is not the same question as "does the picture fit."** A centre exactly
## on the true edge satisfies "no room past it" trivially, so where `entry_room()` grants nothing
## past the edge, the roll also has to leave room for the picture on the near side of it —
## `_within_the_map_with_room_for_its_picture()` is that second question.
func _entry_band_fits() -> bool:
	var north := _strategy.entry_room(false)
	if north <= 0.0:
		return _within_the_map_with_room_for_its_picture()
	var extent := _map.world_size()
	var limit: float = extent.y if _vertical else extent.x
	var at := _along()
	return at >= -north and at <= limit + _strategy.entry_room(true)

# ------------------------------------------------------------------- hooks ---
# What a mover leaves to the crowd member built on it: the picture it keeps, the clocks only a crowd
# member has, and what it wears. Each does nothing here.

## Takes up whatever else depends on the kind, once `_take_kind()` has installed its strategy.
func _kind_installed() -> void:
	pass

## Starts the picture's own state afresh for a placement: a walker's stride at rest.
func restart_the_picture() -> void:
	pass

## Advances the picture's own state by `covered`, the ground this tick took it over and which way — a
## walker's stride, a car's bob. Asked by the strategies at the point of the frame where their kind
## advances it.
func advance_the_picture(_covered: Vector2) -> void:
	pass

## What this mover wears, chosen from its own `_rng` at the end of a placement.
func _dress() -> void:
	pass

## Called when the traffic has brought this mover back in at the field's edge, which is where it may be
## someone else to look at. It draws nothing from `_rng`.
func _come_in_anew() -> void:
	pass

## Whether nobody saw it at the end of its last tick, so that it may go on by a plan. Not for a mover with no picture.
func _is_unseen() -> bool:
	return false

## Ends a frame of somebody unseen where nothing of his is inside `drawn`, and says whether it did: `end_the_frame()` for him
## alone, but for the picture, which is caught up with later (`_catch_up()`). Its clocks have run by `delta` either way.
func _ends_the_frame_unseen(_delta: float, _drawn: Rect2) -> bool:
	return false

## Ends every frame that is not skipped, once: the crowd member runs its clocks down by `delta` and
## redraws what changed in its picture, answering whether it asked for a redraw. A hook rather than
## two, because each hook is a call every agent pays every frame.
func end_the_frame(_delta: float) -> bool:
	return false
