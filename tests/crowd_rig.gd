extends RefCounted
## **The cases behind `test_crowd_traffic.gd`, `test_crowd_field.gd` and `test_crowd_streets.gd`; not
## a suite itself.** Each part runs the cases it owns in a city of its own, so no suite runs two
## minutes serial; the three together make every check the one suite made, and the `streets` part
## also holds the dark spine's case, which came from a suite of its own.
##
## The crowd as traffic: population, contact and the street hierarchy's own physics.
##
## It is simulation-bound (real `Crowd.step` seconds, not
## assertion volume), so no seed or day count here buys back time by shrinking. It keeps
## everything about the crowd as *traffic* -- how many are out, where they walk, what a contact
## or a strike costs, and the three-tier street hierarchy (ordinary / main / pedestrianised) that
## gives a route its shape. `test_crowd_closures_a.gd`, `_b.gd` and `_c.gd` keeps the other half: what the crowd does
## once a street is sealed, walled, bridged or tunnelled rather than plain open lattice.
##
## This runs against a real generated City, like `test_event_manager.gd`, because the
## interesting failures are geometric -- a walker that drifts into a park, a car that ends up
## on the pavement, a lane whose centre is a tile off. None of those are visible to a
## data-level test and a screenshot cannot judge whether they *always* hold.
##
## The relationships asserted here are the ones the design rests on. Values move during
## balancing; these must not.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const LANE_KEYS := preload("res://tests/lane_key_search.gd")
const DoorGround := preload("res://tests/door_ground.gd")
const SEED := 4242
const STEP := 1.0 / 60.0
## The rig of `test_crowd_bodies.gd`: agents placed on a straight stretch of this city's street through
## `Crowd.add_recipe_actor()`, the entry a task scene's pinned actors take.
const RIG := preload("res://tests/test_crowd_bodies.gd")
## How much faster than real time a long stretch of real physics frames runs (`Engine.time_scale`,
## restored after), so a few seconds of the crowd's own tick do not take a few seconds of the suite.
const FAST_SCALE := 8.0
## How many plain streets the wall street's density is compared with: the mean of their densities.
const PLAIN_STREETS_MEASURED := 3
## How long a street's walkers are counted after ten seconds of settling.
const COUNTED_SECONDS := 15.0
## How many crowds (each its own draw, `_rng()`) the wall street is measured with, the mean of them.
const WALL_STREET_CROWDS := 3

## The cities a morning is checked in: the ones the junction-overlap count failed on, where cars
## placed into a box a crossing car held made most of it.
const MORNING_CITIES := [4242, 4246, 4248, 4250, 4258, 4259]
## How long a morning is watched: past the second every car placed at speed has crossed its box.
const MORNING_FRAMES := 120

## The cities the spine's kerb case is asked on: ones whose first cars on the spine have a leader
## close ahead (4243, 4244, 4246) and one whose do not (4242).
const SPINE_CITIES := [4242, 4243, 4244, 4246]

var _city: City
var _rig: RIG = RIG.new()
## How many car samples the last `_spine_traffic()` took.
var _spine_samples := 0

## The three parts the suite is split into, each the cases it runs in the order the one suite ran
## them (the dark spine's last, which the suite it came from had alone). Each part stands in a
## city of its own, built over a run of its own.
const PARTS := {
	"traffic": [
		"_test_population_follows_the_act",
		"_test_a_walker_draws_its_own_answer_at_a_door",
		"_test_the_streets_empty_out_after_act_two",
		"_test_the_same_day_makes_the_same_crowd",
		"_test_walkers_stay_on_foot_and_cars_stay_on_the_road",
		"_test_a_close_pass_costs_and_a_wide_one_does_not",
		"_test_a_car_is_louder_and_carries_further_than_a_person",
		"_test_a_park_is_out_of_earshot_of_the_traffic",
		"_test_a_busy_street_never_lets_the_meter_fall",
		"_test_the_arterial_is_the_busiest_street",
		"_test_the_slowest_cars_horn_outruns_its_own_length",
		"_test_a_car_can_always_stop_for_a_zebra_it_can_see",
		"_test_the_horn_watches_further_than_the_strike_does",
		"_test_every_car_drives_on_its_own_right",
		"_test_the_strike_box_never_crosses_the_kerb",
		"_test_a_bump_costs_and_one_of_them_is_survivable",
		"_test_walking_into_somebody_displaces_and_startles_them",
		"_test_a_car_strikes_what_is_in_front_of_it_and_nothing_else",
		"_test_the_car_that_struck_her_is_known_in_the_call_that_ends_the_day",
		"_test_traffic_gives_way_at_a_crossing",
	],
	"field": [
		"_test_the_crowd_stays_in_the_field",
		"_test_the_crowd_does_not_bunch_against_the_wall",
		"_test_the_field_is_wider_than_the_screen",
		"_test_cars_do_not_drive_through_each_other",
		"_test_the_morning_is_unpacked_before_the_first_frame",
		"_test_the_morning_is_indexed_before_the_first_frame",
		"_test_held_cars_are_parked_and_let_back_in",
		"_test_held_cars_come_to_a_crosswalk_one_at_a_time",
		"_test_somebody_at_the_curb_lets_the_waiting_car_go",
		"_test_letting_the_cars_in_ends_the_crossing",
		"_test_a_refused_place_for_a_car_is_not_asked_for_again_at_once",
		"_test_a_patch_hold_parks_the_cars_out_of_sight_inside_it_only",
		"_test_a_car_let_in_on_the_tick_after_it_was_parked_is_in_the_traffic",
		"_test_cars_seated_for_the_shot_come_into_its_picture_and_a_cut_parks_every_car_in_one",
		"_test_ending_the_shots_seating_lets_go_of_its_cars_and_asks_the_shot_no_more",
		"_test_a_place_refused_is_not_asked_for_again",
		"_test_the_cars_of_the_shot_a_hold_takes_are_replaced",
		"_test_the_shots_walkers_are_on_the_way_and_the_day_keeps_its_count",
		"_test_a_morning_started_held_has_its_cars_parked",
		"_test_a_car_can_honour_the_headway_it_keeps",
		"_test_a_car_looks_before_it_turns",
		"_test_a_body_finds_what_stands_across_a_bucket_edge",
		"_test_the_traffic_index_is_emptied_every_frame",
		"_test_the_motion_skip_stops_an_agent_in_its_tracks",
		"_test_the_crowd_is_drawn_between_ticks_and_a_jump_is_not",
		"_test_the_morning_resolve_is_not_drawn_as_a_slide",
		"_test_a_walker_out_of_a_hut_is_drawn_from_where_it_comes_out",
	],
	"streets": [
		"_test_a_main_road_is_kept_by_its_lights",
		"_test_the_wave_meets_a_green",
		"_test_a_precinct_has_no_cars_in_it",
		"_test_a_precinct_stops_the_street_that_crosses_it",
		"_test_cars_do_not_enter_a_junction_they_cannot_leave",
		"_test_a_morning_puts_no_car_into_a_box_a_crossing_car_holds",
		"_test_a_placement_asks_the_box_the_negotiation_counts",
		"_test_nothing_walks_into_a_hard_blocker",
		"_test_a_walker_turned_into_a_corridor_lands_on_the_pavement_nearest_it_once_turned",
		"_test_a_dark_spine_keeps_moving",
	],
}

## Runs one part of `PARTS` in a city of its own and frees it.
func run_part(t: TestRunner, part: String) -> void:
	_stand_in_a_city(t, SEED)
	for case_name: String in PARTS[part]:
		await Callable(self, case_name).call(t)
	_city.free()

## A fresh city of `city_seed`'s, in a run of `SEED`'s, as `_city`.
func _stand_in_a_city(t: TestRunner, city_seed: int) -> void:
	var run := RunCity.started_run(SEED)
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	RunCity.build(_city, run, CityGenerator.generate(city_seed, Lattices.game()))

func _rng(day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd:%d:%d" % [SEED, day])
	return rng

## Runs the crowd forward. Stepped by hand rather than by the tree, so a suite can cover a
## minute of traffic without waiting a minute -- but a whole frame of it, separation pass
## included, because a crowd without one is not the crowd the game runs. See `Crowd.step`.
func _advance(seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		RunCity.crowd(_city).step(STEP)

# ------------------------------------------------------------------ population ---

func _test_population_follows_the_act(t: TestRunner) -> void:
	for day: int in [1, 5, 9, 13]:
		RunCity.crowd(_city).use_focus(null)
		RunCity.crowd(_city).start_day(day, _rng(day))
		var act := Tuning.act_for_day(day)
		t.check(RunCity.crowd(_city).agent_count()
				== Tuning.crowd_pedestrians(act) + Tuning.crowd_cars(act),
				"day %d (act %d) puts the act's whole population on the streets"
				% [day, act])

## M110: the three answers a walker may be given at a region door come out of the placement draw in
## the fractions `Tuning` pins.
##
## Asked through what the game asks. **The cut** is `WalkerStrategy.door_answer_for()`, which
## `draw_the_door_answer()` calls with the first roll of the walker's own stream: swept over evenly
## spaced rolls, its three answers come out in exactly the fractions the constants pin, so swapping
## two of them cannot pass. **The crowd's draw** is read off the walkers a few days put on the streets
## through `WalkerStrategy.door_is_shut()`, which the look-ahead asks: a walker that turns back at doors
## treats every door's street as shut, so the share of walkers a door is shut to is the share that
## turns back. The sample is every walker four days put on the streets, which is several hundred: the
## tolerance is wide enough that a correct draw cannot fail it by luck. The other two answers (walks
## through, is held) are told apart only at a hut, which no query answers, so their shares are the cut's
## alone.
const DOOR_ANSWER_TOLERANCE := 0.05

## A key no segment has, asked of a walker's `door_is_shut()` so that only its own answer can shut it.
const NO_SEGMENT := Vector3i(-7, -7, -7)

func _test_a_walker_draws_its_own_answer_at_a_door(t: TestRunner) -> void:
	var cut := {
		WalkerStrategy.DoorAnswer.HELD: 0,
		WalkerStrategy.DoorAnswer.PASSES: 0,
		WalkerStrategy.DoorAnswer.TURNS_BACK: 0,
	}
	var rolls := 1000
	for i in rolls:
		cut[WalkerStrategy.door_answer_for((float(i) + 0.5) / float(rolls))] += 1
	t.close_to(float(cut[WalkerStrategy.DoorAnswer.PASSES]) / float(rolls),
			WalkerStrategy.WALKER_DOOR_PASS_FRACTION,
			"WALKER_DOOR_PASS_FRACTION of the rolls give the answer to walk through a door", 0.002)
	t.close_to(float(cut[WalkerStrategy.DoorAnswer.TURNS_BACK]) / float(rolls),
			WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION,
			"WALKER_DOOR_TURN_BACK_FRACTION of them give the answer to turn back", 0.002)
	t.close_to(float(cut[WalkerStrategy.DoorAnswer.HELD]) / float(rolls),
			1.0 - WalkerStrategy.WALKER_DOOR_PASS_FRACTION
			- WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION,
			"and everybody else is held", 0.002)

	var walkers := 0
	var shut := 0
	for day: int in [1, 2, 5, 9]:
		RunCity.crowd(_city).use_focus(null)
		RunCity.crowd(_city).start_day(day, _rng(day))
		for agent: CrowdAgent in RunCity.crowd(_city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER:
				continue
			walkers += 1
			if agent.lane().strategy().door_is_shut(NO_SEGMENT):
				shut += 1
	t.check(walkers > 300, "there were walkers to ask (%d)" % walkers)
	var turning := float(shut) / float(maxi(1, walkers))
	t.check(absf(turning - WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION) < DOOR_ANSWER_TOLERANCE,
			"about WALKER_DOOR_TURN_BACK_FRACTION of the crowd's walkers turn back at a door, so a "
			+ "door's street is shut to that share (%.3f vs %.3f)"
			% [turning, WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION])

	# **The question is asked at the right moment, and only of a walker.** A pinned actor is placed from
	# its seed alone (`Crowd.add_recipe_actor()` with a speed left to roll): the walker's answer is the
	# first roll of that stream, and the speed it is then dealt is the second. A car's own answer is
	# never drawn -- the boom is what stops a car, and a car that spent a number here would turn
	# differently at every junction it has ever turned at -- so its speed is the stream's first roll.
	var run: Vector2i = _rig.a_straight_run(_city.map(), Lattices.across().block())
	t.check(run.x >= 0, "this city has a straight stretch of street to pin actors on")
	if run.x < 0:
		return
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	RunCity.crowd(_city).clear()
	var along := Lattices.px_at(Vector2(0, run.y + 2)).y
	var car_lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var walkers_placed := 0
	var cars_placed := 0
	var wrong_answers := 0
	var wrong_walker_speeds := 0
	var wrong_car_speeds := 0
	for seed_value in range(1, 41):
		var stream := RandomNumberGenerator.new()
		stream.seed = seed_value
		var first_roll := stream.randf()
		var second_draw := stream.randf_range(Tuning.PEDESTRIAN_SPEED.x, Tuning.PEDESTRIAN_SPEED.y)
		stream.seed = seed_value
		var first_draw := stream.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y)
		var walker := RunCity.crowd(_city).add_recipe_actor("walker-%d" % seed_value,
				CrowdAgent.Kind.WALKER, Vector2(CrowdLanes.walker_lane_centre(Lattices.up(), run.x, 0,
				Lattices.up().sidewalk_lanes()), along), Vector2.DOWN, -1.0, seed_value)
		if walker["error"] == "":
			walkers_placed += 1
			var pinned: CrowdAgent = walker["actor"]
			var turns_back := WalkerStrategy.door_answer_for(first_roll) \
					== WalkerStrategy.DoorAnswer.TURNS_BACK
			if pinned.lane().strategy().door_is_shut(NO_SEGMENT) != turns_back:
				wrong_answers += 1
			if not is_equal_approx(pinned.speed(), second_draw):
				wrong_walker_speeds += 1
		var car := RunCity.crowd(_city).add_recipe_actor("car-%d" % seed_value, CrowdAgent.Kind.CAR,
				Vector2(CrowdLanes.lane_centre(Lattices.up(), run.x, car_lane), along), Vector2.DOWN, -1.0,
				seed_value)
		if car["error"] == "":
			cars_placed += 1
			if not is_equal_approx((car["actor"] as CrowdAgent).speed(), first_draw):
				wrong_car_speeds += 1
		RunCity.crowd(_city).clear()
	t.check(walkers_placed > 30 and cars_placed > 30,
			"seeds pinned walkers and cars to ask (%d, %d)" % [walkers_placed, cars_placed])
	t.check(wrong_answers == 0,
			"a pinned walker's answer is the cut of the first roll of its seed (%d of %d differ)"
			% [wrong_answers, walkers_placed])
	t.check(wrong_walker_speeds == 0,
			"and it spent exactly that one roll on it: its speed is the second (%d of %d differ)"
			% [wrong_walker_speeds, walkers_placed])
	t.check(wrong_car_speeds == 0,
			"while no car spends a roll of its own stream on a door answer: its speed is the first "
			+ "(%d of %d differ)" % [wrong_car_speeds, cars_placed])

## The point of the number, not the number: from act III there is nobody left going out, and
## the city becomes an easier place to put a baby to sleep. If that ever inverts, the horror
## inverts with it.
func _test_the_streets_empty_out_after_act_two(t: TestRunner) -> void:
	for act in range(1, 5):
		t.check(Tuning.crowd_pedestrians(act) > 0 and Tuning.crowd_cars(act) > 0,
				"act %d has somebody on the streets" % act)
	t.check(Tuning.crowd_pedestrians(3) < Tuning.crowd_pedestrians(1) * 0.5,
			"act III is drastically emptier than act I, not merely quieter")
	t.check(Tuning.crowd_cars(3) < Tuning.crowd_cars(1) * 0.5,
			"act III's roads are drastically emptier too")
	t.check(Tuning.crowd_pedestrians(4) > Tuning.crowd_pedestrians(3),
			"act IV puts a little life back on the streets")

func _test_the_same_day_makes_the_same_crowd(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(4, _rng(4))
	_advance(6.0)
	var first: Array[Vector2] = []
	for agent in RunCity.crowd(_city).agents():
		first.append(agent.position)

	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(4, _rng(4))
	_advance(6.0)
	var same := true
	var agents := RunCity.crowd(_city).agents()
	for i in agents.size():
		if agents[i].position.distance_to(first[i]) > 0.01:
			same = false
	t.check(same, "the same day and seed rebuild the same crowd in the same places")

# -------------------------------------------------------------------- geometry ---

## Walkers belong on the pavement and cars on the carriageway, and they have to still be
## there after a minute of turning corners — the turn is where a lane change could put
## somebody through a wall.
func _test_walkers_stay_on_foot_and_cars_stay_on_the_road(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	_advance(60.0)

	var strays := 0
	var wrong_surface := 0
	for agent in RunCity.crowd(_city).agents():
		var tile := _city.map().world_to_tile(agent.position)
		if not _city.map().in_bounds(tile):
			continue  # Recycled agents legitimately sit just off the edge.
		var type := _city.map().tile_at(tile)
		if not Tile.is_walkable(type):
			strays += 1
		elif agent.lane().kind() == CrowdAgent.Kind.CAR:
			if not Tile.is_road(type):
				wrong_surface += 1
		elif Tile.is_road(type) and type != GameEnums.TileType.CROSSING:
			wrong_surface += 1
	t.check(strays == 0, "no agent has walked into a building (%d did)" % strays)
	t.check(wrong_surface == 0,
			"every walker is on foot and every car is on the road (%d were not)"
			% wrong_surface)

## The whole crowd is on the street lattice, so a park keeps its quiet. This is the
## structural half of "a park is quiet because nobody is in it".
##
## **Fifteen seconds, because what is read is one instant.** The advance is settling — the morning
## places everybody on their corridors and the first frames are them sorting themselves out — and
## fifteen seconds is several hundred pixels of walking, long enough that nobody is still standing
## where the day put them. The check is a single reading of the field at each park centre, so
## running the crowd three times as long collects no extra evidence for it.
func _test_a_park_is_out_of_earshot_of_the_traffic(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	_advance(15.0)
	for block in _city.map().calm_blocks_now():
		var centre := _city.map().tile_rect_to_world(Lattices.game().block_rect(block)).get_center()
		# Against what a park gives back rather than against the flat walking rate: calm ground
		# has a multiplier of its own, so the raw constant is a number that is never applied here.
		var calm_decay := Tuning.EXCITEMENT_DECAY_WALKING * _city.decay_multiplier(centre)
		t.check(RunCity.crowd(_city).sources().total_at(centre) < calm_decay,
				"the middle of park %s recovers faster than the traffic loads it (%.1f of %.1f)"
				% [block, RunCity.crowd(_city).sources().total_at(centre), calm_decay])

# ------------------------------------------------------------------- the floor ---

## Finding 9: passing a person barely moved the meter, so the crowd was scenery. It has to
## cost something up close — and it has to be avoidable, or the cost is not a decision.
## The pavement is two tiles, which is what makes "how close do I pass" a real choice.
##
## **What "up close" means is a contact, and no longer a near miss.** *(Playtest 63, the decay
## raised so the bar visibly falls on quiet ground: "excitement should go visibly down when no
## excitement source is around".)* The walking decay now outruns one person at arm's length, and
## that is the decision rather than a casualty of it — the player's sentence is that *no source
## around* should read as recovery, and a lone passer-by at the pavement's width is the nearest
## thing in the game to nobody. What still has to cost is a **contact**, which is the thing she
## did rather than the thing that walked past her, and a **crowded** pavement, which is several
## of them and is what `_test_a_busy_street_never_lets_the_meter_fall` measures.
##
## **The crowd's own numbers were deliberately left where they were.** Raising them to chase the
## decay would raise what crossing the main road costs with them, which is a different decision
## nobody made.
func _test_a_close_pass_costs_and_a_wide_one_does_not(t: TestRunner) -> void:
	t.check(Crowd.BUMP_INTENSITY > Tuning.EXCITEMENT_DECAY_WALKING,
			"walking into somebody (%.1f) outruns the walking decay (%.1f)"
			% [Crowd.BUMP_INTENSITY, Tuning.EXCITEMENT_DECAY_WALKING])
	t.check(CrowdExcitement.PEDESTRIAN_INTENSITY < Tuning.EXCITEMENT_DECAY_WALKING,
			"and one person at arm's length (%.1f) does not, so an empty pavement reads as "
			% CrowdExcitement.PEDESTRIAN_INTENSITY + "recovery (%.1f)" % Tuning.EXCITEMENT_DECAY_WALKING)

	var pavement := float(Lattices.game().sidewalk() * Tuning.TILE_SIZE)
	var wide := Field.falloff(pavement, CrowdExcitement.PEDESTRIAN_INTENSITY,
			Tuning.PEDESTRIAN_INNER_RADIUS, Tuning.PEDESTRIAN_OUTER_RADIUS)
	t.check(wide < CrowdExcitement.PEDESTRIAN_INTENSITY * 0.5,
			"giving somebody the width of the pavement costs less than half what standing "
			+ "against them does (%.1f of %.1f)" % [wide, CrowdExcitement.PEDESTRIAN_INTENSITY])
	t.check(Tuning.PEDESTRIAN_INNER_RADIUS < pavement,
			"the close-pass band is narrower than the pavement, so it can be walked around")

func _test_a_car_is_louder_and_carries_further_than_a_person(t: TestRunner) -> void:
	t.check(CrowdExcitement.CAR_INTENSITY > CrowdExcitement.PEDESTRIAN_INTENSITY,
			"a car is louder than a person")
	t.check(Tuning.CAR_OUTER_RADIUS > Tuning.PEDESTRIAN_OUTER_RADIUS,
			"a car is heard from further away than a person")
	t.check(Tuning.CAR_SPEED.x > Tuning.WALK_SPEED,
			"even the slowest car outpaces a walk, so a road cannot be strolled alongside")
	t.check(Tuning.CAR_SPEED.y <= Shipped.rows().by_id("fire_truck").speed(),
			"an emergency vehicle is still the fastest thing on the road")

## Finding 4, and the reason the crowd exists at all: a day must not be winnable by walking any
## old street. The floor that stops it is emergent — no single car outruns the walking decay, but
## on the arterial there is always another one — so this measures the street rather than asserting
## anything about one agent. The back streets must fail the same test, or there is nowhere to
## recover and no route worth choosing.
##
## Stated against the **walking** decay since playtest 07 made standing still settle nothing at
## all. It was the idle rate, which was the fastest of the three and was therefore the right
## reference for "she stops here and waits"; now that waiting is never a plan, the only question a
## street has to answer is what it costs to *walk down*, which is what a route is made of.
func _test_a_busy_street_never_lets_the_meter_fall(t: TestRunner) -> void:
	var arterial_at := CrowdLanes.arterial_pavement(_city.map())
	var quiet_at := _quietest_pavement()
	var arterial := _floor_on(arterial_at)
	var quiet := _floor_on(quiet_at)
	# **Each floor is priced against the decay on the ground it was measured on**, which is the
	# trap the balance skill names: the spine gives back
	# `EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER` of the walking rate and a back street gives back all
	# of it, so comparing both loads to the raw constant flatters one and libels the other. The
	# two questions are "does this street out-load what standing on it pays back" — and that is a
	# different number per street by design.
	var arterial_decay := Tuning.EXCITEMENT_DECAY_WALKING * _city.decay_multiplier(arterial_at)
	var quiet_decay := Tuning.EXCITEMENT_DECAY_WALKING * _city.decay_multiplier(quiet_at)

	t.check(arterial > arterial_decay,
			"walking the arterial loses ground on average (%.1f vs %.1f the spine gives back)"
			% [arterial, arterial_decay])
	# The other half of the same rule: the main road has to be expensive, not impassable, because
	# a street nobody can use is not a route decision.
	#
	# **Stated over the crossing now, not over the standing floor.** *(Playtest 13, finding 7.)*
	# It used to be `arterial < decay * 3`, and that is a proxy for the thing it cares about —
	# whether she can *get across* — measured by standing still on a street the design says to
	# cross. The two came apart the moment the spine got the traffic M41 always intended it to
	# have: the floor went over the ceiling while a crossing still cost about a sixth of the
	# meter. This is M35's lesson in the crowd's half of the game — **when a rule is about a
	# journey, state it over the walk and check it by walking.**
	# Hoisted, because it walks eight crossings with fifteen seconds of traffic between them and
	# calling it twice would put two minutes of simulation into a message string.
	#
	# Half the meter is where "not fatal" falls: a crossing that costs more than that can end a
	# day started in perfect health, and one that costs less always leaves her the room to get
	# back off the road and recover. It measures about 35 at act I density, so the spine is a
	# third of the meter to cross — which is a **soft block**, and is what finding 7 asked for in
	# its second half.
	var crossing := _crossing_the_main_road_costs()
	t.check(crossing < Tuning.METER_MAX / 2.0,
			"crossing the main road is expensive, not fatal (%.0f of %d)"
			% [crossing, Tuning.METER_MAX])
	t.check(quiet < quiet_decay,
			"a back street is somewhere she can recover (%.1f vs %.1f it gives back)"
			% [quiet, quiet_decay])
	# **And recovery she can see**, which is the whole of playtest 63: *"excitement should go
	# visibly down when no excitement source is around"*. Net-negative on paper was already true
	# and was the complaint — the bar fell at a fifth of the rate the ground gives back. Half is
	# the floor, not a measurement: what may not return is a quiet street whose crowd eats most of
	# its own recovery.
	t.check(quiet < quiet_decay * 0.5,
			"and visibly so — the crowd takes back less than half of it (%.1f of %.1f)"
			% [quiet, quiet_decay])
	t.check(arterial > quiet * 2.0,
			"the main road is not merely busier than a back street, it is a different place")

## A point on the pavement of whichever north-south corridor this city made the quietest.
func _quietest_pavement() -> Vector2:
	var quietest := 0
	for index in CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x):
		if CrowdLanes.busyness_for(_city.map(), true, index, true) < CrowdLanes.busyness_for(_city.map(), true, quietest, true):
			quietest = index
	var x := quietest * Lattices.up().period() + Lattices.game().sidewalk() - 1
	return _city.map().tile_to_world(Vector2i(x, _city.map().size_in_tiles().y / 2))

## The noise floor of a street, measured with the crowd **actually on it**.
##
## *(Playtest 13, and it is M44's lesson in the one test that pins the floor.)* This used to call
## `start_day(1, rng)` with no focus, which parks the field on the map centre — and then measured
## at `_quietest_pavement()`, which is whichever north-south corridor this city made quietest and is
##1968px from that centre on seed 4242. Measured: **zero agents within 400px**, so "a back street
## is somewhere she can recover" was 0.00 against a decay of 3.50 and "the arterial is a different
## place" was 7.58 against 0.00. Three of this test's four checks were passing against a street
## with nobody on it.
##
## The crowd is a population of the box around the player, so a floor is only a floor where she
## is standing. Focusing it is what makes the number mean anything: the same point reads 3.12
## rather than 0.00.
##
## **Thirty seconds, which is eighteen hundred samples of the street.** The number this returns is a
## mean, and the three checks it feeds compare it either to the decay or to the other street's
## floor — a factor of two apart at the nearest. A mean over eighteen hundred frames cannot move far
## enough to cross any of those bars by luck, and the minute this used to average over was buying
## precision no assertion here reads.
func _floor_on(at: Vector2) -> float:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), at)
	return _mean_excitement(at, 30.0)

## What a kerb-to-kerb crossing of the main road actually costs her, worst of eight attempts.
##
## Walked rather than asserted, and the **worst** rather than the mean, because the rule is about
## whether the road is passable at all — a mean crossing that is cheap and a worst one that ends
## the day is a road she cannot use, and the mean would hide it. **Eight attempts, which is the
## sample a worst case needs and does not shrink**; what shrank is the gap between them, from
## fifteen seconds to eight, because eight seconds is already more than the slowest car takes to
## clear a whole block (`CAR_SPEED.x` against a block and a street) so each crossing
## still meets a different road rather than the same eight cars.
##
## The ground's own decay is netted off inside the loop: the spine is `EXCITEMENT_DECAY_MAIN_ROAD_
## MULTIPLIER` ground, so what she pays is what the crowd loads minus what that ground gives back,
## and pricing it against the flat walking decay would flatter it by a third.
func _crossing_the_main_road_costs() -> float:
	var corridor := _city.map().main_road_corridor()
	var from_x := CrowdLanes.lane_centre(Lattices.up(), corridor, 0)
	var to_x := CrowdLanes.lane_centre(Lattices.up(), corridor, Lattices.up().sidewalk_lanes()[-1])
	var start := Vector2(from_x, Lattices.px_at(Vector2(0, _city.map().size_in_tiles().y / 2)).y)
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), start)
	var worst := 0.0
	for attempt in 8:
		for i in int(round(8.0 / STEP)):
			RunCity.crowd(_city).step(STEP)
		var walker := start
		var paid := 0.0
		var took := 0.0
		while walker.x < to_x and took < 12.0:
			walker.x += Tuning.WALK_SPEED * STEP
			RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(walker))
			RunCity.crowd(_city).step(STEP)
			paid += (RunCity.crowd(_city).sources().total_at(walker)
					- Tuning.EXCITEMENT_DECAY_WALKING * _city.decay_multiplier(walker)) * STEP
			took += STEP
		worst = maxf(worst, paid)
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(start))
	return worst

