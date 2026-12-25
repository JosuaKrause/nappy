class_name LaneStrategy
extends RefCounted
## What differs between a walker and a car moving on the lattice's lanes, behind one set of
## questions the mover asks: `WalkerStrategy` and `CarStrategy` answer them, and `LaneMover` — the
## mover — keeps everything the two kinds share (the lane it is in, its look-ahead, the held step,
## placement and recycling, junction and queue questions) and never asks which kind it is.
##
## **One object per agent, handed its mover once.** A strategy holds the state only its kind has (a
## walker's door hold and sidesteps, a car's turn planning) and reads and writes the mover's lane
## state directly: the two are one feature split by kind, and the lane state stays on the mover
## because both kinds' every frame reads it. `LaneMover._take_kind()` installs one, as the agent
## is made of a kind (`CrowdAgent.new()`) and as `setup()` places it.
##
## The answers below are the neutral ones — what a body with no rule of its own about the question
## does — and each kind overrides the questions it has a rule for.

## The layers both kinds ask first of a tile: today's closures, the fenced park's ground included.
static var _closed_today := Mover.of(Mover.CLOSED)

## The mover this strategy belongs to.
var _mover: LaneMover

## Half the length of the body along its own line of travel, which is what actually enters a
## junction box first and leaves it last. Zero for a walker, who is not what a box is rationed
## between.
var nose := 0.0

## How close the thing it cannot pass has to be before this agent does anything about it, in
## tiles — the whole of the difference between how the two kinds meet a barrier.
##
## **A car acts on the whole look-ahead because its answer is a junction away.** A turn is an arc
## that needs a junction box to fit in, and reversing where it stands is the last resort with no
## path in it, so a car that drove up to a wall would stand there nose-on and take the street behind
## it with it. It has to decide while the last junction is still in front of it, which is what
## `LaneMover.Lane.lookahead_tiles()` is measured to reach.
##
## **A walker acts only on the next tile, because its answer costs a stride.** *(2026-09-19:
## "pedestrians should only avoid the area if they cannot reach it physically. right now they give
## up if there is an event at all when they should only give up if they touch an impassable wall".)*
## A person turns round on the spot, so nothing is bought by deciding early and a great deal is
## lost: a street given up from a junction away is a street with nobody on it for the whole of its
## length, which is how side streets and sealed-off blocks came to stand empty. One tile rather than
## zero because the look-ahead is cached per tile and the step that would carry a walker into the
## thing is held (`LaneMover._keep_out_of_a_body()`), so "the next tile is shut" is the last moment
## a decision can still be taken with room to take it in.
var acts_within := 1

## Whether a segment held for today is shut to this agent. **A hold shuts a street to a car and not
## to a walker, and the asymmetry is the manoeuvre rather than a policy.** *(2026-09-19:
## "pedestrians should only avoid the area if they cannot reach it physically … they should only
## give up if they touch an impassable wall".)* Every held segment has something standing across the
## whole of it somewhere along its length — a hard seal, a region wall, a closure's barriers — and a
## car has to be turned away *before* it reaches that, because it cannot turn round against a
## barrier and one stopped nose to a wall holds the junction behind it. A walker turns in a stride
## wherever it is standing, so it needs no warning at all: it walks the street until it meets the
## body, which `CityMap.obstructed_tiles` records like any other, and turns there. The hold is what a
## car reads and the body is what a walker reads.
var shut_by_a_hold := false

## True while this agent has run out of road in **both** directions — only ever a car: less than a
## half turn's worth ahead of it and less than a half turn's worth in the lane it would reverse
## into. The mover recycles it once nobody can see it; `CarStrategy` sets and clears it.
##
## **It is a pocket one scale down.** A junction with all four arms shut catches a body between
## walls and `CrowdPockets` is what names that; a lane can be caught the same way between a
## precinct's paving and a solid body parked on it, which is a stretch of road too short to turn
## round in and is not a junction at all, so nothing above the lane can see it. What a body with
## nowhere to go does is settled — it stands where it is, and it leaves the way anybody else leaves
## the field, once nobody can see it go. Cleared by `_look_ahead()` the moment the road in front of
## it is clear again, so a seal that lifts puts the car back on the road rather than leaving it
## marked for the rest of the day.
var nowhere_to_turn := false

