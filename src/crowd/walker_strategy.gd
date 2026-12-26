class_name WalkerStrategy
extends LaneStrategy
## How a person in the crowd moves on the lanes: the half of a `LaneMover` that only a walker has.
##
## A walker travels the footway, a lane either side of the carriageway or the whole width of a
## precinct, and answers everything it meets in a stride: it steps round a body on its own lane,
## gets out of her way, rounds a corner where it stands, turns round in front of a wall, and queues
## at a checkpoint hut the way she is held there. None of that needs warning or a path, so a walker
## acts on a barrier only when it is the next tile and reads the bodies themselves rather than a
## street's hold. The car's half is `CarStrategy`; what both share is the mover, `LaneMover`.

## What this walker does when the street it is on crosses a region wall at a door — drawn once, in
## `draw_the_door_answer()`, at the moment it is placed. *(Playtest 58: "Held at the hut like her";
## "a small fraction can do that"; "others can turn back".)*
##
## **Drawn at placement rather than at the door**, so a walker's answer cannot change halfway down
## the street it is walking: a person who turns back at the sight of a checkpoint decided that
## before they got there, and one who is rolled again every frame would dither on the pavement.
## Cars have no answer here — a car queues for the boom, which is `Crowd._stop_for_gates()`.
enum DoorAnswer { HELD, PASSES, TURNS_BACK }

## Where a held walker is in its crossing of a door — the player's own four states, *("four states
## walking -> waiting -> inspection -> emerging on the other side (with cooldown to not go back
## again) -> walking")*. Everything but `WALKING` belongs to one particular hut, the one in
## `_door_hold`.
##
## - **WALKING** — on its way, or not crossing a door at all.
## - **WAITING** — stopped on its own lane beside the hut, in its last facing, the way a stopped
##   walker already stands. It shuffles forward as the line in front of it goes in.
## - **INSPECTION** — inside the hut and not drawn, for `WALKER_DOOR_HOLD_SECONDS`.
## - **EMERGING** — back on the far side of the door and walking again, but carrying the cooldown
##   that keeps the same hut from taking it a second time until it has left the hut's area.
enum DoorState { WALKING, WAITING, INSPECTION, EMERGING }

## One stride of a walker, in px (about 35): how far it commits to a new heading for when it turns
## about, as the seconds this takes it at its own pace (`LaneMover._stride_seconds()`). The ground its
## drawing covers in a walking cycle is `WalkerFigure.CYCLE`, which decides nothing.
const STRIDE := PI / 0.09

## How near they have to come to her — at their **closest approach**, not right now — to bother
## getting out of the way. Wider than the lane-to-midline gap on an ordinary two-lane footway (half of
## what lies between its lanes, a tile and twice `CrowdLanes.SIDEWALK_LANE_SPREAD`: 26px where its tiles are
## 36px, 28px where they are 40px), so a walker holding an ordinary lane on an ordinary head-on pass steps
## aside instead of brushing past at close to full intensity the whole way. Short of the whole gap (52px at the
## least), so only the lane she is actually closing on empties and a pavement does not part like the Red Sea in
## front of her. `tests/test_tuning_fairness.gd` holds it between the two.
const CROWD_YIELD_LATERAL := 30.0

## How far ahead that approach is predicted. Long enough to be worth acting on — a walker needs
## 0.36s to clear a lane — and short enough that somebody two seconds away carries on as normal.
const CROWD_YIELD_LEAD := 1.4

## Chance a walker turns a corner rather than carrying straight on, rolled once per
## junction. High enough that the crowd churns, low enough that streets still have flow.
const PEDESTRIAN_TURN_CHANCE := 0.35

## How far a walker has to get from a hut before that hut may take it again, in px. *(Playtest 58,
## on her own release: "it should work that she has a flag 'just spawned' that only resets once she
## leaves the area.")* A walker comes out `WALKER_DOOR_STOP_DISTANCE` (40px) along its own lane and
## some 24px across from the hut's centre line — about 47px away — so anything at or under that
## would clear the moment it was set and buy nothing. Three tiles is comfortably past the whole
## door structure, so a walker turned round by the crowd's own steering just past a door walks on
## instead of being inspected a second time.
const WALKER_DOOR_COOLDOWN_RADIUS := 96.0

## Seconds a held walker spends inside the hut, not drawn — the player's *inspection*. Shorter than
## her own `EventCatalogue.CHECKPOINT_DETAIN_SECONDS` (2s) on purpose and for the reason that number is itself
## short: a walker is not the one being looked for, so the guard has less to do. One second is the
## recommendation rather than a number the player gave, and the relationship is what matters — a
## walker's hold under hers, so a player watching a door sees the crowd cycle through it faster
## than she is ever let through it herself.
const WALKER_DOOR_HOLD_SECONDS := 1.0

## The longest line a door is allowed to grow behind the walker inside it — the player's *"don't
## want a queue that is long"*. Two is the recommendation rather than a number they gave, so a door
## holds three people at the very most: one inside and two waiting. Anybody who first sees the door
## while it is that busy turns back at the last junction instead of joining, so the line is short
## **by construction** and never by a walker giving up once it is standing in one.
const WALKER_DOOR_QUEUE_MAX := 2

## And how much further back each walker behind the first one stands. Comfortably over
## `Crowd.BUMP_RADIUS` (14px, where a crowd contact fires), so a line at a door is people standing near
## each other rather than people standing inside each other — the separation between crowd bodies
## is positional everywhere else in this file, and a queue placed at a spacing smaller than a body
## would be asking a brake to open a gap that is not there.
const WALKER_DOOR_QUEUE_SPACING := 26.0

## How far short of a hut's own ground point the first walker in the line stops, in px. The hut's
## solid body is `GroundShape.point(32.0)` and a walker's own is a 7px point, so 40 is the first
## round number clear of the two of them touching — it stands beside the hut rather than inside its
## footprint, which is what the frame reads as *waiting to be seen* rather than as *stuck on a
## building*. It is also where a walker is put back down on the far side when it comes out, so the
## two sides of a door are symmetric.
const WALKER_DOOR_STOP_DISTANCE := 40.0

## How far ahead a walker begins going round a body, in tiles. Four tiles is 128px or more, a second and
## three quarters at the fastest a walker goes — long enough to read as *going round that* rather
## than as a lane change taken a street early, and comfortably over what the crossing itself costs.
##
## **The floor under it is the crossing time, and `tests/test_tuning_fairness.gd` states it**: the two lanes of
## one footway are a tile and twice `CrowdLanes.SIDEWALK_LANE_SPREAD` apart (52px, or 56 where the street runs up) and a walker
## closes on its lane at `CrowdAgent.STEER_SPEED`, so a walker that starts too late arrives beside
## the body still halfway across — which is a walker clipping a café rather than avoiding one.
const WALKER_BODY_SIDESTEP_TILES := 4

## Of every walker placed, the fraction that walks through a door's hut without stopping — the
## player's *"a small fraction can do that"*, one in eight. Small enough that walking through reads
## as the exception rather than as the rule the hold is an exception to.
const WALKER_DOOR_PASS_FRACTION := 0.125

## And the fraction that turns back at the last junction instead, the way every walker turns away
## from a wall — the player's *"others can turn back"*, one in four. Larger than the pass fraction
## on purpose: a door that only ever collects people is a door with a permanent crowd at it, and
## somebody who decides against the queue and goes another way is the cheapest thing there is to
## read from a block away. Held is whatever is left, so these two must sum to under 1.0 —
## `tests/test_tuning_fairness.gd` says so.
const WALKER_DOOR_TURN_BACK_FRACTION := 0.25

## This walker's own answer at a door, from `DoorAnswer` — see that enum for why it is drawn once
## per placement.
var _door_answer := DoorAnswer.HELD

## Where this walker is in a crossing, from `DoorState`, and the hut it is doing it at. `_door_hold`
## outlives the wait itself: it is what the cooldown is measured from while the walker is
## `EMERGING`, and it is only let go once the walker is clear of the hut's own area.
var _door_state := DoorState.WALKING
var _door_hold: WalkerDoorHold = null
## Seconds left of the inspection inside the hut.
var _inspection_left := 0.0

## The hut this walker has decided against because the line at it was already as long as a line is
## allowed to get, and that door's own segment key — which is what `door_is_shut()` reads, so a
## refusal turns this walker away at the last junction exactly the way a wall does. Both are
## dropped again once that hut is out of sight, since a later approach is a later decision.
## `NO_DOOR` is "no refusal", and is a key no segment can have.
const NO_DOOR := Vector3i(-9999, -9999, -9999)
var _refused_hut: WalkerDoorHold = null
var _refused_door_key := NO_DOOR

## For how many ticks one who stands lays a plan before he takes a whole step again: of no weight, since what sets him going
## ends the plan.
const STANDS_BY_A_PLAN_FOR := 90

## The answer of `_precinct_way_is_shut_cached()` and what it was asked for; dropped when a new
## look-ahead scan starts, since the bodies on the map can change under a walker that stands still.
var _way_shut_known := false
var _way_shut := false
var _way_shut_at := Vector2i.ZERO
var _way_shut_vertical := false
var _way_shut_direction := 0.0