## Mean crowd excitement at a point over `seconds` of traffic. A single instant says nothing
## — the whole character of a street is how often the next car comes.
func _mean_excitement(at: Vector2, seconds: float) -> float:
	var total := 0.0
	var samples := 0
	for i in int(round(seconds / STEP)):
		RunCity.crowd(_city).step(STEP)
		total += RunCity.crowd(_city).sources().total_at(at)
		samples += 1
	return total / maxi(1, samples)

# -------------------------------------------------- bodies on the street (M19) ---
# The street's physics: a body is solid, the carriageway is lethal, and the zebra is a
# negotiation. These are the checks a screenshot cannot make — a strike box that reaches over
# the kerb kills people standing on the pavement, and it looks exactly like a fair death.

## The traffic fairness contract's end that test_tuning_fairness does not state: the horn arrives
## before the car does, at the slowest a car ever goes. The horn's length against the carriageway
## and the horn's watch are that suite's.
func _test_the_slowest_cars_horn_outruns_its_own_length(t: TestRunner) -> void:
	t.check(Tuning.CAR_SPEED.x * Tuning.car_horn_time(Lattices.game().widest_road_px()) > TheCar.half_length(Vector2.RIGHT) * 2.0,
			"even the slowest car sounds its horn from further off than its own length")

## Giving way has to be *visible from the kerb*, which means the braking starts well before
## the crossing rather than at it. Stated as a relationship so a faster car or a softer brake
## cannot quietly turn a courtesy into a screech.
func _test_a_car_can_always_stop_for_a_zebra_it_can_see(t: TestRunner) -> void:
	# Since M29 the target is the stop line, not the paint, so the setback is part of the room
	# a car needs. Without it the guarantee is about a place no car is aiming for any more.
	var worst := CarStrategy.braking_distance(Tuning.CAR_SPEED.y) + TheCar.footprint().stop_line_setback(false)
	t.check(Tuning.CAR_ZEBRA_SIGHT > worst,
			"a car sees a zebra %.0fpx out and needs %.0fpx to stop at the line"
			% [Tuning.CAR_ZEBRA_SIGHT, worst])
	# The approach has to *start* in sight of the kerb, or giving way is invisible until it has
	# already happened. Shaped by the gentle rate, not by `CAR_BRAKE` — with the hard rate the
	# onset of braking and the commit point are the same instant and no car ever stops.
	var eases_from := sqrt(2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE * Tuning.CAR_ZEBRA_SIGHT)
	t.check(eases_from >= Tuning.CAR_SPEED.y,
			"the fastest car eases off as the zebra comes into sight (%.0f against %.0f)"
			% [eases_from, Tuning.CAR_SPEED.y])
	t.check(CarStrategy.CAR_ZEBRA_APPROACH_BRAKE < Tuning.CAR_BRAKE,
			"and the approach is gentler than the brake it keeps in reserve")

## M191: the horn's own watch reaches further than the strike's, so a fast car sounds it before
## she is close enough to be run over rather than the watch clipping the warning short at
## `CAR_ZEBRA_SIGHT` the way it used to. A constants check alone (above) would still pass with
## the old gate restored, since it says nothing about which watch the loop actually reads — this
## drives the real `Crowd._physics_process`.
func _test_the_horn_watches_further_than_the_strike_does(t: TestRunner) -> void:
	var map := _city.map()
	var street: Vector2i = _rig.a_straight_run(map, Lattices.across().block())
	t.check(street.x >= 0, "this city has a straight stretch of street for a car to sound its horn on")
	if street.x < 0:
		return
	# The day is started and emptied, and one fast car is put on a carriageway of the stretch: the
	# crowd's own physics frames then run its player half (`_meet_the_player()`) against her.
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	RunCity.crowd(_city).clear()
	var lane: int = CrowdLanes.road_lane(Lattices.up(), 1.0)
	var agent: CrowdAgent = _rig.agent_on(_city, map, CrowdAgent.Kind.CAR, street.x, lane,
			Lattices.px_at(Vector2(0, street.y + 2)).y, 1.0, true, Lattices.up().sidewalk_lanes(),
			Tuning.CAR_SPEED.y)

	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	_city.add_child(rig)
	rig.set_physics_process(false)
	RunCity.simulation(_city).meet_her(rig)
	RunCity.crowd(_city).use_bus(EventBus)

	# Halfway between the two watches, so a few pixels of separation correction cannot land the
	# test on the wrong side of either.
	var watch := Tuning.car_horn_watch(Lattices.game().widest_road_px())
	var distance := Tuning.CAR_ZEBRA_SIGHT + (watch - Tuning.CAR_ZEBRA_SIGHT) * 0.5
	rig.global_position = agent.global_position + agent.heading() * distance
	t.check(Tile.is_road(map.tile_type_at_world(rig.global_position)),
			"she stands on the carriageway ahead of the car")
	# The first tick that sounds the horn: how far off she was. The physics frames the suite lets pass are not counted
	# on, since a frame that follows a long stretch of work runs several ticks to catch up.
	var first := {}
	var on_horn := func(_at: Vector2) -> void:
		if first.is_empty():
			first["distance"] = agent.global_position.distance_to(rig.global_position)
	EventBus.car_near_miss.connect(on_horn)
	for frame in 30:
		await _city.get_tree().physics_frame
		if not first.is_empty():
			break
	EventBus.car_near_miss.disconnect(on_horn)
	t.check(not first.is_empty() and first["distance"] > Tuning.CAR_ZEBRA_SIGHT
			and agent.mood().is_startled(),
			("a car %.0fpx off — beyond the strike's own watch (CAR_ZEBRA_SIGHT %.0fpx) but "
			+ "inside the horn's (%.0fpx) — sounds its horn")
			% [distance, Tuning.CAR_ZEBRA_SIGHT, watch])
	RunCity.simulation(_city).meet_her(null)
	rig.free()

