class_name CarStrategy
extends LaneStrategy
## How a car in the crowd moves on the lanes: the half of a `LaneMover` that only a car has.
##
## A car keeps to its own lane on the right of the carriageway and cannot step anywhere else, so
## everything it does about the road ahead is decided early and checked before it moves: it gives
## way by braking toward a point (a zebra somebody waits at, a junction it has no right to, a gate,
## the car in front), turns only along an arc it has planned and found room for, is warned off a
## held street a junction away, and leaves the city by the spine's tunnel or bridge. The walker's
## half is `WalkerStrategy`; what both share is the mover, `LaneMover`.

## The places `_plan_a_turn()` looks for room, in the order it tries them, and the slots of
## `_turn_refusals`. See that function for what each one is.
enum TurnCandidate { NEAR_ARM, FAR_ARM, BOX_ABOUT_FACE, STREET_ABOUT_FACE }

## What turned one candidate arc away — the answer `_commit_to_a_turn()` gives back.
##
## **Read the list in two halves, and the split is the whole point of naming them.** `LANDING_TAKEN`
## is another car standing where this one wants to stop, and another car drives away, and `SHE_IS_THERE` is her, whom it
## waits for as long as she stands; everything below them is the ground, the geometry or the map, and none of those changes while the car waits
## where it is. So a refusal from the first half means *ask again next frame* and one from the
## second means *this arc will never fit from here*.
enum TurnRefusal {
	FITS,              ## Not a refusal: the car is committed to this arc.
	NOT_TRIED,         ## The planner stopped before this slot, or there is no such arm at all.
	LANDING_TAKEN,     ## Somebody is parked where the arc ends. Temporary.
	SHE_IS_THERE,      ## She stands where a half turn in the street would come. Temporary.
	OUT_OF_SIGHT,      ## The run-up is longer than a car can see a junction from.
	PAST_THE_BLOCKAGE, ## The run-up would drive through the thing being turned away from.
	TOO_TIGHT,         ## What is left of the junction is a tighter arc than a car can turn.
	SWEEP_BLOCKED,     ## The body would pass over ground a car may not drive on.
	EXIT_PLUGGED,      ## The street the arc lands in has no room to turn round in further on.
}

## Which call reversed a car where it stood. `NONE` on a planner run that did not.
enum TurnRoundCause {
	NONE,
	OFF_THE_STREET,   ## Standing on ground no arc could legally sweep from — already illegal.
	STOPPED_NO_ROOM,  ## At rest with less than a nose's length of manoeuvring room in front.
}

## How hard a car speeds up, in px/s each second: what its horn counts the way it covers by while it speeds up
## (`travel_speeding_up()`).
const CAR_ACCELERATE := 150.0

## **How many times as wide as the car its horn's band is**, twice the strike: the box a car sounds
## its horn by (`sounds_its_horn_at()`), the strike's own length in front of its centre and this wide, so somebody
## about to step into its path hears it before she is in it. Narrower, to the strike's own width, and somebody stepping
## into a moving car's lane hears its horn later or not at all.
const HORN_WIDTHS := 2.0

## The speed a car stands from at once when she could be in its way, in px/s: a px a tick, so slow that nobody sees it
## stop dead. It goes past her at least this fast or not at all: braking down to nothing beside her instead, it takes ten
## seconds and more over a crosswalk she stands near the edge of, and the street behind it waits for as long.
const CRAWLS_AT := 30.0
## How many times as much along its way as across it she goes, at the least, for a car to take her as coming up from
## behind (`_would_brake_into_her()`): within some 40 degrees of its heading.
const COMES_ALONG := 1.2

## The deceleration a car *aims* at when it eases up to a stop line, as opposed to `Tuning.CAR_BRAKE`,
## which is the hardest it can push. Giving way has to be **visible from the kerb**, which is why
## the looking starts at `Tuning.CAR_ZEBRA_SIGHT` rather than at the line, and why the approach is shaped
## by a gentle rate with only the emergency using the hard one.
##
## The relationship, and the one `tests/crowd_rig.gd` states:
## `sqrt(2 · CAR_ZEBRA_APPROACH_BRAKE · Tuning.CAR_ZEBRA_SIGHT) >= Tuning.CAR_SPEED.y` — the fastest car in the
## city begins easing at the moment the zebra comes into sight, rather than holding speed and
## then grabbing the brake at the last legal instant.
##
## **Getting this wrong in the obvious way makes no car ever stop**: shaping the approach with
## `Tuning.CAR_BRAKE` itself puts the onset of braking and the commit point at the *same* moment, so a car
## glides up to the line at full speed, decides it can no longer stop, and drives through. The test
## that catches it is the one that says *where* a car stops rather than whether.
const CAR_ZEBRA_APPROACH_BRAKE := 90.0

## Why each arc `_plan_a_turn()` tried on its last run was refused, one `TurnRefusal` per
## `TurnCandidate` slot — the planner's own record of a decision that otherwise leaves no trace.
##
## **A refusal that is never written down is a manoeuvre nobody can account for.** Every entry in
## `_plan_a_turn()`'s list of places to turn either fits or is turned away by exactly one check, and
## which check it was is the difference between *wait, this will clear* and *this can never fit
## here* — the distinction the planner itself acts on and the one a measurement of the traffic needs
## to read back. Four ints written where the decision is taken, and `tests/probes/m152_car_jumps.gd`
## is what reads them.
var _turn_refusals := PackedInt32Array()

## Which of `_plan_a_turn()`'s two ways out reversed this car where it stood, or `NONE` when the
## last run of the planner did not. Reset at the top of every `_plan_a_turn()`.
var _turn_round_cause := TurnRoundCause.NONE

## Whether this car has already committed to an arc since the last time the road in front of it was
## clear — what tells a turn that was planned and taken apart from one that was never found. Cleared
## by `_look_ahead()` the moment nothing is blocking the lane any more.
var _turned_on_this_approach := false

## Seconds this car has stood at a barrier with an arc that fits everywhere but in the lane it would
## land in. Runs while it waits and is put back to zero the moment anything about the situation
## changes — a turn taken, the road ahead clear again, or a refusal that waiting cannot mend. See
## `_turn_wait_seconds()`.
var _waited_to_turn := 0.0

## Whether this car's last give-way sped it up (`_give_way()`): what its horn is counted by
## (`sounds_its_horn_at()`). The tick's own crowd asks before the car steps, so it reads the last tick's answer.
var _speeding_up := false

## What she means to it on its way this tick (`be_told_of_her()`), one that asks nothing of it for nobody near.
var _past_her := WayPastHer.new()
## Whether it went on before her for that, last tick, rather than brake (`_would_brake_into_her()`).
var _goes_on_before_her := false
## Whether it stood or came down for her in front of it at its last give-way.
var _stopped_for_her := false
## Whether it stood and has not come to its lane's own speed since: until then it stands again for somebody who turns back
## into its way, braking as hard as it can.
var _has_only_begun := false
## Seconds it has stood for her in its way while nothing else held it: what it sounds its horn by there
## (`sounds_its_horn_at()`).
var _stood_for_her := 0.0
## How far over toward the middle of the road it keeps for somebody at the curb (`_keep_over_for()`).
var _berth := LaneBerth.new()
var _over_for_her := 0.0
## What the crowd last told of her, `null` before it did.
var _her: HerOnTheStreet = null
## How it comes down from its speed for her.
var _brakes := WayPastHer.Brakes.new(Tuning.CAR_BRAKE, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT)

## How far this car goes along its own way before its strike first covers her, where the crowd last found her
## (`find_her_ahead()`, `_way_to()` at the strike's half width), or `INF` for not within the reach it counts: what tells its
## horn whether it only passes her (`sounds_its_horn_at()`).
var _way_to_her := INF

## How far this car goes along the same way before its horn's band (`HORN_WIDTHS`) first covers her, or
## `INF` for not within the reach it counts: what its horn is timed by (`sounds_its_horn_at()`, asked right after),
## and `_horn_from_its_middle` the same counted from its middle, for a car too slow to strike.
var _way_to_horn := INF
var _horn_from_its_middle := INF

## The ground a car stands on, a taxi's the same.
var _car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
## That ground as a shape as seen, by whether it runs up the screen.
var _shapes: Dictionary[bool, GroundShape] = {true: _car.shape(true), false: _car.shape(false)}

## When it could touch her (`VehicleTouch`), of the ground it stands on.
var _touch := VehicleTouch.new(_car)

## What stands in a car's way today along a street that runs up the screen, and along one that runs across
## it: the closures and its own lane where a body shuts it (`ShutLanes`). A soft seal takes only the
## pavements, so its carriageway stays open to a car.
var _up_a_street_today := Mover.in_a_lane(true, Mover.CLOSED)
var _across_a_street_today := Mover.in_a_lane(false, Mover.CLOSED)
## The bodies themselves, tile by tile: what the body of a car in a turn may not sweep over, since an arc
## is in no lane.
var _bodies_today := Mover.of(Mover.BODIES)

func _init(mover: LaneMover) -> void:
	super(mover)
	run_along(false)
	# Everything the look-ahead finds, however far it looks on this city's streets.
	acts_within = LaneMover.NOTHING_AHEAD - 1
	shut_by_a_hold = true
	scans_from_its_lane = true

# -------------------------------------------------- the mover's questions ---

## Its nose is as far ahead of its middle as its street shows it: half its length heading across the screen, less up it.
##
## Overrides LaneStrategy.run_along.
func run_along(vertical: bool) -> void:
	nose = _car.half_length(vertical)
	_least_gap = _car.least_gap(vertical)

## The least gap it keeps to the car in front on the street it runs along (`VehicleFootprint.least_gap()`).
var _least_gap := 0.0

## Distance a car needs to stop from a given speed. Used by the crossing logic and asserted
## against `Tuning.CAR_ZEBRA_SIGHT` in `tests/crowd_rig.gd`.
static func braking_distance(speed: float) -> float:
	return speed * speed / (2.0 * Tuning.CAR_BRAKE)

## **How far a car going `speed` drives in `seconds` if it speeds up to its own speed `own`** at
## `CAR_ACCELERATE` and holds it there: `speed × seconds` for a car already at its own speed. What a car's horn
## counts while it speeds up, and the reach a car that is not speeding up does not begin to speed up within
## (`find_her_ahead()`), so the horn of a car pulling off is as long before its strike reaches her as at its speed.
static func travel_speeding_up(seconds: float, speed: float, own: float) -> float:
	if speed >= own:
		return speed * seconds
	var speeding := (own - speed) / CAR_ACCELERATE
	if seconds <= speeding:
		return speed * seconds + CAR_ACCELERATE * seconds * seconds * 0.5
	return (own * own - speed * speed) / (2.0 * CAR_ACCELERATE) + own * (seconds - speeding)

## The ground it stands on (`VehicleFootprint`), as its street shows it.
##
## **No body for a car.** A car's lethality is `TrafficIndex`'s, not a field's, and a `StaticBody2D`
## here would change the crowd's own collision rules rather than only how it looks — see
## docs/EVENTS.md and the **crowd-traffic** skill on why separation between bodies is positional,
## never a shape a car could get pinned against. This shape is the room the car keeps from a figure
## and the tiles it stands on; its long shadow is a picture (`CarLook.cast_on()`).
##
## Overrides LaneStrategy.ground_shape.
func ground_shape() -> GroundShape:
	return _shapes[_lane.is_vertical()]

## The lane it drives is the one that has to be clear, whatever else of the road a body takes.
##
## Overrides LaneStrategy.ground_stopped_today.
func ground_stopped_today() -> Mover:
	return _along_the_street_today(_lane.is_vertical())

func _along_the_street_today(vertical: bool) -> Mover:
	return _up_a_street_today if vertical else _across_a_street_today

## Overrides LaneStrategy.lane_offsets_at.
func lane_offsets_at(_along_tile: int) -> Array[int]:
	return _lane.street().road_lanes()

## Overrides LaneStrategy.placement_problem.
func placement_problem() -> String:
	if _lane.direction() != CrowdLanes.road_direction(_lane.street(), _lane.lane_index()):
		return "car direction contradicts right-hand traffic"
	return ""

## Overrides LaneStrategy.speed_range.
func speed_range() -> Vector2:
	return Tuning.CAR_SPEED

## Off the map is somewhere a car may legitimately stand only on the spine, leaving by the tunnel or
## the bridge — the one place an entry band may begin outside the map.
##
## Overrides LaneStrategy.may_stand_off_the_map.
func may_stand_off_the_map(tile: Vector2i) -> bool:
	return _map.is_main_road(_lane.is_vertical(), _lane.corridor_index()) \
			and (tile.y < 0 or tile.y >= _map.size_in_tiles().y)