## How long is left on a sidestep taken after being walked into (`step_aside()`); the sidestep
## itself is the mover's `_detour`, the steering offset both kinds share.
var _detour_left := 0.0
## True while `_detour` is a walker going round a solid body rather than a walker getting out of
## her way. **Held rather than timed**: a bump is over in a couple of seconds whatever else happens,
## and a body is over when the walker is past it, which no number of seconds knows. See
## `_step_around_a_body()`.
var _body_detour_held := false
## And the same for somebody *crossing* her path rather than sharing it, who has no sidestep to
## make: whether it is hurrying across or waiting, and how long is left on it.
var _yield_hurry := false
var _yield_left := 0.0

## What this walker does at the curb of a road he comes to: none for a walker whose crowd
## hands no curbs, as one built by hand.
var _at_the_curb: WaitAtTheCurb = null

## **What today puts down in a walker's way**, the map's blocked record as a walker of the crowd
## reads it: closures, soft seals, and the ground the bodies keep it off (`Mover.WALKER_GROUND`): the tiles
## under them and the sidewalk lanes beside them whose line lies in a strip she cannot pass, so that a
## walker does not go where she cannot: it turns round at a parked van as she must rather than passing
## behind it. The ground itself is
## the lane's own question (`_never_a_street_here()`), and a precinct's posts are not in it, since the
## crowd has no body and walks between them (`CityMap.post_tiles()`).
static var _walker_today := Mover.of(Mover.CLOSED | Mover.SOFT_SEALS | Mover.WALKER_GROUND)
## The layers `cannot_go_on()` asks one at a time, each before the next question it stands for.
static var _soft_sealed_today := Mover.of(Mover.SOFT_SEALS)
static var _bodies_today := Mover.of(Mover.WALKER_GROUND)

func _init(mover: LaneMover) -> void:
	super(mover)
	acts_within = 1
	today = _walker_today

# -------------------------------------------------- the mover's questions ---

## Overrides LaneStrategy.ground_shape.
func ground_shape() -> GroundShape:
	return GroundShape.point(7.0)

## Overrides LaneStrategy.lane_offsets_at.
func lane_offsets_at(along_tile: int) -> Array[int]:
	return CrowdLanes.walkable_offsets(_map, _lane.is_vertical(), _lane.corridor_index(), along_tile)

## Overrides LaneStrategy.speed_range.
func speed_range() -> Vector2:
	return Tuning.PEDESTRIAN_SPEED

## A walker is never placed in a carriageway, nor on a lane he cannot go on down (`_lanes_that_go_on()`).
## It matters because a precinct's lanes run the whole width of the corridor, and a lane is chosen
## before the along position that decides whether this stretch is a precinct at all — so the re-roll is
## what keeps the two in step rather than an ordering assumption that would be wrong once in ten. **The
## lane is asked and not only the ground**: a crosswalk past the precinct is no carriageway, and a lane
## down the middle of the street leads off it into one, and so does a middle lane of the precinct's last
## rows to somebody on the way out, who has no room left to step over.
##
## Overrides LaneStrategy.may_be_placed_on.
func may_be_placed_on(tile: Vector2i) -> bool:
	return _map.tile_at(tile) != GameEnums.TileType.ROAD \
			and _lanes_that_go_on(tile.y if _lane.is_vertical() else tile.x).has(_lane.lane_index())

## No roll puts a walker on a crosswalk, where a car may be already. A scene may: whoever it stands there is on his way over
## from his first step, and the cars know of him from then on (`WaitAtTheCurb`).
##
## Overrides LaneStrategy.may_be_rolled_onto.
func may_be_rolled_onto(tile: Vector2i) -> bool:
	return not Tile.is_road(_map.tile_at(tile))

## **The door's carve-out is per walker**, which is the one thing about a held segment that is not a
## fact about the day: a walker whose own answer is `TURNS_BACK` gets no carve-out at all, so a door
## reads to it exactly like a wall and it turns away at the last junction with the machinery that
## already does that — the one thing a walker still turns early for, because turning back at a door
## is a decision about the door rather than about the ground. And a walker that has decided against
## one particular door's queue (`_refuse_the_door`) is the same sentence for one segment rather than
## for all of them.
##
## Overrides LaneStrategy.door_is_shut.
func door_is_shut(key: Vector3i) -> bool:
	return _door_answer == DoorAnswer.TURNS_BACK or key == _refused_door_key

## Hands the walker the curbs, the traffic he looks at there and the ones who are on a road.
##
## Overrides LaneStrategy.use_curbs.
func use_curbs(curbs: CurbPlaces, gap: GapInTheTraffic, people: PeopleOnTheRoad) -> void:
	_at_the_curb = WaitAtTheCurb.new(_mover, curbs, gap, people, WaitAtTheCurb.heeds_the_light(_rng.seed), _rng.seed)

## The clocks on a sidestep and a yield run down. A bump's own sidestep runs out on its clock; one
## taken to get round a body does not, since what ends it is being past the body.
## `_stop_going_round_a_body()` is what ends that one.
##
## **Inside a checkpoint hut** there is no lane to steer to, no junction to turn at and no way ahead
## to look down — but the crowd's field still moves with the player, so a walker held at a door
## she has walked away from still has to be recycled like anybody else. That is the whole of what
## happens to it this frame. See `DoorState`.
##
## Overrides LaneStrategy.begin_frame.
func begin_frame(delta: float) -> bool:
	if _detour_left > 0.0:
		_detour_left = maxf(0.0, _detour_left - delta)
		if _detour_left <= 0.0 and not _body_detour_held:
			_lane.end_the_detour()
	_yield_left = maxf(0.0, _yield_left - delta)
	if _at_the_curb != null:
		_at_the_curb.advance(delta, _detour_left <= 0.0 and not _body_detour_held, _yield_left <= 0.0)
		if _detour_left <= 0.0 and _yield_left <= 0.0 and _at_the_curb.rests():
			return true
	if not _is_inside_a_hut():
		return false
	if _lane.has_left_the_field():
		_lane.be_recycled()
	return true

## **He goes on, or stands, until the edge of his tile or of the corridor or block he is in**, where he looks ahead and may
## turn, or until he would touch a figure that stands on his way.
## His curb goes on being asked on every tick (`begin_frame()`), and his pace with it. None is laid while he makes way for
## somebody or hurries, while he steers to his line, or while a checkpoint's hut is on his mind.
##
## Overrides LaneStrategy.lay_a_plan.
func lay_a_plan(plan: LanePlan, delta: float) -> void:
	if _detour_left > 0.0 or _yield_left > 0.0 or _door_state != DoorState.WALKING or _door_hold != null \
			or _refused_hut != null or _lane.door_ahead() != null or _lane.corridor_crossed() != _lane.junction_index() \
			or _mover.steering_added_to(Vector2.ZERO) != Vector2.ZERO:
		return
	var pace := paced(_mover.speed())
	if pace < 0.0:
		return
	var covered := pace * delta
	var ticks := STANDS_BY_A_PLAN_FOR if covered == 0.0 else _lane.ticks_on_this_ground(covered)
	if ticks > 0:
		ticks = _map.course_keepers().steps_before_a_touch(_mover.position, _mover.heading() * covered, _move.body_radius(), ticks)
	plan.lay(covered, _mover.heading(), ticks)

## Overrides LaneStrategy.is_quiet_for.
func is_quiet_for() -> int:
	return _at_the_curb.is_quiet_for() if _at_the_curb != null else 0

## Overrides LaneStrategy.let_ticks_pass.
func let_ticks_pass(ticks: int) -> void:
	_at_the_curb.let_ticks_pass(ticks)

## The two factors are asked only when they can be anything but one, since every walker's frame and
## every reading of its velocity pays for this: a walker not yielding and not at a door walks at
## its own pace.
##
## Overrides LaneStrategy.paced.
func paced(speed: float) -> float:
	if _at_the_curb != null and _at_the_curb.holds():
		return speed * _at_the_curb.goes()
	return speed * (1.0 if _yield_left <= 0.0 else _yield_factor()) \
			* (1.0 if _door_state == DoorState.WALKING else _hold_factor())

## **A walker held at a checkpoint is travelling at nothing**, which is what makes the stopped pose
## come out right for free: they have no `velocity()` and, once they have reached their place across
## the lane, no steering either, so their heading (`WalkerLook.heading_at()`) is nothing and they stand,
## holding their last facing with both feet down, and their own field stops being stretched forward
## by `Field.scale()`. The stride reads neither: it takes the ground covered (`after_the_step()`).
##
## Overrides LaneStrategy.paced_velocity.
func paced_velocity(moving: Vector2) -> Vector2:
	if _at_the_curb != null and _at_the_curb.holds():
		return moving if _at_the_curb.turns_to_the_road() else moving * _at_the_curb.goes()
	return moving * (1.0 if _yield_left <= 0.0 else _yield_factor()) \
			* (1.0 if _door_state == DoorState.WALKING else _hold_factor())

## Whether this walker stands at a curb (`WaitAtTheCurb`).
func _stands_at_the_curb() -> bool:
	return _at_the_curb != null and _at_the_curb.holds()

## Overrides LaneStrategy.after_the_step.
func after_the_step(covered: Vector2) -> void:
	_consider_turning()
	_mover.advance_the_picture(covered)

