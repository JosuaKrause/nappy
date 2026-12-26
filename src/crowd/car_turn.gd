class_name CarTurn
extends RefCounted
## The curve a car follows out of the lane it is in and into the lane it is turning into.
##
## **A turn is a path, not a swap.** Changing the axis and the lane in one frame carries a car
## sideways across a carriageway and points it somewhere it has never travelled, so everything that
## reads the heading on that frame — the strike box, the horn, the shadow, the picture — reads
## something untrue. One circular arc is the whole of the alternative: tangent to the lane the car
## is in where it starts and tangent to the lane it is joining where it ends, so position and
## heading are continuous by construction and the exit lane is landed on exactly rather than
## steered toward afterwards.
##
## **It is a circle on the ground and its image on the screen** (`GroundRule.drawn()`): the camera shortens ground
## running up the screen, so an arc that a wheel would draw is seen a little flat. The centre, the radius, the
## angle and how far the car has come are all on the ground; `point_at()` and `heading_at()` are as seen, where
## everything that reads a car's place and heading lives. So the car slows on the screen as it swings up it,
## while its wheels keep their pace.
##
## **The radius is geometry, not a dial.** An arc tangent to both lanes has one free parameter, and
## where the arc may lie fixes it: it starts no sooner than the near edge of the road the car comes to, and
## ends no later than the edge of the road the car leaves, each half a car further in for the turn over the far
## lane, whose tail and nose would swing over a kerb there. That keeps a turn inside the box it is taken in. Its
## radius is the lesser of the two lengths of ground that leaves it, from there to the lane it joins and from its
## own lane to that edge, and what is left of the other is driven straight. So the near-side arm takes the
## tightest circle its street has, `StreetLattice.tightest_turn()`, and the far-side one a wider. An
## about-face joins two lanes half their road apart, by the semicircle between them where it is taken in a junction. In the
## street that circle would bring the car's corners over both curbs, so there it steers over gently first, turns on the
## widest circle round the middle of the road that keeps all of it between them, and straightens out as gently
## (`_lay_it_between_the_curbs()`): three arcs, each going on where the last one points.
##
## **The vehicle that turns is handed in** (`VehicleFootprint`), and every length of it an arc needs is asked of that: the
## crowd's cars hand their own (`CarStrategy`), an event's vehicle the one its corners are laid for (`WayOn`).
##
## Nothing here knows about the map. **Whether an arc fits is `CarStrategy`'s question**, asked of the
## swept body before the car commits to it, because the answer is about ground rather than
## about geometry.

## The ground the vehicle that turns stands on.
var _vehicle: VehicleFootprint

## The axis the car is travelling along when the arc begins, and which way it points along it.
var entry_vertical := false
var entry_direction := 1.0
## The corridor it is travelling down, which it is still inside for the whole of the turn.
var entry_corridor := 0

## Where the arc begins, as the entry corridor's own *along* coordinate. The car drives straight to
## this point in its own lane and starts curving exactly there, so the run-up is ordinary lane
## travel and the arc is the only part that is a turn.
var entry_along := 0.0
## Which way across its own corridor the arc bends, as +1 or -1 on the entry corridor's *cross*
## axis. The middle of the circle lies that way, one radius off.
var cross_sign := 1.0

## The middle of the circle and its radius, on the ground.
var _centre := Vector2.ZERO
var _radius := 0.0
## The wider circle a half turn in the street begins and ends on, for `_eases` radians at each end: their middles and their
## radius. No radians for any other turn, which is one circle.
var _eases := 0.0
var _wide_radius := 0.0
var _first_centre := Vector2.ZERO
var _last_centre := Vector2.ZERO
## Radians of arc: a quarter turn into an arm, a half turn for an about-face.
var sweep := 0.0
## Which way round the centre the car goes: +1 when the centre is on its right, in the same screen
## sense as `Crowd._is_to_the_right_of` — y points south, so the right of a heading is a quarter
## turn clockwise on screen.
var _spin := 1.0
var _start_angle := 0.0

