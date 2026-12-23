extends RefCounted
## The meter rules from docs/MECHANICS.md.
##
## These are the numbers the whole game is balanced on and none of them are visible in a
## screenshot, so they get asserted rather than eyeballed.

## How much faster the long stretches run (see `_simulate_fast()`).
const FAST_SCALE := 21.0

## One frame, for `_simulate(ONE_FRAME)`: the least a stretch can last.
const ONE_FRAME := 0.0

## Stands in for the city: the baby only ever asks these three questions.
class FakeWorld extends WorldContext:
	var calm := false
	var alley := false
	var noise := 0.0

	# The ground answers with a **rate** since M52, and a fake that answers with a bool would be
	# testing an interface the baby no longer has. `calm` stands for the base four-block zone;
	# nothing here is about size, which is `City`'s question and `test_generator`'s to check.
	## Overrides WorldContext.sleepiness_multiplier.
	func sleepiness_multiplier(_world_position: Vector2) -> float:
		return Tuning.sleepiness_calm_multiplier(Tuning.CALM_ZONE_BLOCKS ** 2) if calm else 1.0

	## Overrides WorldContext.is_alley.
	func is_alley(_world_position: Vector2) -> bool:
		return alley

	## `Baby` sums `excitement_sources_at()` and traces each pair's own share back to its source's
	## `accumulate_landed()`. This fake has no real body to attribute `noise` to, so it hands out a
	## source of no field of its own standing on itself — no test here reads a colour, only the
	## meter arithmetic `noise` feeds.
	var _noise := ExcitementSource.new(self)

	## The one source the fake hands out, so a test reads what landed from it.
	func noise_source() -> ExcitementSource:
		return _noise

	## Overrides WorldContext.excitement_sources_at.
	func excitement_sources_at(_world_position: Vector2) -> Array:
		return [[_noise, noise]] if noise > 0.0 else []

## A bus of the game's own kind for the baby to report on, with nobody else listening to it.
const _BUS := preload("res://src/autoload/event_bus.gd")

var _world: FakeWorld
var _stroller: Stroller
var _baby: Baby
var _bus: _BUS

func run(t: TestRunner) -> void:
	_test_falloff(t)
	_test_telegraph_contract(t)
	await _test_walking_fills_sleepiness(t)
	_test_a_day_cannot_be_won_on_street_gain_alone(t)
	_test_one_calm_stretch_wins_a_day(t)
	_test_a_day_is_a_minute_of_play_with_a_grace_of_three(t)
	_test_standing_still_is_worse_than_walking_but_affordable(t)
	await _test_a_street_day_never_settles_and_a_park_day_does(t)
	await _test_calm_zone_speeds_sleep(t)
	await _test_idle_drains_sleepiness(t)
	await _test_a_walk_in_any_direction_settles_her(t)
	await _test_running_blocks_sleep_and_excites(t)
	await _test_calm_threshold_freezes_sleepiness(t)
	await _test_only_motion_settles_her(t)
	await _test_alley_trickle(t)
	await _test_falls_asleep(t)
	await _test_sleeping_baby_is_less_sensitive(t)
	await _test_wakes_up_with_penalty(t)
	await _test_full_excitement_cries(t)
	await _test_one_bump_no_longer_ends_the_day(t)
	await _test_a_sustained_source_at_the_top_cries(t)
	await _test_the_overflow_mass_needs_both_size_and_time(t)
	await _test_the_overflow_mass_drains_with_the_window(t)
	await _test_the_decay_window_holds_what_the_bar_gave_back(t)
	await _test_a_quiet_pass_from_a_calm_bar_gives_back_only_what_arrived(t)
	await _test_the_stepping_takes_the_decay_the_frame_takes(t)
	_test_a_calm_bar_fed_late_gives_back_only_what_arrives(t)
	_test_the_stepping_never_takes_more_than_the_decay_it_has_steps_for(t)
	await _test_her_own_noise_is_stepped_with_the_sources(t)
	_test_the_stepping_changes_nothing(t)

# ------------------------------------------------------------- pure numbers ---