## Going round a body is the same kind of question as the look-ahead and is answered off the same
## cache: which tile, which axis, which way. Asked before the look-ahead's own walk, because that one
## returns the moment it finds something.
##
## Overrides LaneStrategy.on_new_scan.
func on_new_scan(here: Vector2i) -> void:
	_way_shut_known = false
	_leave_the_precinct_by_a_sidewalk(here)
	_step_around_a_body(here)

## Overrides LaneStrategy.stride_length.
func stride_length() -> float:
	return STRIDE

## **A walker splits its axis evenly**, deliberately — a pavement has no hierarchy for it to follow
## (a precinct is a *place*, not an axis), and the alternating roll from `Crowd._populate` is what
## stops a morning's crowd landing lopsided by chance. A car picks its axis by weight
## (`CarStrategy.choose_lane()`).
##
## Overrides LaneStrategy.choose_lane.
func choose_lane(roll: float) -> void:
	var vertical := roll < 0.5
	var corridors := _field.corridor_range(vertical)
	var corridor: int
	if _field.weighs_walkers_uniformly():
		corridor = _rng.randi_range(corridors.x, corridors.y)
	else:
		corridor = CrowdLanes.pick_corridor_in_range(_rng, _map, vertical, corridors, false)
	choose_lane_of(vertical, corridor)

## Overrides LaneStrategy.choose_lane_of.
func choose_lane_of(vertical: bool, corridor: int) -> void:
	var along: float = _mover.position.y if vertical else _mover.position.x
	var offsets := CrowdLanes.walkable_offsets(_map, vertical, corridor,
			_map.lattice().cross_streets(vertical).coordinate_at(along))
	var lane := offsets[_rng.randi_range(0, offsets.size() - 1)]
	var direction := 1.0 if _rng.randf() < 0.5 else -1.0
	_lane.start_in_a_lane(vertical, corridor, lane, direction,
			_rng.randf_range(Tuning.PEDESTRIAN_SPEED.x, Tuning.PEDESTRIAN_SPEED.y))

## A walker is pushed toward the outer edge of its own footway, which is what leaves a gap between
## the two lanes of a pavement worth aiming at. See `CrowdLanes.SIDEWALK_LANE_SPREAD`.
##
## Overrides LaneStrategy.lane_centre_here.
func lane_centre_here() -> float:
	return CrowdLanes.walker_lane_centre(_lane.street(), _lane.corridor_index(), _lane.lane_index(),
			CrowdLanes.walkable_offsets(_map, _lane.is_vertical(), _lane.corridor_index(),
			_lane.crossing_street().coordinate_at(_lane.position_along())))

## Overrides LaneStrategy.forget_the_detour.
func forget_the_detour() -> void:
	_detour_left = 0.0
	_yield_left = 0.0
	_body_detour_held = false
	if _at_the_curb != null:
		_at_the_curb.look_at_once()

## A recycled walker is a fresh person walking in from the edge of the box. Resetting its stride
## cannot be wrong the way holding a stale facing would be, and doing it anyway keeps its stride
## deterministic per seed. Whatever door had hold of it is at the other end of the field now, and a
## hut left occupied by somebody who has been recycled out of it never lets anybody else in again; a
## refusal goes with it, since the door it decided against is nowhere near the street it is about to
## be standing on. And it draws a fresh answer, here, before the placement's rolls, for the reason
## `draw_the_door_answer()` gives: the entry point is checked against ground this walker may walk.
##
## Overrides LaneStrategy.is_held_at_a_door.
func is_held_at_a_door() -> bool:
	return _is_inside_a_hut()

## Overrides LaneStrategy.on_recycled.
func on_recycled() -> void:
	_mover.restart_the_picture()
	_let_go_of_the_hut()
	_forget_the_refusal()
	if _at_the_curb != null:
		_at_the_curb.let_go()
	draw_the_door_answer()

## A walker on any lane its footway has at that end, at its ordinary speed; none at an end with no
## footway.
##
## Overrides LaneStrategy.enter_at_an_end.
func enter_at_an_end(along_tile: int) -> bool:
	var offsets := CrowdLanes.walkable_offsets(_map, _lane.is_vertical(), _lane.corridor_index(),
			along_tile)
	if offsets.is_empty():
		return false
	_lane.enter_a_lane(offsets[_rng.randi_range(0, offsets.size() - 1)],
			_rng.randf_range(Tuning.PEDESTRIAN_SPEED.x, Tuning.PEDESTRIAN_SPEED.y))
	return true

# ------------------------------------------------------- checkpoint doors ---
# A walker crossing a region door is held at the hut on its own sidewalk the way she is, in the
# player's own four states — *("four states walking -> waiting -> inspection -> emerging on the
# other side (with cooldown to not go back again) -> walking")*. See `DoorState` for what each one
# is and `Crowd._hold_walkers_at_doors()` for the geometry that feeds them.
#
# **None of this is her detention.** `EventInstance`/`EventManager` hide her, ease the camera onto
# the door, charge her meter and teleport her out past the body's own `detain_distance()`; a walker is
# not the one being looked for and shares only the shape of the wait. What a hut is to the crowd is
# `WalkerDoorHold` — a point, somebody inside, and a line — and nothing here reads a catalogue row.

## Rolls what this walker does at a region door, off its own RNG stream so a seed reproduces a
## day's crowd answer for answer.
##
## **Drawn before the position is, and that ordering is load-bearing.** `_stands_on_a_street()`
## refuses to place anybody on ground they treat as shut, and a walker that turns back at doors
## treats a door's whole segment as shut — so an answer drawn *after* the placement loop can land
## somebody inside a street they will not walk, where they pace between its two ends for the rest of
## the day. That is the exact trap the refusal exists to prevent; a car does not draw at all, since
## the boom is `Crowd._stop_for_gates()`'s business and a car spending a number here would turn
## differently at every junction it has ever turned at correctly.
##
## Overrides LaneStrategy.draw_the_door_answer.
func draw_the_door_answer() -> void:
	_door_answer = door_answer_for(_rng.randf())

## The answer a roll in `[0, 1)` gives at a door: the fractions `WALKER_DOOR_PASS_FRACTION` and
## `WALKER_DOOR_TURN_BACK_FRACTION` cut the roll, and the rest are held. A walker's placement draws
## it from the first roll of its own seed (`draw_the_door_answer()`), so a scene that pins a walker
## through `Crowd.add_recipe_actor()` can ask which seed gives the answer it wants.
static func door_answer_for(roll: float) -> DoorAnswer:
	if roll < WALKER_DOOR_PASS_FRACTION:
		return DoorAnswer.PASSES
	if roll < WALKER_DOOR_PASS_FRACTION + WALKER_DOOR_TURN_BACK_FRACTION:
		return DoorAnswer.TURNS_BACK
	return DoorAnswer.HELD

## One frame of this walker's own crossing. Called by `Crowd._hold_walkers_at_doors()` the moment
## after it has written `door_ahead`/`door_ahead_along`, so a state is always decided on this
## frame's geometry rather than on the previous one's.
##
## Overrides LaneStrategy.advance_the_door_hold.
func advance_the_door_hold(delta: float) -> void:
	match _door_state:
		DoorState.INSPECTION:
			_inspection_left -= delta
			if _inspection_left <= 0.0:
				_emerge_from_the_hut()
		DoorState.EMERGING:
			# The cooldown, and it is a *distance* rather than a clock on purpose: what it has to
			# rule out is this walker being turned round by the crowd's own steering a few pixels
			# past the door and inspected all over again, and how long that takes is not something
			# a number of seconds can know.
			if not _door_hold or _mover.global_position.distance_to(_door_hold.stands_at()) \
					> WALKER_DOOR_COOLDOWN_RADIUS:
				_door_hold = null
				_door_state = DoorState.WALKING
		DoorState.WAITING:
			if _door_hold != _lane.door_ahead():
				# The hut is no longer in front of it: it turned off at the junction, was turned
				# round by a barrier, or was moved. Standing in a queue for a door it is no longer
				# walking to would hold that door's line shut against everybody behind it.
				_let_go_of_the_hut()
			elif _door_hold.admit(_mover):
				_enter_the_hut()
		DoorState.WALKING:
			_consider_the_hut_ahead()

## The walking state's own decision: commit to the hut in front, and stop once this walker has
## reached its own place in the line.
##
## **It joins the line at first sight, seven tiles off**, rather than on arrival at the hut. That
## is where the lookahead sees a shut street too, and it is the only place a walker can still
## decide against a door and turn at a junction — walking up to a full line and then about-facing
## on the sidewalk is not a move a walker has.
func _consider_the_hut_ahead() -> void:
	if _refused_hut and _refused_hut != _lane.door_ahead():
		# Out of sight of the door it turned away from — a fresh approach is a fresh decision.
		_forget_the_refusal()
	if _door_answer != DoorAnswer.HELD or _lane.door_ahead() == null:
		if _door_hold:
			_let_go_of_the_hut()
		return
	if _refused_hut == _lane.door_ahead():
		return
	if _door_hold != _lane.door_ahead():
		_let_go_of_the_hut()
		if _lane.door_ahead().committed() > WALKER_DOOR_QUEUE_MAX:
			_refuse_the_door(_lane.door_ahead())
			return
		_door_hold = _lane.door_ahead()
		_door_hold.join(_mover)
	if _lane.door_ahead_along() <= _door_stop_distance():
		_door_state = DoorState.WAITING