## What the car becomes when the arc ends: the axis, corridor, lane and direction it takes up.
var exit_vertical := false
var exit_corridor := 0
var exit_lane := 0
var exit_direction := 1.0

## The junction box this turn happens in, as `StreetLattice.junction_at()` names one. What holds the box
## shut against everybody else for as long as the car is in it.
var junction := Vector2i(-1, -1)

## How far along the arc the car has come, in px on the ground. The one piece of state here that moves.
var _travelled := 0.0
## The tightest circle a car takes on these streets, what `tighten_to()` stops at.
var _tightest := 0.0
## The streets it ends on, which `tighten_to()` finds its exit lane by.
var _exit_street: StreetSection
## The ground the arc is a circle on, as the cars' pictures show it (`GroundRule.drawn()`), its streets' own.
var _ground: UnshortenedGround

func _init(ground: UnshortenedGround, vehicle: VehicleFootprint) -> void:
	_ground = ground
	_vehicle = vehicle

## The quarter turn of `vehicle` out of one corridor into an arm of the junction ahead.
##
## `cross` is where the car sits across its own corridor — its lane centre, near enough, and the arc
## is rebuilt on the car's true position at the instant it starts (`begin_at`), so a car a pixel off
## its lane still ends exactly on the lane it is joining.
static func into_an_arm(lattice: StreetLattice, vertical: bool, direction: float, corridor: int, cross: float,
		band: int, lane: int, turning: float, box: Vector2i, vehicle: VehicleFootprint) -> CarTurn:
	var turn := CarTurn.new(lattice.ground_rule().drawn(), vehicle)
	var street := lattice.streets(vertical)
	turn._exit_street = lattice.cross_streets(vertical)
	# The lane the car is joining runs across the corridor it is in, so its centre is a coordinate
	# on the *along* axis: the arc has to reach it and be pointing along the new corridor there.
	var lane_along := CrowdLanes.lane_centre(turn._exit_street, band, lane)
	var entry := _carriageway_edge(turn._exit_street, band, direction)
	var own_line := CrowdLanes.lane_centre(street, corridor, CrowdLanes.road_lane(street, direction))
	var leaves_at := street.start_px(corridor) \
			+ street.px_of(street.road_end() if turning > 0.0 else street.road_start())
	# **A car's back swings to the outside of its turn**, and on the arm that turns *away* from its
	# own kerb the outside is that kerb. Beginning the arc at the carriageway's edge then drags the
	# tail over the pavement of the street it is still leaving, since a lane leaves a car a few pixels
	# beside it. So that arm waits until the tail is past the kerb, which is a body's half length into
	# the junction. The other arm swings its tail into the far lane, which is road, and starts at the edge.
	#
	# **And its nose swings out over the far kerb of the street it joins as it straightens**, so the same
	# arm is done turning while the nose is still inside the junction, a half length short of its edge.
	if turning == -_kerb_side(street, CrowdLanes.road_lane(street, direction)):
		entry += direction * vehicle.half_length(vertical)
		leaves_at -= turning * vehicle.half_length(not vertical)
	turn._radius = minf(turn._ground.length_of_seen(vertical, absf(lane_along - entry)),
			turn._ground.length_of_seen(not vertical, absf(leaves_at - own_line)))
	turn._tightest = lattice.tightest_turn()
	turn.sweep = PI * 0.5
	turn.entry_vertical = vertical
	turn.entry_direction = direction
	turn.entry_corridor = corridor
	turn.entry_along = lane_along - direction * turn._ground.seen_length(vertical, turn._radius)
	turn.cross_sign = turning
	turn.exit_vertical = not vertical
	turn.exit_corridor = band
	turn.exit_lane = lane
	turn.exit_direction = turning
	turn.junction = box
	turn.begin_at(cross)
	return turn