func _test_falloff(t: TestRunner) -> void:
	t.close_to(Field.falloff(0.0, 10.0, 40.0, 150.0), 10.0, "falloff at centre is full")
	t.close_to(Field.falloff(40.0, 10.0, 40.0, 150.0), 10.0, "falloff at inner edge is full")
	t.close_to(Field.falloff(150.0, 10.0, 40.0, 150.0), 0.0, "falloff at outer edge is zero")
	t.close_to(Field.falloff(200.0, 10.0, 40.0, 150.0), 0.0, "falloff beyond outer is zero")
	# `1 - t^2`, so the midpoint sits at three quarters rather than at the quarter the old
	# quadratic gave. *(Playtest 07, finding 18.)* The shape is the design — an obstacle has to
	# cost something from a distance or it is a thing to bump into rather than to route around —
	# so this is asserted as the number it is, and the note on `Field.falloff` says why.
	t.close_to(Field.falloff(95.0, 10.0, 40.0, 150.0), 7.5, "falloff midpoint is three quarters")
	t.check(Field.falloff(130.0, 10.0, 40.0, 150.0) > 2.0,
			"and three quarters of the way out it is still worth more than the walking decay")

	var previous := 11.0
	for d in range(0, 160, 5):
		var value := Field.falloff(float(d), 10.0, 40.0, 150.0)
		t.check(value <= previous + 0.0001, "falloff never rises with distance (d=%d)" % d)
		previous = value

func _test_telegraph_contract(t: TestRunner) -> void:
	# A player walking away the instant an event appears must clear the outer radius.
	var required := Tuning.required_telegraph_time(40.0, 150.0, false)
	t.close_to(required, 110.0 / Tuning.WALK_SPEED, "telegraph time covers the escape distance")
	t.close_to(Tuning.required_telegraph_time(40.0, 150.0, true), required * 2.0,
			"hard-fail events need double the margin")
	t.check(Tuning.validate_event("fair", required + 0.5, 40.0, 150.0, false),
			"a generous telegraph validates")

# ------------------------------------------------------------------ the rig ---

func _build(t: TestRunner) -> void:
	_world = FakeWorld.new()
	t.add_child(_world)
	_stroller = Stroller.new()
	# The name matters: Stroller's @onready looks the camera up by path.
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_stroller.add_child(camera)
	t.add_child(_stroller)
	_stroller.set_physics_process(false)  # the test sets her velocity; only the baby runs
	_baby = Baby.new()
	_stroller.add_child(_baby)
	_baby.set_world(_world)
	_bus = _BUS.new()
	_baby.use_bus(_bus)

func _teardown() -> void:
	_stroller.free()
	_world.free()
	_bus.free()

## Lets whole physics frames pass with the baby in the tree: its own `_physics_process()` runs her
## meters, one fixed step per frame (the project's own physics rate, `Engine.physics_ticks_per_second`).
func _simulate(seconds: float) -> void:
	await PhysicsTicks.pass_ticks_faster(_baby, maxi(1, int(round(seconds * Engine.physics_ticks_per_second))),
			PhysicsTicks.FASTER)

## A long stretch of real physics frames in a fraction of the wall time: the engine hands each
## frame `1 / Engine.physics_ticks_per_second * Engine.time_scale` seconds, so the clock is sped
## up for the stretch and put back after it. The frame in progress when the scale changes keeps
## the delta it started with, so one frame passes at the normal scale before the caller goes on;
## a check after this reads a range, not an exact sum.
func _simulate_fast(seconds: float) -> void:
	var frame := 1.0 / Engine.physics_ticks_per_second * FAST_SCALE
	var clock := Engine.time_scale
	Engine.time_scale = FAST_SCALE
	for i in maxi(1, int(round(seconds / frame))):
		await _baby.get_tree().physics_frame
	Engine.time_scale = clock
	await _baby.get_tree().physics_frame

func _walk() -> void:
	_stroller.velocity = Vector2(Tuning.WALK_SPEED, 0.0)

func _sprint() -> void:
	_stroller.velocity = Vector2(Tuning.RUN_SPEED, 0.0)

func _stand() -> void:
	_stroller.velocity = Vector2.ZERO

# ------------------------------------------------------------- sleepiness ---

func _test_walking_fills_sleepiness(t: TestRunner) -> void:
	_build(t)
	_walk()
	await _simulate(10.0)
	t.close_to(_baby.sleepiness_level(), Tuning.SLEEPINESS_GAIN_WALKING * 10.0,
			"walking fills sleepiness at the base rate", 0.1)
	_teardown()

## Finding 2: circling the starting block filled the meter, so the city was decoration.
## The guarantee has to be arithmetic rather than a hope about how loud the streets are — a
## quiet back street never freezes the meter, so nothing else stops a player walking in
## circles all day.
func _test_a_day_cannot_be_won_on_street_gain_alone(t: TestRunner) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var whole_day := Tuning.SLEEPINESS_GAIN_WALKING * Tuning.day_length(day)
		t.check(whole_day < Tuning.METER_MAX,
				"day %d cannot be won on street walking alone (%.0f of %.0f)"
				% [day, whole_day, Tuning.METER_MAX])
		t.check(whole_day > Tuning.METER_MAX * 0.5,
				"day %d still makes real progress on the way (%.0f of %.0f)"
				% [day, whole_day, Tuning.METER_MAX])

