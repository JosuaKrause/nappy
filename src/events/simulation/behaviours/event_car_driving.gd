class_name EventCarDriving
extends EventBehaviour
## **A car that drives** (`EventDef.drives()`): a body that moves and never into her, standing for
## her, giving way where the crowd's cars do, and a strike ahead of its nose while it drives. See
## `VehicleSpec` for why the body and the strike are separate things.
##
## **It is the check on its event's step** (`EventInstance.step()`, which proposes, checks, then
## commits every mover's step, `MoveProposal`, the event's move it is handed): `note_the_pose()` as
## the step is proposed, the event's ordinary tick, then `check()` on the pose the tick proposes,
## which takes back whatever part of it would have brought the body into her or her pram — the step
## along its route, the chase, the departure and a turn onto a new heading alike — so the car stands
## where it was, facing the way it faced, until she moves. It stops rather than pushes: a car that
## shoved her could shove her into a wall, which is the pin the mobile exemption from solidity
## exists to prevent. **What the tick
## decided on the pose it would have ended on goes with it**: the end of its route, reached or cut
## short (`EventRouteWalk`), is acted on — parking, leaving — only once that pose is committed
## (`EventInstance._end_its_route()`, which keeps it while a car's step is open, and which `check()`
## drops with a pose it takes back), so a last step taken back never parks it short of its kerb.
##
## **It is handed what never changes under it** as its event is set up: the figure it moves
## (`EventInstance.Figure`), where she is, its row (its body's shape, its speed, whether it parks
## where it arrives, paces or pursues), the map it drives on, its route walk, the vehicle's
## investigation and the event's move. What changes it asks its figure; the lights it stops at are
## handed it too, the ones its event is set up with (`EventSurroundings.lights()`).
##
## **Positional, never a force**, the crowd's own rule for bodies (the **crowd-traffic** skill): the
## pose the step would end on is checked, rather than a brake asked to want something, because a
## brake arrives a frame late and a car a frame late is inside her.
##
## **A pose that leaves her no nearer is always allowed**, so a car she walked up against drives on
## along its flank or away from her rather than wedging for good: only a pose both nearer than
## `DRIVEN_CLEARANCE` and nearer than it already was is refused — the same "an agent already
## standing where it may not be is left alone" the crowd's own guard keeps.
##
## **Driving its nose into her on the carriageway is the strike, not a stop.** The step is still
## taken back — the body never goes into her — but a car that was driving its route does not stand
## for her then: it is still driving, and with her inside the strike area (`_in_front()`, which
## reaches `PATROL_STRIKE_LEAD` past the touch for exactly this) `strikes()` ends the day.
## What it stands for is the rest — a flank or a corner turned into her, a pram poking over the
## kerb, a car leaving.
##
## **No strike without its full warning, unless she steps into a moving car's path.** Three more
## refusals keep every other way of putting her in front of it out:
##
## - **A turn that newly puts her in front of it** within its warning's reach is refused, and the car
##   stands instead: a pacing car reversing at the end of its beat would otherwise turn a woman
##   standing behind a car driving away from her into one standing in front of it, struck with none
##   of the warning she is owed (minty-hedgehog).
## - **A car that has stood drives on only once she is out of its way**: on its route it goes on
##   standing while its way touches her within its warning, or she walks into it (`WayPastHer.may_set_off()`), so it never
##   pulls away into her; one that
##   stood for its men goes on standing while she is in its lane within the radius it stopped for
##   her at, which can reach past its warning (`stand_for_her()`).
## - **It gives way where the crowd's cars do** (`_room_to_its_line()`): for her at a crosswalk its way goes over, by the
##   crowd's own answer (`WayPastHer`), and at a red light. A step past that line is
##   refused and the car stands, so the zebra stays the safe way over and the light the main road's
##   contract.
##
## **The give-way is the crowd's cars' own** (`GiveWay`, the world's street rules, and `WayPastHer`): the junction
## box, the red light and what she means to its way are asked of them, and what is
## the event car's alone stays here, the refusal of a step past the line.
##
## **It goes past somebody at the curb as the crowd's cars do** (`EventCarBerth`), one at its real size: over toward the
## middle by what leaves her clear (`LaneBerth.beside()`), and at the crowd's crawl where she could step into
## its side (`WayPastHer.of()`), so it never stands there for as long as she does.
##
## **It saves nothing across a stream-out**: whether it stands is decided again every step, and a
## car comes into the world standing, streamed back in as when it is first made.

## How far past the touch a patrol car's strike reaches ahead of its nose, in seconds of its own
## travel (`EventDef.drives()`): a tenth of a second, 7px at the patrol's 74px/s. The strike has to
## reach past the point where the car's body would first touch her, because the car never moves its
## body into her — a step that would is refused — and a strike stated over the touch alone could
## then never fire: a lethal reach a body stops her short of, which `EventDef.validate()` refuses for
## a standing thing for the same reason. Seconds rather than pixels so a frame's step at any speed
## the car drives at, down to ten frames a second, lands inside it.
const PATROL_STRIKE_LEAD := 0.1

## How near the car's body may be moved to her and her pram, in px. Above zero so the car stops a
## hair short of the contact her own collision already rests at rather than on it.
const DRIVEN_CLEARANCE := 0.5

## How long before its turn a long vehicle is to be on its lane's line again, in px: more than it takes to steer back from as
## far over as it may be (`LaneBerth.beside()`).
const BACK_ON_ITS_LINE_WITHIN := 72.0

