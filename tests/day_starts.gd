class_name DayStarts
extends RefCounted
## **A run's days, each started the way the game starts one and none played**: the city of the seed's
## run, her and the baby in it, and every day of the calendar started by the real `DayDirector`
## (the day planned, the units round her start drawn, the world streamed), then her settling on calm
## ground and the day banked as won, so the next day opens from what the run has done
## (the calm she used, the resistance's progress), as `tests/full_run_rig.gd` leaves it. Nothing
## ticks: what a suite reads is what a player sees on the first frame of each day.
##
## A helper, not a suite: the runner loads only `test_*.gd`. It builds a real city on purpose, for the
## suites and probes that ask what a day's start holds on the day the game plans.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

## Plays the run of `seed_value` from day 1 to `last_day`, and calls `at_the_start` as each day
## has started, with the day's number and the city (`func(day: int, city: City) -> void`).
static func play(t: TestRunner, seed_value: int, last_day: int, at_the_start: Callable) -> void:
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(run.header().run_seed()))
	var resistance := ResistanceDirector.new()
	resistance.use_bus(EventBus)
	t.add_child(resistance)
	resistance.set_process(false)
	resistance.setup(Shipped.rows(), city.map(), run, RunCity.events(city),
			city.streets(), city.fronts(), city, null, RunCity.spawn_siting(city))
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	var baby := Baby.new()
	baby.name = "Baby"
	baby.use_bus(EventBus)
	player.add_child(baby)
	t.add_child(player)
	player.set_physics_process(false)
	baby.set_physics_process(false)
	RunCity.show_her_to_the_walls_and_the_blackout(city, player)
	var clock := DayController.new()
	t.add_child(clock)
	clock.setup(run)
	var config := RunConfig.parse(PackedStringArray(), "", true)
	var days := DayDirector.new(run.calendar(), run.facts(), run.attempt_spend())
	days.use_the_world(null, resistance, clock)
	days.use_worlds(StandingCity.new(city, player, baby))
	for day in range(1, last_day + 1):
		days.start(DaySpec.for_day(day, config.day_length_for(day)))
		at_the_start.call(day, city)
		_take_the_day_through(resistance, city, run, player, baby)
	clock.free()
	player.free()
	resistance.free()
	city.free()

## The day done as a player who does every errand and settles on calm ground does it, and banked.
static func _take_the_day_through(resistance: ResistanceDirector, city: City, run: RunState,
		player: Stroller, baby: Baby) -> void:
	if resistance.current_step():
		var offered: int = resistance.current_step().index
		_touch(resistance)
		while resistance.current_step() and resistance.current_step().index != offered:
			offered = resistance.current_step().index
			_touch(resistance)
	_settle(city, run, player, baby)
	run.calendar().finish_day(GameEnums.DayResult.WON)

static func _touch(resistance: ResistanceDirector) -> void:
	var contact := resistance.contact()
	if contact:
		contact.complete_now()

## Settles her on the calm ground of the nearest calm area to home she has not used this act and
## today's tree has not taken off, and the baby falls asleep there.
static func _settle(city: City, run: RunState, player: Stroller, baby: Baby) -> void:
	var map := city.map()
	var used := run.calendar().settled_this_act()
	var home := map.home_world_position()
	var best := Vector2.INF
	for block: Vector2i in map.calm_blocks_now():
		var anchor := map.anchor_of(block)
		if used.has(anchor) or map.shut_calm().has(anchor) or anchor == map.fenced_park_block():
			continue
		var spot := CalmSpot.of(map, block)
		if spot != Vector2.INF and spot.distance_to(home) < best.distance_to(home):
			best = spot
	if best != Vector2.INF:
		player.global_position = best
	baby.force_sleep()