## The other half of the pitch: calm ground has to finish a day comfortably, not barely.
## Measured against the *short* day, because the curfew one is the strict case.
func _test_one_calm_stretch_wins_a_day(t: TestRunner) -> void:
	var stretch := Tuning.METER_MAX / Tuning.sleepiness_gain_calm()
	var short_day := Tuning.day_length(Tuning.RUN_LENGTH_DAYS)
	t.check(stretch < short_day * 0.6,
			"a calm stretch fills the meter in %.0fs, well inside the %.0fs day"
			% [stretch, short_day])

## M18's target, as arithmetic: **a day walked well is about a minute, and dusk is a grace
## of three.** Measured on the friendliest day the generator can produce — the nearest legal
## calm ground, walked to in a straight line with nothing in the way — so this is the floor
## a real day is measured up from, not a prediction of one.
##
## It is a relationship and not a stopwatch on purpose. What has to stay true is that the
## clock is *slack* for a well-walked day and the meter is not the thing standing in the way;
## the difficulty is supposed to be the walk. Both halves matter: a floor under 30s would
## mean the day is over before it starts, and a floor over the grace would mean dusk is the
## real opponent again, which is what M18 was undoing.
func _test_a_day_is_a_minute_of_play_with_a_grace_of_three(t: TestRunner) -> void:
	# The walk the generator asks of the game's lattice: as many periods as its tiles are on the lattice they are set on.
	var periods := Lattices.up().period() + Lattices.across().period()
	var walk := CityGenerator.MIN_HOME_TO_PARK_TILES * periods / (2.0 * CityGenerator.HOME_TO_PARK_REFERENCE_PERIOD_TILES)
	var leg := walk * Tuning.TILE_SIZE / Tuning.WALK_SPEED
	var banked := Tuning.SLEEPINESS_GAIN_WALKING * leg
	var stretch := (Tuning.METER_MAX - banked) / Tuning.sleepiness_gain_calm()
	var shortest := leg + stretch + leg
	t.check(shortest > 30.0,
			"the shortest possible day is %.0fs, which is still a walk" % shortest)
	t.check(shortest < 90.0,
			"the shortest possible day is %.0fs, near the minute it is aimed at" % shortest)
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		t.check(shortest < Tuning.day_length(day) * 0.6,
				"day %d's %.0fs of dusk is a grace, not the target (floor %.0fs)"
				% [day, Tuning.day_length(day), shortest])

func _test_standing_still_is_worse_than_walking_but_affordable(t: TestRunner) -> void:
	t.check(Baby.SLEEPINESS_DRAIN_IDLE > Tuning.SLEEPINESS_GAIN_WALKING,
			"standing still loses ground rather than merely failing to gain it")
	t.check(Baby.SLEEPINESS_DRAIN_IDLE < Tuning.sleepiness_gain_calm(),
			"a pause in a park costs less than the park gives, so stopping stays a move")

## The claim end to end, on a fake world where nothing is happening at all. Even with no
## events and no crowd — the friendliest possible day — the street cannot finish it and one
## calm stretch can, with time left over to walk home.
func _test_a_street_day_never_settles_and_a_park_day_does(t: TestRunner) -> void:
	_build(t)
	_walk()
	await _simulate_fast(Tuning.day_length(1))
	t.check(_baby.condition() == GameEnums.BabyState.AWAKE
			and _baby.sleepiness_level() < Tuning.METER_MAX,
			"a whole day of undisturbed street walking still does not settle her")
	_teardown()

	_build(t)
	_walk()
	var walk_out := 45.0
	await _simulate_fast(walk_out)          # the walk out to the park
	_world.calm = true
	var elapsed := walk_out
	var short_day := Tuning.day_length(Tuning.RUN_LENGTH_DAYS)
	while _baby.condition() != GameEnums.BabyState.ASLEEP and elapsed < short_day:
		await _simulate(1.0)
		elapsed += 1.0
	t.check(_baby.condition() == GameEnums.BabyState.ASLEEP,
			"a walk out plus one calm stretch does settle her")
	t.check(elapsed < short_day * 0.75,
			"and settles her by %.0fs, leaving the walk home inside the %.0fs day"
			% [elapsed, short_day])
	_teardown()