## Playtest 05, finding 2: *"the cars are not consistently driving on the right side."* True, and
## derivable — the convention was stated over the lane *offset*, and the side of the road that
## offset lands on flips with the axis. Nothing in the suite could see it: separation, headway,
## capacity and noise are all true whichever side anybody drives on.
##
## So this is the test nobody wrote. For both axes and both directions, the lane a car is in
## has to be on that car's own right.
func _test_every_car_drives_on_its_own_right(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			var lane := CrowdLanes.road_lane(Lattices.game().streets(vertical), direction)
			t.check(CrowdLanes.road_direction(Lattices.game().streets(vertical), lane) == direction,
					"lane and direction are inverses (%s, %.0f)"
					% ["vertical" if vertical else "horizontal", direction])

			# Which way the car points, in screen coordinates, where Y is down.
			var heading := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
			# A driver's right, from that heading. Facing east (1,0) it is south (0,1).
			var right := Vector2(-heading.y, heading.x)
			# Which way the lane lies from the middle of the carriageway. A larger offset is a
			# larger cross-axis coordinate: further east on a vertical street, further south on
			# a horizontal one.
			var lanes := Lattices.game().streets(vertical).road_lanes()
			var middle := (lanes[0] + lanes[1]) * 0.5
			var cross_axis := Vector2(1.0, 0.0) if vertical else Vector2(0.0, 1.0)
			var lane_lies := cross_axis * signf(float(lane) - middle)
			t.check(lane_lies == right,
					"a %s car heading %.0f drives in the lane on its right"
					% ["vertical" if vertical else "horizontal", direction])

	# And the real crowd agrees with the rule, rather than the rule being true on its own.
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var checked := 0
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		checked += 1
		var heading := agent.heading()
		var right := Vector2(-heading.y, heading.x)
		var vertical := absf(heading.y) > absf(heading.x)
		var cross := agent.global_position.x if vertical else agent.global_position.y
		# The middle of the carriageway is the seam between the two road lanes, half a tile
		# past the centre of the lower one.
		var section := Lattices.game().streets(vertical)
		var corridor := CrowdLanes.corridor_at(section, cross)
		var middle := CrowdLanes.lane_centre(section, corridor, section.road_lanes()[0]) \
				+ Tuning.TILE_SIZE * 0.5
		var cross_axis := Vector2(1.0, 0.0) if vertical else Vector2(0.0, 1.0)
		t.check(corridor >= 0 and cross_axis.dot(right) * (cross - middle) > 0.0,
				"a live car at %s is on the right of its own carriageway"
				% agent.global_position)
	t.check(checked > 0, "and the day actually had cars on it")

## The one geometric mistake that would make the lethal car unfair: a box wide enough to
## reach over the kerb kills people who never stepped off it, and from the outside that is
## indistinguishable from a bug in the pavement.
func _test_the_strike_box_never_crosses_the_kerb(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		var street := Lattices.game().streets(vertical)
		var road_from := street.start_px(1) + street.px_of(street.road_start())
		for faces: float in [-1.0, 1.0]:
			var heading := Vector2(0.0, faces) if vertical else Vector2(faces, 0.0)
			var line := CrowdLanes.lane_centre(street, 1, CrowdLanes.road_lane(street, faces))
			var spare := minf(line - road_from, road_from + street.road_px() - line) - TheCar.half_width(heading)
			t.check(spare > 0.0, "on its lane's line, heading %s, a car's strike box stops %.1fpx short of the kerb"
					% [heading, spare])

## Finding 2: bumping into somebody has to cost something, and it has to be *avoidable*, or it
## is a toll rather than a decision. The second check is the one that keeps a crowded pavement
## playable: a crowd is expensive, one person is not.
func _test_a_bump_costs_and_one_of_them_is_survivable(t: TestRunner) -> void:
	# The jolt fades linearly over its duration, so the area under it is half the rectangle.
	var one := Crowd.BUMP_INTENSITY * Crowd.BUMP_DURATION * 0.5
	t.check(one < Tuning.EXCITEMENT_CALM_THRESHOLD,
			"one bump (%.0f) does not on its own freeze the meter (%.0f)"
			% [one, Tuning.EXCITEMENT_CALM_THRESHOLD])
	# Four rather than three since playtest 07, and the reason is the *mix* rather than the
	# difficulty: `falloff` grew a shoulder that milestone and roughly doubled what every event
	# is worth from a distance, so the crowd handed some of the day back to the authored content.
	# What has to stay true is the shape — one is survivable, a few in a row are not.
	t.check(one * 4.0 > Tuning.EXCITEMENT_CALM_THRESHOLD,
			"but walking through four people in a row does")
	# Ten, which a probe says is about what a forty-second walk straight down a busy pavement
	# collects. So the careless walk still ends the day and the careful one does not, which is
	# the ratio the crowd exists to create.
	t.check(one * 10.0 > Tuning.METER_MAX,
			"and a careless walk through a crowd still loses the day on its own")
	# The relationship that decides whether the crowd is a decision or a toll, and the one a
	# walking probe found the hard way. Pedestrian lanes are a tile apart, so the line to walk
	# is the midline between two of them — and at a contact radius of 18 there was no such
	# line anywhere on a two-tile pavement: walking the arterial cost eleven bumps in forty
	# seconds however carefully it was done. Under half a lane spacing there is one, and
	# holding it takes the same forty seconds down to two.
	var spacing := float(Tuning.TILE_SIZE) + CrowdLanes.SIDEWALK_LANE_SPREAD * 2.0
	t.check(Crowd.BUMP_RADIUS < spacing * 0.5,
			"there is a line between two pavement lanes with no contact on it (%.0f < %.0f)"
			% [Crowd.BUMP_RADIUS, spacing * 0.5])
	# **And it has to be wide enough to aim at.** *(M46, playtest 13 finding 1.)* The line is
	# `spacing - 2 * BUMP_RADIUS` across, and while the lanes sat on their tile centres that was
	# **four pixels** — something a player is occasionally on rather than something she can
	# choose — with 165 points of a hundred riding on it: measured over three seeds, forty seconds
	# down an arterial lane centre costs 15.3 contacts and the midline costs none.
	# `CrowdLanes.SIDEWALK_LANE_SPREAD` widens the *street* instead of narrowing the body, which is
	# the half of this that must not be traded away — `BUMP_RADIUS` is what makes a contact mean
	# walking into somebody.
	var clear_line := spacing - Crowd.BUMP_RADIUS * 2.0
	t.check(clear_line >= Tuning.PLAYER_BODY_RADIUS,
			"and it is wide enough to aim at rather than to land on (%.0fpx against a %.0fpx pram)"
			% [clear_line, Tuning.PLAYER_BODY_RADIUS])
	# The lanes it makes still have to be on the pavement. `WalkerStrategy._pavement_band` measures the
	# footway from the **tile** centres rather than from the lanes, so a spread of half a tile would
	# put somebody in a shopfront or off a kerb and nothing else in the suite would object.
	t.check(CrowdLanes.SIDEWALK_LANE_SPREAD < float(Tuning.TILE_SIZE) * 0.5,
			"a spread lane is still on the footway (%.0f of a %d tile)"
			% [CrowdLanes.SIDEWALK_LANE_SPREAD, Tuning.TILE_SIZE])

## The contact resolves as a *position*, so two bodies can never end up inside each other
## however fast she is going, and the person she walked into is the thing that gets loud --
## nothing outside `Baby` writes her excitement meter. See the invariant in CLAUDE.md.
##
## Run on the crowd's own physics frames, with a real `Stroller` handed to it as `main` hands her
## (`Crowd.use_player()`) standing 4px from a walker: the crowd's player half meets her every tick
## (`Crowd._meet_the_player()`), and what is read is what the game shows of a contact -- the bump
## the crowd announces (`EventBus.crowd_bumped`), the walker's `touching` and startle, where the walker
## stands, and where she is after her own step.
##
## **She stands still while the contact lasts** (her own step is off), as she did when the contact
## was called by hand, so only the walker's share of each separation lands; her own step is let run
## once the contact is over, which is what shows that she was shoved the other way.
func _test_walking_into_somebody_displaces_and_startles_them(t: TestRunner) -> void:
	var map := _city.map()
	var run: Vector2i = _rig.a_straight_run(map, Lattices.across().block())
	t.check(run.x >= 0, "there is a stretch of pavement to walk into somebody on")
	if run.x < 0:
		return
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	RunCity.crowd(_city).clear()
	var along := Lattices.px_at(Vector2(0, run.y + 4)).y
	var walker: CrowdAgent = _rig.agent_on(_city, map, CrowdAgent.Kind.WALKER, run.x, 0, along, 1.0)
	# Another on the next lane over, the width of a lane away from her, to be passed wide.
	var other: CrowdAgent = _rig.agent_on(_city, map, CrowdAgent.Kind.WALKER, run.x, 1, along, 1.0)
	var other_from := other.global_position
	var here := walker.global_position - Vector2(4.0, 0.0)
	var quiet := walker.mood().contribution_at(here)

	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	_city.add_child(rig)
	rig.global_position = here
	rig.set_physics_process(false)
	t.check(other.global_position.distance_to(here) > Tuning.BUMP_CLEAR_RADIUS * 1.5,
			"the other walker is a lane's width from her, well outside a contact")

	# What the walker is and what the crowd has done with it at the moment the bump is announced: the
	# announcement follows the push and the startle in the same call.
	var first := {}
	var bumps: Array[Vector2] = []
	var on_bump := func(at: Vector2) -> void:
		bumps.append(at)
		if first.is_empty():
			first["apart"] = walker.global_position.distance_to(at)
			first["startled"] = walker.mood().is_startled()
			first["loud"] = walker.mood().contribution_at(at)
			first["push"] = walker.global_position - at
	EventBus.crowd_bumped.connect(on_bump)
	RunCity.simulation(_city).meet_her(rig)
	RunCity.crowd(_city).use_bus(EventBus)
	var frames := 0
	while frames < 120 and (bumps.is_empty() or walker.is_touched()):
		await _city.get_tree().physics_frame
		frames += 1
	EventBus.crowd_bumped.disconnect(on_bump)
	RunCity.simulation(_city).meet_her(null)
	t.check(not first.is_empty(), "walking into somebody is announced")
	if first.is_empty():
		rig.free()
		return

	# They take the larger share of the separation and she takes the rest, so a contact moves
	# them both -- finding 2 asked for exactly that, and it is why a crowd is somewhere you get
	# pushed around rather than a wall you bounce off.
	t.close_to(first["apart"], 4.0 + (Tuning.BUMP_CLEAR_RADIUS - 4.0) * (1.0 - Crowd.BUMP_PLAYER_SHARE),
			"the person she walked into takes most of the separation", 0.01)
	# *(Playtest 07, finding 5.)* Resolved **past** the radius that releases the contact, not to
	# it. Resolving to it leaves the pair sitting on their own threshold, flickering across it and
	# firing a fresh jolt every other frame, which is the "instant death" the player reported.
	t.check(Tuning.BUMP_CLEAR_RADIUS > Crowd.BUMP_RADIUS,
			"a resolved contact is pushed past the radius that counts as touching")
	# Held against her -- she is not moving in this rig, so only the walker's share of each
	# separation lands -- the pair still converge on the clear radius and let go, and the
	# startle fires exactly **once** across the whole contact. The old code resolved to
	# `BUMP_RADIUS` itself, which is the release threshold, so the pair sat on it and re-fired
	# a fresh 26/s jolt every other frame for as long as she stayed there.
	t.check(not walker.is_touched() and frames < 120,
			"a contact she stands in ends by itself (%.1fpx apart)"
			% walker.global_position.distance_to(here))
	t.check(bumps.size() == 1, "and it startles them once, not once per frame (%d)" % bumps.size())
	t.check(first["startled"], "the person is startled")
	t.check(first["loud"] > quiet + Tuning.EXCITEMENT_DECAY_WALKING,
			"which is what reaches the baby -- a source on a body, not a write to the meter")
	# The property that actually matters: standing in somebody resolves rather than sticking.
	# A single frame does not clear the overlap, and it must not have to.
	t.check(walker.global_position.distance_to(here) >= Crowd.BUMP_RADIUS,
			"and a few frames of contact push them clear of each other (%d)" % frames)

	# She is pushed the other way: let her own step run, and she goes away from the walker.
	rig.set_physics_process(true)
	for i in 6:
		await _city.get_tree().physics_frame
	t.check((first["push"] as Vector2).x > 0.0 and rig.global_position.x < here.x - 0.5,
			"and she is pushed the other way (%s -> %s)" % [here, rig.global_position])
	rig.free()

	# A contact well outside the radius does nothing at all: the walker a lane over was never
	# touched, was not pushed across and was announced to nobody.
	t.check(not other.is_touched() and absf(other.global_position.x - other_from.x) < 1.0,
			"passing somebody wide is free, which is what makes it a choice")

## The lethal half. Checked directly rather than by walking a player into traffic, because the
## interesting cases are the ones that must *not* fire.
func _test_a_car_strikes_what_is_in_front_of_it_and_nothing_else(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var car := _first_of(CrowdAgent.Kind.CAR)
	t.check(car != null, "there is traffic on the roads")
	if not car:
		return
	var forward := car.heading()
	var across := Vector2(-forward.y, forward.x)
	var at := car.global_position

	var driving := car.speed()
	t.check(CarStrike.hits(at, forward, driving, at), "standing where the car is ends the day")
	t.check(not CarStrike.hits(at, forward, driving, at + forward * (TheCar.half_length(forward) + 4.0)),
			"standing beyond its bumper does not")
	t.check(not CarStrike.hits(at, forward, driving, at + across * (TheCar.half_width(forward) + 4.0)),
			"and neither does standing beside it")

	# A car halted at a zebra is scenery. Walking into one must never end the day, or giving
	# way would be a trap rather than a courtesy.
	t.check(not CarStrike.hits(at, forward, 0.0, at), "a car that has stopped cannot run anybody over")

## The strike ends the day in one synchronous call (`hard_fail_triggered`), and whoever ends the day
## asks the crowd which car it was in that call (`Crowd.car_that_struck_her()`), so a car is
## named before the signal goes out and none before a strike. Run on the crowd's own frames, with a
## real `Stroller` handed in as `main` hands her, standing where a driving car's centre is.
func _test_the_car_that_struck_her_is_known_in_the_call_that_ends_the_day(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(null)
	crowd.start_day(1, _rng(1))
	t.check(crowd.car_that_struck_her() == null, "no car has struck her at the start of a day")
	var car := _first_of(CrowdAgent.Kind.CAR)
	t.check(car != null, "there is traffic on the roads")
	if not car:
		return
	crowd.use_focus(FakeCrowdFocus.new(car.global_position))
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	_city.add_child(her)
	her.global_position = car.global_position
	her.set_physics_process(false)
	var told := {}
	var on_fail := func(reason: String) -> void:
		if told.is_empty():
			told["reason"] = reason
			told["striker"] = crowd.car_that_struck_her()
	EventBus.hard_fail_triggered.connect(on_fail)
	RunCity.simulation(_city).meet_her(her)
	crowd.use_bus(EventBus)
	var frames := 0
	while told.is_empty() and frames < 120:
		await _city.get_tree().physics_frame
		frames += 1
	EventBus.hard_fail_triggered.disconnect(on_fail)
	RunCity.simulation(_city).meet_her(null)
	t.check(not told.is_empty() and told["reason"] == "car_strike", "standing in a car ends the day")
	if not told.is_empty():
		var striker: CrowdAgent = told["striker"]
		t.check(striker != null and striker.lane().kind() == CrowdAgent.Kind.CAR,
				"and the car that did it is already named when the day ends")
		t.check(crowd.car_that_struck_her() == striker, "and stays named after it")
	crowd.start_day(1, _rng(1))
	t.check(crowd.car_that_struck_her() == null, "a new day names none")
	her.free()

## Finding 3: *"cars should stop at crossings when I am close."* A zebra is only the safe way
## over if the traffic honours it — otherwise it is paint, and the choice between crossing here
## and jaywalking there has one arm missing.
##
## **Ordinary streets only, since M41.** A main road's zebras are kept by the light rather than by
## the drivers, which is the difference between the two kinds of street and is checked by
## `_test_a_main_road_is_kept_by_its_lights` below. A car on the spine driving straight past
## somebody at the kerb is this suite watching the design work.
func _test_traffic_gives_way_at_a_crossing(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var tested := 0
	var pulled_away := 0
	var extent := _city.map().world_size()
	for agent in RunCity.crowd(_city).agents():
		if tested >= 3 or agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		if _street_of(agent) != GameEnums.StreetKind.ORDINARY:
			continue
		# Away from the edge, or the car is recycled mid-test and comes back somewhere else.
		var at := agent.global_position
		if at.x < 400.0 or at.y < 400.0 or at.x > extent.x - 400.0 or at.y > extent.y - 400.0:
			continue
		var crossing := _crossing_ahead_of(agent)
		if crossing == Vector2.INF:
			continue
		# And with nothing in the way beyond the zebra. A car with a barrier inside its own
		# lookahead is braking for that barrier and planning its way round it, so what it does once
		# the crossing clears is a statement about the barrier rather than about the zebra — and the
		# claim below is that the *courtesy* ends when the pedestrian steps off.
		if not _road_is_clear_ahead(agent):
			continue
		# And with no car standing in its lane short of the zebra: the rig steps the one car and never
		# the frame around it, so a car the morning put there stands there throughout, and the car under
		# test queues behind it wherever it happens to be rather than stopping for the zebra. Whether
		# the first cars of the morning have one is the draw's.
		if _a_car_stands_in_its_lane_before(agent, crossing):
			continue
		tested += 1
		# The crowd is a field around the player, and this rig has no player: without moving the
		# focus onto the car it is outside the box, recycles on the first frame, and every
		# measurement afterwards is of a different stretch of road. Two of the three cars this
		# test picks were doing exactly that, silently, since M27.
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(agent.global_position))
		var cruising := agent.speed()
		var wish := CrosswalkWish.new(_city.map())
		for tick in int(round(4.0 / STEP)):
			WishAt.tells(agent, _city.map(), wish, crossing)
			agent.step(STEP)
		t.check(agent.speed() < 1.0,
				"a car doing %.0f stops for somebody waiting at the zebra ahead" % cruising)
		# Playtest 05, finding 1: *where* it stops is the complaint, not whether. Aiming at zero
		# speed instead of at a place put it most of a block short — `CAR_ZEBRA_SIGHT` is nearly
		# four times the distance a car needs — or, if it noticed late, on the paint.
		# Measured to the **near edge of the paint**, which is what the car aims at, rather than to
		# the point the scan above happened to sample. A zebra is two tiles deep and the scan
		# starts far enough out to guarantee stopping room, so it can land on the far tile — which
		# made this read as a car stopping a hundred pixels short when it had stopped exactly
		# where it should. A test that measures a different thing from the code is a test that
		# fails when the map changes shape.
		t.check(_city.map().tile_type_at_world(agent.global_position)
				!= GameEnums.TileType.CROSSING, "and comes to rest off the paint, not on it")
		var gap := _distance_to_the_paint(agent)
		t.check(gap > 0.0 and gap < TheCar.footprint().stop_line_setback(agent.travelling_vertically()) + Tuning.TILE_SIZE,
				"and stops *at* the line rather than wherever the braking ran out (%.0fpx)"
				% gap)

		WishAt.tells_of_nobody(agent)
		_step(agent, 3.0)
		# Back to road speed, or down to turn speed if it has committed to a turn in the three
		# seconds since — a car easing into a junction it is turning at is not a car still waiting
		# for a pedestrian who has gone, which is the failure this is watching for. **A barrier it has
		# come up to since is a statement about the barrier**, for the reason the selection above gives,
		# so such a car is not asked: it happens because this rig steps the one car and never the frame
		# around it, so `TrafficIndex` stays the morning's — every car standing where `start_day()` put
		# it — and a turn round the barrier can find its landing taken by a car that in a running day
		# would long since have driven on.
		if not _road_is_clear_ahead(agent):
			continue
		pulled_away += 1
		var pulling_away := Tuning.CAR_TURN_SPEED if agent.is_turning() \
				else Tuning.CAR_SPEED.x * 0.5
		t.check(agent.speed() >= pulling_away * 0.99,
				"and pulls away again once the crossing is clear (%.0fpx/s)" % agent.speed())
	t.check(tested > 0, "at least one car had a zebra ahead of it to give way at")
	t.check(pulled_away > 0, "and at least one had a clear road to pull away down (%d of %d)"
			% [pulled_away, tested])

## Whether the road in front of a car is clear as far as it looks: none of the next
## `LaneMover.Lane.lookahead_tiles()` tiles along its lane is one its strategy cannot go on to
## (`LaneStrategy.cannot_go_on()`), the question the car's own look-ahead asks of each.
func _road_is_clear_ahead(agent: CrowdAgent) -> bool:
	var forward := agent.heading()
	var step_tile := Vector2i(roundi(forward.x), roundi(forward.y))
	var vertical := absf(forward.y) > 0.0
	var here := _city.map().world_to_tile(agent.global_position)
	for step in range(1, agent.lane().lookahead_tiles() + 1):
		if agent.lane().strategy().cannot_go_on(vertical, here + step_tile * step):
			return false
	return true

## Whether another car of the crowd stands in `agent`'s lane ahead of it, short of the far side of the
## zebra tile at `crossing`.
func _a_car_stands_in_its_lane_before(agent: CrowdAgent, crossing: Vector2) -> bool:
	var forward := agent.heading()
	var reach := (crossing - agent.global_position).dot(forward) + Tuning.TILE_SIZE
	for other in RunCity.crowd(_city).agents():
		if other == agent or other.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var offset := other.global_position - agent.global_position
		if absf(offset.cross(forward)) < 8.0 and offset.dot(forward) > 0.0 and offset.dot(forward) < reach:
			return true
	return false

## Distance from a car's centre to the near edge of the first zebra in front of it, walked tile by
## tile the way the car walks it. `INF` when there is none within sight.
func _distance_to_the_paint(agent: CrowdAgent) -> float:
	var forward := agent.heading()
	var step_tile := Vector2i(roundi(forward.x), roundi(forward.y))
	var here := _city.map().world_to_tile(agent.global_position)
	for step in range(0, ceili(Tuning.CAR_ZEBRA_SIGHT / float(Tuning.TILE_SIZE)) + 1):
		var tile := here + step_tile * step
		if _city.map().tile_at(tile) != GameEnums.TileType.CROSSING:
			continue
		var vertical := absf(forward.y) > 0.0
		var along: int = tile.y if vertical else tile.x
		var edge: int = along + (0 if (forward.y if vertical else forward.x) > 0.0 else 1)
		var at: float = agent.global_position.y if vertical else agent.global_position.x
		var line := _city.map().grid().rows() if vertical else _city.map().grid().columns()
		return (line.start_of(edge) - at) * (1.0 if (forward.y if vertical else forward.x) > 0.0 else -1.0)
	return INF

## What kind of street an agent is travelling down right now.
func _street_of(agent: CrowdAgent) -> GameEnums.StreetKind:
	return _city.map().street_kind_at(agent.travelling_vertically(),
			_city.map().world_to_tile(agent.global_position))

# ------------------------------------------------ the shape of the city (M41) ---
# Playtest 11, finding 7: *"we need a separation between easy-to-navigate road and heavily
# trafficked and pedestrianised road."* Three kinds of street where there was one, and the tests
# below are the ones that say the kinds are a **difference** rather than three names for the same
# street. None of them asserts a value; all of them assert what a kind promises.

## **A main road is kept by its lights, not by its drivers.** That is the whole content of the
## distinction: an ordinary crossing is a negotiation with somebody who can see you, and a
## signalled one is a wait with a known end. If traffic on the spine also gave way at the kerb,
## the signals would be scenery on top of a courtesy that was already sufficient.
func _test_a_main_road_is_kept_by_its_lights(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	# **Where the spine runs is a fact about this city, not a constant.** *(Playtest 14: "I have
	# the feeling the main road is now always left to home — it should move around more.")* It was
	# always the middle corridor, so this used to assert `main_road == arterial_index`, which is
	# the shape M46 found in `CrowdLanes._busyness`: a question about a city answered from a
	# constant. What is worth pinning is that it is somewhere a main road can *be*.
	var spine := _city.map().main_road_corridor()
	var corridors := CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x)
	t.check(spine >= 3 and spine <= corridors - 4,
			"the spine leaves a city on both sides of it (corridor %d of %d)" % [spine, corridors])
	t.check(CrowdLanes.busyness_for(_city.map(), true, spine, true) == CrowdLanes.ARTERIAL_CAR_BUSYNESS,
			"and the busiest street and the main road are the same street")
	t.check(_city.traffic_signals().is_signalled(Vector2i(spine, 3)),
			"every junction on the spine is signalled")
	t.check(not _city.traffic_signals().is_signalled(Vector2i(spine + 1, 3)),
			"and a junction of two ordinary streets is not")

	# A car on the spine, with somebody standing at the zebra it is coming to, does not slow for
	# them. It is stated over the car's own give-way probe rather than by walking one, because the
	# thing being asserted is that the probe never fires at all.
	#
	# **Asked on several cities, because which car a city puts first on the spine is chance.** A
	# car with another close ahead is held back by the car-following rule (it keeps
	# `CAR_HEADWAY_TIME` of road), which is a leader and not the zebra, so only a car with a free
	# road to its cruising speed says anything about the zebra.
	_city.free()
	for city_seed: int in SPINE_CITIES:
		_stand_in_a_city(t, city_seed)
		var tested := _spine_cars_ignore_the_kerb(t)
		t.check(tested > 0, "city %d had a car on the spine with a zebra ahead and a free road (%d)"
				% [city_seed, tested])
		_city.free()
	_stand_in_a_city(t, SEED)

## How many cars of this city's spine were put to the kerb question, each checked: somebody
## waiting at the zebra ahead does not slow it.
##
## **Focused on the spine to find one.** *(Playtest 14.)* The crowd is a population of the box
## around her, and a day opened with no focus parks the box on the middle of the map, which found
## cars on the spine only for as long as the spine *was* the middle corridor. A car with a leader
## inside its following distance is not asked: the leader slows it whatever stands at the kerb.
func _spine_cars_ignore_the_kerb(t: TestRunner) -> int:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), CrowdLanes.arterial_pavement(_city.map()))
	var tested := 0
	for agent in RunCity.crowd(_city).agents():
		if tested >= 2 or agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		if _street_of(agent) != GameEnums.StreetKind.MAIN:
			continue
		var crossing := _crossing_ahead_of(agent)
		if crossing == Vector2.INF:
			continue
		var cruising := agent.speed()
		if (agent.lane().gap_ahead() - TheCar.least_gap(agent.heading())) / Tuning.CAR_HEADWAY_TIME < cruising:
			continue
		tested += 1
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(agent.global_position))
		agent.lane().find_no_junction_to_hold_at()
		var wish := CrosswalkWish.new(_city.map())
		for tick in int(round(2.0 / STEP)):
			WishAt.tells(agent, _city.map(), wish, crossing)
			agent.step(STEP)
		t.check(agent.speed() > cruising * 0.9,
				"a car on the spine does not give way to somebody at its zebra (%.0f to %.0f)"
				% [cruising, agent.speed()])
	return tested

## The wave meets a green. The side street's green against the walk across, and the amber against the box
## it clears, are test_tuning_fairness's.
func _test_the_wave_meets_a_green(t: TestRunner) -> void:
	# This used to assert that the cycle is an even multiple of the travelling time,
	# on the grounds that it "lets both directions progress" — which is the condition upside down
	# and was true of an arrangement that has never existed. *(M46.)* The property that is real is
	# behavioural, so it is walked rather than restated: a car holding the progression speed down
	# the spine **the way the wave runs** meets a green at every junction it comes to. The other
	# direction is at chance and cannot be rescued on this geometry — see
	# `Tuning.SIGNAL_PROGRESSION_BLOCKS`, which carries the derivation.
	# A set of lights of its own, so the walk leaves the city's clock where the crowd has it.
	var signals := TrafficSignals.new(_city.map())
	var travel := Tuning.signal_travel_seconds(Lattices.across().period_px())
	var greens := 0
	var arrivals := 0
	for departure in 12:
		signals.restart_cycle()
		signals.advance(float(departure) / 12.0 * Tuning.signal_cycle_seconds(Lattices.across().period_px()))
		# Start where the wave has just turned green for this junction, which is what a car that
		# has already joined the platoon has done. Bounded rather than `while green_for(...)`,
		# because a suite that spins prints nothing at all and reads as a hang rather than a
		# failure — see `run_tests.gd`.
		for tick in int(Tuning.signal_cycle_seconds(Lattices.across().period_px()) / 0.01) + 1:
			if signals.green_for(Vector2i(_city.map().main_road_corridor(), 8), true):
				break
			signals.advance(0.01)
		for hop in 6:
			signals.advance(travel)
			arrivals += 1
			if signals.green_for(Vector2i(_city.map().main_road_corridor(), 8 - hop - 1), true):
				greens += 1
	t.check(greens == arrivals,
			"a car in the platoon never meets a red going the way the wave runs (%d of %d)"
			% [greens, arrivals])

## **A precinct has no cars in it.** Not few: none. The tile map alone cannot enforce it — a
## pedestrianised corridor is paved end to end, so every tile of it says "street" — so this is
## the check that the corridor kind is actually reaching the two places a car picks a road.
func _test_a_precinct_has_no_cars_in_it(t: TestRunner) -> void:
	# **Whichever axis this city put its inland precinct on.** *(Playtest 14.)* This used to require
	# a north-south one and stand in it, which was never a rule — one precinct is the shore, which
	# is always east-west, and the other is inland *on either axis*. Seed 4242 happened to roll a
	# vertical one for eleven milestones, and moving the main road (which draws from the same city
	# stream) rolled it the other way. A fixture that only exists on one seed is not a fixture.
	t.check(not _city.map().precinct_stretches().is_empty(), "this city has a precinct to build a field around")
	var chosen: Vector4i = _city.map().precinct_stretches()[_city.map().precinct_stretches().size() - 1]
	var vertical := chosen.x == 1

	# Built around one, so the field is looking at it rather than at the middle of the map.
	var street := Lattices.game().streets(vertical)
	var along := Lattices.game().cross_streets(vertical).end_of((chosen.z + chosen.w) / 2)
	var across := street.start_of(chosen.y) + street.width() / 2
	var at := _city.map().tile_to_world(Vector2i(across, along) if vertical
			else Vector2i(along, across))
	# Twenty seconds, because what is read below is the single frame this leaves behind — the
	# advance is there to let the morning's placement disperse and to give the divert rule a few
	# hundred junctions to have refused, not to accumulate evidence. Its sibling below counts every
	# second and is the one that watches over time.
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), at)
	_advance(20.0)

	# **An intruder is a car on ground no axis lets it drive on, not a car whose tile is inside the
	# span.** *(Corrected under M51.)* A span covers the junctions between its blocks, and a car
	# crossing the precinct on a north-south street drives through those junctions perfectly
	# legally — sixteen of them do in this forty-five seconds, measured. Asking `street_kind_at`
	# about the *precinct's* axis calls every one of them an intruder, and the assertion only
	# passed because none of them happened to be inside a junction on the frame it sampled. A
	# change to the crowd's divert rule moved the timing by a few frames and one was, which is a
	# test that has been true by luck for eleven milestones failing for a reason that has nothing
	# to do with what it is about.
	var intruders := 0
	var walkers := 0
	for agent in RunCity.crowd(_city).agents():
		var tile := _city.map().world_to_tile(agent.position)
		if not _city.map().in_bounds(tile):
			continue
		if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.PEDESTRIAN:
			continue
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			walkers += 1
		elif not _city.map().is_driveable_at(true, tile) \
				and not _city.map().is_driveable_at(false, tile):
			intruders += 1
	t.check(intruders == 0, "no car is standing where no street lets it drive (%d were)"
			% intruders)
	t.check(walkers > 0, "and the pavement it replaced the road with has people on it (%d)"
			% walkers)

