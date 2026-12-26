extends RefCounted
## `ShotEvents`: the day's events as the opening shot's camera passes them, for show, through the manager that
## holds it (`EventManager.show_along()`, `show_no_more()`).
##
## The manager and its parts are real, because the guarantee spans them: what is shown leaves no trace in the
## plans, the live list, the reports, the ground's record or the units' draws. Two cases stand hand-made plans
## on drawn streets; the last starts a generated day, since the rows of a unit that has not drawn are the
## generated day's own. The shot is a point this suite moves (`_camera`), so what is met when is exact.

const Rig := preload("res://tests/event_manager_rig.gd")
const _BUS := preload("res://src/autoload/event_bus.gd")
const DAY := 1
const PACE := 600.0

var _stage: Rig.Stage
## The way the camera goes, and how far along it, in px, it is.
var _way: Array[Vector2] = []
var _along := 0.0

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_an_event_stands_before_the_camera_can_see_it(t)
	await _test_what_was_shown_leaves_no_trace(t)
	await _test_a_unit_that_has_not_drawn_is_shown_and_still_draws_the_same(t)

## Where the camera is `lead` seconds on: along the one line of `_way` at `PACE`, stopping at its end.
func _camera_in(lead: float) -> Vector2:
	return _way[0].move_toward(_way[1], _along + lead * PACE)

## What stands in the world and is none of the day's live events.
func _figures() -> Array[EventInstance]:
	var found: Array[EventInstance] = []
	for node: Node in _stage.events().world.drawn_in().find_children("*", "EventInstance", true, false):
		var figure := node as EventInstance
		if not figure.is_queued_for_deletion() and not _stage.events().instances().has(figure):
			found.append(figure)
	return found

## Moves the camera on by a tick, and lets the tick run.
func _go_on(t: TestRunner) -> void:
	_along += PACE / float(Engine.physics_ticks_per_second)
	await t.get_tree().physics_frame

## A walk of `plans` with her door far from all of them, and the way past them.
func _start(t: TestRunner, plans: Array[EventPlan], bus: _BUS = null) -> void:
	_stage = Rig.build_stage(t, bus, StreetMap.full())
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	_stage.events().start_recipe(plans, DaySpec.for_day(DAY), DAY, Vector2(-9000.0, -9000.0))
	_along = 0.0

## A row at the first picture stands as the shot begins; one farther on is stood while it is still out of the
## camera's sight, and none is taken away in it.
func _test_an_event_stands_before_the_camera_can_see_it(t: TestRunner) -> void:
	var at := CrowdLanes.arterial_pavement(StreetMap.full())
	var near := EventPlan.new(Shipped.rows().by_id("moving_van"), at)
	var far := EventPlan.new(Shipped.rows().by_id("moving_van"), at + Vector2(1500.0, 0.0))
	_start(t, [near, far] as Array[EventPlan])
	_way = [at, at + Vector2(2400.0, 0.0)] as Array[Vector2]
	_stage.events().show_along(_way, _camera_in)
	var first := _figures()
	t.check(first.size() == 1 and first[0].global_position.distance_to(near.placed_at()) < 100.0,
			"as the shot begins the row in its first picture stands, and the one farther on does not")
	var stood_at := -1.0
	var in_sight_and_gone := 0
	while _along < 2400.0:
		await _go_on(t)
		var camera := _camera_in(0.0)
		var standing := _figures()
		for plan: EventPlan in [near, far]:
			var stands := standing.any(func(figure: EventInstance) -> bool:
				return figure.global_position.distance_to(plan.placed_at()) < 100.0)
			if plan == far and stands and stood_at < 0.0:
				stood_at = camera.distance_to(plan.placed_at())
			if not stands and camera.distance_to(plan.placed_at()) < Tuning.OUT_OF_SIGHT:
				in_sight_and_gone += 1
	t.check(stood_at > Tuning.OUT_OF_SIGHT,
			"the row farther on is stood while the camera is out of sight of it (%.0fpx)" % stood_at)
	t.check(in_sight_and_gone == 0, "and on every tick a row's place is in sight, it stands there")
	_stage.free_events()