func _test_calm_zone_speeds_sleep(t: TestRunner) -> void:
	_build(t)
	_world.calm = true
	_walk()
	await _simulate(10.0)
	t.close_to(_baby.sleepiness_level(),
			Tuning.SLEEPINESS_GAIN_WALKING * Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER * 10.0,
			"a calm zone multiplies the sleepiness gain", 0.1)
	_teardown()

func _test_idle_drains_sleepiness(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(50.0, _baby.excitement_level())
	_stand()
	await _simulate(10.0)
	t.close_to(_baby.sleepiness_level(), 50.0 - Baby.SLEEPINESS_DRAIN_IDLE * 10.0,
			"standing still drains sleepiness", 0.1)
	_teardown()

## At a slant the length of a walking velocity rounds to a hair over the walking speed in some directions
## and not in others, so every tick of a walk all the way round must settle her, whichever way it goes.
func _test_a_walk_in_any_direction_settles_her(t: TestRunner) -> void:
	_build(t)
	var unsettled: Array[int] = []
	for degrees in range(0, 360, 5):
		_stroller.velocity = Vector2.from_angle(deg_to_rad(degrees)) * Tuning.WALK_SPEED
		var before := _baby.sleepiness_level()
		await _simulate(ONE_FRAME)
		if _baby.sleepiness_level() <= before or _baby.stall_reason() != "":
			unsettled.append(degrees)
	t.check(unsettled.is_empty(),
			"walking settles her whichever way the walk goes (not at %s degrees)" % [unsettled])
	_teardown()

func _test_running_blocks_sleep_and_excites(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(50.0, _baby.excitement_level())
	_sprint()
	await _simulate(1.0)
	t.close_to(_baby.sleepiness_level(), 50.0, "running neither fills nor drains sleepiness", 0.1)
	t.close_to(_baby.excitement_level(),
			(Baby.EXCITEMENT_FROM_RUNNING - Baby.EXCITEMENT_DECAY_RUNNING) * 1.0,
			"a full sprint raises excitement at the net rate", 0.15)
	_teardown()

func _test_calm_threshold_freezes_sleepiness(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(40.0, Tuning.EXCITEMENT_CALM_THRESHOLD + 5.0)
	# Noise exactly cancels the walking decay, so excitement holds above the threshold.
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING
	_walk()
	await _simulate(4.0)
	t.close_to(_baby.sleepiness_level(), 40.0,
			"sleepiness is frozen, not drained, above the calm threshold", 0.05)
	t.close_to(_baby.excitement_level(), Tuning.EXCITEMENT_CALM_THRESHOLD + 5.0,
			"excitement holds when incoming equals decay", 0.05)
	_teardown()

# ------------------------------------------------------------- excitement ---

## From a calm bar the decay window counts what the bar gave back, so a source's net
## (`ExcitementSource.net_landed()`) is what raised the bar: the nets sum to the bar's rise, as the
## halo's doc says. The pass has the dog walker's shape: she walks on an empty bar with nothing near,
## then the noise starts, so the window covers time the bar sat empty. A window that counted
## walking's nominal rate would read about 30 points of decay against about 24 landed and a rise of
## about 12, and floor the net at zero.
func _test_the_decay_window_holds_what_the_bar_gave_back(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(40.0, 0.0)
	_walk()
	await _simulate(3.0)
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING * 2.0
	await _simulate(2.0)
	var source := _world.noise_source()
	var landed := source.landed()
	var rise := _baby.excitement_level()
	t.check(rise > 5.0 and landed > rise, "the source lifted the bar and some of it was given back (%.2f, %.2f)" % [rise, landed])
	t.close_to(_baby.decay_in_window(), landed - rise,
			"the window holds the decay the bar took: what landed less what stayed", 0.05)
	t.close_to(ExcitementSource.net_landed(landed, landed, _baby.decay_in_window()), rise,
			"the net of the only source is the bar's rise", 0.05)
	_teardown()

## A pass that costs her nothing from a calm bar: the noise stays under the walking decay, the bar
## stays empty and the window holds only the little that arrived, so no net is invented either way.
func _test_a_quiet_pass_from_a_calm_bar_gives_back_only_what_arrived(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(40.0, 0.0)
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING * 0.5
	_walk()
	await _simulate(4.0)
	var landed := _world.noise_source().landed()
	t.close_to(_baby.excitement_level(), 0.0, "the bar stays empty", 0.001)
	t.close_to(_baby.decay_in_window(), landed, "an empty bar gave back only what arrived", 0.05)
	t.close_to(ExcitementSource.net_landed(landed, landed, _baby.decay_in_window()), 0.0,
			"the pass costs her nothing and its net is zero", 0.001)
	_teardown()

## **The stepping through the horizon and the frame take the same decay, exactly.** One physics
## frame of a baby with an empty decay window, walking outside an alley, under a steady noise, against
## `decay_taken_over()` of a one-entry series holding that noise and a step of the frame's length,
## asked before the frame: what the window holds after the frame is the answer, bit for bit. Three
## bars: empty under the decay rate (the bar gives back only what arrives), mid bar (the whole
## decay) and at the cap with the noise over the decay (the ceiling takes nothing from it).
func _test_the_stepping_takes_the_decay_the_frame_takes(t: TestRunner) -> void:
	var frame := 1.0 / float(Engine.physics_ticks_per_second)
	var cases := [
		["an empty bar under the decay rate", 0.0, Tuning.EXCITEMENT_DECAY_WALKING * 0.5],
		["a mid bar", 40.0, Tuning.EXCITEMENT_DECAY_WALKING * 2.0],
		["a bar at the cap, the noise over the decay", Tuning.METER_MAX,
				Tuning.EXCITEMENT_DECAY_WALKING * 3.0],
	]
	for entry: Array in cases:
		_build(t)
		_baby.seed_meters(40.0, entry[1] as float)
		_world.noise = entry[2] as float
		_walk()
		var series := PackedFloat64Array([_world.noise * _baby.current_sensitivity()])
		var stepped := _baby.decay_taken_over(series, frame)
		await PhysicsTicks.pass_ticks(_baby, 1)
		t.check(_baby.decay_in_window() == stepped,
				"%s: the frame took what the stepping said (%s, %s)"
				% [entry[0], _baby.decay_in_window(), stepped])
		t.check(stepped > 0.0, "%s: and it took something" % entry[0])
		_teardown()

## From an empty bar with income only in the last 1.5 s of the horizon, above the decay rate, it
## takes the decay for those 1.5 s alone (9 walking), not the whole 30 the nominal rate would; from a
## bar at 50 it takes the whole of it.
func _test_a_calm_bar_fed_late_gives_back_only_what_arrives(t: TestRunner) -> void:
	_build(t)
	_walk()
	var steps := ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON)
	var late_steps := int(round(1.5 / ExcitementSource.SAMPLE_STEP))
	var series := PackedFloat64Array()
	series.resize(steps)
	for i in range(steps - late_steps, steps):
		series[i] = Tuning.EXCITEMENT_DECAY_WALKING * 3.0
	var decay := _baby.decay_rate()
	_baby.seed_meters(40.0, 0.0)
	t.close_to(_baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP), decay * 1.5,
			"an empty bar fed in the last 1.5 s gives back the decay of those 1.5 s", 1e-9)
	_baby.seed_meters(40.0, 50.0)
	t.close_to(_baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP),
			decay * Tuning.EXPECTED_IMPACT_HORIZON,
			"a bar at 50 gives back the whole decay over the horizon", 1e-9)
	_teardown()

## It never answers more than the decay it has steps for, whatever the bar and the series.
func _test_the_stepping_never_takes_more_than_the_decay_it_has_steps_for(t: TestRunner) -> void:
	_build(t)
	_walk()
	var steps := ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON)
	var most := _baby.decay_rate() * ExcitementSource.SAMPLE_STEP * float(steps)
	var empty := PackedFloat64Array()
	empty.resize(steps)
	var steady := empty.duplicate()
	steady.fill(Tuning.EXCITEMENT_DECAY_WALKING * 0.5)
	var loud := empty.duplicate()
	loud.fill(Tuning.EXCITEMENT_DECAY_WALKING * 10.0)
	for bar: float in [0.0, 30.0, Tuning.METER_MAX]:
		_baby.seed_meters(40.0, bar)
		for series: PackedFloat64Array in [empty, steady, loud]:
			t.check(_baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP) <= most + 1e-9,
					"at a bar of %.0f it never takes more than the decay it has steps for" % bar)
	_teardown()