## The about-face of `vehicle`: out of one lane of a carriageway and back down the other.
##
## **In a junction box it is the semicircle between the two lanes' lines**, the crossing street being the room it needs.
## **In the street, `box` naming none, it goes round the middle of the road from wherever the car is across it, between the
## curbs** (`_lay_it_between_the_curbs()`), so it ends as far over as it began. See `about_face_reach()` for how much road it
## swallows, and `CarStrategy._plan_a_turn` for the order the places are tried in. This only says where the arc goes.
static func about_face(lattice: StreetLattice, vertical: bool, direction: float, corridor: int, from_lane: int,
		cross: float, at_along: float, lane: int, box: Vector2i, vehicle: VehicleFootprint) -> CarTurn:
	var turn := CarTurn.new(lattice.ground_rule().drawn(), vehicle)
	turn._exit_street = lattice.streets(vertical)
	# Between the two lane *centres* rather than from wherever the car is sitting: the radius is
	# what decides where the arc ends, and it has to end on the lane rather than one drift off it.
	var across := CrowdLanes.lane_centre(turn._exit_street, corridor, lane) \
			- CrowdLanes.lane_centre(turn._exit_street, corridor, from_lane)
	turn._radius = turn._ground.length_of_seen(not vertical, absf(across)) * 0.5
	turn.sweep = PI
	turn.entry_vertical = vertical
	turn.entry_direction = direction
	turn.entry_corridor = corridor
	turn.entry_along = at_along
	turn.cross_sign = signf(across)
	turn.exit_vertical = vertical
	turn.exit_corridor = corridor
	turn.exit_lane = lane
	turn.exit_direction = -direction
	turn.junction = box
	turn.begin_at(cross)
	return turn

## **The widest circle round the middle of `street`'s road on which all of `vehicle` stays between its curbs**, on the
## ground: its corners come as far from the middle as the hypotenuse of half its length and the circle with half its width
## on it. For the crowd's cars 23.0 px on the game's streets running up the screen, whose lanes' lines are 32 off the middle, and
## 36.8 of 37.3 on those running across.
static func _widest_between_the_curbs(street: StreetSection, ground: UnshortenedGround, vehicle: VehicleFootprint) -> float:
	var to_the_curb := ground.length_of_seen(not street.runs_up(), street.road_px() * 0.5 - INSIDE_THE_CURB)
	var long := vehicle.half_length(false)
	return sqrt(maxf(0.0, to_the_curb * to_the_curb - long * long)) - vehicle.half_width(true)

## The radius of the circle a half turn in the street begins and ends on, for a car `off` px of ground from the middle of
## its road and the circle of `radius` round that middle: the one that has come over to it once it has turned by
## `EASES_BY`.
static func _wide_radius_for(off: float, radius: float) -> float:
	return (off - radius * cos(EASES_BY)) / (1.0 - cos(EASES_BY))

## How far a half turn in the street turns on its wide circle before it takes the tight one, and again after it, in
## radians. The more of it there is the less road the turn takes in front of it, and the nearer the car's back comes to the curb it
## leaves: at 30 degrees it stays half a px of ground further from it than on the tight circle.
const EASES_BY := PI / 6.0

## How far inside the curb the furthest corner of a car stays in a half turn in the street, in px: what the rounding of its
## places needs, since its road has no more to give.
const INSIDE_THE_CURB := 0.1