## Whether the look-ahead is asked from this agent's lane centre rather than from its body — a car's,
## not a walker's.
##
## **A car's question is about its lane.** The two are the same tile for a car sitting on its centre
## line and are different tiles for one that is still steering onto it, and the row either side of
## a carriageway lane is the *other* lane or the kerb — where a solid body that this car will never
## meet stands, and where a precinct's paving begins. A scan taken from the body's own tile
## therefore reports a wall two tiles ahead that is not on this car's road at all, and reports it
## *intermittently*, as the body crosses the row boundary and back: **a lane decision is stated over
## the lane, never over where the body happens to be.** A walker keeps asking from its body,
## because a walker with a detour running really is on the ground it is standing on and
## `WalkerStrategy._step_around_a_body()` is a question about that ground.
var scans_from_its_lane := false

## What today puts down that stops this kind, from the map's blocked record (`Mover`): where it may
## be placed and where it may stand.
var today: Mover

func _init(mover: LaneMover) -> void:
	_mover = mover
	_lane = mover.lane()

## What this kind's own code may ask of its mover's lane state (`LaneMover.lane()`).
var _lane: LaneMover.Lane

## The collaborators the mover hands it (`take_parts()`), held as members since they are read many
## times a frame: the map, the crowd's field, the day's traffic and pockets, the mover's own random
## stream and its held move.
var _map: CityMap
var _field: CrowdField
var _traffic: TrafficIndex
var _pockets: CrowdPockets
var _rng: RandomNumberGenerator
var _move: MoveProposal

## Takes up the collaborators its mover works with; asked again whenever the mover is given one.
func take_parts(map: CityMap, field: CrowdField, traffic: TrafficIndex, pockets: CrowdPockets,
		rng: RandomNumberGenerator, move: MoveProposal) -> void:
	_map = map
	_field = field
	_traffic = traffic
	_pockets = pockets
	_rng = rng
	_move = move

## Told whenever its mover comes to run up the screen (`vertical`) or across it: a body is seen as long and as wide as
## its street shows it.
func run_along(_vertical: bool) -> void:
	pass

## Half the length of the body along its line of travel (`nose`).
func body_nose() -> float:
	return nose

## How close, in tiles, a thing it cannot pass has to be before it acts on it (`acts_within`).
func acts_within_tiles() -> int:
	return acts_within

## Whether the look-ahead is asked from its lane's centre line rather than from where it stands.
func scans_from_its_lane_centre() -> bool:
	return scans_from_its_lane

## Whether a segment held for today is shut to this kind (`shut_by_a_hold`).
func is_shut_by_a_hold() -> bool:
	return shut_by_a_hold

## Whether it has run out of road in both directions (`nowhere_to_turn`).
func has_nowhere_to_turn() -> bool:
	return nowhere_to_turn

## What today puts down that stops this kind.
func ground_stopped_today() -> Mover:
	return today

## This agent's own ground shape: a point for a walker, a capsule along the travel axis for a car.
func ground_shape() -> GroundShape:
	return GroundShape.point(7.0)

## The lanes this kind may start in across its corridor, at `along_tile` along it.
func lane_offsets_at(_along_tile: int) -> Array[int]:
	return []

## Why a pinned placement contradicts this kind's own lane rules, or empty when it does not.
func placement_problem() -> String:
	return ""

## The range this kind's ordinary speed is rolled from.
func speed_range() -> Vector2:
	return Vector2.ZERO

## Rolls this agent's answer at a region door, for a kind that has one.
func draw_the_door_answer() -> void:
	pass

## Whether this agent may stand on a tile outside the map.
func may_stand_off_the_map(_tile: Vector2i) -> bool:
	return false

## This kind's own clause of "standing somewhere it could have got to": the ground the mover's
## shared checks have already found open, in bounds and unheld.
func may_be_placed_on(_tile: Vector2i) -> bool:
	return true

## Whether a roll of the crowd's own may put this kind there too, of the ground it may be placed on: a place written into a
## scene (`LaneMover.setup_at()`) is not asked.
func may_be_rolled_onto(_tile: Vector2i) -> bool:
	return true

## Hands this agent the curbs, the gaps in the traffic and the people on the roads, for a kind that waits at a curb.
func use_curbs(_curbs: CurbPlaces, _gap: GapInTheTraffic, _people: PeopleOnTheRoad) -> void:
	pass

## Whether a region door's segment, held for today, is shut to this agent.
func door_is_shut(_key: Vector3i) -> bool:
	return false

## Whether this agent stands on carriageway today's seals have shut in. See `CrowdPockets`.
func is_in_a_pocket() -> bool:
	return false