## **A precinct stops the street that only crosses it, too.** `CityMap.is_driveable_at` used to
## ask only the axis a car was travelling on, so a car on an *ordinary* street that crosses a
## precinct's corridor internally was told the crossing was open — the box read as carriageway to
## the crossing street even though the precinct's own axis had already refused it.
##
## Found rather than assumed: the first internal junction inside a span whose crossing corridor is
## not itself a precinct (two precincts crossing is the M53 case already shipped, and a different
## box). Skips cleanly if this seed has none, but `SEED` is fixed for the whole suite and is known
## to have one — see `docs/DECISIONS.md` if that ever stops being true.
func _test_a_precinct_stops_the_street_that_crosses_it(t: TestRunner) -> void:
	var map := _city.map()
	var box := Rect2i()
	var found := false
	for span in map.precinct_stretches():
		var vertical: bool = span.x == 1
		for block in range(span.z, span.w):
			var street := Lattices.game().streets(vertical)
			var crossing_kind := map.street_kind(not vertical, block + 1,
					street.start_of(span.y) + street.width() / 2)
			if crossing_kind == GameEnums.StreetKind.PEDESTRIAN:
				continue
			box = Lattices.game().box_rect(Vector2i(span.y, block + 1) if vertical \
					else Vector2i(block + 1, span.y))
			found = true
			break
		if found:
			break
	t.check(found, "this city has an ordinary street crossing a precinct internally")
	if not found:
		return

	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), map.tile_to_world(box.get_center()))
	var intruders := 0
	for _tick in 45:
		_advance(1.0)
		for agent in RunCity.crowd(_city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			if box.has_point(map.world_to_tile(agent.position)):
				intruders += 1
	t.check(intruders == 0,
			"no car ever stands in the box where an ordinary street meets a precinct (%d did)"
			% intruders)

## **Cars do not enter a junction they cannot leave.** *(Playtest 11, finding 7: "cars overlap on
## intersections — they should not go somewhere if they will run into another car.")*
##
## The M38 test above is about a *lane* and it passes either way, which is the whole reason this
## one had to be written separately: a lane is a queue and a junction is a **box**, and two cars
## on crossing arms can each have a clear lane ahead while both are about to be in the same box.
## Measured before the rule, over ninety seconds of the arterial: **3,776 overlapping
## crossing-axis pairs, one in half of all frames, the deepest 39px into a 40px footprint.**
##
## Stated as a rate rather than as zero, because the commit rule is deliberate: a car too close to
## stop carries on, which is the only safe thing it can do and is what makes a collision an
## accident rather than a routine outcome. What must not come back is the routine outcome.
func _test_cars_do_not_enter_a_junction_they_cannot_leave(t: TestRunner) -> void:
	var focus := CrowdLanes.arterial_pavement(_city.map())
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), focus)
	var frames := 0
	var overlapping := 0
	for i in int(60.0 / STEP):
		RunCity.crowd(_city).step(STEP)
		frames += 1
		overlapping += _crossing_pairs_inside_each_other()
	t.check(overlapping < frames / 20,
			"two cars are almost never inside each other in a junction (%d in %d frames)"
			% [overlapping, frames])

## How many pairs of cars from crossing arms stand inside one junction box and inside each other
## this frame: the measure of *Cars do not enter a junction they cannot leave*.
func _crossing_pairs_inside_each_other() -> int:
	var boxes: Dictionary[Vector2i, Array] = {}
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var junction := agent.junction_occupied()
		if junction.x < 0:
			continue
		if not boxes.has(junction):
			boxes[junction] = [] as Array[CrowdAgent]
		var occupants: Array = boxes[junction]
		occupants.append(agent)
	var pairs := 0
	for junction: Vector2i in boxes:
		var here: Array[CrowdAgent] = boxes[junction]
		for a in here.size():
			for b in range(a + 1, here.size()):
				if here[a].heading().dot(here[b].heading()) != 0.0:
					continue
				if here[a].global_position.distance_to(here[b].global_position) \
						<= TheCar.half_length(Vector2.DOWN) + TheCar.half_width(Vector2.DOWN):
					pairs += 1
	return pairs

## **A placement looks at the box, so a count on one city is a count on every city.** The rate above
## failed on about four cities in ten (round-plover): nine in ten of the overlapping frames were a car
## *put* into a box a crossing car held (the morning's draw, which does not consult the cars it has
## placed, or a recycle), not a car that drove in. A city's junctions decide how often a draw lands in
## one, so the bound said something about the city. Stated over the morning of the cities it
## failed on, where the draw alone decides: no pair inside each other, ever, in the frames before a
## recycle could be the cause. Each of these failed with 100 to 190 overlapping frames in its first
## 120 before the draw looked.
func _test_a_morning_puts_no_car_into_a_box_a_crossing_car_holds(t: TestRunner) -> void:
	_city.free()
	var worst := 0
	var worst_seed := 0
	for city_seed: int in MORNING_CITIES:
		_stand_in_a_city(t, city_seed)
		RunCity.crowd(_city).use_focus(null)
		RunCity.crowd(_city).start_day(1, _rng(1), CrowdLanes.arterial_pavement(_city.map()))
		var overlapping := _crossing_pairs_inside_each_other()
		for _frame in MORNING_FRAMES:
			RunCity.crowd(_city).step(STEP)
			overlapping += _crossing_pairs_inside_each_other()
		if overlapping > worst:
			worst = overlapping
			worst_seed = city_seed
		_city.free()
	_stand_in_a_city(t, SEED)
	t.check(worst == 0,
			"no morning's cars start inside each other in a box (%d frames on city %d)"
			% [worst, worst_seed])

## **A placement and the junction negotiation count the same box.** The index a placement reads is the
## negotiation's own tally, and which box a car holds is `LaneMover.box_held()` for both, so for every
## car holding a box the index must refuse a placement on the axis that crosses the car's. A turning
## car holds both. Checked on live cars every frame of the day's first seconds, with the tally rebuilt
## by `Crowd.space_out_the_traffic()` on the positions the cars are at.
func _test_a_placement_asks_the_box_the_negotiation_counts(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	var crowd := RunCity.crowd(_city)
	crowd.use_traffic(index)
	crowd.use_focus(null)
	crowd.start_day(1, _rng(1), CrowdLanes.arterial_pavement(_city.map()))
	var holders := 0
	var disagreements := 0
	for _frame in 600:
		crowd.step(STEP)
		crowd.space_out_the_traffic(0.0)
		for agent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var held := agent.box_held()
			if held.z == 0:
				continue
			holders += 1
			var box := Vector2i(held.x, held.y)
			for axis: int in [LaneMover.HOLDS_NORTH_SOUTH, LaneMover.HOLDS_EAST_WEST]:
				var crossing := 3 - axis
				if held.z & crossing != 0 and not index.box_is_held_across(box, axis):
					disagreements += 1
	t.check(holders > 0, "cars hold boxes in the day's first ten seconds (%d car-frames)" % holders)
	t.check(disagreements == 0,
			"the index refuses a placement across every box a car holds (%d did not)" % disagreements)

# --------------------------------------------- the world near you (M27) ---
# Playtest 04: *"traffic feels too light — I can just ignore it and cross the street whenever"*,
# *"cars still bump into each other"*, and the emphasised one, *"don't load everything upfront —
# only spawn things in the surrounding few blocks of the player."* All three are one change:
# the crowd lives in a box that travels with the player, so the population buys density where
# somebody is looking instead of pavement nobody will ever walk down.

## Everybody stays in the patch being simulated, and keeps staying there while it moves. The
## second half is the one that can quietly fail: the player walks faster than a pedestrian, so
## anybody going her way is steadily left behind, and a field that only recycles at the *far*
## edge would drain the pavement in front of her into a crowd standing two streets back.
func _test_the_crowd_stays_in_the_field(t: TestRunner) -> void:
	# A quarter of the way down the arterial, so fifteen seconds of running stays in the city:
	# a field dragged over the boundary is a different bug and has its own test.
	var start := CrowdLanes.arterial_pavement(_city.map())
	start.y = _city.map().world_size().y * 0.2
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1), start)

	# Walk the field down the city at running pace, the way a player who has decided the park
	# is that way does.
	# The furthest anybody may legitimately be: the far edge of the field (the half extent a field
	# over this map has here, `CrowdField.half_extent()`), plus the depth of the band agents enter
	# through, plus a junction box: a car on its turn across a box follows its arc and is asked
	# whether it has left the field only once off it (`CarStrategy.begin_frame()`), so it may be a
	# box's length further behind.
	var reach := CrowdField.new(_city.map(), start).half_extent() + CrowdAgent.ENTRY_SPREAD \
			+ _city.map().lattice().widest_street_px()
	var stragglers := 0
	var worst := 0.0
	var ahead := 0
	for step in 15:
		var focus := start + Vector2(0.0, Tuning.RUN_SPEED * step)
		RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(focus))
		_advance(1.0)
		for agent in RunCity.crowd(_city).agents():
			var offset := agent.global_position - focus
			worst = maxf(worst, maxf(absf(offset.x), absf(offset.y)))
			if absf(offset.x) > reach or absf(offset.y) > reach:
				stragglers += 1
		if step > 5 and _agents_in_front_of(focus) < 8:
			ahead += 1
	t.check(stragglers == 0,
			"nobody is left behind when the field moves (%d were, worst %.0fpx of %.0f)"
			% [stragglers, worst, reach])
	t.check(ahead == 0,
			"and the street in front of her is never empty (%d seconds it was)" % ahead)

	# And the population is the field's, not the city's: the whole point of the change.
	var act := Tuning.act_for_day(1)
	t.check(RunCity.crowd(_city).agent_count()
			== Tuning.crowd_pedestrians(act) + Tuning.crowd_cars(act),
			"the act's population is what is around her, not what is scattered over the map")

## How many agents are in the half of the field she is walking into, the field centred on `focus`.
func _agents_in_front_of(focus: Vector2) -> int:
	var found := 0
	for agent in RunCity.crowd(_city).agents():
		if agent.global_position.y > focus.y:
			found += 1
	return found

## The box holds the same amount of *city* wherever she stands, so the crowd does not bunch
## against the boundary wall. *(M46.)*
##
## `CrowdField.corridor_range` clamps to the city and the population does not clamp with it, so a
## box that is half wall put the same two hundred people on half the streets: measured before the
## fix, the corridor against the west wall showed as many walkers as mid-map on about half the
## ground, and read as 1.6x an ordinary middle corridor per screen, beating the main road on two seeds of
## five.
##
## Two checks, because the mechanism and the thing the player feels are different statements and
## either could hold while the other fails. The first is the rule itself and is free. The second
## is a measurement: ten seconds of settling and `COUNTED_SECONDS` of counting, of the wall street in
## `WALL_STREET_CROWDS` crowds and of each plain street in one. The count is walkers-on-screen
## averaged over frames, and the crowd drifts, so one street's count moves by a seventh from one draw
## of the crowd to the next, the same in a city of any layout; a single count of the wall street
## moved by about a fifth over five draws in one city, and the factor of 1.5 the check allows is a wall
## street's own busyness plus that noise. A box that is half wall reads 1.7 to 2.0 times an ordinary
## street and fails — measured, not guessed. It is still not enough to pin a value, and pinning a value is
## not what it is for.
##
## The yardstick is the mean of up to `PLAIN_STREETS_MEASURED` plain streets (`_plain_pavements_mid_map()`),
## never one fixed corridor, and the counts are walkers per hundred street tiles of the screen
## (`_density_around()`), which is what keeps a street beside a calm zone fair: its screen holds
## fewer streets and fewer walkers, and the same number per street tile. The picking skips no
## street for a calm zone. It skips the main road's neighbors and any corridor with a precinct on
## it, but not a street whose screen a horizontal precinct crosses, whose busier pavement can raise
## that city's yardstick and loosen the check there.
func _test_the_crowd_does_not_bunch_against_the_wall(t: TestRunner) -> void:
	var field := CrowdField.new(_city.map())
	var extent := _city.map().world_size()
	var middle := extent * 0.5
	var corner := Vector2(Tuning.TILE_SIZE, Tuning.TILE_SIZE)
	var worst := 0.0
	for at: Vector2 in [middle, corner, Vector2(Tuning.TILE_SIZE, middle.y),
			Vector2(extent.x - Tuning.TILE_SIZE, middle.y)]:
		field.centre_on(at)
		var across := minf(extent.x, at.x + field.half_extent()) - maxf(0.0, at.x - field.half_extent())
		var down := minf(extent.y, at.y + field.half_extent()) - maxf(0.0, at.y - field.half_extent())
		worst = maxf(worst, absf(across * down / pow(Tuning.CROWD_FIELD_RADIUS * 2.0, 2.0) - 1.0))
	t.check(worst < 0.02,
			"the box holds the same city at the wall as in the middle (worst %.0f%% out)"
			% [worst * 100.0])

	# The wall street against plain ones at the same height: not the main road, whose pavement is the
	# busiest in the city, and not a corridor with a precinct on it. Counting per street tile is what
	# makes a calm zone in a screen fair.
	var plain := _plain_pavements_mid_map()
	t.check(not plain.is_empty(), "the city has a plain street to measure the wall street against")
	var open := 0.0
	for index in plain.size():
		open += _density_around(plain[index], index + 1) / float(plain.size())
	var walled := 0.0
	for crowd_day in WALL_STREET_CROWDS:
		walled += _density_around(_pavement_beside(0), crowd_day + 1) / float(WALL_STREET_CROWDS)
	t.check(walled < open * 1.5,
			"and a street beside the wall is not denser than a plain one mid-map (%.1f vs %.1f "
			% [walled, open] + "walkers per hundred street tiles of the screen)")

