extends RefCounted
## Nothing off screen is redrawn, and every cue is back on the frame it can be seen.
## *(velvet-marten, #700, the player: "Skipping redraws for of screen elements. Also we don't really
## change things with animation if it's of screen. If we have a bounding box that extends a little
## bit into of screen then it won't be noticable.")*
##
## `DrawnView` is the one box every gate asks, handed to each gate: the crowd's cases keep a
## real `SubViewport` under it, and the events' cases hand a stand-in whose box they move. Each
## gate here is held to the cues' own promise: a caret or a badge that is owed is drawn on the
## frame its thing comes into view, never a frame late — so each one is walked in from off
## screen a step at a time, and the frame it asks for its redraw is checked against the first
## frame any of its drawing reaches the screen itself, measured from the drawing's own numbers
## rather than from the reach the gate asks with. What is checked is that the redraw is asked
## for and that the caret it would draw is up; `_draw()` reads nothing the redraw does not. The
## badge edge runs on real frames, and its redraws are the engine's `draw` signal, which a
## headless run emits like any other.

const STEP := 1.0 / 60.0
const WalkerPictures := preload("res://tests/walker_pictures.gd")
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
## The design box, and the camera's zoom on it: the world a screen shows is half of it each way.
const SCREEN := Vector2(1280.0, 720.0)
const ZOOM := 2.0

## A screen with no viewport behind it, whose box a case moves: what an event's look is handed in a
## suite, where the real one reads the viewport's canvas.
class MovedView extends DrawnView:
	var _shown := Rect2()

	## Moves the box to the world `shown` grown by the margin.
	func look_at(shown: Rect2) -> void:
		_shown = shown.grow(DrawnView.MARGIN)

	## Overrides DrawnView.has_screen.
	func has_screen() -> bool:
		return true

	## Overrides DrawnView.box.
	func box() -> Rect2:
		return _shown

## The same screen for an item that is not in a tree: a fake event, which is never put in one, is
## shown by the box as an item in a tree is, where the real view answers true for any item outside
## a tree, which has no screen to be off.
class MovedViewOfAFake extends MovedView:
	## Overrides DrawnView.shows.
	func shows(item: Node2D, reach: Rect2) -> bool:
		return box().intersects(Rect2(item.global_position + reach.position, reach.size))

func run(t: TestRunner) -> void:
	await _test_the_box_is_the_screen_grown_by_the_margin(t)
	_test_a_hand_built_agent_with_no_screen_is_always_drawn(t)
	await _test_a_car_reach_holds_everything_it_draws(t)
	_test_an_off_screen_car_is_not_redrawn_and_is_back_before_it_shows(t)
	await _test_a_walker_is_redrawn_on_entry_even_with_an_unchanged_picture(t)
	_test_an_off_screen_event_skips_its_key_and_its_caret_is_back_before_it_shows(t)
	await _test_a_wide_burning_front_redraws_while_any_of_it_shows(t)
	await _test_the_edge_redraws_only_while_a_badge_is_up_or_coming_down(t)
	_test_a_hidden_arrow_redraws_once(t)

## A screen of its own for the gates to ask about: a `SubViewport` the size of the design box whose
## canvas shows the world from `top_left` at the game's zoom, so no other suite's camera moves it.
## A screen nothing has asked about yet has no box worked out, so it needs no frame to pass.
func _screen(t: TestRunner, top_left := Vector2.ZERO) -> SubViewport:
	var screen := SubViewport.new()
	screen.size = Vector2i(SCREEN)
	t.add_child(screen)
	_aim(screen, top_left)
	return screen

func _aim(screen: SubViewport, top_left: Vector2) -> void:
	screen.canvas_transform = Transform2D(0.0, Vector2.ONE * ZOOM, 0.0, -top_left * ZOOM)

## Moves `screen` to show the world from `top_left`, then lets the next process frame begin: the
## box is worked out once a process frame (`DrawnView.box()`), as the camera moves
## in the physics step before any gate asks, so a view moved between two asks in one frame is a
## screen the game never shows.
func _look_from(t: TestRunner, screen: SubViewport, top_left: Vector2) -> void:
	_aim(screen, top_left)
	await _next_frame(t)

## Waits until the process frame count moves on: the first frame of a process can be awaited without
## the count moving, so one `process_frame` alone is not always a new frame.
static func _next_frame(t: TestRunner) -> void:
	var asked_in := Engine.get_process_frames()
	while Engine.get_process_frames() == asked_in:
		await t.get_tree().process_frame

