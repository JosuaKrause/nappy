extends RefCounted
## How a car gets round a corner.
##
## The traffic suite next door asks what the crowd *is* — where it stands, how loud it is, whether
## it queues. This one asks about the one move a car makes that is neither of those: a turn, which
## used to be a swap of the axis and the lane between two frames and is now a planned arc. So every
## check here is about the **path**: that it is continuous, that the ground under it is road the car
## may be on, that it ends on the lane it was aiming at, and that nothing else in the traffic is
## broken by a car that is briefly on neither axis.
##
## **Driven through `Crowd.step()`**, never by walking the agents by hand: the separation pass and
## the index rebuild are half of what a turning car has to stay honest with, and a rig that skips
## them is not running the traffic the game runs. The scenarios build their own cars rather than
## taking whichever ones a day happens to produce — a turn is a rare event in a random minute, and
## a test that waits for one is a test that usually asserts nothing.
##
## **Its cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const LANE_KEYS := preload("res://tests/lane_key_search.gd")
const SEED := 4242
const STEP := 1.0 / 60.0

var _city: City
var _junction := Vector2i(-1, -1)

## The owner a scenario's barrier is recorded under (`WorldMap.obstruct_tiles()` takes an
## `Object.get_instance_id()`): one barrier at a time, and each scenario's city is its own.
func _barrier_owner() -> int:
	return get_instance_id()

## Stands a stationary solid body on `tiles`, the way a café, a construction band or a parked van
## stands on them (`WorldMap.obstruct_tiles()`): a car meets it as it meets a closure
## (`CarStrategy.cannot_go_on()`), and the game writes it, where no street closure covers tiles
## inside a junction box or leaves lane stubs short of a half turn.
func _stand_a_body_on(tiles: Array[Vector2i]) -> void:
	_city.map().obstruct_tiles(_barrier_owner(), tiles)

## What watching a car through a manoeuvre measures.
class Manoeuvre extends RefCounted:
	## The furthest it moved between two frames, and the sharpest its heading turned, in px and
	## radians. Both are the whole of "continuous" as a rig can see it.
	var worst_step := 0.0
	var worst_swing := 0.0
	## Frames on which some part of the swept strike box was on ground a car may not drive over.
	var off_the_road := 0
	var turned := false
	var finished := false
	## How long the whole manoeuvre took, from committing to landing.
	var seconds := 0.0
	## The widest the actual travel direction and the reported heading ever disagreed, in radians.
	var worst_drift := 0.0
	## The widest the ground a frame covered and the speed `velocity()` reports disagreed in a turn, as a share
	## of the speed reported (only frames well off both axes, where the arc is whole).
	var worst_pace := 0.0

func run(t: TestRunner) -> void:
	_test_the_turn_constants_hold_their_relationships(t)
	_test_an_arc_is_a_circle_on_the_ground_from_lane_to_lane(t)
	_test_a_half_turn_is_a_half_circle_on_the_ground(t)
	_test_a_turn_begun_late_is_tightened_to_the_streets_tightest(t)
	# Each scenario stands in a city of its own, built over a run of its own, so none leans on what
	# an earlier one left closed, held or driving.
	var scenarios: Array[Callable] = [
		_test_a_car_turns_into_each_arm_from_every_approach,
		_test_a_car_turns_round_when_every_arm_is_shut,
		_test_a_car_turns_round_in_the_street_short_of_a_barrier,
		_test_a_car_waits_for_the_lane_its_half_turn_lands_in,
		_test_a_car_near_a_half_turns_landing_holds_it_or_keeps_clear,
		_test_a_car_with_no_road_either_way_stands_rather_than_flickering,
		_test_a_car_against_a_barrier_is_not_shunted_later,
		_test_a_plugged_arm_is_refused_rather_than_driven_into,
		_test_the_heading_is_the_direction_it_is_actually_travelling,
		_test_a_queue_keeps_its_distance_behind_a_turning_car,
		_test_a_turn_merges_into_a_lane_without_resetting_it,
		_test_two_cars_arriving_together_do_not_share_the_box,
		_test_a_turning_car_still_gives_way_at_a_zebra,
		_test_a_red_light_still_holds_a_car_that_is_turning,
		_test_a_car_turns_at_the_last_junction_before_the_boundary,
	]
	for scenario in scenarios:
		var run := RunCity.started_run(SEED)
		_city = RunCity.new_city(CITY_SCENE)
		t.add_child(_city)
		RunCity.build(_city, run, MapCache.of(SEED))
		_junction = _plain_junction()
		t.check(_junction.x >= 0, "this city has an ordinary four-way junction to turn at")
		if _junction.x >= 0:
			scenario.call(t)
		_city.free()

# ------------------------------------------------------------------ the numbers ---

## The speed of a turn and the tightest circle its streets have, stated as the relationships that make them right
## rather than as the values (see `Tuning.CAR_TURN_SPEED`), on streets of six both ways, of seven and six and of the
## widths the player chose: the circle is the streets' own, 16 on roads two tiles wide, 24 where the road up the screen
## is three and 32 where that road is 128 px, the nearer of the two lanes to its curb.
func _test_the_turn_constants_hold_their_relationships(t: TestRunner) -> void:
	for pair: Array in [[_six_each_way(), 16.0], [Lattices.seven_up_six_across(8, 2), 24.0],
			[Lattices.the_players_streets(), 32.0]]:
		var lattice: StreetLattice = pair[0]
		var tightest := lattice.tightest_turn()
		t.check(is_equal_approx(tightest, pair[1]),
				"the tightest circle is %.0f on streets %d and %d wide, not %.2f"
				% [pair[1], lattice.up().width(), lattice.across().width(), tightest])
		var lateral := Tuning.CAR_TURN_SPEED * Tuning.CAR_TURN_SPEED / tightest
		t.check(lateral <= Tuning.CAR_BRAKE,
				"a car is never asked to corner harder than it can brake (%.0f against %.0f px/s²)"
				% [lateral, Tuning.CAR_BRAKE])
		t.check(tightest > TheCar.half_width(Vector2.DOWN),
				"the tightest arc is wider than the body's own half width, so no turn is a pivot "
				+ "(%.0f over %.0f)" % [tightest, TheCar.half_width(Vector2.DOWN)])
	t.check(Tuning.CAR_TURN_SPEED > Tuning.CAR_STRIKE_MIN_SPEED,
			"a car taking a corner is still fast enough to be lethal, so a junction is not a safe "
			+ "place to stand (%.0f over %.0f)"
			% [Tuning.CAR_TURN_SPEED, Tuning.CAR_STRIKE_MIN_SPEED])
	t.check(Tuning.CAR_TURN_SPEED < Tuning.CAR_SPEED.x,
			"and a turn always slows the slowest car down rather than speeding it up")

## Streets six tiles wide both ways, on blocks of eight with sidewalks of two.
static func _six_each_way() -> StreetLattice:
	return Lattices.of(8, 2, 2, 2)

## What of its length ground running up the screen is seen at, as the plan of the streets has it
## (golden-pelican): written here rather than read from the game.
const SEEN_UP := 0.643