## How far short of her a long vehicle's nose stands while another comes the other way, in px: as far as it takes to steer over for her.
const STEERS_OVER_WITHIN := 170.0
## And how far beyond her one stands that lets another go by her over the middle: that one's length and the way back into its lane.
const LETS_ANOTHER_BACK_WITHIN := 280.0
## From how far off it does either, in px: far enough that neither is over the middle, or in the road, before it knows of the other.
const KNOWS_OF_ANOTHER_WITHIN := 1600.0

## Whether the car is standing: its last step's movement was taken back — it would have put the
## body into her, turned her into its path, or crossed a stop line it gives way at — or, on its
## route, she is still in its lane within its warning. **A car is made standing**, so it drives
## off only once she is out of its way: created just out of sight on a north-south street, the fire
## engine is nearer her than its warning reaches, and driving from its first frame it struck her
## inside the time it takes to walk off the road. A standing car is not driving, so it neither
## warns nor strikes.
var _standing := true

## The heading and what was known of her when the step was proposed, to check the proposal against
## and to put back if it is refused; the pose itself is the step's (`MoveProposal.stands_at()`).
var _heading_was := Vector2.ZERO
var _travelled := 0.0
var _gait_phase := 0.0
var _was := INF
var _line := INF
## What she means to it on its way, and where it was asked (`_asks_its_way()`).
var _past_her := WayPastHer.new()
var _asked_at := Vector2.ZERO
var _left := INF
var _warning := 0.0
var _known := false
## When it could touch her (`VehicleTouch`), of its row's ground; null for a row with none.
var _touch: VehicleTouch
## How it goes past her at the curb; null for one whose picture is not at its real size yet.
var _berth: EventCarBerth = null
## Whether it turns as a long vehicle does (`LongTurn`).
var _is_long := false
## What it knows of the crowd's cars, for one that keeps behind them and takes a junction whole (`RoadShare`): the long
## one. Null for one that keeps its course among them.
var _share: RoadShare = null
## Its number among the event's long cars (`RoadShare.joins()`).
var _is_the := 0
## How far it may go before it is in one of them.
var _room_behind_a_car := INF
## How far it may go before it stands short of her for another long one (`_lets_another_by_first()`).
var _stands_before_her_at := INF
## How far it may go before it stands for another long one, there or beyond her (`_room_for_another()`).
var _stands_for_another_at := INF
## Whether it is to go over the middle for her.
var _goes_over := false
## The junction it comes to is another long one's (`RoadShare.is_free_for()`), so it waits at the line.
var _is_the_box_anothers := false
var _ahead_before := false
var _was_leaving := false
## How far past the touch, in px, a car that stood for its men goes on standing while she is in its
## lane ahead (`stand_for_her()`); zero for every other car, and again once it drives.
var _stands_for_her_within := 0.0

## Its row: its body's ground shape and whether it pursues.
var _row: EventDef
## The map it drives on: the street lattice its give-way is laid on, the zebras, the carriageway.
var _map: WorldMap
## How it travels (`RouteSpec`): how fast it drives, whether it stops where it arrives or paces a
## beat, and whether it moves at all.
var _course: RouteSpec
## Its route walk (`EventRouteWalk`), which says how long its route is; null for a row that does
## not move.
var _route: EventRouteWalk
## The vehicle's investigation (`EventInvestigation`), which stops it for her; null for a car that
## does not investigate.
var _investigation: EventInvestigation
## Its event's move this tick (`MoveProposal`): the pose the step began at, and the one the tick
## proposes, which `check()` takes back where it refuses it.
var _move: MoveProposal
## The lights it stops at (`TrafficSignals`), the crowd's own; null where there are none, in a rig
## with no city, which then has no red light to stop at.
var _lights: TrafficSignals

## Handed, as its event is set up, the figure it moves, where she is, its row, how it travels, the
## map, its route walk (or none), the vehicle's investigation (or none), its event's move and the
## lights it stops at (or none).
func _init(figure: EventInstance.Figure, where: WhereSheIs, row: EventDef, course: RouteSpec,
		map: WorldMap, route: EventRouteWalk, investigation: EventInvestigation, move: MoveProposal,
		lights: TrafficSignals) -> void:
	_steps_each_tick = false
	_figure = figure
	_where = where
	_row = row
	_course = course
	_map = map
	_route = route
	_investigation = investigation
	_move = move
	_lights = lights
	_touch = VehicleTouch.new(row.vehicle_ground()) if row.vehicle_ground() != null else null
	if row.drives_at_its_real_size() and route != null:
		_berth = EventCarBerth.new()
		route.keep_over_by(_berth)
		if map.has_street_lattice() and LongTurn.is_for(row.vehicle_ground()):
			_is_long = true
			_share = map.road_share()
			_is_the = _share.joins()
			route.pull_its_back_by(TrailingBack.new(map.lattice().ground_rule().drawn()))

## **Stands it for her while she is in its lane within `within` px ahead**: a car that stood for its
## men (`EventInvestigation`), which pulls away only once she is out of its way. `within` is the
## radius it stopped for her at, so stopped further out than its warning reaches — the investigating
## patrol at a wider notice — it still never pulls away into her, where it would close on her
## standing in its lane and strike her once its horn had run.
func stand_for_her(within: float) -> void:
	_standing = true
	_stands_for_her_within = within