## In an alley, on an empty bar, with nothing landing from the sources, it takes what her own noise
## brings: the alley's trickle, which the last frame added and the stepping holds at that rate, at
## most the decay. Her own noise is multiplied by her sensitivity apart from the sources', hence a
## close comparison.
func _test_her_own_noise_is_stepped_with_the_sources(t: TestRunner) -> void:
	_build(t)
	_world.alley = true
	_walk()
	await _simulate(1.0)
	_baby.seed_meters(40.0, 0.0)
	var series := PackedFloat64Array()
	series.resize(ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON))
	var taken := _baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP)
	t.close_to(taken, Baby.EXCITEMENT_FROM_ALLEY * _baby.current_sensitivity()
			* Tuning.EXPECTED_IMPACT_HORIZON,
			"on an empty bar in an alley the stepping gives back what her own noise brings", 1e-6)
	t.check(taken <= _baby.decay_rate() * Tuning.EXPECTED_IMPACT_HORIZON,
			"and no more than the decay")
	_teardown()

## It writes nothing: neither the bar nor the decay window.
func _test_the_stepping_changes_nothing(t: TestRunner) -> void:
	_build(t)
	_walk()
	_baby.seed_meters(40.0, 20.0)
	var series := PackedFloat64Array()
	series.resize(ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON))
	series.fill(Tuning.EXCITEMENT_DECAY_WALKING * 2.0)
	var bar := _baby.excitement_level()
	var window := _baby.decay_in_window()
	_baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP)
	t.check(_baby.excitement_level() == bar and _baby.decay_in_window() == window,
			"stepping through a series changes neither the bar nor the decay window")
	_teardown()