## **Every quarter turn at the second junction of each lattice, written out**: the way the car comes and the way it
## turns, where the arc starts and where it ends as seen, and the radius of its circle on the ground. A turn toward
## the car's own curb takes the tightest circle its streets have; the other starts half a car (26px) into the box
## and ends half a car short of its far side, so that neither its tail nor its nose swings over a curb.
##
## Six each way: both roads run from 512 to 576, their lanes down 528 and 560. Seven up, six across: the road up runs from
## 544 to 640, its lanes down 568 (south) and 616 (north), and the road across is the same, west along 528 and
## east along 560.
## The widths the player chose: the road up runs from 688 to 816, its lanes down 720 and up 784, and the road across from
## 632 to 728, west along 656 and east along 704.
func _test_an_arc_is_a_circle_on_the_ground_from_lane_to_lane(t: TestRunner) -> void:
	var down := Vector2.DOWN
	var up := Vector2.UP
	var left := Vector2.LEFT
	var right := Vector2.RIGHT
	var six := [
		[down, left, Vector2(528, 517.712), Vector2(512, 528), 16.0],
		[down, right, Vector2(528, 545.854), Vector2(550, 560), 22.0],
		[up, right, Vector2(560, 570.288), Vector2(576, 560), 16.0],
		[up, left, Vector2(560, 542.146), Vector2(538, 528), 22.0],
		[right, down, Vector2(512, 560), Vector2(528, 570.288), 16.0],
		[right, up, Vector2(538, 560), Vector2(560, 545.854), 22.0],
		[left, up, Vector2(576, 528), Vector2(560, 517.712), 16.0],
		[left, down, Vector2(550, 528), Vector2(528, 542.146), 22.0]]
	var seven := [
		[down, left, Vector2(568, 512.568), Vector2(544, 528), 24.0],
		[down, right, Vector2(568, 538), Vector2(602.215, 560), 34.215],
		[up, right, Vector2(616, 575.432), Vector2(640, 560), 24.0],
		[up, left, Vector2(616, 550), Vector2(581.785, 528), 34.215],
		[right, down, Vector2(544, 560), Vector2(568, 575.432), 24.0],
		[right, up, Vector2(581.785, 560), Vector2(616, 538), 34.215],
		[left, up, Vector2(640, 528), Vector2(616, 512.568), 24.0],
		[left, down, Vector2(602.215, 528), Vector2(568, 550), 34.215]]
	var players := [
		[down, left, Vector2(720, 635.424), Vector2(688, 656), 32.0],
		[down, right, Vector2(720, 658.99), Vector2(790, 704), 70.0],
		[up, right, Vector2(784, 724.576), Vector2(816, 704), 32.0],
		[up, left, Vector2(784, 701.01), Vector2(714, 656), 70.0],
		[right, down, Vector2(688, 704), Vector2(720, 724.576), 32.0],
		[right, up, Vector2(714, 704), Vector2(784, 658.99), 70.0],
		[left, up, Vector2(816, 656), Vector2(784, 635.424), 32.0],
		[left, down, Vector2(790, 656), Vector2(720, 701.01), 70.0]]
	for pair: Array in [[_six_each_way(), six], [Lattices.seven_up_six_across(8, 2), seven],
			[Lattices.the_players_streets(), players]]:
		var lattice: StreetLattice = pair[0]
		for row: Array in pair[1]:
			var way: Vector2 = row[0]
			var out: Vector2 = row[1]
			var starts: Vector2 = row[2]
			var vertical := way.y != 0.0
			var turning := out.x + out.y
			var arc := CarTurn.into_an_arm(lattice, vertical, way.x + way.y, 1, starts.x if vertical else starts.y, 1,
					CrowdLanes.road_lane(lattice.cross_streets(vertical), turning), turning, Vector2i.ONE)
			_check_the_circle(t, arc, starts, row[3], out, row[4], PI * 0.5,
					"%.0fpx wide up, driving %s and turning %s" % [lattice.up().width_px(), way, out])

## An arc drives from `starts` to `ends`, on a circle of `radius` on the ground through `turned` radians, leaving its
## lane the way it runs and reaching the next pointing `out`.
func _check_the_circle(t: TestRunner, arc: CarTurn, starts: Vector2, ends: Vector2, out: Vector2, radius: float,
		turned: float, what: String) -> void:
	var length := arc.length()
	t.check(arc.point_at(0.0).distance_to(starts) < 0.01 and arc.point_at(length).distance_to(ends) < 0.01,
			"%s: from %s to %s, not %s to %s" % [what, starts, ends, arc.point_at(0.0), arc.point_at(length)])
	t.check(absf(length - radius * turned) < 0.01, "%s: its wheels roll %.2f, not %.2f" % [what, radius * turned, length])
	t.check(arc.heading_at(length).distance_to(out) < 0.001,
			"%s: it comes out pointing %s: %s" % [what, out, arc.heading_at(length)])
	# The middle of the circle is a radius to the side of where it starts, on the ground.
	var way := arc.heading_at(0.0)
	var aside := out if turned < PI else (ends - starts).normalized()
	var middle := Vector2(starts.x, starts.y / SEEN_UP) + aside * radius
	var off := 0.0
	var skewed := 0.0
	var slipped := 0.0
	const PIECES := 48
	for i in PIECES + 1:
		var at := arc.point_at(length * i / PIECES)
		off = maxf(off, absf(Vector2(at.x, at.y / SEEN_UP).distance_to(middle) - radius))
		if i == 0:
			continue
		var step := at - arc.point_at(length * (i - 1) / PIECES)
		var halfway := length * (i - 0.5) / PIECES
		skewed = maxf(skewed, absf(step.angle_to(arc.heading_at(halfway))))
		slipped = maxf(slipped, absf(step.length() / (length / PIECES) - arc.seen_pace_at(halfway)))
	t.check(absf(way.dot(aside)) < 0.001, "%s: it leaves its lane along it: %s" % [what, way])
	t.check(off < 0.01, "%s: every point of it is %.0f from the middle on the ground, at most %.3f off"
			% [what, radius, off])
	t.check(skewed < 0.01 and slipped < 0.01,
			"%s: and the car points the way it is seen to go, at the pace it is seen to (%.4f rad, %.4f)"
			% [what, skewed, slipped])

## **A half turn joins the two lanes by the one circle there is**, half the ground between them: 16px on a road up
## the screen two tiles wide and 24 on one of three, and 24.9 on a road across it, whose 32px between the lanes are
## 49.8 of ground. On the widths the player chose it is 32 up the screen, between the lanes at 720 and 784 of the second
## street, and 37.3 across it, whose lanes at 656 and 704 are 74.7 of ground apart. And the road it swallows in front of where it starts (`CarTurn.about_face_reach()`) is the
## furthest a corner of the car gets from there.
func _test_a_half_turn_is_a_half_circle_on_the_ground(t: TestRunner) -> void:
	var six := _six_each_way()
	var seven := Lattices.seven_up_six_across(8, 2)
	var players := Lattices.the_players_streets()
	for row: Array in [[players, Vector2.DOWN, Vector2(720, 300), Vector2(784, 300), 32.0],
			[players, Vector2.RIGHT, Vector2(300, 704), Vector2(300, 656), 37.325],
			[six, Vector2.DOWN, Vector2(528, 300), Vector2(560, 300), 16.0],
			[six, Vector2.RIGHT, Vector2(300, 560), Vector2(300, 528), 24.883],
			[seven, Vector2.UP, Vector2(616, 300), Vector2(568, 300), 24.0],
			[seven, Vector2.LEFT, Vector2(300, 528), Vector2(300, 560), 24.883]]:
		var lattice: StreetLattice = row[0]
		var way: Vector2 = row[1]
		var starts: Vector2 = row[2]
		var vertical := way.y != 0.0
		var street := lattice.streets(vertical)
		var arc := CarTurn.about_face(lattice, vertical, way.x + way.y, 1, CrowdLanes.road_lane(street, way.x + way.y),
				starts.x if vertical else starts.y, 300.0, CrowdLanes.road_lane(street, -way.x - way.y),
				Vector2i(-1, -1))
		var what := "%d wide up, a half turn from driving %s" % [lattice.up().width(), way]
		_check_the_circle(t, arc, starts, row[3], -way, row[4], PI, what)
		var furthest := 0.0
		for i in 97:
			var at := arc.length() * i / 96.0
			var nose := arc.heading_at(at)
			var side := Vector2(-nose.y, nose.x)
			for corner: Vector2 in [Vector2(26, 14), Vector2(26, -14), Vector2(-26, 14), Vector2(-26, -14)]:
				furthest = maxf(furthest, (arc.point_at(at) + nose * corner.x + side * corner.y - starts).dot(way))
		t.check(absf(furthest - CarTurn.about_face_reach(street, Lattices.game().ground_rule().drawn())) < 0.1,
				"%s: takes %.1fpx of road in front of it, not %.1f"
				% [what, furthest, CarTurn.about_face_reach(street, Lattices.game().ground_rule().drawn())])
		# A car held `CAR_GAP_MIN` behind the landing has its nose `CAR_GAP_MIN - 26` from it: the lane keeps the rest of what the
		# body sweeps free as well, and nothing more where the gap is enough.
		var nose_gap := TheCar.least_gap(Vector2.DOWN) - TheCar.half_length(Vector2.DOWN)
		t.check(furthest <= nose_gap + arc.room_behind_landing() + 0.01
				and arc.room_behind_landing() <= maxf(0.0, furthest - nose_gap) + 0.01,
				"%s: sweeps %.1fpx back past the landing and the lane keeps %.1f free beyond the %.1f its gap leaves"
				% [what, furthest, arc.room_behind_landing(), nose_gap])

