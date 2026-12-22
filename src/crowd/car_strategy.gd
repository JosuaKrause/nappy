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
## is another car standing where this one wants to stop, and another car drives away; everything
## below it is the ground, the geometry or the map, and none of those changes while the car waits
## where it is. So a refusal from the first half means *ask again next frame* and one from the
## second means *this arc will never fit from here*.
enum TurnRefusal {
	FITS,              ## Not a refusal: the car is committed to this arc.
	NOT_TRIED,         ## The planner stopped before this slot, or there is no such arm at all.
	LANDING_TAKEN,     ## Somebody is parked where the arc ends. Temporary.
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

## **How much wider than its touch a car's horn reaches**, in px either side of the ground it will drive over
## (`sounds_its_horn_at()`), so somebody on the road about to step into its path hears it before she is in it. At
## nothing, somebody stepping into a moving car's path hears its horn later or not at all.
const HORN_BAND := 14.0

## How long a car takes to notice that she has stepped off the curb, in seconds: the physics tick between her step and
## its brake, one more that the ticks round the two ways up by, and the one it still moves in when the touch is asked
## (`Crowd._strike()` asks before the cars take their step).
const NOTICES_WITHIN := 3.0 / 30.0

## The speed a car stands from at once when she could be in its way, in px/s: a px a tick, so slow that nobody sees it
## stop dead. It goes past her at least this fast or not at all: braking down to nothing beside her instead, it takes ten
## seconds and more over a crosswalk she stands near the edge of, and the street behind it waits for as long.
const CRAWLS_AT := 30.0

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
## `TURN_WAIT_SECONDS`.
var _waited_to_turn := 0.0

## Whether this car's last give-way sped it up (`_give_way()`): what its horn is counted by
## (`sounds_its_horn_at()`). The tick's own crowd asks before the car steps, so it reads the last tick's answer.
var _speeding_up := false

## Whether its way would touch her within the reach its speeding up would have, where the crowd last found her
## (`find_her()`); the next give-way reads and forgets it.
var _stands_for_her := false

## The fastest it may go past her at a crosswalk this tick (`pass_her_at_a_crosswalk()`), or `INF` for nobody there.
var _past_her := INF
## Whether she steps out beside or in front of it there while it goes slowly enough to stop for her.
var _stops_for_her_step := false
## The road before its nose is level with her there, read only with the step it stops for.
var _road_to_her := 0.0
## The pace it was held to there by its last give-way, nothing for none, and whether that braked for her step.
var _went_past_her_at := 0.0
var _stopped_for_her_step := false

## How far this car goes along its own way before it touches her, where the crowd last found her (`find_her()`,
## `_way_to()`), or `INF` for not within the reach it counts: what it stands for her by.
var _way_to_her := INF

## How far this car goes along the same way before its horn's band (`HORN_BAND`) comes to her, or `INF` for not within
## the reach it counts: what its horn is timed by (`sounds_its_horn_at()`, asked right after), and
## `_horn_from_its_middle` the same counted from its middle, for a car rolling to a stand.
var _way_to_horn := INF
var _horn_from_its_middle := INF

## Where the crowd found her this tick (`find_her()`), null while she is not near it, held in `_found` until the car's
## own step takes it up (`begin_frame()`), so it never steers by a place she has left; and whether its last step slid it
## over to its lane's line: a car that turned round where it stands moves sideways, however slow it drives.
var _found: HerGround = null
var _her: HerGround = null
var _slides := false

## What touching it does, and when she could (`VehicleTouch`), of the ground it stands on.
var _touch := VehicleTouch.new(_shadow_shape())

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
	nose = Tuning.CAR_STRIKE_HALF_LENGTH
	# Everything the look-ahead finds, however far it looks on this city's streets.
	acts_within = LaneMover.NOTHING_AHEAD - 1
	shut_by_a_hold = true
	scans_from_its_lane = true

# -------------------------------------------------- the mover's questions ---

## The along-track length and across-track width of the car's ground shape — fixed constants rather
## than read off a texture, so a picture cannot resize the ground a car takes up.
const SHADOW_ALONG := 52.0
const SHADOW_ACROSS := 30.0

## Distance a car needs to stop from a given speed. Used by the crossing logic and asserted
## against `Tuning.CAR_ZEBRA_SIGHT` in `tests/crowd_rig.gd`.
static func braking_distance(speed: float) -> float:
	return speed * speed / (2.0 * Tuning.CAR_BRAKE)

## **How far a car going `speed` drives in `seconds` if it speeds up to its own speed `own`** at
## `CAR_ACCELERATE` and holds it there: `speed × seconds` for a car already at its own speed. What a car's horn
## counts while it speeds up, and the reach a car that is not speeding up does not begin to speed up within
## (`find_her()`), so the horn of a car pulling off is as long before it touches her as at its speed.
static func travel_speeding_up(seconds: float, speed: float, own: float) -> float:
	if speed >= own:
		return speed * seconds
	var speeding := (own - speed) / CAR_ACCELERATE
	if seconds <= speeding:
		return speed * seconds + CAR_ACCELERATE * seconds * seconds * 0.5
	return (own * own - speed * speed) / (2.0 * CAR_ACCELERATE) + own * (seconds - speeding)

## A car's ground shape — a capsule along its travel axis, sized from `SHADOW_ALONG` and
## `SHADOW_ACROSS`: `radius` is half the across measurement and `half_length` is what is left of
## half the along once the two end caps are accounted for.
##
## **The one ground of a car**: what stops her (`CrowdAgent.stand_in_her_way()`), what touching it is asked of
## (`VehicleTouch`), the room it keeps from a figure, the tiles it stands on and its ovals under `--polygon-shadows`; its
## long shadow is a picture (`CarLook.cast_on()`). No car is stopped by another's body: their separation is
## positional (the **crowd-traffic** skill).
static func _shadow_shape() -> GroundShape:
	var radius := SHADOW_ACROSS * 0.5
	return GroundShape.segment(SHADOW_ALONG * 0.5 - radius, radius)

## Overrides LaneStrategy.ground_shape.
func ground_shape() -> GroundShape:
	return _shadow_shape()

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
	_slides = false
	_her = _found
	_found = null
	_mover.advance_the_picture(_mover.velocity() * delta)
	_give_way(delta)
	if _mover.is_turning():
		_follow_the_turn(delta)
		_claim_the_turn()
		return true
	if not is_in_a_pocket():
		return false
	if _lane.is_out_of_view():
		_lane.be_recycled()
	return true

## Overrides LaneStrategy.after_the_step.
func after_the_step(covered: Vector2) -> void:
	_slides = absf(covered.dot(_mover.heading().orthogonal())) > SLIDES_FROM

## The px of a tick's step across its line from which a car slides, more than a turn's landing is off its line by.
const SLIDES_FROM := 0.5

## **A body a pocket has caught is travelling at nothing**, through `_pocket_factor()`: its field is
## a plain falloff rather than one stretched forward, and its projected impact and expected approach
## both answer "nowhere" the way a stopped body's should.
##
## Overrides LaneStrategy.paced_velocity.
func paced_velocity(moving: Vector2) -> Vector2:
	return moving * _pocket_factor()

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
	_past_her = INF
	_went_past_her_at = 0.0
	_stopped_for_her_step = false
	_stops_for_her_step = false
	_stands_for_her = false
	_way_to_her = INF
	_way_to_horn = INF
	_horn_from_its_middle = INF
	_found = null
	_her = null
	_slides = false

## A car has no gait, and its stride is its own length, the same 52px the body is measured over.
##
## Overrides LaneStrategy.stride_length.
func stride_length() -> float:
	return 2.0 * Tuning.CAR_STRIKE_HALF_LENGTH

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
	# **An event figure in its lane ahead, or coming into it** (inbox #884 in plaid-raven: the crowd
	# yields): braked for like a stop line, so the car stands short of the figure's body rather than
	# driving through it. See `_distance_to_a_figure()`.
	var figure := _distance_to_a_figure()
	if figure < INF:
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * figure))
	var to_line := _distance_to_stop_line()
	if to_line < INF:
		# The speed that runs out exactly at the line at the *approach* rate. **Braking toward a
		# point rather than toward zero** is the whole of it: aiming at zero stops the car wherever
		# the curve happens to end, which is most of a block early.
		# The gentle rate is what makes the easing start in sight of the kerb — see
		# `CAR_ZEBRA_APPROACH_BRAKE` for what shaping it with `Tuning.CAR_BRAKE` does instead.
		wanted = minf(wanted, sqrt(2.0 * CAR_ZEBRA_APPROACH_BRAKE * to_line))
	wanted = minf(wanted, _following_speed())
	# A stop line short of her still stops it there; one further on than she is does not, nor one past the place its turn
	# takes it off its line, which it never comes to.
	var turns_off_in := INF
	if _mover.is_turning():
		turns_off_in = 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	var line_before := minf(to_line if to_line <= turns_off_in else INF, _lane.junction_hold())
	var past_her := 0.0 if _stops_for_her_step and line_before >= _road_to_her else _past_her
	var stands_at_once := past_her == 0.0 and _mover.speed() <= CRAWLS_AT + 1.0
	wanted = minf(wanted, past_her)
	_went_past_her_at = _past_her if _past_her < INF else 0.0
	_past_her = INF
	_stopped_for_her_step = _stops_for_her_step
	_stops_for_her_step = false
	if _stands_for_her:
		wanted = _stand_for_her(wanted)
	_stands_for_her = false
	var speed := _mover.speed()
	_speeding_up = wanted > speed
	var rate := Tuning.CAR_BRAKE if wanted < speed else CAR_ACCELERATE
	_lane.ease_speed_toward(wanted, CRAWLS_AT + 1.0 if stands_at_once else rate * delta)