## A precinct is paved end to end, so every tile of it says "street" and a car placed there would
## look perfectly settled right up to the moment it drove off down the paving. Asked at placement
## rather than at lane-choosing time because it is a question about a *place*, and the place is not
## decided until the along position is rolled.
##
## Overrides LaneStrategy.may_be_placed_on.
func may_be_placed_on(tile: Vector2i) -> bool:
	return _map.is_driveable_at(_lane.is_vertical(), tile)

## A car's bob and its give-way run every frame. **A car in a turn is following a path that was
## checked before it started**, so none of the lane steering, look-ahead or diverting applies to it:
## the only thing left to decide is how far along the curve it has come. It is not recycled mid-turn
## in her view either — a recycle is a teleport, and half a turn is the one place in a car's life
## where that would be seen. (A car a body has landed on is recycled mid-turn too, where she cannot
## see it: `Crowd.recycle_cars_on()`.)
##
## **A car sealed in** — the one case a placement cannot prevent (`setup()` already refuses to put
## one in a pocket) — stands where the seal caught it, since it cannot turn round against a barrier:
## `_pocket_factor()` reads `velocity()` down to zero, which is where the stopped picture comes from
## for free. Make-way and bump still land from outside, since a standing body still has to be got
## round. It leaves the way anybody else leaves the field, once nobody can see it go.
##
## Overrides LaneStrategy.begin_frame.
func begin_frame(delta: float) -> bool:
	_mover.advance_the_picture(_mover.velocity() * delta)
	_give_way(delta)
	if not _lane.is_in_the_arc():
		_berth.keep(_over_for_her)
		_berth.drives(_mover.speed() * delta)
		_lane.keep_off_its_line(-_curb_side() * _berth.over())
	if _mover.is_turning():
		_follow_the_turn(delta)
		_claim_the_turn()
		return true
	if not is_in_a_pocket():
		return false
	if _lane.is_out_of_view():
		_lane.be_recycled()
	return true

## **A body a pocket has caught is travelling at nothing**, through `_pocket_factor()`: its field is
## a plain falloff rather than one stretched forward, and its projected impact and expected approach
## both answer "nowhere" the way a stopped body's should.
##
## Overrides LaneStrategy.paced_velocity.
func paced_velocity(moving: Vector2) -> Vector2:
	return moving * _pocket_factor()

## Its berth is its steering offset, and is gone with it.
##
## Overrides LaneStrategy.forget_the_detour.
func forget_the_detour() -> void:
	_berth.begin_at()

## Nothing in the way any more, so whatever this car did about the last thing that was is over and
## the next blockage is a fresh approach. See `_turned_on_this_approach` and `nowhere_to_turn`.
##
## Overrides LaneStrategy.on_the_road_clear.
func on_the_road_clear() -> void:
	_turned_on_this_approach = false
	nowhere_to_turn = false
	_waited_to_turn = 0.0

## **A car changes lane with an about-face**: a lane is one side of a carriageway and which side
## depends on the way it is pointing, so a car that only flipped its heading would drive the wrong
## way down its own queue — and `space_out_the_traffic` would then have to resolve a head-on overlap
## the only way it can, by moving a body.
##
## Overrides LaneStrategy.on_turned_round.
func on_turned_round() -> void:
	_lane.turn_round_into(CrowdLanes.road_lane(_lane.street(), _lane.direction()))
	claim_the_road_here()

## A car that leaves the field and comes back in elsewhere has stood for nobody and sped up from nothing there.
##
## Overrides LaneStrategy.on_recycled.
func on_recycled() -> void:
	_speeding_up = false
	_past_her = WayPastHer.new()
	_stopped_for_her = false
	_has_only_begun = false
	_stood_for_her = 0.0
	_way_to_her = INF
	_way_to_horn = INF
	_horn_from_its_middle = INF
	_her = null
	_over_for_her = 0.0

## A car has no gait, and its stride is its own length, the length the body is seen at.
##
## Overrides LaneStrategy.stride_length.
func stride_length() -> float:
	return 2.0 * nose

## **A car picks its axis by weight**, rather than splitting it evenly as a walker does. An even
## split silently caps the main road: the axis is decided *before* the corridor, so `busyness` can
## only redistribute cars **within** an axis, and no weight — 5.0, 50, any number — can put more
## than half the traffic on one north-south street. Measured that way at act I density, the spine
## holds 11.2 cars of forty with a weight five times its neighbours'. So the two decisions are one:
## pick among the corridors of **both** axes in proportion to how busy each is, which is what the
## weight was always supposed to mean.
##
## Overrides LaneStrategy.choose_lane.
func choose_lane(_roll: float) -> void:
	var vertical := _pick_axis_by_weight()
	var corridor := CrowdLanes.pick_corridor_in_range(_rng, _map, vertical,
			_field.placement_corridors(vertical), true)
	var street := _map.lattice().streets(vertical)
	var lane: int = street.road_lanes()[_rng.randi_range(0, 1)]
	_lane.start_in_a_lane(vertical, corridor, lane, CrowdLanes.road_direction(street, lane),
			_rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y))

## A car sits on the line of its lane.
##
## Overrides LaneStrategy.lane_centre_here.
func lane_centre_here() -> float:
	return CrowdLanes.lane_centre(_lane.street(), _lane.corridor_index(), _lane.lane_index())

## A car at a stretch's end enters on the lane that drives that way, at its ordinary speed.
##
## Overrides LaneStrategy.enter_at_an_end.
func enter_at_an_end(_along_tile: int) -> bool:
	_lane.enter_a_lane(CrowdLanes.road_lane(_lane.street(), _lane.direction()),
			_rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y))
	return true

# -------------------------------------------------------- what a car does ---

## Whether this **car** is standing on carriageway today's seals have shut in — a junction with all
## four arms held, and whatever stub of lane is sealed in with it. See `CrowdPockets`.
##
## **A walker is never in one, and that is the record's own rule rather than a shortcut here.**
## Sealed-in ground is ground a person can walk the whole of, turning round at the barrier on the
## end of each stub, so there is nothing to keep walkers out of and nothing to stand still about. A
## car cannot turn round against a barrier, which is the whole difference.
##
## **Asked beside `_stands_on_a_street()` at a placement rather than folded into it**, because the
## two questions have different answers for a car that is already standing somewhere. Ground it
## may not stand on is a state to get out of *now*, which is what `_plan_a_turn()` does about it;
## a pocket is legal ground it simply cannot leave, and the answer to that is to stand where the
## seal caught it and go when nobody is looking, rather than to turn on the spot at all. Folding it
## in would turn the whole pocket into a wall and give every car in one a reason to steer at it
## every frame, which is exactly the state `step()` avoids by asking this question ahead of the
## step instead: nothing below it runs while this is true.
##
## Overrides LaneStrategy.is_in_a_pocket.
func is_in_a_pocket() -> bool:
	if _pockets == null:
		return false
	return _pockets.holds(_map.world_to_tile(_mover.position))

## How fast this car is going as a fraction of its own pace while a pocket has caught it: nothing at
## all while it is standing where the seal caught it, its ordinary pace otherwise. Always one for a
## walker, which is never in a pocket.
##
## A factor beside `_hold_factor()` and `_yield_factor()` for the same reason those two are: nothing
## has to remember what the speed used to be. And it is what makes the stopped picture free —
## everything that draws or predicts a body reads `velocity()` rather than this agent's own step,
## so a car whose step simply stopped advancing would still be drawn and predicted as travelling.
## Reading `velocity()` down to zero here is the same trick a door hold already relies on.
func _pocket_factor() -> float:
	if _pockets == null:
		return 1.0
	return 0.0 if _pockets.holds(_map.world_to_tile(_mover.position)) else 1.0

## Which way a car drives, weighted by the traffic each axis is carrying **inside the field**.
##
## Restricted to the corridors in view for the same reason `pick_corridor_in_range` is: the crowd
## is a population of the box around her, so the question is which streets *she* can see, and a
## spine two miles north is not competing for these cars. A field with no drivable weight in it at
## all — every corridor in view a precinct — falls back to an even split rather than dividing by
## nothing, exactly as the corridor pick does; the caller re-rolls anyway.
func _pick_axis_by_weight() -> bool:
	var vertical_weight := _axis_weight(true)
	var horizontal_weight := _axis_weight(false)
	var total := vertical_weight + horizontal_weight
	if total <= 0.0:
		return _rng.randf() < 0.5
	return _rng.randf() * total < vertical_weight

func _axis_weight(vertical: bool) -> float:
	var span := _field.corridor_range(vertical)
	var total := 0.0
	for index in range(span.x, span.y + 1):
		total += CrowdLanes.busyness_for(_map, vertical, index, true)
	return total

## **A zebra is only the safe way over if the traffic honours it** — otherwise it is paint, and the
## choice between crossing here and jaywalking there has one arm missing.
##
## Braking rather than stopping dead, and from `CAR_ZEBRA_SIGHT` out, because the giving way has to
## be *visible* from the kerb: a player deciding whether to step off needs to see the car slowing,
## not discover afterwards that it would have.
##
## It is also where a car decides not to drive through the one in front, waits its turn at a
## junction, or stops for a checkpoint gate. **The four wants compose by taking the lowest**, which
## is the whole trick: a car held at a box, a car held at a gate, and a car behind another car are
## the same behaviour asked for by different things, and giving any one of them its own brake would
## be a second answer to a question that already has one.
func _give_way(delta: float) -> void:
	var wanted := _lane.cruise_speed()
	if _lane.junction_hold() < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * _lane.junction_hold()))
	if _lane.gate_hold() < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * _lane.gate_hold()))
	# A turn it has committed to: ease toward the speed the arc is taken at over whatever run-up is
	# left, and hold that speed for the whole curve. When the junction came into sight too late for
	# the easing to finish — which the lookahead makes the ordinary case rather than the unlucky one
	# — the car is still braking as it turns, which is what a driver who took a corner a little fast
	# does. See `Tuning.CAR_TURN_SPEED`.
	if _mover.is_turning():
		wanted = minf(wanted, sqrt(Tuning.CAR_TURN_SPEED * Tuning.CAR_TURN_SPEED
				+ 2.0 * CAR_ZEBRA_APPROACH_BRAKE * _lane.turn_run_up()))
	# And the wall itself, for the car that has no manoeuvre that fits. Nothing used to brake for a
	# blockage at all, because reversing on the spot was always available; refusing that has to leave
	# the car somewhere it could have stopped.
	var blockage := _room_to_stop_in()
	if blockage < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * blockage))
	var beside_her := _room_to_turn_round_beside_her()
	if beside_her < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * beside_her))
	# **An event figure in its lane ahead, or coming into it** (inbox #884 in plaid-raven: the crowd
	# yields): braked for like a stop line, so the car stands short of the figure's body rather than
	# driving through it. See `_distance_to_a_figure()`.
	var figure := _distance_to_a_figure()
	if figure < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * figure))
	wanted = minf(wanted, _following_speed())
	# **She may be on its way before it could stand** (`WayPastHer`): it goes no faster than it stands from in time, and
	# for her on the road in front of it, it stands short of where she walks, or where it is. One that came too fast for
	# that, since she has only now come, clears the crosswalk.
	var past_her := _past_her.pace()
	var room := _past_her.room()
	_stopped_for_her = room < INF and (_stopped_for_her or _mover.speed() <= past_her + 1.0 \
			or braking_distance(_mover.speed()) <= room)
	if _stopped_for_her:
		past_her = minf(past_her, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * room))
	var stands_at_once := past_her < 1.0 and _mover.speed() <= CRAWLS_AT + 1.0
	wanted = minf(wanted, past_her)
	var speed := _mover.speed()
	_has_only_begun = speed < VehicleTouch.MOVES_FROM or (_has_only_begun and speed < _lane.cruise_speed() - 1.0)
	# **Its way touches her** (`WayPastHer.may_set_off()`): it stays where it stands for as long as she is there, one that
	# has not come to its speed since stands again, and one that drives goes no faster.
	if _past_her.may_set_off():
		_stood_for_her = 0.0
	else:
		_stood_for_her = _stood_for_her + delta if _has_only_begun and wanted >= Tuning.CAR_STRIKE_MIN_SPEED else 0.0
		wanted = minf(wanted, 0.0 if _has_only_begun or speed < Tuning.CAR_STRIKE_MIN_SPEED else speed)
	_speeding_up = wanted > speed
	var rate := Tuning.CAR_BRAKE if wanted < speed else CAR_ACCELERATE
	_lane.ease_speed_toward(wanted, CRAWLS_AT + 1.0 if stands_at_once else rate * delta)

## The crowd worked out what she means to it on its way this tick.
##
## Overrides LaneStrategy.be_told_of_her.
func be_told_of_her(answer: WayPastHer) -> void:
	_past_her = answer

## Overrides LaneStrategy.past_her.
func past_her() -> WayPastHer:
	return _past_her