## This kind's own start of a frame, before the lane step. True when the frame ends here — the agent
## has moved itself, or stands held where it is (and has been recycled if it had to be) — so the
## lane step, look-ahead and recycling do not apply.
func begin_frame(_delta: float) -> bool:
	return false

## Lays `plan` for as many ticks from the next one on as nothing this kind asks on a tick can get another answer, or leaves it
## as it is, which is ended (`LaneMover.step()`). `delta` is the length of a tick.
func lay_a_plan(_plan: LanePlan, _delta: float) -> void:
	pass

## For how many ticks from the next one on `begin_frame()` would only count one down for somebody on a plan, and his pace is
## the plan's.
func is_quiet_for() -> int:
	return 0

## `ticks` ticks have gone by that `begin_frame()` was not called for (`is_quiet_for()`).
func let_ticks_pass(_ticks: int) -> void:
	pass

## The speed the lane step advances at this frame, from the speed the agent travels at.
func paced(speed: float) -> float:
	return speed

## The velocity this agent travels at, from its heading times its speed.
func paced_velocity(moving: Vector2) -> Vector2:
	return moving

## This kind's own part of a frame after the lane step and before the look-ahead. `covered` is the ground the
## step took the body over, as it was committed: nothing for one held where it stands.
func after_the_step(_covered: Vector2) -> void:
	pass

## Told when the look-ahead starts a fresh scan from `here`.
func on_new_scan(_here: Vector2i) -> void:
	pass

## Told when a fresh scan finds the road ahead clear as far as it looks.
func on_the_road_clear() -> void:
	pass

## Whether this agent cannot travel a tile, `vertical` being the axis it travels along.
func cannot_go_on(_vertical: bool, _tile: Vector2i) -> bool:
	return false

## The kind of `ClearGround` a tile is looked up as for this agent travelling along `vertical`'s
## axis: the tiles it answers clear are ones `cannot_go_on()` answers false for, whoever asks. None
## (0) for a kind with no such answer, which asks `cannot_go_on()` of every tile.
func clear_ground_kind(_vertical: bool) -> int:
	return 0

## Whether this agent's own centre may be on a tile.
func may_stand_on(_tile: Vector2i) -> bool:
	return true

## What this agent does about the thing it cannot pass, once it is within `acts_within` tiles.
func divert(_delta: float) -> void:
	pass

## Told once the mover has reversed this agent's direction where it stands.
func on_turned_round() -> void:
	pass

## One stride of this body, in px: the unit an about-face commits its new heading for.
func stride_length() -> float:
	return 1.0

## Picks a corridor, a lane in it, a direction and a speed. `roll` decides the axis for a kind that
## splits it evenly.
func choose_lane(_roll: float) -> void:
	pass

## Puts the mover in a lane of one corridor, where it stands along it: `choose_lane()` with the street
## already picked. Only a walker is placed on a street somebody else picks (`LaneMover.seat_on()`).
func choose_lane_of(_vertical: bool, _corridor: int) -> void:
	pass

## Where this agent travels in its lane, across its corridor.
func lane_centre_here() -> float:
	return 0.0

## Drops whatever sidestep state this kind keeps beside the mover's steering offset.
func forget_the_detour() -> void:
	pass

## Gets this agent out of her way, for a kind that does.
func step_aside(_away: Vector2, _distance: float, _seconds: float) -> void:
	pass

## The clear road from its nose to an event figure it would stand for, looking `_reach` ahead of
## its centre, `INF` for none or for a kind that does not stand for one.
func road_before_a_figure(_reach := Tuning.CAR_ZEBRA_SIGHT) -> float:
	return INF

## Whether a parked event figure ahead blocks its way the way a closed tile does, for a kind that
## turns round at one (`CarStrategy.blocked_by_a_figure()`, inbox #909 in freckled-moose).
func blocked_by_a_figure() -> bool:
	return false

## Gets out of the way of somebody at `here` going `velocity`, for a kind that does.
func make_way_for(_here: Vector2, _velocity: Vector2) -> void:
	pass

## **The crowd found her on the road** (`Crowd._horn()`), `_ahead` px ahead of its centre and `_across` px to the side
## of its line (toward `Vector2(-heading.y, heading.x)`, and less than nothing the other way), where her road's horn
## is `_seconds` long: told before it is asked whether it sounds its horn, for a kind that answers to her by what it
## does next. Nothing, for a kind that does not.
func find_her_ahead(_ahead: float, _across: float, _seconds: float) -> void:
	pass