func _world_shown(top_left: Vector2) -> Rect2:
	return Rect2(top_left, SCREEN / ZOOM)

## The box is the world the canvas shows grown by the margin, read off the transform alone, so a
## zoom and the portrait presentation's quarter turn are the screen they are.
func _test_the_box_is_the_screen_grown_by_the_margin(t: TestRunner) -> void:
	var screen := _screen(t, Vector2(100.0, 50.0))
	var box := DrawnView.on(screen).box()
	var wanted := _world_shown(Vector2(100.0, 50.0)).grow(DrawnView.MARGIN)
	t.check(box.position.is_equal_approx(wanted.position) and box.size.is_equal_approx(wanted.size),
			"the box is the world shown, %s, grown by the margin (got %s)" % [wanted, box])
	# Turned a quarter about the screen's centre, as a portrait window presents it: the world shown
	# is the same box stood on its side, and the box holds all of it.
	var centre := SCREEN * 0.5
	screen.canvas_transform = Transform2D(PI * 0.5, Vector2.ONE * ZOOM, 0.0, centre) \
			* Transform2D(0.0, -centre / ZOOM)
	await _next_frame(t)
	var turned := DrawnView.on(screen).box()
	t.check(is_equal_approx(turned.size.x, SCREEN.y / ZOOM + DrawnView.MARGIN * 2.0)
			and is_equal_approx(turned.size.y, SCREEN.x / ZOOM + DrawnView.MARGIN * 2.0),
			"a quarter turn shows the same world on its side, and the box follows it (%s)" % turned)
	screen.free()

## A rig that steps an agent by hand outside any tree keeps the gate's old answer: there is no screen
## for it to be off, so every change still asks for its redraw.
func _test_a_hand_built_agent_with_no_screen_is_always_drawn(t: TestRunner) -> void:
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	car.position = Vector2(-5000.0, -5000.0)
	t.check(car.end_the_frame(0.0),
			"an agent in no tree still redraws its first picture, wherever it stands")
	car.free()

## The reach the crowd asks with holds everything an agent's own drawing can cover: every view of a
## car at the anchor it is drawn at, its shadow, and its doubled caret at full swell, measured from
## `_draw_mark()`'s and `Sprites.draw_caret()`'s own arithmetic; and every view of a walker in every
## frame of its walk and standing, with the long shadow of each. A reach that left any of it out would
## let that part onto the screen before the gate redraws it.
func _test_a_car_reach_holds_everything_it_draws(t: TestRunner) -> void:
	var reach := CrowdAgent.DRAWN_REACH
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	for i in 16:
		var heading := Vector2.RIGHT.rotated(TAU * float(i) / 16.0)
		for view: String in CarLook.BODY_BY_VIEW:
			var anchor := CarLook.body_anchor(view, heading)
			for path: String in [CarLook.BODY_BY_VIEW[view], CarLook.TRIM_BY_VIEW[view],
					CarLook.WHEELS_BY_VIEW[view]]:
				var extent := Vector2(AtlasTable.baked().native_size(StringName(path)))
				var drawn := Rect2(anchor - Vector2(extent.x * 0.5, extent.y), extent) \
						.grow(1.0 + EntityHalo.HALO_MARGIN)
				t.check(reach.encloses(drawn),
						"the reach holds a car's %s drawn at %s (%s)" % [path, heading, drawn])
		var extent := Vector2(AtlasTable.baked().native_size(&"illustrated/long-shadows/car_east"))
		t.check(reach.encloses(Rect2(CarLook.body_anchor("side", heading)
				- CarLook.GROUND_LINE_ON_THE_SHADOW, extent)), "and its long shadow at %s" % heading)
	var caret := _doubled_caret()
	t.check(reach.encloses(caret), "and its doubled caret at full swell (%s)" % caret)
	car.free()
	var people: Array[WalkerFigure] = [WalkerFigure.new()]
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, people)
	for names: Array in drawn[0].values():
		for name: StringName in names:
			var extent := Vector2(AtlasTable.baked().native_size(name))
			var picture := Sprites.standing_rect(
					Vector2(0.0, WalkerFigure.BELOW_THE_GROUND_POINT), extent).grow(EntityHalo.HALO_MARGIN)
			t.check(reach.encloses(picture), "the reach holds a walker's %s" % name)
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	people[0].cast_on(shadow, EightDirection.nearest(Vector2.DOWN), WalkerFigure.STANDING)
	t.check(reach.encloses(shadow.picture_box()), "and a walker's long shadow")
	shadow.free()