## Puts the arc on the car's actual cross position, which is what makes the start of it continuous
## rather than nearly continuous. Only the *cross* coordinate moves with the car: a quarter turn's
## exit lane is a coordinate on the along axis, so it is landed on exactly however far off its own
## lane centre the car began.
func begin_at(cross: float) -> void:
	var off_the_middle := _radius
	if is_in_the_street():
		off_the_middle = _ground.length_of_seen(not entry_vertical, absf(carriageway_centre(_exit_street, exit_corridor) - cross))
		_radius = minf(off_the_middle, _widest_between_the_curbs(_exit_street, _ground, _vehicle))
	var start := _ground.of_seen(world(entry_vertical, entry_along, cross))
	_centre = start + world(entry_vertical, 0.0, cross_sign * off_the_middle)
	_start_angle = (start - _centre).angle()
	var forward := world(entry_vertical, entry_direction, 0.0)
	var right := Vector2(-forward.y, forward.x)
	_spin = 1.0 if (_centre - start).dot(right) > 0.0 else -1.0
	if is_about_face():
		_off_its_line = cross + cross_sign * 2.0 * _ground.seen_length(not entry_vertical, off_the_middle) \
				- CrowdLanes.lane_centre(_exit_street, exit_corridor, exit_lane)
	_lay_it_between_the_curbs(start, off_the_middle)

## **Lays the three arcs of a half turn in the street from `start`**, `off_the_middle` px of ground from the middle of the
## road: over on a wide circle, round the middle of the road on `_radius`, and out on a wide one, the mirror of the first. One
## circle for a car that is that near the middle already, and for every other turn.
func _lay_it_between_the_curbs(start: Vector2, off_the_middle: float) -> void:
	_eases = 0.0
	if off_the_middle <= _radius:
		return
	_eases = EASES_BY
	_wide_radius = _wide_radius_for(off_the_middle, _radius)
	_first_centre = start - Vector2.from_angle(_start_angle) * _wide_radius
	_centre = _first_centre + Vector2.from_angle(_start_angle + _spin * _eases) * (_wide_radius - _radius)
	_last_centre = _centre - Vector2.from_angle(_start_angle + _spin * (sweep - _eases)) * (_wide_radius - _radius)

## **It ends `off` px off the line of the lane it joins**, more than nothing toward the high side of that street, and so
## begins as much further on or sooner along the entry lane; answers by how many px further on than before, less than nothing
## for sooner. The same circle somewhere else, for a car that has not begun it. A half turn has no such choice: where it
## begins says where it ends.
func land_off_its_line(off: float) -> float:
	if is_about_face():
		return 0.0
	var by := off - _off_its_line
	_off_its_line = off
	entry_along += by
	_centre += _ground.of_seen(world(entry_vertical, by, 0.0))
	return by * entry_direction

## How far off that line it ends.
func off_its_line() -> float:
	return _off_its_line

## How far over from that line toward the middle of the road, nothing for the curb's side of it.
func lands_over_by() -> float:
	return maxf(0.0, -_off_its_line * _kerb_side(_exit_street, exit_lane))

var _off_its_line := 0.0

## Whether there is a circle to drive at all: none for a half turn in the street from the very middle of its road, which has no
## radius, so no place and no heading on it is a number. The car steers on toward its lane and asks again.
func has_a_circle() -> bool:
	return _radius > 0.0

## How long the arc is on the ground, which is what the car's wheels roll.
func length() -> float:
	return _radius * (sweep - 2.0 * _eases) + _wide_radius * 2.0 * _eases

## How far the car has turned `distance` px along the arc, in radians.
func _turned_after(distance: float) -> float:
	var on_the_wide := _wide_radius * _eases
	if distance < on_the_wide:
		return distance / _wide_radius
	var on_the_tight := (sweep - 2.0 * _eases) * _radius
	if _eases == 0.0 or distance <= on_the_wide + on_the_tight:
		return _eases + (distance - on_the_wide) / _radius
	return sweep - _eases + (distance - on_the_wide - on_the_tight) / _wide_radius

## Where along its entry lane the arc begins.
func entry_point_along() -> float:
	return entry_along

## The corridor the car turned from.
func entry_corridor_index() -> int:
	return entry_corridor

## Whether the car leaves the arc heading along a vertical street.
func exits_vertically() -> bool:
	return exit_vertical

## The corridor the car turns into.
func exit_corridor_index() -> int:
	return exit_corridor

## The lane of that corridor the car turns into.
func exit_lane_index() -> int:
	return exit_lane