## What she means to it on the way it will drive from here.
##
## **One that is not speeding up does not begin to while its way touches her within the reach its speeding up would have**
## in her street's horn (`travel_speeding_up()`): no horn that starts as a car moves can be as early as the contract asks for
## her standing that near it (the traffic fairness contract, the **crowd-traffic** skill). One already speeding up goes on,
## since it began with her out of that reach, so its horn (`sounds_its_horn_at()`) comes a whole horn before its strike
## reaches her. **But until it has come to its speed it stands again for her where it would be within
## `VehicleTouch.SEES_HER_COME`**: somebody it stood for who turns back into its way.
##
## Overrides LaneStrategy.way_past.
func way_past(her: HerOnTheStreet) -> WayPastHer:
	_her = her
	var went_on := _goes_on_before_her
	_goes_on_before_her = false
	# Most cars near her drive over none of her ground and not at her, and their way is not laid.
	var ahead := _ground_ahead()
	if not her.is_near(ahead):
		_over_for_her = 0.0
		return WayPastHer.new()
	_keep_over_for(her.ground())
	var speed := _mover.speed()
	var queues := not _lane.is_in_the_arc() and _lane.gap_ahead() < INF and _lane.leader_speed() < VehicleTouch.MOVES_FROM
	if queues:
		ahead = Rect2(_mover.position, Vector2.ZERO).expand(_mover.position + _mover.heading() * _lane.gap_ahead()).grow(nose)
	var reach := travel_speeding_up(VehicleTouch.SEES_HER_COME if _speeding_up else her.horn_seconds(), speed, _lane.cruise_speed())
	var sets_off := (not _speeding_up or _has_only_begun) and ahead.grow(her.comes_to()).has_point(her.ground().middle()) \
			and not _touch.is_out_of_reach(_mover.position, her.ground(), reach + her.going().length() * VehicleTouch.SEES_HER_COME,
			VehicleTouch.TOUCHES_WITHIN)
	var turns := _lane.turn() != null or _lane.has_just_turned_in()
	var near: Array[HerCrossing] = []
	for crossing in her.crossings():
		if crossing.seconds_until_hers(turns) < INF and ahead.intersects(her.leans_over(crossing)):
			near.append(crossing)
	if near.is_empty() and not sets_off:
		return WayPastHer.behind_one_that_stands() if queues else WayPastHer.new()
	var way := its_way()
	var answer := WayPastHer.of(way, _touch, _brakes, her.ground(), her.going(), near)
	_goes_on_before_her = answer.pace() < speed - 1.0 and _would_brake_into_her(her, near, went_on)
	if _goes_on_before_her:
		return WayPastHer.new()
	# One that has no pace at all stands whatever else is asked.
	if sets_off and answer.pace() > 0.0:
		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	return answer

## **Whether braking would only put its front where she runs**: she comes up from behind it, faster than it drives and
## mostly along its way (`COMES_ALONG`), and could touch it before it stands. Then it drives on, and she is left behind
## its front. Somebody who steps off the curb goes mostly across its way, and is not meant. Driving on has to keep its
## front from her, in one of two ways:
##
## - It is off the `near` crosswalks before she could be level with its front (`_is_off_her_ground_first()`), wherever she
##   is. **One that `went_on` for that goes on when she turns toward it too**: letting go of it half way is what brings its
##   front to her.
## - She is on the road already, and going on as she does she is never in front of it (`_passes_her_driving_on()`). On the
##   sidewalk beside it she comes from behind just as much, and a car that drove on with the crosswalk still before it
##   would be level with her as she turns onto it.
##
## **Only of a car on no turn**: the way of one that turns is not where it heads now, so "behind it" says nothing of where
## its front will be.
func _would_brake_into_her(her: HerOnTheStreet, near: Array[HerCrossing], went_on: bool) -> bool:
	var speed := _mover.speed()
	var heading := _mover.heading()
	var middle := her.ground().middle()
	if _lane.turn() != null or speed <= CRAWLS_AT or (middle - _mover.position).dot(heading) >= 0.0 \
			or _brakes.stands_after(speed) <= _touch.seconds_until_touched(_mover.position, heading, her.ground(), her.going()):
		return false
	var along := her.going().dot(heading)
	var comes_from_behind := along > speed and along > COMES_ALONG * absf(her.going().dot(heading.orthogonal()))
	if (comes_from_behind or went_on) and _is_off_her_ground_first(her.ground(), near):
		return true
	return comes_from_behind and _map.is_carriageway(_map.world_to_tile(middle)) and _passes_her_driving_on(her)

## **Whether its middle, driving on at the speed it has, is past every one of the `near` crosswalks before she could be
## level with it**, running beside it as fast as she can: then she is nowhere on them in front of it, whatever she does.
## **She runs faster than any car drives**, so one she was behind is not away from her for driving on, and a car that braked
## once she came level with its rear end would stand with its front on the paint as she turns onto it. One it does not
## drive over is not asked, nor one it still stands short of: what holds it there holds it in time.
func _is_off_her_ground_first(her: HerGround, near: Array[HerCrossing]) -> bool:
	var speed := _mover.speed()
	var forward := (Vector2.DOWN if _lane.is_vertical() else Vector2.RIGHT) * _lane.direction()
	var half := _car.half_extents(forward)
	var behind := (_mover.position - her.middle()).dot(forward)
	for crossing in near:
		var from := crossing.paint().position - _mover.position
		var to := crossing.paint().end - _mover.position
		var beside := Vector2(from.dot(forward.orthogonal()), to.dot(forward.orthogonal()))
		if minf(beside.x, beside.y) > half.y or maxf(beside.x, beside.y) < -half.y \
				or _brakes.stands_within(minf(from.dot(forward), to.dot(forward)) - half.x) >= speed:
			continue
		if behind <= (Tuning.RUN_SPEED - speed) * maxf(from.dot(forward), to.dot(forward)) / speed:
			return false
	return true

## **Whether, driving on at the speed it has, she is never in the box it strikes with** (`CarStrike.hits()`), she going on
## as she goes. Asked of somebody behind it who goes faster along its way than it drives: she is level with its front half
## for a while, and must be to one side of it all that while. A car that has slowed for her already may no longer get past
## her, and one that let go of its brake then would drive its front into her.
func _passes_her_driving_on(her: HerOnTheStreet) -> bool:
	var heading := _mover.heading()
	var side := heading.orthogonal()
	var off := her.ground().middle() - _mover.position
	var gains := her.going().dot(heading) - _mover.speed()
	var from := -off.dot(heading) / gains
	var front := _car.half_extents(heading)
	var until := from + front.x / gains
	var first := off.dot(side) + her.going().dot(side) * from
	var last := off.dot(side) + her.going().dot(side) * until
	return minf(first, last) > front.y or maxf(first, last) < -front.y

## **It keeps over for `her` at the curb beside its way** (`_berth_beside()`): in the lane it drives as far as it drives
## straight on, and in the one it turns into, by where its arc ends, until the arc has begun.
func _keep_over_for(her: HerGround) -> void:
	var turn := _lane.turn()
	var is_in_the_arc := _lane.is_in_the_arc()
	var runs := 0.0 if is_in_the_arc else _straight_ahead() if turn == null else _lane.turn_run_up()
	_over_for_her = _berth_beside(her, _lane.street().lane(_lane.lane_index()), _lane.is_vertical(), _lane.lane_centre(), _mover.position,
			_mover.heading(), runs)
	_berth.keep(_over_for_her)
	if turn == null or is_in_the_arc or turn.is_about_face():
		return
	var up := turn.exits_vertically()
	var joins := _map.lattice().streets(up).lane(turn.exit_lane_index())
	var line := CrowdLanes.lane_centre(_map.lattice().streets(up), turn.exit_corridor_index(), turn.exit_lane_index())
	_end_the_turn_off_its_line(-joins.curb_side() * _berth_beside(her, joins, up, line, turn.lands_at(), turn.landing_heading(),
			Tuning.CAR_ZEBRA_SIGHT))

## Has the turn it has not begun end `off` px off its lane's line, where it has the run-up for that and sweeps nothing but
## road; as it was otherwise.
func _end_the_turn_off_its_line(off: float) -> void:
	var turn := _lane.turn()
	var was := turn.off_its_line()
	if off == was:
		return
	var further_on := turn.land_off_its_line(off)
	if _lane.turn_run_up() + further_on > 0.0 and _the_ground_a_turn_sweeps_is_clear(turn):
		_lane.lengthen_the_run_up(further_on)
	else:
		turn.land_off_its_line(was)

## **How far over a car keeps for `her` while it drives `runs` px straight on from `at` along `heading`**, in the lane
## `of_a_lane` whose line is at `line` across a street that runs `up` the screen or across it: as much as leaves `KEEPS_CLEAR`
## between its side and her ground however she turns her stroller, and no more than the lane has. A lane is half its road
## and wider than a car, so a car goes by somebody at the curb's very edge whom it would touch on its lane's line; only for
## somebody it would touch even there does it wait (`WayPastHer`). Nothing for her on the road past its line or behind its
## tail.
func _berth_beside(her: HerGround, of_a_lane: StreetLane, up: bool, line: float, at: Vector2, heading: Vector2, runs: float) -> float:
	var ahead := (her.middle() - at).dot(heading)
	var long := _car.half_length(up) + her.reach()
	if runs <= 0.0 or ahead > runs + long or ahead < -long:
		return 0.0
	var off_the_line := ((her.middle().x if up else her.middle().y) - line) * of_a_lane.curb_side()
	if off_the_line <= 0.0:
		return 0.0
	var wide := _car.half_width(up)
	return clampf(KEEPS_CLEAR + VehicleTouch.TOUCHES_WITHIN + her.reach() + wide - off_the_line, 0.0, _spare_in(of_a_lane, up))

## How far over from its line toward the middle a car in `of_a_lane` of a street that runs `up` the screen or across it may be
## and still be in that lane.
func _spare_in(of_a_lane: StreetLane, up: bool) -> float:
	return maxf(0.0, (of_a_lane.band().y - of_a_lane.band().x) * 0.5 - _car.half_width(up) - OFF_THE_MIDDLE)

## **How far it may go of a half turn in the street before it would come over her**, in px, `INF` for all of it and for any
## other turn, whose body stays where no sidewalk is. It does not begin one while she stands where it could touch her
## (`_would_turn_into_her()`), and stands on its arc before she and it meet there: a car on that arc comes to within a hair
## of both curbs, and her ground reaches out over the one she stands at. **One that stood on its arc does not set off
## while she touches it**, whichever way it would go; one that drives when she walks into it goes on where only driving on takes it away
## from her.
func _room_to_turn_round_beside_her() -> float:
	var turn := _lane.turn()
	if _her == null or turn == null or not turn.is_in_the_street():
		return INF
	var here := turn.distance_travelled()
	if here == 0.0:
		return maxf(0.0, _lane.turn_run_up() - 1.0) if _would_turn_into_her(turn) else INF
	var her := _her.ground()
	var between := _touch.gap_in_a_turn(turn.point_at(here), turn.heading_at(here), her)
	if between <= 0.0 and (_has_only_begun or _mover.speed() < VehicleTouch.MOVES_FROM):
		return 0.0
	var clear := minf(KEEPS_CLEAR, between) - 0.01
	var on := DrivenWay.PLACES_EVERY
	while here + on < turn.length():
		var walked := _her.going() * minf(on / Tuning.CAR_TURN_SPEED, VehicleTouch.SEES_HER_COME)
		if _touch.gap_in_a_turn(turn.point_at(here + on), turn.heading_at(here + on), her.moved_to(her.middle() + walked)) < clear:
			return maxf(0.0, on - 2.0 * DrivenWay.PLACES_EVERY)
		on += DrivenWay.PLACES_EVERY
	return INF

## Whether a half turn in the street comes within `KEEPS_CLEAR` of her somewhere on its arc, however she turns her stroller
## where she stands, or where she walks to within `VehicleTouch.SEES_HER_COME`.
func _would_turn_into_her(turn: CarTurn) -> bool:
	if _her == null:
		return false
	var going := _her.going()
	var stands := _her.ground().turned_every_way()
	if _touch.is_out_of_reach(turn.point_at(0.0), stands, turn.length() + going.length() * VehicleTouch.SEES_HER_COME, KEEPS_CLEAR):
		return false
	var steps := ceili(going.length() * VehicleTouch.SEES_HER_COME / stands.reach())
	for step in steps + 1:
		var there := stands.moved_to(stands.middle() + going * VehicleTouch.SEES_HER_COME * float(step) / maxf(1.0, steps))
		for i in ceili(turn.length() / DrivenWay.PLACES_EVERY) + 1:
			var at := minf(i * DrivenWay.PLACES_EVERY, turn.length())
			if _touch.gap_in_a_turn(turn.point_at(at), turn.heading_at(at), there) < KEEPS_CLEAR:
				return true
	return false