## **A car that is not speeding up does not begin to while its way would touch her** within the reach its speeding up
## would have (`find_her()` noted her there this tick), so a standing car does not set off while she touches it or
## stands where it would touch her, for as long as she is there (inbox #2575 in frosty-elk): the speed `wanted` cut to
## the speed it has, and to a stand when that is under `Tuning.CAR_STRIKE_MIN_SPEED`, where a car creeping on would close
## on her under its horn. One that has only begun to speed up stands again when she steps in close before
## it, within half its length. Any other goes on: it began with her out of that reach, so its horn
## (`sounds_its_horn_at()`) comes a whole horn before it touches her.
func _stand_for_her(wanted: float) -> float:
	var speed := _mover.speed()
	if wanted <= speed:
		return wanted
	return speed if speed >= Tuning.CAR_STRIKE_MIN_SPEED else 0.0

## **The crowd found her near it**: how far its own way goes before it touches her is worked out once (`_way_to()`),
## within the reach it would cover speeding up to its own speed in her road's horn, `seconds` long
## (`travel_speeding_up()`): at the touch for whether it stands for her, and at its horn's band (`HORN_BAND`) for
## whether it sounds its horn, which is the touch alone where she is off the road (`on_the_road`). Noted for its next
## give-way (`_stand_for_her()`) where its way touches her within that reach, unless it is speeding up already. Where its
## way does not, beside its path or past where a turn takes it off its line, she is no reason to stand: it drives past
## her, or turns away from her. **A car that stands stays standing too while she walks into its side**, `going` as she does
## (`VehicleTouch.she_walks_into_it()`). Counted from its middle, the horn's way is half a car more than its nose's.
##
## Overrides LaneStrategy.find_her.
func find_her(her: HerGround, going: Vector2, seconds: float, on_the_road: bool) -> void:
	var reach := travel_speeding_up(seconds, _mover.speed(), _lane.cruise_speed())
	_way_to_her = _way_to(her, reach, VehicleTouch.TOUCHES_WITHIN)
	_way_to_horn = _way_to(her, reach, HORN_BAND) if on_the_road else _way_to_her
	_horn_from_its_middle = _way_to_horn + nose
	var stepped_in := _mover.speed() < Tuning.CAR_STRIKE_MIN_SPEED and _way_to_her <= nose
	_stands_for_her = _way_to_her <= reach and (not _speeding_up or stepped_in) \
			or not VehicleTouch.moves(_mover.speed()) and _touch.she_walks_into_it(_mover.position, _mover.heading(), her, going)
	_found = her