## **A car past where its turn should have started takes what is left as a tighter circle, down to the streets'
## own**: southbound, turning east along the lane there, a px of ground wider than the tightest and a px
## tighter.
func _test_a_turn_begun_late_is_tightened_to_the_streets_tightest(t: TestRunner) -> void:
	for pair: Array in [[_six_each_way(), 528.0, 16.0, 560.0], [Lattices.seven_up_six_across(8, 2), 568.0, 24.0, 560.0],
			[Lattices.the_players_streets(), 720.0, 32.0, 704.0]]:
		var lattice: StreetLattice = pair[0]
		var tightest: float = pair[2]
		var lane_east: float = pair[3]
		var late := CarTurn.into_an_arm(lattice, true, 1.0, 1, pair[1], 1,
				CrowdLanes.road_lane(lattice.across(), 1.0), 1.0, Vector2i.ONE)
		t.check(late.tighten_to(lane_east - (tightest + 1.0) * SEEN_UP, pair[1])
				and absf(late.length() - (tightest + 1.0) * PI * 0.5) < 0.01
				and late.point_at(late.length()).distance_to(Vector2(float(pair[1]) + tightest + 1.0, lane_east)) < 0.01,
				"a px wider than the tightest is taken, and lands on the lane: %s" % late.point_at(late.length()))
		t.check(not late.tighten_to(lane_east - (tightest - 1.0) * SEEN_UP, pair[1]),
				"and a px tighter is refused, on streets %d wide up" % lattice.up().width())

# --------------------------------------------------------------------- the turns ---