## The pavements of the plain streets that are the fair yardstick for the wall street: the ordinary
## corridors away from the wall and the main road, with no precinct on them (a precinct's pavement is
## the busiest in the city, the main road's busier still), `PLAIN_STREETS_MEASURED` of them spread
## across the middle of the map. Not one fixed corridor: whichever it is, a city can put a calm zone
## or a precinct beside it; the per-street-tile count handles the zone, and a horizontal precinct
## across a screen is not skipped (see the case's doc).
func _plain_pavements_mid_map() -> Array[Vector2]:
	var map := _city.map()
	var plain: Array[int] = []
	for corridor in range(2, Tuning.CITY_BLOCKS.x - 1):
		if absi(corridor - map.main_road_corridor()) >= 2 and not _has_a_precinct(corridor):
			plain.append(corridor)
	var pavements: Array[Vector2] = []
	var stride := maxi(1, plain.size() / PLAIN_STREETS_MEASURED)
	for index in range(0, plain.size(), stride):
		if pavements.size() < PLAIN_STREETS_MEASURED:
			pavements.append(_pavement_beside(plain[index]))
	return pavements

func _has_a_precinct(corridor: int) -> bool:
	for span in _city.map().precinct_stretches():
		if span.x == 1 and span.y == corridor:
			return true
	return false

## How many street tiles the screen round `at` holds, clipped to the city. What the crowd shares out
## is the streets, so a screen with a calm zone in it or the city's edge across it holds fewer
## walkers for fewer streets, and counting walkers per street tile is what a bunched crowd raises.
func _street_tiles_in_the_screen(at: Vector2) -> int:
	var map := _city.map()
	var first := map.world_to_tile(at - Vector2(640.0, 360.0))
	var last := map.world_to_tile(at + Vector2(640.0, 360.0))
	var street := 0
	for x in range(maxi(first.x, 0), mini(last.x, map.size_in_tiles().x - 1) + 1):
		for y in range(maxi(first.y, 0), mini(last.y, map.size_in_tiles().y - 1) + 1):
			if map.is_street(Vector2i(x, y)):
				street += 1
	return street

func _pavement_beside(corridor: int) -> Vector2:
	var x := corridor * Lattices.up().period() + Lattices.game().sidewalk() - 1
	return _city.map().tile_to_world(Vector2i(x, _city.map().size_in_tiles().y / 2))