## **Whether it ends the day**, with `her` where she is now: it moves, and she touches its front or its side
## (`VehicleTouch.ends_the_day()`).
##
## Overrides LaneStrategy.runs_into.
func runs_into(her: HerGround) -> bool:
	var speed := maxf(_mover.velocity().length(), LaneMover.STEER_SPEED if _slides else 0.0)
	return _touch.ends_the_day(_mover.position, _mover.heading(), speed, her)

## Whether turning round where it stands would bring it onto her: it slides from where it is to the line of the other
## lane, all of its length, so it stands while she is on that ground or touches it.
func _would_slide_over_her() -> bool:
	if _her == null:
		return false
	var line := CrowdLanes.lane_centre(_lane.street(), _lane.corridor_index(),
			CrowdLanes.road_lane(_lane.street(), -_lane.direction()))
	var over := (Vector2.RIGHT if _lane.is_vertical() else Vector2.DOWN) * (line - _lane.position_across())
	var steps := maxi(1, ceili(over.length() / TURN_SWEEP_STEP))
	for i in steps + 1:
		if _touch.gap(_mover.position + over * (float(i) / float(steps)), _mover.heading(), _her) \
				<= VehicleTouch.TOUCHES_WITHIN:
			return true
	return false

## Whether it touches `her` with its front or its side within `seconds`, straight on at the speed it has: never while it
## stands.
##
## Overrides LaneStrategy.will_run_into.
func will_run_into(her: HerGround, seconds: float) -> bool:
	var speed := _mover.velocity().length()
	return VehicleTouch.moves(speed) \
			and _touch.straight_on_until(_mover.position, _mover.heading(), her) <= speed * seconds

## **A car passes her at a crosswalk no faster than it can come to a stand from before she could touch it, whatever she
## does**: she stands at the curb while the traffic has its turn (`CrosswalkWish`), and may step off it on any tick, at any
## angle, at a run. Two things hold its pace, each worked out again every tick, **until its tail is past her**:
##
## - **beside her**, the least time she needs to be where its side goes past, her stroller turned to it
##   (`VehicleTouch.seconds_until_beside()`), so the lane beside her goes by at a crawl (`CRAWLS_AT`) or a little faster and the far one faster still;
## - **short of her**, where it may still be faster, the road left to her, less the way she may come along it toward the
##   car while it brakes (`_comes_to_a_stand_in()`).
##
## Where her stroller would be in its way the moment she moves, it has no pace at all, stands and waits for her (`can_pass()`).
##
## **Once she steps out it stops where it is, on the paint too**, where it goes slowly enough by this rule; one that came
## too fast for that, since she has only now come to the curb, clears the crossing (`_distance_to_stop_line()`). It goes on
## when she is behind it or walks off beside it.
##
## Overrides LaneStrategy.pass_her_at_a_crosswalk.
func pass_her_at_a_crosswalk(her: HerGround, going: Vector2, steps_out: bool) -> void:
	if _lane.turn() != null:
		_pass_her_on_its_turn(her, going, steps_out)
		return
	var heading := _mover.heading()
	if _touch.is_past(_mover.position, heading, her):
		return
	var clear := _touch.clear_beside(_mover.position, heading, her)
	_road_to_her = _touch.road_until_beside(_mover.position, heading, her)
	_past_her = _pace_short_of(_road_to_her, _pace_beside(her, going), clear)
	var side := heading.orthogonal()
	var walks_off := clear > 0.0 and (her.middle() - _mover.position).dot(side) * going.dot(side) > 0.0
	# Measured against the pace of the tick before her step too, and once it brakes for her it goes on to: what is left
	# between them shrinks as she comes.
	_stops_for_her_step = steps_out and not walks_off \
			and (_stopped_for_her_step or _mover.speed() <= maxf(_past_her, _went_past_her_at) + 1.0)

## Whether it may go past `her` where she stands (`pass_her_at_a_crosswalk()`): not where her stroller, turned to the road
## or a step from it, reaches into its way.
##
## Overrides LaneStrategy.can_pass.
func can_pass(her: HerGround) -> bool:
	if _lane.turn() != null:
		return _nearest_on_its_turn(her, Vector2.ZERO).seconds > NOTICES_WITHIN
	return _pace_beside(her, Vector2.ZERO) > 0.0