## The quarter turn, from all four approaches and into both arms.
##
## Each run shuts the way ahead and one of the two arms, so the arm the car takes is the one being
## asked about rather than one of two it might have rolled. What is checked is the same four things
## every time: the path never jumped, the body never left the carriageway, it landed on the lane it
## was turning into and pointing along it, and it got there.
func _test_a_car_turns_into_each_arm_from_every_approach(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			for turning: float in [1.0, -1.0]:
				_one_arm(t, vertical, direction, turning)

func _one_arm(t: TestRunner, vertical: bool, direction: float, turning: float) -> void:
	_clear_the_holds()
	_hold(_ahead_of(vertical, direction))
	_hold(_arm(not vertical, -turning))
	var car := _place_a_car(vertical, direction)
	var watched := _watch(car, 8.0)
	var going := ""
	if vertical:
		going = "southbound" if direction > 0.0 else "northbound"
	else:
		going = "eastbound" if direction > 0.0 else "westbound"
	var name := "%s turning toward %s" % [going,
			("south" if turning > 0.0 else "north") if not vertical
			else ("east" if turning > 0.0 else "west")]
	t.check(watched.turned and watched.finished,
			"%s: the car takes the open arm and completes the turn (%.2fs)" % [name, watched.seconds])
	_check_the_path(t, watched, name)
	t.check(car.travelling_vertically() == not vertical and _direction_of(car) == turning,
			"%s: it comes out on the crossing axis pointing the way it turned" % name)
	t.check(_is_in_the_lane_on_its_right(car),
			"%s: and in the lane on its own right for the way it is now pointing" % name)
	var landed_on: float = car.position.x if car.travelling_vertically() else car.position.y
	var off := absf(landed_on - CrowdLanes.lane_centre(Lattices.game().streets(not vertical), CrowdLanes.corridor_at(Lattices.game().streets(not vertical), landed_on),
			CrowdLanes.road_lane(Lattices.game().streets(not vertical), turning)))
	t.check(off < 1.0, "%s: on the exit lane's own centre line, not steering back to it (%.1fpx off)"
			% [name, off])

## The about-face, from all four approaches, where the junction is boxed in on three sides. The
## crossing street's own carriageway is the room a half turn needs, so this one is taken in the
## middle of the box and stays on the road for the whole of it.
func _test_a_car_turns_round_when_every_arm_is_shut(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			_clear_the_holds()
			_hold(_ahead_of(vertical, direction))
			_hold(_arm(not vertical, 1.0))
			_hold(_arm(not vertical, -1.0))
			var car := _place_a_car(vertical, direction)
			var lane_before := car.lane_key()
			var watched := _watch(car, 10.0)
			var name := "%s%s" % ["+" if direction > 0.0 else "-", "y" if vertical else "x"]
			t.check(watched.turned and watched.finished,
					"boxed in on three sides (%s): the car turns round and completes it (%.2fs)"
					% [name, watched.seconds])
			_check_the_path(t, watched, "about-face " + name)
			t.check(car.travelling_vertically() == vertical and _direction_of(car) == -direction,
					"about-face %s: it comes out on the same street pointing back" % name)
			t.check(car.lane_key() != lane_before and _is_in_the_lane_on_its_right(car),
					"about-face %s: and in the other lane, which is the one on its own right now"
					% name)

## The about-face with no junction to take it in: a body standing across the mouth of the street, so the
## car has to turn round short of it. **This is the one manoeuvre whose swept body crosses a kerb**
## — a half turn between the two lanes of one road swings the body's corners out past its curbs — so the road check
## here is the looser one. Nothing else is relaxed: the barrier
## itself is still refused, which is what "never drive through a barrier" means.
func _test_a_car_turns_round_in_the_street_short_of_a_barrier(t: TestRunner) -> void:
	_clear_the_holds()
	_bar_the_junction_band()
	var car := _place_a_car(true, 1.0)
	var watched := _watch(car, 12.0, true)
	t.check(watched.turned and watched.finished,
			"a car meeting a barred junction turns round in the street (%.2fs)" % watched.seconds)
	_check_the_path(t, watched, "street about-face")
	t.check(_direction_of(car) == -1.0 and car.travelling_vertically(),
			"and comes out heading back the way it came")
	# That it never reached the barrier is `off_the_road` above: ground a body stands on fails the
	# same check the pavement does, which is what *never drive through a barrier* means here.

## **A car that cannot turn *this frame* waits and asks again; it does not give up and spin round.**
##
## The lane a half turn lands in is the other side of the car's own carriageway, and a car standing
## on the landing is traffic that is going somewhere. Reversing on the spot instead is the last
## resort (`CrowdAgent._turn_round()`), and it is the manoeuvre the player sees as a car flipping
## round without moving — so it may only be reached from a state that waiting cannot mend.
##
## The scenario is the street about-face above with one car added, parked in the oncoming lane
## exactly where the arc would put this one down. Held there by the rig rather than by any rule: a
## real car would be driving, and what is being asked is what the planner does while the spot is
## taken.
func _test_a_car_waits_for_the_lane_its_half_turn_lands_in(t: TestRunner) -> void:
	_clear_the_holds()
	_bar_the_junction_band()
	var car := _place_a_car(true, 1.0)
	# Where the car will come to rest, and therefore where its half turn will land: its brake aims a
	# half turn plus the geometry's own slack short of the barrier, and the arc ends level with the
	# entry on the other lane. See `CarTurn.about_face()` — the semicircle moves the car across the
	# carriageway and not along it.
	var barrier := Lattices.across().start_px(_junction.y)
	var rests_at := barrier - TheCar.half_length(Vector2.DOWN) - CarTurn.about_face_reach(Lattices.up(), Lattices.game().ground_rule().drawn()) \
			- CarStrategy.TURN_ROOM_MARGIN
	# A car stood on the landing, in the oncoming lane, held there by a figure standing just ahead of
	# it: what stops a car in the game. The figure keeps its place until it is asked to go.
	var blocker := _place_a_car(true, -1.0, -1, 0.0, rests_at)
	var figure_at := Vector2(blocker.position.x,
			rests_at - TheCar.half_length(Vector2.DOWN) - CarStrategy.FIGURE_SETBACK - 2.0)
	# Joined beside the lane and stepped into it on the second frame. It is built standing its ground
	# (`stood_round`), so the separation pass keeps it in the lane whether or not it has moved.
	var figure := _a_figure(figure_at + Vector2(6.0, 0.0))
	# Put into the index before the car is ever asked, because `TrafficIndex` is rebuilt at the *end*
	# of a frame: a car that asks on the very first one reads an empty index and commits to a spot
	# the rig has already filled.
	RunCity.crowd(_city).space_out_the_traffic(STEP)

	var waited := false
	var flipped := false
	var turned := false
	for frame in int(round(14.0 / STEP)):
		if frame == 2:
			figure.place(figure_at)
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
		var facing := _direction_of(car)
		RunCity.crowd(_city).step(STEP)
		flipped = flipped or _direction_of(car) != facing
		if car.is_turning():
			turned = true
			break
		if not waited and car.speed() < Tuning.CAR_STOPPED_SPEED:
			# It is stopped at its aim point with the landing taken and it has not reversed. That is
			# the whole assertion; now let the lane clear and watch it take the arc it was refused.
			waited = true
			_city.map().unlist_move(figure)
	t.check(waited, "the car reached its aim point and waited for the lane its half turn lands in "
			+ "rather than finding it empty")
	t.check(not flipped, "it did not reverse on the spot while the landing was taken")
	t.check(turned, "and it took the arc once the lane cleared")
	_clear_the_holds()

## **A car near the place a half turn on a street running across lands holds the turn back, or keeps clear of it**, and
## each of the two things that ask for the room is held by a case of its own. Only the lane the car drives in is shut, by
## one body on its road tile at the junction's edge, so the lane the half turn lands in is open to a car that stands or
## drives in it. Where the turn would land is found by turning once alone; a car is then held there by putting it back
## on its place every frame.
##
## - **`CarStrategy._has_room_to_land()`**, behind: a car 66 to 70px behind the landing is nearer than the half turn's
##   body needs (`CarTurn.room_behind_landing()` more than the gap), so the turn waits. And ahead: a car 60px ahead is
##   inside the gap, so the turn waits.
## - **`Crowd._keep_room_for_the_turning()`**: a car that drives up the lane from 180px behind is braked to a headway
##   from the landing less that room, so its body never meets the turning one.
func _test_a_car_near_a_half_turns_landing_holds_it_or_keeps_clear(t: TestRunner) -> void:
	for direction: float in [1.0, -1.0]:
		var landing_along := INF
		for staged: Array in [["alone", 0.0], ["a car held 66px behind the landing", 66.0],
				["a car held 70px behind the landing", 70.0], ["a car held 60px ahead of the landing", -60.0],
				["a car driving up from 180px behind", 180.0]]:
			var label := "driving %s on a street running across, with %s" % [direction, staged[0]]
			var offset: float = staged[1]
			_clear_the_holds()
			var street := Lattices.game().streets(false)
			var line := CrowdLanes.lane_centre(street, _junction.y, CrowdLanes.road_lane(street, direction))
			var column := _junction.x * Lattices.up().period() + (0 if direction > 0.0 else Lattices.up().width() - 1)
			_stand_a_body_on([Vector2i(column, street.coordinate_at(line))] as Array[Vector2i])
			var turner := _place_a_car(false, direction)
			var other: CrowdAgent = null
			var held_at := Vector2.ZERO
			if staged[0] != "alone":
				var exit_line := _lane_line(false, -direction)
				var placed := RunCity.crowd(_city).add_recipe_actor("near-landing", CrowdAgent.Kind.CAR,
						Vector2(landing_along + direction * offset, exit_line), Vector2(-direction, 0.0),
						Tuning.CAR_SPEED.x, 7)
				t.check(placed["error"] == "", "%s: it is placed: %s" % [label, placed["error"]])
				if placed["error"] != "":
					continue
				other = placed["actor"]
				held_at = other.position
			var turned := false
			var overlapped := 0
			# A car held in place is waited for a few seconds; one that drives is watched through its turn.
			for frame in int(round((5.0 if offset < 100.0 and other != null else 8.0) / STEP)):
				if other != null and offset < 100.0:
					other.position = held_at
				RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(turner.position))
				RunCity.crowd(_city).step(STEP)
				if turner.is_turning():
					if other == null and not turned:
						landing_along = turner.turn_landing() * -direction
					turned = true
					overlapped += int(other != null and _bodies_cross(turner, other))
				elif turned:
					break
			if other == null:
				t.check(turned, "%s: the car turns round" % label)
			elif offset < 100.0:
				t.check(not turned, "%s: the turn waits" % label)
			else:
				t.check(turned and overlapped == 0, "%s: the bodies never overlap (%d frames)" % [label, overlapped])
	_clear_the_holds()

## Where the lane that drives `direction` along a street running across has its line, in the junction's corridor.
func _lane_line(vertical: bool, direction: float) -> float:
	var street := Lattices.game().streets(vertical)
	return CrowdLanes.lane_centre(street, _corridor(vertical), CrowdLanes.road_lane(street, direction))

## Whether the strike boxes of two cars overlap, each turned to its heading: the separating axis of two rectangles.
func _bodies_cross(one: CrowdAgent, other: CrowdAgent) -> bool:
	var half := Vector2(TheCar.half_length(Vector2.DOWN), TheCar.half_width(Vector2.DOWN))
	var between := other.position - one.position
	for body: CrowdAgent in [one, other]:
		var along := body.heading()
		for axis: Vector2 in [along, Vector2(-along.y, along.x)]:
			var reach := 0.0
			for car: CrowdAgent in [one, other]:
				var forward := car.heading()
				reach += absf(axis.dot(forward)) * half.x + absf(axis.dot(Vector2(-forward.y, forward.x))) * half.y
			if absf(axis.dot(between)) > reach:
				return false
	return true

## **And a car with no road either way stands still rather than shaking its head.**
##
## *(Playtest 76: "cars are still jumping around".)* A reversal swaps the lane a car belongs to
## without moving it, so the ordinary cross-steer then slides the body over to the other lane's
## centre — three pixels a frame, under every jump threshold there is, and from outside it is a car
## twitching between the two sides of the street. It repeats because the state that caused it is
## unchanged: a stub of carriageway shorter than a half turn is still a stub when the car is pointing
## the other way.
##
## So the last resort is refused where it cannot help, and the car does what any body with nowhere
## to go does — it stands, and leaves once nobody can see it go. The rig keeps the camera on it, so
## what is measured here is the standing rather than the leaving.
func _test_a_car_with_no_road_either_way_stands_rather_than_flickering(t: TestRunner) -> void:
	_clear_the_holds()
	var band := _junction.y * Lattices.across().period()
	var here := band - 4
	var stubs: Array[Vector2i] = []
	for step: int in [-2, 2]:
		for lane in Lattices.up().road_lanes():
			stubs.append(Vector2i(_junction.x * Lattices.up().period() + lane, here + step))
	_stand_a_body_on(stubs)
	# Standing in the middle of the stub, at rest: there is less than a half turn's road at either
	# end of it, which is the state being asked about rather than one to be driven into. Placed
	# there as the entry places a car, and brought to rest as a collision brings one (`crashed_into()`).
	var car := _place_a_car(true, 1.0, -1, 0.0,
			_city.map().grid().rows().middle_of(here))
	car.crashed_into()
	var facing := _direction_of(car)
	var lane_before := car.lane_key()
	var flips := 0
	var swings := 0.0
	var turned := false
	for frame in int(round(6.0 / STEP)):
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
		var was := _direction_of(car)
		var across := car.position.x
		RunCity.crowd(_city).step(STEP)
		if _direction_of(car) != was:
			flips += 1
		swings = maxf(swings, absf(car.position.x - across))
		turned = turned or car.is_turning()
	t.check(flips == 0,
			"a car with less than a half turn's road at either end stands rather than reversing "
			+ "where it stands (%d reversals in six seconds)" % flips)
	t.check(_direction_of(car) == facing and car.lane_key() == lane_before and not turned,
			"it keeps the heading and the lane it had, so nothing slides it across the carriageway")
	t.check(swings < 1.0, "and it does not drift across its own street (%.1fpx in a frame)" % swings)
	t.check(car.lane().strategy().has_nowhere_to_turn(),
			"the planner knows why, rather than the car merely being stuck")
	# Guards against a scenario that proved nothing: the stub really was short at both ends.
	t.check(band >= 0, "the rig had a junction band to build the stub against")

## **A car inside its leader with a barrier behind it goes back as far as the ground allows, on that
## frame, and is never shunted later.**
##
## The queue's resolve slides the follower back by the overlap, and refuses to slide it onto ground
## no car could be on. Refused whole, the pair stays inside each other and the overlap is paid in one
## jump on whichever later frame the leader has pulled far enough ahead for the full slide to be
## legal — a frame nobody chooses, so possibly one she is watching. On the morning that is the
## probe's `behind a car already there on the first frame` row: a car placed in the stub of road
## just past a barrier, unpacked on the second frame instead of before the first.
##
## The rig is two cars heading away from a barred junction, the follower a little past the barrier
## and the leader a fraction of a car's length in front of it. The first frame is the resolve; every
## frame after it may move the follower no further than it could drive in one.
func _test_a_car_against_a_barrier_is_not_shunted_later(t: TestRunner) -> void:
	_clear_the_holds()
	_bar_the_junction_band()
	var past_the_barrier := Lattices.across().end_px(_junction.y)
	# The follower is placed a little past the barrier and the leader a safe gap ahead of it; the
	# leader is then backed onto the follower by the same nudge the separation pass uses
	# (`nudge_back()`), which leaves it a fraction of a car's length in front.
	var follower := _place_a_car(true, 1.0, -1, 0.0, past_the_barrier + 40.0)
	var leader := _place_a_car(true, 1.0, -1, 0.0, past_the_barrier + 40.0 + 4.0 * TheCar.least_gap(Vector2.DOWN))
	leader.nudge_back(4.0 * TheCar.least_gap(Vector2.DOWN) - 20.0)
	for car: CrowdAgent in [follower, leader]:
		car.crashed_into()
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(follower.position))
	RunCity.crowd(_city).step(STEP)
	var first := follower.position.y
	t.check(first <= past_the_barrier + 1.0,
			"the frame the overlap arises, the follower goes back as far as the barrier lets it "
			+ "(%.1fpx past the barrier's edge)" % (first - past_the_barrier))
	t.check(not _city.map().is_obstructed(_city.map().world_to_tile(follower.position)),
			"and not onto it")
	var a_frames_travel := Tuning.CAR_SPEED.y * STEP + 0.01
	var worst := 0.0
	var leader_went := 0.0
	for frame in int(round(3.0 / STEP)):
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(follower.position))
		var was := follower.position
		RunCity.crowd(_city).step(STEP)
		worst = maxf(worst, was.distance_to(follower.position))
		leader_went = leader.position.y - past_the_barrier
	t.check(leader_went > TheCar.least_gap(Vector2.DOWN),
			"the leader drove clear of where a whole slide would have been legal (%.0fpx)"
			% leader_went)
	t.check(worst <= a_frames_travel,
			"and no frame after it moves the follower further than it could drive in one (worst "
			+ "%.1fpx, against %.1fpx)" % [worst, a_frames_travel])
	_clear_the_holds()

