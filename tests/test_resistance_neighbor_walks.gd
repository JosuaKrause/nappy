extends "res://tests/resistance_rig.gd"
## The resistance's two figures that walk a laid route, over the ground the day's start draws.
##
## **A real city, for a stated reason**: whether a walk is clear of a body is a question about what
## the units of a generated city drew round the doorstep and along the walk, which a drawn map and a
## fake manager do not hold. Every case builds one city per seed in a run of its own
## (`_build_city_in_a_new_run()`) and starts the day the way `DayDirector` does: the day planned, the
## resistance's dawn (`ResistanceDirector.start_day()`, which sets the morning neighbor out), then the
## units round her door drawn before the clock runs (`EventManager.draw_round_her_start()`) and the
## ground streamed, then the mark touched (a real contact's `complete_now()`), as
## `DayDirector._put_her_down()` orders them. The figures are walked by their own steps, as the manager steps them each tick.

## How many cities each case walks. A body drawn on a walk is a matter of the city, and about a
## fifth of cities draw one across a straight way, so a count a few cities short of it finds none.
const CITIES := 40
## The cities the morning neighbor is walked on: the way is two points along her own street, so
## fewer cities find a body on it than a walk home blocks away.
const MORNING_CITIES := 10

func run(t: TestRunner) -> void:
	_test_day_tens_neighbor_walks_home_unobstructed(t)
	_test_the_morning_neighbor_walks_off_unobstructed(t)
	_free_city()

## Plans `day` on the city as a played day's start does (the closures, the events) and hands the
## manager back; the resistance's dawn and the door's draw follow in the game's order.
func _plan_the_day(day: int, seed_value: int) -> EventManager:
	var state := CityState.new()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures", seed_value))
	var door := _city.map().doorstep_world_position()
	var events := RunCity.events(_city)
	events.start_day(DaySpec.for_day(day), _rng(day, "events", seed_value), [], door)
	return events

## What follows the resistance's dawn in `DayDirector._put_her_down()`: the units round her door
## drawn, then the ground streamed.
func _draw_round_her_door(events: EventManager) -> void:
	var door := _city.map().doorstep_world_position()
	events.draw_round_her_start(door)
	events.stream_around(door)

## **Day 10's neighbor reaches her door** on every city: the walk home is laid over every body
## standing when it is chosen, the ones that leave a way round them included, so no body stops
## the figure short (`ResistanceDirector._send_the_neighbor_home()`). Asked of the figure's own
## steps, which a body a walk is laid across ends where it stands.
func _test_day_tens_neighbor_walks_home_unobstructed(t: TestRunner) -> void:
	var stopped: Array[int] = []
	var without: Array[int] = []
	for seed_value in range(1, CITIES + 1):
		var run_state := _build_city_in_a_new_run(t, seed_value)
		run_state.header().set_day(ResistanceSteps.NEIGHBOR_DAY)
		var events := _plan_the_day(ResistanceSteps.NEIGHBOR_DAY, seed_value)
		var director := _director(t)
		director.start_day(ResistanceSteps.NEIGHBOR_DAY,
				_rng(ResistanceSteps.NEIGHBOR_DAY, "resistance", seed_value), 300.0)
		_draw_round_her_door(events)
		_read_the_mark(director)
		var walker := director.rider()
		if walker == null:
			without.append(seed_value)
		elif not (_walk_the_neighbor_home(walker) and _stands_at_her_door(walker)):
			stopped.append(seed_value)
		director.free()
	t.check(without.is_empty(), "a neighbor is out walking home in every one of %d cities (not in %s)"
			% [CITIES, without])
	t.check(stopped.is_empty(), "and reaches her door in each, stopped by no body (stopped in %s)"
			% [stopped])

## **The neighbor walking out to work on day 5 is walked to the end of their way** on every city:
## the way is measured at the dawn over what the units along it drew (`ResistanceHappenings`),
## and walked once the units round her door have drawn too.
func _test_the_morning_neighbor_walks_off_unobstructed(t: TestRunner) -> void:
	var day := 5
	var cut: Array[int] = []
	var without: Array[int] = []
	for seed_value in range(1, MORNING_CITIES + 1):
		_build_city_in_a_new_run(t, seed_value)
		var events := _plan_the_day(day, seed_value)
		var director := _director(t)
		var before := _live("neighbor")
		director.start_day(day, _rng(day, "resistance", seed_value), 300.0)
		_draw_round_her_door(events)
		var walker := _new_one("neighbor", before)
		if walker == null:
			without.append(seed_value)
		else:
			var finish := walker.walks()[walker.walks().size() - 1]
			var seconds := walker.walks()[0].distance_to(finish) / walker.row().speed()
			var time_left := seconds - 0.2
			while time_left > 0.0:
				walker.step(0.1)
				time_left -= 0.1
			if walker.global_position.distance_to(finish) > 0.5 * Tuning.TILE_SIZE * 3.0:
				cut.append(seed_value)
		director.free()
	t.check(cut.is_empty(), "the morning neighbor walks the whole way out in every one of the %d cities"
			% MORNING_CITIES + " that send one (cut short in %s, none sent in %d)" % [cut, without.size()])