## The px a car keeping over for somebody leaves between its side and her, where its lane has them: a little more than she
## comes in the time it takes to notice her from a stand.
const KEEPS_CLEAR := 3.0
## And between its other side and the middle of the road.
const OFF_THE_MIDDLE := 1.0

## Which way across its street its lane's curb lies, `-1.0` or `1.0`.
func _curb_side() -> float:
	return _lane.street().lane(_lane.lane_index()).curb_side()

## Ground that holds all it will drive over (`its_way()`), without laying its arc: no place of an arc is further than half
## its length from one of its ends.
func _ground_ahead() -> Rect2:
	var here := Rect2(_mover.position, Vector2.ZERO)
	var turn := _lane.turn()
	if turn == null:
		return here.expand(_mover.position + _mover.heading() * _straight_ahead()).grow(nose)
	var lands := turn.lands_at()
	var arc := turn.length() - turn.distance_travelled()
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	return here.expand(_mover.position + _mover.heading() * run_up).expand(lands) \
			.expand(lands + turn.landing_heading() * Tuning.CAR_ZEBRA_SIGHT).grow(nose + arc * 0.5)

## How far on a car that turns nowhere asks about her: over the junction it comes to within `Tuning.CAR_JUNCTION_SIGHT` and
## the ground past it she may be waited for on.
func _straight_ahead() -> float:
	var vertical := _lane.is_vertical()
	if not _straight_ahead_by.has(vertical):
		_straight_ahead_by[vertical] = Tuning.CAR_JUNCTION_SIGHT + _lane.crossing_street().width_px() + GiveWay.CAR_ZEBRA_WAIT_RADIUS + nose
	return _straight_ahead_by[vertical]

## `_straight_ahead()` by whether its street runs up the screen.
var _straight_ahead_by: Dictionary[bool, float] = {}

## **The way it will drive from here**: straight on over the junction it comes to within `Tuning.CAR_JUNCTION_SIGHT`, or its
## run-up, its arc and the lane it lands in as far as it sees her.
func its_way() -> DrivenWay:
	var way := DrivenWay.new()
	var turn := _lane.turn()
	if _lane.has_just_turned_in():
		way.turns_onto(_lane.is_vertical())
	if turn == null:
		_lay_its_lane(way, _straight_ahead())
		return way
	if turn.exits_vertically() != _lane.is_vertical():
		way.turns_onto(turn.exits_vertically())
	if not _lane.is_in_the_arc():
		_lay_its_lane(way, _lane.turn_run_up())
		# The arc begins as far over as it is by then.
		turn.begin_at(_lane.lane_centre() - _curb_side() * _berth.over_after(_lane.turn_run_up()))
	var left := turn.length() - turn.distance_travelled()
	for i in ceili(left / DrivenWay.PLACES_EVERY):
		way.passes(turn.place_further_on(i * DrivenWay.PLACES_EVERY), turn.heading_further_on(i * DrivenWay.PLACES_EVERY))
	way.goes_straight(turn.lands_at(), turn.landing_heading(), Tuning.CAR_ZEBRA_SIGHT)
	return way

## `length` px of its own lane from here: straight on, and while it comes over to the berth it keeps (`_berth`) a piece for
## every few px, each on whichever line of its two ends is nearer the curb.
func _lay_its_lane(way: DrivenWay, length: float) -> void:
	var heading := _mover.heading()
	var over := _berth.further_on(BERTH_LAID_EVERY)
	var to_the_middle := Vector2(-_curb_side(), 0.0) if _lane.is_vertical() else Vector2(0.0, -_curb_side())
	for i in over.size():
		var on := i * BERTH_LAID_EVERY
		if on > length:
			return
		var is_last := i == over.size() - 1
		way.goes_straight(_mover.position + heading * on + to_the_middle * ((over[i] if is_last else minf(over[i], over[i + 1])) - over[0]),
				heading, length - on if is_last else minf(BERTH_LAID_EVERY, length - on))

## How long the pieces are that a car's way over to its berth is laid in, in px.
const BERTH_LAID_EVERY := 8.0

## **The crowd found her on the road**, `ahead` px in front of its centre and `across` px to the side of its line:
## how far its own way goes before its box covers her is worked out once a width (`_way_to()`), within the furthest
## any of its answers reads, its reach speeding up to its own speed in her road's horn (`travel_speeding_up()`):
## at the strike's half width, and at its horn's band (`HORN_WIDTHS`) for whether it sounds its horn. Counted from its
## middle, the horn's way is `ahead` on a straight, as far as its middle is from her along its line, and half a car
## more than its nose's anywhere else.
##
## Overrides LaneStrategy.find_her_ahead.
func find_her_ahead(ahead: float, across: float, seconds: float) -> void:
	var reach := travel_speeding_up(seconds, _mover.speed(), _lane.cruise_speed())
	_way_to_her = _way_to(ahead, across, reach, 1.0)
	_way_to_horn = _way_to(ahead, across, reach, HORN_WIDTHS)
	var straight := _way_to_horn == CarStrike.straight_on_until(_lane.is_vertical(), ahead, across, HORN_WIDTHS)
	_horn_from_its_middle = ahead if straight and _way_to_horn < INF else _way_to_horn + nose

## **How far this car goes along its own way before its box `widths` times its width
## (`CarStrike.covers()`) first covers somebody `ahead` px in front of its centre and `across` px to the side of its
## line**, or `INF` for not within `within` px. Its way is the way it will drive from here: straight on, for a car on
## no turn (`CarStrike.straight_on_until()`, the box asked along a straight line, worked out); for one committed to a
## turn, the straight run-up left to it, then the rest of its arc and the lane it lands in (`CarTurn.covered_after()`),
## its arc already begun included. So a car that turns round or into a side street short of her on its line never
## covers her, and one whose arc swings its box over her beside its line does. Nobody further from it than the way
## plus the box's corner is asked about the arc at all.
func _way_to(ahead: float, across: float, within: float, widths: float) -> float:
	var straight := CarStrike.straight_on_until(_lane.is_vertical(), ahead, across, widths)
	var turn := _lane.turn()
	if turn == null:
		return straight if straight <= within else INF
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	if straight <= run_up:
		return straight if straight <= within else INF
	if Vector2(ahead, across).length() > within + _car.reach() * widths:
		return INF
	var forward := _mover.heading()
	var here := _mover.position + forward * ahead + Vector2(-forward.y, forward.x) * across
	return run_up + turn.covered_after(here, within - run_up, widths)

## **Whether it sounds its horn at her**, where its horn is `seconds` long (`Tuning.car_horn_time()`), **timed by
## how far its own way goes before its horn's band covers her** (`find_her_ahead()` worked it out this tick,
## `_way_to()` at `HORN_WIDTHS`): silent where its way does not bring the band over her within any
## reach it counts, beside it or past where its turn takes it off its line, whatever its speed. **While it speeds
## up, over the way it covers speeding up to its own speed** (`travel_speeding_up()`), so a car pulling off sounds a
## whole horn before its strike reaches her, as a car at its speed does; otherwise over the speed it has. **A car
## slower than one that can strike (`Tuning.CAR_STRIKE_MIN_SPEED`) and not speeding up counts from its middle**: the
## nose of a car that rolls to a stand in a queue is no danger to her beside it, and would sound at her every time it
## stops. **So does one that slow speeding up with her beside its strike's way**, where only its horn's band covers
## her: a car inching into a gap in a queue sounds at her beside it no sooner than one at that speed would, until it
## is fast enough to strike. **A car that stands for her in its way sounds once it has stood a horn's length for her** while nothing else
## holds it, for as long again, and so on in turns: it does not set off while she is there.
##
## Overrides LaneStrategy.sounds_its_horn_at.
func sounds_its_horn_at(seconds: float) -> bool:
	var speed := _mover.speed()
	if _speeding_up and (speed >= Tuning.CAR_STRIKE_MIN_SPEED or _way_to_her < INF):
		return _way_to_horn <= travel_speeding_up(seconds, speed, _lane.cruise_speed())
	var counted := _way_to_horn if speed >= Tuning.CAR_STRIKE_MIN_SPEED else _horn_from_its_middle
	if counted <= speed * seconds:
		return true
	return _stood_for_her > 0.0 and fmod(_stood_for_her, 2.0 * seconds) >= seconds

## **How far this car has to the point it stands at for an event figure**, or `INF` for none: a
## figure, an event car or a cordon officer in its lane ahead, or coming into it within
## `FIGURE_LEAD_TICKS` of its own travel, within `Tuning.CAR_ZEBRA_SIGHT` (the map's
## `SeparationPass.edge_ahead()`), less the car's nose and `FIGURE_SETBACK`. **Moving or standing,
## for as long as it stands** (inbox #909 in freckled-moose): a car never drives through a figure. One that has parked
## (`MoveProposal.has_parked()`, the fire engine at its fire) is also a blockage the car turns
## round at, as at a blocked street (`_distance_to_the_blockage()`), so it does not hold the
## lane for the rest of the day; one that is only stopping — the patrol car at a red light or
## while its man is out — is waited for.
##
## **No commit rule, unlike her zebra's**: a car too close to stop for a figure brakes as hard as it
## can and its step is then held short of the figure's body (`give_way_on_the_step()`), since a
## figure crossing in front of it is not hers to step off the carriageway for, and the crowd yields
## (inbox #884 in plaid-raven). It never swerves: the brake and the hold are along its own lane.
## Nothing on an arc, which keeps the path it checked before it started (`MoveProposal`'s doc).
func _distance_to_a_figure() -> float:
	var road := road_before_a_figure()
	if road == INF:
		return INF
	return maxf(0.0, road - FIGURE_SETBACK)

## **The clear road from its nose to the near edge of the event figure it would stand for**, or
## `INF` for none (see `_distance_to_a_figure()` for which figures), looking `reach` ahead of its
## centre: what its brake aims short of, and what the junction box rule reads beside the car in
## front (`Crowd._can_clear_the_box()`), so a car does not drive into a box it would have to stand in
## for a figure beyond it. **The box rule looks past the box's far side**, further than the brake's
## `Tuning.CAR_ZEBRA_SIGHT`: a car at the stop line is a box's width and more from a figure standing
## just beyond it, and one that saw the figure only from inside the box would stand there.
##
## Overrides LaneStrategy.road_before_a_figure.
func road_before_a_figure(reach := Tuning.CAR_ZEBRA_SIGHT) -> float:
	var separation := _map.course_keepers()
	if not separation.has_keepers_for_cars() or _lane.is_in_the_arc():
		return INF
	var edge := separation.edge_ahead(_mover.global_position, _mover.heading(), _car.half_width(_lane.is_vertical()),
			_car.half_width(_lane.is_vertical()), reach, FIGURE_LEAD_TICKS)
	if edge == INF:
		return INF
	return edge - nose

## **The clear road from its nose to the near edge of a parked figure in its lane ahead**
## (`MoveProposal.has_parked()`, inbox #909 in freckled-moose), or `INF` for none: a blockage
## like a closed tile, met at the distance a car meets a wall at (`LaneMover.lookahead()`), since
## what it does about one is the same turn round. Read into `_distance_to_the_blockage()`, so
## the brake that leaves it room to turn and every arc the planner tries stop short of it.
func road_before_a_parked_figure() -> float:
	var separation := _map.course_keepers()
	if not separation.has_keepers_for_cars() or _lane.is_in_the_arc():
		return INF
	var edge := separation.edge_ahead(_mover.global_position, _mover.heading(), _car.half_width(_lane.is_vertical()),
			_car.half_width(_lane.is_vertical()), _lane.lookahead(), 0.0, true)
	if edge == INF:
		return INF
	return maxf(0.0, edge - nose)

## Whether a parked figure in its lane ahead is within the distance a car acts on a blockage at:
## what sends it to `divert()` beside a closed tile (`LaneMover.step()`).
##
## Overrides LaneStrategy.blocked_by_a_figure.
func blocked_by_a_figure() -> bool:
	return road_before_a_parked_figure() < INF

## How far short of a figure's body a car means to stand, in px: a few pixels, since a figure
## crossing in front is gone a moment later and a car stopped a lane's length off it holds the
## street for nothing.
const FIGURE_SETBACK := 6.0
## How far ahead of a figure's own travel, in ticks, a car looks for it coming into its lane: half a
## second, so a dog running across the carriageway is braked for before it is in the lane, while a
## figure ambling along the kerb is not stood for on every tick it might step off it.
const FIGURE_LEAD_TICKS := 15.0
## **Holds its proposed step short of an event figure's body ahead** (the map's
## `SeparationPass.room_ahead()`, over its own capsule): the guarantee under the brake in
## `_give_way()`, since a brake aims at a point and arrives late (the **crowd-traffic** skill). Only
## along its own lane, never across it, and only for a figure ahead of its centre — one that walks
## into its flank or its tail is walking away from where it is going. Its speed falls to what the
## held step covers, so everything that reads how fast it goes (the strike, the horn, its field)
## reads a car that has stopped.
##
## Overrides LaneStrategy.give_way_on_the_step.
func give_way_on_the_step(delta: float) -> void:
	var separation := _map.course_keepers()
	if not separation.has_keepers_for_cars():
		return
	var move := _move
	var forward := _mover.heading()
	var step := (move.steps_to() - move.stands_at()).dot(forward)
	if step <= 0.0:
		return
	var room := separation.room_ahead(move.stands_at(), forward, _car.half_extents(forward))
	if room >= step:
		return
	move.step_to(move.steps_to() - forward * (step - room))
	_lane.limit_speed_to(room / delta)

