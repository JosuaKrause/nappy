class_name DayStarts
extends RefCounted
## **A run's days, each started the way the game starts one**: the city of the seed's run, her and
## the baby in it, the resistance and the day's clock, handed to the real `DayDirector` the way
## `main` hands it (the city standing with her and the baby in it, `StandingCity`), and what a played
## day ends with: her touching the mark, her settling on calm ground and the day banked as won, so
## the next day opens from what the run has done (the calm she used, the resistance's progress).
##
## The one setup of a run's days, for `tests/full_run_rig.gd`, which plays them on real physics
## ticks, and for the suites and probes that read each day's first frame with nothing ticking
## (`play()`). A helper, not a suite: the runner loads only `test_*.gd`. It builds a real city on
## purpose.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

var _run: RunState
var _city: City
var _resistance: ResistanceDirector
var _player: Stroller
var _baby: Baby
var _clock: DayController
var _config: RunConfig
var _days: DayDirector

## The run of `seed_value`, built under `t`: its city over a run of its own (`RunCity.started_run()`),
## and every day of it started the way the game starts one, through `DayDirector.start()` handed the
## pieces `main` hands it. Her, in the tree as the scene has her, so the baby takes the stroller she
## rides in from her parent; and the day's clock, handed the run the way `main` hands it, so falling
## asleep on calm ground is remembered where the game remembers it
## (`DayController._remember_the_calm_she_found()`) once each day's start has handed it her and the
## home's map from the world it stood. Neither walks nor ticks: nobody steers her, `main` is what ticks
## the clock, and the baby's meters are not a question of any suite that reads a day's start, she
## settles when `settle()` says she does.
static func of_the_run(t: TestRunner, seed_value: int) -> DayStarts:
	var starts := DayStarts.new()
	starts._build(t, seed_value)
	return starts

func _build(t: TestRunner, seed_value: int) -> void:
	_run = RunCity.started_run(seed_value)
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	RunCity.build(_city, _run, CityGenerator.generate(_run.header().run_seed(), Lattices.game()))
	_resistance = ResistanceDirector.new()
	_resistance.use_bus(EventBus)
	t.add_child(_resistance)
	_resistance.set_process(false)
	_resistance.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
			_city.streets(), _city.fronts(), _city, null, RunCity.spawn_siting(_city))
	_player = Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_player.add_child(camera)
	_baby = Baby.new()
	_baby.name = "Baby"
	_baby.use_bus(EventBus)
	_player.add_child(_baby)
	t.add_child(_player)
	_player.set_physics_process(false)
	_baby.set_physics_process(false)
	# The walls and the blackout see her for the whole run: crews paste for her and the last
	# night's sabotage puts the lights out once she is clear of the station.
	RunCity.show_her_to_the_walls_and_the_blackout(_city, _player)
	_clock = DayController.new()
	t.add_child(_clock)
	_clock.setup(_run)
	_config = RunConfig.parse(PackedStringArray(), "", true)
	_days = DayDirector.new(_run.calendar(), _run.facts(), _run.attempt_spend())
	_days.use_the_world(null, _resistance, _clock)
	_days.use_worlds(StandingCity.new(_city, _player, _baby))

## Plays the run of `seed_value` from day 1 to `last_day` with nothing ticking, and calls
## `at_the_start` as each day has started, with the day's number and the city
## (`func(day: int, city: City) -> void`), then takes the day through.
static func play(t: TestRunner, seed_value: int, last_day: int, at_the_start: Callable) -> void:
	var starts := DayStarts.of_the_run(t, seed_value)
	for day in range(1, last_day + 1):
		starts.start(day)
		at_the_start.call(day, starts.city())
		starts.touch_the_steps_on_offer()
		starts.settle()
		starts.run().calendar().finish_day(GameEnums.DayResult.WON)
	starts.stand_down()

## The run, the city standing in it, the resistance, the day's clock, her and the baby she carries.
func run() -> RunState:
	return _run

func city() -> City:
	return _city

func resistance() -> ResistanceDirector:
	return _resistance

func clock() -> DayController:
	return _clock

func player() -> Stroller:
	return _player

func baby() -> Baby:
	return _baby

## Starts day `day` through the real `DayDirector`.
func start(day: int) -> void:
	_days.start(DaySpec.for_day(day, _config.day_length_for(day)))

## Completes the steps on offer the way her touch does: through the contact's own completion
## (`ContactPoint.complete_now()`), which the director hears, until the one on offer is another.
func touch_the_steps_on_offer() -> void:
	if _resistance.current_step() == null:
		return
	var offered: int = _resistance.current_step().index
	_touch()
	while _resistance.current_step() and _resistance.current_step().index != offered:
		offered = _resistance.current_step().index
		_touch()

func _touch() -> void:
	var contact := _resistance.contact()
	if contact:
		contact.complete_now()

## Settles her on today's calm ground the way a won day does: she stands on the calm ground
## (`CalmSpot.of()`) of the nearest calm area to home that she has not used this act and that today's
## tree has not taken off, and the baby falls asleep there (`Baby.force_sleep()`, which announces it
## as falling asleep does).
func settle() -> void:
	var map := _city.map()
	var used := _run.calendar().settled_this_act()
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
		_player.global_position = best
	_baby.force_sleep()

## Frees what the run stood under the runner.
func stand_down() -> void:
	_clock.free()
	_player.free()
	_resistance.free()
	_city.free()