## Walkers on screen per hundred street tiles of the screen, standing at a point. Per street and not
## per screen of ground because the screen against the boundary wall is half a screen of wall, and
## counting what is on it without saying so is how the bug being tested for got in; and because a
## screen with a calm zone in it holds fewer streets for the crowd to share. Counted for
## `COUNTED_SECONDS`, in the crowd `_rng()` of `crowd_day` draws.
func _density_around(at: Vector2, crowd_day: int = 1) -> float:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(crowd_day), at)
	_advance(10.0)
	var walkers := 0.0
	var samples := 0
	for i in int(round(COUNTED_SECONDS / STEP)):
		RunCity.crowd(_city).step(STEP)
		samples += 1
		for agent in RunCity.crowd(_city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER:
				continue
			var away: Vector2 = agent.global_position - at
			if absf(away.x) <= 640.0 and absf(away.y) <= 360.0:
				walkers += 1.0
	return walkers / float(maxi(1, samples)) * 100.0 / float(maxi(1, _street_tiles_in_the_screen(at)))

## The floor under `CROWD_FIELD_RADIUS`, and the only one that matters: nothing may appear on
## screen. Half the viewport diagonal is the furthest anything visible can be from the camera,
## so an agent recycled outside that is always off-camera whichever way she is facing.
func _test_the_field_is_wider_than_the_screen(t: TestRunner) -> void:
	var viewport := Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width", 1280),
		ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	t.check(Tuning.CROWD_FIELD_RADIUS > viewport.length() * 0.5,
			"the field (%.0f) reaches past the corner of the screen (%.0f), so nothing is "
			% [Tuning.CROWD_FIELD_RADIUS, viewport.length() * 0.5]
			+ "ever seen to appear")
	t.check(Tuning.EVENT_STREAM_RADIUS > viewport.length() * 0.5,
			"and so does the event streaming radius")

## Playtest 04: *"cars still bump into each other."* Two cars in a lane at different speeds used
## to pass straight through one another, which at M27's density stops being an occasional glitch
## and becomes what the road looks like.
##
## The check is over a real minute of a real day rather than over a contrived pair, because the
## interesting case is the one a contrived pair cannot produce: a car recycled *into* a lane
## materialises inside one already there, and no speed either of them can choose separates them.
## That is why the separation is positional and not a brake.
func _test_cars_do_not_drive_through_each_other(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var worst := INF
	var overlapping := 0
	for i in int(round(60.0 / STEP)):
		# Movement first and the separation after it, which is the order the world settles in:
		# a car recycles into a lane during its own step, and the pass that pulls it clear
		# of whatever it landed on is the next one. That single frame is off-screen by
		# construction — recycling only ever happens at the edge of the field, which is further
		# out than the corner of the screen.
		for agent in RunCity.crowd(_city).agents():
			agent.step(STEP)
		RunCity.crowd(_city).space_out_the_traffic(STEP)
		var closest := _least_road_between_two_cars_in_a_lane()
		worst = minf(worst, closest)
		if closest < 0.0:
			overlapping += 1
	t.check(overlapping == 0,
			"no frame of a minute's traffic has one car inside another (%d did, worst %.0fpx)"
			% [overlapping, worst])

## **Nothing is corrected on the first frame of a day, because the correction has already happened.**
##
## The morning places every car without consulting the ones already placed, so some of them start
## inside each other; the separation pass is what pulls them apart and it moves a body by the whole
## overlap, up to a car's length. A day starts from an idle frame, so the engine draws that placement
## before it reaches the physics tick that resolves it — which makes the correction a car visibly
## jumping on the street she is standing in, and she is standing on exactly the street the day built
## the crowd around.
##
## So the assertion is over the **first step**: after `start_day()`, one `Crowd.step()` may move no
## car further than a car can drive in one. It is a relationship rather than a number — a frame's
## travel at the fastest a car goes — and it fails loudly on any return to resolving the morning on
## frame one, whatever that resolve is worth in pixels.
##
## Every act, because the population comes from the act and the overlap is a function of how many
## cars share a street. The guard against a vacuous pass is the count: a rig day with no cars on it
## proves nothing about what the cars do.
##
## **A recycle is excluded and is the one teleport the design allows**, since it only ever happens
## where nobody is looking — `CrowdAgent._out_of_view()` is the condition on every one of them. It is
## told by what the game does at one: every recycle resets the agent's physics interpolation so that
## the jump is drawn where it lands (`_test_the_crowd_is_drawn_between_ticks_and_a_jump_is_not`), and
## a `_ResetMark` handed to each car as it enters the tree counts the resets that reach it. A car
## whose count rose over the frame was placed rather than moved.
func _test_the_morning_is_unpacked_before_the_first_frame(t: TestRunner) -> void:
	var a_frames_travel := Tuning.CAR_SPEED.y * STEP + 0.01
	var watched := 0
	var worst := 0.0
	var worst_day := 0
	for day: int in [1, 5, 9, 13]:
		var before := {}
		for mark in _start_a_day_marked(day):
			var agent := mark.get_parent() as CrowdAgent
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			before[mark] = [agent.position, mark.resets]
			watched += 1
		RunCity.crowd(_city).step(STEP)
		for mark: _ResetMark in before:
			var agent := mark.get_parent() as CrowdAgent
			var was: Array = before[mark]
			if mark.resets != was[1]:
				continue
			var moved: float = (was[0] as Vector2).distance_to(agent.position)
			if moved > worst:
				worst = moved
				worst_day = day
	t.check(watched > 0, "the rig days put cars on the road to watch (%d)" % watched)
	t.check(worst <= a_frames_travel,
			"the first frame of a day moves no car further than it could drive in one (worst "
			+ "%.1fpx on day %d, against %.1fpx)" % [worst, worst_day, a_frames_travel])

func _cars_on_the_road() -> int:
	var cars := 0
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			cars += 1
	return cars

## The cars of the crowd within `Tuning.OUT_OF_SIGHT` and half a car of `at`, the ones in her view at that point.
func _cars_in_view_of(at: Vector2) -> Array[CrowdAgent]:
	var in_view: Array[CrowdAgent] = []
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR \
				and agent.position.distance_to(at) <= Tuning.OUT_OF_SIGHT + agent.nose():
			in_view.append(agent)
	return in_view

## **Holding new cars parks the cars nobody can see and leaves every car in her view driving; a car
## that leaves the box while they are held is parked, not recycled back in; let in, they all come
## back.** A recycle keeps the number of cars the same, so the count falling below what the hold
## left is the held recycle's own proof: without `LaneMover._recycle()`'s held branch or
## `Crowd._park_the_held_cars()` the cars that drive out come back in and the count never falls, and
## a `hold_new_cars()` that parked every car, or none, is not the cars in view.
func _test_held_cars_are_parked_and_let_back_in(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var at := _city.map().world_size() * 0.5
	crowd.use_focus(FakeCrowdFocus.new(at))
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1), at)
	var all := _cars_on_the_road()
	var in_view := _cars_in_view_of(at)
	t.check(in_view.size() >= 3 and in_view.size() < all,
			"day 1 has cars in her view and cars out of it to hold (%d in view of %d)"
			% [in_view.size(), all])
	crowd.hold_new_cars()
	var still_driving := true
	for car in in_view:
		still_driving = still_driving and crowd.agents().has(car)
	t.check(still_driving, "holding parks no car in her view")
	var most := _cars_on_the_road()
	t.check(most == in_view.size(),
			"holding parks every car out of her view, and only those (%d on the road, %d in view)"
			% [most, in_view.size()])
	var grew := false
	for second in 45:
		_advance(1.0)
		grew = grew or _cars_on_the_road() > most
	t.check(not grew, "no car comes in while new cars are held")
	t.check(_cars_on_the_road() < most,
			"cars in her view that drove out of the box were parked, not recycled back in (%d of %d)"
			% [_cars_on_the_road(), most])
	crowd.let_cars_in()
	_advance(Crowd.LET_IN_OVER + 2.0)
	t.check(_cars_on_the_road() == all,
			"let in, every parked car is back on the road (%d of %d)" % [_cars_on_the_road(), all])

## The ordinary streets that run up the screen, the nearest the middle of the city first.
func _streets_up_the_screen() -> Array:
	var map := _city.map()
	var middle := map.world_size() * 0.5
	var streets := map.street_segments().filter(func(segment: StreetNetwork.Segment) -> bool:
		return not segment.horizontal and map.street_kind_at(true, segment.tile_rect().get_center()) == GameEnums.StreetKind.ORDINARY)
	streets.sort_custom(func(one: StreetNetwork.Segment, other: StreetNetwork.Segment) -> bool:
		return map.tile_rect_to_world(one.tile_rect()).get_center().distance_squared_to(middle) \
				< map.tile_rect_to_world(other.tile_rect()).get_center().distance_squared_to(middle))
	return streets

## The middle of the crosswalk over `segment` at its upper end.
func _upper_crosswalk_of(segment: StreetNetwork.Segment) -> Vector2:
	var ground := _city.map().tile_rect_to_world(segment.tile_rect())
	return Vector2(ground.get_center().x, ground.position.y)

## A day with her on the street before the crosswalk over `segment`, a little further from it than she sees, the cars held and
## parked, and one asked to wait before it.
func _a_car_waiting_before(segment: StreetNetwork.Segment) -> void:
	var crowd := RunCity.crowd(_city)
	_a_day_round(_upper_crosswalk_of(segment) + Vector2.UP * (Tuning.OUT_OF_SIGHT + 50.0))
	crowd.hold_new_cars()
	crowd.park_cars_in(Rect2(Vector2.ZERO, _city.map().world_size()))
	crowd.wait_with_a_car_at(segment, segment.a)

## **One of the held cars waits at the line before a crosswalk, out of her sight, drives over it once told to, and while another is to follow one
## does, never two at once**: with the others held all the while, whoever of the crowd goes over there. They are the day's own cars, so
## the day has as many as it had.
func _test_held_cars_come_to_a_crosswalk_one_at_a_time(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var everywhere := Rect2(Vector2.ZERO, _city.map().world_size())
	var streets := _streets_up_the_screen()
	t.check(streets.size() >= 2, "the city has two ordinary streets to ask at (%d)" % streets.size())
	for segment: StreetNetwork.Segment in streets.slice(0, 2):
		var crosswalk := _upper_crosswalk_of(segment)
		# She stands on the street before the crosswalk, a little further from it than she sees.
		_a_day_round(crosswalk + Vector2.UP * (Tuning.OUT_OF_SIGHT + 50.0))
		var all := _cars_on_the_road()
		crowd.hold_new_cars()
		crowd.park_cars_in(everywhere)
		crowd.wait_with_a_car_at(segment, segment.a)
		_advance(5.0)
		var waits := _cars_besides([])
		t.check(waits.size() == 1, "one car waits before the crosswalk at %s, and no other is on the road (%d)" % [segment.a, waits.size()])
		if waits.size() != 1:
			continue
		var car := waits[0]
		var before := car.position.y - crosswalk.y
		t.check(car.is_out_of_sight() and not VehicleTouch.moves(car.speed()) and before > 0.0 and before < 100.0
				and car.heading() == Vector2.UP,
				"it stands out of her sight, short of the crosswalk (%.0f px) and on its way to it" % before)
		# The car is parked again once it has left the box, and the lane it came by stays.
		var lane_at := car.position.x
		var on_its_way := func() -> int:
			var count := 0
			for other in _cars_besides([]):
				count += int(absf(other.position.x - lane_at) < 1.0 and other.position.y > crosswalk.y)
			return count
		crowd.send_cars_by(true)
		_advance(3.0)
		t.check(car.position.y < crosswalk.y, "told to drive, it is over the crosswalk 3 s later, whoever comes to the curb")
		var most := 0
		var followed := false
		for _n in 60:
			_advance(0.2)
			most = maxi(most, on_its_way.call())
			followed = followed or on_its_way.call() > 0
		t.check(followed and most == 1, "another follows it, and no two are on their way at once (%d at the most)" % most)
		crowd.send_cars_by(false)
		_advance(12.0)
		t.check(on_its_way.call() == 0, "told that none is to follow, the one on its way is the last")
		# She has turned back: asked for one that waits a second time.
		var gone := _cars_besides([])
		crowd.wait_with_a_car_at(segment, segment.a)
		_advance(5.0)
		waits = _cars_besides(gone)
		t.check(waits.size() == 1 and waits[0].position.y > crosswalk.y and not VehicleTouch.moves(waits[0].speed()),
				"asked for again, one more waits before it (%d)" % waits.size())
		crowd.let_cars_in()
		# The gap between two of them is rounded up to a tick each time, so the last is a little late.
		_advance(Crowd.LET_IN_OVER + 3.0)
		t.check(_cars_on_the_road() == all, "and every car of the day is on the road again, no more (%d of %d)" % [_cars_on_the_road(), all])
	crowd.let_cars_in()

## **Somebody who comes to that curb while the car waits does not step out before it, and it goes as soon as it is told to**: it counts
## as having stood its time already (`LaneStrategy.has_stood_its_time_already()`). Held to the courtesy of a car that has only now come,
## it would stand for them while she looks.
func _test_somebody_at_the_curb_lets_the_waiting_car_go(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var segment: StreetNetwork.Segment = _streets_up_the_screen()[0]
	var crosswalk := _upper_crosswalk_of(segment)
	_a_car_waiting_before(segment)
	_advance(0.5)
	var waits := _cars_besides([])
	t.check(waits.size() == 1, "one car waits before the crosswalk (%d)" % waits.size())
	if waits.size() != 1:
		crowd.let_cars_in()
		return
	var car := waits[0]
	# On the sidewalk along the cross street beside the crosswalk, coming from the car's side of the road.
	var across := _city.map().lattice().streets(false)
	var line := CrowdLanes.walker_lane_centre(across, segment.a.y, across.road_end(), across.sidewalk_lanes())
	var curb := crosswalk.x + _city.map().lattice().up().road_px() * 0.5
	var walker: CrowdAgent = crowd.add_recipe_actor("at the curb", CrowdAgent.Kind.WALKER, Vector2(curb + 20.0, line),
			Vector2.LEFT, 60.0, 1).actor
	t.check(walker != null and line < crosswalk.y, "somebody of the crowd stands to cross there")
	if walker != null:
		_advance(1.5)
		t.check(walker.position.x > curb and walker.position.x < curb + 40.0,
				"they wait at the curb for it (%.0f px from the road)" % (walker.position.x - curb))
		crowd.send_cars_by(false)
		_advance(2.0)
		t.check(car.position.y < crosswalk.y, "and told to drive, it is over the crosswalk 2 s later")
	crowd.let_cars_in()

## **Letting the cars in ends the crossing**: the car that waits before it drives, and no car is put down for it any more, though
## another was still to follow.
func _test_letting_the_cars_in_ends_the_crossing(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var segment: StreetNetwork.Segment = _streets_up_the_screen()[0]
	var crosswalk := _upper_crosswalk_of(segment)
	_a_car_waiting_before(segment)
	_advance(5.0)
	var waits := _cars_besides([])
	t.check(waits.size() == 1, "one car waits before the crosswalk (%d)" % waits.size())
	if waits.size() == 1:
		var car := waits[0]
		crowd.let_cars_in()
		_advance(3.0)
		t.check(car.position.y < crosswalk.y, "let in, the car that waited drives")
		# The road cleared again, only a car put down for the crosswalk could be on it.
		crowd.hold_new_cars()
		crowd.park_cars_in(Rect2(Vector2.ZERO, _city.map().world_size()))
		_advance(3.0)
		t.check(_cars_on_the_road() == 0, "and none is put down for that crosswalk any more (%d)" % _cars_on_the_road())
	crowd.let_cars_in()

## **A place for a car that is refused is not asked for again at once**, only `Crowd.ASK_AGAIN_FOR_A_PLACE` later: a search costs a
## tick's time, and a refusal lasts as long as she stands where no car can be put down.
func _test_a_refused_place_for_a_car_is_not_asked_for_again_at_once(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var segment: StreetNetwork.Segment = _streets_up_the_screen()[0]
	var crosswalk := _upper_crosswalk_of(segment)
	_a_day_round(crosswalk + Vector2.UP * (Tuning.OUT_OF_SIGHT + 50.0))
	crowd.hold_new_cars()
	crowd.park_cars_in(Rect2(Vector2.ZERO, _city.map().world_size()))
	# So far past the crosswalk that the street before it is out of the crowd's reach.
	var focus := FakeCrowdFocus.new(crosswalk + Vector2.UP * 2000.0)
	crowd.use_focus(focus)
	crowd.wait_with_a_car_at(segment, segment.a)
	_advance(STEP * 3.0)
	t.check(_cars_on_the_road() == 0, "there is no place for a car")
	focus.move_to(crosswalk + Vector2.UP * (Tuning.OUT_OF_SIGHT + 50.0))
	_advance(STEP * 3.0)
	t.check(_cars_on_the_road() == 0, "and it is not asked for again on the next ticks")
	_advance(Crowd.ASK_AGAIN_FOR_A_PLACE)
	t.check(_cars_on_the_road() == 1, "but a little later, and there is one now (%d)" % _cars_on_the_road())
	crowd.let_cars_in()

## **Holding one patch parks the cars nobody can see inside it, at once and at every tick after, and
## no others**: a car in her view inside it keeps driving, every car outside it drives and
## re-enters as in play, and `hold_new_cars()` then covers the patch and the whole city's cars are
## held. A recycle lands at the box's edge, out of her view, so a car landing inside the patch is
## the case the tick's own sweep catches: without `Crowd._park_the_cars_in_the_patch()` in the
## tick the cars come back into the patch.
func _test_a_patch_hold_parks_the_cars_out_of_sight_inside_it_only(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var at := _city.map().world_size() * 0.5
	crowd.use_focus(FakeCrowdFocus.new(at))
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1), at)
	# West of her, up to the near side of the street up the screen west of her, so the box's cars
	# outside it drive on two streets up the screen and more: a car that leaves the box across the
	# screen comes back in at its other edge, inside the patch, and only those up and down stay out.
	var up := _city.map().lattice().up()
	var edge := up.start_px(up.index_at_px(at.x))
	var patch := Rect2(at + Vector2(-2000.0, -2000.0), Vector2(edge - at.x + 2000.0, 4000.0))
	var inside := _cars_out_of_sight_in(patch)
	var outside := _cars_on_the_road() - inside
	t.check(inside >= 2 and outside >= 2,
			"day 1 has cars out of sight in the patch and cars outside it to tell apart (%d in, %d out)"
			% [inside, outside])
	var in_view := _cars_in_view_of(at)
	crowd.hold_new_cars_in(HeldGround.new(patch))
	t.check(_cars_out_of_sight_in(patch) == 0 and _cars_on_the_road() == outside,
			"holding the patch parks the cars out of sight inside it and no others (%d left, %d expected)"
			% [_cars_on_the_road(), outside])
	var still_driving := true
	for car in in_view:
		still_driving = still_driving and crowd.agents().has(car)
	t.check(still_driving, "and no car in her view")
	var strays := 0
	for second in 45:
		_advance(1.0)
		strays += _cars_out_of_sight_in(patch)
	var outside_at_the_end := _cars_on_the_road()
	t.check(strays == 0, "no car stands out of sight in the patch for 45 s (%d car-seconds)" % strays)
	t.check(outside_at_the_end >= 2,
			"the cars outside it keep driving and re-entering (%d on the road)" % outside_at_the_end)
	crowd.hold_new_cars()
	t.check(_cars_on_the_road() == _cars_in_view_of(at).size(),
			"the whole city's hold covers the patch: only the cars in her view are left (%d of %d)"
			% [_cars_on_the_road(), _cars_in_view_of(at).size()])
	crowd.let_cars_in()

## **A car parked and let in again on the next tick is in the traffic**: it is the last of the crowd
## before and after, so the crowd reads the same at both ticks' sort, and the queue and the traffic
## index are filled from that sort. Asked of the index, right after a rebuild of it.
func _test_a_car_let_in_on_the_tick_after_it_was_parked_is_in_the_traffic(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var index := TrafficIndex.new()
	crowd.use_traffic(index)
	var at := _city.map().world_size() * 0.5
	crowd.use_focus(FakeCrowdFocus.new(at))
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1), at)
	crowd.step(STEP)
	var car: CrowdAgent = crowd.agents()[crowd.agent_count() - 1]
	t.check(car.lane().kind() == CrowdAgent.Kind.CAR and car.is_out_of_sight(),
			"the last of day 1's crowd is a car out of her view")
	crowd.hold_new_cars_in(HeldGround.new(Rect2(car.position - Vector2.ONE, Vector2.ONE * 2.0)))
	t.check(not crowd.agents().has(car), "and the hold of the ground it stands on parks it")
	crowd.step(STEP)
	t.check(crowd.agents()[crowd.agent_count() - 1] == car, "the next tick lets it in again, last")
	crowd.space_out_the_traffic(STEP)
	t.check(not index.room_at(car.lane_key(), car.queue_position(), 1.0),
			"and it is in the traffic, where the other cars look before they enter a lane")
	crowd.let_cars_in()

## How many cars are out of sight inside `patch`.
## **Cars seated for the opening shot come into its picture, and a cut parks the cars in one**: `seat_cars_for_the_shot()`
## puts down the cars a camera's way begins with, each of which drives through the picture, and `park_cars_in()` takes
## every car in an area off the road, in sight or not.
func _test_cars_seated_for_the_shot_come_into_its_picture_and_a_cut_parks_every_car_in_one(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var at := _city.map().world_size() * 0.5
	var days_own := _a_day_round(at)
	# The day's own traffic is out of the way, which at the city's middle stands on every place the picture has.
	crowd.park_cars_in(Rect2(Vector2.ZERO, _city.map().world_size()))
	crowd.seat_cars_for_the_shot(FakeCameraWay.new(at, Vector2.ZERO, SHOT_SECONDS), _rng(2))
	var picture := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var seated := _cars_besides(days_own)
	var shown := 0
	for agent in seated:
		var comes := false
		for tick in roundi(SHOT_SECONDS / STEP):
			comes = comes or picture.has_point(agent.position + agent.velocity() * STEP * float(tick))
		shown += int(comes)
	t.check(seated.size() >= PanTimetable.CARS_IN_VIEW and shown == seated.size(),
			"the way begins with cars, and each drives through the picture (%d of %d)" % [shown, seated.size()])
	crowd.park_cars_in(Rect2(Vector2.ZERO, _city.map().world_size()))
	t.check(_cars_on_the_road() == 0, "parking the cars in a picture takes every car in it off the road (%d left)"
			% _cars_on_the_road())
	crowd.let_go_of_the_shot_cars()
	crowd.hold_new_cars()

## How long the camera's way of the shot's cases takes, in seconds.
const SHOT_SECONDS := 12.0

## Day 1's crowd round `at`, its cars let in, and everybody of it.
func _a_day_round(at: Vector2) -> Array[CrowdAgent]:
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(FakeCrowdFocus.new(at))
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1), at)
	return crowd.agents().duplicate()

## The cars on the road that are not of the day's own crowd.
func _cars_besides(days_own: Array[CrowdAgent]) -> Array[CrowdAgent]:
	var found: Array[CrowdAgent] = []
	for agent in RunCity.crowd(_city).agents():
		if agent.is_car() and not days_own.has(agent):
			found.append(agent)
	return found

## Steps the crowd with the way's clock going, from `from` seconds into it to `to`, and calls `each` after every tick.
func _go_the_way(way: FakeCameraWay, from: float, to: float, each := Callable()) -> void:
	for tick in range(roundi(from / STEP), roundi(to / STEP)):
		way.turn_the_clock_to(float(tick + 1) * STEP)
		RunCity.crowd(_city).step(STEP)
		if each.is_valid():
			each.call()

## **Ending the shot's seating lets go of every car seated for it and the crowd asks the shot nothing
## more**: the shot is freed a moment after the hand-over, and a question put to it then is a call on
## a freed node. After the call, with the crowd stepped on for ten seconds (the cars that stood out of sight drive off),
## neither a car of the shot nor one more question is left.
func _test_ending_the_shots_seating_lets_go_of_its_cars_and_asks_the_shot_no_more(
		t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var at := _city.map().world_size() * 0.5
	var days_own := _a_day_round(at)
	var way := FakeCameraWay.new(at, Vector2.ZERO, SHOT_SECONDS)
	crowd.seat_cars_for_the_shot(way, _rng(2))
	var begun := _cars_besides(days_own)
	_go_the_way(way, 0.0, 6.0)
	var seated := _cars_besides(days_own)
	var later := seated.filter(func(agent: CrowdAgent) -> bool: return not begun.has(agent)).size()
	t.check(seated.size() >= PanTimetable.CARS_IN_VIEW and later > 0,
			"cars are kept coming while the seating runs (%d cars, %d of them later ones)" % [seated.size(), later])
	crowd.let_go_of_the_shot_cars()
	var left := _cars_besides(days_own).size()
	var questions := way.asks()
	_advance(10.0)
	t.check(left == 0, "ending it lets go of every car seated for the shot (%d left)" % left)
	t.check(way.asks() == questions, "and nothing is asked of the shot after it (%d, then %d)" % [questions, way.asks()])
	crowd.hold_new_cars()

## **A place the shot's car cannot have is not asked for again**: a crowd that looks for another on the next tick, and the
## next, spends the whole of the shot looking. Every road is taken once the way has begun, so no entry of the timetable
## finds its place. Of the camera's way a tick asks the time, and with an entry come due the pictures it would be in: that
## is on a few ticks and never on two running for one entry, so far fewer than half of them.
func _test_a_place_refused_is_not_asked_for_again(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var map := _city.map()
	var at := map.world_size() * 0.5
	var days_own := _a_day_round(at)
	var way := FakeCameraWay.new(at, Vector2.ZERO, SHOT_SECONDS)
	crowd.seat_cars_for_the_shot(way, _rng(2))
	var begun := _cars_besides(days_own)
	var roads: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if Tile.is_road(map.tile_at(Vector2i(x, y))):
				roads.append(Vector2i(x, y))
	map.obstruct_tiles(1, roads)
	var had: Array[int] = [way.asks()]
	var looks: Array[int] = [0]
	_go_the_way(way, 0.0, SHOT_SECONDS, func() -> void:
			looks[0] += int(way.asks() - had[0] > 1)
			had[0] = way.asks())
	map.release_obstruction(1)
	var seated := _cars_besides(days_own).filter(func(agent: CrowdAgent) -> bool: return not begun.has(agent)).size()
	var ticks := roundi(SHOT_SECONDS / STEP)
	t.check(seated == 0 and looks[0] > 0 and looks[0] < ticks / 2,
			"with no road free no car comes, and a place is looked at on %d ticks of %d" % [looks[0], ticks])
	crowd.let_go_of_the_shot_cars()
	crowd.hold_new_cars()

## **Cars seated for the shot that a hold took are replaced**: the hold lets go of every one of them it would
## park, and the shot still has streets ahead to drive on. All of them are taken at once by a patch over the
## whole city, and once the patch is off the city the shot has cars again.
func _test_the_cars_of_the_shot_a_hold_takes_are_replaced(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var at := _city.map().world_size() * 0.5
	var days_own := _a_day_round(at)
	var way := FakeCameraWay.new(at, Vector2.ZERO, SHOT_SECONDS)
	crowd.seat_cars_for_the_shot(way, _rng(2))
	_go_the_way(way, 0.0, 1.0)
	# With the box a city away nobody can see any of them, so the hold may take them all.
	var out_of_sight := func(agent: CrowdAgent) -> bool: return agent.is_out_of_sight()
	crowd.use_focus(FakeCrowdFocus.new(Vector2.ZERO))
	crowd.step(0.0)
	var seated := _cars_besides(days_own).filter(out_of_sight).size()
	crowd.hold_new_cars_in(HeldGround.new(Rect2(Vector2.ZERO, _city.map().world_size())))
	var left := _cars_besides(days_own).size()
	crowd.hold_new_cars_in(HeldGround.new(Rect2(-10000.0, -10000.0, 1.0, 1.0)))
	crowd.use_focus(FakeCrowdFocus.new(at))
	_go_the_way(way, 1.0, 6.0)
	var again := _cars_besides(days_own).size()
	t.check(seated >= PanTimetable.CARS_IN_VIEW and left == 0,
			"the hold takes every car of the shot (%d seated, %d left)" % [seated, left])
	t.check(again >= 1, "and others are seated for them (%d)" % again)
	crowd.let_go_of_the_shot_cars()
	crowd.hold_new_cars()

func _cars_out_of_sight_in(patch: Rect2) -> int:
	var count := 0
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and patch.has_point(agent.position) \
				and agent.is_out_of_sight():
			count += 1
	return count

## **A box that outruns its walkers has its streets peopled as it comes to them** (inbox #2566 in
## fluffy-koala): the focus is carried across the city many times faster than anybody walks. Somebody is in
## view on every tick of the way, and nobody appears, vanishes or jumps there. Ending the seating takes the
## walkers over the day's count and none in view; a cut to another part of the city, as a skip makes,
## has every walker placed in the box round it.
func _test_the_shots_walkers_are_on_the_way_and_the_day_keeps_its_count(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	var size := _city.map().world_size()
	var from := Vector2(size.x * 0.25, size.y * 0.5)
	var focus := FakeCrowdFocus.new(from)
	crowd.use_focus(focus)
	crowd.start_day(1, _rng(1), from)
	var days_count := crowd.agent_count()
	crowd.seat_walkers_for_the_shot(_rng(2))
	var tick := 1.0 / 30.0
	var nobody_ticks := 0
	var jumped := 0
	var before := _walkers_at()
	var at := from
	for i in 180:
		at = from + Vector2.RIGHT * OpeningShot.TRAVEL_SPEED * tick * float(i + 1)
		focus.move_to(at)
		crowd.step(tick)
		var now := _walkers_at()
		var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var somebody := false
		for id: int in now:
			if view.has_point(now[id]):
				somebody = true
				jumped += int(not before.has(id) or before[id].distance_to(now[id]) > 60.0)
		for id: int in before:
			jumped += int(view.has_point(before[id]) and not now.has(id))
		nobody_ticks += int(not somebody)
		before = now
	t.check(nobody_ticks == 0, "somebody is in view on every tick of the way (%d with nobody)" % nobody_ticks)
	t.check(jumped == 0, "and nobody appears, vanishes or jumps there (%d)" % jumped)
	var seen := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var in_view := before.keys().filter(func(id: int) -> bool: return seen.has_point(before[id]))
	crowd.let_go_of_the_shot_walkers()
	var after := _walkers_at()
	t.check(crowd.agent_count() == days_count, "ending the seating leaves the day's count (%d of %d)"
			% [crowd.agent_count(), days_count])
	t.check(in_view.all(func(id: int) -> bool: return after.has(id)),
			"and takes nobody who is in view (%d in view)" % in_view.size())
	var far := Vector2(size.x * 0.75, size.y * 0.25)
	crowd.use_focus(FakeCrowdFocus.new(far))
	crowd.place_the_walkers_anew()
	var placed := _walkers_at()
	# A morning also peoples the street before a block the box's edge lies in (`CrowdField.corridor_range()`),
	# whose far side is at most a street and its block outside the box.
	var reach := Tuning.CROWD_FIELD_RADIUS + _city.map().lattice().longest_period_px()
	var outside := placed.values().filter(func(spot: Vector2) -> bool:
			return maxf(absf(spot.x - far.x), absf(spot.y - far.y)) > reach).size()
	t.check(not placed.is_empty() and outside == 0,
			"after a cut every walker is placed in the box round the new place (%d of %d outside)"
			% [outside, placed.size()])

## Where each walker of the crowd stands, by its instance.
func _walkers_at() -> Dictionary[int, Vector2]:
	var at: Dictionary[int, Vector2] = {}
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() == CrowdAgent.Kind.WALKER:
			at[agent.get_instance_id()] = agent.position
	return at

## **A morning started held has its cars parked**, none standing near her door, and the next
## morning, started after the cars are let in, is full again.
func _test_a_morning_started_held_has_its_cars_parked(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(null)
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1))
	var all := _cars_on_the_road()
	crowd.hold_new_cars()
	crowd.start_day(1, _rng(1))
	t.check(all > 0 and _cars_on_the_road() == 0,
			"a held morning parks its cars (%d on the road, of %d)" % [_cars_on_the_road(), all])
	crowd.let_cars_in()
	crowd.start_day(1, _rng(1))
	t.check(_cars_on_the_road() == all,
			"a morning started after the cars are let in is full again")

## **The first frame's look sees the morning's crowd.** A car that turns or recycles asks
## `TrafficIndex` whether the road it is about to take is free, and on the day's first frame nothing
## has rebuilt that index since `clear()` emptied it — unless `start_day()` does. Every car the
## morning placed is then invisible to that first look: a turn committed on it books a landing a
## queued car is standing on, and whenever the turn arrives, seconds later and possibly in front of
## her, the queue's resolve shunts that car a car's length backwards. That is the probe's
## `behind a landing booked on the first frame` row in `tests/probes/m152_car_jumps.gd`.
##
## Stated as the relationship rather than a count: every car on the road reads as standing where it
## stands before any frame has run.
func _test_the_morning_is_indexed_before_the_first_frame(t: TestRunner) -> void:
	var cars := 0
	var unseen := 0
	var traffic := TrafficIndex.new()
	RunCity.crowd(_city).use_traffic(traffic)
	for day: int in [1, 13]:
		RunCity.crowd(_city).use_focus(null)
		RunCity.crowd(_city).start_day(day, _rng(day))
		for agent in RunCity.crowd(_city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			cars += 1
			if traffic.room_at(agent.lane_key(), agent.queue_position(), 1.0):
				unseen += 1
	t.check(cars > 0, "the rig days put cars on the road to look for (%d)" % cars)
	t.check(unseen == 0,
			"before the first frame, a look at the road sees every car the morning placed "
			+ "(%d of %d unseen)" % [unseen, cars])

## The checkpoint passes look only at the buckets a body's line covers (`Crowd._near_a_line()`), and
## a hut or gate within the lane tolerance can stand in the next bucket over: 128px buckets put an
## edge between the lanes of some streets. Dropping either neighbour, or the
## hut tie going to the later hut, moves no hash the cost probe walks, so they are checked here.
func _test_a_body_finds_what_stands_across_a_bucket_edge(t: TestRunner) -> void:
	var crowd := RunCity.crowd(_city)
	# The crowd's line lookup hashes in 128px buckets, four tiles wide. That width is the crowd's own
	# (private) business, so the test places things by the corridor geometry it knows: a multiple of
	# four tiles is where the lookup's edge falls, and the placements below straddle it in whole tiles.
	var bucket := float(4 * Tuning.TILE_SIZE)
	# **A gate across a bucket edge from a car's line still holds the car** (`Crowd._stop_for_gates()`
	# looks at the gates on its own line through `_near_a_line()`): on both axes and in both directions,
	# so a column and a row are each asked from both sides of an edge, with a gate that stands just past
	# the nearest bucket edge from the line the car drives along.
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			_check_a_gate_across_a_bucket_edge_holds_the_car(t, vertical, direction, bucket)
	# A walker finds a hut across the edge, and of two huts at the same distance the lower index
	# wins whichever bucket is visited first: on a sidewalk lane just below an edge and on one just
	# above it, so the walker looks into the bucket above and into the bucket below. Asked on streets
	# of square tiles (`Lattices.square_tiles()`), whose sidewalk lanes lie beside a bucket edge
	# whatever widths the game's streets have: which lanes do is a fact of the lattice.
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.square_tiles())
	var lanes := _sidewalk_lanes_beside_a_bucket_edge(map, bucket)
	t.check(lanes.size() == 2 and lanes[0]["centre"] < lanes[0]["edge"]
			and lanes[1]["centre"] > lanes[1]["edge"],
			"a sidewalk lane stands just below a bucket edge and another just above one")
	for lane in lanes:
		await _check_a_walker_finds_a_hut_across_a_bucket_edge(t, map, lane)
	# The gates were handed to the city's crowd and its day emptied for the car: it starts its day again.
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))

## The sidewalk lanes of `map`'s vertical streets whose centre is within 12px of a bucket edge that
## runs through their street (the tiles either side of the edge are both street): each as the lane's
## `centre`, the `edge`, its `corridor` and its `offset`. The first lane found below an edge comes first
## and the first above one second, when the map has both; which streets qualify is a fact about the
## lattice (where a street's lanes lie against the 128px buckets).
func _sidewalk_lanes_beside_a_bucket_edge(map: CityMap, bucket: float) -> Array[Dictionary]:
	var below := {}
	var above := {}
	var up := map.lattice().up()
	var columns := map.lattice().grid().columns()
	for corridor in range(1, CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x) - 1):
		if corridor == map.main_road_corridor():
			continue
		for offset in up.sidewalk_lanes():
			var centre := CrowdLanes.walker_lane_centre(up, corridor, offset, up.sidewalk_lanes())
			var edge := roundf(centre / bucket) * bucket
			if absf(centre - edge) > 12.0 or up.offset_at(columns.index_at(edge + 0.5)) < 0 \
					or up.offset_at(columns.index_at(edge - 0.5)) < 0:
				continue
			var found := {"centre": centre, "edge": edge, "corridor": corridor, "offset": offset}
			if centre < edge and below.is_empty():
				below = found
			elif centre > edge and above.is_empty():
				above = found
	var lanes: Array[Dictionary] = []
	for found: Dictionary in [below, above]:
		if not found.is_empty():
			lanes.append(found)
	return lanes

## A walker walking down the sidewalk lane `lane` of `map` (`_sidewalk_lanes_beside_a_bucket_edge()`'s), with
## huts ahead of it that a region plan stands either side of the lane's bucket edge, 16px from it, handed to
## the crowd's streets (`DayStreets.replace_region_plan()`, which a scene recipe's authored plan takes) so
## that `Crowd.start_day()` makes a `WalkerDoorHold` of each detaining door body as it does every day. The
## hut the walker is asked to find is the one in its own bucket, then the one across the edge, then of
## two the same distance ahead the one first in the plan. The crowd is the rig's bare one over `map`
## (`a_crowd()`); the walker is pinned through `Crowd.add_recipe_actor()` and the crowd's own physics
## tick runs; the hut it found is read off its `door_ahead`, which `Crowd._hold_walkers_at_doors()`
## writes and the walker's strategy reads.
func _check_a_walker_finds_a_hut_across_a_bucket_edge(t: TestRunner, map: CityMap, lane: Dictionary) -> void:
	var edge: float = lane["edge"]
	var side := "just below the edge" if lane["centre"] < edge else "just above the edge"
	var along := 8.0 * Tuning.TILE_SIZE
	var hut_def := Shipped.rows().by_id("checkpoint_hut")
	var below := EventPlan.new(hut_def, Vector2(edge - 16.0, along + 50.0))
	var above := EventPlan.new(hut_def, Vector2(edge + 16.0, along + 50.0))
	var own := below if lane["centre"] < edge else above
	var across := above if lane["centre"] < edge else below
	var cases: Array[Dictionary] = [
		{"huts": [own], "found": own, "says": "a walker finds a hut in its own bucket"},
		{"huts": [across], "found": across, "says": "and one in the bucket across the edge"},
		{"huts": [above, below], "found": above,
				"says": "two huts the same distance ahead: the one first in the day's order is its hut"},
		{"huts": [below, above], "found": below,
				"says": "two huts the same distance ahead, in the other order: the first is its hut"},
	]
	var streets := DayStreets.new()
	var crowd: Crowd = _rig.a_crowd(t, map, streets)
	for case in cases:
		var plan := RegionPlan.new()
		for hut: EventPlan in case["huts"]:
			plan.add_door_plan(hut)
		streets.replace_region_plan(plan)
		crowd.use_focus(null)
		crowd.start_day(1, _rng(1), Vector2(lane["centre"], along), false)
		# A walker that walks through a door is not held at it, so it only looks.
		var walker: CrowdAgent = _rig.an_actor(crowd, CrowdAgent.Kind.WALKER, Vector2(lane["centre"], along),
				Vector2.DOWN, 60.0, _rig.seed_for_door_answer(WalkerStrategy.DoorAnswer.PASSES))
		await PhysicsTicks.pass_ticks(t, 1)
		var wanted: EventPlan = case["found"]
		var hut := walker.lane().door_ahead()
		t.check(hut != null and hut.stands_at() == wanted.placed_at(),
				"%s, %s (found %s, wanted %s)" % [case["says"], side,
				hut.stands_at() if hut else "none", wanted.placed_at()])
	_rig.free_crowd(crowd)

## A car driving `direction` along a straight stretch of ordinary street on the axis `vertical`, with a
## closed gate (`Crowd.set_gates()`, which `main` hands the day's gates) sited ahead of it where the
## car begins to stop for one, a few pixels past the bucket edge nearest to the line the car drives
## along, so that the gate stands in the next bucket over and `Crowd._stop_for_gates()` finds it only by
## looking into the neighbour: the car is told to hold for it (`CrowdAgent.gate_hold`).
func _check_a_gate_across_a_bucket_edge_holds_the_car(t: TestRunner, vertical: bool, direction: float,
		bucket: float) -> void:
	var map := _city.map()
	var way: String = ("south" if direction > 0.0 else "north") if vertical \
			else ("east" if direction > 0.0 else "west")
	var lane: int = CrowdLanes.road_lane(Lattices.game().streets(vertical), direction)
	# A corridor whose lane for this direction is near enough a bucket edge that a gate within the
	# gate tolerance of it stands on the other side (an edge falls every 128px, so which corridors qualify is a fact
	# about the city and its lattice).
	var run := _a_straight_run_on(vertical, Lattices.game().cross_streets(vertical).block(), func(corridor: int) -> bool:
		var cross := CrowdLanes.lane_centre(Lattices.game().streets(vertical), corridor, lane)
		var off := absf(cross - roundf(cross / bucket) * bucket)
		return off >= 1.0 and off <= Crowd.GATE_LANE_TOLERANCE - 8.0 - 1.0)
	t.check(run.x >= 0, "%s: this city has a straight stretch of street with a lane near a bucket edge" % way)
	if run.x < 0:
		return
	RunCity.crowd(_city).start_day(1, _rng(1))
	RunCity.crowd(_city).clear()
	var start_tile := run.y + 1 if direction > 0.0 else run.y + Lattices.game().cross_streets(vertical).block() - 2
	var car: CrowdAgent = _rig.agent_on(_city, map, CrowdAgent.Kind.CAR, run.x, lane,
			Lattices.game().grid().axis(vertical).middle_of(start_tile), direction, vertical)
	var line := car.global_position.x if vertical else car.global_position.y
	var edge := roundf(line / bucket) * bucket
	var past_the_edge := edge + 8.0 * signf(edge - line)
	var ahead := CarStrategy.braking_distance(car.speed()) + TheCar.footprint().stop_line_setback(vertical) - 24.0
	var at := car.global_position + car.heading() * ahead
	if vertical:
		at.x = past_the_edge
	else:
		at.y = past_the_edge
	var gate := GateState.new(at)
	t.check(floori(past_the_edge / bucket) != floori(line / bucket)
			and absf(past_the_edge - line) < Crowd.GATE_LANE_TOLERANCE,
			"%s: the gate stands in the next bucket over (%.0fpx from the car's line, tolerance %.0f)"
			% [way, absf(past_the_edge - line), Crowd.GATE_LANE_TOLERANCE])
	var gates: Array[GateState] = [gate]
	RunCity.crowd(_city).set_gates(gates)
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.global_position))
	RunCity.crowd(_city).step(STEP)
	t.check(car.lane().gate_hold() < INF,
			"%s: a gate across a bucket edge from the car's line is found, and the car holds for it" % way)
	var none: Array[GateState] = []
	RunCity.crowd(_city).set_gates(none)