## **The same on a turn, asked of the way it really drives** (`CarTurn.place_further_on()`): the run-up, the arc and the
## lane it lands in, over whichever crosswalks they go. Its ground swings round her there, so no line answers for it: at
## every place on its way it is at a stand by the time she could touch it there, or it has not come so far.
##
## **Behind it she is no reason to slow, but where she walks into its flank as it swings round**: it stands before she is
## there (`_meets_her_on_its_turn()`), and she walks into a car that stands.
func _pass_her_on_its_turn(her: HerGround, going: Vector2, steps_out: bool) -> void:
	if steps_out and _meets_her_on_its_turn(her, going):
		_past_her = 0.0
		_road_to_her = 0.0
		_stops_for_her_step = true
		return
	var nearest := _nearest_on_its_turn(her, going)
	if nearest.seconds == INF:
		return
	_past_her = nearest.pace
	_road_to_her = nearest.on
	_stops_for_her_step = steps_out and going.dot(nearest.toward) >= 0.0 \
			and (_stopped_for_her_step or _mover.speed() <= maxf(_past_her, _went_past_her_at) + 1.0)

## Whether she touches its front or its side within `VehicleTouch.SEES_HER_COME`, it going round its turn at the speed it
## has and she on at `going`, and late enough for it to stand by then. One that has begun to stop for her goes on to, and
## stands, for as long as she still comes at any of it: let go as she reaches its back, it would move with her going round
## its corner.
func _meets_her_on_its_turn(her: HerGround, going: Vector2) -> bool:
	if not VehicleTouch.moves(going.length()):
		return false
	var stands_in := NOTICES_WITHIN + maxf(0.0, _mover.speed() - CRAWLS_AT) / Tuning.CAR_BRAKE
	for i in range(1, MEETS_IN_STEPS + 1):
		var seconds := VehicleTouch.SEES_HER_COME * float(i) / MEETS_IN_STEPS
		var on := _mover.speed() * seconds
		var touched := _touch.side_touched(_place_on_its_turn(on), _heading_on_its_turn(on), her.moved_to(her.middle() + going * seconds))
		if _stopped_for_her_step and touched != VehicleTouch.Touched.NONE:
			return true
		if touched == VehicleTouch.Touched.FRONT_OR_SIDE:
			return seconds > stands_in
	return false

## The moments `_meets_her_on_its_turn()` asks: in one of them the two come no more than half her width nearer.
const MEETS_IN_STEPS := 12

## Where it is, and which way it points, `on` px further along its run-up and its arc.
func _place_on_its_turn(on: float) -> Vector2:
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	return _mover.position + _mover.heading() * on if on < run_up else _lane.turn().place_further_on(on - run_up)

func _heading_on_its_turn(on: float) -> Vector2:
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	return _mover.heading() if on < run_up else _lane.turn().heading_further_on(on - run_up)

## Where on its way she could touch it soonest: in how many `seconds` at the least, how far `on` that is, which way it lies
## from her; and the fastest it may go now with every place on its way in mind.
class NearestToHer extends RefCounted:
	var seconds := INF
	var on := 0.0
	var toward := Vector2.ZERO
	var pace := INF

## How far apart the places on a turning car's way are asked, in px.
const ASKS_EVERY := 4.0

## Asked from where it is to where its tail is past her, or to where it is further on than it needs to look: past the end of
## its arc by as far as a car sees her (`Tuning.CAR_ZEBRA_SIGHT`).
func _nearest_on_its_turn(her: HerGround, going: Vector2) -> NearestToHer:
	var found := NearestToHer.new()
	var turn := _lane.turn()
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	var last := run_up + turn.length() - turn.distance_travelled() + Tuning.CAR_ZEBRA_SIGHT
	var on := 0.0
	while on <= last:
		var at := _place_on_its_turn(on)
		var heading := _heading_on_its_turn(on)
		var seconds := INF
		# Too far to matter is nearly every place of it, and at its back she is harmless.
		if at.distance_to(her.middle()) < WITHIN_REACH and not _touch.is_past(at, heading, her) \
				and _touch.side_touched(at, heading, her) != VehicleTouch.Touched.BACK:
			seconds = _touch.seconds_until_touched(at, heading, her, going)
		if seconds < found.seconds:
			found.seconds = seconds
			found.on = on
			found.toward = at - her.middle()
		if seconds < INF:
			var there := CRAWLS_AT + Tuning.CAR_BRAKE * (seconds - NOTICES_WITHIN) if seconds > NOTICES_WITHIN else 0.0
			found.pace = minf(found.pace, minf(maxf(there, _stands_within(on)),
					sqrt(there * there + 2.0 * CAR_ZEBRA_APPROACH_BRAKE * on)))
		on += ASKS_EVERY
	return found

## Further than this from a car's middle, in px, she could not touch it before it stands from the fastest it drives.
const WITHIN_REACH := 160.0

## The fastest speed it comes to a stand from within `road` px, noticing her included; nothing where it is there already.
static func _stands_within(road: float) -> float:
	if road <= 0.0:
		return 0.0
	var notices := Tuning.CAR_BRAKE * NOTICES_WITHIN
	return sqrt(notices * notices + CRAWLS_AT * CRAWLS_AT + 2.0 * Tuning.CAR_BRAKE * road) - notices

## The speed it may go past `her` at, to be at a stand before she could touch its side: what it comes down from to a crawl
## in that time, and nothing where that is no longer than it takes to notice her.
func _pace_beside(her: HerGround, going: Vector2) -> float:
	var brakes_for := _touch.seconds_until_beside(_mover.position, _mover.heading(), her, going) - NOTICES_WITHIN
	return CRAWLS_AT + Tuning.CAR_BRAKE * brakes_for if brakes_for > 0.0 else 0.0

