extends RefCounted
## The wheels of an event vehicle drawn from a model, as it drives and as it stands
## (`EventVehicleLook`): they step from picture to picture by the road it has covered, its body bobs
## on the same steps, and it is drawn again once a step and never while it stands. Which picture a
## stretch of road shows is `RollingWheels`', held by `tests/test_rolling_wheels.gd`; which way's
## pictures it stands is `tests/test_modelled_vehicle.gd`'s.
##
## Asked of every row whose look has a model and that drives, round a fake event (`FakeEvent`) whose
## road and stride the suite writes as a real one's go on at that row's pace.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

## How long each drive is, in ticks: at the patrol's 74px/s, twice through the wheels and the bob.
const DRIVE := 180

## A canvas in the tree that the look's body is drawn on, since a fake event is never put there.
class BodyCanvas extends Node2D:
	var look: EventLook = null

	func _draw() -> void:
		look.draw_body(self)

func run(t: TestRunner) -> void:
	var rows := _rows_that_roll()
	t.check(not rows.is_empty(), "some row that drives is drawn from a model")
	for def in rows:
		for sector in 8:
			_test_it_is_drawn_again_once_a_step(t, def, sector)
		_test_a_slow_frame_draws_the_wheels_that_moved_on_under_a_level_bob(t, def)
		await _test_the_wheels_it_shows_step_as_it_drives_and_stand_as_it_stands(t, def)

## Each row of the catalogue that drives and whose look is drawn from a model.
func _rows_that_roll() -> Array[EventDef]:
	var rows: Array[EventDef] = []
	for def in CatalogueRows.every():
		if def.drives() and EventPictures.modelled_vehicle(def.picture()) != null:
			rows.append(def)
	return rows

static func _tick() -> float:
	return 1.0 / float(Engine.physics_ticks_per_second)

## `def`'s event on the road, heading the way of `sector`, with no caret over it.
static func _on_the_road(def: EventDef, sector: int) -> FakeEvent:
	var event := FakeEvent.new()
	event.heading = Vector2.from_angle(deg_to_rad(sector * 45.0))
	event.is_a_car = true
	event.travels = true
	event.approaching_at = def.approach_speed()
	event.shape = def.ground_shape()
	event.car_ground = def.vehicle_ground()
	return event

## One tick of it at its row's pace, its stride turned by the road as a real event's is.
static func _drive(event: FakeEvent) -> void:
	event.tick(_tick(), event.approach_speed() * _tick())
	event.striding = true
	event.stride = fposmod(event.path_travelled() * EventInstance.GAIT_RATE, TAU)

## One tick of it standing.
static func _stand(event: FakeEvent) -> void:
	event.tick(_tick(), 0.0)
	event.striding = false

## Driving on, the look asks for one drawing in `RollingWheels.STEP` px of road, whatever way it
## heads; it asks for one more at the most as it stops, when its body comes down on its wheels, and
## for none while it stands.
func _test_it_is_drawn_again_once_a_step(t: TestRunner, def: EventDef, sector: int) -> void:
	var way := "'%s' heading %s" % [def.id(), GroundShadow.WAYS[sector]]
	var event := _on_the_road(def, sector)
	var look := event.look_for(def)
	_drive(event)
	look.redraw_if_the_picture_changed()
	var from := event.path_travelled()
	var drawings := 0
	for i in DRIVE:
		_drive(event)
		drawings += 1 if look.redraw_if_the_picture_changed() else 0
	var steps := (event.path_travelled() - from) / RollingWheels.STEP
	t.check(absf(drawings - steps) <= 1.0,
			"%s is drawn again %d times over %.1f steps of its wheels" % [way, drawings, steps])
	_stand(event)
	look.redraw_if_the_picture_changed()
	t.check(look.current_bob() == 0.0, "%s comes down on its wheels the tick it stops" % way)
	var standing := 0
	for i in DRIVE:
		_stand(event)
		standing += 1 if look.redraw_if_the_picture_changed() else 0
	t.check(standing == 0, "%s is not drawn again while it stands (%d)" % [way, standing])
	event.free()