## The fastest this car may go and still keep `CAR_HEADWAY_TIME` of clear road in front of it.
##
## A time headway rather than a fixed distance, because a fixed one either tailgates at speed
## or leaves a bus-length gap in a jam. `_least_gap` is the standstill distance underneath it:
## without it the arithmetic asks for zero speed at zero gap, which is a car parked inside
## another car rather than behind it.
func _following_speed() -> float:
	if _lane.gap_ahead() == INF:
		return _lane.cruise_speed()
	return maxf(0.0, (_lane.gap_ahead() - _least_gap) / Tuning.CAR_HEADWAY_TIME)

## Whether the street `distance` ahead along an axis is one this agent cannot travel: shut for
## the day, or not a street at all.
##
## The second half is the calm zones. A zone is painted straight over the corridors between its own
## blocks, so a lane that would run the width of the city runs into a park instead — and those tiles
## are perfectly walkable, which is why `is_closed` alone has nothing to say about them. Diverting
## is the same move a barricade produces, with the same good side effect: a street with nobody on it
## is a street that does not go through.
##
## Out of bounds **is** blocked, in `cannot_go_on()` below — a body that reaches the boundary
## pavement turns rather than walking into the mountain, and only a car on the spine leaves by the
## tunnel or the bridge. The map edge is still what `_has_left_the_field` recycles at. **The thing
## to watch is the pavement she is walking towards near an edge**: a body that turns round at the
## boundary instead of recycling is one fewer arriving from that side, and whether the edge
## streets read thinner for it is a played question rather than a tested one.
func _blocked_ahead(vertical: bool, direction: float, distance: float, from: Vector2) -> bool:
	return cannot_go_on(vertical, _lane.tile_ahead(vertical, direction, distance, from))

## Whether the lane this car would land in has a car's length of road to spare where it would land.
##
## Walkers are exempt: two people on a pavement are not two cars in a lane, `space_out_the_traffic`
## has never looked at them, and there is nothing for this to prevent.
func _has_room_to_turn(crossing: int, turning: float) -> bool:
	if not _traffic:
		return true
	var vertical := not _lane.is_vertical()
	var lane := CrowdLanes.road_lane(_lane.crossing_street(), turning)
	# After the turn the axes swap: what is currently the coordinate *across* this corridor becomes
	# the one *along* the new one, which is where in that queue the car would appear.
	var landing := _lane.position_across() * turning
	return _traffic.room_at(LaneMover.make_lane_key(vertical, crossing, lane, turning),
			landing, _car.least_gap(vertical))

# -------------------------------------------------------------- car turns ---
# **A turn is a path a car has to be able to take, and both halves of that were missing.** It used
# to swap the axis and the lane in the frame it happened: the car was carried sideways across the
# carriageway by its own steering afterwards, and on the frame itself its heading jumped a right
# angle — or, turning round, a straight reversal — so the strike box, the horn and the picture all
# pointed somewhere the car had never been going. *(Playtest 53: "when a car turns or turns around
# it should make a proper turn".)*
#
# So a car now plans the whole manoeuvre before it starts it. `CarTurn` is the curve; everything
# here is the *deciding*: where the arc goes, whether the ground it sweeps is road the car may be
# on, whether the lane it lands in has room, and what it does when the answer is no.
#
# **What it does when the answer is no is stop.** A car that cannot fit a turn does not take a
# smaller one and does not fall back on the separation pass to repair it — it brakes for the
# blockage and stands there. See `_distance_to_the_blockage`.

## A car plans its way round the blockage ahead and commits to the whole of it before it moves.
##
## Called instead of the walker's `divert` body, and it takes the same two decisions in the same
## order: which arm of the junction (`_pick_an_arm`, unchanged, with the probes fired from the
## junction rather than from wherever the car is standing) and, when neither arm is open, the way it
## came. What is new is that each of those is now a *curve* that has to fit, so the order below is
## the order of preference among places to turn rather than a single answer:
##
## 1. **The arm it picked**, as a quarter turn taken from the junction's own carriageway entry.
## 2. **The other arm**, which has another radius, the far-side lane being the further away,
##    and so fits in some junctions where the near one does not.
## 3. **An about-face in the middle of the junction box**, where the crossing street's own
##    carriageway is the room a half turn needs; before its far curb for a street that ends there, and where the arms are
##    shut and leave no such room, as in the street.
## 4. **An about-face in the street**, short of whatever is blocking it, which stays between the two curbs
##    (`CarTurn._lay_it_between_the_curbs()`) and does not begin while she stands where it would come (`_would_turn_into_her()`).
##    Refusing it outright parks a third of the traffic: measured over ninety seconds, stopped cars at the end went 10 → 33
##    of 34, because one car nose-to-wall in a dead end takes its whole street with it.
func _plan_a_turn(delta: float) -> void:
	if _mover.is_turning():
		return
	_forget_the_last_plan()
	# Standing on ground it may not be on at all, which is a day that started behind a barrier. There
	# is no legal space to sweep and nothing to be gained by waiting for some, so the about-face on
	# the spot stays exactly what it was: the way out of a state that is already illegal.
	if not _lane.stands_on_a_street():
		_turn_round_cause = TurnRoundCause.OFF_THE_STREET
		_lane.turn_round_where_it_stands()
		return
	var along := _lane.position_along()
	var band := GiveWay.box_index(_lane.crossing_street(), along, _lane.direction())
	if band < 0:
		return
	var box := _mover.junction_ahead()
	var first := 1.0 if _rng.randf() < 0.5 else -1.0
	var turning := _pick_an_arm(band, first)
	if turning != 0.0:
		if _try_an_arm(TurnCandidate.NEAR_ARM, band, turning, box):
			return
		var other := _pick_an_arm(band, -turning)
		if other != 0.0 and other != turning \
				and _try_an_arm(TurnCandidate.FAR_ARM, band, other, box):
			return
	if _try_a_turn(TurnCandidate.BOX_ABOUT_FACE, _about_face_at(CarTurn.carriageway_centre(_lane.crossing_street(), band), box)) \
			or _turn_refusals[TurnCandidate.BOX_ABOUT_FACE] == TurnRefusal.SWEEP_BLOCKED \
			and _try_a_turn(TurnCandidate.BOX_ABOUT_FACE, _about_face_at(_before_the_far_curb(band, false), box)) \
			or _turn_refusals[TurnCandidate.BOX_ABOUT_FACE] == TurnRefusal.SWEEP_BLOCKED \
			and _try_a_turn(TurnCandidate.BOX_ABOUT_FACE, _about_face_at(_before_the_far_curb(band, true), Vector2i(-1, -1))):
		return
	var blockage := _distance_to_the_blockage()
	if blockage == INF:
		return
	# **Clamped to where the car already is, because an entry a hair behind it is not a tighter
	# arc.** A car that has braked for the barrier has come to rest at exactly this point, give or
	# take whatever fraction of a pixel its last frame bought, and a negative run-up sends the arc
	# to `tighten_to`, which an about-face can never satisfy: a tighter one ends short of the lane it
	# joins, or is no longer the one that fits between the curbs. Clamping makes the
	# question the one that actually matters: from here, is the ground the body sweeps still clear.
	var turns_at := along + maxf(0.0, blockage - _half_turn_reach(_lane.is_vertical())) * _lane.direction()
	if _try_a_turn(TurnCandidate.STREET_ABOUT_FACE, _about_face_at(turns_at, Vector2i(-1, -1))):
		return
	# **Nothing fits, and everything below is about the car that has run out of road to look with.** A
	# car still rolling keeps asking and nothing else happens to it, since a few pixels further on
	# the answer changes; one that has come to rest a half turn short of the barrier has arrived
	# where its own brake was aiming and has nowhere left to ask from.
	if _mover.speed() >= Tuning.CAR_STOPPED_SPEED or _room_to_stop_in() >= nose:
		return
	# **She stands where it would turn, and it waits for as long as she does**: nothing else it could do here leaves her
	# clear, and a heading reversed where it stands is no turn.
	if _turn_refusals[TurnCandidate.STREET_ABOUT_FACE] == TurnRefusal.SHE_IS_THERE:
		_waited_to_turn = 0.0
		return
	# **But "no arc fitted this frame" is not "no arc can fit here".** The lane a half turn lands in
	# is the other side of this carriageway, and the traffic on it is going somewhere: a car standing
	# in the way of the landing is gone a moment later, and the arc that was refused for it fits on
	# the frame after that. So a temporary refusal is a reason to stand still and ask again rather
	# than a reason to give up on the manoeuvre — which is what the car is already doing anyway,
	# stopped at its own aim point with its followers queueing behind it exactly as they queue behind
	# any stopped car. See `TurnRefusal` for which refusals are which.
	#
	# **And the wait is bounded, which is the half that cannot be left out.** Waiting for a lane that
	# never clears is a car that never moves again, and a car that never moves again holds the
	# junction it is standing in and takes the whole street behind it: 33 of 34 cars at a standstill
	# in ninety seconds, measured, which is the reason this manoeuvre exists at all. See
	# `_turn_wait_seconds()` for how long is long enough to tell passing traffic from a queue that is
	# waiting on something else.
	if _an_arc_may_yet_fit():
		_waited_to_turn += delta
		if _waited_to_turn < _turn_wait_seconds():
			return
	_waited_to_turn = 0.0
	# **And the way back has to be a way.** Reversing into a lane whose own road runs out inside a
	# half turn buys nothing: the car arrives in the same state pointing the other way, reverses
	# again a stride later, and what a player sees is a car shaking its head while the ordinary
	# cross-steer slides it between the two lane centres. A car with no road either way has nowhere
	# to go at all, which the crowd already has an answer for — it stands, and leaves once nobody
	# can see it go. See `nowhere_to_turn`.
	if _no_road_the_other_way():
		nowhere_to_turn = true
		return
	_turn_round_cause = TurnRoundCause.STOPPED_NO_ROOM
	_lane.turn_round_where_it_stands()

## How long a car waits for the lane a half turn lands in to clear before it gives up and reverses
## where it stands.
##
## **The number is what the car in the way costs, and anything longer is waiting on a queue.** What
## is standing on the landing is almost always the car that turned round just before this one, so
## what it has to do is clear its own minimum gap from a standing start, and the speed it does that
## at is the speed a turn is taken at. A landing still taken after that long is taken by something
## that is not driving away at all — and a car that waits on a stopped car is the beginning of a
## deadlock, which is the failure this whole manoeuvre exists to avoid.
func _turn_wait_seconds() -> float:
	return _least_gap / Tuning.CAR_TURN_SPEED

## Whether any arc the planner has just tried was turned away by something that will move on its
## own. See `TurnRefusal`: a lane that is occupied empties, and nothing else on that list does.
func _an_arc_may_yet_fit() -> bool:
	for slot in _turn_refusals.size():
		if _turn_refusals[slot] == TurnRefusal.LANDING_TAKEN:
			return true
	return false

## Whether the lane this car would reverse into has less road in front of it than a half turn needs,
## measured from that lane's own centre line and in the direction the car would then be pointing.
##
## Asked before the reversal rather than discovered after it, because discovering it after is the
## flicker: the reversal costs a stride (`_turn_round()`), the stride runs out, the state is
## unchanged, and the car reverses again for ever.
func _no_road_the_other_way() -> bool:
	var lane := CrowdLanes.road_lane(_lane.street(), -_lane.direction())
	var centre := CrowdLanes.lane_centre(_lane.street(), _lane.corridor_index(), lane)
	var from := _map.world_to_tile(CarTurn.world(_lane.is_vertical(), _lane.position_along(), centre))
	var step := (Vector2i.DOWN if _lane.is_vertical() else Vector2i.RIGHT) * -int(signf(_lane.direction()))
	var needed := _map.grid().most_tiles_in((_half_turn_reach(_lane.is_vertical()) + nose))
	for i in range(1, needed + 1):
		if cannot_go_on(_lane.is_vertical(), from + step * i):
			return true
	return false

## How much road a half turn in the street swallows on one running up the screen where `vertical`, or across it
## (`CarTurn.about_face_reach()`), worked out once for each, since a car asks it on every frame it has something
## ahead.
func _half_turn_reach(vertical: bool) -> float:
	if not _half_turn_reaches.has(vertical):
		_half_turn_reaches[vertical] = CarTurn.about_face_reach(_map.lattice().streets(vertical),
				_map.ground_rule().drawn(), _car, true)
	return _half_turn_reaches[vertical]