## Notes, as its event's step is proposed at the pose it stands at (`MoveProposal.stands_at()`),
## what the step will be checked against.
func note_the_pose() -> void:
	var at := _move.stands_at()
	_heading_was = _figure.heading()
	_travelled = _figure.travelled()
	_gait_phase = _figure.gait_phase()
	_was = gap_to_her(at, _heading_was)
	# Never further than the end of a route it stops at (`route_left()`): it never stands for her,
	# nor turns onto her, where it cannot reach her.
	_left = route_left(_travelled)
	_known = _where.at() != Vector2.INF
	_warning = short_of_its_stop(_warns_for(_where.at()), _left) if _known else 0.0
	_ahead_before = _known and meets_her(at, _heading_was, _where.at(), _warning)
	_stands_before_her_at = INF
	_goes_over = false
	if _berth != null:
		_berth.note()
		_berth.keep(_berth_for_her(at))
	_stands_for_another_at = _room_for_another(at)
	_past_her = _asks_its_way(at)
	_room_behind_a_car = _asks_for_room(at)
	if _share != null:
		_share.is_to_go_over(_goes_over, _is_the)
	if _berth != null:
		_berth.go_at(minf(_past_her.pace(), _pace_behind_a_car()))
	_line = minf(minf(_room_to_its_line(at, _heading_was), _room_behind_a_car), _stands_for_another_at)
	_asked_at = at
	_was_leaving = _figure.is_on_its_way_out()

## **Checks the pose its event's tick proposed** (`MoveProposal.steps_to()`, the event's own
## position by now), and takes it back where it is refused: the step to where it began
## (`MoveProposal.stands_at()`), with the heading, the distance travelled and the stride it began
## with (`Figure.take_back_its_step()`). `ends_its_route` is whether the tick reached the end of
## its route on the proposed pose. Answers whether the pose is kept; one taken back takes that end
## with it, and the event drops it. A finished event is not checked, and stands no longer.
func check(ends_its_route: bool) -> bool:
	if _figure.is_gone():
		_standing = false
		if _share != null:
			_share.leaves(_is_the)
		return true
	var at := _move.stands_at()
	var to := _move.steps_to()
	var departing := _figure.heading()
	var on_its_route := drives_its_route() and not ends_its_route
	var now := gap_to_her(to, departing)
	var into_her := now < DRIVEN_CLEARANCE and now < _was - 0.001
	var in_its_way := on_its_route and _stands_on_for_her(at)
	var turns_onto_her := on_its_route and _known and not _ahead_before \
			and not departing.is_equal_approx(_heading_was) \
			and meets_her(to, departing, _where.at(), _warning)
	var past_its_line := on_its_route and _line < INF \
			and (to - at).dot(_heading_was) > maxf(_line, 0.0) + 0.001
	var into_another := _goes_into_another(at, to, departing)
	if not (into_her or in_its_way or turns_onto_her or past_its_line or into_another):
		# One that stands and has no pace proposes no step that could be refused, and stands on.
		_standing = _standing and to == at and departing == _heading_was
		if not _standing:
			_stands_for_her_within = 0.0
		return true
	_move.step_to(at)
	var facing := _heading_was
	# A departure that began this step keeps the way it is leaving in, whatever else the step did —
	# the chase's last step into her is what is taken back, not the turn away from her, which
	# `_be_done()` made where the car stands and which brings it no nearer.
	if _figure.is_on_its_way_out() and not _was_leaving \
			and gap_to_her(at, departing) >= minf(_was, DRIVEN_CLEARANCE) - 0.001:
		facing = departing
	_figure.take_back_its_step(facing, _travelled, _gait_phase)
	if _berth != null:
		_berth.take_back()
	var strikes_her := into_her and on_its_route and not _standing and not turns_onto_her \
			and not past_its_line and not into_another and meets_her(at, _heading_was, _where.at(),
					short_of_its_stop(PATROL_STRIKE_LEAD, _left))
	_standing = not strikes_her
	return false

## Whether the step to `to`, facing `departing`, takes it into another long one, or deeper into one, than it was at `at`. Whatever
## it is about, leaving included, two of them never drive through each other; where it knows better it stands before (`_asks_for_room()`).
func _goes_into_another(at: Vector2, to: Vector2, departing: Vector2) -> bool:
	if _share == null:
		return false
	var ground := _row.vehicle_ground()
	var deep := _share.deep_in_another(to, departing, ground.half_extents(departing), _is_the)
	return deep > RoadShare.GRAZES and deep > _share.deep_in_another(at, _heading_was, ground.half_extents(_heading_was), _is_the) + 0.001

## Whether it stands at `at` and does not set off for her: its way touches her (`WayPastHer.may_set_off()`), she is in its
## lane ahead within the radius it stopped for her at, or she is so near before its nose that it would strike her.
func _stands_on_for_her(at: Vector2) -> bool:
	return _standing and (not _past_her.may_set_off() or _stood_for_her_ahead(at) or _would_strike_her_at_once(at))

## Whether she is in its lane ahead of it at `at`, within the radius it stopped for her at, when it
## stood for its men (`stand_for_her()`): asked as the step is checked, since the stop for her can
## begin in the very tick that is checked.
func _stood_for_her_ahead(at: Vector2) -> bool:
	if not _known or _stands_for_her_within <= 0.0 or _course.speed() <= 0.0:
		return false
	return meets_her(at, _heading_was, _where.at(),
			short_of_its_stop(_stands_for_her_within / _course.speed(), _left))

## Whether she is so near before its nose that it would strike her as it sets off: within twice its strike's lead, since it
## creeps on while she still walks out of its way. One that is over for her at the curb steers back as it sets off, so its
## way may leave her clear where its nose still points at her.
func _would_strike_her_at_once(at: Vector2) -> bool:
	return _known and meets_her(at, _heading_was, _where.at(), short_of_its_stop(PATROL_STRIKE_LEAD * 2.0, _left))