## Decides against a door whose line is already as long as it is allowed to get — the player's
## *"don't want a queue that is long"* — and does it by shutting that door's own **segment** to this
## walker, which is exactly what turning back at a door already means (`_segment_is_shut`).
##
## **Nothing here waits at the hut and then gives up.** The decision is taken where the lookahead
## first sees the door and the turn is the one a wall gets, so the ordinary case is a walker that
## takes the junction rather than one that walks up to a queue and about-faces on the sidewalk.
## Where there is no junction left between it and the door — it is already inside the door's own
## street, because seven tiles is all anybody in the crowd sees a wall from either — it turns round
## where it stands, immediately rather than at the hut, the same move a cul-de-sac gets.
func _refuse_the_door(hold: WalkerDoorHold) -> void:
	_refused_hut = hold
	_refused_door_key = NO_DOOR
	var segment := _map.street_network().segment_containing(_map.world_to_tile(hold.stands_at()))
	if segment:
		_refused_door_key = segment.key()
	# The lookahead is cached per tile and was worked out before this walker decided anything.
	_lane.look_ahead_afresh()

func _forget_the_refusal() -> void:
	_refused_hut = null
	_refused_door_key = NO_DOOR
	_lane.look_ahead_afresh()

## Where this walker stops short of the hut, in px along its own line of travel: beside the hut if
## it is at the front of the line, and one spacing further back for everybody behind it. Recomputed
## every frame rather than fixed on arrival, which is what makes a line *shuffle forward* when the
## walker at the front is let in.
func _door_stop_distance() -> float:
	var place := _door_hold.place_of(_mover) if _door_hold else 0
	return WALKER_DOOR_STOP_DISTANCE \
			+ float(maxi(0, place)) * WALKER_DOOR_QUEUE_SPACING

## Inside, and not drawn. **Standing on the hut's own ground point rather than hidden where it
## stopped**: the hut's solid body keeps her further from that point than a contact can ever fire
## from, so a walker in there cannot be walked into by somebody who cannot see it. It goes on
## making its ordinary noise, the way her own meters keep running while she is inside — the body is
## still there whether or not the player can see it.
func _enter_the_hut() -> void:
	_door_state = DoorState.INSPECTION
	_inspection_left = WALKER_DOOR_HOLD_SECONDS
	_mover.visible = false
	_lane.be_placed_at(_door_hold.stands_at())

## Out again on the far side of the door, back on its own lane, just past the hut's body — the same
## `WALKER_DOOR_STOP_DISTANCE` it waited at on the way in, so the two sides of a door are
## symmetric. It keeps hold of the hut for the cooldown; `EMERGING` above is what lets go.
func _emerge_from_the_hut() -> void:
	_inspection_left = 0.0
	_mover.visible = true
	_door_state = DoorState.EMERGING
	if not _door_hold:
		_door_state = DoorState.WALKING
		return
	_door_hold.release(_mover)
	var door_along: float = _door_hold.stands_at().y if _lane.is_vertical() else _door_hold.stands_at().x
	_lane.be_placed_on_its_lane_at(door_along + WALKER_DOOR_STOP_DISTANCE * _lane.direction())
	# Out from the hut's middle is a jump, so it is drawn from where it comes out rather than
	# interpolated out of the hut; shown again above, so the reset is not the no-op it is on a node
	# hidden in the tree.
	_mover.reset_physics_interpolation()
	# The lookahead is a cached answer about the tile it was standing on, and it is not standing
	# there any more.
	_lane.look_ahead_afresh()
	_lane.clear_the_door_ahead()

## Gives up whatever claim this walker has on a hut and goes back to walking. **Every way a walker
## can stop being where it was goes through here** — recycling at the edge of the field, being
## streamed out, turning away — because a hut left occupied by somebody who no longer exists never
## takes anybody again, and nothing about a walker that has gone would say so.
func _let_go_of_the_hut() -> void:
	if _door_hold:
		_door_hold.release(_mover)
	_door_hold = null
	_door_state = DoorState.WALKING
	_inspection_left = 0.0
	_mover.visible = true

## How fast this walker is going as a fraction of its own pace while a door has hold of it: nothing
## at all inside the hut or standing in its line, and its ordinary speed otherwise.
##
## A factor beside `_yield_factor()` rather than a write to `_speed`, for the reason that one is:
## nothing has to remember what the speed used to be, and a walker asked to stand still for a
## second does not ratchet itself to a standstill it never recovers from.
func _hold_factor() -> float:
	if _door_state == DoorState.INSPECTION:
		return 0.0
	if _door_state == DoorState.WAITING and _lane.door_ahead_along() <= _door_stop_distance():
		return 0.0
	return 1.0

## True while this walker is being held at a door and is not walking anywhere — read by `step()`,
## which has nothing to steer, look ahead for or turn at a junction while it is inside a hut.
func _is_inside_a_hut() -> bool:
	return _door_state == DoorState.INSPECTION

## Somebody she walked into gets out of her way.
##
## **A positional separation alone is undone on the very next frame** by this agent steering back to
## `_lane_centre`, which is where she is standing — so the bump resolves and re-forms for as long as
## she stays there, with a fresh jolt each time. That is being stuck to somebody, and it loses days.
##
## What moves is the agent's own **steering target**, not the player: it aims a lane over for a
## couple of seconds and then comes back. That keeps the invariant intact — separation between
## bodies is positional, never a force — and it is also just what a person does when you walk into
## them.
##
## `away` is in world space; only the component across this agent's own corridor means anything to
## it, and the result is clamped inside the pavement band, because a walker that yields into the
## carriageway is a walker under a car.
##
## Overrides LaneStrategy.step_aside.
func step_aside(away: Vector2, distance: float, seconds: float) -> void:
	var across := away.x if _lane.is_vertical() else away.y
	var along := away.y if _lane.is_vertical() else away.x
	var is_over := _at_the_curb != null and _at_the_curb.is_over() and not _at_the_curb.think_again()
	if absf(across) < absf(along) and _stands_at_the_curb():
		# Somebody who waits for the light does not hurry over the road, and who comes down his own street to the curb finds
		# him gone to a side.
		away = _side_to_step_to(_mover.heading(), away)
		across = away.x if _lane.is_vertical() else away.y
		along = 0.0
	if absf(across) >= absf(along):
		var band := _band_to_step_aside_in()
		_lane.detour_to_within(_lane.lane_centre() + _lane.detour() + signf(across) * distance, band)
		_detour_left = maxf(_detour_left, seconds)
		_mover.end_the_plan()
		if _at_the_curb != null:
			_at_the_curb.look_at_once()
		return

	if is_over:
		# He keeps the pace he found the gap for.
		return
	# **The direction she needs is this walker's own line of travel**, so there is nothing to
	# steer: it is crossing her path rather than sharing it. Measured, nine to eleven of every
	# twelve contacts on a forty-second walk are with somebody **crossing**, which is why this
	# branch exists at all — a sidestep alone leaves the contact count exactly where it found it.
	#
	# What a person does at a corner is hurry across or wait, and which one depends only on
	# whether carrying on takes them further from her line. Both are a speed for a moment; neither
	# touches the lane, the corridor or the path, so a walker that yields is still going exactly
	# where it was going.
	_yield_hurry = signf(along) == signf(_lane.direction())
	_yield_left = maxf(_yield_left, seconds)
	_mover.end_the_plan()

## **Somebody coming at `here`, going `velocity`, finds this walker moved over**: her, from the
## crowd's tick (`Crowd._meet_the_player()`), and an event figure, from this walker's own step
## (`give_way_on_the_step()`), since the crowd gives way to event figures as it does to her (inbox
## #884 in plaid-raven). Nobody steps round somebody standing still, which is what `velocity` zero
## says.
##
## The counterpart to `Crowd._bump()`, and the reason the pair of them is the whole answer: a bump is
## what happens when this fails. See `Tuning.CROWD_YIELD_DISTANCE` for why the crowd's "careful is free"
## half is a *behaviour* rather than a two-pixel line to aim at.
##
## Three things keep it from being a crowd that simply evaporates in front of her (or of a figure):
##
## - **Only people actually in the way.** Ahead of her, within a lane's width of her line, and
##   inside a second of walking. Somebody on the far side of the pavement carries on.
## - **Only a lane, and never into the road.** `step_aside()` clamps to the footway.
## - **Only if she gives them time.** The notice distance is fixed and their steering is not, so a
##   run arrives before they have cleared — which is one more thing running is bad at, and it did
##   not need a new rule to say so.
##
## Overrides LaneStrategy.make_way_for.
func make_way_for(here: Vector2, velocity: Vector2) -> void:
	if velocity == Vector2.ZERO:
		return
	var offset := _mover.global_position - here
	var going := velocity.normalized()
	if offset.dot(going) <= 0.0 or offset.length() > Tuning.CROWD_YIELD_DISTANCE:
		return

	# **Closest approach, not current distance from her line.** The first version asked whether a
	# walker was already within a lane's width of her path, which is the right question for
	# somebody walking the same pavement and a useless one for somebody crossing it: at 60px/s
	# they enter that window a third of a second before the contact, and a probe said nine of
	# every twelve contacts are exactly that walker. Predicting where the two of them will be is
	# the only notice that arrives in time to be acted on.
	var relative := _mover.velocity() - velocity
	var speed_squared := relative.length_squared()
	if speed_squared < 1.0:
		return
	var closest := clampf(-offset.dot(relative) / speed_squared, 0.0, CROWD_YIELD_LEAD)
	if (offset + relative * closest).length() > CROWD_YIELD_LATERAL:
		return

	# She comes along the road he waits at the curb of: he stands clear of her line, not a step further down it.
	if _at_the_curb != null and (absf(going.y) >= absf(going.x)) != _lane.is_vertical() \
			and _at_the_curb.make_room(here.y + velocity.y * closest if _lane.is_vertical() else here.x + velocity.x * closest):
		return
	# Whichever side of her line they are on **now**, so nobody crosses in front of her to get out
	# of the way — and so somebody already most of the way across carries on rather than reversing
	# into her. `step_aside()` reads that as a sidestep or as hurrying-or-waiting
	# depending on which of its own axes the direction lands on.
	var side := Vector2(-going.y, going.x)
	var lateral := offset.dot(side)
	# **Except for somebody already standing on her line**, who has no side to be on. Told to
	# get out of the way sideways, half of them read it as "wait" and stop dead in front of her —
	# which is the one outcome worse than carrying on. Pointed along their own travel instead,
	# they always read it as "hurry", which is the only move that clears her.
	var away := side if lateral >= 0.0 else -side
	if absf(lateral) < Tuning.BUMP_CLEAR_RADIUS:
		away = _mover.heading()
	step_aside(away, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)