## Stands a body across both lanes of the junction band ahead, which is the barrier a car has to
## turn round short of.
func _bar_the_junction_band() -> void:
	var band := _junction.y * Lattices.across().period()
	var barred: Array[Vector2i] = []
	for offset in range(0, Lattices.across().width()):
		for lane in Lattices.up().road_lanes():
			barred.append(Vector2i(_junction.x * Lattices.up().period() + lane, band + offset))
	_stand_a_body_on(barred)

## An arm with a plug two tiles in is refused rather than turned into.
##
## The probe that picks an arm fires a single point seven tiles out and looks straight past a short
## plug — harmless when a car could reverse its heading wherever it stood, and a car parked in a
## cul-de-sac for the rest of the day now. What refuses it is the room the *exit* has to leave in.
func _test_a_plugged_arm_is_refused_rather_than_driven_into(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	_hold(_arm(false, -1.0))
	var plug: Array[Vector2i] = []
	var band := _junction.x * Lattices.up().period()
	for offset in range(Lattices.up().width(), Lattices.up().width() + 2):
		for lane in Lattices.across().road_lanes():
			plug.append(Vector2i(band + offset, _junction.y * Lattices.across().period() + lane))
	_stand_a_body_on(plug)
	var car := _place_a_car(true, 1.0)
	var watched := _watch(car, 12.0, true)
	var inside := 0
	for tile in plug:
		if _city.map().world_to_tile(car.position) == tile:
			inside += 1
	t.check(inside == 0, "the car never ends up inside the plug it could not have left")
	t.check(watched.turned, "it still makes a manoeuvre rather than standing there")
	t.check(_direction_of(car) == -1.0 or not car.travelling_vertically(),
			"and leaves by the arm that is open or by the way it came")
	_check_the_path(t, watched, "plugged arm")

## `LaneMover.heading()` is what everything downstream of a car reads — the strike box, the horn, the shadow
## and, once it is bound, the picture. So it has to be the direction the car is **actually** going,
## not the axis it belongs to, on every frame of a turn.
func _test_the_heading_is_the_direction_it_is_actually_travelling(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	_hold(_arm(false, -1.0))
	var car := _place_a_car(true, 1.0)
	var watched := _watch(car, 8.0)
	t.check(watched.turned, "the car turned, so there was a curve to measure")
	t.check(watched.worst_drift < deg_to_rad(6.0),
			"the reported heading is the direction it actually moved, all through the curve "
			+ "(worst %.1f°)" % rad_to_deg(watched.worst_drift))
	t.check(watched.worst_pace < 0.1,
			"and the speed it reports is the one it is seen to move at, the camera's shortening of a turn up the "
			+ "screen included (worst %.0f%% off)" % (watched.worst_pace * 100.0))

# ------------------------------------------------------- the rest of the traffic ---

## A turning car is still in the queue it came from, and the queue behind it still keeps a car's
## length. Nothing may be teleported to make that true: the separation pass refuses to slide a car
## that is on an arc, so what gives is the follower.
func _test_a_queue_keeps_its_distance_behind_a_turning_car(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	_hold(_arm(false, -1.0))
	var leader := _place_a_car(true, 1.0)
	var followers: Array[CrowdAgent] = []
	for i in 2:
		var follower := _place_a_car(true, 1.0, -1, float(i + 1) * TheCar.least_gap(Vector2.DOWN) * 1.6)
		followers.append(follower)
	var closest := INF
	var worst_jump := 0.0
	var turned := false
	for frame in int(round(10.0 / STEP)):
		var before: Array[Vector2] = []
		for car in followers:
			before.append(car.position)
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(leader.position))
		RunCity.crowd(_city).step(STEP)
		turned = turned or leader.is_turning()
		for i in followers.size():
			worst_jump = maxf(worst_jump, before[i].distance_to(followers[i].position))
		for i in followers.size():
			for j in range(i + 1, followers.size()):
				# One that has turned round drives back up the other lane, past the other.
				if followers[i].lane_key() == followers[j].lane_key():
					closest = minf(closest, followers[i].position.distance_to(followers[j].position))
	t.check(turned, "the leader turned while the queue was behind it")
	t.check(closest >= TheCar.half_length(Vector2.DOWN) * 2.0,
			"no two cars in the queue are inside each other (closest %.0fpx)" % closest)
	t.check(worst_jump <= TheCar.least_gap(Vector2.DOWN),
			"and nobody is moved more than its own length in a frame (worst %.0fpx)" % worst_jump)
	var moving := 0
	for car in followers:
		if car.speed() > Tuning.CAR_STOPPED_SPEED:
			moving += 1
	t.check(moving > 0, "the queue is not deadlocked behind the turn")

## **A car turning into a lane that already has traffic in it may not rearrange that traffic.**
## *(2026-09-12, [PLAYTEST-66](playtests/PLAYTEST-66.md): "a car doing a u-turn into a lane with
## traffic reset the other lane".)*
##
## The room a turn lands in is checked when the turn **commits**, which is a run-up plus a whole arc
## before the car is standing there, and the other lane keeps moving in the meantime. Landing on top
## of somebody then went to `Crowd.space_out_the_traffic()`'s front-to-back resolve, which can only
## move a body — and it compounds, so every car behind the newcomer is shunted by the overlap *plus*
## everything moved ahead of it. One arrival rearranges a whole queue.
##
## **The lane makes room by its own following rule**: while the booking stands, the nearest car
## behind it measures `gap_ahead` to the booked spot rather than to the next real car, so it eases
## off exactly as it would for anything else in front of it and the gap is open by the time the turn
## arrives. That is what is asserted first, because it is the mechanism; then the two properties a
## player can see — the incumbents keep their order and none of them ever moves further in a frame
## than a car can drive in one.
##
## **Both arms are left open and the queue is placed once the turn has booked a lane**, rather than
## the scenario choosing the arm. A car only ever turns because the way ahead is shut, so the ground
## *behind* a turn's landing is open road for an arm turn and is the blockage itself for an
## about-face — there is nowhere to stand a queue behind a half turn's landing. The code path is one
## and the same either way: `CarStrategy._land_the_turn()` merges, and `Crowd._keep_room_for_the_turning()` reads
## `LaneMover.turn_lane_key()` without caring which manoeuvre produced it.
func _test_a_turn_merges_into_a_lane_without_resetting_it(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	var turner := _place_a_car(true, 1.0)
	# The traffic in the lane the turn lands in is not known until the turn has been planned, so it
	# is put there once the turn has booked its lane (below).
	var queue: Array[CrowdAgent] = []

	# Close enough that the queue closes on the booked spot while the arc is still running, which is
	# the timing the whole defect lives in: free when the turn committed, taken when it arrived.
	var booked := INF
	for frame in int(round(6.0 / STEP)):
		if turner.is_turning() and turner.turn_lane_key() != turner.lane_key():
			booked = turner.turn_landing()
			for i in 3:
				queue.append(_place_a_car_in_lane(turner.turn_lane_key(),
						booked - 150.0 - float(i) * TheCar.least_gap(Vector2.DOWN) * 1.6))
			break
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(turner.position))
		RunCity.crowd(_city).step(STEP)
	t.check(booked != INF, "the car booked a place in a lane it was not already in")

	var worst_jump := 0.0
	var worst_backwards := 0.0
	var order := _queue_order(queue)
	var order_held := true
	var room_made := false
	var came_for_the_spot := false
	var landed := false
	# Long enough for the first of the queue to drive through the box, which it may reach first, and for the turn
	# after it: a box 192px wide asks four seconds of it and one of 288 px six.
	for frame in int(round(6.0 / STEP)):
		var before: Array[Vector2] = []
		var positions: Array[float] = []
		for car in queue:
			before.append(car.position)
			positions.append(car.queue_position())
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(turner.position))
		RunCity.crowd(_city).step(STEP)
		if turner.is_turning():
			var follower := _nearest_behind(queue, turner.turn_landing())
			if follower:
				var to_the_booking := turner.turn_landing() - follower.queue_position()
				room_made = room_made or absf(follower.lane().gap_ahead() - to_the_booking) < 0.5
				came_for_the_spot = came_for_the_spot or to_the_booking < TheCar.least_gap(Vector2.DOWN) * 2.0
		else:
			landed = landed or turner.lane_key() == queue[0].lane_key()
		for i in queue.size():
			worst_jump = maxf(worst_jump, before[i].distance_to(queue[i].position))
			worst_backwards = maxf(worst_backwards, positions[i] - queue[i].queue_position())
		order_held = order_held and _queue_order(queue) == order

	t.check(came_for_the_spot,
			"the queue really did close on the booked spot while the turn was still running, so "
			+ "this is the collision the player saw rather than a car turning into an empty street")
	t.check(room_made,
			"the car behind the booking keeps a headway to it, so the lane opens the gap by driving "
			+ "rather than by being rearranged when the turn arrives")
	t.check(landed, "the turn completed and the car took up the lane it had booked")
	# One frame's travel at the fastest a car in this rig is ever going. A shunt is a car's own
	# length or more; ordinary driving is three pixels.
	var a_frames_travel := Tuning.CAR_SPEED.y * STEP + 0.01
	t.check(worst_jump <= a_frames_travel,
			"no car already in that lane moves further in a frame than it could drive (%.1fpx "
			% worst_jump + "against %.1fpx)" % a_frames_travel)
	t.check(worst_backwards <= 0.01,
			"and none of them is pushed backwards at all to make room (%.2fpx)" % worst_backwards)
	t.check(order_held, "the queue keeps its order the whole way through")
	var tightest := INF
	for car in queue:
		tightest = minf(tightest, absf(car.queue_position() - turner.queue_position()))
	t.check(tightest >= TheCar.least_gap(Vector2.DOWN) - 1.0,
			"and the car that joined ends up a full gap clear of everybody that was already there "
			+ "(%.0fpx against %.0f)" % [tightest, TheCar.least_gap(Vector2.DOWN)])

## Places a car in the lane `key` names, at `at` on that lane's own queue axis, through the entry
## `_place_a_car()` takes. The lane is one a turn has just booked a place in, which the placement
## helper could not have known about before the turn was planned. `CrowdAgent.queue_position()` is
## `along * direction`, and therefore its own inverse for a direction of plus or minus one.
func _place_a_car_in_lane(key: int, at: float) -> CrowdAgent:
	var parts := LANE_KEYS.parts_of(key)
	var vertical: bool = parts[0]
	var direction := float(parts[3])
	var heading := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	var placed := RunCity.crowd(_city).add_recipe_actor("queued-%d" % RunCity.crowd(_city).agent_count(),
			CrowdAgent.Kind.CAR,
			CarTurn.world(vertical, at * direction, CrowdLanes.lane_centre(Lattices.game().streets(vertical), parts[1], parts[2])),
			heading, Tuning.CAR_SPEED.x, 7)
	assert(placed["error"] == "", "the queued car is placed: %s" % placed["error"])
	return placed["actor"]

## The car in `queue` closest behind `at` on its own lane's queue axis, or `null` when they are all
## in front of it. "Behind" is smaller, since `CrowdAgent.queue_position()` is signed so that ahead
## is larger.
func _nearest_behind(queue: Array[CrowdAgent], at: float) -> CrowdAgent:
	var found: CrowdAgent = null
	var closest := INF
	for car in queue:
		var behind := at - car.queue_position()
		if behind > 0.0 and behind < closest:
			closest = behind
			found = car
	return found

## The cars of a queue by their own queue positions, front first — the ordering the separation pass
## sorts on, read back so a test can say whether anybody overtook or was overtaken.
func _queue_order(queue: Array[CrowdAgent]) -> Array:
	var sorted: Array[CrowdAgent] = queue.duplicate()
	sorted.sort_custom(func(a: CrowdAgent, b: CrowdAgent) -> bool:
		return a.queue_position() > b.queue_position())
	var order: Array = []
	for car in sorted:
		order.append(car.get_instance_id())
	return order

## Two cars at one box, one turning across the other's path. The box is rationed, so the turn holds
## the whole of it until its tail is clear — and what the crossing car does is wait, not arrive.
func _test_two_cars_arriving_together_do_not_share_the_box(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	_hold(_arm(false, -1.0))
	var turner := _place_a_car(true, 1.0)
	# Placed on the open side of the box, which the entry accepts (the arm it comes along is held for
	# the scenario), then put level with the turner, so the box is decided rather than queued for.
	var crossing := _place_a_car(false, 1.0, -1, 0.0,
			Lattices.up().end_px(_junction.x) + 4.0 * Tuning.TILE_SIZE)
	crossing.lane().be_placed_along(Lattices.up().start_px(_junction.x) \
			- (Lattices.across().start_px(_junction.y) - turner.position.y))
	var closest := INF
	var turned := false
	for frame in int(round(12.0 / STEP)):
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(turner.position))
		RunCity.crowd(_city).step(STEP)
		turned = turned or turner.is_turning()
		closest = minf(closest, turner.position.distance_to(crossing.position))
	t.check(turned, "the turning car took the box")
	t.check(closest > TheCar.half_length(Vector2.DOWN) + TheCar.half_width(Vector2.DOWN),
			"and the crossing car never got inside it (closest %.0fpx)" % closest)
	t.check(turner.speed() > Tuning.CAR_STOPPED_SPEED
			or crossing.speed() > Tuning.CAR_STOPPED_SPEED,
			"neither of them is left waiting for the other for ever")

## The zebra is honoured on the way into a turn. A car brakes for somebody at the crossing, and the
## turn it has planned does not let it through early.
func _test_a_turning_car_still_gives_way_at_a_zebra(t: TestRunner) -> void:
	_clear_the_holds()
	_hold(_ahead_of(true, 1.0))
	_hold(_arm(false, -1.0))
	var car := _place_a_car(true, 1.0)
	var waiting := _kerbside_of(car)
	var wish := CrosswalkWish.new(_city.map())
	var stopped := false
	var on_the_paint := 0
	for frame in int(round(6.0 / STEP)):
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
		WishAt.tells(car, _city.map(), wish, waiting)
		RunCity.crowd(_city).step(STEP)
		if car.speed() < 1.0:
			stopped = true
		if stopped and _city.map().tile_type_at_world(car.position) \
				== GameEnums.TileType.CROSSING:
			on_the_paint += 1
	t.check(stopped, "a car with a turn planned still stops for somebody at the zebra")
	t.check(on_the_paint == 0, "and stops short of the paint rather than on it")
	WishAt.tells_of_nobody(car)
	var watched := _watch(car, 8.0)
	t.check(watched.turned and watched.finished, "then takes its turn once the crossing is clear")

## A signal decides the box where there is one, and a planned turn does not argue with it. The car
## may not be inside the junction while its own arm is red.
func _test_a_red_light_still_holds_a_car_that_is_turning(t: TestRunner) -> void:
	var signals := _city.traffic_signals()
	var box := Vector2i(_city.map().main_road_corridor(), _junction.y)
	t.check(signals != null and signals.is_signalled(box),
			"the spine's junction in the rig is signalled, so there is a light to meet")
	if signals == null or not signals.is_signalled(box):
		return
	_clear_the_holds()
	_hold(StreetNetwork.Segment.new(Lattices.game(), box, false).key())
	# Wound to the moment the spine's own arm goes red, so the car meets the light rather than
	# whichever phase the scenarios before it happened to leave running.
	var cycle := Tuning.signal_cycle_seconds(Lattices.across().period_px())
	for tick in int(round(cycle * 10.0)):
		signals.restart_cycle()
		signals.advance(float(tick) * 0.1)
		if signals.green_for(box, false):
			break
	var car := _place_a_car(true, 1.0, box.x)
	var waited_on_red := false
	var crept_in_on_red := 0
	var turned := false
	for frame in int(round(20.0 / STEP)):
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
		RunCity.crowd(_city).step(STEP)
		turned = turned or car.is_turning()
		var red := not signals.green_for(box, true)
		var inside := car.junction_occupied() == box
		if red and not inside and car.speed() < Tuning.CAR_STOPPED_SPEED:
			waited_on_red = true
		# Having waited, it may not then edge into the box while the light is still against it: the
		# signal decides the junction, and a car with a turn planned is not exempt from it.
		if red and inside and waited_on_red and not car.is_turning():
			crept_in_on_red += 1
	t.check(waited_on_red, "a car with a turn planned waits at a red light rather than taking it")
	t.check(crept_in_on_red == 0,
			"and does not edge into the box while the light is still against it (%d frames it did)"
			% crept_in_on_red)
	t.check(turned, "then takes the turn once it has the green")

## Out of bounds is a wall to everybody but a car on the spine, so a car heading for the edge turns
## at the last junction — the boundary case of the same rule a barrier exercises.
func _test_a_car_turns_at_the_last_junction_before_the_boundary(t: TestRunner) -> void:
	_clear_the_holds()
	# The outermost street that is an ordinary one, the map's corner: its last junction has one arm to
	# turn into, or an about-face. A spine is kept by its lights and a precinct has no carriageway for
	# a car, so those are skipped.
	var start := (StreetNetwork.junction_count().x - 1) * Lattices.up().period() - 4
	var corridor := CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.y) - 1
	while corridor > 1 and (corridor == _city.map().main_road_corridor()
			or _city.map().street_kind(false, corridor, start) != GameEnums.StreetKind.ORDINARY):
		corridor -= 1
	# Started in the last block before the edge, heading east at it.
	var car := _place_a_car(false, 1.0, corridor, 0.0,
			Lattices.up().start_px(StreetNetwork.junction_count().x - 1)
			- 4.0 * float(Tuning.TILE_SIZE))
	var watched := _watch(car, 10.0, true)
	t.check(watched.turned, "a car driving at the city boundary makes a manoeuvre at the last "
			+ "junction rather than driving off the map")
	_check_the_path(t, watched, "boundary")
	var extent := _city.map().world_size()
	t.check(car.position.x < extent.x and car.position.x > 0.0,
			"and is still inside the city afterwards")