## **Whether it strikes her at `her` now**: driving, with her in front of its nose on the carriageway
## within `PATROL_STRIKE_LEAD` of its travel past the touch, short of the end of a route it
## stops at. What `EventInstance.is_lethal_at()` answers for a car.
func strikes(her: Vector2) -> bool:
	return _is_driving() and meets_her(_figure.place(), _figure.heading(), her,
			short_of_its_stop(PATROL_STRIKE_LEAD, route_left(_figure.travelled())))

## **Whether it will strike her if she stays where she is**: driving now, and her in front of its
## nose on the carriageway from some point of its next `Tuning.EXPECTED_IMPACT_HORIZON` straight
## ahead, only as far as the line it gives way at and the end of a route it stops at. What
## `EventExcitement.will_be_lethal()` answers for a car.
func will_strike(her: Vector2) -> bool:
	if not _is_driving():
		return false
	var speed: float = _course.speed()
	var at := _figure.place()
	var heading := _figure.heading()
	var horizon := speed * Tuning.EXPECTED_IMPACT_HORIZON
	var line := _left_to_its_line()
	if line < INF:
		horizon = minf(horizon, maxf(line, 0.0))
	var left := route_left(_figure.travelled())
	horizon = minf(horizon, left)
	var steps := ceili(horizon / (speed * 0.25))
	for i in steps + 1:
		var ahead := minf(float(i) * speed * 0.25, horizon)
		if meets_her(at + heading * ahead, heading, her,
				short_of_its_stop(PATROL_STRIKE_LEAD, left - ahead)):
			return true
	return false

## **How far the car's centre may still go before it stands for a light or for her**, asked once a step at the pose before
## it (`note_the_pose()`): `INF` when nothing holds it, or once its nose is past the junction's line, which it then clears.
##
## - **At the box's entry line**, `_stands_short_by()` short of the junction ahead, where
##   `Crowd._give_way_at_junctions()` holds the crowd's cars: a red light (amber is not green), and her on ground its way
##   goes over (`WayPastHer.holds_before_the_junction()`), round whichever corner its route takes. That is decided from
##   `Tuning.CAR_JUNCTION_SIGHT` short of the box, since nothing enters a box it cannot leave: the crowd's cars on the
##   crossing street stop short of a standing event car in their lane.
## - **Where it is**, where she could touch it before it stood (`WayPastHer.pace()`), and short of the ground she walks over
##   on its way (`WayPastHer.room()`).
##
## The light and the line only along a street's own axis, and all of it only on a map laid out on the street lattice
## (`WorldMap.has_street_lattice()`).
func _room_to_its_line(at: Vector2, heading: Vector2) -> float:
	if not _map.has_street_lattice() or not drives_its_route():
		return INF
	var room := 0.0 if _past_her.pace() <= 0.0 else _past_her.room()
	var vertical := absf(heading.y) > absf(heading.x)
	if absf(heading.y if vertical else heading.x) < 0.99:
		return room
	var direction := signf(heading.y if vertical else heading.x)
	var along := at.y if vertical else at.x
	var crossing := _map.lattice().cross_streets(vertical)
	# From the nose to the near edge of the box this car comes to: the crossing street's whole corridor, its zebras included.
	var to_the_box := GiveWay.distance_to_box(crossing, along, direction, _row.vehicle_ground().half_length(vertical))
	if to_the_box < 0.0 or to_the_box > Tuning.CAR_JUNCTION_SIGHT:
		return room
	var box := GiveWay.junction_at(GiveWay.box_index(crossing, along, direction),
			_map.lattice().streets(vertical).index_at_px(at.x if vertical else at.y), vertical)
	if GiveWay.is_red(_lights, box, vertical) or _past_her.holds_before_the_junction() or _is_the_box_anothers \
			or _finds_a_car_in(box, vertical, to_the_box):
		room = minf(room, GiveWay.stop_line(to_the_box, _stands_short_by()))
	return room

# --------------------------------------------------------------------------- among the crowd's cars ---

## How far it may drive on its way before it is in one of the crowd's cars or a long one of the events' before it, less the few px it keeps from it, and the
## junctions it takes for itself: each its body is in, and the next on its way from as far off as the crowd's cars need to be out
## of it, once no car of theirs is in its lane before it and neither the light nor she holds it at the line. Until then those before
## it have the next one, and the one after that on either way (`_clears_its_way()`). **One she stands still, or that does not
## set off for her, has no junction ahead of it**, takes none and clears none, and comes over nobody's road, however long she
## is there: the crossing streets drive on. `INF` for a car that keeps its course among them.
func _asks_for_room(at: Vector2) -> float:
	_is_the_box_anothers = false
	if _share == null or _route == null:
		return INF
	var ground := _row.vehicle_ground()
	if not drives_its_route():
		if _figure.is_on_its_way_out():
			# The others and the crowd still have to know where it is.
			_share.asks(RoadShare.Car.new(at, _heading_was, ground.half_extents(_heading_was)), DrivenWay.new(ground), _is_the)
			_takes_the_boxes_it_is_in(at)
		return INF
	var street := _map.lattice().widest_street_px()
	var clears_in := (street + 2.0 * VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_length(false)) / Tuning.CAR_SPEED.x
	var from := clears_in * _course.speed()
	var way := _route.its_way(at, minf(from + street, _left), 0.0)
	_share.asks(RoadShare.Car.new(at, _heading_was, ground.half_extents(_heading_was)), way, _is_the)
	var room := _share.room_along(way, from + street, _is_the)
	_takes_the_boxes_it_is_in(at)
	var is_held_by_her := _past_her.pace() <= 0.0 or _stands_on_for_her(at)
	var is_held := false
	var vertical := absf(_heading_was.y) > absf(_heading_was.x)
	if absf(_heading_was.y if vertical else _heading_was.x) > 0.99:
		var direction := signf(_heading_was.y if vertical else _heading_was.x)
		var along := at.y if vertical else at.x
		var crossing := _map.lattice().cross_streets(vertical)
		var to_the_box := GiveWay.distance_to_box(crossing, along, direction, ground.half_length(vertical))
		var box := GiveWay.junction_at(GiveWay.box_index(crossing, along, direction),
				_map.lattice().streets(vertical).index_at_px(at.x if vertical else at.y), vertical)
		var is_red := GiveWay.is_red(_lights, box, vertical)
		is_held = to_the_box >= 0.0 and (is_red and to_the_box < Tuning.CAR_JUNCTION_SIGHT or _past_her.holds_before_the_junction())
		# One past where it stops matters only for a queue that stands back from it into its way.
		if to_the_box >= 0.0 and to_the_box < from and (to_the_box < _left or room < INF) and not is_red and not is_held_by_her:
			# Nor does it enter one it would stand in for another that comes toward it over the middle.
			_is_the_box_anothers = not _share.is_free_for(box, _heading_was.round(), _is_the) or _berth.beside() == Vector2.ZERO \
					and _share.room_along(way, from + street, _is_the, true) < to_the_box + street + 2.0 * ground.half_length(vertical)
			if to_the_box < minf(minf(room, _left), _stands_for_another_at) and not _past_her.holds_before_the_junction() and not _is_the_box_anothers:
				_share.takes(box, _heading_was.round(), _is_the)
			_clears_its_way(box, _heading_was.round(), way)
	_share.is_held(is_held or is_held_by_her, _is_the)
	return room - CarStrategy.FIGURE_SETBACK