## *(Playtest 07, finding 3.)* Standing still used to be the fastest recovery in the game, which
## made "stop in the middle of the street and wait until everything is good" the strongest move
## there was. What settles a baby is being pushed, so the ordering is motion-shaped now: walking
## calms most, running calms a little, standing calms nothing at all.
##
## Asserted as a **relationship** rather than as the three numbers, because the ordering is the
## design and the values are not.
func _test_only_motion_settles_her(t: TestRunner) -> void:
	t.check(Baby.EXCITEMENT_DECAY_IDLE <= 0.0,
			"standing still does not settle her at all")
	t.check(Tuning.EXCITEMENT_DECAY_WALKING > Baby.EXCITEMENT_DECAY_RUNNING,
			"walking settles her faster than running does")
	t.check(Baby.EXCITEMENT_DECAY_RUNNING > Baby.EXCITEMENT_DECAY_IDLE,
			"even running is motion, so it settles her more than standing does")

	# **And the other axis of the same table: what she is standing on.** *(Playtest 63.)* Five
	# grounds, best to worst, asserted as the ordering rather than as five numbers — the absolute
	# rates are what a rig measures and this is what the route decision is made of. A ground that
	# swapped places with its neighbour would make some street the wrong answer everywhere.
	t.check(City.EXCITEMENT_DECAY_CALM_ZONE_MULTIPLIER
			> City.EXCITEMENT_DECAY_PRECINCT_MULTIPLIER,
			"a park settles her faster than a precinct")
	t.check(City.EXCITEMENT_DECAY_PRECINCT_MULTIPLIER > 1.0,
			"and a precinct faster than an ordinary street, which is why it is worth walking to")
	t.check(1.0 > City.EXCITEMENT_DECAY_ALLEY_MULTIPLIER,
			"an ordinary street is better ground than an alley")
	t.check(City.EXCITEMENT_DECAY_ALLEY_MULTIPLIER
			> City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER,
			"and an alley better than the main road, which stays the worst ground in the city")

	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), 50.0)
	_stand()
	await _simulate(5.0)
	t.close_to(_baby.excitement_level(), 50.0,
			"a quiet spot with nobody moving holds the meter where it is", 0.1)
	_teardown()

	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), 50.0)
	_walk()
	await _simulate(5.0)
	t.close_to(_baby.excitement_level(), 50.0 - Tuning.EXCITEMENT_DECAY_WALKING * 5.0,
			"walking the same quiet spot is what brings it down", 0.1)
	_teardown()

func _test_alley_trickle(t: TestRunner) -> void:
	_build(t)
	_world.alley = true
	_walk()
	# **Against the decay on an alley's own ground, not against the flat walking rate.** *(Playtest
	# 63.)* An alley has a multiplier of its own — 3.5/s against an ordinary street's 6.0 — and the
	# trickle is set just under it: comparing it to the unmultiplied rate would call an alley safe
	# on the strength of a number that is never applied in one. What has to stay true is that an
	# empty alley is very nearly flat: it cannot build excitement on its own, and it is never quite
	# recovery either, which is the pressure the row is for.
	var alley_decay := Tuning.EXCITEMENT_DECAY_WALKING * City.EXCITEMENT_DECAY_ALLEY_MULTIPLIER
	t.check(Baby.EXCITEMENT_FROM_ALLEY < alley_decay,
			"walking an empty alley should not by itself build excitement (%.1f against %.1f)"
			% [Baby.EXCITEMENT_FROM_ALLEY, alley_decay])
	t.check(Baby.EXCITEMENT_FROM_ALLEY > alley_decay * 0.5,
			"but it is close enough underneath that an alley is not somewhere she recovers")
	# Where the alley's ground sits among the other four is `_test_only_motion_settles_her`'s.
	await _simulate(1.0)
	t.close_to(_baby.last_frame_incoming(), Baby.EXCITEMENT_FROM_ALLEY,
			"an alley contributes its trickle to incoming excitement")
	_teardown()