## A car's doubled caret at full swell, about the car's middle.
static func _doubled_caret() -> Rect2:
	var width := CrowdAgent.MARK_WIDTH
	var at := Vector2(0.0, -(CrowdAgent.HIGHEST_MARK + 10.0))
	var upper := at - Vector2(0.0, width * 0.85)
	return Rect2(upper + Vector2(-width, -width * 0.8), Vector2(width * 2.0, width * 1.3)) \
			.merge(Rect2(at + Vector2(-width, -width * 0.8), Vector2(width * 2.0, width * 1.3))) \
			.grow(1.0)

## **A car off screen is neither redrawn nor projected for its caret, and it is redrawn — red caret
## and all — no later than the first frame any of it can be seen.** A car driving in from the
## west with her standing in its lane ahead of it, so its caret is the doubled red the whole way.
func _test_an_off_screen_car_is_not_redrawn_and_is_back_before_it_shows(t: TestRunner) -> void:
	var screen := _screen(t)
	var shown := _world_shown(Vector2.ZERO)
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	car.set_process(false)
	screen.add_child(car)
	# The crowd hands every agent it makes the screen; a rig that adds one to a tree hands it itself.
	var drawn := DrawnView.on(screen)
	car.use_crowd_parts(null, null, ScreenCrowdView.new(screen, drawn), null)
	var x := -700.0
	var asked_since_off := false
	var first_seen_asked := false
	var seen := false
	var skipped := 0
	var projected_off_screen := false
	# Where the car's own drawing reaches: its body as seen from the side, and the caret above it.
	var body := Vector2(AtlasTable.baked().native_size(StringName(CarLook.BODY_BY_VIEW["side"])))
	var draws := Rect2(CarLook.body_anchor("side", Vector2.RIGHT) - Vector2(body.x * 0.5, body.y), body) \
			.merge(_doubled_caret())
	while x < 200.0 and not seen:
		car.position = Vector2(x, 180.0)
		var her := car.position + Vector2(60.0, 0.0)
		car.mood().set_her_at(her)
		car.mood().advance(STEP)
		var asked := car.end_the_frame(0.0)
		var in_box := drawn.box().intersects(
				Rect2(car.position + CrowdAgent.DRAWN_REACH.position, CrowdAgent.DRAWN_REACH.size))
		if not in_box:
			skipped += 0 if asked else 1
			projected_off_screen = projected_off_screen or _the_gate_projected_her_caret(car, her)
		asked_since_off = asked_since_off or asked
		if shown.intersects(Rect2(car.position + draws.position, draws.size)):
			seen = true
			first_seen_asked = asked_since_off
		x += 4.0
	t.check(skipped > 50, "off screen the car asked for no redraw on %d frames" % skipped)
	t.check(not projected_off_screen, "and its caret was never projected there")
	# The probe's positive control: the car on screen, redrawn with its picture changed, projects
	# the caret in that frame, and the probe says so.
	car.position = Vector2(200.0, 180.0)
	var her_on_screen := car.position + Vector2(60.0, 0.0)
	car.mood().set_her_at(her_on_screen)
	car.mood().advance(STEP)
	car.end_the_frame(0.0)
	t.check(_the_gate_projected_her_caret(car, her_on_screen),
			"the probe sees a caret the gate did project, on screen")
	t.check(seen and first_seen_asked,
			"it asked for its redraw no later than the first frame any of it shows")
	t.check(car.mood().caret_strength() == 2,
			"and the redraw it asked for draws the doubled red caret it is owed")
	screen.free()

## Whether the frame the gate just ended projected `car`'s caret. A caret is cached against the
## excitement's clock, which the gate has not moved since, and the answer reads where she stands,
## which is no part of that key: so she is moved far from the car and asked about, and a car whose
## caret the gate had projected answers what it was projected as (the doubled red the rig owes it),
## while one it had not answers afresh, for a car she is far from (none). She is put back where the
## frame told the car she was, `at`.
func _the_gate_projected_her_caret(car: CrowdAgent, at: Vector2) -> bool:
	car.mood().set_her_at(at + Vector2(5000.0, 0.0))
	var answered := car.mood().caret_strength()
	car.mood().set_her_at(at)
	return answered != 0