## It takes each junction its body is in at `at`.
func _takes_the_boxes_it_is_in(at: Vector2) -> void:
	for end: float in [-1.0, 0.0, 1.0]:
		var box := _map.lattice().junction_at(_map.world_to_tile(at + _heading_was * _row.vehicle_ground().half_extents(_heading_was).x * end))
		if box.x >= 0:
			_share.takes(box, _heading_was.round(), _is_the)

## The cars before it go first: at `box`, the next it comes to driving along `heading`, at the one after it straight on, where
## their queue stands, and at the first one on the street its `way` turns into.
func _clears_its_way(box: Vector2i, heading: Vector2, way: DrivenWay) -> void:
	_share.clears(box, heading)
	_share.clears(box + Vector2i(heading), heading)
	if way.turns_after() < INF:
		var out := way.pieces()[-1].heading()
		if maxf(absf(out.x), absf(out.y)) > 0.99:
			_share.clears(box + Vector2i(out.round()), out.round())

## Whether a car of the crowd is in its way in `box`, `to_the_box` px ahead, which it comes to `vertical` or not: any car
## where it turns there, one of the crossing street's where it goes straight on.
func _finds_a_car_in(box: Vector2i, vertical: bool, to_the_box: float) -> bool:
	if _share == null:
		return false
	var turns := _route.its_way(_move.stands_at(), to_the_box + _map.lattice().widest_street_px(), 0.0).turns_after() < INF
	return _share.is_in_the_way_in(box, vertical, turns)

## The fastest it may go and still stand behind the car before it.
func _pace_behind_a_car() -> float:
	return INF if _room_behind_a_car == INF else sqrt(2.0 * Tuning.CAR_BRAKE * maxf(0.0, _room_behind_a_car))

## How far short of the box's entry line its nose stands: the crowd's cars' own (`Tuning.CAR_STOP_LINE_SPARE`) for one
## at its real size.
func _stands_short_by() -> float:
	return Tuning.CAR_STOP_LINE_SPARE if _row.drives_at_its_real_size() else Tuning.CAR_STOP_LINE_SETBACK