## `_half_turn_reach()` by whether the street runs up the screen.
var _half_turn_reaches: Dictionary[bool, float] = {}

## Empties the record of what the planner last decided, so that every entry in it is about the run
## that is about to happen rather than a leftover from the approach before.
func _forget_the_last_plan() -> void:
	_turn_round_cause = TurnRoundCause.NONE
	# Re-established below or not at all, so a car whose way out opened again is never left carrying
	# a reason to be recycled that stopped being true.
	nowhere_to_turn = false
	if _turn_refusals.size() != TurnCandidate.size():
		_turn_refusals.resize(TurnCandidate.size())
	_turn_refusals.fill(TurnRefusal.NOT_TRIED)

## Tries one candidate arc, writes down what happened to it, and says whether the car took it.
func _try_a_turn(slot: TurnCandidate, turn: CarTurn) -> bool:
	var refusal := _commit_to_a_turn(turn)
	_turn_refusals[slot] = refusal
	return refusal == TurnRefusal.FITS

## Tries the arc into one arm, and where no road takes its body, the same arc ending as far over toward the middle of the road
## it joins as its lane has room for: where the street it leaves ends at the junction, its nose would come over the
## sidewalk there.
func _try_an_arm(slot: TurnCandidate, band: int, turning: float, box: Vector2i) -> bool:
	if _try_a_turn(slot, _arm_turn(band, turning, box)):
		return true
	if _turn_refusals[slot] != TurnRefusal.SWEEP_BLOCKED:
		return false
	var turn := _arm_turn(band, turning, box)
	var joins := _lane.crossing_street().lane(turn.exit_lane_index())
	turn.land_off_its_line(-joins.curb_side() * _spare_in(joins, turn.exits_vertically()))
	return _try_a_turn(slot, turn)

## Where a half turn in the junction of corridor `band` begins for the car to stay before the far curb of the road there,
## for a street that ends at it: one from lane to lane, or `as_in_the_street`.
func _before_the_far_curb(band: int, as_in_the_street: bool) -> float:
	var crossing := _lane.crossing_street()
	return CarTurn.carriageway_centre(crossing, band) \
			+ _lane.direction() * (crossing.road_px() * 0.5 - CarTurn.INSIDE_THE_CURB
			- CarTurn.about_face_reach(_lane.street(), _map.ground_rule().drawn(), _car, as_in_the_street))

## The half turn back down the other lane, taken at a given point along this corridor, from where the car is across it.
func _about_face_at(at_along: float, box: Vector2i) -> CarTurn:
	return CarTurn.about_face(_map.lattice(), _lane.is_vertical(), _lane.direction(), _lane.corridor_index(), _lane.lane_index(),
			_lane.position_across(), at_along,
			CrowdLanes.road_lane(_lane.street(), -_lane.direction()), box, _car)

## The arc into one arm of the junction ahead. The lane it lands in is the one on its own right for
## the way it will then be pointing, which is the **new** axis's answer — driving on the right flips
## with the axis, exactly as it did when this was a lane swap.
func _arm_turn(band: int, turning: float, box: Vector2i) -> CarTurn:
	return CarTurn.into_an_arm(_map.lattice(), _lane.is_vertical(), _lane.direction(), _lane.corridor_index(), _lane.position_across(), band,
			CrowdLanes.road_lane(_lane.crossing_street(), turning), turning, box, _car)

## Takes a planned turn if it fits, and says what turned it away if it does not.
##
## Three things have to be true, and none of them is revisited afterwards: there is a straight
## run-up to the arc rather than the arc starting behind the car, the ground the body sweeps is road
## it may drive on, and the lane it lands in has a car's length free. The room is then *held* for
## every frame of the manoeuvre, run-up included, so nothing else turns or recycles into the piece of
## road this car is already committed to.
##
## **Which check said no is part of the answer rather than a diagnostic afterthought**, because the
## caller's next move depends on it: the lane the arc lands in empties by itself and the ground it
## sweeps does not. See `TurnRefusal`.
func _commit_to_a_turn(turn: CarTurn) -> TurnRefusal:
	var along := _lane.position_along()
	var run_up := (turn.entry_point_along() - along) * _lane.direction()
	# Further off than the car watches a junction from is further off than it can know the road is
	# still going to be clear when it gets there.
	if run_up > Tuning.CAR_JUNCTION_SIGHT:
		return TurnRefusal.OUT_OF_SIGHT
	# **The run-up is driving, and it has to be legal driving.** Only the arc's own ground is swept
	# and checked; the straight before it is ordinary lane travel, so what says whether it is clear
	# is the lookahead. Without this a car blocked in mid-street plans for the junction *beyond* the
	# barrier — `GiveWay.box_index()` names the one it is heading for — and drives through the barrier
	# to reach it.
	if run_up > _distance_to_the_blockage():
		return TurnRefusal.PAST_THE_BLOCKAGE
	if run_up < 0.0:
		# Past the entry the geometry would have chosen — a car that only found out it was turning
		# once it was already in the box. What is left of the junction is a tighter arc, and one
		# tighter than these streets' tightest (`StreetLattice.tightest_turn()`) is refused rather than
		# squeezed.
		if not turn.tighten_to(along, _lane.position_across()):
			return TurnRefusal.TOO_TIGHT
		run_up = 0.0
	if not _the_ground_a_turn_sweeps_is_clear(turn):
		return TurnRefusal.SWEEP_BLOCKED
	if turn.is_in_the_street() and _would_turn_into_her(turn):
		return TurnRefusal.SHE_IS_THERE
	if not _the_exit_has_room_to_leave(turn):
		return TurnRefusal.EXIT_PLUGGED
	if not _has_room_to_land(turn):
		return TurnRefusal.LANDING_TAKEN
	_mover.take_the_turn(turn, run_up)
	_turned_on_this_approach = true
	_waited_to_turn = 0.0
	_claim_the_turn()
	return TurnRefusal.FITS

## Moves this car along its own planned turn: the straight run-up first, then the arc.
##
## **The frame that changes over from one to the other splits its travel between them**, so the car
## covers exactly `speed × delta` on it like every other frame and starts curving from the entry
## point rather than from wherever the last straight step happened to leave it. The same split
## happens at the far end, where what is left over is spent going straight down the new lane.
func _follow_the_turn(delta: float) -> void:
	var travel := _mover.speed() * delta
	var turn := _lane.turn()
	if _lane.turn_run_up() > 0.0:
		travel = _lane.drive_the_run_up(travel, delta)
		if _lane.turn_run_up() > 0.0:
			return
		# The arc is put on the car rather than the car on the arc: whatever fraction of a pixel it
		# is off its own lane centre is where the curve begins. A quarter turn still lands on its
		# exit lane exactly — see `CarTurn.begin_at`.
		turn.begin_at(_lane.position_across())
	turn.travel_on(travel)
	if turn.distance_travelled() < turn.length():
		_mover.position = turn.point_at(turn.distance_travelled())
		_mover.place_its_move()
		return
	var overshoot := turn.distance_travelled() - turn.length()
	_land_the_turn()
	_lane.drive_on(overshoot)

## The end of a turn: the car takes up the axis, corridor, lane and direction it turned into.
##
## It is standing on the exit lane's own centre line, pointing along it, because that is where the
## arc ends — so there is nothing to steer back to and nothing that has to be spaced out. The
## lookahead is thrown away, since it is a cached answer about an axis this car no longer has.
##
## **The arrival stands where its own arc ended and nothing moves it off that point.** It is the
## point `_has_room_to_land()` checked before the car committed, `_claim_the_turn()` has held in
## `TrafficIndex` on every frame of the manoeuvre since, and `Crowd._keep_room_for_the_turning()`
## has been braking the exit lane's nearest follower for. **The room a turn needs is checked before
## the arc starts or the turn is not taken** — there is nothing left for the landing frame to
## decide.
##
## What can still be too close when the car gets there is that **follower**, and only ever from
## behind: a brake aims at a point and arrives late, so it settles a little inside
## `VehicleFootprint.least_gap()` rather than outside it. A body too close behind the arrival is the queue's
## business and the queue already has the rule for it —
## `Crowd.space_out_the_traffic()` resolves front to back and moves the car *behind*, by the
## overlap. **Sending the arrival to `join_the_back_of_the_queue()` instead is the trap here**: it
## drops the car a gap behind the **rearmost** car in the whole lane, which is where a recycled car
## belongs — at the entry band, with nothing but off-screen road behind it — and is most of a street
## behind a junction the player is watching. A car that drives a visible arc and then disappears
## backwards past every other car in the street is a manoeuvre being repaired after the fact, which
## is the one thing a turn may not rest on.
##
## The booking is handed back all the same, because `_claim_the_turn()` has been writing this car's
## own reservation into the index every frame and nothing else would ever take it out — a lane that
## kept it would refuse the next car to turn into that piece of road for the rest of the day. See
## `TrafficIndex.give_back()`.
func _land_the_turn() -> void:
	var turn := _lane.turn()
	if _traffic:
		_traffic.give_back(_mover.turn_lane_key(), turn.landing())
	_mover.position = turn.point_at(turn.length())
	_mover.place_its_move()
	var over := turn.lands_over_by()
	_lane.turn_into(turn.exits_vertically(), turn.exit_corridor_index(), turn.exit_heading(),
			turn.exit_lane_index(), turn.entry_corridor_index())
	_berth.begin_at(over)
	if not turn.is_about_face():
		_lane.come_round_a_corner_in(turn.junction_box())
	_mover.drop_the_turn()
	_lane.look_ahead_afresh()
	claim_the_road_here()

## Whether every tile the car's own body passes over during the arc is road it may drive on.
##
## **The car's body is the datum** — the ground it stands on, whose front half is the strike box — swept along the
## curve and sampled at its own corners and the points between them. It is deliberately the same
## rectangle the game already tells the player is the dangerous part of a car, rather than a second
## footprint nobody can see.
##
## What it adds to `cannot_go_on` is the **kerb** and the bodies beside the lanes. Going straight, a car is kept off the pavement by
## lane arithmetic and `cannot_go_on` never had to say so — a sidewalk tile is a perfectly good
## street. A curve has no lane to be in the middle of, so the pavement has to be refused explicitly
## or the first tight turn puts a car's back wheels through a bus queue.
func _the_ground_a_turn_sweeps_is_clear(turn: CarTurn) -> bool:
	var seen := {}
	var length := turn.length()
	var steps := maxi(1, ceili(length / TURN_SWEEP_STEP))
	for i in steps + 1:
		var at := length * float(i) / float(steps)
		var centre := turn.point_at(at)
		var forward := turn.heading_at(at)
		for a in TURN_BODY_SAMPLES.x:
			var along := lerpf(-1.0, 1.0, float(a) / float(TURN_BODY_SAMPLES.x - 1))
			for b in TURN_BODY_SAMPLES.y:
				var across := lerpf(-1.0, 1.0, float(b) / float(TURN_BODY_SAMPLES.y - 1))
				var tile := _map.world_to_tile(centre + _car.place_in_it(forward, Vector2(along, across)))
				if seen.has(tile):
					continue
				seen[tile] = true
				if _cannot_drive_over(tile):
					return false
	return true

## How finely the swept body is sampled: a pose every `TURN_SWEEP_STEP` px the wheels roll, and the strike
## box itself on a grid that includes its own four corners.
##
## Four pixels of ground is a seventh of a quarter turn on a circle of 16, which is fine enough that the
## body cannot pass a whole tile between two poses. It is not free — a rejected turn is a hundred-odd
## tile questions — but a turn is a thing a car does a few times a minute, not a thing it does every
## frame, and the tiles are deduplicated because consecutive samples mostly land on the same one.
const TURN_SWEEP_STEP := 4.0

const TURN_BODY_SAMPLES := Vector2i(5, 3)

## Whether a tile is carriageway this car may sweep over: open today, in bounds, not a precinct's
## paving, under no body, and road rather than pavement. See `_the_ground_a_turn_sweeps_is_clear` for why
## the last one is asked here and nowhere else.
func _cannot_drive_over(tile: Vector2i) -> bool:
	return _is_shut_ground(_lane.is_vertical(), tile) or not _map.passable(tile, _bodies_today) \
			or not Tile.is_road(_map.tile_at(tile))