## A walker whose picture did not change while it was off screen — covering no ground (nothing steps
## it), its view and stride where they were — still redraws on its first frame back, since what it shows was not kept.
func _test_a_walker_is_redrawn_on_entry_even_with_an_unchanged_picture(t: TestRunner) -> void:
	var screen := _screen(t)
	var walker := CrowdAgent.new(CrowdAgent.Kind.WALKER)
	walker.set_process(false)
	# Hidden, so the frames the view moves through never draw it (it was handed no atlas): the gate
	# asks for a redraw whatever the agent's visibility, and that answer is what is checked.
	walker.visible = false
	screen.add_child(walker)
	# The crowd hands every agent it makes the screen; a rig that adds one to a tree hands it itself.
	walker.use_crowd_parts(null, null, ScreenCrowdView.new(screen, DrawnView.on(screen)), null)
	walker.position = Vector2(320.0, 180.0)
	walker.end_the_frame(0.0)
	t.check(not walker.end_the_frame(0.0),
			"on screen, a walker whose picture did not change asks for nothing")
	await _look_from(t, screen, Vector2(2000.0, 0.0))
	t.check(not walker.end_the_frame(0.0), "off screen it asks for nothing either")
	await _look_from(t, screen, Vector2.ZERO)
	t.check(walker.end_the_frame(0.0),
			"back on screen it redraws once, though nothing in its key moved")
	t.check(not walker.end_the_frame(0.0), "and then only on a change again")
	screen.free()