## **What she means to it on the way it will drive from `at`** (`WayPastHer`), the crowd's own question and answer: asked
## only on its route, since one that is leaving or stands for its men cannot end the day. One that stands is asked too
## whether it sets off, within its warning's reach (`_warning`), however far a fast one's is.
func _asks_its_way(at: Vector2) -> WayPastHer:
	if _touch == null or _route == null or not _known or not drives_its_route():
		return WayPastHer.new()
	var her := _where.ground()
	var street := _map.lattice().widest_street_px() if _map.has_street_lattice() else 0.0
	var half := _touch.reach()
	var sees := Tuning.CAR_JUNCTION_SIGHT + street + GiveWay.CAR_ZEBRA_WAIT_RADIUS + half
	var answer := WayPastHer.new()
	if not _touch.is_out_of_reach(at, her, sees + GiveWay.CAR_ZEBRA_WAIT_RADIUS, 0.0):
		var notices_in := _course.speed() * WayPastHer.NOTICES_WITHIN
		var brakes := WayPastHer.StandsAtOnce.new(notices_in) if _berth == null else WayPastHer.StandsAtOnce.new(notices_in,
				CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
		answer = WayPastHer.of(_route.its_way(at, sees, street + half), brakes, her, _where.going(), _where.crossings())
	# One that goes no further than its place before her, for another to pass first, is asked of that much.
	var warns := minf(_course.speed() * _warning, _stands_before_her_at)
	if _standing and not _touch.is_out_of_reach(at, her, warns, _where.going().length() * VehicleTouch.SEES_HER_COME):
		answer.ask_to_set_off(_route.its_way(at, warns, street + half), her, _where.going(), warns)
	return answer

## How far over it keeps for her at the curb of a street its way goes along, from `at` on: the first stretch of its route
## that is beside her says it, round a corner too, so it comes out of its turn as far over as it is to be.
func _berth_for_her(at: Vector2) -> float:
	if not _known or not _map.has_street_lattice() or not drives_its_route():
		return 0.0
	# As far as its warning reaches at the least, or a fast one that stands would find no way past her and never set off.
	var sees := maxf(Tuning.CAR_JUNCTION_SIGHT + _map.lattice().widest_street_px(), _course.speed() * _warning)
	# And before the junction before her, where it may have to wait for another long one.
	if _share != null and _share.comes_the_other_way(at, _heading_was, KNOWS_OF_ANOTHER_WITHIN, _is_the) != 0:
		sees = maxf(sees, KNOWS_OF_ANOTHER_WITHIN * 0.5)
	if at.distance_to(_where.at()) > sees + _touch.reach() + _where.ground().reach():
		return 0.0
	var way := _route.its_way(at, sees, 0.0)
	# A long vehicle's turn takes the whole road and leaves none to keep over in, so it comes to it on its lane's line.
	if _is_long and way.turns_after() < BACK_ON_ITS_LINE_WITHIN:
		return 0.0
	for piece in way.pieces():
		if _is_long and piece.begins_after() >= way.turns_after():
			return 0.0
		var heading := piece.heading()
		if maxf(absf(heading.x), absf(heading.y)) < 0.99:
			continue
		var up := absf(heading.y) > absf(heading.x)
		var street := _map.lattice().streets(up)
		var from := piece.place(0.0)
		var lane := CrowdLanes.road_lane(street, heading.y if up else heading.x)
		# The lane it is in, which one that paces before a door goes back in against the traffic.
		for offset in street.road_lanes():
			if street.lane(offset).holds(street.into_px(from.x if up else from.y)):
				lane = offset
		var line := CrowdLanes.lane_centre(street, street.index_at_px(from.x if up else from.y), lane)
		var by := LaneBerth.beside(_where.ground(), _row.vehicle_ground(), street.lane(lane), up, line, from, heading, piece.length(),
				_where.going())
		var in_its_lane := LaneBerth.spare_in(street.lane(lane), _row.vehicle_ground().half_width(up))
		if by > in_its_lane:
			if _lets_another_by_first(at, heading, in_its_lane):
				by = in_its_lane
			else:
				_goes_over = true
		if by > 0.0:
			_berth.lies_in_its_lane(heading, lane != CrowdLanes.road_lane(street, heading.y if up else heading.x))
			return by
	return 0.0

## **Over the middle there is no room for two long ones to pass each other, so of two that meet where she stands at the curb one
## goes first**, and which is settled once (`RoadShare.settles_who_goes_first()`) by the one that has to go over the middle for
## her, as it comes to know of the other: **the other goes first where this one can let it by** (`_can_let_it_by()`), and else
## this one. Both keep to it until they are past each other, so neither ever stands for one that stands for it.
##
## Whether it is this one that lets the other by: then it keeps inside its lane and stands far enough before her to steer over
## for her once the other has gone by.
func _lets_another_by_first(at: Vector2, heading: Vector2, in_its_lane: float) -> bool:
	var other := 0 if _share == null else _share.comes_the_other_way(at, heading, KNOWS_OF_ANOTHER_WITHIN, _is_the)
	if other == 0:
		return false
	var short_of_her := (_where.at() - at).dot(heading) - _touch.reach() - _where.ground().reach() - STEERS_OVER_WITHIN
	var room := _clear_of_a_box(at, maxf(0.0, short_of_her))
	if _share.goes_first(_is_the, other) == 0:
		var lets_it_by := short_of_her >= -0.5 * STEERS_OVER_WITHIN and _can_let_it_by(at, heading, room, in_its_lane, other)
		_share.settles_who_goes_first(_is_the, other, other if lets_it_by else _is_the)
	if _share.goes_first(_is_the, other) == _is_the:
		return false
	_stands_before_her_at = room
	return true

## Whether it leaves `other` the road where it would stand for it, `room` px further on: back in its own lane by then, since one
## that stands steers no further, and with no part of it in a junction the other has to drive through, nor of another behind it.
## So a column goes first whole, each with the one before it. It lets one by that is too near to wait beyond her.
func _can_let_it_by(at: Vector2, heading: Vector2, room: float, in_its_lane: float, other: int) -> bool:
	if _berth.over_after(room, in_its_lane) > in_its_lane + LaneBerth.OFF_THE_MIDDLE:
		return false
	if not _can_wait_beyond_her((_share.seen_coming(other, heading).at() - _where.at()).dot(heading), heading):
		return true
	var goes_first := func(one: int) -> bool: return _share.goes_first(one, other) == one
	return not _share.those_going_its_way(at, heading, KNOWS_OF_ANOTHER_WITHIN, true, _is_the).any(goes_first) \
			and _share.those_going_its_way(at, heading, KNOWS_OF_ANOTHER_WITHIN, false, _is_the).is_empty() \
			and not _reaches_into_a_junction(at + heading * room, heading)

## Whether another long one, `beyond_her` px past her along `heading` and coming toward her, can still stand where this one has
## the road to come back into its lane (`_room_for_another()`), and in no junction there: where it would, it stands at that one's
## line, if its nose is not in it yet.
func _can_wait_beyond_her(beyond_her: float, heading: Vector2) -> bool:
	var half := _row.vehicle_ground().half_extents(heading).x
	var waits_at := LETS_ANOTHER_BACK_WITHIN + half
	if beyond_her < waits_at - DRIVEN_CLEARANCE:
		return false
	var nose := beyond_her - half
	for on: float in [waits_at + half, waits_at, waits_at - half]:
		var box := _junction_at(_where.at() + heading * on)
		if box.x >= 0:
			return nose > on and _junction_at(_where.at() + heading * nose) != box
	return true

## Whether a long one with its middle at `at` is in a junction with its tail, its middle or its nose.
func _reaches_into_a_junction(at: Vector2, heading: Vector2) -> bool:
	var half := _row.vehicle_ground().half_extents(heading).x
	return [-half, 0.0, half].any(func(on: float) -> bool: return _junction_at(at + heading * on).x >= 0)

func _junction_at(at: Vector2) -> Vector2i:
	return _map.lattice().junction_at(_map.world_to_tile(at))

## How far it may go for another long one that has to pass her: to its own place before her (`_lets_another_by_first()`), or, where
## the other goes first and over the middle, to where that one has the road to come back.
func _room_for_another(at: Vector2) -> float:
	var room := _stands_before_her_at
	if _share == null or not _known or not drives_its_route() or _berth.beside() != Vector2.ZERO:
		return room
	var ahead := (_where.at() - at).dot(_heading_was)
	var other := _share.comes_the_other_way(at, _heading_was, KNOWS_OF_ANOTHER_WITHIN, _is_the)
	if other == 0 or ahead < 0.0 or _share.goes_first(_is_the, other) == _is_the:
		return room
	var half := _row.vehicle_ground().half_extents(_heading_was)
	var it := _share.seen_coming(other, _heading_was)
	var is_over := absf((it.at() - at).dot(_heading_was.orthogonal())) < half.y + it.reach_along(_heading_was.orthogonal()) - RoadShare.GRAZES
	if is_over or _share.goes_over(other):
		room = _clear_of_a_box(at, minf(room, ahead - half.x - LETS_ANOTHER_BACK_WITHIN))
	return room

## `room`, or as far as the line of the next junction where it would stand in that one.
func _clear_of_a_box(at: Vector2, room: float) -> float:
	var vertical := absf(_heading_was.y) > absf(_heading_was.x)
	var direction := signf(_heading_was.y if vertical else _heading_was.x)
	var crossing := _map.lattice().cross_streets(vertical)
	var half := _row.vehicle_ground().half_length(vertical)
	var to_the_box := GiveWay.distance_to_box(crossing, at.y if vertical else at.x, direction, half)
	if to_the_box < 0.0 or room < to_the_box or room > to_the_box + crossing.width_px() + 2.0 * half:
		return room
	return GiveWay.stop_line(to_the_box, _stands_short_by())

## What is left of the line of this step (`_line`) from where the car is now: its warning and its strike read the one
## answer of the pose before the step.
func _left_to_its_line() -> float:
	return INF if _line == INF else _line - _asked_at.distance_to(_figure.place())

## `seconds` of the car's travel past the touch, cut to what it can cover before the line it gives
## way at (`_room_to_its_line()`) and before the end of a route it stops at (`route_left()`): a
## car that will stand at a red light or a zebra short of her, or park short of her, neither warns
## her nor reads as lethal to her, since it never reaches her.
func short_of_its_line(seconds: float) -> float:
	var cut := short_of_its_stop(seconds, route_left(_figure.travelled()))
	var line := _left_to_its_line()
	if line == INF or _course.speed() <= 0.0:
		return cut
	return minf(cut, PATROL_STRIKE_LEAD + maxf(line, 0.0) / _course.speed())

## **How far a car that stops where it arrives (`RouteSpec.parks_where_it_arrives()`, the fire
## engine at its kerb) has still to go along its route** once it has `travelled`, in px; `INF` for
## every other row, which drives on past the end of its route as it leaves. The kerb is a place it
## stops, like a line it gives way at, but with nothing past it: where it parks it is not driving,
## so its warning, its strike and its standing for her end at the touch it would make there, without
## `PATROL_STRIKE_LEAD` past it. Uncut, an engine parking 7-17px short of her ended the day, and one
## created with her past its kerb stood off screen for as long as she stayed there.
func route_left(travelled: float) -> float:
	if not _course.parks_where_it_arrives() or _course.paces_a_beat() or _figure.walks().size() < 2:
		return INF
	return maxf(_route.length() - travelled, 0.0)

## `seconds` of the car's travel cut to the `left` px of a route it stops at (`route_left()`).
func short_of_its_stop(seconds: float, left: float) -> float:
	if left == INF or _course.speed() <= 0.0:
		return seconds
	return minf(seconds, left / _course.speed())

## Whether its body lies over what reaches `reach` round `at`, or will on what is left of its route, or of the `way_out` it
## leaves by, its nose at the end of it. In a turn it is counted as wide as it is long, since it swings.
func comes_over(at: Vector2, reach: float, way_out: PackedVector2Array) -> bool:
	var ground := _row.vehicle_ground()
	if ground == null:
		return false
	var from := _figure.place()
	if ground.distance_to(from, _figure.heading(), at) < reach:
		return true
	var way := way_out if _figure.is_on_its_way_out() else _figure.walks()
	var driven := 0.0 if _figure.is_on_its_way_out() or _course.paces_a_beat() else _figure.travelled()
	for i in range(1, way.size()):
		var piece := way[i] - way[i - 1]
		driven -= piece.length()
		if driven > 0.0 or piece == Vector2.ZERO:
			continue
		var is_straight := piece.x == 0.0 or piece.y == 0.0
		var begins := way[i].move_toward(way[i - 1], -driven)
		var by := ground.half_extents(piece.normalized())
		var ends := way[i] + (piece.normalized() * by.x if i == way.size() - 1 else Vector2.ZERO)
		if Geometry2D.get_closest_point_to_segment(at, begins, ends).distance_to(at) < reach + (by.y if is_straight else by.x):
			return true
	return false

## Lays a car's body along its heading, which `EventBody.go_down()` read once
## (`Figure.turn_its_body_to()`, which turns nothing before the body is down). A capsule turns; a
## point would not need to.
func turn_the_body() -> void:
	if _row.drives_at_its_real_size():
		_figure.lay_its_body_on(_row.vehicle_ground(), _figure.solid_axis())
		_move.use_a_long_body(_row.vehicle_ground().half_extents(_figure.solid_axis()), _figure.solid_axis())
		return
	if _row.ground_shape() == null or _row.ground_shape().spine_half_length() <= 0.0:
		return
	_figure.turn_its_body_to(_figure.solid_axis().angle() - PI * 0.5)

## How far apart the car's body would be from her and from her pram with the car at `at` facing
## `heading`: the smaller gap, negative where they would overlap, `INF` for anything that does not
## drive or with nobody told where she is.
func gap_to_her(at: Vector2, heading: Vector2) -> float:
	if _touch == null or _where.at() == Vector2.INF:
		return INF
	# The corners of a long one come up to 15 px further in a turn than the rectangle `VehicleThere.gap()` takes it for.
	if _is_long and absf(heading.x) > 0.01 and absf(heading.y) > 0.01:
		return _touch.gap_in_a_turn(at, heading, _where.ground())
	return _touch.there(at, heading).gap(_where.ground())

## Whether this car is driving right now: the one state its warning and its strike are live in. On
## its route (`drives_its_route()`) and not standing (`_standing`).
func _is_driving() -> bool:
	return drives_its_route() and not _standing

## Whether the car is on its route rather than in any other state: not standing still through a
## telegraph or parked, not leaving — it is over, and nothing that is over ends the day — and **not
## stopped to investigate**: the heated copy that has noticed her stands where it stopped while the
## man it let out pursues her (`EventDef.investigates()`, `EventInvestigation`), and a standing car
## strikes nobody. Once he is back in it drives its route again, and is a car on it like any other.
func drives_its_route() -> bool:
	if _figure.is_gone() or _figure.is_on_its_way_out() or _figure.has_parked():
		return false
	if not _course.moves() or _figure.walks().size() < 2 or _figure.is_telegraphing_still():
		return false
	if _row.pursues() and not _figure.is_waiting():
		return false
	if _investigation != null and not _investigation.runs_its_route():
		return false
	return _course.speed() >= Tuning.CAR_STRIKE_MIN_SPEED

## Whether a circle of `radius` at `centre` is in front of a car at `at` facing `heading`, within
## `seconds` of its travel past the point its body would touch it: past the nose (`shape`'s spine
## ends its half-length ahead of its centre), across no wider than the body and the circle
## together — the ground the body sweeps — and no further ahead than the touch plus that travel.
## **Nothing behind it and nothing beside it**: a circle level with the body's flank is outside,
## whatever the car is doing. *(leafy-puffin, inbox #648: "lethal only in front while
## driving".)*
func _in_front(at: Vector2, heading: Vector2, centre: Vector2, radius: float,
		seconds: float) -> bool:
	var local := (centre - at).rotated(-heading.angle())
	var ground := _row.vehicle_ground()
	var nose := ground.core_extents(heading).x
	var rounding := ground.half_extents(heading).y
	var past := ground.half_extents(heading).x
	if local.x <= nose or absf(local.y) > rounding + radius:
		return false
	return local.x <= past + radius + _course.speed() * seconds

## Whether her body or her pram, with her at `her`, is in front of a car at `at` facing `heading`
## within `seconds` of its travel past the touch, **with her on the carriageway** — the crowd car's
## own condition (`Crowd._strike()`): the kerb is the edge she chose to step over, so a pram poking
## over it from the sidewalk is a car stopping for her, not a strike.
func meets_her(at: Vector2, heading: Vector2, her: Vector2, seconds: float) -> bool:
	if not _on_the_carriageway(her):
		return false
	if _in_front(at, heading, her, Tuning.PLAYER_BODY_RADIUS, seconds):
		return true
	if _where.pram_at() == Vector2.INF or _where.at() == Vector2.INF:
		return false
	return _in_front(at, heading, her + (_where.pram_at() - _where.at()),
			Stroller.PRAM_BODY_RADIUS, seconds)

## Whether `at` is on the carriageway: a road or a crossing tile (`WorldMap.is_carriageway()`),
## anywhere on open ground, as `clear_line_to()` is.
func _on_the_carriageway(at: Vector2) -> bool:
	return _map.is_carriageway(_map.world_to_tile(at))

## **The car's warning, a horn said with the mark over her head**: true while it drives at her where
## she stands on the carriageway, the horn of the road she is on (`Tuning.car_horn_time()`) or less from
## the strike, in seconds of its travel — so the warning comes that long before the strike whatever the
## car's speed, the crowd car's contract (`tests/test_tuning_fairness.gd`'s traffic check, which holds it
## against walking off the carriageway with the doubled margin). `WarningBoard.warn_about_the_ground_she_is_on()` raises the mark from it. Not
## while a line it gives way at, or the end of a route it parks at, stands between them
## (`short_of_its_line()`): it will stop there.
func closes_on(her: Vector2) -> bool:
	return _is_driving() and meets_her(_figure.place(), _figure.heading(), her,
			short_of_its_line(_warns_for(her)))

## How long before the touch it warns somebody at `her`, in seconds of its travel: the horn of the road
## she stands on, and the lead its strike has over the touch, so that the horn is whole before the strike.
func _warns_for(her: Vector2) -> float:
	return PATROL_STRIKE_LEAD + Tuning.car_horn_time(_map.road_px_at(_map.world_to_tile(her)))