## A slow frame holds several ticks, and the look is asked once, after the last of them. The bob can
## be as high then as it was drawn, on the other side of its top or back down because the car has
## stopped, while the wheels have rolled on: the drawing is asked for all the same, or they would
## show the wrong picture, for as long as it stands where it has stopped.
func _test_a_slow_frame_draws_the_wheels_that_moved_on_under_a_level_bob(t: TestRunner,
		def: EventDef) -> void:
	for stops: bool in [false, true]:
		var event := _on_the_road(def, 0)
		var look := event.look_for(def)
		# Short of the top of the bob, or on its first stretch, where the body is down on its wheels.
		event.travelled = RollingWheels.STEP * (0.5 if stops else 3.5)
		event.striding = true
		look.redraw_if_the_picture_changed()
		var drawn := look.current_bob()
		var to := RollingWheels.STEP * (1.5 if stops else 5.5)
		while event.path_travelled() < to:
			_drive(event)
		# Where a tick of a fast row ends is up to 3 px on.
		event.travelled = to
		if stops:
			_stand(event)
		var what := "'%s' in a slow frame that ends %s" \
				% [def.id(), "as it stands" if stops else "past the top of its bob"]
		t.check(is_equal_approx(look.current_bob(), drawn), "%s is as high as it was drawn (%.2f, %.2f)"
				% [what, drawn, look.current_bob()])
		t.check(look.redraw_if_the_picture_changed(), "%s is drawn again for its wheels" % what)
		event.free()

## What it draws, over real frames: heading east the wheels show the next of their pictures at each
## drawing and never another, the body rises and comes down over them, and standing it shows the
## picture it stopped on. It is asked for a drawing on every tick here, so a wheel that steps without
## the gate asking shows as well.
func _test_the_wheels_it_shows_step_as_it_drives_and_stand_as_it_stands(t: TestRunner,
		def: EventDef) -> void:
	var event := _on_the_road(def, 0)
	var drawer := RecordingEventDrawer.new()
	var look := event.look_for(def, drawer)
	var canvas := BodyCanvas.new()
	canvas.look = look
	t.add_child(canvas)
	var rolled: Array[String] = []
	var highest := 0.0
	var apart := 0
	for i in DRIVE:
		_drive(event)
		var asked := look.redraw_if_the_picture_changed()
		canvas.queue_redraw()
		await t.get_tree().process_frame
		var wheels := _wheels_on(drawer, canvas)
		if wheels == "":
			continue
		if rolled.is_empty() or rolled[-1] != wheels:
			apart += 0 if asked or rolled.is_empty() else 1
			rolled.append(wheels)
		highest = maxf(highest, _height_over_them(drawer, canvas))
	var steps := int(event.path_travelled() / RollingWheels.STEP)
	t.check(absi(rolled.size() - 1 - steps) <= 1,
			"'%s' takes %d steps of its wheels in %.0fpx" % [def.id(), rolled.size() - 1, event.path_travelled()])
	var turn := rolled.slice(0, RollingWheels.PICTURES)
	var out_of_order := 0
	for i in rolled.size():
		out_of_order += 0 if rolled[i] == turn[i % turn.size()] else 1
	t.check(_different(turn) == RollingWheels.PICTURES and out_of_order == 0,
			"and goes through its %d pictures in one order (%s, %d out of it)"
			% [RollingWheels.PICTURES, turn, out_of_order])
	t.check(apart == 0, "each on a tick the look asks for a drawing (%d not)" % apart)
	t.check(is_equal_approx(highest, WheelBob.HEIGHT),
			"its body rises %.2fpx over the wheels" % highest)
	var stopped_on := rolled[-1]
	var moved := 0
	for i in DRIVE / 4:
		_stand(event)
		canvas.queue_redraw()
		await t.get_tree().process_frame
		moved += 0 if _wheels_on(drawer, canvas) == stopped_on and _height_over_them(drawer, canvas) == 0.0 else 1
	t.check(moved == 0, "'%s' stands on the wheels it stopped on (%d drawings not)" % [def.id(), moved])
	canvas.free()
	event.free()

## The picture of its wheels it was last drawn with, "" for none: over its body, among whatever else is laid over that (the
## men in the fire truck's cab, its lamps).
static func _wheels_on(drawer: RecordingEventDrawer, canvas: CanvasItem) -> String:
	for drawn: Dictionary in drawer.shown_on(canvas):
		if str(drawn["picture"]).contains("_wheels"):
			return str(drawn["picture"])
	return ""

## How far its body, drawn first, stood over its wheels then.
static func _height_over_them(drawer: RecordingEventDrawer, canvas: CanvasItem) -> float:
	var stood := drawer.shown_on(canvas)
	for drawn: Dictionary in stood:
		if str(drawn["picture"]).contains("_wheels"):
			return (drawn["foot"] as Vector2).y - (stood[0]["foot"] as Vector2).y
	return 0.0

static func _different(names: Array[String]) -> int:
	var once := {}
	for name in names:
		once[name] = true
	return once.size()