# -------------------------------------------------------------------- the rig ---

## Every check a path owes, in one place: no jump, no snap, and no wheel off the carriageway.
func _check_the_path(t: TestRunner, watched: Manoeuvre, name: String) -> void:
	t.check(watched.worst_step <= Tuning.CAR_SPEED.y * STEP + 0.01,
			"%s: no frame of it moves the car further than its own top speed allows (%.2fpx)"
			% [name, watched.worst_step])
	t.check(watched.worst_swing <= deg_to_rad(20.0),
			"%s: and the heading sweeps rather than jumping (worst %.1f° in a frame)"
			% [name, rad_to_deg(watched.worst_swing)])
	t.check(watched.off_the_road == 0,
			"%s: the swept body stays on ground a car may drive over (%d frames it did not)"
			% [name, watched.off_the_road])

## Runs the whole crowd with this car in it, watching the one manoeuvre it makes.
##
## `over_the_kerb` is the about-face's own exemption — see
## `CarStrategy._the_ground_a_turn_sweeps_is_clear`. Everything else still has to be ground the car
## may stand on.
func _watch(car: CrowdAgent, seconds: float, over_the_kerb := false) -> Manoeuvre:
	var watched := Manoeuvre.new()
	var was_turning := false
	var started := 0.0
	for frame in int(round(seconds / STEP)):
		var before := car.position
		var facing := car.heading()
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
		RunCity.crowd(_city).step(STEP)
		var moved := before.distance_to(car.position)
		watched.worst_step = maxf(watched.worst_step, moved)
		watched.worst_swing = maxf(watched.worst_swing, absf(facing.angle_to(car.heading())))
		if moved > 0.5:
			var travelled := (car.position - before).normalized()
			watched.worst_drift = maxf(watched.worst_drift,
					absf(travelled.angle_to(car.heading())))
		if car.is_turning():
			# Only where the car is well off both axes: the frames either end of an arc are part arc and
			# part straight street, which the camera does not shorten alike.
			var seen_speed := car.velocity().length()
			var heading := car.heading()
			if seen_speed > 20.0 and absf(heading.x) > 0.2 and absf(heading.y) > 0.2:
				watched.worst_pace = maxf(watched.worst_pace, absf(moved / STEP - seen_speed) / seen_speed)
			if not was_turning:
				watched.turned = true
				started = float(frame) * STEP
			if not _the_body_is_on_drivable_ground(car, over_the_kerb):
				watched.off_the_road += 1
		elif was_turning:
			# **The first manoeuvre and no more.** A car that has turned round drives back up the
			# street it came from and may well have to turn again before the rig runs out of
			# seconds, and then every assertion about "the turn" is about whichever one happened
			# last.
			watched.finished = true
			watched.seconds = float(frame) * STEP - started
			return watched
		was_turning = car.is_turning()
	return watched