## A straight stretch of ordinary street, `length` tiles of it street all the way across and all the way
## down, on the axis `vertical` (a column of vertical streets or a row of horizontal ones), in the
## first corridor that `wanted` says yes to: the corridor and the first along tile, or `(-1, -1)`.
func _a_straight_run_on(vertical: bool, length: int, wanted: Callable) -> Vector2i:
	var map := _city.map()
	var blocks := Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
	var extent := map.size_in_tiles().y if vertical else map.size_in_tiles().x
	for corridor in range(1, CrowdLanes.corridor_count(blocks) - 1):
		if (vertical and corridor == map.main_road_corridor()) or not wanted.call(corridor):
			continue
		for start in range(4, extent - length - 4):
			var ordinary := true
			for along in range(start, start + length):
				if map.street_kind(vertical, corridor, along) != GameEnums.StreetKind.ORDINARY:
					ordinary = false
					break
				var street := Lattices.game().streets(vertical)
				for offset in street.width():
					var tile := Vector2i(street.start_of(corridor) + offset, along) if vertical \
							else Vector2i(along, street.start_of(corridor) + offset)
					if not map.is_street(tile) or map.is_closed(tile):
						ordinary = false
						break
				if not ordinary:
					break
			if ordinary:
				return Vector2i(corridor, start)
	return Vector2i(-1, -1)

## **A turn is a placement, and it has to look before it commits.** *(M38: "when a car turns into an
## occupied lane the other car just disappears.")*
##
## The test above is the one that has always been here, and it passes either way: the separation
## works, and that is the problem. `CarStrategy.divert()` picked an arm of a junction out of the tile map alone,
## so a car diverting round a closure materialised wherever that lane happened to be occupied — and
## the M27 rule that separation is positional then resolved it the only way it can, by *moving* a
## body. Resolving a queue front-to-back cascades, so the correction is the shortfall plus everything
## ahead of it. A probe parked at a closure measured turns landing 66px from another car 152px from
## the player, and **1627 corrections over ninety seconds with a worst of 134px** — two car lengths
## of road, gone in one frame, in plain sight. It is 146 and 66px now. The queue was always legal
## afterwards, which is exactly why nothing caught it.
##
## Two halves. The index, on its own, is the question a turning car asks; and the whole crowd, run
## for a minute, must not correct anybody by more than a car's own length in a single frame — a
## *relationship* ("a correction is a nudge, not a teleport") rather than a measured number.
func _test_a_car_looks_before_it_turns(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	var vertical_lane := CrowdAgent.make_lane_key(true, 3, 2, 1.0)
	var horizontal_lane := CrowdAgent.make_lane_key(false, 1, 2, 1.0)
	index.rebuild({vertical_lane: PackedFloat32Array([0.0, 400.0])})
	t.check(not index.room_at(vertical_lane, 20.0, TheCar.least_gap(Vector2.DOWN)),
			"there is no room a fifth of a car length behind a car")
	t.check(not index.room_at(vertical_lane, -30.0, TheCar.least_gap(Vector2.DOWN)),
			"nor just in front of one — a turn lands *in* a queue, so both sides count")
	t.check(index.room_at(vertical_lane, 200.0, TheCar.least_gap(Vector2.DOWN)),
			"and there is room in the gap between the two of them")
	t.check(index.room_at(horizontal_lane, 0.0, TheCar.least_gap(Vector2.RIGHT)),
			"a lane with nobody in it is free")
	# A box is looked at the same way: only the crossing arm's cars make it unfit.
	var box := Vector2i(3, 4)
	index.rebuild_boxes({box: 1})
	t.check(index.box_is_held_across(box, 2),
			"a car on the east-west arm may not be placed in a box a north-south car holds")
	t.check(not index.box_is_held_across(box, 1),
			"a car on the same arm is the lane's to space, not the box's")
	t.check(not index.box_is_held_across(Vector2i(3, 5), 2), "and a box nobody holds is free")
	index.hold_box(box, 2)
	t.check(index.box_is_held_across(box, 1),
			"a placement made this frame is seen by the next one")
	index.rebuild_boxes({box: 3})
	t.check(index.box_is_held_across(box, 1) and index.box_is_held_across(box, 2),
			"a car in a turn holds both arms")
	# The packed key tells every lane a car can be in apart.
	var seen := {}
	var distinct := true
	for vertical: bool in [false, true]:
		for corridor in range(-1, 12):
			for lane in range(-1, 8):
				for direction: float in [-1.0, 1.0]:
					var key := CrowdAgent.make_lane_key(vertical, corridor, lane, direction)
					distinct = distinct and not seen.has(key)
					seen[key] = true
	t.check(distinct, "every axis, corridor, lane and direction packs to a key of its own")

	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var was: Dictionary = {}
	var worst := 0.0
	for i in int(round(60.0 / STEP)):
		for agent in RunCity.crowd(_city).agents():
			agent.step(STEP)
		# Read the positions **between** the movement and the separation, so what is measured is
		# what the separation pass did and nothing else. Inferring it from a whole frame does not
		# work: a recycle is a teleport by design, and re-rolling a lane can land in the one it
		# just left, so there is no property of the agent that tells the two apart afterwards.
		for agent in RunCity.crowd(_city).agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR:
				was[agent] = agent.global_position
		RunCity.crowd(_city).space_out_the_traffic(STEP)
		if i == 0:
			# The first frame is the **day being built**, and it is the one frame where a large
			# correction is right: cars are placed along their corridors without consulting each
			# other, so a busy lane opens with ten of them inside each other and this pass is what
			# unpacks it. Nobody sees it — there is no previous frame of that street to have seen it
			# in — and pre-spacing them in `start_day` instead turns the random morning into tight
			# platoons at minimum headway, which three balance tests correctly object to.
			continue
		for agent: CrowdAgent in was:
			worst = maxf(worst, agent.global_position.distance_to(was[agent]))
	t.check(worst <= TheCar.least_gap(Vector2.DOWN),
			"the separation pass never moves a running car more than its own length in one frame "
			+ "(worst %.0fpx)" % worst)

## **The index is thrown away once a frame, and something has to be doing the throwing.**
##
## `TrafficIndex.claim()` is written to outlive the frame it was made in and no longer — the next
## rebuild replaces the lot — so nothing in it bounds its own growth. A rig that walks the agents
## without running the separation pass therefore leaves every recycle in a lane that never empties:
## sixty-five thousand entries after three thousand frames of the arterial, with `_recycle` scanning
## all of them six times over. That was **240 of the suite's 495 seconds**, spent inside a single
## test, and nothing could say so — a lane full of cars that left an hour ago is still a legal lane,
## and every assertion about the traffic passed the whole time.
##
## Stated as the exact rearmost place of every lane rather than as a bound, because there is an exact
## answer: the rebuild buckets every car once and claims are gone by then, so a lane's rearmost place
## is its rearmost car's, and a stale entry is one behind it.
func _test_the_traffic_index_is_emptied_every_frame(t: TestRunner) -> void:
	var index := TrafficIndex.new()
	RunCity.crowd(_city).use_traffic(index)
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	# Long enough that plenty of cars have left the field and come back, which is what claims a
	# place in a lane. The growth is visible within a frame or two of the first recycle, so this
	# does not need the minute the tests either side of it do.
	_advance(10.0)
	# The tick ends with the agents' steps, and a car that recycles in one claims a place that the
	# next tick's rebuild throws away, so the count is asked right after a rebuild.
	RunCity.crowd(_city).space_out_the_traffic(STEP)
	# The rearmost place the index holds in a lane is where the rearmost car in it stands, or the place
	# a car mid-turn has booked there: a turning car is in the queue it came from *and* has booked the
	# place in the lane it is turning into, which nothing else in the index would show. Entries left
	# over from the ten seconds of cars driving on would sit behind it. See
	# `Crowd.space_out_the_traffic`.
	var rearmost := {}
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		rearmost[agent.lane_key()] = minf(rearmost.get(agent.lane_key(), INF),
				agent.queue_position())
		if agent.is_turning():
			rearmost[agent.turn_lane_key()] = minf(rearmost.get(agent.turn_lane_key(), INF),
					agent.turn_landing())
	var stale := 0
	for key: int in rearmost:
		if absf(index.rearmost(key) - float(rearmost[key])) > 0.01:
			stale += 1
	t.check(rearmost.size() > 0 and stale == 0,
			"ten seconds on, no lane's index reaches behind the cars and turns in it rather than a "
			+ "day's worth of places (%d of %d lanes)" % [stale, rearmost.size()])
	# And a lane nobody is in or turning into holds no place at all.
	var haunted := 0
	for key in LANE_KEYS.all_keys():
		if not rearmost.has(key) and index.rearmost(key) != INF:
			haunted += 1
	t.check(haunted == 0,
			"and no lane with nobody in it or turning into it still holds a place (%d do)" % haunted)

## The least road between the back of a car and the nose of the one behind it in a lane, in px: below 0 for one inside the other.
func _least_road_between_two_cars_in_a_lane() -> float:
	var lanes: Dictionary[int, Array] = {}
	var long: Dictionary[int, float] = {}
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var key := agent.lane_key()
		long[key] = 2.0 * TheCar.half_length(Vector2.DOWN if agent.lane().is_vertical() else Vector2.RIGHT)
		if not lanes.has(key):
			lanes[key] = [] as Array[float]
		var queued: Array = lanes[key]
		queued.append(agent.queue_position())
	var closest := INF
	for key: int in lanes:
		var queue: Array[float] = lanes[key]
		queue.sort()
		for i in queue.size() - 1:
			closest = minf(closest, queue[i + 1] - queue[i] - long[key])
	return closest

## The relationship the headway rests on, stated rather than measured: a car has to be able to
## *reach* the speed its gap allows. If the headway were shorter than the time it takes to brake
## from cruise, the queue would resolve by interpenetration again however good the controller is.
func _test_a_car_can_honour_the_headway_it_keeps(t: TestRunner) -> void:
	var braking := Tuning.CAR_SPEED.y / Tuning.CAR_BRAKE
	t.check(Tuning.CAR_HEADWAY_TIME > braking,
			"the headway (%.2fs) outlasts the time to stop from full speed (%.2fs)"
			% [Tuning.CAR_HEADWAY_TIME, braking])
	t.check(TheCar.least_gap(Vector2.DOWN) > TheCar.half_length(Vector2.DOWN) * 2.0,
			"and a stopped queue leaves a car's length between bumpers (%.0f > %.0f)"
			% [TheCar.least_gap(Vector2.DOWN), TheCar.half_length(Vector2.DOWN) * 2.0])

## `--skip motion` (docs/DECISIONS.md, M140, "the crowd's scripts parked"):
## the crowd left out of motion (`Crowd.leave_out()`) steps nobody on its physics tick, and with
## it off the same tick moves the agents as it always did.
func _test_the_motion_skip_stops_an_agent_in_its_tracks(t: TestRunner) -> void:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(1, _rng(1))
	var agent: CrowdAgent = RunCity.crowd(_city).agents()[1]
	var at := agent.global_position
	RunCity.crowd(_city).leave_out(false, true)
	await _let_the_physics_run(2.0)
	t.check(agent.global_position == at,
			"under --skip motion the crowd's tick steps nobody: an agent has not moved after two "
			+ "seconds of ticks (%s)" % agent.global_position)
	RunCity.crowd(_city).leave_out(false, false)
	await _let_the_physics_run(2.0)
	t.check(agent.global_position != at,
			"with the flag off the tick steps it as it always does (%s -> %s)"
			% [at, agent.global_position])

## The crowd steps on the physics tick and is drawn interpolated between two ticks, as she is, so
## an agent's node takes part in physics interpolation; and a jump is drawn where it lands, never
## glided across: a recycle and a walker coming out of a checkpoint hut each reset the node's
## interpolation, while it is shown, since Godot drops a reset made on a node hidden in the tree.
func _test_the_crowd_is_drawn_between_ticks_and_a_jump_is_not(t: TestRunner) -> void:
	var map := _city.map()
	var run: Vector2i = _rig.a_straight_run(map, Lattices.across().block())
	t.check(run.x >= 0, "this city has a straight stretch of street to drive a car on")
	if run.x < 0:
		return
	RunCity.crowd(_city).start_day(1, _rng(1))
	RunCity.crowd(_city).clear()
	var car: CrowdAgent = _rig.agent_on(_city, map, CrowdAgent.Kind.CAR, run.x,
			CrowdLanes.road_lane(Lattices.up(), 1.0), Lattices.px_at(Vector2(0, run.y + 2)).y, 1.0)
	var mark := _ResetMark.new()
	car.add_child(mark)
	t.check(car.is_physics_interpolated_and_enabled(),
			"an agent is drawn interpolated between ticks")
	# Driving on in the field is no jump: nothing resets its drawing.
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(car.global_position))
	RunCity.crowd(_city).step(STEP)
	t.check(mark.resets == 0, "a car driving on is drawn gliding, not reset (%d)" % mark.resets)
	# The field moves away from it, as it does when she walks on: the car has left it, and the crowd
	# recycles it at the edge of the new one, where it lands.
	var was := car.global_position
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(map.world_size() - was))
	RunCity.crowd(_city).step(STEP)
	t.check(car.global_position.distance_to(was) > Tuning.TILE_SIZE,
			"the field moving away recycles the car to somewhere else (%s -> %s)"
			% [was, car.global_position])
	t.check(mark.resets == 1 and mark.reset_at == car.global_position,
			"a recycle resets the drawing to where the agent lands (%d)" % mark.resets)