## **A walker gives way to an event figure** (inbox #884 in plaid-raven: the crowd yields, and a
## pedestrian does not want to be overrun): to every figure under way, and to a standing one that is
## an object or a vehicle, while a person or an animal standing still may be walked through (inbox #905 in freckled-moose;
## which figures, `SeparationPass`'s class doc). It makes way for each one coming at it as it
## does for her (`make_way_for()`), so it moves over a lane within its own footway before the figure
## arrives; and its proposed step is then moved clear of every figure's body (`SeparationPass.
## clear_of_the_keepers()`), which is the guarantee, since a sidestep is an approach and an approach
## arrives late (the **crowd-traffic** skill). A walker walking into a figure slides round it, the
## same for a standing van as for a moving dog, and a figure walking into a walker pushes him out of
## its way. **Pushed, he keeps going the way he was pushed**, as her bump has him do, a lane over for
## a couple of seconds (`step_aside()`), or his own steering would walk him straight back into the
## figure; pushed along his own line, he steps to a side instead, since being driven down his own
## line separates nobody: the side he is on, unless his footway has no room on it and has more on
## the other (`_side_to_step_to()`). **Pushed toward ground he may not stand on**, squeezed against
## a wall, he cannot go aside: overtaken by a figure, he is moved on along his own line
## (`SeparationPass.clear_along()`) and hurries ahead of it; met head on by a figure under way, he
## walks on and the figure brushes past him, the one overlap this allows; and against a standing
## object or vehicle he is held behind it and waits. The mover's own check runs after
## (`LaneMover._keep_out_of_a_body()`), so he is moved only over ground he may stand on, as her bump
## moves him over nothing solid.
##
## Not startled, unlike her bump: a walker's jolt is noise the baby hears, and an event figure
## walking through the crowd is not a reason for the street to cost her more than it did.
##
## Overrides LaneStrategy.give_way_on_the_step.
func give_way_on_the_step(delta: float) -> void:
	var separation := _map.course_keepers()
	var move := _move
	# Where its step was proposed from, which is where it still stands.
	var at := _mover.position
	var candidates := separation.walker_keepers_near(at)
	if candidates.is_empty():
		return
	var near := false
	for keeper: SeparationPass.Keeper in candidates:
		if keeper.at.distance_squared_to(at) > _FIGURE_NOTICE_SQUARED:
			continue
		near = true
		make_way_for(keeper.at, keeper.step / delta)
	if not near or not separation.touches_one_of(candidates, move):
		return
	var forward := _mover.heading()
	var cleared := separation.clear_of_the_keepers(move, _side_to_step_to(forward, Vector2.ZERO))
	if cleared == move.steps_to():
		return
	var away := (cleared - move.steps_to()).normalized()
	if may_stand_on(_map.world_to_tile(cleared)):
		if absf(away.dot(forward)) > 0.5:
			away = _side_to_step_to(forward, away)
	else:
		# Squeezed against ground it may not stand on — a wall, the kerb of a shut road — it cannot
		# go out to the side. Overtaken by the figure, it is moved on along its own line and hurries
		# ahead of it (`step_aside()` read along its line); met head on by one under way, it keeps
		# walking and the figure brushes past it, since pushing it back down its own street is being
		# swept along in front of the figure for as long as their two lines are one. Against a
		# standing object or vehicle nothing sweeps it along, so it is held behind it and waits
		# (`step_aside()` read back along its line).
		cleared = separation.clear_along(move, forward)
		away = (cleared - move.steps_to()).normalized()
		if away.dot(forward) <= 0.0 and not separation.overlaps_one_standing(move):
			return
	move.step_to(cleared)
	_mover.end_the_plan()
	if away != Vector2.ZERO:
		step_aside(away, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)

## **The side of its own line a walker pushed along that line steps out to**, as a world direction:
## the side `away` leans to (the side it already stands on of the figure), or, with no lean, the
## side with more of its footway beside it; but never one with less than half his lane's tile of footway left
## when the other has more, since a step that the footway's edge stops short is a walker held in
## front of the figure, a step from where it started.
func _side_to_step_to(forward: Vector2, away: Vector2) -> Vector2:
	var side := Vector2(-forward.y, forward.x)
	var band := _band_to_step_aside_in()
	var cross := _lane.position_across()
	var toward_high := (side.x if _lane.is_vertical() else side.y) > 0.0
	var room := (band.y - cross) if toward_high else (cross - band.x)
	var room_other := (cross - band.x) if toward_high else (band.y - cross)
	var lean := away.dot(side)
	if absf(lean) < 0.01:
		return side if room >= room_other else -side
	if lean < 0.0:
		side = -side
		var swapped := room
		room = room_other
		room_other = swapped
	if room < _lane.street().axis().size_of(_lane.lane_index()) * 0.5 and room_other > room:
		return -side
	return side

## The squared distance beyond which a figure is too far to make way for (`make_way_for()` reaches
## `Tuning.CROWD_YIELD_DISTANCE`) and, since no body reaches that far, to touch on this step: most
## figures for most walkers, which then ask nothing more of the pass.
const _FIGURE_NOTICE_SQUARED := SeparationPass.NOTICE_REACH * SeparationPass.NOTICE_REACH

## The band a walker getting out of somebody's way may step out to (`_pavement_band()`). Where a
## precinct ends within a sidestep it is the sidewalk's, since a step out into the middle of the
## paving there would still be going on where the road begins (`_lanes_that_go_on()`).
func _band_to_step_aside_in() -> Vector2:
	return _pavement_band(_lanes_that_go_on(_lane.crossing_street().coordinate_at(_lane.position_along())))

## The stretch of cross-axis coordinate this walker's own pavement covers, as `(low, high)`, where
## `offsets` are the lanes a walker has.
##
## Clamped against the **band**, not against a symmetric distance from the lane centre, because
## the pavement is not symmetric about a lane: the low offsets are one footway and the high ones the
## other, with the carriageway in between. A walker on the kerbside lane that is asked to move
## kerbwards must stop at the kerb — the first version clamped by distance and would happily have
## put somebody 48px into the road to get out of her way, which is a pedestrian under a car.
func _pavement_band(offsets: Array[int]) -> Vector2:
	# A precinct has one footway and it is the whole street, so there is no far side to be on.
	var street := _lane.street()
	var footway := _footway_of(street, offsets, _lane.lane_index())
	# A footway is whole tiles, so it reaches from the low edge of its first to the high edge of its last.
	return Vector2.ONE * street.start_px(_lane.corridor_index()) \
			+ Vector2(street.px_of(footway[0]), street.px_of(footway[footway.size() - 1] + 1))

## How fast this walker is going right now as a fraction of its own pace: hurrying across in front
## of her, waiting for her to pass, or simply walking. See `step_aside()`.
##
## A factor rather than a write to `_speed`, so nothing has to remember what the speed used to be
## — and so a walker that is being asked to yield every frame while she approaches does not ratchet
## itself to a standstill it never recovers from.
func _yield_factor() -> float:
	if _yield_left <= 0.0:
		return 1.0
	return YIELD_HURRY if _yield_hurry else 0.0

## How much faster somebody crossing in front of her walks to get out of the way. Enough to clear
## her line inside the notice distance and not so much that a pavement breaks into a jog.
const YIELD_HURRY := 1.7