## The speed it may have `road` px before its nose is level with her ground, coming down gently to the `beside_her` it
## goes past her at, and never one it could not come to a stand from in front of her if she ran at it, her ground `clear` px
## from its way.
func _pace_short_of(road: float, beside_her: float, clear: float) -> float:
	var gently := sqrt(beside_her * beside_her + 2.0 * CAR_ZEBRA_APPROACH_BRAKE * road)
	if _comes_to_a_stand_in(gently, clear) <= road:
		return gently
	var slow := beside_her
	var fast := gently
	for _halving in PACE_HALVINGS:
		var between := (slow + fast) * 0.5
		if _comes_to_a_stand_in(between, clear) <= road:
			slow = between
		else:
			fast = between
	return slow

## How often `_pace_short_of()` halves the speeds it looks between: to less than a px/s.
const PACE_HALVINGS := 8

## The road that is gone before it stands from `speed`: its own way, and how far she may have run along it toward the car
## and still be over the `clear` px to its way by then.
static func _comes_to_a_stand_in(speed: float, clear: float) -> float:
	var seconds := NOTICES_WITHIN + maxf(0.0, speed - CRAWLS_AT) / Tuning.CAR_BRAKE
	var ran := Tuning.RUN_SPEED * seconds
	var braking := maxf(0.0, braking_distance(speed) - braking_distance(CRAWLS_AT))
	return speed * NOTICES_WITHIN + braking + sqrt(maxf(0.0, ran * ran - clear * clear))

## **How far this car goes along its own way before its front or side comes within `within` px of `her`**, or `INF` for
## not in `way` px. Its way is the way it will drive from here: straight on, for a car on no turn; for one committed to a
## turn, the straight run-up left to it, then the rest of its arc and the lane it lands in (`CarTurn.touches_after()`),
## its arc already begun included. So a car that turns round or into a side street short of her on its line never
## touches her, and one whose arc swings its side over her beside its line does.
func _way_to(her: HerGround, way: float, within: float) -> float:
	var straight := _touch.straight_on_until(_mover.position, _mover.heading(), her, within)
	var turn := _lane.turn()
	if turn == null:
		return straight if straight <= way else INF
	var run_up := 0.0 if _lane.is_in_the_arc() else _lane.turn_run_up()
	if straight <= run_up:
		return straight if straight <= way else INF
	if _touch.is_out_of_reach(_mover.position, her, way, within):
		return INF
	return run_up + turn.touches_after(_touch, her, way - run_up, within)

## **Whether it sounds its horn at her**, where its horn is `seconds` long (`Tuning.car_horn_time()`), **timed by
## how far its own way goes before its horn's band comes to her** (`find_her()` worked it out this tick): silent where
## its way does not bring the band to her within any reach it counts, beside it or past where its turn takes it off its
## line, whatever its speed. **While it speeds up, over the way it covers speeding up to its own speed**
## (`travel_speeding_up()`), so a car pulling off sounds a whole horn before it touches her, as a car at its speed does;
## otherwise over the speed it has. **A car slower than `Tuning.CAR_STRIKE_MIN_SPEED` and not speeding up counts from
## its middle**: it is rolling to a stand, since it does not creep on toward her (`_stand_for_her()`), and would sound
## at her beside a queue every time it stops. **So does one that slow speeding up with her beside its way**, where only
## its horn's band comes to her. A car standing for her is silent: it does not set off while she is there.
##
## Overrides LaneStrategy.sounds_its_horn_at.
func sounds_its_horn_at(seconds: float) -> bool:
	var speed := _mover.speed()
	if _speeding_up and (speed >= Tuning.CAR_STRIKE_MIN_SPEED or _way_to_her < INF):
		return _way_to_horn <= travel_speeding_up(seconds, speed, _lane.cruise_speed())
	return (_way_to_horn if speed >= Tuning.CAR_STRIKE_MIN_SPEED else _horn_from_its_middle) <= speed * seconds

## Whether it stops, or has stopped, for her at a crosswalk whose paint begins within `ahead` px of its nose. One that comes
## too fast to stop does not (`_distance_to_stop_line()`). It reads what the crowd told it last, as its brake does.
##
## Overrides LaneStrategy.stands_for_her_within.
func stands_for_her_within(ahead: float) -> bool:
	return _distance_to_stop_line() <= maxf(0.0, GiveWay.stop_line(ahead + nose)) + 0.5