# ------------------------------------------------------------------ states ---

func _test_falls_asleep(t: TestRunner) -> void:
	_build(t)
	var announced := [false]
	var handler := func() -> void: announced[0] = true
	_bus.return_phase_started.connect(handler)
	# Half a second of walking away from asleep, expressed as a rate rather than a number,
	# so re-pitching the fill cannot silently stop this test reaching the threshold.
	_baby.seed_meters(Tuning.METER_MAX - Tuning.SLEEPINESS_GAIN_WALKING * 0.5, _baby.excitement_level())
	_walk()
	await _simulate(1.0)
	_bus.return_phase_started.disconnect(handler)
	t.check(_baby.condition() == GameEnums.BabyState.ASLEEP,
			"a full sleepiness meter puts the baby to sleep")
	t.check(announced[0], "falling asleep starts the return phase")
	_teardown()

func _test_sleeping_baby_is_less_sensitive(t: TestRunner) -> void:
	_build(t)
	_baby.force_sleep()  # asleep the way the game puts her there, her sleepiness meter full
	_world.noise = 20.0
	_walk()
	await _simulate(ONE_FRAME)
	t.close_to(_baby.last_frame_incoming(), 20.0 * Baby.SLEEPING_SENSITIVITY,
			"incoming excitement is damped while the baby sleeps")
	_teardown()

func _test_wakes_up_with_penalty(t: TestRunner) -> void:
	_build(t)
	_baby.force_sleep()
	_baby.seed_meters(_baby.sleepiness_level(), Tuning.EXCITEMENT_WAKE_THRESHOLD - 2.0)
	_world.noise = 40.0
	_walk()
	await _simulate(0.5)
	t.check(_baby.condition() == GameEnums.BabyState.AWAKE,
			"loud enough noise wakes a sleeping baby")
	t.close_to(_baby.sleepiness_level(), Baby.WAKE_SLEEPINESS_PENALTY,
			"waking costs the sleepiness penalty")
	_teardown()

func _test_full_excitement_cries(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX - 1.0)
	_world.noise = 60.0
	_walk()
	await _simulate(0.5)
	t.check(_baby.condition() == GameEnums.BabyState.CRYING,
			"a full excitement meter loses the day")
	# Crying is terminal for the day: nothing moves after it.
	var frozen := _baby.excitement_level()
	_stand()
	await _simulate(2.0)
	t.close_to(_baby.excitement_level(), frozen, "the meters stop once the baby is crying")
	_teardown()

## M96, the day ends crying only after a push at the top. **Measured, not designed** — a real
## `CrowdExcitement.startle()`, the same call `Crowd._bump()` makes on a genuine contact, driven by hand
## since a bare agent has no lane to steer in. *(2026-09-23, playtest 126, statement 1: "the bar can
## reach 100 but we need also like 10 over 3s to actually end the day ... this could have the
## benefit of removing 'undeserved' failures where you just bump into a single pedestrian in an
## aggravated state".)*
##
## **From 89** — where `docs/DECISIONS.md`'s M96 measurement had one bump land exactly on
## `METER_MAX` and end the day — a real jolt today no longer even reaches the cap (about 98 of
## 100): an earlier change to the walking decay already closed that particular cliff, so it was
## never this rule's own to remove. Pinned here anyway, not crying, so a future change to
## `Tuning.EXCITEMENT_DECAY_WALKING` cannot quietly reopen it without a test noticing.
##
## **From 95**, close enough that the bump does reach the cap (about 100), is the actual case this
## rule was built for: what is left over for `Baby.EXCITEMENT_OVERFLOW_TO_CRY` to catch is only
## the part of the jolt that landed *after* the bar was already clamped, which a jolt this short
## barely has any of.
func _test_one_bump_no_longer_ends_the_day(t: TestRunner) -> void:
	var from_89 := await _one_bump_from(t, 89.0)
	t.check(not from_89["crying"], "one contact from 89 does not end the day")

	var from_95 := await _one_bump_from(t, 95.0)
	t.check(not from_95["crying"],
			"one contact from 95 does not end the day either, though it reaches the cap")