## A walker rounds a corner. Rolled once per junction, and the new lane is whichever
## pavement is nearest: someone turning a corner keeps to the side they are already on
## rather than stepping across the carriageway to do it.
func _consider_turning() -> void:
	var crossing := _lane.corridor_crossed()
	if crossing < 0:
		_lane.leave_the_junction()
		return
	if crossing == _lane.junction_index():
		return
	_lane.be_in_junction(crossing)
	if _rng.randf() >= PEDESTRIAN_TURN_CHANCE:
		return

	# A turn is the one move that commits without looking, and that is free only while the only
	# unwalkable thing a street can turn into is a barrier, which `divert` picks up on the next
	# frame. It is not free here: a T-junction on the edge of a calm zone has one arm that is park,
	# and a walker that turns into it is standing on grass before anything notices. So the direction
	# is chosen from the arms that go somewhere, and a junction with no such arm is one this walker
	# carries straight on through.
	#
	# **Ground only, never today's barriers** — see `_no_street_ahead()`. A street sealed further
	# along is a street to walk into as far as the seal, and refusing it here is what left every
	# offshoot of the day's route empty.
	var turning := 1.0 if _rng.randf() < 0.5 else -1.0
	if _no_street_ahead(not _lane.is_vertical(), turning, _lane.lookahead()):
		turning = -turning
		if _no_street_ahead(not _lane.is_vertical(), turning, _lane.lookahead()):
			return

	# The two axes swap roles and the position does not move: what was the distance along
	# the old corridor is, unchanged, the distance across the new one. The lane it steers
	# to is the nearest pavement, so a walker that turns from the middle of a junction cuts
	# the corner instead of stepping back to the kerb first.
	# Which lane of the new pavement it would land on, asked **before** anything is changed, because
	# the answer may be that this arm is not one it can take: a body standing where it would land,
	# with no room left in the junction to cross to the other lane of that footway. Nothing is
	# blocking the street it is already walking, so it carries straight on — an unmade turn is
	# invisible where a walker clipping a café's tables is not.
	var lane := _sidewalk_after_a_turn(not _lane.is_vertical(), crossing, turning)
	if lane < 0:
		return

	var kept := _lane.corridor_index()
	# It is now travelling through the corridor it just came down, so that is the junction
	# it is in — otherwise it would roll a second turn before clearing the first.
	_lane.turn_into(not _lane.is_vertical(), crossing, turning, lane, kept)

## Whether the street `distance` ahead along an axis is one this agent could never travel **at all**
## — off the map, not a street, a precinct to a car — with nothing today has placed in it counted.
##
## **This is what a walker asks of an arm at a junction, and it is the whole of item 4.**
## *(2026-09-19: "they saw that a road section was closed of and never entered it. this shouldn't
## happen. they should still go into the section until they cannot continue. this should also happen
## from inside the path since right now we have offshoots that are clear because nobody attempts to
## go in".)* A walker choosing where to turn weights a street with a barrier somewhere along it
## exactly like an open one, so a side street sealed further down fills as far as its seal and the
## walkers who reach the seal turn round and walk back out. What it still refuses is ground nothing
## can travel: a T-junction on the edge of a calm zone has one arm that is park, and a walker that
## turns into it is standing on grass before anything notices. A car keeps asking the whole of
## `cannot_go_on()` instead, because an arm it cannot get out of is a car parked there for the day.
func _no_street_ahead(vertical: bool, direction: float, distance: float,
		from := Vector2.INF) -> bool:
	return _never_a_street_here(vertical, _lane.tile_ahead(vertical, direction, distance, from))

# ------------------------------------------------- the end of a precinct ---

## The lanes a walker at `along_tile` can go on down for a sidestep's length ahead of it
## (`WALKER_BODY_SIDESTEP_TILES`): the lanes it has here, and in a precinct that ends within that
## length the sidewalks alone, since its middle lanes are the carriageway past its end.
func _lanes_that_go_on(along_tile: int) -> Array[int]:
	var here := lane_offsets_at(along_tile)
	if here.size() == _lane.street().sidewalk_lanes().size():
		return here
	return lane_offsets_at(along_tile + WALKER_BODY_SIDESTEP_TILES * signi(int(_lane.direction())))

## **A walker leaves a precinct by a sidewalk**: a sidestep's length before the paving ends it steps
## over to a lane of a sidewalk and keeps to it, since the lane it walks down the middle of the
## precinct is the road's from there on. Asked once a tile. A walker on any other street has a
## sidewalk's lane already, and nothing is asked of him but that.
##
## It goes to the sidewalk lane nearest where it is heading across the street
## (`_sidewalk_to_leave_by()`): going round a body that has taken it over to the other side, it stays
## there, since the way back would lead over the road. One already on a sidewalk's lane keeps it and
## takes the line that lane has past the end (`CrowdLanes.SIDEWALK_LANE_SPREAD`), and a step aside it is
## making is held to the sidewalk too.
func _leave_the_precinct_by_a_sidewalk(here: Vector2i) -> void:
	var along_tile := here.y if _lane.is_vertical() else here.x
	var street := _lane.street()
	var sidewalks := street.sidewalk_lanes()
	var lane := _lane.lane_index()
	var on_a_sidewalk := sidewalks.has(lane)
	if on_a_sidewalk and lane_offsets_at(along_tile).size() == sidewalks.size():
		return
	if _lanes_that_go_on(along_tile).size() != sidewalks.size():
		return
	var aims := _lane.lane_centre() + _lane.detour()
	if not on_a_sidewalk or _body_detour_held:
		lane = _sidewalk_to_leave_by(along_tile, aims)
	var aside := _lane.detour() != 0.0
	_lane.step_over_to(lane, CrowdLanes.walker_lane_centre(street, _lane.corridor_index(), lane, sidewalks))
	if aside:
		_lane.detour_to_within(aims, _band_to_step_aside_in())

## The sidewalk lane nearest `aims` across the street that is clear further ahead than a sidestep
## begins at (`_step_around_a_body()`'s own measure); the nearest of all where each has a body on it.
## **A lane with a body on it is passed over**: the way round a body at the precinct's very end leads
## down a middle lane, and that lane goes on over the road, with no paving left to step back on.
func _sidewalk_to_leave_by(along_tile: int, aims: float) -> int:
	var street := _lane.street()
	var corridor := _lane.corridor_index()
	var nearest := CrowdLanes.nearest_sidewalk(street, corridor, aims)
	if not _map.has_solid_bodies():
		return nearest
	var best := -1
	var best_distance := INF
	for lane in street.sidewalk_lanes():
		var distance := absf(CrowdLanes.lane_centre(street, corridor, lane) - aims)
		if distance < best_distance and _open_tiles_ahead(street.start_of(corridor) + lane, along_tile,
				_lane.is_vertical(), _lane.direction()) > WALKER_BODY_SIDESTEP_TILES:
			best = lane
			best_distance = distance
	return best if best >= 0 else nearest

# ----------------------------------------------------- going round a body ---
# A café's tables, a construction band, a parked van, a stall, a skip: a stationary solid body
# standing on one lane of a street. *("yes every solid body should do that -- not necessarily force
# a turn around but at least avoid the solid".)* `CityMap.obstructed_tiles` is the record of where
# they are; this is what a walker does about one.
#
# **The walker's answer is a sidestep and not a turn.** It has two lanes of footway, so it steers
# into the other one for as long as the body is ahead of or beside it and steers back after — the
# same detour a bump gives it, aimed at a lane rather than away from a person. Only when every lane
# of its own footway is taken at one point along the street is the way actually shut (in a precinct,
# when no lane runs through the rows ahead), and that is `_footway_is_shut()`, read through
# `cannot_go_on()` so the turn at the last junction is the one a seal already produces.

## Whether the footway `tile` belongs to is shut to this walker. On an ordinary street that is every
## lane of the pavement being taken by a solid body at that point along the street. `vertical` is the
## axis being travelled, so the tile's *other* coordinate is the one across the street.
##
## **A precinct's footway is its whole width, and it is shut when no way through is left.** It has
## no carriageway, so "my own footway" is the street; one stall is stepped round across the six
## lanes (`_step_around_a_body`) and leaves it open. What shuts it is what leaves this walker no way
## past, whether one body across all six lanes or several in neighbouring rows that no lane runs
## through: see `_precinct_way_is_shut`. It then turns round in front of it as on any other street
## instead of slowing to a stop at the body with the walkers behind it queueing.
func _footway_is_shut(vertical: bool, tile: Vector2i) -> bool:
	# The cheap half first: a walker's own tile is nearly always clear, and this runs per probe.
	if _map.passable(tile, _bodies_today):
		return false
	var across := tile.x if vertical else tile.y
	var street := _map.lattice().streets(vertical)
	var offset := street.offset_at(across)
	if offset < 0:
		return false
	var along_tile := tile.y if vertical else tile.x
	var corridor := street.index_at(across)
	var offsets := CrowdLanes.walkable_offsets(_map, vertical, corridor, along_tile)
	# On an ordinary street the carriageway is not a footway; in a precinct it is paving like the
	# rest.
	if not offsets.has(offset):
		return false
	if offsets.size() != street.sidewalk_lanes().size() and vertical == _lane.is_vertical() \
			and corridor == _lane.corridor_index():
		return _precinct_way_is_shut_cached(vertical, corridor)
	var base := street.start_of(corridor)
	for lane_offset in _footway_of(street, offsets, offset):
		var lane_tile := Vector2i(base + lane_offset, along_tile) if vertical \
				else Vector2i(along_tile, base + lane_offset)
		if _walker_lane_is_open(lane_tile):
			return false
	return true