## The way along its exit lane the car leaves heading, `1.0` or `-1.0`.
func exit_heading() -> float:
	return exit_direction

## The junction box the arc crosses, `Vector2i(-1, -1)` for none.
func junction_box() -> Vector2i:
	return junction

## How far along the arc the car has gone, on the ground.
func distance_travelled() -> float:
	return _travelled

## Takes the car on `by` further along the arc, on the ground.
func travel_on(by: float) -> void:
	_travelled += by

func is_about_face() -> bool:
	return exit_vertical == entry_vertical

## Whether it is a half turn between the two curbs of a street, in no junction.
func is_in_the_street() -> bool:
	return is_about_face() and junction.x < 0

## Where the car is seen `distance` px along the arc.
func point_at(distance: float) -> Vector2:
	var turned := _turned_after(distance)
	var out := Vector2.from_angle(_start_angle + _spin * turned)
	if _eases > 0.0 and turned < _eases:
		return _ground.seen(_first_centre + out * _wide_radius)
	if _eases > 0.0 and turned > sweep - _eases:
		return _ground.seen(_last_centre + out * _wide_radius)
	return _ground.seen(_centre + out * _radius)

## Which way it is seen pointing there: the tangent, which is what makes the heading continuous through
## the whole manoeuvre and is the datum everything downstream of a heading reads.
func heading_at(distance: float) -> Vector2:
	return _tangent_seen_at(distance).normalized()

## Where a car on this turn is once it has gone `on` px further: round the rest of its arc, then straight down the lane it
## lands in; and which way it points there (`heading_further_on()`).
func place_further_on(on: float) -> Vector2:
	var at := _travelled + on
	return point_at(at) if at < length() else lands_at() + landing_heading() * (at - length())

func heading_further_on(on: float) -> Vector2:
	return heading_at(minf(_travelled + on, length()))

## Where the arc ends, on the line of the lane it lands in, and which way the car then points.
func lands_at() -> Vector2:
	return point_at(length())

func landing_heading() -> Vector2:
	return heading_at(length())

## How far the car is seen to go for each px its wheels roll there: 1 heading across the screen,
## the pictures' share heading up it.
func seen_pace_at(distance: float) -> float:
	return _tangent_seen_at(distance).length()

func _tangent_seen_at(distance: float) -> Vector2:
	var angle := _start_angle + _spin * _turned_after(distance)
	return _ground.seen(Vector2(-sin(angle), cos(angle)) * _spin)

## **How far a car on this turn goes, from where it has got to on the arc, before its box `widths` times its width (`CarStrike.covers()`) first covers somebody standing at `here`**, or `INF` for not within `within` px:
## round the rest of the arc, the box asked at each px of it, and then straight on down the line of the lane it lands
## in, which it steers onto from wherever its arc ends (`CarStrike.straight_on_until()`). Measured as the car's wheels
## roll it, which is what its speed covers. What a car committed to a turn stands for her by, at the strike's width,
## and sounds its horn by, at its horn's band (`CarStrategy._way_to()`): the arc carries its box sideways off its old
## line, over somebody beside it on the side it swings to and off somebody on it further on.
func covered_after(here: Vector2, within: float, widths: float) -> float:
	var at := _travelled
	while at < length() and at - _travelled <= within:
		if CarStrike.covers(point_at(at), heading_at(at), here, widths):
			return at - _travelled
		at += 1.0
	var heading := heading_at(length())
	var line := CrowdLanes.lane_centre(_exit_street, exit_corridor, exit_lane) + _off_its_line
	var on := CarStrike.straight_on_until(exit_vertical, (here - point_at(length())).dot(heading),
			(here.x if exit_vertical else here.y) - line, widths)
	return length() - _travelled + on if length() - _travelled + on <= within else INF

## Where the car ends up along the corridor it is joining, as that lane's own queue position — what
## a turn has to reserve, since a turn is a placement into somebody else's queue.
func landing() -> float:
	var end := point_at(length())
	return (end.y if exit_vertical else end.x) * exit_direction

