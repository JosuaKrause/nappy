class_name RegionPlan
extends RefCounted
## One region growth's result for a day: which boundary crossings are wall today and which are
## doors, plus the bodies the wall and the doors stand as. Built by `RegionPlanner.plan_day()` (and
## a scene recipe's authored checkpoint through `RegionPlanner.stand_door()`), which add to it
## through the `add_*` methods; every other class asks it through the readers.
##
## The readers hand the plan's own arrays back for reading: a caller that wants to change a plan
## uses an `add_*` method.

## Boundary segments that are wall today: the whole day if before `Tuning.REGION_WALL_FIRST_DAY`,
## since nothing is drawn before then. Asked through `wall_segments()`.
var _walls: Array[StreetNetwork.Segment] = []
## Boundary segments the day's tree crosses: a hut on each pavement and a gate over the road, from
## `Tuning.REGION_WALL_FIRST_DAY`. Asked through `door_segments()`; see `_door_bodies`.
var _doors: Array[StreetNetwork.Segment] = []
## Through-alley rects that are **crossings** (`RegionPlanner.ground_region_of` differs at their two
## mouths), each of them wall on every day the wall stands, since no route goes through an alley
## (`RouteTree`), both mouths walled: the alley equivalent of `_walls`. Asked through
## `walled_alleys()`.
var _alley_walls: Array[Rect2i] = []
## The wall's own bodies, as `EventPlan`: hard seals of the roadblock row, one tile deep at a
## boundary segment's mouth or an alley's two mouths. Kept as its own list, appended to the day's
## plan (`EventManager.plans()`) by the caller, rather than merged anywhere: a caller that only
## wants to know where the wall runs never has to filter it back out of the day's whole plan.
## Asked through `wall_plans()`.
var _wall_bodies: Array[EventPlan] = []
## The door structure's own bodies: two `checkpoint_hut`s and a `checkpoint_gate` at every street
## door's mouth. Kept apart from `_wall_bodies` for the same reason. Asked through `door_plans()`.
var _door_bodies: Array[EventPlan] = []
## One `GateState` per street door, in the same order as `_doors`: `Crowd` reads this to know
## where today's gates are and to raise and lower them; the `checkpoint_gate` `EventPlan` at the
## same crossing carries the identical object. Asked
## through `gate_states()`.
var _gates: Array[GateState] = []

## Where the traffic lights stand that a wall of today stands over, which are not seen today. Asked through
## `lights_taken_down()`.
var _lights_down: Array[Vector2] = []

# ----------------------------------------------------------------------- readers ---

## The boundary segments that are wall today.
func wall_segments() -> Array[StreetNetwork.Segment]:
	return _walls

## The boundary segments the day's tree crosses, each a door.
func door_segments() -> Array[StreetNetwork.Segment]:
	return _doors

## The crossing alleys' rects that are wall today.
func walled_alleys() -> Array[Rect2i]:
	return _alley_walls

## The plans the wall's bodies stand as.
func wall_plans() -> Array[EventPlan]:
	return _wall_bodies

## The plans the doors' bodies stand as.
func door_plans() -> Array[EventPlan]:
	return _door_bodies

## Where the traffic lights taken down for the day stand.
func lights_taken_down() -> Array[Vector2]:
	return _lights_down

## The gates of today's street doors, in the order of `door_segments()`.
func gate_states() -> Array[GateState]:
	return _gates

# ----------------------------------------------------------------------- builders ---

## Records `segment` as wall today.
func add_wall(segment: StreetNetwork.Segment) -> void:
	_walls.append(segment)

## Records `segment` as a door today.
func add_door(segment: StreetNetwork.Segment) -> void:
	_doors.append(segment)

## Records a crossing alley's `rect` as wall today.
func add_walled_alley(rect: Rect2i) -> void:
	_alley_walls.append(rect)

## Takes the traffic lights standing at `places` down for the day.
func take_down_lights(places: Array[Vector2]) -> void:
	_lights_down.append_array(places)

## Adds the plan one wall body stands as.
func add_wall_plan(body: EventPlan) -> void:
	_wall_bodies.append(body)

## Adds the plans a wall stands as.
func add_wall_plans(bodies: Array[EventPlan]) -> void:
	_wall_bodies.append_array(bodies)

## Adds the plan one door body stands as.
func add_door_plan(body: EventPlan) -> void:
	_door_bodies.append(body)

## Adds the gate of the street door just recorded.
func add_gate(gate: GateState) -> void:
	_gates.append(gate)