## The other half of the same rule: a source that keeps emitting once she is already at the cap
## does end the day, because the mass it leaves behind keeps accruing rather than being spent
## reaching 100 the way one short bump's is.
func _test_a_sustained_source_at_the_top_cries(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX)
	# Comfortably net-positive while walking, so the whole window's worth clears the threshold.
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING + 10.0
	_walk()
	await _simulate(Baby.EXCITEMENT_OVERFLOW_WINDOW)
	t.check(_baby.condition() == GameEnums.BabyState.CRYING,
			"a source that keeps emitting at the cap for the whole window ends the day")
	_teardown()

## The rule is a mass **and** a window, not either alone: a loud source cut off early, and a
## source too quiet to clear the mass however long it runs, both leave the day still going.
func _test_the_overflow_mass_needs_both_size_and_time(t: TestRunner) -> void:
	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX)
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING + 10.0  # net +10/s, well above the threshold
	_walk()
	await _simulate(0.5)  # 0.5s of it is 5 points of mass, under `Baby.EXCITEMENT_OVERFLOW_TO_CRY`
	t.check(_baby.condition() != GameEnums.BabyState.CRYING,
			"not enough time at the cap yet, however loud the source")
	_teardown()

	_build(t)
	_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX)
	_world.noise = Tuning.EXCITEMENT_DECAY_WALKING + 2.0  # net +2/s: 6 points over the whole window
	_walk()
	await _simulate(Baby.EXCITEMENT_OVERFLOW_WINDOW)
	t.check(_baby.condition() != GameEnums.BabyState.CRYING,
			"and a source too quiet to clear the mass in the window never ends the day, however "
			+ "long she stays")
	_teardown()

## And the drain, since nothing about leaving the source resets the mass: it ages out of
## `EXCITEMENT_OVERFLOW_WINDOW` the same way `Baby.decay_in_window()`'s own sum does, so it survives
## the instant the source is gone and is gone itself once the window has fully turned over. Read
## through the day: a quiet source leaves a mass just under the threshold behind and no day ends;
## then a short loud push at the cap ends it while that mass is still inside the window, and does
## not once the window has turned over, the same push alone being too small to.
func _test_the_overflow_mass_drains_with_the_window(t: TestRunner) -> void:
	for waited: float in [ONE_FRAME, Baby.EXCITEMENT_OVERFLOW_WINDOW + 1.0]:
		_build(t)
		_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX)
		# Net +6/s while walking: 1.4s of it is about 8.4 points, under the threshold.
		_world.noise = Tuning.EXCITEMENT_DECAY_WALKING + 6.0
		_walk()
		await _simulate(1.4)
		t.check(_baby.condition() != GameEnums.BabyState.CRYING,
				"a source whose mass stays under the threshold ends nothing")
		_world.noise = 0.0
		await _simulate(waited)
		_baby.seed_meters(_baby.sleepiness_level(), Tuning.METER_MAX)
		_world.noise = Tuning.EXCITEMENT_DECAY_WALKING + 10.0
		await _simulate(0.3)  # 3 points of its own: too few alone
		if waited == ONE_FRAME:
			t.check(_baby.condition() == GameEnums.BabyState.CRYING,
					"the mass does not clear the instant the source is gone: a short push then ends the day")
		else:
			t.check(_baby.condition() != GameEnums.BabyState.CRYING,
					"and it has fully aged out of the window well after she has left: the same push is too small")
		_teardown()

## The meter, and whether the day ended crying, after one whole
## contact starting from `at` and walking ordinary ground.
func _one_bump_from(t: TestRunner, at: float) -> Dictionary:
	_build(t)
	var agent := CrowdAgent.new()
	agent.global_position = _stroller.global_position
	agent.mood().startle(Crowd.BUMP_INTENSITY, Crowd.BUMP_DURATION,
			Crowd.BUMP_INNER_RADIUS, Crowd.BUMP_OUTER_RADIUS)
	_baby.seed_meters(_baby.sleepiness_level(), at)
	_walk()
	var frame := 1.0 / Engine.physics_ticks_per_second
	# Bounded, so a jolt that `advance()` stopped running down fails the check below rather than
	# hanging the suite.
	var frames := int(Crowd.BUMP_DURATION / frame) + 10
	while agent.mood().is_startled() and frames > 0:
		_world.noise = agent.mood().contribution_at(_stroller.global_position)
		await _baby.get_tree().physics_frame
		agent.mood().advance(frame)
		frames -= 1
	t.check(not agent.mood().is_startled(),
			"a bump's jolt runs down within its own duration (from %.0f)" % at)
	var result := {"excitement": _baby.excitement_level(),
			"crying": _baby.condition() == GameEnums.BabyState.CRYING}
	agent.free()
	_teardown()
	return result