## **An event off screen runs no key and no caret projection, and it is redrawn with the caret it is
## owed no later than the frame any of it can be seen.** A cyclist on course for her, so its caret
## is the doubled red, stands still while the screen pans onto it, the way it does when she walks
## towards it; what can be seen is `drawn_rect_now()`, the drawing's own extent, caret included. The
## gate is asked of a look made round a fake event standing where a real cyclist's row stands, its
## excitement source a counting one: the caret's cache is the real source's, which a fake has none
## of, so that the gate worked out no caret off screen is held by the source never being asked
## (`_CountingExcitement`). That the real source answers the doubled red to a cyclist on course for
## her is `tests/test_danger.gd`'s.
func _test_an_off_screen_event_skips_its_key_and_its_caret_is_back_before_it_shows(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cyclist")
	t.check(def != null and def.ends_the_day(), "cyclist is a hard-fail row")
	if not def:
		return
	var view := MovedViewOfAFake.new()
	view.look_at(_world_shown(Vector2(-2000.0, 0.0)))
	var cyclist := FakeEvent.new()
	cyclist.position = Vector2(320.0, 180.0)
	cyclist.footprint_box = EventFootprints.footprint_of(def)
	cyclist.box = Rect2(-20.0, -42.0, 40.0, 42.0)
	cyclist.shape = def.ground_shape()
	var source := _CountingExcitement.new(cyclist)
	source.caret = 2
	cyclist.excitement = source
	var look := cyclist.look_for(def, null, view)
	t.check(not look.redraw_if_the_picture_changed(), "off screen it asks for no redraw")
	t.check(source.asked == 0, "and works out neither its key nor its caret")
	var drawn := look.drawn_rect_now()
	t.check(look.mark_rect().has_area(), "the caret it is owed is drawn")
	var left := -2000.0
	var asked_since_off := false
	var first_seen_asked := false
	var seen := false
	while left < 320.0 and not seen:
		view.look_at(_world_shown(Vector2(left, 0.0)))
		asked_since_off = look.redraw_if_the_picture_changed() or asked_since_off
		if _world_shown(Vector2(left, 0.0)).intersects(
				Rect2(cyclist.global_position + drawn.position, drawn.size)):
			seen = true
			first_seen_asked = asked_since_off
		left += 4.0
	t.check(seen and first_seen_asked,
			"it asked for its redraw no later than the first frame any of it shows")
	t.check(look.mark_rect().has_area(), "and that redraw carries its caret")
	# The same picture off screen and back: nothing in its key moved, and it redraws all the same,
	# since nothing kept what it shows current while it was away.
	view.look_at(_world_shown(Vector2.ZERO))
	look.redraw_if_the_picture_changed()
	t.check(not look.redraw_if_the_picture_changed(),
			"on screen and unchanged, it asks for nothing")
	view.look_at(_world_shown(Vector2(-2000.0, 0.0)))
	look.redraw_if_the_picture_changed()
	view.look_at(_world_shown(Vector2.ZERO))
	t.check(look.redraw_if_the_picture_changed(),
			"back on screen with the same key, it redraws once")
	cyclist.free()

## An excitement source that counts the times its caret was asked for, handed to a fake event.
class _CountingExcitement extends FakeExcitement:
	var asked := 0

	## Overrides FakeExcitement.caret_strength.
	func caret_strength() -> int:
		asked += 1
		return super()

## **A street fire burns along the whole front of its building, far past its own picture, and every new
## picture of it is drawn while any of that front can be on the screen** — its pictures follow each
## other ten times a second, so a front whose far end showed while the fire's own point was still out
## of the box would stand frozen there. The building is 20 tiles (640px) wide, running east from just
## west of the fire's point; the screen pans along it from the east, so the far end shows long before
## the point does. What can be seen is what a fire before the same front tells its drawer to paint, on
## real frames, not the box the gate asks with. Each frame of the pan is another picture of the loops.
func _test_a_wide_burning_front_redraws_while_any_of_it_shows(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("burning_building")
	t.check(def != null and def.obstructs_within() <= 0.0, "burning_building is the street fire")
	if not def:
		return
	var view := MovedViewOfAFake.new()
	view.look_at(_world_shown(Vector2(2000.0, 0.0)))
	var at := Vector2(0.0, 180.0)
	var open: Array[Vector2i] = [Vector2i(0, 20)]
	var windows: Dictionary[Vector2i, Vector2] = {}
	for bay in 10:
		for level: int in [1, 2]:
			windows[Vector2i(bay, level)] = Vector2(bay, -level) * 2.0 * BuildingFacade.TILE
	var fronts := FakeCityFronts.new()
	fronts.behind = BuildingFacade.new(at + Vector2(-16.0, -16.0), 6, 5, open) \
			.with_windows(windows, [] as Array[Vector2i], [] as Array[Vector2i]).with_an_entrance(Vector2(64.0, 0.0))
	# What the front draws, from a fire before the same front drawn on real frames in the window's own
	# tree: every picture it tells its drawer to paint, fire and smoke, merged, in its own space.
	var reference := await DrawnEvent.stand(t, def, false, null, null, at, Vector2.RIGHT, null, fronts)
	var drawn := Rect2()
	var any := false
	for entry in DrawnEvent.shown(reference):
		var rect := RecordingEventDrawer.rect_about(entry, reference)
		if entry.kind == &"faded":
			var outline := RecordingEventDrawer.outline_about(entry, reference)
			rect = Rect2(outline[0], Vector2.ZERO)
			for corner in outline:
				rect = rect.expand(corner)
		drawn = rect if not any else drawn.merge(rect)
		any = true
	# The fire the gate is asked about is a fake standing where the reference does, answering what
	# the reference answers of its footprint, its box and the front it stands before.
	var fire := FakeEvent.new()
	fire.position = at
	fire.facade = fronts.behind
	fire.footprint_box = reference.footprint()
	fire.box = reference.drawn_box()
	fire.shape = reference.ground_shape()
	var look := fire.look_for(def, null, view)
	reference.free()
	t.check(any and drawn.position.x <= -14.0 and drawn.end.x >= 20.0 * BuildingFacade.TILE - 16.0,
			"the fire draws along the building's whole width (%s)" % drawn)
	t.check(look.drawn_rect_now().encloses(drawn),
			"the drawn rect holds the whole front and its smoke (%s)" % drawn)
	var shown_unasked := 0
	var shown_point_outside := 0
	var left := 1200.0
	while left > -700.0:
		view.look_at(_world_shown(Vector2(left, 0.0)))
		fire.lived += 1.0 / BuildingFire.PICTURES_A_SECOND
		var asked := look.redraw_if_the_picture_changed()
		var on_screen := _world_shown(Vector2(left, 0.0)).intersects(
				Rect2(fire.global_position + drawn.position, drawn.size))
		if on_screen and not asked:
			shown_unasked += 1
		var point := Rect2(fire.global_position + EventFootprints.footprint_of(def).position,
				EventFootprints.footprint_of(def).size)
		if on_screen and not view.box().intersects(point):
			shown_point_outside += 1
		left -= 8.0
	t.check(shown_point_outside > 20,
			"the front showed on %d frames while the fire's own picture was out of the box"
			% shown_point_outside)
	t.check(shown_unasked == 0,
			"and every frame any of the front showed, the fire was redrawn (%d were not)"
			% shown_unasked)
	fire.free()

## **The badge is drawn on the frame it goes up, redrawn every frame it is up, and redrawn once to
## come off** — and with none up and none drawn there is nothing to redraw. The edge runs its own
## frames; a frame "redraws" when the engine drew the edge in it (its `draw` signal). The fire engine
## is created under its warning (`EventManager.spawn_warned()`), so it carries the badge, and moved
## by hand at its own speed over each frame's own length, and the manager's tick is off, so
## nothing else moves it, bar the one tick that retires it.
func _test_the_edge_redraws_only_while_a_badge_is_up_or_coming_down(t: TestRunner) -> void:
	# The pages a badge and the engine's own picture are drawn from, as `main` hands the edge them.
	var atlas := AtlasLibrary.new()
	for page: StringName in [&"events", &"vehicle_fire_truck"]:
		atlas.acquire(page)
	# Handed open ground drawn in a node it holds and a run of its own (`EventSurroundings.on()`,
	# then `EventManager.setup()`, as the escape's building is set up).
	var run := RunState.new()
	var map := WorldMap.open_ground()
	var holder := WorldContext.new()
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.on(map).drawn_in(holder))
	manager.add_child(holder)
	manager.setup(run)
	t.add_child(manager)
	# After it enters the tree: entering turns on the tick of a node that defines one.
	manager.set_physics_process(false)
	var standing := Node2D.new()
	t.add_child(standing)
	var edge := DangerEdge.new()
	edge.use_atlas(atlas)
	edge.setup(manager, standing)
	var drawn := [0]
	edge.draw.connect(func() -> void: drawn[0] += 1)
	t.add_child(edge)
	# The draw every canvas item gets as it enters the tree, before the edge's own frames say anything.
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(not await _redraws(t, edge, drawn), "nothing coming, nothing drawn: no redraw")

	var def := Shipped.rows().by_id("fire_truck")
	var engine := manager.spawn_warned(def, PackedVector2Array([Vector2(1200.0, 0.0), Vector2.ZERO]))
	engine.set_process(false)
	var asked_when_up := false
	var went_up := false
	for i in 120:
		engine.global_position -= Vector2(def.speed() * t.get_process_delta_time(), 0.0)
		var asked := await _redraws(t, edge, drawn)
		if not edge.badges().announcing().is_empty() and not went_up:
			went_up = true
			asked_when_up = asked
		if went_up:
			break
	t.check(went_up and asked_when_up, "the frame the badge goes up is the frame it is drawn")
	t.check(await _redraws(t, edge, drawn) and not edge.badges().announcing().is_empty(),
			"and it is redrawn every frame it stays up, the camera moving under it")

	# One tick of the manager's own, switched on for it. What is read is the redraw, which the
	# retirement itself causes: no check here reads the list the tick takes it off.
	var drawn_before: int = drawn[0]
	manager.retire(engine)
	manager.set_physics_process(true)
	await PhysicsTicks.pass_ticks(t, 1)
	manager.set_physics_process(false)
	t.check(drawn[0] > drawn_before, "the frame it comes down redraws once to take it off")
	t.check(not await _redraws(t, edge, drawn), "and then the empty edge is not redrawn again")
	edge.free()
	standing.free()
	manager.free()
	for page: StringName in [&"events", &"vehicle_fire_truck"]:
		atlas.release(page)

## Lets one real frame pass and answers whether the engine drew `edge` in it (`drawn`, its count of
## `draw` signals).
static func _redraws(t: TestRunner, _edge: DangerEdge, drawn: Array) -> bool:
	var before: int = drawn[0]
	await t.get_tree().process_frame
	return drawn[0] > before

## The arrow is hidden every frame it is not wanted; only the frame it goes from shown to hidden has
## anything to take off the screen.
func _test_a_hidden_arrow_redraws_once(t: TestRunner) -> void:
	var arrow := HomeArrow.new()
	t.check(not arrow.hide_arrow(), "an arrow already hidden is not redrawn to hide it again")
	arrow.show_toward(Vector2(100.0, 100.0))
	t.check(arrow.hide_arrow(), "the frame a shown arrow is hidden redraws to take it off")
	t.check(not arrow.hide_arrow(), "and every frame after that asks for nothing")
	arrow.free()