## Tightens the arc so that it starts where the car already is, for a car that learns it has to turn
## after it has passed the entry the geometry would have chosen. False when what is left is tighter
## than the tightest circle these streets have, which is a turn the car cannot make and has to be refused
## rather than squeezed — an arc tighter than the body's own half width sweeps its inner flank
## backwards through the centre of the circle, which is a pivot and not a turn.
##
## An about-face has no slack to give: a tighter one ends short of the lane it joins.
func tighten_to(along: float, cross: float) -> bool:
	if is_about_face():
		return false
	var lane_along := CrowdLanes.lane_centre(_exit_street, exit_corridor, exit_lane)
	var tighter := _ground.length_of_seen(entry_vertical, absf(lane_along - along))
	if tighter < _tightest:
		return false
	_radius = tighter
	entry_along = along
	begin_at(cross)
	return true

## How much road an about-face of `vehicle` between the two lanes of `street` swallows in front of where it starts, in px as
## seen, on the `ground` the cars' pictures show (`GroundRule.drawn()`): the one in a junction box, or where
## `in_the_street` the one between two curbs.
##
## The furthest a corner of the swept body gets from the entry point over the whole half turn, the body
## being the ground it stands on (`VehicleFootprint`). **A car has to stop this far short of a
## barrier to have anywhere to turn round in**, which is why the brake aims at that point rather than at the
## barrier.
static func about_face_reach(street: StreetSection, ground: UnshortenedGround, vehicle: VehicleFootprint, in_the_street: bool) -> float:
	var vertical := street.runs_up()
	var lanes := street.road_lanes()
	var between := street.lane(lanes[1]).line() - street.lane(lanes[0]).line()
	var radius := ground.length_of_seen(not vertical, between) * 0.5
	var over := 0.0
	if in_the_street:
		var off_the_middle := radius
		radius = minf(radius, _widest_between_the_curbs(street, ground, vehicle))
		over = (_wide_radius_for(off_the_middle, radius) - radius) * sin(EASES_BY)
	# On the ground, where the car is as long and as wide at every heading, its corner is `radius + wide` in front of the
	# circle's middle broadside and `long` at the start, and between the two the sum of both shares: furthest at their hypotenuse.
	# In the street that middle is as far on as the wide circle brings the car.
	return ground.seen_length(vertical, over + Vector2(vehicle.half_length(false), radius + vehicle.half_width(true)).length())

## How much further behind its landing than the usual gap a half turn needs kept free, in px of queue: its swept
## body reaches `about_face_reach()` back past the landing, and a car held the least gap of a queue behind the
## landing has its nose half a car less than that from it. Nothing for a quarter turn, which sweeps no further back than a
## car drives.
func room_behind_landing() -> float:
	if not is_about_face():
		return 0.0
	return maxf(0.0, about_face_reach(_exit_street, _ground, _vehicle, is_in_the_street())
			- (_vehicle.least_gap(exit_vertical) - _vehicle.half_length(exit_vertical)))

## Which way across a corridor the kerb on a car's own side of the road lies, as +1 or -1 on the
## cross axis. A lane is one side of a two-lane carriageway, so this is which side.
static func _kerb_side(street: StreetSection, lane: int) -> float:
	return street.lane(lane).curb_side()

## World coordinate of the near edge of a corridor's carriageway, coming at it along `direction`.
static func _carriageway_edge(street: StreetSection, band: int, direction: float) -> float:
	var offset := street.road_start() if direction > 0.0 else street.road_end()
	return street.start_px(band) + street.px_of(offset)

## And the middle of it, which is where an about-face is taken.
static func carriageway_centre(street: StreetSection, band: int) -> float:
	return street.middle_px(band)

## An (along, cross) pair as a world point, for whichever axis is the along one.
static func world(vertical: bool, along: float, cross: float) -> Vector2:
	return Vector2(cross, along) if vertical else Vector2(along, cross)