## Whether there is enough road past the end of the arc for the car to have got itself out of the
## turn — *nothing enters a junction it cannot leave*, asked of the street it is leaving into.
##
## **The arm a car picks is probed with a single point seven tiles out, and a single probe looks
## straight past a two-tile plug** — the same aliasing `_look_ahead` walks tiles to avoid. That was
## harmless while a car could reverse its heading wherever it stood: it turned into the cul-de-sac,
## met the plug and flipped. It is not harmless now, because a car that lands nose-to-wall has no
## room left to swing round in and stands there for the rest of the day, holding the junction it
## came through shut and taking the whole street behind it with it — measured, that one hole put
## 33 of 34 cars at a standstill inside ninety seconds.
##
## Stated over the room a *turnaround* needs rather than over some tile count: a car that can still
## turn round is never stuck, whatever it finds later.
func _the_exit_has_room_to_leave(turn: CarTurn) -> bool:
	var end := turn.point_at(turn.length())
	var forward := turn.heading_at(turn.length())
	var step := Vector2i(roundi(forward.x), roundi(forward.y))
	var needed := _map.grid().most_tiles_in((_half_turn_reach(turn.exits_vertically()) + _car.half_length(turn.exits_vertically())))
	var here := _map.world_to_tile(end)
	for i in range(1, needed + 1):
		var tile := here + step * i
		if _is_shut_ground(_lane.is_vertical(), tile) or not Tile.is_road(_map.tile_at(tile)) \
				or not _map.passable(tile, _along_the_street_today(turn.exits_vertically())):
			return false
	return true

## Whether the lane a planned turn lands in has a car's length of road to spare where it lands.
##
## The landing is the arc's own end point rather than the approximation `_has_room_to_turn` makes
## for the *preference* between two arms — those are the same question asked for different purposes,
## one to choose between arms and this one to refuse a turn outright, and this one knows exactly
## where the car will be standing.
func _has_room_to_land(turn: CarTurn) -> bool:
	if not _traffic:
		return true
	var key := LaneMover.make_lane_key(turn.exits_vertically(), turn.exit_corridor_index(),
			turn.exit_lane_index(), turn.exit_heading())
	# The whole stretch the turn needs, with the gap kept at both ends: at the landing, and further back where a half turn's
	# body sweeps (`CarTurn.room_behind_landing()`).
	var clear := _car.least_gap(turn.exits_vertically())
	return _traffic.room_at(key, turn.landing(), clear) \
			and _traffic.room_at(key, turn.landing() - turn.room_behind_landing(), clear)

## Holds the piece of road a committed turn is going to land on, once a frame for as long as the
## manoeuvre lasts.
##
## **Two cars can commit to the same piece of road in one frame** — the index they both read is
## rebuilt once a frame and predates both of them — which is the same hole `TrafficIndex.claim()`
## closes for recycling, and a turn is the case where it is worst: the reservation has to outlive
## the whole manoeuvre rather than one frame, because the car is not in that lane yet and nothing
## else would put it in the index. Re-made every frame, since every rebuild throws it away.
func _claim_the_turn() -> void:
	if not _traffic or not _mover.is_turning():
		return
	_traffic.claim(_mover.turn_lane_key(), _lane.turn().landing())

## How far this car has to the near edge of the first thing it cannot drive past, or `INF` when the
## road ahead is clear as far as it looks: a tile it cannot go on, or a parked figure in its lane
## (`road_before_a_parked_figure()`, inbox #909 in freckled-moose), which it turns round at the same way.
##
## **Braking for it is what makes a turnaround possible at all.** Nothing used to brake for a
## blockage, because reversing the heading on the spot was always available however close the wall
## was. A car that has to swing round needs road to swing into, so `_room_to_stop_in` is what the
## brake actually aims at and this is the distance under it.
func _distance_to_the_blockage() -> float:
	# Nothing to answer on the arc itself: the lookahead is a cached scan down the lane the car has
	# left, and the ground the curve covers was checked before it started.
	if _lane.is_in_the_arc():
		return INF
	var figure := road_before_a_parked_figure()
	if _lane.blocked_in() == LaneMover.NOTHING_AHEAD:
		return figure
	var along := _lane.position_along()
	var crossing := _lane.crossing_street()
	var tile := crossing.coordinate_at(along) + _lane.blocked_in() * signi(int(_lane.direction()))
	# The edge of that tile the car comes to: its low one going up the axis, its high one going down.
	var edge := crossing.px_of(tile if _lane.direction() >= 0.0 else tile + 1)
	return minf(figure, maxf(0.0, (edge - along) * _lane.direction() - nose))

## Where a car braking for a blockage aims to come to rest: a half turn's worth of road short of it,
## so that a car which has to turn round has somewhere to do it. A driver meeting a dead end stops a
## car's length off the wall rather than nosing into it, and for the same reason.
func _room_to_stop_in() -> float:
	# **Not while a turn is committed**, and this is the difference between a car that turns round at
	# a dead end and one that creeps to a halt just short of turning round: the two brakes aim at the
	# same point, and a car easing to *zero* there never reaches the entry it was easing toward. The
	# turn's own brake is what governs the approach once there is a turn, and the road it runs over
	# was checked before the car committed.
	if _mover.is_turning():
		return INF
	var blockage := _distance_to_the_blockage()
	if blockage == INF:
		return INF
	return maxf(0.0, blockage - _half_turn_reach(_lane.is_vertical()) - TURN_ROOM_MARGIN)

## How much more road than the arc needs a car aims to leave itself when it brakes for a barrier.
##
## **A manoeuvre that fits exactly does not fit.** The brake aims at a point and arrives a frame
## late, the sweep is sampled rather than solved, and both of those are worth a fraction of a pixel
## — so a car that comes to rest with precisely `CarTurn.about_face_reach()` in front of it finds
## its own about-face refused, either as an arc starting behind the car or as a swept body clipping
## the tile the barrier is on. Those fractions are the brake's and the sweep's and no street's, so the margin is
## a few px however wide the lane is.
const TURN_ROOM_MARGIN := 4.0

## Whether this car has gone further past the edge of the map than it may before it stops existing.
##
## **Nothing vanishes while you are looking at it** — the rule written for events, arriving at the
## crowd. A recycle normally happens at the edge of a box nowhere near anything the player can see;
## the three holes in the boundary are exactly where that is not true, because a car reaching the
## bridge is at the one place in the city that is *about* leaving.
##
## **A tile for everybody else, and that is not stinginess.** Outside the map is water, forest and
## mountainside — painted ground with no road on it — so a car allowed to overrun anywhere would
## drive into the sea. The spine is the exception because it is the only place the carriageway
## carries on through the border: `City._paint_outside_the_map` puts road out there at the spine's
## own width and nowhere else, and `CityEdge` is the tunnel and the bridge standing over it.
## Walkers keep the tile for the same reason — the pavements do not carry on, only the road does.
##
## **And on the spine the two ends differ, because what is out there differs.** North is a tunnel:
## a car heading out goes out of existence once its whole body is inside the mouth
## (`TUNNEL_ROOM`), never driving on across the mountain over it. South is a bridge whose deck
## runs `BRIDGE_RUN` out over the water, so a car stays on the deck for as long as any view could
## show it.
##
## Heading out, a spine car goes at the departure depth; heading in, it is still arriving and keeps
## the entry depth, or it would be recycled the frame after it came into existence.
##
## Overrides LaneStrategy.has_left_the_map.
func has_left_the_map(at: float, limit: float) -> bool:
	var north_room := float(Tuning.TILE_SIZE)
	var south_room := north_room
	if _map.is_main_road(_lane.is_vertical(), _lane.corridor_index()):
		north_room = entry_room(false) if _lane.direction() > 0.0 else TUNNEL_ROOM
		south_room = BRIDGE_RUN
	return at < -north_room or at > limit + south_room

## How far past the map's north edge a car departing into the tunnel exists: the depth of the
## dark opening (`CityEdge.TUNNEL_DEPTH_TILES`, opaque at its far end) plus half a car, so the
## car's rear is inside the dark before the car stops existing.
const TUNNEL_ROOM := float(CityEdge.TUNNEL_DEPTH_TILES * Tuning.TILE_SIZE) + _LONG_ON_THE_SPINE * 0.5

## How far past the map's south edge a car on the spine exists: the length of the bridge deck
## (`CityEdge.BRIDGE_DECK_PX`) less a car, so it is never driving off the end of the deck.
const BRIDGE_RUN := CityEdge.BRIDGE_DECK_PX - _LONG_ON_THE_SPINE

## How far past the south edge a car coming onto the bridge is put at the least: further than
## the player's camera reaches past the edge (half the view's height, the look-ahead and a car),
## so a car is never put onto the deck where anybody standing at the map's edge can see it arrive.
const BRIDGE_ENTRY_MIN := Tuning.VIEW_HALF_EXTENT.y + Tuning.CAMERA_LOOK_AHEAD + _LONG_ON_THE_SPINE + 24.0

## How long a car is seen on the spine, which runs up the screen.
const _LONG_ON_THE_SPINE := VehicleFootprint.CROWD_CAR_LONG * Tuning.PICTURES_UP_THE_SCREEN

## How far past the map's edge a car on the spine may be put coming in: onto the bridge deck to the
## south, and to the north under the roof over the portal (`CityMap.outside_depth()` rows of
## mountain drawn over the traffic) less half a car, so it exists only under the roof or in the
## dark, never in the open. `TUNNEL_ROOM` is how shallow it may be put there: front and rear already
## inside the opaque dark.
func _spine_room(south: bool) -> float:
	return BRIDGE_RUN if south else _map.outside_depth() * float(Tuning.TILE_SIZE) \
			- _car.half_length(true)

## Pushes a spine car that has just rolled its entry past the map's edge out of anybody's sight:
## into the tunnel's dark and no deeper than the roof, or beyond the camera on the bridge deck.
##
## Overrides LaneStrategy.hide_the_spine_entry.
func hide_the_spine_entry() -> void:
	if not _map.is_main_road(_lane.is_vertical(), _lane.corridor_index()):
		return
	var extent := _map.world_size()
	var limit: float = extent.y if _lane.is_vertical() else extent.x
	var at := _lane.position_along()
	if _lane.direction() > 0.0 and at < 0.0:
		_lane.be_placed_along(minf(at, -TUNNEL_ROOM))
	elif _lane.direction() < 0.0 and at > limit:
		_lane.be_placed_along(maxf(at, limit + BRIDGE_ENTRY_MIN))

## How far past the true edge a **fresh** recycle may land. Departures have their own room in
## `has_left_the_map()`: ordinary agents get one tile, northbound cars stop inside the dark.
##
## **A departure's tile of slack is never seen**: it happens at the edge of the field's own box,
## hundreds of pixels from the camera, so the one frame it is a tile into the scree changes
## nothing anybody is looking at. An entry is the one placement that can be the very first frame
## on screen, and the plain boundary is exactly where a player standing at the edge of the map is
## looking — so an ordinary walker or car may not land past it at all. A car arriving on the
## spine instead lands beneath the tunnel roof or on the bridge deck, where the entry placement
## can keep its complete picture out of the player's view until it moves into sight.
##
## Overrides LaneStrategy.entry_room.
func entry_room(south: bool) -> float:
	if not _map.is_main_road(_lane.is_vertical(), _lane.corridor_index()):
		return 0.0
	return _spine_room(south)

## Drops a **recycled** car in behind whatever is already in its lane, when the entry point it
## rolled is not free. Nothing at all if it landed somewhere free, which is almost always.
##
## **`_recycle()` is the only caller, and where a recycle happens is the whole of why this is
## right.** An entry point is rolled six times against `TrafficIndex` and can still miss, and a car
## standing where another one already is leaves the separation pass the one thing it can do — shunt
## everybody *behind* it back by the overlap **plus** everything already moved in front of them,
## which compounds front to back so that one arrival rearranges a whole queue. Behind the last car
## is the one place in a lane that is free by construction, and moving the arrival there is the only
## correction that touches nobody else.
##
## It may put the car further back than the entry band is deep, which is exactly right **here**:
## further back is further off screen, and the alternative is a car appearing inside another one.
## That sentence is also the whole of why a turn's landing does not come through here — see
## `_land_the_turn()`, where further back is a junction the player is looking straight at.
##
## **Never past ground it could not have driven onto itself**, for the same reason `nudge_back`
## checks it: the rearmost car's own position says nothing about what stands behind it, and a queue
## that has backed up almost to a wall would otherwise place the newcomer inside it. Refusing the
## move leaves the car where it already is, which is the position this fallback exists to improve on
## rather than one it has to guarantee.
##
## Overrides LaneStrategy.join_the_back_of_the_queue.
func join_the_back_of_the_queue() -> void:
	if not _traffic or (has_room_here() and is_clear_of_crossing_traffic()):
		return
	var last := _traffic.rearmost(_mover.lane_key())
	if last < INF:
		_go_back_to(last - _least_gap)
	# Behind the last car can be a junction box, and a car put down in one it cannot leave, or that a
	# crossing car holds, is past the point where the box rule keeps it out. So it comes in where it can
	# still stop at the box's line.
	if not _can_leave_the_box_it_holds() or not is_clear_of_crossing_traffic():
		var held := _mover.box_held()
		var direction := _lane.direction()
		var edge := GiveWay.box_near_edge(_lane.crossing_street(), held.y if _lane.is_vertical() else held.x, direction)
		_go_back_to(GiveWay.stop_line(edge * direction - nose - braking_distance(_mover.speed()),
				Tuning.CAR_STOP_LINE_SPARE))