## A walker held at a checkpoint hut goes in and comes out again drawn from where it comes out: it is
## shown again on the far side and the node's interpolation is reset there, while it is shown, so the
## hut's middle is not glided out of. Walked on a day with a region door, a walker whose answer is to be
## held (`_walker_held_at_a_hut()`) coming at the hut from 160px, on the crowd's own steps.
func _test_a_walker_out_of_a_hut_is_drawn_from_where_it_comes_out(t: TestRunner) -> void:
	var scene := _open_a_door_day(t)
	if scene.is_empty():
		return
	var city: City = scene["city"]
	var walker := _walker_held_at_a_hut(scene, scene["huts"][0], 160.0)
	var mark := _ResetMark.new()
	walker.add_child(mark)
	var went_in := false
	var came_out_at := -1
	var resets_when_out := -1
	var drawn_from := Vector2.INF
	var stands_at := Vector2.INF
	var frames := int(round(10.0 / STEP))
	for frame in frames:
		RunCity.crowd(city).step(STEP)
		if not walker.visible:
			went_in = true
		elif went_in and came_out_at < 0:
			came_out_at = frame
			resets_when_out = mark.resets
			drawn_from = mark.reset_at
			stands_at = walker.global_position
	t.check(went_in and came_out_at >= 0,
			"a walker held at a hut goes in (hidden) and comes out again (frame %d of %d)"
			% [came_out_at, frames])
	t.check(resets_when_out == 1,
			"it is shown out of the hut with the drawing reset there, once (%d resets)"
			% resets_when_out)
	# The tick that lets it out also steps it on, by no more than a frame's walk.
	t.check(drawn_from.distance_to(stands_at) <= Tuning.PEDESTRIAN_SPEED.y * STEP * 2.0,
			"and drawn from where it comes out (%s, %s)" % [drawn_from, stands_at])
	city.free()

## A city in a run of its own on the first day with a region door, the crowd started round the door's
## mouth and emptied, and the door's two sidewalk huts: the day's detaining door bodies standing on a
## sidewalk of the mouth, as the crowd builds its own huts from them (`Crowd.start_day()`).
func _open_a_door_day(t: TestRunner) -> Dictionary:
	var map := CityGenerator.generate(SEED, Lattices.game())
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	var door: StreetNetwork.Segment = null
	var used_day := -1
	for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		var closures_rng := RandomNumberGenerator.new()
		closures_rng.seed = hash("crowd-door-closures:%d:%d" % [SEED, day])
		city.start_day(state, day, closures_rng)
		var events_rng := RandomNumberGenerator.new()
		events_rng.seed = hash("crowd-door-events:%d:%d" % [SEED, day])
		var consumed: Array[String] = []
		RunCity.events(city).start_day(DaySpec.for_day(day), events_rng, consumed)
		if not city.streets().region_plan().door_segments().is_empty():
			door = city.streets().region_plan().door_segments()[0]
			used_day = day
			break
	t.check(door != null, "a sampled day carries a region door for the crowd to cross")
	if not door:
		city.free()
		return {}
	var default_at_a := map.region_of_node(StreetNetwork.node_of(door.a)) \
			< map.region_of_node(StreetNetwork.node_of(door.b))
	var at_a: bool = map.wall_stands_at_a(door.key(), default_at_a)
	var mouth := DoorGround.rect(map, door)
	RunCity.crowd(city).use_focus(null)
	RunCity.crowd(city).start_day(used_day, _rng(used_day), mouth.get_center())
	RunCity.crowd(city).set_gates(city.streets().region_plan().gate_states())
	RunCity.crowd(city).clear()
	var vertical := not door.horizontal
	var huts: Array[Vector2] = []
	for body in city.streets().region_plan().door_plans():
		if body.row().detains_for() <= 0.0 or not mouth.has_point(body.placed_at()):
			continue
		var across: float = body.placed_at().x if vertical else body.placed_at().y
		var street := Lattices.game().streets(vertical)
		if street.is_road(street.offset_at(street.coordinate_at(across))):
			continue    # the boom over the roadway, which is the cars' own
		huts.append(body.placed_at())
	t.check(huts.size() == 2, "the door stands a hut on each of its two sidewalks (%d)" % huts.size())
	if huts.size() != 2:
		city.free()
		return {}
	return {"city": city, "vertical": vertical, "at_a": at_a, "huts": huts}

## A walker on the sidewalk lane the hut at `hut` stands beside, `back` px short of it and walking at it,
## with a seed whose first roll gives it the answer to be held there
## (`test_crowd_bodies.gd`'s `seed_for_door_answer()`), pinned through the entry a task scene's actors
## take (`Crowd.add_recipe_actor()`).
func _walker_held_at_a_hut(scene: Dictionary, hut: Vector2, back: float) -> CrowdAgent:
	var city: City = scene["city"]
	var vertical: bool = scene["vertical"]
	var hut_across: float = hut.x if vertical else hut.y
	var hut_along: float = hut.y if vertical else hut.x
	var street := Lattices.game().streets(vertical)
	var corridor := CrowdLanes.corridor_at(street, hut_across)
	var lane := CrowdLanes.nearest_sidewalk(street, corridor, hut_across)
	# Toward the mouth from inside the door's own segment, whichever end the mouth is at.
	var direction := -1.0 if scene["at_a"] else 1.0
	var centre := CrowdLanes.walker_lane_centre(street, corridor, lane, street.sidewalk_lanes())
	var along := hut_along - direction * back
	var heading := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	var placed := RunCity.crowd(city).add_recipe_actor("walker-%d" % RunCity.crowd(city).agent_count(),
			CrowdAgent.Kind.WALKER, Vector2(centre, along) if vertical else Vector2(along, centre),
			heading, 60.0, _rig.seed_for_door_answer(WalkerStrategy.DoorAnswer.HELD))
	assert(placed["error"] == "", "the walker is placed: %s" % placed["error"])
	return placed["actor"]

## The morning's overlap resolve nudges some cars apart after every agent has entered the tree, so
## the drawing is reset after it: each agent's last reset (noted by a child that every agent is
## handed as it enters the tree, since a reset reaches an agent's children) was made where the agent
## stands now, never where it stood before the resolve moved it.
func _test_the_morning_resolve_is_not_drawn_as_a_slide(t: TestRunner) -> void:
	var marks := _start_a_day_marked(1, 3)
	var off := 0
	for mark in marks:
		var agent := mark.get_parent() as CrowdAgent
		if mark.reset_at != agent.global_position:
			off += 1
	t.check(not marks.is_empty() and off == 0,
			"after start_day no agent's drawing was last reset away from where it stands (%d of %d)"
			% [off, marks.size()])

## Starts the day `day` (from the stream of `stream_day`, which is the day's own unless given) with a
## `_ResetMark` handed to every agent as the day's crowd enters the tree: the first start finds the
## layer the agents are added to, and the second is the day itself, the same one over again
## (`_test_the_same_day_makes_the_same_crowd`).
func _start_a_day_marked(day: int, stream_day := -1) -> Array[_ResetMark]:
	var rng_day := day if stream_day < 0 else stream_day
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(day, _rng(rng_day))
	var layer := RunCity.crowd(_city).agents()[0].get_parent()
	var marks: Array[_ResetMark] = []
	var hand_one_out := func(node: Node) -> void:
		var mark := _ResetMark.new()
		marks.append(mark)
		node.add_child(mark)
	layer.child_entered_tree.connect(hand_one_out)
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(day, _rng(rng_day))
	layer.child_entered_tree.disconnect(hand_one_out)
	return marks

## Notes where its parent stood each time the parent's physics interpolation was reset.
class _ResetMark extends Node:
	var reset_at := Vector2.INF
	## How many resets have reached the agent since the mark was handed to it.
	var resets := 0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
			resets += 1
			reset_at = (get_parent() as Node2D).global_position

# ------------------------------------------------------------------- helpers ---

func _first_of(kind: CrowdAgent.Kind, except: CrowdAgent = null) -> CrowdAgent:
	for agent in RunCity.crowd(_city).agents():
		if agent.lane().kind() == kind and agent != except:
			return agent
	return null

## Lets the crowd's own physics tick (`Crowd._physics_process()`, in the tree) run for `seconds` of
## game time: real physics frames, under `Engine.time_scale` so there are fewer of them. The scale
## makes each tick last `FAST_SCALE` times longer (as `test_meters.gd`'s `_simulate_fast()` does), so
## the frames are counted in the scaled tick and one more passes once the scale is restored.
func _let_the_physics_run(seconds: float) -> void:
	var frame := 1.0 / Engine.physics_ticks_per_second * FAST_SCALE
	var clock := Engine.time_scale
	Engine.time_scale = FAST_SCALE
	for i in maxi(1, int(round(seconds / frame))):
		await _city.get_tree().physics_frame
	Engine.time_scale = clock
	await _city.get_tree().physics_frame

func _step(agent: CrowdAgent, seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		agent.step(STEP)

## The first zebra far enough ahead of a car that it has room to stop for it. Anything closer
## than the braking distance it legitimately cannot stop for — since M29 it *commits* and clears
## the crossing instead — and the horn is the contract there rather than the brake.
##
## The floor is written out of the constants rather than as a tile count, because it moved when
## the stop line arrived: a car now needs its braking distance **plus the setback**, and a
## hard-coded "three tiles" was silently a tile short of that.
## Since M41 it returns the tile that **begins** a run of paint, not any tile of one. A car stops
## short of the whole zebra, and a zebra is two tiles on an ordinary street and six where a road
## crosses a pedestrianised one — so a person standing on the far tile of a deep one is somebody
## the car legitimately cannot stop for, which read as the give-way being broken.
func _crossing_ahead_of(agent: CrowdAgent) -> Vector2:
	var forward := agent.heading()
	var floor_px := CarStrategy.braking_distance(Tuning.CAR_SPEED.y) + TheCar.footprint().stop_line_setback(false)
	var first := ceili((floor_px + Tuning.TILE_SIZE) / float(Tuning.TILE_SIZE))
	var was_paint := false
	for step in range(0, ceili(Tuning.CAR_ZEBRA_SIGHT / float(Tuning.TILE_SIZE)) + 1):
		var at := agent.global_position + forward * float(step * Tuning.TILE_SIZE)
		var paint := _city.map().tile_type_at_world(at) == GameEnums.TileType.CROSSING
		if paint and not was_paint and step >= first:
			return at
		was_paint = paint
	return Vector2.INF

## A grid where every street is equally loud is a grid with nothing to choose between. The
## arterial has to be the loud one, and it has to be the *same* one every morning.
func _test_the_arterial_is_the_busiest_street(t: TestRunner) -> void:
	var arterial := _city.map().main_road_corridor()
	var busiest := CrowdLanes.busyness_for(_city.map(), true, arterial, true)
	for index in CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x):
		if index == arterial:
			continue
		t.check(CrowdLanes.busyness_for(_city.map(), true, index, true) < busiest,
				"corridor %d is quieter than the arterial" % index)
	# And there is exactly **one** of it. *(Playtest 13, finding 7.)* `busyness` used to answer
	# `index == arterial_index(blocks)` with `blocks` taken from whichever axis it was asked
	# about, so the middle corridor of the east-west axis was weighted as an arterial too —
	# M41 abolished the second main road everywhere except here, and the phantom held more cars
	# than the real one. A hierarchy is only a hierarchy if there is one of the top thing.
	for index in CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.y):
		t.check(CrowdLanes.busyness_for(_city.map(), false, index, true) < busiest,
				"east-west corridor %d is an ordinary street, not a second spine" % index)

## **Nothing walks into a cul-de-sac's wall.** *(Playtest 15, finding 1: "cars and people go
## through cul-de-sacs".)*
##
## The crowd is the one thing in the game that travels the lattice without consulting
## `blocked_segments()`, and it did not need to: a dead end is one street with its far end **built
## over**, so the tiles say so. What it did need was to *look* at them. The avoidance was a single
## probe fired seven tiles ahead, which answers "is there something coming up" and looks straight
## past a two-tile wall into the open road behind it — so an agent that entered the street from the
## junction beside the wall never saw it and walked into the building.
##
## Measured before the fix, over forty seconds at a dead end: **eight agents inside a wall at once,
## and something in one on 87% of frames** across three seeds. Near zero after.
##
## The field is built **at a dead end** rather than at the doorstep, and that is the whole reason
## this test can see anything: the crowd is a population of the box around the player, so a wall
## the box never contains is a wall nothing was ever going to reach. The first version of this
## probe stood at the front door and reported a clean bill of health on a build that was visibly
## broken.
##
## **Zero is the only acceptable end state, and it is the one asserted here.** `LaneMover.
## nudge_back()` and `CarStrategy.join_the_back_of_the_queue()` are the two places a traffic queue's own
## spacing arithmetic moves a car with no notion of the map underneath it, so both refuse a move
## that would land on ground `LaneStrategy.cannot_go_on()` refuses — a car grazing a big building's own footprint
## by one tile was exactly that, an unguarded backward shove across a junction into whatever
## bordered it.
func _test_nothing_walks_into_a_hard_blocker(t: TestRunner) -> void:
	var walls := {}
	var built_over := _city.map().streets_built_over()
	for key: Vector3i in built_over:
		var rect: Rect2i = built_over[key]
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				walls[Vector2i(x, y)] = true
	t.check(not walls.is_empty(), "this city has hard blockers to walk into (%d streets built over)"
			% built_over.size())

	# She stands in a dead end: a street of which only the wall across one end was built over, where
	# a landmark or an apartment complex builds the whole street over.
	var at := _city.map().doorstep_world_position()
	for key: Vector3i in built_over:
		var segment := _city.map().street_network().by_key(key)
		if built_over[key] == segment.tile_rect():
			continue
		at = _city.map().tile_rect_to_world(segment.tile_rect()).get_center()
		break
	RunCity.crowd(_city).start_day(1, _rng(1), at)

	var worst := 0
	var frames := int(round(40.0 / STEP))
	RunCity.crowd(_city).use_focus(FakeCrowdFocus.new(at))
	for frame in frames:
		RunCity.crowd(_city).step(STEP)
		var inside := 0
		for agent in RunCity.crowd(_city).agents():
			if walls.has(_city.map().world_to_tile(agent.position)):
				inside += 1
		worst = maxi(worst, inside)
	t.check(worst == 0, "nobody ever stands inside a hard blocker (worst %d at once)" % worst)

## **A walker turned into a corridor by a shut way** (`WalkerStrategy.divert()`) has no pavement chosen
## for it beforehand, so it lands on the one nearest where it stands *once it has turned*: measured
## across the new corridor and on the new axis. The body walks corridor 1 vertically, level across it
## with offset 0 (the first lane of one footway; offsets 0 and 1 are one footway, 4 and 5 the other),
## and turns into corridor 2, where it stands level with offset 4 (the first lane of the other
## footway); it lands on offset 4. A landing chosen before the switch (by the old axis) or by the
## old corridor lands on offset 0. A turn is one event
## (`Lane.turn_into()`) so that the order of its parts is the mover's, not the caller's.
func _test_a_walker_turned_into_a_corridor_lands_on_the_pavement_nearest_it_once_turned(t: TestRunner) -> void:
	var agent := CrowdAgent.new()
	agent.setup(CrowdAgent.Kind.WALKER, _city.map(), CrowdField.new(_city.map(), Vector2.ZERO), 7, 0.0)
	agent.position = Vector2(CrowdLanes.lane_centre(Lattices.up(), 1, 0), CrowdLanes.lane_centre(Lattices.across(), 2, 4))
	agent.lane().start_in_a_lane(true, 1, 0, 1.0, 40.0)
	agent.lane().turn_into(false, 2, -1.0, -1, 1)
	t.check(agent.lane().lane_index() == 4,
			"with no pavement chosen it lands on the one nearest where it stands once turned (offset %d, not 4)"
			% agent.lane().lane_index())
	agent.free()


## **A spine whose lights are out still carries its traffic**: right before left and "nothing enters
## a box it cannot leave" hold a five-times-busier street together without a light. Stated against
## the lit spine on the same day rather than as a speed, since what is being asked is that the dark
## one is no car park by comparison. The lights are put out by the one flag the blackout sets
## (`TrafficSignals.use_power()`); that the blackout does so is `tests/test_blackout.gd`'s.
##
## It has to come from a city the generator can produce, since what it asks is a measurement between
## the signals and the crowd's junction rule over the cars on the spine's streets (writing-tests,
## "Which map a test uses"). The city is day 14's as the game starts it, with the closures that day
## draws, and the day starts no events: a protest the day's draw stands on the spine's crossings
## stops its cars lit or dark, which is the density's question, not the lights'. The case is the
## last of its part, since it leaves the city on day 14.
func _test_a_dark_spine_keeps_moving(t: TestRunner) -> void:
	var day := Tuning.RUN_LENGTH_DAYS
	var state := CityState.new()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _dark_spine_rng("closures"))
	var lit: Vector2 = await _spine_traffic(t)
	var lit_samples := _spine_samples
	_city.traffic_signals().use_power(false)
	var dark: Vector2 = await _spine_traffic(t)
	_spine_samples = mini(_spine_samples, lit_samples)
	print("[test_crowd_streets] spine traffic over 40s, lit: mean %.0f px/s, %.0f%% stopped; "
			% [lit.x, lit.y * 100.0] + "dark: mean %.0f px/s, %.0f%% stopped"
			% [dark.x, dark.y * 100.0])
	t.check(_spine_samples > 0, "there were cars on the spine to sample (%d samples)" % _spine_samples)
	t.check(dark.x >= lit.x * 0.8,
			"the dark spine carries its traffic about as fast as the lit one (%.0f vs %.0f px/s)"
			% [dark.x, lit.x])
	t.check(dark.y < 0.5, "and most of it is moving at any instant (%.0f%% stopped)"
			% (dark.y * 100.0))
	_city.traffic_signals().use_power(true)


func _dark_spine_rng(label: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("dark spine:%d:%s" % [SEED, label])
	return rng

## Mean speed and stopped share of the cars on the spine, sampled every half second over forty
## seconds of the crowd's own physics ticks, with a stroller standing on the sidewalk beside the
## spine for the crowd to make way for, so the field is over the spine and the cars there are the
## ones being simulated. The spine is lit or dark as the city has it.
func _spine_traffic(t: TestRunner) -> Vector2:
	RunCity.crowd(_city).use_focus(null)
	RunCity.crowd(_city).start_day(Tuning.RUN_LENGTH_DAYS, _dark_spine_rng("traffic"))
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	_city.add_child(her)
	her.set_physics_process(false)
	her.global_position = _sidewalk_beside_the_spine()
	RunCity.simulation(_city).meet_her(her)
	var totals := {"speed": 0.0, "stopped": 0, "samples": 0}
	var sample := func(ticks: int) -> bool:
		if ticks % 30 != 0:
			return false
		for agent in RunCity.crowd(_city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR or not agent.travelling_vertically() \
					or not _city.map().is_main_road(true, CrowdLanes.corridor_at(Lattices.up(), agent.position.x)):
				continue
			totals.samples += 1
			totals.speed += agent.speed()
			if agent.speed() < Tuning.CAR_STOPPED_SPEED:
				totals.stopped += 1
		return false
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(40.0, 1.0), PhysicsTicks.FASTER, sample)
	RunCity.simulation(_city).meet_her(null)
	her.free()
	_spine_samples = totals.samples
	return Vector2(totals.speed / maxf(1.0, totals.samples),
			float(totals.stopped) / maxf(1.0, totals.samples))

## A sidewalk tile beside the spine at the map's middle height, where a body stands off the
## carriageway the cars drive on.
func _sidewalk_beside_the_spine() -> Vector2:
	var row := _city.map().size_in_tiles().y / 2
	for x in range(_city.map().main_road_corridor() * Lattices.up().period(),
			_city.map().main_road_corridor() * Lattices.up().period() + Lattices.up().width() + 1):
		var tile := Vector2i(x, row)
		if _city.map().tile_at(tile) == GameEnums.TileType.SIDEWALK:
			return _city.map().tile_to_world(tile)
	return _city.map().tile_to_world(Vector2i(
			_city.map().main_road_corridor() * Lattices.up().period(), row))