## **Whether it sounds its horn at her**, where her road's horn is `_seconds` long, once told where she is
## (`find_her_ahead()`): never, for a kind with no horn.
func sounds_its_horn_at(_seconds: float) -> bool:
	return false

## **Gives way, on this step, to the movers that keep their course** — event figures, event cars and
## cordon officers (`SeparationPass`, the map's): changes the step its mover has proposed
## (`LaneMover._move`) before the mover's own check holds it to the tiles it may stand on, for a kind
## that gives way. The crowd yields and an event figure keeps its course (inbox #884 in
## plaid-raven), so this is the only half of a meeting that moves anybody.
func give_way_on_the_step(_delta: float) -> void:
	pass

## One frame of this agent's own crossing of a checkpoint door, for a kind that crosses one.
func advance_the_door_hold(_delta: float) -> void:
	pass

## Whether this agent, at `at` along its axis on a map `limit` long, has gone past the edge of the
## map: a tile past it, for everybody but a car leaving by the spine. Outside the map is water,
## forest and mountainside, painted ground with no road on it, and the pavements do not carry on.
func has_left_the_map(at: float, limit: float) -> bool:
	var room := float(Tuning.TILE_SIZE)
	return at < -room or at > limit + room


## How far past the true edge a fresh recycle of this agent may land: nothing, for everybody but a
## car arriving on the spine.
func entry_room(_south: bool) -> float:
	return 0.0

## Moves a fresh entry past the map's edge out of anybody's sight, for a kind that enters there.
func hide_the_spine_entry() -> void:
	pass

## Told when the mover recycles this agent, before the placement's rolls.
func on_recycled() -> void:
	pass

## Whether this body is inside a checkpoint hut now, held there and not drawn: nobody can see it, so
## nobody can take it (`Crowd.walker_near()`). Only a walker is ever held so.
func is_held_at_a_door() -> bool:
	return false

## Takes up a lane and a speed at a stretch's end, the axis, corridor and direction already set.
## False when this kind has no lane there.
func enter_at_an_end(_along_tile: int) -> bool:
	return false

## Moves a fresh entry that has no room where it was put behind whatever already stands in its lane, short of a
## junction box it could not leave, for a kind that queues.
func join_the_back_of_the_queue() -> void:
	pass

## Tells the traffic index this agent is here, for a kind that queues.
func claim_the_road_here() -> void:
	pass

## Tells the traffic index which junction box this agent holds where it stands, for a kind that
## drives through them.
func hold_the_box_here() -> void:
	pass

## Whether this agent stands where no body on the crossing arm holds the same junction box.
func is_clear_of_crossing_traffic() -> bool:
	return true

## Whether an agent put down here has a way to go on from: the road before it, or room to turn round.
func can_go_on_from_here() -> bool:
	return true

## Whether this agent stands in a piece of its own lane nobody else is in, and could leave the junction box it
## stands in.
func has_room_here() -> bool:
	return true

## The crowd worked out what she means to it on its way this tick (`WayPastHer`). Nothing, for a kind that is no danger to
## her.
func be_told_of_her(_answer: WayPastHer) -> void:
	pass

## What she means to it on its way, as it was last told: nothing, for a kind that is no danger to her.
func past_her() -> WayPastHer:
	return WayPastHer.new()

## What she means to it on the way it will drive from here: nothing, for a kind that is no danger to her.
func way_past(_her: HerOnTheStreet) -> WayPastHer:
	return WayPastHer.new()

## The px a car may still drive for whoever of the crowd is on the road before it, `INF` for nobody, and whether it waits
## before the junction for them (`PeopleOnTheRoad`): told once a tick.
func be_told_of_the_people(_room: float, _waits_before_the_junction: bool) -> void:
	pass

## Whether nothing but people of the crowd keeps it out of the junction ahead, and whether its light there is red: told once a
## tick to a car that comes to one.
func be_told_of_the_junction(_is_free_but_for_people: bool, _is_red: bool) -> void:
	pass

## Whether it has its turn: it has stood its time before the junction, and nothing but people of the crowd keeps it there.
## Whoever comes to the curb lets it go.
func has_its_turn() -> bool:
	return false

## It counts as having stood its time before the junction ahead already, longer than anybody at the curb has waited: they let
## it go at once. Nothing to a kind that waits for no turn.
func has_stood_its_time_already() -> void:
	pass

## Whether it waits before the junction for somebody of the crowd.
func waits_for_people() -> bool:
	return false

## Seconds a car has stood first before the junction it is at with no red light, or in it for people of the crowd.
func has_stood_before_the_junction() -> float:
	return 0.0