## How far this car has to the stop line of a crossing it should give way at, or `INF` when
## there is nothing to give way to — nobody waiting, or **it is already too late to stop**.
##
## The second half is the **commit rule**. A car that arrives at the paint as the player reaches the
## kerb and brakes anyway parks on the zebra; there is only one safe thing it can do that late, and
## it is to clear the crossing. `CAR_ZEBRA_SIGHT`
## is nearly four times the distance a car needs to stop, so this only ever fires for somebody
## who stepped up *after* the car had committed, and never for a player who was waiting there.
func _distance_to_stop_line() -> float:
	var crossing := _crossing_ahead_somebody_is_waiting_at()
	if crossing == INF:
		return INF
	# **For somebody who only stands at the curb a car already in the junction goes on**, past her at the speed
	# `pass_her_at_a_crosswalk()` allows: stopped, it would stand in the junction or over the paint it is on.
	if not _lane.pedestrian_steps_out() and _mover.junction_occupied().x >= 0:
		return INF
	# Measured against the **paint**, not against the line. The setback is a comfort margin, so
	# ending up inside it is a car stopped a little close; ending up on the zebra is the thing
	# the rule exists to prevent. Written the other way round — commit when it cannot stop at
	# the *line* — a car that has come to rest exactly there has a braking distance of nothing,
	# decides it is too late, and drives off over the crossing it just stopped for.
	if crossing < braking_distance(_mover.speed()):
		return INF
	return maxf(0.0, GiveWay.stop_line(crossing))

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
	var edge := separation.edge_ahead(_mover.global_position, _mover.heading(), SHADOW_ACROSS * 0.5,
			FIGURE_WIDEST, reach, FIGURE_LEAD_TICKS)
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
	var edge := separation.edge_ahead(_mover.global_position, _mover.heading(), SHADOW_ACROSS * 0.5,
			FIGURE_WIDEST, _lane.lookahead(), 0.0, true)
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
## The most of a figure's reach a car counts across its lane, in px: a crowd car's strike half width
## (`Tuning.CAR_STRIKE_HALF_WIDTH`). A figure's reach is the circle round its whole body, which is
## a dog's or a man's width but an event car's length, and an event car passing in the next lane,
## one lane width off, is not in this one.
const FIGURE_WIDEST := Tuning.CAR_STRIKE_HALF_WIDTH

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
	var room := separation.room_ahead(move.stands_at(), forward, _lane.shape().spine_half_length(),
			_lane.shape().rounding_radius(), FIGURE_WIDEST)
	if room >= step:
		return
	move.step_to(move.steps_to() - forward * (step - room))
	_lane.limit_speed_to(room / delta)

## The fastest this car may go and still keep `CAR_HEADWAY_TIME` of clear road in front of it.
##
## A time headway rather than a fixed distance, because a fixed one either tailgates at speed
## or leaves a bus-length gap in a jam. `CAR_GAP_MIN` is the standstill distance underneath it:
## without it the arithmetic asks for zero speed at zero gap, which is a car parked inside
## another car rather than behind it.
func _following_speed() -> float:
	if _lane.gap_ahead() == INF:
		return _lane.cruise_speed()
	return maxf(0.0, (_lane.gap_ahead() - Tuning.CAR_GAP_MIN) / Tuning.CAR_HEADWAY_TIME)

## Distance along the street to the **near edge** of the first crossing ahead that somebody is
## standing at, or `INF` for none.
##
## The near edge rather than the tile centre, because a zebra is several tiles deep and a car
## that stops a setback short of the middle of one is standing on the first half of it.
##
## `pedestrian_ahead` is only ever set for the handful of cars near the player, so this probe
## does not run for the other hundred.
##
## Which zebra, and whether this street gives way to her at all (**a main road does not**: its
## crossings are the light's), is `GiveWay`'s, the one answer the event cars read too.
func _crossing_ahead_somebody_is_waiting_at() -> float:
	if _lane.pedestrian_ahead() == Vector2.INF:
		return INF
	# **A car mid-turn is inside the box and has nothing to give way at.** The scan below walks
	# tiles down one axis from the car's own tile, which is a question about a lane the car is not
	# in while it is on an arc — and stopping there would be stopping in the junction, which is the
	# one thing the box rules exist to prevent. The zebras a turn crosses are at the box's own edges
	# and the car gave way at them, or committed, on the way in.
	if _lane.is_in_the_arc():
		return INF
	if not GiveWay.owes_her_way(_map, _lane.is_vertical(), _mover.global_position,
			_lane.pedestrian_ahead(), _lane.has_just_turned_in()):
		return INF
	var edge := GiveWay.zebra_edge_ahead(_map, _mover.global_position, _lane.is_vertical(),
			_lane.direction(), _lane.pedestrian_ahead())
	if edge == INF:
		return INF
	return (edge - _lane.position_along()) * _lane.direction()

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
			landing, Tuning.CAR_GAP_MIN)