## The plan, the day's live list, the bus and the ground are as they were once the shot is over, ended in its
## middle as a skip ends it; and she then meets the row new.
func _test_what_was_shown_leaves_no_trace(t: TestRunner) -> void:
	var at := CrowdLanes.arterial_pavement(StreetMap.full())
	var fire := EventPlan.new(Shipped.rows().by_id("burning_building"), at)
	var van := EventPlan.new(Shipped.rows().by_id("moving_van"), at + Vector2(200.0, 0.0))
	var bus := _BUS.new()
	var told: Array[String] = []
	bus.event_telegraphed.connect(func(instance: EventInstance) -> void: told.append(instance.row_id()))
	bus.event_activated.connect(func(instance: EventInstance) -> void: told.append(instance.row_id()))
	_start(t, [fire, van] as Array[EventPlan], bus)
	var ground := _stage.map().obstructed_tiles().duplicate()
	_way = [at, at + Vector2(1200.0, 0.0)] as Array[Vector2]
	_stage.events().show_along(_way, _camera_in)
	for _tick in 20:
		await _go_on(t)
	t.check(_figures().size() == 2 and _stage.events().instances().is_empty(),
			"both rows are shown, and neither is one of the day's live events")
	_stage.events().show_no_more()
	t.check(_figures().is_empty(), "the shot over, none of them is left")
	t.check(_stage.map().obstructed_tiles() == ground, "the ground they stood on is as it was")
	t.check(told.is_empty(), "nothing was reported of them (%s)" % ", ".join(told))
	t.check(_stage.run().attempt_spend().scars().is_empty(), "the fire that was shown has left no scar")
	for plan: EventPlan in [fire, van]:
		t.check(not plan.has_been_in_the_world() and not plan.is_spent() and plan.saved().age() <= 0.0,
				"%s has not been in the world" % plan.row_id())
	_stage.events().stream_around(van.placed_at())
	t.check(_stage.events().event_of(van) != null and _stage.events().event_of(van).age() <= 0.0,
			"and as she comes near, it begins")
	_stage.free_events()
	bus.free()

## On a generated day: the rows of units that have not drawn are shown along a way through them, the units stay
## undrawn, and the day drawn whole afterwards is the one drawn with no shot.
func _test_a_unit_that_has_not_drawn_is_shown_and_still_draws_the_same(t: TestRunner) -> void:
	_stage = Rig.build_stage(t)
	_stage.events().stream_within(Tuning.EVENT_STREAM_RADIUS)
	var home := _stage.map().doorstep_world_position()
	Rig.start(_stage, DAY, [], home)
	var draw := _stage.events().walk_events().unit_draw()
	var undrawn := draw.units().undrawn_within(Vector2.ZERO, INF)
	_stage.events().draw_the_ground_round(Vector2.ZERO, INF)
	var whole := Rig.what_the_units_drew(_stage.map(), undrawn)
	# The unit farthest from her door that places a row that stands still.
	var place := Vector2.INF
	for unit in undrawn:
		for plan in unit.drawn():
			if plan.is_placed() and plan.stands_as_a_fixed_body() \
					and (place == Vector2.INF or plan.placed_at().distance_to(home) > place.distance_to(home)):
				place = plan.placed_at()
	Rig.start(_stage, DAY, [], home)
	draw = _stage.events().walk_events().unit_draw()
	undrawn = draw.units().undrawn_within(Vector2.ZERO, INF)
	_along = 0.0
	_way = [place, home] as Array[Vector2]
	_stage.events().show_along(_way, _camera_in)
	t.check(_figures().any(func(figure: EventInstance) -> bool:
				return figure.global_position.distance_to(place) < 100.0),
			"a row of a unit that has not drawn stands in the first picture")
	for _tick in 40:
		await _go_on(t)
	t.check(undrawn.all(func(unit: PlacementUnit) -> bool: return not unit.is_drawn()) and not undrawn.is_empty(),
			"no unit has drawn for the shot (%d undrawn)" % undrawn.size())
	_stage.events().show_no_more()
	_stage.events().draw_the_ground_round(Vector2.ZERO, INF)
	t.check(Rig.what_the_units_drew(_stage.map(), undrawn) == whole and whole != "",
			"and every unit draws what it draws with no shot")
	_stage.free_events()