## Whether the whole strike box is on ground this car may drive over, sampled the same way the
## turn's own validation samples it.
func _the_body_is_on_drivable_ground(car: CrowdAgent, over_the_kerb: bool) -> bool:
	var forward := car.heading()
	var side := Vector2(-forward.y, forward.x)
	for a in 5:
		var along := lerpf(-1.0, 1.0, float(a) / 4.0)
		for b in 3:
			var across := lerpf(-1.0, 1.0, float(b) / 2.0)
			var tile := _city.map().world_to_tile(car.position
					+ forward * (along * TheCar.half_length(Vector2.DOWN))
					+ side * (across * TheCar.half_width(Vector2.DOWN)))
			if _city.map().is_closed(tile) or _city.map().is_obstructed(tile) \
					or _city.map().is_held_at(tile):
				return false
			if not _city.map().in_bounds(tile):
				return false
			if over_the_kerb:
				if not _city.map().is_street(tile):
					return false
			elif not Tile.is_road(_city.map().tile_at(tile)):
				return false
	return true

## A car of this suite's own, placed in a lane and pointed at `_junction`. The crowd is emptied
## first so that what the scenario measures is the scenario.
##
## `back` places it that many px further back down its lane than the usual run-up, which is how a
## scenario stands several cars in one lane: the entry refuses a car on top of another's queue.
## `at_along` puts it at that distance along its street instead.
func _place_a_car(vertical: bool, direction: float, corridor := -1, back := 0.0,
		at_along := INF) -> CrowdAgent:
	var street := _corridor(vertical) if corridor < 0 else corridor
	var lane := CrowdLanes.road_lane(Lattices.game().streets(vertical), direction)
	# Four tiles of run-up on the near side of the junction, which is far enough out to see the
	# blockage beyond it and near enough that the whole manoeuvre fits in a few seconds of rig.
	var band_index := _junction.y if vertical else _junction.x
	var crossing := Lattices.game().cross_streets(vertical)
	var along := crossing.start_px(band_index) - 4.0 * float(Tuning.TILE_SIZE) if direction > 0.0 \
			else crossing.end_px(band_index) + 4.0 * float(Tuning.TILE_SIZE)
	along -= direction * back
	if at_along != INF:
		along = at_along
	var heading := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	# The entry a task scene's pinned actor takes (`Crowd.add_recipe_actor()`): the lane, the
	# street under it and the traffic queue are checked as a rolled morning's are.
	var placed := RunCity.crowd(_city).add_recipe_actor("turner-%d" % RunCity.crowd(_city).agent_count(),
			CrowdAgent.Kind.CAR, CarTurn.world(vertical, along, CrowdLanes.lane_centre(Lattices.game().streets(vertical), street, lane)),
			heading, Tuning.CAR_SPEED.x, 7)
	assert(placed["error"] == "", "the scenario's car is placed: %s" % placed["error"])
	var car: CrowdAgent = placed["actor"]
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.position))
	return car