# -------------------------------------------------------------- car turns ---
# **A turn is a path a car has to be able to take, and both halves of that were missing.** It used
# to swap the axis and the lane in the frame it happened: the car was carried sideways across the
# carriageway by its own steering afterwards, and on the frame itself its heading jumped a right
# angle — or, turning round, a straight reversal — so its ground, the horn and the picture all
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
##    carriageway is the room a half turn needs.
## 4. **An about-face in the street**, short of whatever is blocking it. This is the one manoeuvre
##    in the game whose swept body crosses a kerb, and it is a fact about the city rather than a
##    concession: a half turn between the two lanes of one carriageway is half as wide as the ground
##    between them, and a car's own corners reach further from the middle of it than the kerb is.
##    There is no rounder way to do it, the alternative manoeuvre is a three-point
##    turn the traffic has no reverse gear for, and refusing it outright parks a third of the
##    traffic: measured over ninety seconds, stopped cars at the end went 10 → 33 of 34, because one
##    car nose-to-wall in a dead end takes its whole street with it. Nothing else is relaxed — the
##    wall, the closure, the seal and the building are all still refused.
func _plan_a_turn(delta: float) -> void:
	if _mover.is_turning():
		return
	_forget_the_last_plan()
	# Standing on ground it may not be on at all, which is a day that started behind a barrier. There
	# is no legal space to sweep and nothing to be gained by waiting for some, so the about-face on
	# the spot stays exactly what it was: the way out of a state that is already illegal.
	if not _lane.stands_on_a_street():
		if _would_slide_over_her():
			return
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
		if _try_a_turn(TurnCandidate.NEAR_ARM, _arm_turn(band, turning, box)):
			return
		var other := _pick_an_arm(band, -turning)
		if other != 0.0 and other != turning \
				and _try_a_turn(TurnCandidate.FAR_ARM, _arm_turn(band, other, box)):
			return
	if _try_a_turn(TurnCandidate.BOX_ABOUT_FACE, _about_face_at(CarTurn.carriageway_centre(_lane.crossing_street(), band),
			box)):
		return
	var blockage := _distance_to_the_blockage()
	if blockage == INF:
		return
	# **Clamped to where the car already is, because an entry a hair behind it is not a tighter
	# arc.** A car that has braked for the barrier has come to rest at exactly this point, give or
	# take whatever fraction of a pixel its last frame bought, and a negative run-up sends the arc
	# to `tighten_to`, which an about-face can never satisfy — its radius is half the distance
	# between the two lanes and there is no other value that lands on one. Clamping makes the
	# question the one that actually matters: from here, is the ground the body sweeps still clear.
	if _try_a_turn(TurnCandidate.STREET_ABOUT_FACE,
			_about_face_at(along + maxf(0.0, blockage - _half_turn_reach(_lane.is_vertical())) * _lane.direction(),
			Vector2i(-1, -1)), true):
		return
	# **Nothing fits, and everything below is about the car that has run out of road to look with.** A
	# car still rolling keeps asking and nothing else happens to it, since a few pixels further on
	# the answer changes; one that has come to rest a half turn short of the barrier has arrived
	# where its own brake was aiming and has nowhere left to ask from.
	if _mover.speed() >= Tuning.CAR_STOPPED_SPEED or _room_to_stop_in() >= nose:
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
	# `TURN_WAIT_SECONDS` for how long is long enough to tell passing traffic from a queue that is
	# waiting on something else.
	if _an_arc_may_yet_fit():
		_waited_to_turn += delta
		if _waited_to_turn < TURN_WAIT_SECONDS:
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
	if _would_slide_over_her():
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
const TURN_WAIT_SECONDS := Tuning.CAR_GAP_MIN / Tuning.CAR_TURN_SPEED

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

## How much road a half turn swallows on a street running up the screen where `vertical`, or across it
## (`CarTurn.about_face_reach()`), worked out once for each, since a car asks it on every frame it has something
## ahead.
func _half_turn_reach(vertical: bool) -> float:
	if not _half_turn_reaches.has(vertical):
		_half_turn_reaches[vertical] = CarTurn.about_face_reach(_map.lattice().streets(vertical),
				_map.ground_rule().drawn())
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
func _try_a_turn(slot: TurnCandidate, turn: CarTurn, over_the_kerb := false) -> bool:
	var refusal := _commit_to_a_turn(turn, over_the_kerb)
	_turn_refusals[slot] = refusal
	return refusal == TurnRefusal.FITS

## The half turn back down the other lane, taken at a given point along this corridor.
func _about_face_at(at_along: float, box: Vector2i) -> CarTurn:
	return CarTurn.about_face(_map.lattice(), _lane.is_vertical(), _lane.direction(), _lane.corridor_index(), _lane.lane_index(), _lane.position_across(), at_along,
			CrowdLanes.road_lane(_lane.street(), -_lane.direction()), box)

## The arc into one arm of the junction ahead. The lane it lands in is the one on its own right for
## the way it will then be pointing, which is the **new** axis's answer — driving on the right flips
## with the axis, exactly as it did when this was a lane swap.
func _arm_turn(band: int, turning: float, box: Vector2i) -> CarTurn:
	return CarTurn.into_an_arm(_map.lattice(), _lane.is_vertical(), _lane.direction(), _lane.corridor_index(), _lane.position_across(), band,
			CrowdLanes.road_lane(_lane.crossing_street(), turning), turning, box)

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
func _commit_to_a_turn(turn: CarTurn, over_the_kerb := false) -> TurnRefusal:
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
	if not _the_ground_a_turn_sweeps_is_clear(turn, over_the_kerb):
		return TurnRefusal.SWEEP_BLOCKED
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
## `Tuning.CAR_GAP_MIN` rather than outside it. A body too close behind the arrival is the queue's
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
	_lane.turn_into(turn.exits_vertically(), turn.exit_corridor_index(), turn.exit_heading(),
			turn.exit_lane_index(), turn.entry_corridor_index())
	if not turn.is_about_face():
		_lane.come_round_a_corner_in(turn.junction_box())
	_mover.drop_the_turn()
	_lane.look_ahead_afresh()
	claim_the_road_here()