## `_precinct_way_is_shut()` worked out once per look-ahead scan: the answer reads only the walker's
## own tile, heading and the map, so every blocked tile the scan probes shares it.
func _precinct_way_is_shut_cached(vertical: bool, corridor: int) -> bool:
	var here := _map.world_to_tile(_mover.position)
	if _way_shut_known and here == _way_shut_at and vertical == _way_shut_vertical \
			and _lane.direction() == _way_shut_direction:
		return _way_shut
	_way_shut_known = true
	_way_shut_at = here
	_way_shut_vertical = vertical
	_way_shut_direction = _lane.direction()
	_way_shut = _precinct_way_is_shut(vertical, corridor)
	return _way_shut

## Whether a walker in a precinct has no way past what stands in the next `_body_scan_tiles()` rows
## ahead of it. A precinct's lanes are every tile across, a row is one tile along the street, and a lane
## tile is open by `_walker_lane_is_open` (bodies, closed ground and soft seals are not).
##
## The lanes it can be in are walked forward a row at a time: the ones it holds that are open in the
## next row, then spread sideways through open lanes there. A lane is carried straight ahead and
## never diagonally, since a step between two blocked corners is not a gap a body fits through. When
## no lane is carried the way is shut; a row with no blocked lane in it past the first body, or
## ground that is no longer a precinct, is a way out. Run only for a probe on a blocked tile, so it
## costs nothing in a clear street.
func _precinct_way_is_shut(vertical: bool, corridor: int) -> bool:
	var step := signi(int(_lane.direction()))
	var row0 := _map.world_to_tile(_mover.position)
	var from_row := row0.y if vertical else row0.x
	var cross_tile := row0.x if vertical else row0.y
	var street := _map.lattice().streets(vertical)
	var base := street.start_of(corridor)
	var lane := cross_tile - base
	if lane < 0 or lane >= street.width():
		lane = _lane.lane_index()
	var reach: Array[bool] = []
	reach.resize(street.width())
	reach.fill(false)
	if not _precinct_lane_open(vertical, base, from_row, lane):
		return false
	reach[lane] = true
	reach = _spread_through_open_lanes(vertical, base, from_row, reach)
	var met_a_body := false
	for i in range(1, _body_scan_tiles() + 1):
		var row := from_row + step * i
		if CrowdLanes.walkable_offsets(_map, vertical, corridor, row).size() \
				== street.sidewalk_lanes().size():
			return false
		var carried: Array[bool] = []
		carried.resize(reach.size())
		var any_carried := false
		var any_blocked := false
		for l in reach.size():
			var open := _precinct_lane_open(vertical, base, row, l)
			any_blocked = any_blocked or not open
			carried[l] = reach[l] and open
			any_carried = any_carried or carried[l]
		if not any_blocked and met_a_body:
			return false
		met_a_body = met_a_body or any_blocked
		if not any_carried:
			return true
		reach = _spread_through_open_lanes(vertical, base, row, carried)
	return false

func _precinct_lane_open(vertical: bool, base: int, row: int, lane: int) -> bool:
	return _walker_lane_is_open(Vector2i(base + lane, row) if vertical \
			else Vector2i(row, base + lane))

## `reach` grown sideways in one row through the open lanes next to a lane it already holds.
func _spread_through_open_lanes(vertical: bool, base: int, row: int,
		reach: Array[bool]) -> Array[bool]:
	var grown := reach.duplicate()
	for l in range(1, grown.size()):
		if grown[l - 1] and _precinct_lane_open(vertical, base, row, l):
			grown[l] = true
	for l in range(grown.size() - 2, -1, -1):
		if grown[l + 1] and _precinct_lane_open(vertical, base, row, l):
			grown[l] = true
	return grown

## The lanes of one footway: the pair `offset` belongs to on an ordinary street, and the whole
## width of a precinct, which has one footway and it is the street.
static func _footway_of(street: StreetSection, offsets: Array[int], offset: int) -> Array[int]:
	if offsets.size() != street.sidewalk_lanes().size():
		return offsets
	if offset < street.road_start():
		return offsets.slice(0, street.road_start())
	return offsets.slice(street.road_start())

## Whether one lane tile is somewhere a walker may actually be: street ground in the city that
## nothing today has put down on — no closure, soft seal or body (`CityMap.passable()`, as
## `_walker_today`). Deliberately **not** `cannot_go_on`, which asks this one's own caller and
## would come back round; the segment's own state is already decided by the time anything here runs.
func _walker_lane_is_open(tile: Vector2i) -> bool:
	return _map.passable(tile, _walker_today) and _map.in_bounds(tile) and _map.is_street(tile)

## How far a lane scan looks, in tiles: far enough past the distance a sidestep begins at that the
## lane chosen is the one with more road in it rather than the one that happens to be clear for a
## tile longer.
func _body_scan_tiles() -> int:
	return WALKER_BODY_SIDESTEP_TILES + _lane.lookahead_tiles()

## Steers this walker into whichever lane of its own footway has the most open road in front of it,
## so it goes round a body standing on its own lane and comes back to that lane afterwards.
##
## Worked out **once per tile**, off `_look_ahead`'s own cache, for the reason that one is cached:
## it is a question about the tile an agent is standing on, its axis and its direction, and the bodies
## standing on the map, and a walker crosses a tile in about twenty frames.
##
## It writes `_detour` — the steering target `step_aside()` already owns — rather than adding a
## second offset, so the clamp that keeps a yielding walker out of the carriageway keeps this one
## out of it too. While a body is ahead this wins over a bump's own sidestep, which is the right way
## round: getting out of *her* way into a café is not getting out of the way.
##
## **The lane it is measured from is `_lane`, never the tile it is standing on**, and that is the
## whole of what keeps it from dithering: a detour has already carried this walker off its own lane,
## so a scan taken from where it stands finds the clear lane it just moved into, lets go, and steers
## it straight back into the body. `_lane` is where the walker *belongs*, the detour is how far off
## it currently is, and a decision stated over the first is stable while the second is being acted
## on. Ties go to `_lane` for the same reason — that is what makes "and steps back after" happen at
## all rather than leaving a walker one lane over for the rest of the street.
func _step_around_a_body(here: Vector2i) -> void:
	if _at_the_curb != null and _at_the_curb.keeps_his_line():
		return
	if not _map.has_solid_bodies():
		_stop_going_round_a_body()
		return
	var along_tile := here.y if _lane.is_vertical() else here.x
	var offsets := lane_offsets_at(along_tile)
	var street := _lane.street()
	var lane := _lane.lane_index()
	var base := street.start_of(_lane.corridor_index())
	var best := lane
	var best_clear := _open_tiles_ahead(base + lane, along_tile, _lane.is_vertical(), _lane.direction())
	if best_clear > WALKER_BODY_SIDESTEP_TILES:
		_stop_going_round_a_body()
		return
	for lane_offset in _footway_of(street, offsets, lane):
		if lane_offset == lane:
			continue
		var clear := _open_tiles_ahead(base + lane_offset, along_tile, _lane.is_vertical(), _lane.direction())
		if clear > best_clear:
			best = lane_offset
			best_clear = clear
	if best == lane:
		# Nothing on this footway is better than the lane it is already in. Where that is because
		# every lane is taken at one point, or in a precinct no lane runs through the rows ahead,
		# `_footway_is_shut` has already told `_look_ahead` and `divert` turns this walker; there is
		# no lane left to steer to.
		_stop_going_round_a_body()
		return
	var band := _pavement_band(offsets)
	var target := CrowdLanes.walker_lane_centre(street, _lane.corridor_index(), best, offsets)
	_lane.detour_to_within(target, band)
	_body_detour_held = true

## How much of its own lane a walker needs in front of it to turn into an arm at all, in tiles: the
## room `WALKER_BODY_SIDESTEP_TILES`'s own floor says a sidestep costs, rounded up to a tile
## and given one more. A walker rounding a corner lands wherever its old along coordinate left it,
## which can be a few pixels from the next street's first tile, so this is the one case where the
## sidestep has no runway at all and the answer has to be not to turn here.
const BODY_TURN_CLEARANCE_TILES := 3