## A figure standing at `at` on the map's list of moves, the radius an event figure walks at
## (`EventInstance.FIGURE_RADIUS`) and one that is stood round: what a car stops behind. It stays
## until it leaves the list (`ProposedMoves.leave()`).
func _a_figure(at: Vector2) -> MoveProposal:
	var move := MoveProposal.new()
	move.use_body_radius(EventInstance.FIGURE_RADIUS)
	move.be_walked_round(true)
	_city.map().list_move(move, at)
	return move

## Which way along its street a car points once it is out of a turn: plus or minus one.
func _direction_of(car: CrowdAgent) -> float:
	var heading := car.heading()
	return heading.y if car.travelling_vertically() else heading.x

## Whether a car is in the lane on its own right for the way it points, on the street it is standing
## in: the lane `CrowdLanes.road_lane()` names, read off its lane key.
func _is_in_the_lane_on_its_right(car: CrowdAgent) -> bool:
	var vertical := car.travelling_vertically()
	var direction := _direction_of(car)
	var street := CrowdLanes.corridor_at(Lattices.game().streets(vertical), car.position.x if vertical else car.position.y)
	return car.lane_key() == LaneMover.make_lane_key(vertical, street,
			CrowdLanes.road_lane(Lattices.game().streets(vertical), direction), direction)

## The corridor a car travelling on this axis uses to reach `_junction`.
func _corridor(vertical: bool) -> int:
	return _junction.x if vertical else _junction.y

## The segment carrying straight on out of `_junction` along an axis.
func _ahead_of(vertical: bool, direction: float) -> Vector3i:
	var from := _junction if direction > 0.0 \
			else _junction - (Vector2i.DOWN if vertical else Vector2i.RIGHT)
	return StreetNetwork.Segment.new(Lattices.game(), from, not vertical).key()

## The segment leaving `_junction` along the crossing axis, on one side or the other.
func _arm(vertical: bool, direction: float) -> Vector3i:
	return _ahead_of(vertical, direction)

func _hold(key: Vector3i) -> void:
	_city.map().hold_segment(key, HeldStreets.Why.SEAL)

func _clear_the_holds() -> void:
	_city.map().clear_day_holds()
	RunCity.crowd(_city).clear()
	# The day's pockets (`CrowdPockets`) are refreshed by a tick, so a tick of no time lets the last
	# scenario's holds stop deciding which ground is a pocket the entry refuses.
	RunCity.crowd(_city).step(0.0)

## Somebody standing on the first zebra this car is coming up to: the pavement band of the
## crossing corridor, on the car's own line, which is the gesture the give-way rule answers.
func _kerbside_of(car: CrowdAgent) -> Vector2:
	var band := Lattices.across().start_px(_junction.y)
	return Vector2(car.position.x, band + float(Tuning.TILE_SIZE))

## A four-way junction of ordinary streets, away from the spine, the precincts and the edge — the
## plain case every scenario here wants, since a main road is kept by its lights and a precinct has
## no carriageway to turn on.
func _plain_junction() -> Vector2i:
	var count := StreetNetwork.junction_count()
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor():
				continue
			if _all_four_arms_are_plain(junction):
				return junction
	return Vector2i(-1, -1)

func _all_four_arms_are_plain(junction: Vector2i) -> bool:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			var key := _key_of(junction, vertical, direction)
			if not _city.map().has_street(key):
				return false
			var segment := _city.map().street_network().by_key(key)
			if _city.map().held_streets().has(segment.key()):
				return false
			var rect := segment.tile_rect()
			for tile: Vector2i in [rect.position, rect.end - Vector2i.ONE]:
				if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY:
					return false
	# And the box itself is road rather than a park or a precinct's paving.
	var centre := Vector2i(junction.x * Lattices.up().period() + Lattices.up().width() / 2,
			junction.y * Lattices.across().period() + Lattices.across().width() / 2)
	return Tile.is_road(_city.map().tile_at(centre))

func _key_of(junction: Vector2i, vertical: bool, direction: float) -> Vector3i:
	var from := junction if direction > 0.0 \
			else junction - (Vector2i.DOWN if vertical else Vector2i.RIGHT)
	return StreetNetwork.Segment.new(Lattices.game(), from, not vertical).key()