## Whether every tile the car's own body passes over during the arc is road it may drive on.
##
## **The car's body is the datum** — the 52×28px rectangle the traffic is laid out by — swept along the
## curve and sampled at its own corners and the points between them. It is deliberately the same
## rectangle the car's picture stands on, rather than a second
## footprint nobody can see.
##
## What it adds to `cannot_go_on` is the **kerb** and the bodies beside the lanes. Going straight, a car is kept off the pavement by
## lane arithmetic and `cannot_go_on` never had to say so — a sidewalk tile is a perfectly good
## street. A curve has no lane to be in the middle of, so the pavement has to be refused explicitly
## or the first tight turn puts a car's back wheels through a bus queue.
##
## `over_the_kerb` is the one exemption, and it is only ever granted to the about-face of last
## resort: see `_plan_a_turn` for why a half turn between two lanes of one carriageway cannot be
## contained by it. Everything a car may not *be* on — a wall, a closure, a seal, a precinct's
## paving, the ground outside the map — is refused either way.
func _the_ground_a_turn_sweeps_is_clear(turn: CarTurn, over_the_kerb: bool) -> bool:
	var seen := {}
	var length := turn.length()
	var steps := maxi(1, ceili(length / TURN_SWEEP_STEP))
	for i in steps + 1:
		var at := length * float(i) / float(steps)
		var centre := turn.point_at(at)
		var forward := turn.heading_at(at)
		var side := Vector2(-forward.y, forward.x)
		for a in TURN_BODY_SAMPLES.x:
			var along := lerpf(-1.0, 1.0, float(a) / float(TURN_BODY_SAMPLES.x - 1))
			for b in TURN_BODY_SAMPLES.y:
				var across := lerpf(-1.0, 1.0, float(b) / float(TURN_BODY_SAMPLES.y - 1))
				var tile := _map.world_to_tile(centre
						+ forward * (along * Tuning.CAR_STRIKE_HALF_LENGTH)
						+ side * (across * Tuning.CAR_STRIKE_HALF_WIDTH))
				if seen.has(tile):
					continue
				seen[tile] = true
				if _cannot_drive_over(tile, over_the_kerb):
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
func _cannot_drive_over(tile: Vector2i, over_the_kerb: bool) -> bool:
	if _is_shut_ground(_lane.is_vertical(), tile) or not _map.passable(tile, _bodies_today):
		return true
	return not over_the_kerb and not Tile.is_road(_map.tile_at(tile))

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
	var needed := _map.grid().most_tiles_in((_half_turn_reach(turn.exits_vertically()) + nose))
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
	return _traffic.room_at(key, turn.landing(), Tuning.CAR_GAP_MIN) \
			and _traffic.room_at(key, turn.landing() - turn.room_behind_landing(), Tuning.CAR_GAP_MIN)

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
const TUNNEL_ROOM := float(CityEdge.TUNNEL_DEPTH_TILES * Tuning.TILE_SIZE) \
		+ Tuning.CAR_STRIKE_HALF_LENGTH

## How far past the map's south edge a car on the spine exists: the length of the bridge deck
## (`CityEdge.BRIDGE_DECK_PX`) less a car, so it is never driving off the end of the deck.
const BRIDGE_RUN := CityEdge.BRIDGE_DECK_PX - 2.0 * Tuning.CAR_STRIKE_HALF_LENGTH

## How far past the south edge a car coming onto the bridge is put at the least: further than
## the player's camera reaches past the edge (half the view's height, the look-ahead and a car),
## so a car is never put onto the deck where anybody standing at the map's edge can see it arrive.
const BRIDGE_ENTRY_MIN := Tuning.VIEW_HALF_EXTENT.y + Stroller.CAMERA_LOOK_AHEAD \
		+ 2.0 * Tuning.CAR_STRIKE_HALF_LENGTH + 24.0

## How far past the map's edge a car on the spine may be put coming in: onto the bridge deck to the
## south, and to the north under the roof over the portal (`CityMap.outside_depth()` rows of
## mountain drawn over the traffic) less half a car, so it exists only under the roof or in the
## dark, never in the open. `TUNNEL_ROOM` is how shallow it may be put there: front and rear already
## inside the opaque dark.
func _spine_room(south: bool) -> float:
	return BRIDGE_RUN if south else _map.outside_depth() * float(Tuning.TILE_SIZE) \
			- Tuning.CAR_STRIKE_HALF_LENGTH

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
		_go_back_to(last - Tuning.CAR_GAP_MIN)
	# Behind the last car can be a junction box, and a car put down in one it cannot leave, or that a
	# crossing car holds, is past the point where the box rule keeps it out. So it comes in where it can
	# still stop at the box's line.
	if not _can_leave_the_box_it_holds() or not is_clear_of_crossing_traffic():
		var held := _mover.box_held()
		var direction := _lane.direction()
		var edge := GiveWay.box_near_edge(_lane.crossing_street(), held.y if _lane.is_vertical() else held.x, direction)
		_go_back_to(GiveWay.stop_line(edge * direction - nose - braking_distance(_mover.speed())))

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

## Whether this car is standing in a piece of its own lane that no other car is in, and not in a junction
## box it could not leave: a car put down in a box behind a queue is past the point where the box rule can
## keep it out (`Crowd._can_clear_the_box()`), and stands there for as long as the queue does.
##
## Overrides LaneStrategy.has_room_here.
func has_room_here() -> bool:
	if not _traffic:
		return true
	return _traffic.room_at(_mover.lane_key(), _mover.queue_position(), Tuning.CAR_GAP_MIN) \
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
	return has_room_past_a_box(far_edge * direction - at - nose,
			_traffic.next_ahead(_mover.lane_key(), at) - at)

## **Whether a car has room to stand clear of a junction box, behind the car in front**: `far_side` is from
## its nose to the box's far side, `gap` from its middle to the middle of the car in front (`INF` for none),
## as a queue measures one, and `pace` how fast that one goes. So the road between the two is the gap less a
## car's length, and clear of the box is a car's length and the least gap past its far side.
##
## **A gap is a snapshot**, so the way the car in front still rolls counts as room too, but only once it is
## past the box itself: counted sooner, a car follows it *into* the box. That way is no further than it goes in
## one headway, and **no further than it rolls while it eases to a stand** (`CAR_ZEBRA_APPROACH_BRAKE`): one
## that comes up slowly to the end of a queue stops sooner than a headway of its speed.
static func has_room_past_a_box(far_side: float, gap: float, pace := 0.0) -> bool:
	var room := gap - 2.0 * Tuning.CAR_STRIKE_HALF_LENGTH
	if room >= far_side:
		room += minf(pace * Tuning.CAR_HEADWAY_TIME, pace * pace / (2.0 * CAR_ZEBRA_APPROACH_BRAKE))
	return room >= far_side + Tuning.CAR_GAP_MIN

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