## Which lane of the new footway a walker rounding a corner takes: the pavement it is already on,
## and whichever of that pavement's two lanes has the more road in front of it. `-1` means this arm
## is one this walker cannot take at all, because the lane it would land on is taken within
## `BODY_TURN_CLEARANCE_TILES` — a voluntary turn is then simply not made, and a turn forced by a
## blockage falls back to the pavement it is nearest.
##
## **Which lane it lands in has to be chosen here rather than sidestepped into afterwards**, and the
## reason is arithmetic rather than taste: a turn happens inside a junction, so the first tile of the
## new street can be a few pixels away, while crossing to the other lane of a footway takes a good
## half second — a walker that turns onto the lane a café is standing on has no room left to get off
## it. Read off `_open_tiles_ahead`, the same measure the sidestep uses, so the two cannot disagree
## about which lane is the clear one. The axis, corridor and direction must already be the new ones.
## `vertical`, `corridor` and `direction` are the ones the walker will have **after** the turn, and
## are passed rather than read off the fields because the answer decides whether the turn happens at
## all. The position does not move in a turn, so the new cross and along coordinates are this
## agent's own `position` read the other way round.
func _sidewalk_after_a_turn(vertical: bool, corridor: int, direction: float) -> int:
	var cross := _mover.position.x if vertical else _mover.position.y
	var along := _mover.position.y if vertical else _mover.position.x
	var street := _map.lattice().streets(vertical)
	var lane := CrowdLanes.nearest_sidewalk(street, corridor, cross)
	if not _map.has_solid_bodies():
		return lane
	var along_tile := _map.lattice().cross_streets(vertical).coordinate_at(along)
	var offsets := CrowdLanes.walkable_offsets(_map, vertical, corridor, along_tile)
	if not offsets.has(lane):
		return lane
	var base := street.start_of(corridor)
	var best := lane
	var best_clear := _open_tiles_ahead(base + lane, along_tile, vertical, direction)
	if best_clear > WALKER_BODY_SIDESTEP_TILES:
		return lane
	if best_clear < BODY_TURN_CLEARANCE_TILES:
		return -1
	for lane_offset in _footway_of(street, offsets, lane):
		var clear := _open_tiles_ahead(base + lane_offset, along_tile, vertical, direction)
		if clear > best_clear:
			best = lane_offset
			best_clear = clear
	return best

## How many tiles of one lane are open to a walker from `from_along` forward, counting the walker's
## own along position as the first — `0` when it is standing on a body, `_body_scan_tiles() + 1` when
## the lane is clear as far as this looks. Capped rather than run to the end of the street: the
## answer is only ever compared with another lane's and with the distance a sidestep begins at.
func _open_tiles_ahead(cross_tile: int, from_along: int, vertical: bool, direction: float) -> int:
	var step := signi(int(direction))
	var scanned := _body_scan_tiles()
	var along := Vector2i(0, step) if vertical else Vector2i(step, 0)
	var first := Vector2i(cross_tile, from_along) if vertical else Vector2i(from_along, cross_tile)
	# What `ClearGround` answers clear for a walker is a lane that is open; the first it does not is asked in full.
	for i in range(_lane.clear_tiles(first - along, along, scanned + 1), scanned + 1):
		var at_along := from_along + step * i
		var tile := Vector2i(cross_tile, at_along) if vertical else Vector2i(at_along, cross_tile)
		if not _walker_lane_is_open(tile):
			return i
	return scanned + 1

## Lets go of a sidestep taken to get round a body, immediately rather than on the timer a bump's
## own sidestep decays over: what ends this one is being past the body, which no number of seconds
## knows.
func _stop_going_round_a_body() -> void:
	if not _body_detour_held:
		return
	_body_detour_held = false
	_lane.end_the_detour()
	_detour_left = 0.0

## Whether the agent is far enough into a junction to turn without landing on the wrong surface.
##
## A turn makes the *along* coordinate the new *across* one, and the new across coordinate is
## the lane the agent then has to steer away from. So a walker turns while it is on one of the
## junction's pavement bands and ends the turn a few pixels from a lane it is allowed to be in
## rather than two tiles from one. Every walker crosses both bands on its way through a junction, so
## waiting costs at most a tile. **Walkers only now** — a car's turn is a planned arc that lands on
## its exit lane exactly, so where it may start from is the arc's own geometry rather than a band.
func _can_turn_here() -> bool:
	var crossing := _lane.crossing_street()
	var offset := crossing.offset_at(crossing.coordinate_at(_lane.position_along()))
	if offset < 0:
		return false
	return not crossing.is_road(offset)

## Whether this walker's own centre may be on a tile: the per-lane answer rather than
## `cannot_go_on()`, because a walker's `cannot_go_on()` is about a whole footway being taken and
## this is about a body under its feet. A car's is its whole predicate (`CarStrategy`).
##
## **A shut segment is added here rather than left to the turn.** For a walker that is a door it has
## decided to turn back from and nothing else, since a held street is a car's warning rather than a
## walker's — but a walker committed to the heading it has just turned into (`_turn_round()`)
## cannot turn again for a stride, and the one thing that must not buy is a person standing in a
## doorway it refused. What keeps a walker out of a hard seal or a region wall is the first half:
## their bodies are in `CityMap.obstructed_tiles` like any other body.
##
## Overrides LaneStrategy.may_stand_on.
func may_stand_on(tile: Vector2i) -> bool:
	return _walker_lane_is_open(tile) and not _lane.street_is_shut_at(tile)

## Whether a *tile* is somewhere this walker may be. The predicate under the look-ahead, so "the way
## is shut" means one thing however it is asked.
##
## **It is two questions stacked and the order is the useful part.** `_never_a_street_here()` is the
## city — the lattice and the map's edge — and is true of a tile on every day of the run; everything
## after it is what *today* has placed on ground this walker could otherwise travel. The two are
## asked together here and separately where a walker picks an arm at a junction, which is the one
## place the difference matters. See `_no_street_ahead()`.
##
## Overrides LaneStrategy.cannot_go_on.
func cannot_go_on(vertical: bool, tile: Vector2i) -> bool:
	if _never_a_street_here(vertical, tile):
		return true
	if not _map.passable(tile, _closed_today):
		return true
	# A street held for today has a hard seal, a region wall or a closure's barriers standing across
	# the whole of it somewhere along its length. **That is a car's warning and not a walker's** —
	# see `_segment_is_shut`: a walker walks up to the body itself, which the obstruction record
	# below knows exactly where to find, so the only segment shut to it is a door it turns back at.
	if _lane.street_is_shut_at(tile):
		return true
	# A soft seal takes both pavements and leaves the carriageway to the cars.
	if not _map.passable(tile, _soft_sealed_today):
		return true
	# A stationary solid body standing in the street — a café, a construction band, a parked van.
	# **A walker has the other lane of its own footway** and goes round (`_step_around_a_body`), so
	# the way is only really shut to it once *every* lane of that footway is taken at the same point
	# along the street; the other footway and the carriageway stay open. A precinct is one footway
	# six lanes wide, shut when no lane runs through the rows ahead (`_precinct_way_is_shut`).
	return _footway_is_shut(vertical, tile)

## Overrides LaneStrategy.clear_ground_kind.
func clear_ground_kind(_vertical: bool) -> int:
	return ClearGround.WALKER

## Whether a tile is ground a walker could never travel, whatever today has or has not placed on
## it: off the map, or not a street at all. **Out of bounds is blocked** for every walker: only cars
## leave by the spine's tunnel and bridge, playtest 16, finding 3, *"only cars should be able to"*.
func _never_a_street_here(_vertical: bool, tile: Vector2i) -> bool:
	if not _map.in_bounds(tile):
		return true
	return not _map.is_street(tile)

## A walker meets the thing it cannot pass with the barrier one tile away, and turns where it
## stands: a person changes direction in a stride, has no lane to be on the correct side of and no
## length to swing round, so there is nothing for a path to be continuous about. A walker in a
## junction turns the corner it has arrived at and a walker in the street about-faces in front of
## the thing it cannot pass. Turning here rather than only in `_consider_turning` is also what
## empties the street that is shut, which reads from a block away — further than the barrier
## itself does.
##
## Overrides LaneStrategy.divert.
func divert(_delta: float) -> void:
	var crossing := CrowdLanes.corridor_at(_lane.crossing_street(), _lane.position_along())
	if crossing < 0:
		# In the street with the thing in the very next tile and no junction to turn at: a
		# cul-de-sac's plug, a seal standing across the road, a café taking the whole footway. It
		# turns round in front of it, which is the whole of what a walker does about a barrier.
		_lane.turn_round_where_it_stands()
		return
	if not _can_turn_here():
		# Inside a junction on the carriageway strip, the wrong band to turn from, which normally
		# costs a tile of waiting. It costs everything when the wall is the next tile: a walker
		# leaving a junction straight into a cul-de-sac's plug has no tile left to wait for the
		# right band in, so it turns round instead.
		if _lane.blocked_in() <= 1:
			_lane.turn_round_where_it_stands()
		return

	var turning := _pick_an_arm(crossing, 1.0 if _rng.randf() < 0.5 else -1.0)
	if turning == 0.0:
		_lane.turn_round_where_it_stands()   # boxed in on three sides; go back the way it came
		return

	# A walker's landing lane, asked before anything moves for the reason `_consider_turning` asks
	# it there. **A refusal is only advice here**: this turn is being made because the way ahead is
	# shut, so there has to be a turn — it falls back to the pavement it is nearest, which is where
	# it would have landed anyway.
	var sidewalk := _sidewalk_after_a_turn(not _lane.is_vertical(), crossing, turning)
	var kept := _lane.corridor_index()
	_lane.turn_into(not _lane.is_vertical(), crossing, turning, sidewalk, kept)

## Which way to turn out of `crossing`, trying `first` before the other one, or `0.0` for neither.
## A walker asks only whether the arm is street at all, because it can walk in, meet whatever is
## down there and turn round (`_no_street_ahead()`), and it asks from where it stands.
func _pick_an_arm(crossing: int, first: float) -> float:
	for turning: float in [first, -first]:
		if not _no_street_ahead(not _lane.is_vertical(), turning, _lane.lookahead()):
			return turning
	return 0.0