## Puts this car `at` along its queue (`LaneMover.queue_position()`), unless that is ground it could not
## have driven onto, and **never ahead of where it was put**: it was rolled at the edge of the field, out of her
## view, and nothing may appear in it. The last car of a lane stands anywhere along it, on her screen included, so
## where a junction box is why the roll was refused, the place behind that car can be ahead of the roll.
func _go_back_to(at: float) -> void:
	var target := minf(at, _mover.queue_position()) * _lane.direction()
	var across := _lane.position_across()
	var probe := Vector2(across, target) if _lane.is_vertical() else Vector2(target, across)
	if not cannot_go_on(_lane.is_vertical(), _map.world_to_tile(probe)):
		_lane.be_placed_along(target)

## Tells the index this car is here, so that another one recycling or turning later in the same
## frame does not choose the same piece of road. See `TrafficIndex.claim()`.
##
## Overrides LaneStrategy.claim_the_road_here.
func claim_the_road_here() -> void:
	if not _traffic:
		return
	_traffic.claim(_mover.lane_key(), _mover.queue_position())

## Tells the index this car holds the box it stands in or cannot stop short of, so that the next car
## placed on the crossing arm in the same frame sees it. See `TrafficIndex.hold_box()`.
##
## Overrides LaneStrategy.hold_the_box_here.
func hold_the_box_here() -> void:
	if not _traffic:
		return
	var held := _mover.box_held()
	if held.z != 0:
		_traffic.hold_box(Vector2i(held.x, held.y), held.z & 3)

## Whether this car, placed where it stands, is clear of a box the crossing arm holds. Which box it
## holds is `LaneMover.box_held()`, the same answer the junction negotiation counts by.
##
## **A placement that is not clear is two cars inside each other from its first frame**: the box rule
## keeps a car out of a box it cannot leave by braking it, and a car put down inside the box, or
## within its own braking distance of it, is past the point where a brake helps, so the pair is
## counted as already in the box and drives through each other (the commit rule, which is for a car
## that *drove* there). Measured over twenty cities, nine in ten overlapping frames of a minute of
## the arterial were a car put into a box a crossing car held, by the morning's draw or by a
## recycle, and almost none a car that drove in. Both placements look here, the way they look at
## the lane (`has_room_here()`).
##
## Overrides LaneStrategy.is_clear_of_crossing_traffic.
func is_clear_of_crossing_traffic() -> bool:
	if not _traffic:
		return true
	var held := _mover.box_held()
	return held.z == 0 or not _traffic.box_is_held_across(Vector2i(held.x, held.y), held.z & 3)

## **A car is put down only where it can come away from again**: with the road before it a half turn in the street takes,
## and, where the road is shut further on within what it looks ahead, as much on the lane it would come back in. Nearer to
## what shuts the road, or in a junction whose other arms are shut, it has no turn that fits. A place refused for that is
## kept as the last one there is, as a box is.
##
## Overrides LaneStrategy.can_go_on_from_here.
func can_go_on_from_here() -> bool:
	var vertical := _lane.is_vertical()
	var from := _map.world_to_tile(CarTurn.world(vertical, _lane.position_along(), _lane.lane_centre()))
	var step := (Vector2i.DOWN if vertical else Vector2i.RIGHT) * int(signf(_lane.direction()))
	var needed := _map.grid().most_tiles_in(_half_turn_reach(vertical) + nose)
	for i in range(1, _lane.lookahead_tiles() + 1):
		var ahead := from + step * i
		if _map.is_cut_off(ahead):
			return true
		# A street that ends at a junction ends at the curb across it, where nothing stops a car but its own turn.
		if cannot_go_on(vertical, ahead) or _map.in_bounds(ahead) and not Tile.is_road(_map.tile_at(ahead)):
			return i > needed and not _no_road_the_other_way()
	return true

## Whether this car is standing in a piece of its own lane that no other car is in, and not in a junction
## box it could not leave: a car put down in a box behind a queue is past the point where the box rule can
## keep it out (`Crowd._can_clear_the_box()`), and stands there for as long as the queue does.
##
## Overrides LaneStrategy.has_room_here.
func has_room_here() -> bool:
	if not _traffic:
		return true
	return _traffic.room_at(_mover.lane_key(), _mover.queue_position(), _least_gap) \
			and _can_leave_the_box_it_holds()

## Whether the car next ahead of where this one is put leaves it room past the box it holds
## (`LaneMover.box_held()`: it stands in it, or is too close to stop short of it). True where it holds none.
## The index knows where a car is and not how fast it goes, so no speed is credited.
func _can_leave_the_box_it_holds() -> bool:
	var held := _mover.box_held()
	if held.z == 0:
		return true
	var at := _mover.queue_position()
	var direction := _lane.direction()
	# A box's far side is the near edge of a car coming the other way.
	var far_edge := GiveWay.box_near_edge(_lane.crossing_street(), held.y if _lane.is_vertical() else held.x, -direction)
	return has_room_past_a_box(_lane.is_vertical(), far_edge * direction - at - nose,
			_traffic.next_ahead(_mover.lane_key(), at) - at)

## **Whether a car running up the screen where `vertical`, or across it, has room to stand clear of a junction box,
## behind the car in front**: `far_side` is from
## its nose to the box's far side, `gap` from its middle to the middle of the car in front (`INF` for none),
## as a queue measures one, and `pace` how fast that one goes. So the road between the two is the gap less a
## car's length, and clear of the box is a car's length and the least gap past its far side.
##
## **A gap is a snapshot**, so the way the car in front still rolls counts as room too, but only once it is
## past the box itself: counted sooner, a car follows it *into* the box. That way is no further than it goes in
## one headway, and **no further than it rolls while it eases to a stand** (`CAR_ZEBRA_APPROACH_BRAKE`): one
## that comes up slowly to the end of a queue stops sooner than a headway of its speed.
static func has_room_past_a_box(vertical: bool, far_side: float, gap: float, pace := 0.0) -> bool:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	var room := gap - 2.0 * car.half_length(vertical)
	if room >= far_side:
		room += minf(pace * Tuning.CAR_HEADWAY_TIME, pace * pace / (2.0 * CAR_ZEBRA_APPROACH_BRAKE))
	return room >= far_side + car.least_gap(vertical)

## Whether this car's own centre may be on a tile: its whole predicate, the same one its
## look-ahead and its turns use.
##
## Overrides LaneStrategy.may_stand_on.
func may_stand_on(tile: Vector2i) -> bool:
	return not cannot_go_on(_lane.is_vertical(), tile)

## Overrides LaneStrategy.clear_ground_kind.
func clear_ground_kind(vertical: bool) -> int:
	return ClearGround.CAR_VERTICAL if vertical else ClearGround.CAR_HORIZONTAL

## Whether a *tile* is somewhere this car may be. The predicate under the look-ahead, the turns and
## the queue's nudges, so "the way is shut" means one thing however it is asked.
##
## **It is two questions stacked and the order is the useful part.** `_never_a_street_here()` is the
## city — the lattice, the map's edge, a precinct's paving — and is true of a tile on every day of
## the run; everything after it is what *today* has placed on ground this car could otherwise
## travel.
##
## Overrides LaneStrategy.cannot_go_on.
func cannot_go_on(vertical: bool, tile: Vector2i) -> bool:
	if _is_shut_ground(vertical, tile):
		return true
	# A stationary solid body standing in the street — a café, a construction band, a parked van.
	# **A car has nowhere to step**: one lane per direction and the oncoming one is not an option,
	# so a body that shuts its own lane is a wall to it and it turns at the last junction the way it
	# does for a closure. The oncoming lane is named by a different tile and is untouched, which is the
	# whole difference between a body and a seal. Which lanes a body shuts is worked out where it is put
	# down (`ShutLanes`), so this is one lookup of the tile that names this car's lane. A soft seal
	# takes only the pavements, so it is not asked here.
	return not _map.passable(tile, _along_the_street_today(vertical))

## Whether a tile is ground no car may be on today whatever lane it is in: never a street, closed, or on a
## street held for the day.
func _is_shut_ground(vertical: bool, tile: Vector2i) -> bool:
	if _never_a_street_here(vertical, tile):
		return true
	if not _map.passable(tile, _closed_today):
		return true
	# A street held for today has a hard seal, a region wall or a closure's barriers standing across
	# the whole of it somewhere along its length. **That is a car's warning** — see
	# `_segment_is_shut`: a car has to turn at the last junction because it cannot turn round
	# against a barrier. A region door is carved out: it is a crossing the day means to keep open,
	# not a wall with a picture on it, and a car queues for its boom.
	return _lane.street_is_shut_at(tile)

## Whether a tile is ground a car could never travel, whatever today has or has not placed on it:
## off the map, not a street at all, or a precinct.
##
## **Out of bounds is blocked**, with one exception: a car on the spine's own corridor
## (`_map.main_road_corridor()`) leaving by the tunnel to the north or the bridge to the south, the two edges
## `City._spawn_spine_exits` places them at — `CityEdge` draws the carriageway going on there, and
## nowhere else does the border carry a road. Stated over which edge and which corridor rather than
## over "vertical and out of bounds", because the spine is the one corridor this is true of, not
## every vertical one.
##
## **And a precinct is a wall to a car and a street to everybody else.** The tile map cannot say
## so — it is paving either way — so the street kind has to, or a car reaching the three blocks of a
## precinct drives onto them instead of turning off.
func _never_a_street_here(vertical: bool, tile: Vector2i) -> bool:
	if not _map.in_bounds(tile):
		var leaves_by_the_spine := _map.is_main_road(vertical, _lane.corridor_index()) \
				and (tile.y < 0 or tile.y >= _map.size_in_tiles().y)
		return not leaves_by_the_spine
	if not _map.is_driveable_at(vertical, tile):
		return true
	return not _map.is_street(tile)

## Traffic goes round a closure, and that is half of what makes one legible: the street with
## nobody on it is the street that is shut, which reads from a block away — further than the
## barrier itself does. A car that carried on would drive through the barrier, and a car that
## vanished at the junction would be worse: at this population something popping out of existence
## is very visible. **A car plans a curve** — see `_plan_a_turn`.
##
## Overrides LaneStrategy.divert.
func divert(delta: float) -> void:
	_plan_a_turn(delta)

## Which way to turn out of `crossing`, trying `first` before the other one, or `0.0` for neither.
##
## Two questions and they are not the same question. **Can it go that way at all** is the tile map,
## and an arm that fails it is not an option — never a street, or shut for the day, since an arm a
## car cannot get out of is a car parked there for the rest of the day. **Is there room** is the
## other cars, and an arm that fails *that* is a bad option rather than no option.
##
## **The second one exists because a turn is a placement.** It takes the coordinate the car had
## along its old corridor and makes it the one it has across the new one, so the car materialises
## somewhere in another queue — and the separation rule then resolves the overlap the only way it
## can, by moving a body. Front-to-back, so the shortfall cascades down the queue behind it and a
## car is jumped backwards by up to six of its own lengths in a single frame. Off screen at the
## entry band that is exactly what it is for; at a junction the player is looking at, it is a car
## vanishing.
##
## Preferring rather than requiring, because a car that refuses to turn drives into the barrier it
## was avoiding. When both arms are full it takes the first one anyway and the resolve does what it
## can — which makes the jump the rare case instead of the usual one.
##
## Each arm is probed down the lane the car would drive it in, from where that lane crosses its own,
## and that matters because a car asks this question
## **before** it reaches the junction rather than from inside it: fired from where the car happens
## to be standing, a probe across the axis lands in the block beside it and reports both arms shut.
func _pick_an_arm(crossing: int, first: float) -> float:
	# A precinct is not an arm a car has. Neither of the two questions below would catch it: it is
	# paved end to end, so the tile map says it is a street, and there is never a car in it to
	# leave no room. A car with nowhere else to go turns round instead, which is what a driver
	# meeting a bollarded street actually does.
	if not _map.is_driveable(not _lane.is_vertical(), crossing,
			_lane.street().coordinate_at(_lane.position_across())):
		return 0.0
	var open: Array[float] = []
	for turning: float in [first, -first]:
		var arm := CrowdLanes.lane_centre(_lane.crossing_street(), crossing,
				CrowdLanes.road_lane(_lane.crossing_street(), turning))
		if not _blocked_ahead(not _lane.is_vertical(), turning, _lane.lookahead(),
				CarTurn.world(_lane.is_vertical(), arm, _lane.position_across())):
			open.append(turning)
	if open.is_empty():
		return 0.0
	for turning in open:
		if _has_room_to_turn(crossing, turning):
			return turning
	return open[0]
